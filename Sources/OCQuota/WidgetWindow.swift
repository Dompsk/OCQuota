import AppKit
import OCQuotaCore
import SwiftUI

enum WidgetTheme: String, CaseIterable, Identifiable {
  case classic = "classic"
  case glassRing = "glassRing"
  case neonHUD = "neonHUD"

  var id: String { rawValue }

  var displayName: String {
    switch self {
    case .classic: return "แบบ 1: คลาสสิก (Classic)"
    case .glassRing: return "แบบ 2: วงแหวนกระจก (Glass)"
    case .neonHUD: return "แบบ 3: ดาร์กนีออน (Neon HUD)"
    }
  }

  var shortName: String {
    switch self {
    case .classic: return "Classic"
    case .glassRing: return "Glass"
    case .neonHUD: return "Neon"
    }
  }

  func next() -> WidgetTheme {
    switch self {
    case .classic: return .glassRing
    case .glassRing: return .neonHUD
    case .neonHUD: return .classic
    }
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

@MainActor
final class WidgetWindowController: NSObject, NSWindowDelegate {
  private var panel: NSPanel?
  private unowned let store: UsageStore

  private let xKey = "OCQuota.widgetOriginX"
  private let yKey = "OCQuota.widgetOriginY"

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
    applyLevel(to: panel)
    panel.alphaValue = CGFloat(store.widgetOpacity)
    updatePanelSize(panel)
    panel.orderFront(nil)
  }

  func hide() {
    panel?.orderOut(nil)
  }

  func applySettings() {
    guard let panel else { return }
    applyLevel(to: panel)
    panel.alphaValue = CGFloat(store.widgetOpacity)
    updatePanelSize(panel)
  }

  private func targetWidth() -> CGFloat {
    switch (store.widgetTheme, store.widgetCompact) {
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

    let w = targetWidth()
    let h: CGFloat = store.widgetCompact ? 108 : 244

    let panel = NSPanel(
      contentRect: NSRect(x: 0, y: 0, width: w, height: h),
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: false
    )
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.isMovableByWindowBackground = true
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    panel.contentViewController = hosting
    panel.delegate = self

    applyLevel(to: panel)
    updatePanelSize(panel)
    restoreOrDefaultOrigin(for: panel)
    self.panel = panel
  }

  private func applyLevel(to panel: NSPanel) {
    if store.widgetAlwaysOnTop {
      panel.level = .floating
      panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    } else {
      let desktopWidgetLevel = Int(CGWindowLevelForKey(.desktopIconWindow)) + 1
      panel.level = NSWindow.Level(rawValue: desktopWidgetLevel)
      panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    }
  }

  private func updatePanelSize(_ panel: NSPanel) {
    let w = targetWidth()
    panel.contentView?.layoutSubtreeIfNeeded()
    let fitting = panel.contentView?.fittingSize ?? NSSize(width: w, height: store.widgetCompact ? 108 : 244)
    let newSize = NSSize(width: w, height: max(96, fitting.height))
    let oldFrame = panel.frame
    let newOriginY = oldFrame.maxY - newSize.height
    panel.setFrame(NSRect(origin: NSPoint(x: oldFrame.minX, y: newOriginY), size: newSize), display: true, animate: false)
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
    guard let panel else { return }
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
      case .classic:
        ClassicWidgetView(store: store)
      case .glassRing:
        GlassRingWidgetView(store: store)
      case .neonHUD:
        NeonHUDWidgetView(store: store)
      }
    }
    .fixedSize()
  }
}

// MARK: - Style 1: Classic (Original Minimal Frosted Card)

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
        .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
    )
    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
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
      }
    }
    .frame(height: 5)
  }
}

// MARK: - Style 1: Glass Ring (Apple Sonoma / visionOS Glass)

struct GlassRingWidgetView: View {
  @ObservedObject var store: UsageStore

  private var snap: UsageSnapshot { store.snapshot }

  var body: some View {
    let accent = accentColors(for: snap.level)
    let cornerRadius: CGFloat = 22

    ZStack {
      GlassBackground(material: .hudWindow)

      // Soft ambient corner glow
      RadialGradient(
        colors: [accent.primary.opacity(0.22), Color.clear],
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
              Color.white.opacity(0.36),
              Color.white.opacity(0.10),
              Color.white.opacity(0.06),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          ),
          lineWidth: 1
        )
    )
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

      // Dual Glass Metric Tiles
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

// MARK: - Style 2: Neon HUD (Dark Developer Telemetry)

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

      // Top neon ambient sheen
      RadialGradient(
        colors: [neon.primary.opacity(0.18), Color.clear],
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
              neon.primary.opacity(0.55),
              Color.white.opacity(0.12),
              neon.secondary.opacity(0.30),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          ),
          lineWidth: 1.1
        )
    )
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

      // Telemetry rows box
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

// MARK: - Shared Mini Control Strip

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
      .buttonStyle(.plain)
      .help("สลับสไตล์วิดเจ็ต (ปัจจุบัน: \(store.widgetTheme.displayName))")

      Button {
        store.toggleWidgetCompact()
      } label: {
        Image(systemName: store.widgetCompact ? "arrow.up.left.and.arrow.down.right" : "arrow.down.right.and.arrow.up.left")
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(iconColor)
      }
      .buttonStyle(.plain)
      .help(store.widgetCompact ? "ขยายวิดเจ็ต" : "ย่อวิดเจ็ต")

      Button {
        store.toggleWidgetAlwaysOnTop()
      } label: {
        Image(systemName: store.widgetAlwaysOnTop ? "pin.fill" : "pin")
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(store.widgetAlwaysOnTop ? .orange : iconColor)
      }
      .buttonStyle(.plain)
      .help(store.widgetAlwaysOnTop ? "กำลังลอยทับหน้าต่างอื่น" : "วางบน Desktop (คลิกเพื่อลอยทับ)")

      Button {
        store.refresh()
      } label: {
        Image(systemName: "arrow.clockwise")
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(iconColor)
      }
      .buttonStyle(.plain)
      .disabled(store.isRefreshing)
      .help("รีเฟรชตอนนี้")

      Button {
        store.setWidgetVisible(false)
      } label: {
        Image(systemName: "xmark")
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(iconColor)
      }
      .buttonStyle(.plain)
      .help("ซ่อนวิดเจ็ต")
    }
  }
}
