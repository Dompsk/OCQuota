import AppKit
import OCQuotaCore
import SwiftUI

enum WidgetTheme: String, CaseIterable, Identifiable {
  case notchIsland = "notchIsland"
  case classic = "classic"
  case glassRing = "glassRing"
  case neonHUD = "neonHUD"

  var id: String { rawValue }

  var displayName: String {
    switch self {
    case .notchIsland: return "แบบ 1: Dynamic Notch (boring.notch)"
    case .classic: return "แบบ 2: คลาสสิก (Classic)"
    case .glassRing: return "แบบ 3: วงแหวนกระจก (Glass)"
    case .neonHUD: return "แบบ 4: ดาร์กนีออน (Neon HUD)"
    }
  }

  var shortName: String {
    switch self {
    case .notchIsland: return "Notch"
    case .classic: return "Classic"
    case .glassRing: return "Glass"
    case .neonHUD: return "Neon"
    }
  }

  func next() -> WidgetTheme {
    switch self {
    case .notchIsland: return .classic
    case .classic: return .glassRing
    case .glassRing: return .neonHUD
    case .neonHUD: return .notchIsland
    }
  }
}

// MARK: - Bouncy Tactile Button Style (boring.notch feel)

struct BouncyButtonStyle: ButtonStyle {
  var pressedScale: CGFloat = 0.88

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
      .opacity(configuration.isPressed ? 0.78 : 1.0)
      .animation(.spring(response: 0.22, dampingFraction: 0.60), value: configuration.isPressed)
  }
}

// MARK: - Dynamic Notch Silhouette (Concave top ears + smooth bottom corners)

struct NotchShape: Shape {
  var topCornerRadius: CGFloat
  var bottomCornerRadius: CGFloat

  var animatableData: AnimatablePair<CGFloat, CGFloat> {
    get { AnimatablePair(topCornerRadius, bottomCornerRadius) }
    set {
      topCornerRadius = newValue.first
      bottomCornerRadius = newValue.second
    }
  }

  func path(in rect: CGRect) -> Path {
    let topR = min(topCornerRadius, rect.width / 6, rect.height / 2)
    let botR = min(bottomCornerRadius, (rect.width - topR * 2) / 2, rect.height - topR)
    var path = Path()

    // Start at top-left outer tip
    path.move(to: CGPoint(x: rect.minX, y: rect.minY))
    // Concave top-left ear curving inward-down
    path.addQuadCurve(
      to: CGPoint(x: rect.minX + topR, y: rect.minY + topR),
      control: CGPoint(x: rect.minX + topR, y: rect.minY)
    )
    // Left vertical edge down to bottom-left corner
    path.addLine(to: CGPoint(x: rect.minX + topR, y: rect.maxY - botR))
    // Convex bottom-left rounded corner
    path.addQuadCurve(
      to: CGPoint(x: rect.minX + topR + botR, y: rect.maxY),
      control: CGPoint(x: rect.minX + topR, y: rect.maxY)
    )
    // Bottom horizontal edge
    path.addLine(to: CGPoint(x: rect.maxX - topR - botR, y: rect.maxY))
    // Convex bottom-right rounded corner
    path.addQuadCurve(
      to: CGPoint(x: rect.maxX - topR, y: rect.maxY - botR),
      control: CGPoint(x: rect.maxX - topR, y: rect.maxY)
    )
    // Right vertical edge up to top-right ear
    path.addLine(to: CGPoint(x: rect.maxX - topR, y: rect.minY + topR))
    // Concave top-right ear curving outward-up
    path.addQuadCurve(
      to: CGPoint(x: rect.maxX, y: rect.minY),
      control: CGPoint(x: rect.maxX - topR, y: rect.minY)
    )
    path.closeSubpath()
    return path
  }
}

struct GlassBackground: NSViewRepresentable {
  let material: NSVisualEffectView.Material

  init(material: NSVisualEffectView.Material = .hudWindow) {
    self.material = material
  }

  func makeNSView(context: Context) -> NSVisualEffectView {
    let view = NSVisualEffectView()
    view.material = material
    view.blendingMode = .behindWindow
    view.state = .active
    view.wantsLayer = true
    return view
  }

  func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
    nsView.material = material
    nsView.state = .active
  }
}

// MARK: - Widget & Notch Window Controller

@MainActor
final class WidgetWindowController: NSObject, NSWindowDelegate {
  private var panel: NSPanel?
  private unowned let store: UsageStore
  private var collapseWorkItem: DispatchWorkItem?

  private let xKey = "OCQuota.widgetOriginX"
  private let yKey = "OCQuota.widgetOriginY"

  static let notchClosedWidth: CGFloat = 314
  static let notchClosedHeight: CGFloat = 34
  static let notchExpandedWidth: CGFloat = 456
  static let notchExpandedHeight: CGFloat = 224
  static let notchCanvasWidth: CGFloat = 480
  static let notchCanvasHeight: CGFloat = 246

  init(store: UsageStore) {
    self.store = store
    super.init()
  }

  func sync() {
    if store.widgetVisible {
      show()
    } else {
      hide()
    }
  }

  func show() {
    if panel == nil {
      createPanel()
    }
    guard let panel else { return }
    applySettings()
    panel.orderFront(nil)
  }

  func hide() {
    collapseWorkItem?.cancel()
    panel?.orderOut(nil)
  }

  func applySettings() {
    guard let panel else { return }
    collapseWorkItem?.cancel()

    if store.widgetTheme == .notchIsland {
      panel.isMovableByWindowBackground = false
      panel.hasShadow = false
      panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + 3)
      panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
      panel.alphaValue = 1.0
      positionNotchPanel(panel, expanded: store.notchExpanded)
    } else {
      panel.isMovableByWindowBackground = true
      panel.hasShadow = true
      panel.alphaValue = CGFloat(store.widgetOpacity)
      applyDesktopLevel(to: panel)
      updateFloatingPanelSize(panel)
    }
  }

  func setNotchExpanded(_ expanded: Bool) {
    guard store.widgetTheme == .notchIsland, let panel else { return }
    collapseWorkItem?.cancel()

    if expanded {
      // Immediately expand the transparent hit-test panel so the spring morph renders smoothly at 120fps
      positionNotchPanel(panel, expanded: true)
      withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) {
        store.notchExpanded = true
      }
    } else {
      // Spring-shrink the notch view first, then shrink the hit-test panel once animation settles
      withAnimation(.spring(response: 0.30, dampingFraction: 0.80)) {
        store.notchExpanded = false
      }
      let item = DispatchWorkItem { [weak self, weak panel] in
        guard let self, let panel, !self.store.notchExpanded, self.store.widgetTheme == .notchIsland else { return }
        self.positionNotchPanel(panel, expanded: false)
      }
      collapseWorkItem = item
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.36, execute: item)
    }
  }

  private func positionNotchPanel(_ panel: NSPanel, expanded: Bool) {
    guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
    let frame = screen.frame
    let width = expanded ? Self.notchCanvasWidth : (Self.notchClosedWidth + 16)
    let height = expanded ? Self.notchCanvasHeight : (Self.notchClosedHeight + 6)
    let x = round(frame.midX - width / 2)
    let y = frame.maxY - height
    panel.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true, animate: false)
  }

  private func targetFloatingWidth() -> CGFloat {
    switch (store.widgetTheme, store.widgetCompact) {
    case (.notchIsland, _): return Self.notchCanvasWidth
    case (.classic, true): return 244
    case (.classic, false): return 296
    case (.glassRing, true): return 256
    case (.glassRing, false): return 308
    case (.neonHUD, true): return 264
    case (.neonHUD, false): return 316
    }
  }

  private func createPanel() {
    let hosting = NSHostingController(rootView: DesktopWidgetView(store: store))
    hosting.sizingOptions = [.intrinsicContentSize]
    hosting.view.wantsLayer = true
    hosting.view.layer?.backgroundColor = NSColor.clear.cgColor

    let panel = NSPanel(
      contentRect: NSRect(x: 0, y: 0, width: 320, height: 120),
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: false
    )
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hidesOnDeactivate = false
    panel.acceptsMouseMovedEvents = true
    panel.ignoresMouseEvents = false
    panel.contentViewController = hosting
    panel.delegate = self

    self.panel = panel
    if store.widgetTheme == .notchIsland {
      applySettings()
    } else {
      applyDesktopLevel(to: panel)
      updateFloatingPanelSize(panel)
      restoreOrDefaultOrigin(for: panel)
    }
  }

  private func applyDesktopLevel(to panel: NSPanel) {
    if store.widgetAlwaysOnTop {
      panel.level = .floating
      panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    } else {
      let desktopWidgetLevel = Int(CGWindowLevelForKey(.desktopIconWindow)) + 1
      panel.level = NSWindow.Level(rawValue: desktopWidgetLevel)
      panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    }
  }

  private func updateFloatingPanelSize(_ panel: NSPanel) {
    let w = targetFloatingWidth()
    panel.contentView?.layoutSubtreeIfNeeded()
    let fitting = panel.contentView?.fittingSize ?? NSSize(width: w, height: store.widgetCompact ? 110 : 250)
    // Add 14pt breathing room for hover scaleEffect animation so edges never clip
    let newSize = NSSize(width: w + 16, height: max(104, fitting.height))
    let oldFrame = panel.frame
    let newOriginY = oldFrame.maxY - newSize.height
    let targetRect = NSRect(origin: NSPoint(x: oldFrame.minX, y: newOriginY), size: newSize)
    if isOnAnyScreen(targetRect.origin, size: targetRect.size) {
      panel.setFrame(targetRect, display: true, animate: false)
    } else {
      panel.setFrame(NSRect(origin: .zero, size: newSize), display: false, animate: false)
      restoreOrDefaultOrigin(for: panel)
    }
  }

  private func restoreOrDefaultOrigin(for panel: NSPanel) {
    let defaults = UserDefaults.standard
    if defaults.object(forKey: xKey) != nil && defaults.object(forKey: yKey) != nil {
      let saved = NSPoint(x: defaults.double(forKey: xKey), y: defaults.double(forKey: yKey))
      if isOnAnyScreen(saved, size: panel.frame.size) {
        panel.setFrameOrigin(saved)
        return
      }
    }

    if let screen = NSScreen.main ?? NSScreen.screens.first {
      let visible = screen.visibleFrame
      let x = visible.maxX - panel.frame.width - 20
      let y = visible.maxY - panel.frame.height - 20
      panel.setFrameOrigin(NSPoint(x: x, y: y))
    }
  }

  private func isOnAnyScreen(_ origin: NSPoint, size: NSSize) -> Bool {
    let rect = NSRect(origin: origin, size: size)
    return NSScreen.screens.contains { $0.visibleFrame.intersects(rect) }
  }

  func windowDidMove(_ notification: Notification) {
    guard store.widgetTheme != .notchIsland, let panel else { return }
    UserDefaults.standard.set(Double(panel.frame.origin.x), forKey: xKey)
    UserDefaults.standard.set(Double(panel.frame.origin.y), forKey: yKey)
  }
}

// MARK: - Root Widget Switcher

struct DesktopWidgetView: View {
  @ObservedObject var store: UsageStore

  var body: some View {
    Group {
      switch store.widgetTheme {
      case .notchIsland:
        NotchIslandWidgetView(store: store)
      case .classic:
        ClassicWidgetView(store: store)
          .padding(8)
          .fixedSize()
      case .glassRing:
        GlassRingWidgetView(store: store)
          .padding(8)
          .fixedSize()
      case .neonHUD:
        NeonHUDWidgetView(store: store)
          .padding(8)
          .fixedSize()
      }
    }
  }
}

// MARK: - Style 1: Dynamic Notch Island (boring.notch style)

struct NotchIslandWidgetView: View {
  @ObservedObject var store: UsageStore

  private var snap: UsageSnapshot { store.snapshot }
  private var isOpen: Bool { store.notchExpanded }

  var body: some View {
    let accent = notchAccent(for: snap.level)
    let width: CGFloat = isOpen ? WidgetWindowController.notchExpandedWidth : WidgetWindowController.notchClosedWidth
    let height: CGFloat = isOpen ? WidgetWindowController.notchExpandedHeight : WidgetWindowController.notchClosedHeight
    let topEar: CGFloat = isOpen ? 16 : 9
    let botCorner: CGFloat = isOpen ? 24 : 14

    VStack(spacing: 0) {
      ZStack(alignment: .top) {
        NotchShape(topCornerRadius: topEar, bottomCornerRadius: botCorner)
          .fill(Color.black)
          .overlay(
            NotchShape(topCornerRadius: topEar, bottomCornerRadius: botCorner)
              .stroke(
                LinearGradient(
                  colors: [
                    Color.clear,
                    accent.primary.opacity(isOpen ? 0.38 : 0.14),
                    Color.white.opacity(isOpen ? 0.14 : 0.05),
                  ],
                  startPoint: .top,
                  endPoint: .bottom
                ),
                lineWidth: isOpen ? 1.0 : 0.6
              )
          )
          .shadow(
            color: Color.black.opacity(isOpen ? 0.55 : 0.25),
            radius: isOpen ? 18 : 4,
            x: 0,
            y: isOpen ? 10 : 2
          )

        // Subtle ambient top-bottom radial glow when expanded
        if isOpen {
          NotchShape(topCornerRadius: topEar, bottomCornerRadius: botCorner)
            .fill(
              RadialGradient(
                colors: [accent.primary.opacity(0.14), Color.clear],
                center: .bottomLeading,
                startRadius: 10,
                endRadius: 240
              )
            )
            .allowsHitTesting(false)
            .transition(.opacity)
        }

        VStack(spacing: 0) {
          // Top Notch Wing Bar (always aligns left & right around the MacBook webcam notch)
          notchTopWings(accent: accent)
            .frame(height: WidgetWindowController.notchClosedHeight)
            .contentShape(Rectangle())
            .onTapGesture {
              store.toggleNotchPin()
            }

          // Expanded Dynamic Island Content
          if isOpen {
            expandedNotchBody(accent: accent)
              .padding(.horizontal, 22)
              .padding(.top, 6)
              .padding(.bottom, 14)
              .transition(
                .asymmetric(
                  insertion: .opacity.combined(with: .scale(scale: 0.94, anchor: .top)),
                  removal: .opacity
                )
              )
          }
        }
      }
      .frame(width: width, height: height, alignment: .top)
      .onHover { hovering in
        store.handleNotchHover(hovering)
      }
      .animation(.spring(response: 0.38, dampingFraction: 0.72), value: isOpen)
      .animation(.spring(response: 0.45, dampingFraction: 0.8), value: snap.remainingPercent)

      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .preferredColorScheme(.dark)
  }

  private func notchTopWings(accent: (primary: Color, secondary: Color)) -> some View {
    HStack(spacing: 0) {
      // Left Wing (to the left of the physical MacBook Air camera notch)
      HStack(spacing: 5) {
        ZStack {
          Circle()
            .fill(accent.primary.opacity(0.35))
            .frame(width: 11, height: 11)
          Circle()
            .fill(snap.errorMessage != nil ? Color.red : accent.primary)
            .frame(width: 6, height: 6)
        }
        Text("OC")
          .font(.system(size: 11, weight: .bold, design: .rounded))
          .foregroundStyle(.white.opacity(0.92))
        if isOpen && !snap.modelName.isEmpty {
          Text(snap.modelName)
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(.white.opacity(0.62))
            .lineLimit(1)
            .padding(.horizontal, 6)
            .padding(.vertical, 1.5)
            .background(Color.white.opacity(0.10), in: Capsule())
        }
      }
      .padding(.leading, isOpen ? 24 : 16)

      Spacer(minLength: isOpen ? 16 : 168)

      // Right Wing (to the right of the physical MacBook Air camera notch)
      if isOpen {
        HStack(spacing: 8) {
          Button {
            store.toggleNotchPin()
          } label: {
            Image(systemName: store.notchPinnedOpen ? "lock.fill" : "lock.open")
              .font(.system(size: 10, weight: .semibold))
              .foregroundStyle(store.notchPinnedOpen ? .orange : .white.opacity(0.55))
          }
          .buttonStyle(BouncyButtonStyle())
          .help(store.notchPinnedOpen ? "ล็อกเปิดค้างอยู่ (คลิกเพื่อปลดล็อก)" : "คลิกเพื่อล็อกเปิดค้าง")

          Button {
            store.cycleWidgetTheme()
          } label: {
            Image(systemName: "paintbrush.pointed.fill")
              .font(.system(size: 10, weight: .semibold))
              .foregroundStyle(accent.primary)
          }
          .buttonStyle(BouncyButtonStyle())
          .help("สลับสไตล์วิดเจ็ต")

          Button {
            store.refresh()
          } label: {
            Image(systemName: "arrow.clockwise")
              .font(.system(size: 10, weight: .medium))
              .foregroundStyle(.white.opacity(0.65))
          }
          .buttonStyle(BouncyButtonStyle())
          .disabled(store.isRefreshing)
          .help("รีเฟรชตอนนี้")

          Button {
            store.setWidgetVisible(false)
          } label: {
            Image(systemName: "xmark")
              .font(.system(size: 10, weight: .medium))
              .foregroundStyle(.white.opacity(0.55))
          }
          .buttonStyle(BouncyButtonStyle())
          .help("ซ่อนวิดเจ็ต")
        }
        .padding(.trailing, 24)
      } else {
        HStack(spacing: 4) {
          if snap.limit > 0 {
            Text("\(snap.remainingPercent)%")
              .font(.system(size: 11.5, weight: .bold, design: .rounded))
              .foregroundStyle(accent.primary)
              .monospacedDigit()
          } else {
            Text(snap.errorMessage != nil ? "!" : "—")
              .font(.system(size: 11, weight: .bold))
              .foregroundStyle(snap.errorMessage != nil ? .red : .white.opacity(0.6))
          }
        }
        .padding(.trailing, 16)
      }
    }
  }

  private func expandedNotchBody(accent: (primary: Color, secondary: Color)) -> some View {
    VStack(spacing: 10) {
      HStack(alignment: .center, spacing: 14) {
        // Left: Circular Ring + Context Tokens
        HStack(spacing: 12) {
          ZStack {
            Circle()
              .stroke(Color.white.opacity(0.12), lineWidth: 6.5)
            Circle()
              .trim(from: 0, to: Double(max(0, min(100, snap.remainingPercent))) / 100.0)
              .stroke(
                AngularGradient(
                  gradient: Gradient(colors: [accent.secondary, accent.primary, accent.secondary]),
                  center: .center,
                  startAngle: .degrees(-90),
                  endAngle: .degrees(270)
                ),
                style: StrokeStyle(lineWidth: 6.5, lineCap: .round)
              )
              .rotationEffect(.degrees(-90))
              .shadow(color: accent.primary.opacity(0.55), radius: 6)

            Text("\(snap.remainingPercent)%")
              .font(.system(size: 15, weight: .bold, design: .rounded))
              .foregroundStyle(accent.primary)
              .monospacedDigit()
          }
          .frame(width: 60, height: 60)

          VStack(alignment: .leading, spacing: 3) {
            Text("เหลือใช้ได้")
              .font(.system(size: 9.5, weight: .medium))
              .foregroundStyle(.white.opacity(0.5))

            if snap.limit > 0 {
              Text(ContextMath.grouped(snap.remaining))
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()

              Text("ใช้ \(ContextMath.compactCount(snap.used)) / \(ContextMath.compactCount(snap.limit))")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.6))
                .monospacedDigit()

              if let tok = snap.lastTokens, let hit = ContextMath.cacheHitPercent(tokens: tok), hit > 0 {
                Text("Cache Hit \(hit)%")
                  .font(.system(size: 9, weight: .semibold))
                  .foregroundStyle(.mint)
              }
            } else {
              Text(snap.detail)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(2)
            }
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)

        // Right: Compact Telemetry Pills (Quota/Today + Antigravity)
        VStack(alignment: .leading, spacing: 6) {
          notchMiniCard(
            icon: "network",
            iconColor: .cyan,
            title: rightTopMetric.title,
            value: rightTopMetric.value,
            sub: rightTopMetric.sub
          )

          notchMiniCard(
            icon: "sparkles",
            iconColor: Color(red: 0.56, green: 0.62, blue: 1.0),
            title: "Antigravity · \(store.agSelectedModel)",
            value: store.agManualRemainingPercent.map { "\($0)%" } ?? (store.agStatus.isResetDue ? "พร้อม" : "5h"),
            sub: "↻ \(shortReset(store.agStatus.resetText))"
          )
        }
        .frame(width: 196)
      }

      // Bottom interactive action bar
      HStack(spacing: 7) {
        if !snap.sessionName.isEmpty {
          Text(snap.sessionName)
            .font(.system(size: 10))
            .foregroundStyle(.white.opacity(0.52))
            .lineLimit(1)
            .truncationMode(.tail)
        }

        Spacer(minLength: 4)

        Button {
          store.copyCompactCommand()
        } label: {
          HStack(spacing: 3) {
            Image(systemName: store.copiedCompact ? "checkmark" : "doc.on.doc")
              .font(.system(size: 9, weight: .semibold))
            Text(store.copiedCompact ? "คัดลอกแล้ว" : "/compact")
              .font(.system(size: 10, weight: .semibold))
          }
          .foregroundStyle(store.copiedCompact ? .black : .white.opacity(0.9))
          .padding(.horizontal, 8)
          .padding(.vertical, 4)
          .background(
            store.copiedCompact ? Color.green : Color.white.opacity(0.12),
            in: Capsule()
          )
        }
        .buttonStyle(BouncyButtonStyle())

        Button {
          store.startAntigravity5hWindow()
        } label: {
          HStack(spacing: 3) {
            Image(systemName: "timer")
              .font(.system(size: 9, weight: .semibold))
            Text("AG +5h")
              .font(.system(size: 10, weight: .semibold))
          }
          .foregroundStyle(.white.opacity(0.9))
          .padding(.horizontal, 8)
          .padding(.vertical, 4)
          .background(Color.indigo.opacity(0.45), in: Capsule())
        }
        .buttonStyle(BouncyButtonStyle())
      }
    }
  }

  private func notchMiniCard(
    icon: String,
    iconColor: Color,
    title: String,
    value: String,
    sub: String
  ) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack(spacing: 4) {
        Image(systemName: icon)
          .font(.system(size: 9, weight: .semibold))
          .foregroundStyle(iconColor)
        Text(title)
          .font(.system(size: 9.5, weight: .medium))
          .foregroundStyle(.white.opacity(0.7))
          .lineLimit(1)
        Spacer(minLength: 2)
        Text(value)
          .font(.system(size: 10, weight: .bold, design: .rounded))
          .foregroundStyle(.white)
          .monospacedDigit()
      }
      Text(sub)
        .font(.system(size: 9))
        .foregroundStyle(.white.opacity(0.5))
        .lineLimit(1)
        .truncationMode(.tail)
        .monospacedDigit()
    }
    .padding(.horizontal, 8)
    .padding(.vertical, 6)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
  }

  private var rightTopMetric: (title: String, value: String, sub: String) {
    if let first = snap.quotaMeters.first {
      return ("Go \(first.label)", "\(first.remainingPercent)%", "↻ \(shortReset(first.resetText))")
    }
    if let orCard = snap.providers.first(where: { $0.id == "openrouter" && $0.isOnline }) {
      let val = orCard.progressRemainingPercent.map { "\($0)%" } ?? orCard.statusBadge
      let sub = orCard.resetText.map { "↻ \(shortReset($0))" } ?? orCard.primaryMetric
      return ("OpenRouter", val, sub)
    }
    if let daily = snap.dailyUsage {
      return ("วันนี้", "\(ContextMath.compactCount(daily.tokens.totalTokens))", "↻ 00:00 · \(shortReset(daily.resetText))")
    }
    return ("OpenCode", "พร้อม", "Live HTTP")
  }

  private func shortReset(_ text: String) -> String {
    if let range = text.range(of: "อีก ") {
      return String(text[range.lowerBound...])
    }
    return text
  }

  private func notchAccent(for level: UsageLevel) -> (primary: Color, secondary: Color) {
    switch level {
    case .normal: return (Color(red: 0.22, green: 0.92, blue: 0.60), Color(red: 0.16, green: 0.78, blue: 0.94))
    case .warning: return (Color(red: 1.0, green: 0.70, blue: 0.20), Color(red: 1.0, green: 0.48, blue: 0.22))
    case .critical: return (Color(red: 1.0, green: 0.32, blue: 0.44), Color(red: 0.95, green: 0.20, blue: 0.56))
    }
  }
}

// MARK: - Style 2: Classic (Original Minimal Frosted Card + Hover/Press Spring)

struct ClassicWidgetView: View {
  @ObservedObject var store: UsageStore

  private var snap: UsageSnapshot { store.snapshot }

  var body: some View {
    ZStack {
      GlassBackground(material: .hudWindow)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

      VStack(alignment: .leading, spacing: store.widgetCompact ? 7 : 10) {
        topBar

        if store.widgetCompact {
          compactBody
        } else {
          expandedBody
        }
      }
      .padding(store.widgetCompact ? 11 : 14)
    }
    .frame(width: store.widgetCompact ? 244 : 296)
    .overlay(
      RoundedRectangle(cornerRadius: 18, style: .continuous)
        .strokeBorder(
          Color.white.opacity(store.widgetHovered ? 0.34 : 0.18),
          lineWidth: store.widgetHovered ? 1.2 : 1.0
        )
    )
    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    .scaleEffect(store.widgetHovered ? 1.02 : 1.0)
    .onHover { hovering in
      store.setWidgetHovered(hovering)
    }
    .animation(.spring(response: 0.30, dampingFraction: 0.70), value: store.widgetHovered)
    .animation(.spring(response: 0.35, dampingFraction: 0.76), value: store.widgetCompact)
  }

  private var topBar: some View {
    HStack(spacing: 6) {
      Circle()
        .fill(statusDotColor)
        .frame(width: 7, height: 7)

      Text(store.widgetCompact ? (snap.modelName.isEmpty ? "OCQuota" : snap.modelName) : "OCQuota")
        .font(.caption.weight(.semibold))
        .lineLimit(1)

      if !store.widgetCompact && !snap.modelName.isEmpty {
        Text(snap.modelName)
          .font(.caption2)
          .foregroundStyle(.secondary)
          .lineLimit(1)
          .padding(.horizontal, 5)
          .padding(.vertical, 1)
          .background(Color.primary.opacity(0.08), in: Capsule())
      }

      Spacer(minLength: 4)

      WidgetControlStrip(store: store, tint: levelColor(snap.level), darkStyle: false)
    }
  }

  private var compactBody: some View {
    VStack(alignment: .leading, spacing: 6) {
      if snap.limit > 0 {
        HStack(alignment: .firstTextBaseline) {
          Text(ContextMath.grouped(snap.remaining))
            .font(.title3.bold())
            .foregroundStyle(levelColor(snap.level))
            .monospacedDigit()
          Text("เหลือ")
            .font(.caption2)
            .foregroundStyle(.secondary)
          Spacer()
          Text("\(snap.remainingPercent)%")
            .font(.headline.bold())
            .foregroundStyle(levelColor(snap.level))
            .monospacedDigit()
        }

        widgetProgressBar(
          ratio: Double(snap.used) / Double(max(1, snap.limit)),
          tint: levelColor(snap.level)
        )

        HStack(spacing: 4) {
          if let resetLine = compactResetLine {
            Image(systemName: "clock.arrow.circlepath")
              .font(.system(size: 9))
              .foregroundStyle(.secondary)
            Text(resetLine)
              .font(.caption2)
              .foregroundStyle(.secondary)
              .lineLimit(1)
              .monospacedDigit()
          }
          Spacer()
        }
      } else {
        Text(snap.detail)
          .font(.caption)
          .foregroundStyle(.secondary)
          .lineLimit(2)
      }
    }
  }

  private var expandedBody: some View {
    VStack(alignment: .leading, spacing: 9) {
      if snap.limit > 0 {
        VStack(alignment: .leading, spacing: 5) {
          HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 1) {
              Text("Context เหลือใช้ได้")
                .font(.caption2)
                .foregroundStyle(.secondary)
              HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(ContextMath.grouped(snap.remaining))
                  .font(.title2.bold())
                  .foregroundStyle(levelColor(snap.level))
                  .monospacedDigit()
                Text("tokens")
                  .font(.caption2)
                  .foregroundStyle(.secondary)
              }
            }
            Spacer()
            Text("\(snap.remainingPercent)%")
              .font(.title3.bold())
              .foregroundStyle(levelColor(snap.level))
              .monospacedDigit()
          }

          widgetProgressBar(
            ratio: Double(snap.used) / Double(max(1, snap.limit)),
            tint: levelColor(snap.level)
          )

          HStack {
            Text("ใช้ไป \(ContextMath.compactCount(snap.used)) / \(ContextMath.compactCount(snap.limit))")
              .font(.caption2)
              .foregroundStyle(.secondary)
              .monospacedDigit()
            Spacer()
            Text(snap.sessionName)
              .font(.caption2)
              .foregroundStyle(.secondary)
              .lineLimit(1)
              .truncationMode(.tail)
          }
        }
      } else {
        Text(snap.detail)
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      Divider().opacity(0.35)

      VStack(alignment: .leading, spacing: 5) {
        if let firstQuota = snap.quotaMeters.first {
          infoRow(
            icon: "gauge.with.dots.needle.67percent",
            title: "โควต้า \(firstQuota.label)",
            value: firstQuota.remainingText,
            sub: "รีเซ็ต: \(firstQuota.resetText)"
          )
        } else if let orProvider = snap.providers.first(where: { $0.id == "openrouter" && $0.isOnline }) {
          infoRow(
            icon: "network",
            title: "OpenRouter",
            value: orProvider.progressRemainingPercent.map { "เหลือ \($0)%" } ?? orProvider.statusBadge,
            sub: orProvider.resetText ?? orProvider.primaryMetric
          )
        }

        if let daily = snap.dailyUsage {
          infoRow(
            icon: "clock.arrow.circlepath",
            title: "วันนี้ (\(daily.prompts) prompts)",
            value: "\(ContextMath.compactCount(daily.tokens.totalTokens)) tok",
            sub: "รีเซ็ต 00:00 · \(daily.resetText)"
          )
        }

        if store.agStatus.resetAt != nil || snap.antigravityActivity.isRunning {
          let agVal = store.agManualRemainingPercent.map { "เหลือ \($0)%" }
            ?? (store.agStatus.isResetDue ? "พร้อมใช้" : store.agSelectedModel)
          infoRow(
            icon: "sparkles",
            title: "Antigravity · \(store.agSelectedModel)",
            value: agVal,
            sub: "รีเซ็ต: \(store.agStatus.resetText)"
          )
        }

        HStack(spacing: 4) {
          Image(systemName: "arrow.counterclockwise")
            .font(.system(size: 9))
            .foregroundStyle(.secondary)
          Text("Reset context: ใหม่ หรือ /compact")
            .font(.caption2)
            .foregroundStyle(.secondary)
          Spacer()
          Text(store.widgetAlwaysOnTop ? "ลอยทับ" : "Desktop")
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(.secondary)
        }
      }
    }
  }

  private func infoRow(icon: String, title: String, value: String, sub: String) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack(spacing: 5) {
        Image(systemName: icon)
          .font(.system(size: 10))
          .foregroundStyle(.secondary)
        Text(title)
          .font(.caption2.weight(.medium))
        Spacer()
        Text(value)
          .font(.caption2.weight(.semibold))
          .monospacedDigit()
      }
      Text(sub)
        .font(.system(size: 10))
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .truncationMode(.tail)
        .monospacedDigit()
    }
  }

  private var compactResetLine: String? {
    if let firstQuota = snap.quotaMeters.first {
      return "รีเซ็ต: \(firstQuota.resetText)"
    }
    if let daily = snap.dailyUsage {
      return "วันนี้ \(ContextMath.compactCount(daily.tokens.totalTokens)) · รีเซ็ต \(daily.resetText)"
    }
    return nil
  }

  private var statusDotColor: Color {
    if snap.errorMessage != nil { return .red }
    switch snap.sessionStatus {
    case .active: return .green
    case .recent: return .blue
    case .none: return .secondary
    }
  }

  private func levelColor(_ level: UsageLevel) -> Color {
    switch level {
    case .normal: return .green
    case .warning: return .orange
    case .critical: return .red
    }
  }

  private func widgetProgressBar(ratio: Double, tint: Color) -> some View {
    let clamped = max(0.0, min(1.0, ratio))
    return GeometryReader { geo in
      ZStack(alignment: .leading) {
        Capsule()
          .fill(Color.primary.opacity(0.14))
        Capsule()
          .fill(tint)
          .frame(width: max(clamped > 0 ? 4 : 0, geo.size.width * clamped))
          .animation(.spring(response: 0.45, dampingFraction: 0.78), value: clamped)
      }
    }
    .frame(height: 5)
  }
}

// MARK: - Style 3: Glass Ring (Apple Sonoma / visionOS Glass + Hover/Press Spring)

struct GlassRingWidgetView: View {
  @ObservedObject var store: UsageStore

  private var snap: UsageSnapshot { store.snapshot }

  var body: some View {
    let accent = accentColors(for: snap.level)
    let cornerRadius: CGFloat = 22

    ZStack {
      GlassBackground(material: .hudWindow)

      RadialGradient(
        colors: [accent.primary.opacity(store.widgetHovered ? 0.30 : 0.22), Color.clear],
        center: .topLeading,
        startRadius: 8,
        endRadius: 210
      )
      .allowsHitTesting(false)

      VStack(alignment: .leading, spacing: store.widgetCompact ? 8 : 12) {
        headerBar(accent: accent.primary)

        if store.widgetCompact {
          compactRingBody(accent: accent)
        } else {
          expandedRingBody(accent: accent)
        }
      }
      .padding(store.widgetCompact ? 12 : 15)
    }
    .frame(width: store.widgetCompact ? 256 : 308)
    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    .overlay(
      RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        .strokeBorder(
          LinearGradient(
            colors: [
              Color.white.opacity(store.widgetHovered ? 0.50 : 0.36),
              accent.primary.opacity(store.widgetHovered ? 0.26 : 0.10),
              Color.white.opacity(0.06),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          ),
          lineWidth: store.widgetHovered ? 1.2 : 1.0
        )
    )
    .scaleEffect(store.widgetHovered ? 1.02 : 1.0)
    .onHover { hovering in
      store.setWidgetHovered(hovering)
    }
    .animation(.spring(response: 0.30, dampingFraction: 0.70), value: store.widgetHovered)
    .animation(.spring(response: 0.35, dampingFraction: 0.76), value: store.widgetCompact)
  }

  private func headerBar(accent: Color) -> some View {
    HStack(spacing: 6) {
      ZStack {
        Circle()
          .fill(statusDotColor.opacity(0.35))
          .frame(width: 11, height: 11)
        Circle()
          .fill(statusDotColor)
          .frame(width: 6, height: 6)
      }

      Text("OCQuota")
        .font(.system(size: 12, weight: .semibold, design: .rounded))

      if !snap.modelName.isEmpty {
        Text(snap.modelName)
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(.secondary)
          .lineLimit(1)
          .padding(.horizontal, 6)
          .padding(.vertical, 2)
          .background(Color.white.opacity(0.08), in: Capsule())
      }

      Spacer(minLength: 4)

      WidgetControlStrip(store: store, tint: accent, darkStyle: false)
    }
  }

  private func compactRingBody(accent: (primary: Color, secondary: Color)) -> some View {
    HStack(spacing: 12) {
      ringGauge(
        progress: Double(snap.remainingPercent) / 100.0,
        percent: snap.remainingPercent,
        size: 46,
        lineWidth: 5.5,
        accent: accent
      )

      VStack(alignment: .leading, spacing: 3) {
        if snap.limit > 0 {
          HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(ContextMath.grouped(snap.remaining))
              .font(.system(size: 17, weight: .bold, design: .rounded))
              .monospacedDigit()
            Text("เหลือ")
              .font(.system(size: 10, weight: .medium))
              .foregroundStyle(.secondary)
          }
          Text("ใช้ไป \(ContextMath.compactCount(snap.used)) / \(ContextMath.compactCount(snap.limit))")
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
            .monospacedDigit()
          if let reset = shortResetSummary {
            HStack(spacing: 3) {
              Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 9))
                .foregroundStyle(accent.primary)
              Text(reset)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .monospacedDigit()
            }
          }
        } else {
          Text(snap.detail)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(2)
        }
      }
      Spacer(minLength: 0)
    }
  }

  private func expandedRingBody(accent: (primary: Color, secondary: Color)) -> some View {
    VStack(alignment: .leading, spacing: 11) {
      if snap.limit > 0 {
        HStack(spacing: 14) {
          ringGauge(
            progress: Double(snap.remainingPercent) / 100.0,
            percent: snap.remainingPercent,
            size: 68,
            lineWidth: 7.5,
            accent: accent
          )

          VStack(alignment: .leading, spacing: 3) {
            Text("Context เหลือใช้ได้")
              .font(.system(size: 10, weight: .medium))
              .foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
              Text(ContextMath.grouped(snap.remaining))
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .monospacedDigit()
              Text("tok")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
            }

            Text("ใช้ไป \(ContextMath.grouped(snap.used)) / \(ContextMath.compactCount(snap.limit))")
              .font(.system(size: 10.5))
              .foregroundStyle(.secondary)
              .monospacedDigit()

            if !snap.sessionName.isEmpty {
              HStack(spacing: 3) {
                Image(systemName: "bubble.left.fill")
                  .font(.system(size: 8))
                  .foregroundStyle(accent.primary.opacity(0.85))
                Text(snap.sessionName)
                  .font(.system(size: 10))
                  .foregroundStyle(.secondary)
                  .lineLimit(1)
                  .truncationMode(.tail)
              }
            }
          }
          Spacer(minLength: 0)
        }
      } else {
        Text(snap.detail)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }

      HStack(spacing: 8) {
        glassTile(
          icon: quotaTileInfo.icon,
          iconColor: quotaTileInfo.color,
          title: quotaTileInfo.title,
          value: quotaTileInfo.value,
          sub: quotaTileInfo.sub
        )

        if let daily = snap.dailyUsage {
          glassTile(
            icon: "flame.fill",
            iconColor: .orange,
            title: "วันนี้ (\(daily.prompts)p)",
            value: "\(ContextMath.compactCount(daily.tokens.totalTokens)) tok",
            sub: "↻ \(compactTimeOnly(daily.resetText))"
          )
        } else {
          glassTile(
            icon: "arrow.counterclockwise",
            iconColor: .blue,
            title: "Reset Context",
            value: "/compact",
            sub: "หรือเริ่ม Session ใหม่"
          )
        }
      }

      if store.agStatus.resetAt != nil || snap.antigravityActivity.isRunning {
        HStack(spacing: 6) {
          Image(systemName: "sparkles")
            .font(.system(size: 9.5, weight: .semibold))
            .foregroundStyle(.indigo)
          Text("Antigravity · \(store.agSelectedModel)")
            .font(.system(size: 10, weight: .semibold))
            .lineLimit(1)
          Spacer(minLength: 4)
          if let pct = store.agManualRemainingPercent {
            Text("\(pct)%")
              .font(.system(size: 10, weight: .bold, design: .rounded))
              .foregroundStyle(pct <= 25 ? .orange : .mint)
              .monospacedDigit()
          }
          Text("↻ \(compactTimeOnly(store.agStatus.resetText))")
            .font(.system(size: 9.5))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .monospacedDigit()
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(Color.indigo.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
          RoundedRectangle(cornerRadius: 10, style: .continuous)
            .strokeBorder(Color.indigo.opacity(0.28), lineWidth: 0.75)
        )
      }

      HStack(spacing: 5) {
        Image(systemName: "arrow.counterclockwise")
          .font(.system(size: 9))
          .foregroundStyle(.secondary)
        Text("Reset context: เริ่มใหม่ หรือ /compact")
          .font(.system(size: 10))
          .foregroundStyle(.secondary)
          .lineLimit(1)
        Spacer()
        Text(store.widgetAlwaysOnTop ? "Float" : "Desktop")
          .font(.system(size: 9, weight: .semibold, design: .rounded))
          .foregroundStyle(.secondary)
          .padding(.horizontal, 5)
          .padding(.vertical, 1.5)
          .background(Color.white.opacity(0.08), in: Capsule())
      }
    }
  }

  private func ringGauge(
    progress: Double,
    percent: Int,
    size: CGFloat,
    lineWidth: CGFloat,
    accent: (primary: Color, secondary: Color)
  ) -> some View {
    let clamped = max(0.0, min(1.0, progress))
    return ZStack {
      Circle()
        .stroke(Color.primary.opacity(0.12), lineWidth: lineWidth)

      Circle()
        .trim(from: 0, to: clamped)
        .stroke(
          AngularGradient(
            gradient: Gradient(colors: [accent.secondary, accent.primary, accent.secondary]),
            center: .center,
            startAngle: .degrees(-90),
            endAngle: .degrees(270)
          ),
          style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
        )
        .rotationEffect(.degrees(-90))
        .shadow(color: accent.primary.opacity(0.45), radius: 5, x: 0, y: 0)
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: clamped)

      Text("\(percent)%")
        .font(.system(size: size * 0.27, weight: .bold, design: .rounded))
        .foregroundStyle(accent.primary)
        .monospacedDigit()
    }
    .frame(width: size, height: size)
  }

  private func glassTile(
    icon: String,
    iconColor: Color,
    title: String,
    value: String,
    sub: String
  ) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(spacing: 4) {
        Image(systemName: icon)
          .font(.system(size: 9.5, weight: .semibold))
          .foregroundStyle(iconColor)
        Text(title)
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }

      Text(value)
        .font(.system(size: 13, weight: .bold, design: .rounded))
        .lineLimit(1)
        .monospacedDigit()

      Text(sub)
        .font(.system(size: 9.5))
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .truncationMode(.tail)
        .monospacedDigit()
    }
    .padding(9)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    .overlay(
      RoundedRectangle(cornerRadius: 12, style: .continuous)
        .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
    )
  }

  private var quotaTileInfo: (icon: String, color: Color, title: String, value: String, sub: String) {
    if let first = snap.quotaMeters.first {
      return (
        "gauge.with.dots.needle.67percent",
        first.remainingPercent <= 30 ? .orange : .mint,
        "Go \(first.label)",
        "เหลือ \(first.remainingPercent)%",
        "↻ \(compactTimeOnly(first.resetText))"
      )
    }
    if let orCard = snap.providers.first(where: { $0.id == "openrouter" && $0.isOnline }) {
      let val = orCard.progressRemainingPercent.map { "เหลือ \($0)%" } ?? orCard.statusBadge
      let sub = orCard.resetText.map { "↻ \(compactTimeOnly($0))" } ?? orCard.primaryMetric
      return ("network", .cyan, "OpenRouter", val, sub)
    }
    return ("sparkles", .mint, "โควต้าบัญชี", "Free/API", "ยังไม่เชื่อม Go")
  }

  private var shortResetSummary: String? {
    if let first = snap.quotaMeters.first {
      return "รีเซ็ต \(compactTimeOnly(first.resetText))"
    }
    if let daily = snap.dailyUsage {
      return "วันนี้ \(ContextMath.compactCount(daily.tokens.totalTokens)) · ↻ 00:00"
    }
    return nil
  }

  private var statusDotColor: Color {
    if snap.errorMessage != nil { return .red }
    switch snap.sessionStatus {
    case .active: return .green
    case .recent: return .cyan
    case .none: return .secondary
    }
  }

  private func accentColors(for level: UsageLevel) -> (primary: Color, secondary: Color) {
    switch level {
    case .normal: return (Color(red: 0.22, green: 0.88, blue: 0.56), Color(red: 0.16, green: 0.76, blue: 0.85))
    case .warning: return (Color(red: 1.0, green: 0.67, blue: 0.20), Color(red: 1.0, green: 0.48, blue: 0.22))
    case .critical: return (Color(red: 1.0, green: 0.34, blue: 0.42), Color(red: 0.95, green: 0.22, blue: 0.52))
    }
  }

  private func compactTimeOnly(_ text: String) -> String {
    if let range = text.range(of: "อีก ") {
      return String(text[range.lowerBound...])
    }
    return text
  }
}

// MARK: - Style 4: Neon HUD (Dark Developer Telemetry + Hover/Press Spring)

struct NeonHUDWidgetView: View {
  @ObservedObject var store: UsageStore

  private var snap: UsageSnapshot { store.snapshot }

  private let bgTop = Color(red: 0.06, green: 0.08, blue: 0.12)
  private let bgBottom = Color(red: 0.09, green: 0.11, blue: 0.17)
  private let cardBg = Color(red: 0.12, green: 0.15, blue: 0.22).opacity(0.82)

  var body: some View {
    let neon = neonPalette(for: snap.level)
    let cornerRadius: CGFloat = 18

    ZStack {
      LinearGradient(
        colors: [bgTop.opacity(0.95), bgBottom.opacity(0.96)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )

      RadialGradient(
        colors: [neon.primary.opacity(store.widgetHovered ? 0.26 : 0.18), Color.clear],
        center: .topTrailing,
        startRadius: 4,
        endRadius: 200
      )
      .allowsHitTesting(false)

      VStack(alignment: .leading, spacing: store.widgetCompact ? 8 : 11) {
        hudHeader(neon: neon)

        if store.widgetCompact {
          compactHUDBody(neon: neon)
        } else {
          expandedHUDBody(neon: neon)
        }
      }
      .padding(store.widgetCompact ? 12 : 14)
    }
    .frame(width: store.widgetCompact ? 264 : 316)
    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    .overlay(
      RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        .strokeBorder(
          LinearGradient(
            colors: [
              neon.primary.opacity(store.widgetHovered ? 0.75 : 0.55),
              Color.white.opacity(0.12),
              neon.secondary.opacity(store.widgetHovered ? 0.48 : 0.30),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          ),
          lineWidth: store.widgetHovered ? 1.3 : 1.1
        )
    )
    .scaleEffect(store.widgetHovered ? 1.02 : 1.0)
    .onHover { hovering in
      store.setWidgetHovered(hovering)
    }
    .animation(.spring(response: 0.30, dampingFraction: 0.70), value: store.widgetHovered)
    .animation(.spring(response: 0.35, dampingFraction: 0.76), value: store.widgetCompact)
    .preferredColorScheme(.dark)
  }

  private func hudHeader(neon: (primary: Color, secondary: Color)) -> some View {
    HStack(spacing: 6) {
      HStack(spacing: 4) {
        Circle()
          .fill(snap.errorMessage != nil ? Color.red : neon.primary)
          .frame(width: 6, height: 6)
          .shadow(color: neon.primary.opacity(0.8), radius: 3)
        Text(snap.sessionStatus == .active ? "LIVE" : "HUD")
          .font(.system(size: 9, weight: .heavy, design: .monospaced))
          .foregroundStyle(neon.primary)
      }
      .padding(.horizontal, 6)
      .padding(.vertical, 2)
      .background(neon.primary.opacity(0.14), in: Capsule())

      if !snap.modelName.isEmpty {
        Text(snap.modelName)
          .font(.system(size: 11, weight: .semibold, design: .monospaced))
          .foregroundStyle(.white.opacity(0.9))
          .lineLimit(1)
      } else {
        Text("OCQUOTA")
          .font(.system(size: 11, weight: .bold, design: .monospaced))
          .foregroundStyle(.white.opacity(0.9))
      }

      Spacer(minLength: 4)

      WidgetControlStrip(store: store, tint: neon.primary, darkStyle: true)
    }
  }

  private func compactHUDBody(neon: (primary: Color, secondary: Color)) -> some View {
    VStack(alignment: .leading, spacing: 7) {
      if snap.limit > 0 {
        HStack(alignment: .firstTextBaseline) {
          Text(ContextMath.grouped(snap.remaining))
            .font(.system(size: 19, weight: .bold, design: .monospaced))
            .foregroundStyle(.white)
          Text("LEFT")
            .font(.system(size: 9, weight: .bold, design: .monospaced))
            .foregroundStyle(.white.opacity(0.5))
          Spacer()
          Text("\(snap.remainingPercent)%")
            .font(.system(size: 15, weight: .heavy, design: .monospaced))
            .foregroundStyle(neon.primary)
        }

        segmentedBar(remainingPercent: snap.remainingPercent, segments: 18, neon: neon)

        HStack {
          if let daily = snap.dailyUsage {
            Text("TODAY \(ContextMath.compactCount(daily.tokens.totalTokens))")
              .font(.system(size: 9.5, weight: .medium, design: .monospaced))
              .foregroundStyle(.white.opacity(0.6))
            Spacer()
            Text("↻ 00:00 (\(shortCountdown(daily.resetText)))")
              .font(.system(size: 9.5, design: .monospaced))
              .foregroundStyle(neon.secondary.opacity(0.9))
          }
        }
      } else {
        Text(snap.detail)
          .font(.system(size: 11, design: .monospaced))
          .foregroundStyle(.white.opacity(0.7))
      }
    }
  }

  private func expandedHUDBody(neon: (primary: Color, secondary: Color)) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      if snap.limit > 0 {
        VStack(alignment: .leading, spacing: 7) {
          HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 1) {
              Text("REMAINING CONTEXT")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.5))
              HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(ContextMath.grouped(snap.remaining))
                  .font(.system(size: 23, weight: .bold, design: .monospaced))
                  .foregroundStyle(.white)
                Text("/ \(ContextMath.compactCount(snap.limit))")
                  .font(.system(size: 11, weight: .medium, design: .monospaced))
                  .foregroundStyle(.white.opacity(0.45))
              }
            }
            Spacer()
            Text("\(snap.remainingPercent)%")
              .font(.system(size: 18, weight: .heavy, design: .monospaced))
              .foregroundStyle(neon.primary)
              .padding(.horizontal, 8)
              .padding(.vertical, 3)
              .background(neon.primary.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
          }

          segmentedBar(remainingPercent: snap.remainingPercent, segments: 22, neon: neon)

          if let tok = snap.lastTokens {
            HStack(spacing: 6) {
              hudChip("USED", ContextMath.compactCount(snap.used), color: .white.opacity(0.85))
              hudChip("IN", ContextMath.compactCount(tok.input), color: neon.secondary)
              hudChip("CACHE", ContextMath.compactCount(tok.cache.read + tok.cache.write), color: neon.primary)
              hudChip("OUT", ContextMath.compactCount(tok.output), color: .purple.opacity(0.9))
            }
          }
        }
      } else {
        Text(snap.detail)
          .font(.system(size: 12, design: .monospaced))
          .foregroundStyle(.white.opacity(0.75))
      }

      VStack(alignment: .leading, spacing: 7) {
        if let firstQuota = snap.quotaMeters.first {
          hudRow(
            accent: .cyan,
            label: "GO \(firstQuota.label.uppercased())",
            value: "\(firstQuota.remainingPercent)% LEFT",
            reset: firstQuota.resetText
          )
        } else if let orCard = snap.providers.first(where: { $0.id == "openrouter" && $0.isOnline }) {
          hudRow(
            accent: .cyan,
            label: "OPENROUTER",
            value: orCard.progressRemainingPercent.map { "\($0)% LEFT" } ?? orCard.statusBadge,
            reset: orCard.resetText ?? orCard.primaryMetric
          )
        }

        if let daily = snap.dailyUsage {
          hudRow(
            accent: Color(red: 0.72, green: 0.52, blue: 1.0),
            label: "TODAY",
            value: "\(ContextMath.compactCount(daily.tokens.totalTokens)) TOK · \(daily.prompts)P",
            reset: "รีเซ็ต 00:00 · \(daily.resetText)"
          )
        }

        if store.agStatus.resetAt != nil || snap.antigravityActivity.isRunning {
          let agValue = store.agManualRemainingPercent.map { "\($0)% LEFT · \(store.agSelectedModel)" }
            ?? store.agSelectedModel
          hudRow(
            accent: Color(red: 0.48, green: 0.56, blue: 1.0),
            label: "ANTIGRAVITY",
            value: agValue,
            reset: "รีเซ็ต: \(store.agStatus.resetText)"
          )
        }

        HStack(spacing: 6) {
          RoundedRectangle(cornerRadius: 2)
            .fill(Color.white.opacity(0.28))
            .frame(width: 2.5, height: 14)
          Text(snap.sessionName.isEmpty ? "No session" : snap.sessionName)
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(.white.opacity(0.72))
            .lineLimit(1)
            .truncationMode(.tail)
          Spacer()
          Text(store.widgetAlwaysOnTop ? "PINNED" : "DESKTOP")
            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
            .foregroundStyle(.white.opacity(0.45))
        }
      }
      .padding(9)
      .background(cardBg, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: 11, style: .continuous)
          .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.8)
      )
    }
  }

  private func segmentedBar(
    remainingPercent: Int,
    segments: Int,
    neon: (primary: Color, secondary: Color)
  ) -> some View {
    let litCount = Int((Double(max(0, min(100, remainingPercent))) / 100.0 * Double(segments)).rounded())
    return HStack(spacing: 3) {
      ForEach(0..<segments, id: \.self) { idx in
        let isLit = idx < litCount
        let ratio = Double(idx) / Double(max(1, segments - 1))
        RoundedRectangle(cornerRadius: 2, style: .continuous)
          .fill(
            isLit
              ? LinearGradient(
                  colors: [neon.secondary, neon.primary],
                  startPoint: .leading,
                  endPoint: .trailing
                )
              : LinearGradient(
                  colors: [Color.white.opacity(0.10), Color.white.opacity(0.08)],
                  startPoint: .leading,
                  endPoint: .trailing
                )
          )
          .opacity(isLit ? (0.72 + 0.28 * ratio) : 1.0)
          .frame(height: 8)
      }
    }
    .animation(.spring(response: 0.45, dampingFraction: 0.78), value: litCount)
  }

  private func hudChip(_ label: String, _ value: String, color: Color) -> some View {
    HStack(spacing: 3) {
      Text(label)
        .foregroundStyle(.white.opacity(0.45))
      Text(value)
        .foregroundStyle(color)
        .fontWeight(.semibold)
    }
    .font(.system(size: 9, design: .monospaced))
    .padding(.horizontal, 5)
    .padding(.vertical, 2.5)
    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
  }

  private func hudRow(accent: Color, label: String, value: String, reset: String) -> some View {
    HStack(alignment: .top, spacing: 7) {
      RoundedRectangle(cornerRadius: 2)
        .fill(accent)
        .frame(width: 2.5, height: 24)
      VStack(alignment: .leading, spacing: 1.5) {
        HStack {
          Text(label)
            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
            .foregroundStyle(accent)
          Spacer()
          Text(value)
            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
            .foregroundStyle(.white.opacity(0.92))
        }
        Text(reset)
          .font(.system(size: 9.5, design: .monospaced))
          .foregroundStyle(.white.opacity(0.55))
          .lineLimit(1)
          .truncationMode(.tail)
      }
    }
  }

  private func neonPalette(for level: UsageLevel) -> (primary: Color, secondary: Color) {
    switch level {
    case .normal: return (Color(red: 0.16, green: 0.95, blue: 0.68), Color(red: 0.18, green: 0.78, blue: 1.0))
    case .warning: return (Color(red: 1.0, green: 0.72, blue: 0.18), Color(red: 1.0, green: 0.45, blue: 0.25))
    case .critical: return (Color(red: 1.0, green: 0.28, blue: 0.46), Color(red: 0.96, green: 0.20, blue: 0.68))
    }
  }

  private func shortCountdown(_ text: String) -> String {
    if let open = text.firstIndex(of: "(") {
      return String(text[..<open]).trimmingCharacters(in: .whitespaces)
    }
    return text
  }
}

// MARK: - Shared Mini Control Strip (with Bouncy Press Animation)

struct WidgetControlStrip: View {
  @ObservedObject var store: UsageStore
  let tint: Color
  let darkStyle: Bool

  private var iconColor: Color {
    darkStyle ? Color.white.opacity(0.6) : Color.secondary
  }

  var body: some View {
    HStack(spacing: 6) {
      Button {
        store.cycleWidgetTheme()
      } label: {
        Image(systemName: "paintbrush.pointed.fill")
          .font(.system(size: 10, weight: .semibold))
          .foregroundStyle(tint)
      }
      .buttonStyle(BouncyButtonStyle())
      .help("สลับสไตล์วิดเจ็ต (ปัจจุบัน: \(store.widgetTheme.displayName))")

      Button {
        store.toggleWidgetCompact()
      } label: {
        Image(systemName: store.widgetCompact ? "arrow.up.left.and.arrow.down.right" : "arrow.down.right.and.arrow.up.left")
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(iconColor)
      }
      .buttonStyle(BouncyButtonStyle())
      .help(store.widgetCompact ? "ขยายวิดเจ็ต" : "ย่อวิดเจ็ต")

      Button {
        store.toggleWidgetAlwaysOnTop()
      } label: {
        Image(systemName: store.widgetAlwaysOnTop ? "pin.fill" : "pin")
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(store.widgetAlwaysOnTop ? .orange : iconColor)
      }
      .buttonStyle(BouncyButtonStyle())
      .help(store.widgetAlwaysOnTop ? "กำลังลอยทับหน้าต่างอื่น" : "วางบน Desktop (คลิกเพื่อลอยทับ)")

      Button {
        store.refresh()
      } label: {
        Image(systemName: "arrow.clockwise")
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(iconColor)
      }
      .buttonStyle(BouncyButtonStyle())
      .disabled(store.isRefreshing)
      .help("รีเฟรชตอนนี้")

      Button {
        store.setWidgetVisible(false)
      } label: {
        Image(systemName: "xmark")
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(iconColor)
      }
      .buttonStyle(BouncyButtonStyle())
      .help("ซ่อนวิดเจ็ต")
    }
  }
}
