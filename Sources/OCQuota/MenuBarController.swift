import AppKit
import Combine
import SwiftUI

final class KeyablePanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }
}

final class StatusBarHoverView: NSView {
  var onHoverChanged: ((Bool) -> Void)?
  private var trackingArea: NSTrackingArea?

  override func hitTest(_ point: NSPoint) -> NSView? {
    // Pass clicks straight through to NSStatusBarButton underneath
    return nil
  }

  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    if let existing = trackingArea {
      removeTrackingArea(existing)
    }
    let area = NSTrackingArea(
      rect: bounds,
      options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
      owner: self,
      userInfo: nil
    )
    addTrackingArea(area)
    trackingArea = area
  }

  override func mouseEntered(with event: NSEvent) {
    super.mouseEntered(with: event)
    onHoverChanged?(true)
  }

  override func mouseExited(with event: NSEvent) {
    super.mouseExited(with: event)
    onHoverChanged?(false)
  }
}

@MainActor
final class MenuBarController: NSObject {
  private let store: UsageStore
  private let statusItem: NSStatusItem
  private var dropdownPanel: KeyablePanel?
  private var hostingController: NSHostingController<MenuBarDropdownWrapperView>?
  private var titleCancellable: AnyCancellable?
  private var hoverOverButton = false
  private var hoverOverPanel = false
  private var closeWorkItem: DispatchWorkItem?
  private var hidePanelWorkItem: DispatchWorkItem?
  private var globalClickMonitor: Any?
  private var localClickMonitor: Any?

  private let panelWidth: CGFloat = 424
  private let expandedPanelHeight: CGFloat = 588
  private let compactPanelHeight: CGFloat = 266
  private var currentPanelHeight: CGFloat {
    (store.menuDropdownCompact && !store.showSettings) ? compactPanelHeight : expandedPanelHeight
  }

  init(store: UsageStore) {
    self.store = store
    self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    super.init()
    configureStatusItem()
    bindTitleUpdates()
  }

  private func configureStatusItem() {
    guard let button = statusItem.button else { return }
    button.title = store.menuBarTitle
    button.font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .medium)
    button.target = self
    button.action = #selector(statusButtonClicked)
    button.sendAction(on: [.leftMouseUp, .rightMouseUp])

    let hoverOverlay = StatusBarHoverView(frame: button.bounds)
    hoverOverlay.autoresizingMask = [.width, .height]
    hoverOverlay.onHoverChanged = { [weak self] hovering in
      Task { @MainActor [weak self] in
        self?.handleButtonHover(hovering)
      }
    }
    button.addSubview(hoverOverlay)
  }

  private func bindTitleUpdates() {
    titleCancellable = Publishers.CombineLatest3(
      store.$snapshot,
      store.$menuBarDisplayMode,
      store.$agStatus
    )
    .receive(on: DispatchQueue.main)
    .sink { [weak self] _, _, _ in
      guard let self, let button = self.statusItem.button else { return }
      button.title = self.store.menuBarTitle
    }
  }

  @objc private func statusButtonClicked() {
    if store.menuDropdownPinned && store.menuDropdownShown {
      store.menuDropdownPinned = false
      collapseDropdown()
    } else {
      store.menuDropdownPinned = true
      expandDropdown(activatePanel: true)
    }
  }

  private func handleButtonHover(_ hovering: Bool) {
    hoverOverButton = hovering
    if hovering {
      guard store.menuHoverToOpen else { return }
      closeWorkItem?.cancel()
      expandDropdown(activatePanel: false)
    } else {
      scheduleHoverCollapseIfNeeded()
    }
  }

  private func handlePanelHover(_ hovering: Bool) {
    hoverOverPanel = hovering
    if hovering {
      closeWorkItem?.cancel()
    } else {
      scheduleHoverCollapseIfNeeded()
    }
  }

  private func scheduleHoverCollapseIfNeeded() {
    closeWorkItem?.cancel()
    guard !store.menuDropdownPinned else { return }
    let work = DispatchWorkItem { [weak self] in
      guard let self else { return }
      guard !self.store.menuDropdownPinned, !self.hoverOverButton, !self.hoverOverPanel else { return }
      if self.hasOpenPopupMenu() {
        // Re-check shortly if user currently has a dropdown Menu (e.g. Consoles/Session) open
        self.scheduleHoverCollapseIfNeeded()
        return
      }
      self.collapseDropdown()
    }
    closeWorkItem = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.28, execute: work)
  }

  private func hasOpenPopupMenu() -> Bool {
    NSApp.windows.contains { win in
      win.isVisible
        && win !== dropdownPanel
        && win.level.rawValue >= NSWindow.Level.popUpMenu.rawValue
        && String(describing: type(of: win)).contains("Menu")
    }
  }

  private func ensurePanel() -> KeyablePanel {
    if let existing = dropdownPanel {
      return existing
    }

    let hosting = NSHostingController(rootView: MenuBarDropdownWrapperView(store: store))
    hosting.view.wantsLayer = true
    hosting.view.layer?.backgroundColor = NSColor.clear.cgColor
    hosting.view.autoresizingMask = [.width, .height]
    self.hostingController = hosting

    let container = HoverTrackingContainerView(frame: NSRect(x: 0, y: 0, width: panelWidth, height: currentPanelHeight))
    container.wantsLayer = true
    container.layer?.backgroundColor = NSColor.clear.cgColor
    hosting.view.frame = container.bounds
    container.addSubview(hosting.view)
    container.onHoverChanged = { [weak self] hovering in
      Task { @MainActor [weak self] in
        self?.handlePanelHover(hovering)
      }
    }

    let panel = KeyablePanel(
      contentRect: NSRect(x: 0, y: 0, width: panelWidth, height: currentPanelHeight),
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: false
    )
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + 2)
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    panel.hidesOnDeactivate = false
    panel.acceptsMouseMovedEvents = true
    panel.ignoresMouseEvents = false
    panel.contentView = container

    self.dropdownPanel = panel
    return panel
  }

  func resizeDropdownForCurrentMode() {
    guard let panel = dropdownPanel else { return }
    positionDropdown(panel)
  }

  private func positionDropdown(_ panel: KeyablePanel) {
    let screen = statusItem.button?.window?.screen ?? NSScreen.main ?? NSScreen.screens.first
    let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

    let buttonFrame = statusItem.button?.window?.frame
      ?? NSRect(x: visible.maxX - 180, y: visible.maxY, width: 100, height: 24)

    let height = currentPanelHeight
    let rawX = buttonFrame.midX - panelWidth / 2
    let clampedX = max(visible.minX + 8, min(rawX, visible.maxX - panelWidth - 8))
    let topY = min(buttonFrame.minY, visible.maxY)
    let originY = topY - height

    panel.setFrame(
      NSRect(x: round(clampedX), y: round(originY), width: panelWidth, height: height),
      display: true,
      animate: false
    )
  }

  private func expandDropdown(activatePanel: Bool) {
    closeWorkItem?.cancel()
    hidePanelWorkItem?.cancel()

    let panel = ensurePanel()
    positionDropdown(panel)
    panel.orderFront(nil)
    if activatePanel {
      panel.makeKey()
    }
    installOutsideClickMonitor()

    withAnimation(.spring(response: 0.34, dampingFraction: 0.72)) {
      store.menuDropdownShown = true
    }
  }

  func collapseDropdown() {
    closeWorkItem?.cancel()
    hidePanelWorkItem?.cancel()
    removeOutsideClickMonitor()

    withAnimation(.spring(response: 0.24, dampingFraction: 0.84)) {
      store.menuDropdownShown = false
    }

    let hideWork = DispatchWorkItem { [weak self] in
      guard let self, !self.store.menuDropdownShown else { return }
      self.dropdownPanel?.orderOut(nil)
    }
    hidePanelWorkItem = hideWork
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.26, execute: hideWork)
  }

  private func installOutsideClickMonitor() {
    if globalClickMonitor == nil {
      globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
        Task { @MainActor [weak self] in
          guard let self, self.store.menuDropdownShown else { return }
          self.store.menuDropdownPinned = false
          self.collapseDropdown()
        }
      }
    }
    if localClickMonitor == nil {
      localClickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
        if event.keyCode == 53 { // Escape key closes dropdown
          Task { @MainActor [weak self] in
            self?.store.menuDropdownPinned = false
            self?.collapseDropdown()
          }
          return nil
        }
        return event
      }
    }
  }

  private func removeOutsideClickMonitor() {
    if let monitor = globalClickMonitor {
      NSEvent.removeMonitor(monitor)
      globalClickMonitor = nil
    }
    if let monitor = localClickMonitor {
      NSEvent.removeMonitor(monitor)
      localClickMonitor = nil
    }
  }
}

struct MenuBarDropdownWrapperView: View {
  @ObservedObject var store: UsageStore

  private var shown: Bool { store.menuDropdownShown }

  private var auraColor: Color {
    if store.snapshot.errorMessage != nil { return .red }
    switch store.snapshot.level {
    case .normal: return Color(red: 0.18, green: 0.90, blue: 0.62)
    case .warning: return Color(red: 1.0, green: 0.66, blue: 0.20)
    case .critical: return Color(red: 1.0, green: 0.30, blue: 0.44)
    }
  }

  var body: some View {
    let cornerRadius: CGFloat = 22
    let cardWidth: CGFloat = (store.menuDropdownCompact && !store.showSettings) ? 356 : 388
    let isBlackGlass = store.popoverTheme == .blackGlass

    VStack(spacing: 0) {
      ZStack {
        // 1. Frosted blur layer
        GlassBackground(material: .hudWindow)

        // 2. Deep Obsidian Smoked Black Glass tint (or lighter frosted glass)
        if isBlackGlass {
          LinearGradient(
            colors: [
              Color.black.opacity(0.88),
              Color(red: 0.02, green: 0.02, blue: 0.03).opacity(0.92),
            ],
            startPoint: .top,
            endPoint: .bottom
          )
          .allowsHitTesting(false)

          // Very subtle top specular glass glint
          LinearGradient(
            colors: [
              Color.white.opacity(0.08),
              Color.clear,
            ],
            startPoint: .top,
            endPoint: UnitPoint(x: 0.5, y: 0.22)
          )
          .allowsHitTesting(false)

          // Whisper of status aura in corner
          RadialGradient(
            colors: [auraColor.opacity(0.10), Color.clear],
            center: .topLeading,
            startRadius: 6,
            endRadius: 200
          )
          .allowsHitTesting(false)
        } else {
          Color.black.opacity(0.18)
            .allowsHitTesting(false)

          RadialGradient(
            colors: [auraColor.opacity(0.20), Color.clear],
            center: .topLeading,
            startRadius: 10,
            endRadius: 260
          )
          .allowsHitTesting(false)

          RadialGradient(
            colors: [Color.indigo.opacity(0.16), Color.clear],
            center: .bottomTrailing,
            startRadius: 10,
            endRadius: 240
          )
          .allowsHitTesting(false)

          LinearGradient(
            colors: [
              Color.white.opacity(0.16),
              Color.white.opacity(0.03),
              Color.clear,
            ],
            startPoint: .top,
            endPoint: UnitPoint(x: 0.5, y: 0.28)
          )
          .allowsHitTesting(false)
        }

        QuotaPopoverView(store: store)
      }
      .frame(width: cardWidth)
      .fixedSize(horizontal: false, vertical: true)
      .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
          .strokeBorder(
            LinearGradient(
              colors: isBlackGlass
                ? [
                    Color.white.opacity(0.22),
                    Color.white.opacity(0.08),
                    Color.white.opacity(0.05),
                  ]
                : [
                    Color.white.opacity(0.46),
                    Color.white.opacity(0.14),
                    auraColor.opacity(0.20),
                    Color.white.opacity(0.22),
                  ],
              startPoint: .topLeading,
              endPoint: .bottomTrailing
            ),
            lineWidth: isBlackGlass ? 0.9 : 1.1
          )
      )
      .shadow(color: Color.black.opacity(isBlackGlass ? 0.68 : 0.48), radius: 22, x: 0, y: 12)
      .scaleEffect(x: shown ? 1.0 : 0.88, y: shown ? 1.0 : 0.76, anchor: .top)
      .offset(y: shown ? 6 : -14)
      .opacity(shown ? 1.0 : 0.0)
      .animation(.spring(response: 0.34, dampingFraction: 0.72), value: shown)
      .animation(.spring(response: 0.32, dampingFraction: 0.76), value: store.menuDropdownCompact)
      .animation(.spring(response: 0.30, dampingFraction: 0.78), value: store.showSettings)
      .preferredColorScheme(.dark)

      Spacer(minLength: 0)
    }
    .padding(.horizontal, 12)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
  }
}
