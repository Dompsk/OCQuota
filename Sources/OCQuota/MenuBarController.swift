import AppKit
import Combine
import OCQuotaCore
import SwiftUI

final class KeyablePanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }
}

final class StatusBarHoverView: NSView {
  var onHoverChanged: ((Bool) -> Void)?
  private var trackingArea: NSTrackingArea?

  override func hitTest(_ point: NSPoint) -> NSView? {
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

/// Iconic boring.notch drop silhouette: flat top flush with the menu bar,
/// concave top ears curving smoothly into the menu bar, rounded bottom corners.
struct DropNotchShape: Shape {
  var topEarRadius: CGFloat
  var bottomCornerRadius: CGFloat

  var animatableData: AnimatablePair<CGFloat, CGFloat> {
    get { AnimatablePair(topEarRadius, bottomCornerRadius) }
    set {
      topEarRadius = newValue.first
      bottomCornerRadius = newValue.second
    }
  }

  func path(in rect: CGRect) -> Path {
    let ear = max(0, min(topEarRadius, rect.width / 6, rect.height / 2))
    let bot = max(0, min(bottomCornerRadius, (rect.width - ear * 2) / 2, max(0, rect.height - ear)))
    var p = Path()

    p.move(to: CGPoint(x: rect.minX, y: rect.minY))
    p.addQuadCurve(
      to: CGPoint(x: rect.minX + ear, y: rect.minY + ear),
      control: CGPoint(x: rect.minX + ear, y: rect.minY)
    )
    p.addLine(to: CGPoint(x: rect.minX + ear, y: rect.maxY - bot))
    p.addQuadCurve(
      to: CGPoint(x: rect.minX + ear + bot, y: rect.maxY),
      control: CGPoint(x: rect.minX + ear, y: rect.maxY)
    )
    p.addLine(to: CGPoint(x: rect.maxX - ear - bot, y: rect.maxY))
    p.addQuadCurve(
      to: CGPoint(x: rect.maxX - ear, y: rect.maxY - bot),
      control: CGPoint(x: rect.maxX - ear, y: rect.maxY)
    )
    p.addLine(to: CGPoint(x: rect.maxX - ear, y: rect.minY + ear))
    p.addQuadCurve(
      to: CGPoint(x: rect.maxX, y: rect.minY),
      control: CGPoint(x: rect.maxX - ear, y: rect.minY)
    )
    p.closeSubpath()
    return p
  }
}

@MainActor
final class MenuBarController: NSObject {
  private let store: UsageStore
  private let statusItem: NSStatusItem
  private var dropdownPanel: KeyablePanel?
  private var hostingController: NSHostingController<MenuBarDropdownWrapperView>?
  private var titleCancellable: AnyCancellable?
  private var visibilityCancellable: AnyCancellable?
  private var hoverOverButton = false
  private var hoverOverPanel = false
  private var closeWorkItem: DispatchWorkItem?
  private var openAnimWorkItem: DispatchWorkItem?
  private var contentRevealWorkItem: DispatchWorkItem?
  private var hidePanelWorkItem: DispatchWorkItem?
  private var resizeWorkItem: DispatchWorkItem?
  private var globalClickMonitor: Any?
  private var localClickMonitor: Any?

  private let panelWidth: CGFloat = 446
  private let expandedPanelHeight: CGFloat = 602
  private let compactPanelHeight: CGFloat = 314

  private var currentPanelHeight: CGFloat {
    if store.menuDropdownCompact && !store.showSettings && !store.isGuideOpen {
      return compactPanelHeight
    }
    return expandedPanelHeight
  }

  init(store: UsageStore) {
    self.store = store
    self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    super.init()
    NotificationManager.shared.onOpenRequested = { [weak self] in
      self?.showDropdownFromNotification()
    }
    configureStatusItem()
    bindTitleUpdates()
    statusItem.isVisible = !store.hideMenuBarItem
    visibilityCancellable = store.$hideMenuBarItem
      .receive(on: DispatchQueue.main)
      .sink { [weak self] hidden in
        self?.statusItem.isVisible = !hidden
      }
  }

  private func configureStatusItem() {
    guard let button = statusItem.button else { return }
    button.imagePosition = .imageLeading
    updateStatusButtonDisplay(button)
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
    titleCancellable = Publishers.CombineLatest4(
      store.$snapshot,
      store.$menuBarDisplayMode,
      store.$agStatus,
      store.$menuBarShowRing
    )
    .receive(on: DispatchQueue.main)
    .sink { [weak self] _, _, _, _ in
      guard let self, let button = self.statusItem.button else { return }
      self.updateStatusButtonDisplay(button)
    }
  }

  private func updateStatusButtonDisplay(_ button: NSStatusBarButton) {
    if store.menuBarShowRing {
      let snap = store.snapshot
      let pct: Int
      switch store.menuBarDisplayMode {
      case .agPercent:
        pct = store.agQuotaEstimate.percent
      case .providerPercent:
        pct = snap.providers.first(where: { $0.progressRemainingPercent != nil })?.progressRemainingPercent
          ?? (snap.limit > 0 ? snap.remainingPercent : 0)
      default:
        pct = snap.limit > 0 ? snap.remainingPercent : 0
      }
      button.image = Self.makeMenuBarRingImage(
        remainingPercent: pct,
        level: snap.errorMessage != nil ? .critical : snap.level,
        hasLimit: (store.menuBarDisplayMode == .agPercent || store.menuBarDisplayMode == .providerPercent) ? true : snap.limit > 0
      )
      button.title = " \(store.menuBarTitle)"
    } else {
      button.image = nil
      button.title = store.menuBarTitle
    }
  }

  private static func makeMenuBarRingImage(
    remainingPercent: Int,
    level: UsageLevel,
    hasLimit: Bool
  ) -> NSImage {
    let size = NSSize(width: 15, height: 15)
    let isColoredWarning = level == .warning || level == .critical
    let image = NSImage(size: size, flipped: false) { rect in
      let center = NSPoint(x: rect.midX, y: rect.midY)
      let radius: CGFloat = 5.4
      let lineWidth: CGFloat = 2.0

      // Background track
      let track = NSBezierPath()
      track.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 360)
      track.lineWidth = lineWidth
      let trackColor: NSColor = isColoredWarning
        ? NSColor.labelColor.withAlphaComponent(0.24)
        : NSColor.black.withAlphaComponent(0.26)
      trackColor.setStroke()
      track.stroke()

      // Foreground progress arc (clockwise from 12 o'clock)
      let clamped = hasLimit ? max(0, min(100, remainingPercent)) : 0
      if clamped > 0 {
        let startAngle: CGFloat = 90
        let sweep = CGFloat(clamped) / 100.0 * 360.0
        let endAngle = startAngle - sweep
        let arc = NSBezierPath()
        arc.appendArc(withCenter: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: true)
        arc.lineWidth = lineWidth
        arc.lineCapStyle = .round
        let fgColor: NSColor
        switch level {
        case .normal: fgColor = .black
        case .warning: fgColor = NSColor.systemOrange
        case .critical: fgColor = NSColor.systemRed
        }
        fgColor.setStroke()
        arc.stroke()
      }
      return true
    }
    image.isTemplate = !isColoredWarning
    return image
  }

  func toggleDropdownFromHotkey() {
    statusButtonClicked()
  }

  private func showDropdownFromNotification() {
    NSApp.activate(ignoringOtherApps: true)
    store.menuDropdownPinned = true
    expandDropdown(activatePanel: true)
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
        self.scheduleHoverCollapseIfNeeded()
        return
      }
      self.collapseDropdown()
    }
    closeWorkItem = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.24, execute: work)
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
    guard let panel = dropdownPanel, panel.isVisible else { return }
    resizeWorkItem?.cancel()
    let effectiveCompact = store.menuDropdownCompact && !store.showSettings && !store.isGuideOpen
    if effectiveCompact {
      // Shrink path (OpenBotBar-style): let the shell spring down first,
      // then resize the panel to match once the animation settles, so the
      // panel edge never teleports or clips the content mid-animation.
      let work = DispatchWorkItem { [weak self] in
        guard let self, self.store.menuDropdownCompact, !self.store.showSettings, !self.store.isGuideOpen,
              let panel = self.dropdownPanel, panel.isVisible else { return }
        self.positionDropdown(panel)
      }
      resizeWorkItem = work
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.36, execute: work)
    } else {
      // Grow path: enlarge the panel first so the springing shell is never clipped.
      positionDropdown(panel)
    }
  }

  private func positionDropdown(_ panel: KeyablePanel, heightOverride: CGFloat? = nil) {
    let screen = statusItem.button?.window?.screen ?? NSScreen.main ?? NSScreen.screens.first
    let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

    let rawButtonFrame = statusItem.isVisible ? statusItem.button?.window?.frame : nil
    let buttonFrame: NSRect
    if let f = rawButtonFrame, f.width > 0, visible.intersects(NSRect(x: f.minX, y: f.minY - 10, width: f.width, height: f.height + 20)) {
      buttonFrame = f
    } else {
      buttonFrame = NSRect(x: visible.maxX - panelWidth / 2 - 12, y: visible.maxY, width: 108, height: 24)
    }

    let height = heightOverride ?? currentPanelHeight
    let rawX = buttonFrame.midX - panelWidth / 2
    let clampedX = max(visible.minX + 4, min(rawX, visible.maxX - panelWidth - 4))
    // Flush right against the bottom edge of the macOS menu bar so the notch emerges directly out of it!
    let topY = min(buttonFrame.minY + 1, visible.maxY + 1)
    let originY = topY - height

    store.menuAnchorWidth = max(96, buttonFrame.width + 20)
    panel.setFrame(
      NSRect(x: round(clampedX), y: round(originY), width: panelWidth, height: height),
      display: true,
      animate: false
    )
  }

  private func expandDropdown(activatePanel: Bool) {
    closeWorkItem?.cancel()
    hidePanelWorkItem?.cancel()
    openAnimWorkItem?.cancel()
    contentRevealWorkItem?.cancel()
    resizeWorkItem?.cancel()

    store.refresh()

    let panel = ensurePanel()
    let wasAlreadyShown = store.menuDropdownShown && panel.isVisible

    positionDropdown(panel)
    installOutsideClickMonitor()

    if wasAlreadyShown {
      if activatePanel { panel.makeKey() }
      return
    }

    // Ensure collapsed initial frame is laid out BEFORE triggering the spring unfurl
    store.menuDropdownShown = false
    store.menuContentRevealed = false
    panel.orderFront(nil)
    if activatePanel {
      panel.makeKey()
    }
    panel.contentView?.layoutSubtreeIfNeeded()

    // Stage 1 (next frame, 16ms): Liquid spring unfurl of the black glass shell out of the menu bar
    let openWork = DispatchWorkItem { [weak self] in
      guard let self else { return }
      withAnimation(.spring(response: 0.44, dampingFraction: 0.74, blendDuration: 0.1)) {
        self.store.menuDropdownShown = true
      }
    }
    openAnimWorkItem = openWork
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.016, execute: openWork)

    // Stage 2 (+75ms): Crisp unblur + glide-in of inner content inside the expanding shell
    let revealWork = DispatchWorkItem { [weak self] in
      guard let self, self.store.menuDropdownShown else { return }
      withAnimation(.spring(response: 0.36, dampingFraction: 0.80)) {
        self.store.menuContentRevealed = true
      }
    }
    contentRevealWorkItem = revealWork
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.085, execute: revealWork)
  }

  func collapseDropdown() {
    closeWorkItem?.cancel()
    openAnimWorkItem?.cancel()
    contentRevealWorkItem?.cancel()
    hidePanelWorkItem?.cancel()
    resizeWorkItem?.cancel()
    removeOutsideClickMonitor()

    // Stage 1: Quickly blur/fade content while shell smoothly retracts back into the menu bar
    withAnimation(.easeIn(duration: 0.14)) {
      store.menuContentRevealed = false
    }
    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
      store.menuDropdownShown = false
    }

    // Hide hit-test panel once retract spring finishes
    let hideWork = DispatchWorkItem { [weak self] in
      guard let self, !self.store.menuDropdownShown else { return }
      self.dropdownPanel?.orderOut(nil)
    }
    hidePanelWorkItem = hideWork
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.34, execute: hideWork)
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
        if event.keyCode == 53 {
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
  private var revealed: Bool { store.menuContentRevealed }

  private var auraColor: Color {
    if store.snapshot.errorMessage != nil { return .red }
    switch store.snapshot.level {
    case .normal: return Color(red: 0.18, green: 0.90, blue: 0.62)
    case .warning: return Color(red: 1.0, green: 0.66, blue: 0.20)
    case .critical: return Color(red: 1.0, green: 0.30, blue: 0.44)
    }
  }

  var body: some View {
    let isCompactNow = store.menuDropdownCompact && !store.showSettings && !store.isGuideOpen
    let isBlackGlass = store.popoverTheme == .blackGlass

    let earOpen: CGFloat = 14
    let earClosed: CGFloat = 7
    let botOpen: CGFloat = 22
    let botClosed: CGFloat = 10

    let openContentWidth: CGFloat = isCompactNow ? 356 : 388
    let openShellWidth: CGFloat = openContentWidth + earOpen * 2
    let closedShellWidth: CGFloat = max(116, store.menuAnchorWidth)

    let targetContentHeight: CGFloat = {
      if store.showSettings || store.isGuideOpen { return 538 }
      if isCompactNow { return 264 }
      return 552
    }()

    let shellWidth: CGFloat = shown ? openShellWidth : closedShellWidth
    let shellHeight: CGFloat = shown ? targetContentHeight : 10
    let currentEar: CGFloat = shown ? earOpen : earClosed
    let currentBot: CGFloat = shown ? botOpen : botClosed

    VStack(spacing: 0) {
      ZStack(alignment: .top) {
        // 1. Frosted Glass base
        GlassBackground(material: .hudWindow)

        // 2. Monochrome Obsidian Black Glass or Frosted Glass fill
        if isBlackGlass {
          LinearGradient(
            colors: [
              Color.black.opacity(0.92),
              Color(red: 0.02, green: 0.02, blue: 0.025).opacity(0.95),
            ],
            startPoint: .top,
            endPoint: .bottom
          )
          .allowsHitTesting(false)

          LinearGradient(
            colors: [
              Color.white.opacity(0.07),
              Color.clear,
            ],
            startPoint: .top,
            endPoint: UnitPoint(x: 0.5, y: 0.18)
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

        // 3. Inner UI Content (fades, unblurs, and glides in smoothly as shell unfolds)
        QuotaPopoverView(store: store)
          .frame(width: openContentWidth)
          .padding(.horizontal, earOpen)
          .opacity(revealed ? 1.0 : 0.0)
          .blur(radius: revealed ? 0.0 : 6.0)
          .scaleEffect(revealed ? 1.0 : 0.94, anchor: .top)
          .offset(y: revealed ? 0 : -10)
          .allowsHitTesting(revealed)
      }
      .frame(width: shellWidth, height: shellHeight, alignment: .top)
      .clipShape(DropNotchShape(topEarRadius: currentEar, bottomCornerRadius: currentBot))
      .overlay(
        DropNotchShape(topEarRadius: currentEar, bottomCornerRadius: currentBot)
          .stroke(
            LinearGradient(
              colors: isBlackGlass
                ? [
                    Color.clear,
                    Color.white.opacity(shown ? 0.16 : 0.04),
                    Color.white.opacity(shown ? 0.08 : 0.02),
                  ]
                : [
                    Color.clear,
                    Color.white.opacity(shown ? 0.36 : 0.08),
                    Color.white.opacity(shown ? 0.18 : 0.04),
                  ],
              startPoint: .top,
              endPoint: .bottom
            ),
            lineWidth: isBlackGlass ? 0.85 : 1.0
          )
      )
      .opacity(shown ? 1.0 : 0.0)
      .shadow(
        color: Color.black.opacity(shown ? (isBlackGlass ? 0.65 : 0.45) : 0.0),
        radius: shown ? 20 : 2,
        x: 0,
        y: shown ? 10 : 0
      )
      .animation(.spring(response: 0.44, dampingFraction: 0.74), value: shown)
      .animation(.spring(response: 0.36, dampingFraction: 0.78), value: revealed)
      .animation(.spring(response: 0.34, dampingFraction: 0.76), value: store.menuDropdownCompact)
      .animation(.spring(response: 0.32, dampingFraction: 0.78), value: store.showSettings)
      .animation(.spring(response: 0.32, dampingFraction: 0.78), value: store.isGuideOpen)
      .preferredColorScheme(.dark)

      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
  }
}
