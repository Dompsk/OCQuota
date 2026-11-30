import AppKit
import OCQuotaCore
import ServiceManagement
import SwiftUI

enum PopoverTab: String, CaseIterable, Identifiable {
  case opencode = "OpenCode"
  case providers = "Providers"
  case otherTools = "AI อื่นๆ"

  var id: String { rawValue }
}

enum PopoverGlassTheme: String, CaseIterable, Identifiable {
  case blackGlass = "blackGlass"
  case frostedGlass = "frostedGlass"

  var id: String { rawValue }

  var label: String {
    switch self {
    case .blackGlass: return "ดำกระจก (Black Glass)"
    case .frostedGlass: return "กระจกฝ้า (Frosted)"
    }
  }
}

enum MenuBarDisplayMode: String, CaseIterable, Identifiable {
  case full = "full"
  case compact = "compact"
  case withAntigravity = "withAntigravity"

  var id: String { rawValue }

  var label: String {
    switch self {
    case .full: return "แบบเต็ม (OC 956k · 91%)"
    case .compact: return "แบบสั้น (OC 91%)"
    case .withAntigravity: return "รวม Antigravity (OC 91% · AG)"
    }
  }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
  let store = UsageStore()
  private var menuBarController: MenuBarController?

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.accessory)
    let controller = MenuBarController(store: store)
    menuBarController = controller
    store.onMenuDropdownSizeChanged = { [weak controller] in
      controller?.resizeDropdownForCurrentMode()
    }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    // Never open a blank default window when re-launching OCQuota.app
    return false
  }
}

@main
@MainActor
enum OCQuotaMain {
  private static var appDelegate: AppDelegate?

  static func main() {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    appDelegate = delegate
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
  }
}

struct QuotaPopoverView: View {
  @ObservedObject var store: UsageStore

  private var snap: UsageSnapshot { store.snapshot }

  var body: some View {
    let isCompactNow = store.menuDropdownCompact && !store.showSettings
    VStack(alignment: .leading, spacing: isCompactNow ? 9 : 11) {
      headerSection

      if store.showSettings {
        ScrollView(.vertical, showsIndicators: false) {
          settingsContent
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 416)
      } else if store.menuDropdownCompact {
        compactDropdownContent
      } else {
        glassTabPicker

        ScrollView(.vertical, showsIndicators: false) {
          VStack(alignment: .leading, spacing: 10) {
            if let error = snap.errorMessage, store.selectedTab == .opencode {
              errorCard(error)
            }

            switch store.selectedTab {
            case .opencode:
              openCodeTabContent
            case .providers:
              providersTabContent
            case .otherTools:
              otherToolsTabContent
            }
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 390)
      }

      Divider()
        .overlay(Color.white.opacity(0.12))
      footerSection
    }
    .padding(isCompactNow ? 13 : 15)
    .frame(width: isCompactNow ? 356 : 388)
  }

  private var glassTabPicker: some View {
    HStack(spacing: 4) {
      ForEach(PopoverTab.allCases) { tab in
        let isSelected = store.selectedTab == tab
        Button {
          withAnimation(.spring(response: 0.28, dampingFraction: 0.76)) {
            store.selectedTab = tab
          }
        } label: {
          Text(tab.rawValue)
            .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium, design: .rounded))
            .foregroundStyle(isSelected ? .white : .secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(
              Group {
                if isSelected {
                  RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(
                      LinearGradient(
                        colors: [Color.white.opacity(0.22), Color.white.opacity(0.10)],
                        startPoint: .top,
                        endPoint: .bottom
                      )
                    )
                    .overlay(
                      RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.28), lineWidth: 0.75)
                    )
                    .shadow(color: Color.black.opacity(0.22), radius: 4, x: 0, y: 2)
                }
              }
            )
        }
        .buttonStyle(BouncyButtonStyle(pressedScale: 0.96))
        .focusEffectDisabled()
      }
    }
    .padding(3)
    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    .overlay(
      RoundedRectangle(cornerRadius: 12, style: .continuous)
        .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75)
    )
  }

  // MARK: - Settings View

  private var settingsContent: some View {
    VStack(alignment: .leading, spacing: 10) {
      // Section 1: Menu Bar & Popover
      settingsCard(title: "แถบเมนู & หน้าต่าง", icon: "menubar.rectangle") {
        HStack {
          Text("ธีมกระจก")
            .font(.caption)
          Spacer()
          Picker("", selection: $store.popoverTheme) {
            ForEach(PopoverGlassTheme.allCases) { t in
              Text(t.label).tag(t)
            }
          }
          .labelsHidden()
          .pickerStyle(.menu)
          .controlSize(.small)
          .frame(maxWidth: 185)
          .onChange(of: store.popoverTheme) { _, newValue in
            store.setPopoverTheme(newValue)
          }
        }

        HStack {
          Text("รูปแบบแถบเมนู")
            .font(.caption)
          Spacer()
          Picker("", selection: $store.menuBarDisplayMode) {
            ForEach(MenuBarDisplayMode.allCases) { mode in
              Text(mode.label).tag(mode)
            }
          }
          .labelsHidden()
          .pickerStyle(.menu)
          .controlSize(.small)
          .frame(maxWidth: 185)
          .onChange(of: store.menuBarDisplayMode) { _, newValue in
            store.setMenuBarDisplayMode(newValue)
          }
        }

        Toggle(isOn: $store.menuHoverToOpen) {
          Text("ชี้เมาส์บนแถบเมนูเพื่อเปิดอัตโนมัติ")
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.menuHoverToOpen) { _, newValue in
          store.setMenuHoverToOpen(newValue)
        }

        Toggle(isOn: $store.menuDropdownCompact) {
          Text("แสดงหน้าต่างแถบเมนูแบบย่อ")
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.menuDropdownCompact) { _, newValue in
          store.setMenuDropdownCompact(newValue)
        }

        HStack {
          Text("รีเฟรชอัตโนมัติทุก")
            .font(.caption)
          Spacer()
          Picker("", selection: $store.refreshIntervalSeconds) {
            Text("10 วินาที").tag(10)
            Text("20 วินาที").tag(20)
            Text("60 วินาที").tag(60)
          }
          .labelsHidden()
          .pickerStyle(.segmented)
          .controlSize(.small)
          .frame(width: 180)
          .onChange(of: store.refreshIntervalSeconds) { _, newValue in
            store.setRefreshInterval(newValue)
          }
        }
      }

      // Section 2: Desktop Widget
      settingsCard(title: "วิดเจ็ตบนหน้าจอ", icon: "macwindow") {
        Toggle(isOn: $store.widgetVisible) {
          Text("แสดงวิดเจ็ต")
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.widgetVisible) { _, newValue in
          store.setWidgetVisible(newValue)
        }

        VStack(alignment: .leading, spacing: 5) {
          Text("สไตล์วิดเจ็ต")
            .font(.caption2)
            .foregroundStyle(.secondary)
          HStack(spacing: 5) {
            ForEach(WidgetTheme.allCases) { theme in
              let isSelected = store.widgetTheme == theme
              Button {
                store.setWidgetTheme(theme)
              } label: {
                Text(theme.shortName)
                  .font(.caption2.weight(isSelected ? .bold : .medium))
                  .foregroundStyle(isSelected ? .white : .primary)
                  .frame(maxWidth: .infinity)
                  .padding(.vertical, 5)
                  .background(
                    isSelected ? Color.accentColor : Color.primary.opacity(0.08),
                    in: RoundedRectangle(cornerRadius: 6)
                  )
              }
              .buttonStyle(BouncyButtonStyle())
            }
          }
        }

        VStack(alignment: .leading, spacing: 3) {
          HStack {
            Text("ความโปร่งใสวิดเจ็ต")
              .font(.caption)
            Spacer()
            Text("\(Int((store.widgetOpacity * 100).rounded()))%")
              .font(.caption2.weight(.semibold))
              .foregroundStyle(.secondary)
              .monospacedDigit()
          }
          Slider(value: $store.widgetOpacity, in: 0.55...1.0, step: 0.05)
            .controlSize(.small)
            .onChange(of: store.widgetOpacity) { _, newValue in
              store.setWidgetOpacity(newValue)
            }
        }

        if store.widgetTheme != .notchIsland {
          Toggle(isOn: $store.widgetAlwaysOnTop) {
            Text("ให้วิดเจ็ตลอยทับหน้าต่างอื่น")
              .font(.caption)
          }
          .toggleStyle(.switch)
          .controlSize(.mini)
          .onChange(of: store.widgetAlwaysOnTop) { _, newValue in
            store.setWidgetAlwaysOnTop(newValue)
          }

          Toggle(isOn: $store.widgetCompact) {
            Text("ย่อขนาดวิดเจ็ต")
              .font(.caption)
          }
          .toggleStyle(.switch)
          .controlSize(.mini)
          .onChange(of: store.widgetCompact) { _, newValue in
            store.setWidgetCompact(newValue)
          }
        }

        HStack {
          Spacer()
          Button("รีเซ็ตตำแหน่งวิดเจ็ต") {
            store.resetWidgetPosition()
          }
          .buttonStyle(.bordered)
          .controlSize(.mini)
        }
      }

      // Section 3: Notifications
      settingsCard(title: "การแจ้งเตือน", icon: "bell.badge") {
        Toggle(isOn: $store.notifyLowContext) {
          Text("แจ้งเตือนเมื่อ Context ใกล้เต็ม")
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.notifyLowContext) { _, newValue in
          store.setNotifyLowContext(newValue)
        }

        if store.notifyLowContext {
          HStack {
            Text("เตือนเมื่อเหลือต่ำกว่า")
              .font(.caption2)
              .foregroundStyle(.secondary)
            Spacer()
            Picker("", selection: $store.lowContextThresholdPercent) {
              Text("10%").tag(10)
              Text("15%").tag(15)
              Text("20%").tag(20)
              Text("30%").tag(30)
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .controlSize(.mini)
            .frame(width: 170)
            .onChange(of: store.lowContextThresholdPercent) { _, newValue in
              store.setLowContextThreshold(newValue)
            }
          }
        }

        Toggle(isOn: $store.agNotifyOnReset) {
          Text("แจ้งเตือนเมื่อ Antigravity ครบเวลารีเซ็ต")
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.agNotifyOnReset) { _, newValue in
          store.persistAntigravityNotify(newValue)
        }

        HStack {
          Spacer()
          Button("ทดสอบแจ้งเตือน") {
            store.sendTestNotification()
          }
          .buttonStyle(.bordered)
          .controlSize(.mini)
        }
      }

      // Section 4: System
      settingsCard(title: "ระบบ", icon: "gearshape.2") {
        Toggle(isOn: Binding(
          get: { store.launchAtLogin },
          set: { _ in store.toggleLaunchAtLogin() }
        )) {
          Text("เปิดอัตโนมัติตอนเปิดเครื่อง")
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)

        HStack(spacing: 8) {
          Button("รีสตาร์ทแอป") {
            store.restartApp()
          }
          .buttonStyle(.bordered)
          .controlSize(.small)

          Button("คืนค่าเริ่มต้น") {
            store.resetAllSettings()
          }
          .buttonStyle(.bordered)
          .controlSize(.small)

          Spacer()

          Text("v2.9 · Notch Unfurl")
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
      }
    }
  }

  private func settingsCard<Content: View>(
    title: String,
    icon: String,
    @ViewBuilder content: () -> Content
  ) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Label(title, systemImage: icon)
        .font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)
      content()
    }
    .padding(11)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(glassSurfaceBackground(cornerRadius: 14))
  }

  private var compactDropdownContent: some View {
    VStack(alignment: .leading, spacing: 8) {
      if let error = snap.errorMessage {
        errorCard(error)
      } else if snap.limit > 0 {
        VStack(alignment: .leading, spacing: 6) {
          HStack(alignment: .firstTextBaseline) {
            Text(snap.sessionName.isEmpty ? "OpenCode" : snap.sessionName)
              .font(.caption.weight(.semibold))
              .lineLimit(1)
              .truncationMode(.tail)
            Spacer(minLength: 6)
            if !snap.modelName.isEmpty {
              Text(snap.modelName)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
          }

          HStack(alignment: .firstTextBaseline) {
            Text(ContextMath.grouped(snap.remaining))
              .font(.title2.bold())
              .foregroundStyle(levelColor(snap.level))
              .monospacedDigit()
            Text("tokens เหลือ")
              .font(.caption2)
              .foregroundStyle(.secondary)
            Spacer()
            Text("\(snap.remainingPercent)%")
              .font(.headline.bold())
              .foregroundStyle(levelColor(snap.level))
              .monospacedDigit()
          }

          progressBar(
            ratio: Double(snap.used) / Double(max(1, snap.limit)),
            tint: levelColor(snap.level)
          )

          HStack(spacing: 6) {
            Text("ใช้ \(ContextMath.compactCount(snap.used)) / \(ContextMath.compactCount(snap.limit))")
              .font(.caption2)
              .foregroundStyle(.secondary)
              .monospacedDigit()
            if let tok = snap.lastTokens, let hit = ContextMath.cacheHitPercent(tokens: tok), hit > 0 {
              Text("Cache \(hit)%")
                .font(.caption2.weight(.medium))
                .foregroundStyle(store.popoverTheme == .blackGlass ? Color.white.opacity(0.75) : .mint)
                .monospacedDigit()
            }
            Spacer()
            Button(store.copiedCompact ? "คัดลอกแล้ว ✓" : "/compact") {
              store.copyCompactCommand()
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)
          }
        }
        .padding(11)
        .background(glassSurfaceBackground(cornerRadius: 14))
      } else {
        Text(snap.detail)
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      // Compact single-row summary for OpenRouter / Today / Antigravity
      HStack(spacing: 8) {
        if let orCard = snap.providers.first(where: { $0.id == "openrouter" && $0.isOnline }),
           let pct = orCard.progressRemainingPercent
        {
          Label("OR \(pct)%", systemImage: "network")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
        if let daily = snap.dailyUsage {
          Label("วันนี้ \(ContextMath.compactCount(daily.tokens.totalTokens))", systemImage: "clock.arrow.circlepath")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
        if store.agStatus.resetAt != nil {
          Label("AG \(store.agStatus.isResetDue ? "✓" : "5h")", systemImage: "sparkles")
            .font(.caption2)
            .foregroundStyle(store.popoverTheme == .blackGlass ? Color.white.opacity(0.72) : .indigo)
        }
        Spacer()
      }
      .padding(.horizontal, 2)
    }
  }

  // MARK: - Header

  private var headerSection: some View {
    HStack(alignment: .center, spacing: 7) {
      if store.showSettings {
        Button {
          store.toggleSettings()
        } label: {
          HStack(spacing: 3) {
            Image(systemName: "chevron.left")
              .font(.caption.weight(.semibold))
            Text("กลับ")
              .font(.caption.weight(.semibold))
          }
          .padding(.horizontal, 8)
          .padding(.vertical, 4)
          .background(Color.white.opacity(0.10), in: Capsule())
          .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.7))
        }
        .buttonStyle(BouncyButtonStyle())
        .focusEffectDisabled()

        Text("ตั้งค่า")
          .font(.system(size: 14, weight: .bold, design: .rounded))
      } else {
        Text("OCQuota")
          .font(.system(size: 14.5, weight: .bold, design: .rounded))
          .fixedSize()
        statusBadge
      }
      Spacer(minLength: 4)
      if store.menuDropdownPinned {
        Image(systemName: "pin.fill")
          .font(.caption2)
          .foregroundStyle(.orange)
          .help("ปักเปิดค้างอยู่ (คลิกที่แถบเมนูหรือนอกหน้าต่างเพื่อปิด)")
      }
      if !store.showSettings {
        if store.isRefreshing {
          ProgressView()
            .controlSize(.small)
            .scaleEffect(0.75)
        } else {
          Text(timeString(snap.updatedAt))
            .font(.caption2)
            .foregroundStyle(.secondary)
            .monospacedDigit()
            .fixedSize()
        }
        Button {
          store.toggleMenuDropdownCompact()
        } label: {
          Image(systemName: store.menuDropdownCompact ? "arrow.up.left.and.arrow.down.right" : "arrow.down.right.and.arrow.up.left")
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.primary.opacity(0.82))
            .frame(width: 24, height: 24)
            .background(Color.white.opacity(0.10), in: Circle())
            .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.7))
        }
        .buttonStyle(BouncyButtonStyle())
        .focusEffectDisabled()
        .help(store.menuDropdownCompact ? "ขยายหน้าต่างเต็ม" : "ย่อหน้าต่างให้กะทัดรัด")
      }
      Button {
        store.toggleSettings()
      } label: {
        Image(systemName: "gearshape.fill")
          .font(.system(size: 10.5, weight: .semibold))
          .foregroundStyle(store.showSettings ? .white : .primary.opacity(0.82))
          .frame(width: 24, height: 24)
          .background(
            store.showSettings ? Color.accentColor.opacity(0.85) : Color.white.opacity(0.10),
            in: Circle()
          )
          .overlay(Circle().strokeBorder(Color.white.opacity(0.20), lineWidth: 0.7))
      }
      .buttonStyle(BouncyButtonStyle())
      .focusEffectDisabled()
      .help("ตั้งค่า OCQuota")
    }
  }

  private var statusBadge: some View {
    let isBlack = store.popoverTheme == .blackGlass
    let color: Color
    let text: String
    if snap.errorMessage != nil {
      color = .red
      text = "ออฟไลน์"
    } else {
      switch snap.sessionStatus {
      case .active:
        color = isBlack ? Color.white.opacity(0.90) : .green
        text = "กำลังทำงาน"
      case .recent:
        color = isBlack ? Color.white.opacity(0.75) : .cyan
        text = store.selectedSessionID == nil ? "ล่าสุด" : "เลือกเอง"
      case .none:
        color = .secondary
        text = "ว่าง"
      }
    }

    return HStack(spacing: 4) {
      Circle()
        .fill(color)
        .frame(width: 5.5, height: 5.5)
      Text(text)
        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
        .foregroundStyle(color)
        .lineLimit(1)
    }
    .fixedSize()
    .padding(.horizontal, 8)
    .padding(.vertical, 3)
    .background(Color.white.opacity(isBlack ? 0.08 : 0.14), in: Capsule())
    .overlay(Capsule().strokeBorder(Color.white.opacity(isBlack ? 0.14 : 0.24), lineWidth: 0.7))
  }

  private func errorCard(_ message: String) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Label("ไม่สามารถดึงข้อมูลจาก OpenCode ได้", systemImage: "exclamationmark.triangle.fill")
        .font(.caption.weight(.semibold))
        .foregroundStyle(.red)
      Text(message)
        .font(.caption2)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(10)
    .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
  }

  // MARK: - Tab 1: OpenCode

  private var openCodeTabContent: some View {
    VStack(alignment: .leading, spacing: 10) {
      contextSection
      quotaSection
      if let daily = snap.dailyUsage {
        dailySection(daily)
      }
    }
  }

  private var contextSection: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(alignment: .center) {
        Text("Context Token")
          .font(.caption.weight(.semibold))
          .foregroundStyle(.secondary)
        Spacer()
        if !snap.modelName.isEmpty {
          Text(snap.providerName.isEmpty ? snap.modelName : "\(snap.modelName) · \(snap.providerName)")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
      }

      if snap.availableSessions.count > 1 {
        sessionSwitcherRow
      } else if !snap.sessionName.isEmpty {
        Text(snap.sessionName)
          .font(.subheadline.weight(.medium))
          .lineLimit(1)
          .truncationMode(.tail)
      }

      if snap.limit > 0 {
        HStack(alignment: .firstTextBaseline) {
          VStack(alignment: .leading, spacing: 2) {
            Text("เหลือใช้ได้")
              .font(.caption2)
              .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
              Text(ContextMath.grouped(snap.remaining))
                .font(.title2.bold())
                .foregroundStyle(levelColor(snap.level))
                .monospacedDigit()
              Text("tokens")
                .font(.caption)
                .foregroundStyle(.secondary)
            }
          }
          Spacer()
          Text("\(snap.remainingPercent)%")
            .font(.title3.bold())
            .foregroundStyle(levelColor(snap.level))
            .monospacedDigit()
        }

        progressBar(
          ratio: Double(snap.used) / Double(max(1, snap.limit)),
          tint: levelColor(snap.level)
        )

        HStack {
          Text("ใช้ไป \(ContextMath.grouped(snap.used)) / \(ContextMath.grouped(snap.limit))")
            .font(.caption)
            .foregroundStyle(.secondary)
            .monospacedDigit()
          Spacer()
          Text("ใช้ไป \(max(0, 100 - snap.remainingPercent))%")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }

        if let tokens = snap.lastTokens {
          HStack(spacing: 6) {
            tokenChip("In", tokens.input)
            tokenChip("Cache", tokens.cache.read + tokens.cache.write)
            tokenChip("Out", tokens.output)
            if tokens.reasoning > 0 {
              tokenChip("Reason", tokens.reasoning)
            }
          }
        }

        HStack(spacing: 8) {
          if let total = snap.sessionTotalTokens, total.totalTokens > 0 {
            Text("สะสมทั้ง session: \(ContextMath.compactCount(total.totalTokens))")
              .font(.caption2)
              .foregroundStyle(.secondary)
              .monospacedDigit()
          }
          if let tokens = snap.lastTokens, let cacheHit = ContextMath.cacheHitPercent(tokens: tokens), cacheHit > 0 {
            let isBlack = store.popoverTheme == .blackGlass
            Text("Cache Hit \(cacheHit)%")
              .font(.caption2.weight(.medium))
              .foregroundStyle(isBlack ? Color.white.opacity(0.80) : .mint)
              .padding(.horizontal, 5)
              .padding(.vertical, 1)
              .background((isBlack ? Color.white : Color.mint).opacity(0.12), in: Capsule())
              .monospacedDigit()
          }
        }

        HStack(spacing: 4) {
          Image(systemName: "arrow.counterclockwise")
            .font(.caption2)
            .foregroundStyle(.secondary)
          Text("Reset: \(snap.contextResetHint)")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(1)
          Spacer(minLength: 4)
          Button(store.copiedCompact ? "คัดลอกแล้ว ✓" : "Copy /compact") {
            store.copyCompactCommand()
          }
          .buttonStyle(.bordered)
          .controlSize(.mini)
        }
      } else {
        Text(snap.detail)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
    }
    .padding(11)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(glassSurfaceBackground(cornerRadius: 14))
  }

  private var sessionSwitcherRow: some View {
    Menu {
      Button {
        store.selectSession(nil)
      } label: {
        Label(
          "อัตโนมัติ (ตาม Desktop / CLI ล่าสุด)",
          systemImage: store.selectedSessionID == nil ? "checkmark" : "sparkles"
        )
      }
      Divider()
      ForEach(snap.availableSessions) { item in
        Button {
          store.selectSession(item.id)
        } label: {
          let activeMark = item.isActive ? "● " : ""
          let suffix = "\(item.modelID) · \(ContextMath.compactCount(item.totalTokens))"
          if snap.sessionID == item.id && store.selectedSessionID != nil {
            Label("\(activeMark)\(item.title) (\(suffix))", systemImage: "checkmark")
          } else {
            Text("\(activeMark)\(item.title) (\(suffix))")
          }
        }
      }
    } label: {
      HStack(spacing: 6) {
        Text(snap.sessionName.isEmpty ? "เลือก Session" : snap.sessionName)
          .font(.subheadline.weight(.medium))
          .lineLimit(1)
          .truncationMode(.tail)
        Spacer()
        Image(systemName: "chevron.up.chevron.down")
          .font(.caption2)
          .foregroundStyle(.secondary)
      }
      .padding(.horizontal, 8)
      .padding(.vertical, 5)
      .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
    }
    .menuStyle(.borderlessButton)
  }

  private var quotaSection: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("โควต้า & เวลารีเซ็ต")
          .font(.caption.weight(.semibold))
          .foregroundStyle(.secondary)
        Spacer()
        if snap.quotaMeters.isEmpty {
          Text("ยังไม่เชื่อมต่อบัญชี")
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
      }

      if snap.quotaMeters.isEmpty {
        Text("ยังไม่ได้ล็อกอิน OpenCode Go / Console (กำลังใช้โมเดลฟรีหรือ API Key)")
          .font(.caption2)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      } else {
        ForEach(snap.quotaMeters) { meter in
          VStack(alignment: .leading, spacing: 4) {
            HStack {
              Text(meter.label)
                .font(.caption.weight(.semibold))
              Spacer()
              Text(meter.remainingText)
                .font(.caption.weight(.medium))
                .foregroundStyle(quotaColor(remainingPercent: meter.remainingPercent, limited: meter.limited))
                .monospacedDigit()
            }
            progressBar(
              ratio: Double(meter.usedPercent) / 100.0,
              tint: quotaColor(remainingPercent: meter.remainingPercent, limited: meter.limited)
            )
            HStack(spacing: 4) {
              Image(systemName: "clock.arrow.circlepath")
                .font(.caption2)
                .foregroundStyle(.secondary)
              Text("รีเซ็ต: \(meter.resetText)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }
          }
          if meter.id != snap.quotaMeters.last?.id {
            Divider().opacity(0.5)
          }
        }
      }
    }
    .padding(11)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(glassSurfaceBackground(cornerRadius: 14))
  }

  private func dailySection(_ daily: DailyUsageDisplay) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack {
        Text("การใช้งานวันนี้")
          .font(.caption.weight(.semibold))
          .foregroundStyle(.secondary)
        Spacer()
        Text("\(ContextMath.compactCount(daily.tokens.totalTokens)) tokens")
          .font(.caption.weight(.semibold))
          .monospacedDigit()
      }

      Text("\(daily.prompts) prompts · \(daily.steps) steps · \(daily.sessions) sessions")
        .font(.caption2)
        .foregroundStyle(.secondary)
        .monospacedDigit()

      HStack(spacing: 6) {
        tokenChip("In", daily.tokens.input)
        tokenChip("Out", daily.tokens.output)
        tokenChip("Cache", daily.tokens.cache.read + daily.tokens.cache.write)
      }

      if !daily.models.isEmpty {
        Divider().opacity(0.4)
        VStack(alignment: .leading, spacing: 4) {
          ForEach(daily.models.prefix(4)) { row in
            HStack {
              Text(row.modelID)
                .font(.caption2.weight(.medium))
                .lineLimit(1)
              Spacer()
              Text("\(row.steps) steps · \(ContextMath.compactCount(row.totalTokens))")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }
          }
        }
      }

      if !daily.weeklyActivity.isEmpty {
        Divider().opacity(0.4)
        weeklyBarChart(daily.weeklyActivity)
      }

      HStack(spacing: 4) {
        Image(systemName: "clock.arrow.circlepath")
          .font(.caption2)
          .foregroundStyle(.secondary)
        Text("รีเซ็ตรอบวัน (00:00): \(daily.resetText)")
          .font(.caption2)
          .foregroundStyle(.secondary)
          .monospacedDigit()
      }
    }
    .padding(11)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(glassSurfaceBackground(cornerRadius: 14))
  }

  private func weeklyBarChart(_ points: [DailyActivityPoint]) -> some View {
    let maxSteps = max(1, points.map(\.steps).max() ?? 1)
    let total7d = points.reduce(0) { $0 + $1.steps }

    return VStack(alignment: .leading, spacing: 5) {
      HStack {
        Text("กิจกรรม 7 วันล่าสุด")
          .font(.caption2.weight(.medium))
          .foregroundStyle(.secondary)
        Spacer()
        Text("\(total7d) steps")
          .font(.caption2)
          .foregroundStyle(.secondary)
          .monospacedDigit()
      }

      HStack(alignment: .bottom, spacing: 6) {
        ForEach(points) { pt in
          let ratio = Double(pt.steps) / Double(maxSteps)
          let barHeight = pt.steps > 0 ? max(5.0, ratio * 34.0) : 3.0
          VStack(spacing: 3) {
            if pt.steps > 0 {
              Text("\(pt.steps)")
                .font(.system(size: 8.5, weight: pt.isToday ? .bold : .regular))
                .foregroundStyle(pt.isToday ? .green : .secondary)
                .monospacedDigit()
            } else {
              Text(" ")
                .font(.system(size: 8.5))
            }

            RoundedRectangle(cornerRadius: 3, style: .continuous)
              .fill(
                pt.isToday
                  ? Color.green.opacity(0.9)
                  : (pt.steps > 0 ? Color.blue.opacity(0.65) : Color.primary.opacity(0.12))
              )
              .frame(height: barHeight)

            Text(pt.shortLabel)
              .font(.system(size: 9, weight: pt.isToday ? .bold : .regular))
              .foregroundStyle(pt.isToday ? .primary : .secondary)
          }
          .frame(maxWidth: .infinity)
        }
      }
      .frame(height: 58, alignment: .bottom)
    }
  }

  // MARK: - Tab 2: Providers

  private var providersTabContent: some View {
    VStack(alignment: .leading, spacing: 8) {
      if snap.providers.isEmpty {
        Text("กำลังโหลดข้อมูล Providers…")
          .font(.caption)
          .foregroundStyle(.secondary)
          .padding(10)
      } else {
        ForEach(snap.providers) { provider in
          VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center) {
              Text(provider.name)
                .font(.subheadline.weight(.semibold))
              Spacer()
              smallBadge(provider.statusBadge, active: provider.isOnline)
            }

            Text(provider.primaryMetric)
              .font(.caption.weight(.medium))
              .fixedSize(horizontal: false, vertical: true)
              .monospacedDigit()

            if let pct = provider.progressRemainingPercent {
              progressBar(
                ratio: Double(pct) / 100.0,
                tint: quotaColor(remainingPercent: pct, limited: pct == 0)
              )
            }

            if let secondary = provider.secondaryMetric {
              Text(secondary)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .monospacedDigit()
            }

            if let reset = provider.resetText {
              HStack(spacing: 4) {
                Image(systemName: "clock.arrow.circlepath")
                  .font(.caption2)
                  .foregroundStyle(.secondary)
                Text(reset)
                  .font(.caption2)
                  .foregroundStyle(.secondary)
                  .fixedSize(horizontal: false, vertical: true)
                  .monospacedDigit()
              }
            }

            if let urlStr = provider.dashboardURL {
              HStack {
                Spacer()
                Button("เปิด Dashboard ↗") {
                  openURL(urlStr)
                }
                .buttonStyle(.link)
                .font(.caption2)
              }
            }
          }
          .padding(10)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
        }
      }
    }
  }

  // MARK: - Tab 3: Other AI Tools on Mac

  private var otherToolsTabContent: some View {
    VStack(alignment: .leading, spacing: 8) {
      antigravityTrackerCard

      let remainingTools = snap.externalTools.filter { $0.id != "antigravity" }
      if remainingTools.isEmpty && !snap.antigravityActivity.isInstalled && !snap.antigravityActivity.isRunning {
        Text("ไม่พบแอป AI อื่นที่ติดตั้งในเครื่อง")
          .font(.caption)
          .foregroundStyle(.secondary)
          .padding(10)
      } else {
        ForEach(remainingTools) { tool in
          VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center) {
              Text(tool.name)
                .font(.subheadline.weight(.semibold))
              Spacer()
              smallBadge(tool.statusBadge, active: tool.isRunning)
            }

            Text(tool.detail)
              .font(.caption2)
              .foregroundStyle(.secondary)
              .fixedSize(horizontal: false, vertical: true)

            if let urlStr = tool.dashboardURL {
              HStack {
                Spacer()
                Button("\(tool.dashboardLabel ?? "เปิดหน้าเว็บ") ↗") {
                  openURL(urlStr)
                }
                .buttonStyle(.link)
                .font(.caption2)
              }
            }
          }
          .padding(10)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
        }
      }
    }
  }

  private var antigravityTrackerCard: some View {
    let ag = snap.antigravityActivity
    let status = store.agStatus
    let accent: Color = status.isResetDue ? .green : (status.resetAt != nil ? .indigo : .secondary)

    return VStack(alignment: .leading, spacing: 8) {
      HStack(alignment: .center) {
        Text("Antigravity")
          .font(.subheadline.weight(.semibold))
        smallBadge(ag.isRunning ? "กำลังเปิดอยู่" : (ag.isInstalled ? "ติดตั้งแล้ว" : "ไม่พบแอป"), active: ag.isRunning)
        Spacer()
        if ag.isInstalled {
          Button("เปิดแอป ↗") {
            store.openAntigravityApp()
          }
          .buttonStyle(.link)
          .font(.caption2)
        }
      }

      // Model & Remaining % row
      HStack(spacing: 8) {
        Menu {
          ForEach(UsageStore.antigravityModelOptions, id: \.self) { model in
            Button {
              store.setAntigravityModel(model)
            } label: {
              if store.agSelectedModel == model {
                Label(model, systemImage: "checkmark")
              } else {
                Text(model)
              }
            }
          }
        } label: {
          HStack(spacing: 4) {
            Image(systemName: "sparkles")
              .font(.caption2)
              .foregroundStyle(.indigo)
            Text(store.agSelectedModel)
              .font(.caption2.weight(.medium))
              .lineLimit(1)
            Image(systemName: "chevron.up.chevron.down")
              .font(.system(size: 8))
              .foregroundStyle(.secondary)
          }
          .padding(.horizontal, 7)
          .padding(.vertical, 3)
          .background(Color.indigo.opacity(0.14), in: RoundedRectangle(cornerRadius: 6))
        }
        .menuStyle(.borderlessButton)

        Spacer()

        Menu {
          Button("ยังไม่ระบุ (—)") { store.setAntigravityManualPercent(nil) }
          Divider()
          ForEach([100, 75, 50, 25, 10, 0], id: \.self) { pct in
            Button("เหลือ \(pct)%") { store.setAntigravityManualPercent(pct) }
          }
        } label: {
          HStack(spacing: 3) {
            Text(store.agManualRemainingPercent.map { "เหลือ \($0)%" } ?? "ระบุ % เหลือ")
              .font(.caption2.weight(.semibold))
              .foregroundStyle(
                store.agManualRemainingPercent.map { quotaColor(remainingPercent: $0, limited: $0 == 0) } ?? .secondary
              )
              .monospacedDigit()
            Image(systemName: "chevron.down")
              .font(.system(size: 8))
              .foregroundStyle(.secondary)
          }
          .padding(.horizontal, 7)
          .padding(.vertical, 3)
          .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 6))
        }
        .menuStyle(.borderlessButton)
      }

      // Reset countdown section
      VStack(alignment: .leading, spacing: 5) {
        HStack {
          Text(status.source.label)
            .font(.caption2)
            .foregroundStyle(.secondary)
          Spacer()
          if ag.sessionsInWindow > 0 {
            Text("\(ag.sessionsInWindow) แชทใน 5 ชม.")
              .font(.caption2)
              .foregroundStyle(.secondary)
              .monospacedDigit()
          }
        }

        HStack(spacing: 5) {
          Image(systemName: status.isResetDue ? "checkmark.circle.fill" : "clock.arrow.circlepath")
            .font(.caption)
            .foregroundStyle(accent)
          Text(status.resetText)
            .font(.caption.weight(.semibold))
            .foregroundStyle(status.isResetDue ? .green : .primary)
            .monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)
        }

        if status.resetAt != nil {
          progressBar(ratio: status.windowProgress, tint: accent)
        }
      }

      // Quick controls: Start 5h / Exact time picker / Auto
      HStack(spacing: 6) {
        Button("เริ่ม 5 ชม.") {
          store.startAntigravity5hWindow()
        }
        .buttonStyle(.bordered)
        .controlSize(.mini)

        DatePicker("", selection: $store.agPickerDate, displayedComponents: [.hourAndMinute])
          .labelsHidden()
          .datePickerStyle(.compact)
          .controlSize(.mini)
          .frame(width: 68)

        Button("ตั้งเวลา") {
          store.applyAntigravityPickerTime()
        }
        .buttonStyle(.bordered)
        .controlSize(.mini)

        if store.agManualResetAt != nil {
          Button("ออโต้") {
            store.resetAntigravityToAuto()
          }
          .buttonStyle(.plain)
          .font(.caption2)
          .foregroundStyle(.secondary)
        }
      }

      Toggle(isOn: $store.agNotifyOnReset) {
        Text("แจ้งเตือนเมื่อถึงเวลารีเซ็ต")
          .font(.caption2)
          .foregroundStyle(.secondary)
      }
      .toggleStyle(.checkbox)
      .controlSize(.mini)
      .onChange(of: store.agNotifyOnReset) { _, newValue in
        store.persistAntigravityNotify(newValue)
      }
    }
    .padding(10)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color.indigo.opacity(0.08), in: RoundedRectangle(cornerRadius: 9))
    .overlay(
      RoundedRectangle(cornerRadius: 9)
        .strokeBorder(Color.indigo.opacity(0.22), lineWidth: 0.8)
    )
  }

  // MARK: - Footer

  private var footerSection: some View {
    HStack(spacing: 6) {
      Button {
        store.refresh()
      } label: {
        HStack(spacing: 4) {
          Image(systemName: "arrow.clockwise")
            .font(.system(size: 10, weight: .semibold))
          Text("Refresh")
            .font(.system(size: 11, weight: .medium, design: .rounded))
        }
        .fixedSize()
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(glassPillBackground)
      }
      .buttonStyle(BouncyButtonStyle())
      .focusEffectDisabled()
      .disabled(store.isRefreshing)
      .keyboardShortcut("r")

      Button {
        store.toggleWidgetVisible()
      } label: {
        HStack(spacing: 4) {
          Image(systemName: store.widgetVisible ? "macwindow.badge.plus" : "macwindow")
            .font(.system(size: 10, weight: .semibold))
          Text(store.widgetVisible ? "ซ่อน" : "วิดเจ็ต")
            .font(.system(size: 11, weight: .medium, design: .rounded))
        }
        .fixedSize()
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(glassPillBackground)
      }
      .buttonStyle(BouncyButtonStyle())
      .focusEffectDisabled()

      Menu {
        Button("OpenCode Console") { openURL(snap.consoleURL) }
        Button("OpenRouter Credits") { openURL("https://openrouter.ai/settings/credits") }
        Button("Google AI Studio Usage") { openURL("https://aistudio.google.com/usage") }
        Button("Claude Usage") { openURL("https://claude.ai/settings/usage") }
        Button("Gemini Web") { openURL("https://gemini.google.com") }
        Divider()
        Button("เปิดหน้าตั้งค่า (Settings)") {
          if !store.showSettings { store.toggleSettings() }
        }
        Button("รีสตาร์ทแอป OCQuota") {
          store.restartApp()
        }
      } label: {
        HStack(spacing: 4) {
          Image(systemName: "safari")
            .font(.system(size: 10, weight: .semibold))
          Text("Consoles")
            .font(.system(size: 11, weight: .medium, design: .rounded))
        }
        .fixedSize()
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(glassPillBackground)
      }
      .menuStyle(.borderlessButton)
      .fixedSize()
      .focusEffectDisabled()

      Spacer(minLength: 4)

      Button("Restart") {
        store.restartApp()
      }
      .buttonStyle(BouncyButtonStyle())
      .focusEffectDisabled()
      .font(.system(size: 11, weight: .medium, design: .rounded))
      .foregroundStyle(.secondary)
      .fixedSize()
      .help("รีสตาร์ทแอป OCQuota ใหม่")
      .keyboardShortcut("r", modifiers: [.command, .shift])

      Button("Quit") {
        NSApplication.shared.terminate(nil)
      }
      .buttonStyle(BouncyButtonStyle())
      .focusEffectDisabled()
      .font(.system(size: 11, weight: .medium, design: .rounded))
      .foregroundStyle(.secondary)
      .fixedSize()
      .keyboardShortcut("q")
    }
  }

  private var glassPillBackground: some View {
    let isBlack = store.popoverTheme == .blackGlass
    return Capsule()
      .fill(
        LinearGradient(
          colors: isBlack
            ? [Color.white.opacity(0.09), Color.white.opacity(0.04)]
            : [Color.white.opacity(0.14), Color.white.opacity(0.06)],
          startPoint: .top,
          endPoint: .bottom
        )
      )
      .overlay(
        Capsule()
          .strokeBorder(Color.white.opacity(isBlack ? 0.12 : 0.20), lineWidth: 0.75)
      )
  }

  private func glassSurfaceBackground(cornerRadius: CGFloat = 14) -> some View {
    let isBlack = store.popoverTheme == .blackGlass
    return RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
      .fill(
        LinearGradient(
          colors: isBlack
            ? [Color.white.opacity(0.06), Color.white.opacity(0.025)]
            : [Color.white.opacity(0.10), Color.white.opacity(0.04)],
          startPoint: .topLeading,
          endPoint: .bottomTrailing
        )
      )
      .overlay(
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
          .strokeBorder(
            LinearGradient(
              colors: isBlack
                ? [Color.white.opacity(0.13), Color.white.opacity(0.04)]
                : [Color.white.opacity(0.24), Color.white.opacity(0.06)],
              startPoint: .topLeading,
              endPoint: .bottomTrailing
            ),
            lineWidth: 0.75
          )
      )
  }

  // MARK: - Helpers

  private func openURL(_ string: String) {
    if let url = URL(string: string) {
      NSWorkspace.shared.open(url)
    }
  }

  private func smallBadge(_ text: String, active: Bool) -> some View {
    let color: Color = active ? .green : .secondary
    return HStack(spacing: 4) {
      Circle()
        .fill(color)
        .frame(width: 5, height: 5)
      Text(text)
        .font(.caption2.weight(.medium))
        .foregroundStyle(color)
    }
    .padding(.horizontal, 6)
    .padding(.vertical, 2)
    .background(color.opacity(0.14), in: Capsule())
  }

  private func tokenChip(_ label: String, _ count: Int) -> some View {
    HStack(spacing: 3) {
      Text(label)
        .foregroundStyle(.secondary)
      Text(ContextMath.compactCount(count))
        .fontWeight(.medium)
        .monospacedDigit()
    }
    .font(.caption2)
    .padding(.horizontal, 6)
    .padding(.vertical, 2)
    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 4))
  }

  private func progressBar(ratio: Double, tint: Color) -> some View {
    let clamped = max(0.0, min(1.0, ratio))
    let isBlack = store.popoverTheme == .blackGlass
    return GeometryReader { geo in
      ZStack(alignment: .leading) {
        Capsule()
          .fill(Color.white.opacity(0.12))
        Capsule()
          .fill(
            LinearGradient(
              colors: [tint.opacity(0.85), tint],
              startPoint: .leading,
              endPoint: .trailing
            )
          )
          .frame(width: max(clamped > 0 ? 6 : 0, geo.size.width * clamped))
          .shadow(color: isBlack ? Color.clear : tint.opacity(0.55), radius: 4, x: 0, y: 0)
          .animation(.spring(response: 0.45, dampingFraction: 0.78), value: clamped)
      }
    }
    .frame(height: 6)
  }

  private func levelColor(_ level: UsageLevel) -> Color {
    if store.popoverTheme == .blackGlass {
      switch level {
      case .normal: return Color.white.opacity(0.94)
      case .warning: return Color.white.opacity(0.75)
      case .critical: return Color(red: 1.0, green: 0.42, blue: 0.42)
      }
    }
    switch level {
    case .normal: return .green
    case .warning: return .orange
    case .critical: return .red
    }
  }

  private func quotaColor(remainingPercent: Int, limited: Bool) -> Color {
    if store.popoverTheme == .blackGlass {
      if limited || remainingPercent < 10 { return Color(red: 1.0, green: 0.42, blue: 0.42) }
      return Color.white.opacity(0.90)
    }
    if limited || remainingPercent < 10 { return .red }
    if remainingPercent <= 30 { return .orange }
    return .green
  }

  private func timeString(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "HH:mm:ss"
    return formatter.string(from: date)
  }
}

@MainActor
final class UsageStore: ObservableObject {
  static let antigravityModelOptions = [
    "Gemini 4 Neon",
    "Gemini 4 Pro",
    "Gemini 4 Flash",
    "Claude Sonnet",
    "Claude Opus",
  ]

  @Published private(set) var snapshot: UsageSnapshot
  @Published private(set) var isRefreshing: Bool = false
  @Published private(set) var selectedSessionID: String? = nil
  @Published var selectedTab: PopoverTab = .opencode
  @Published var widgetVisible: Bool
  @Published var widgetAlwaysOnTop: Bool
  @Published var widgetCompact: Bool
  @Published var widgetTheme: WidgetTheme
  @Published var widgetOpacity: Double
  @Published var widgetHovered: Bool = false
  @Published var notchExpanded: Bool = false
  @Published var notchPinnedOpen: Bool = false
  @Published var islandAlignLeading: Bool = false
  @Published var menuDropdownShown: Bool = false
  @Published var menuContentRevealed: Bool = false
  @Published var menuAnchorWidth: CGFloat = 124
  @Published var menuDropdownPinned: Bool = false
  @Published var menuDropdownCompact: Bool
  @Published var menuHoverToOpen: Bool
  @Published var popoverTheme: PopoverGlassTheme
  @Published var showSettings: Bool = false
  @Published var refreshIntervalSeconds: Int
  @Published var lowContextThresholdPercent: Int
  var onMenuDropdownSizeChanged: (() -> Void)?
  @Published var menuBarDisplayMode: MenuBarDisplayMode
  @Published var notifyLowContext: Bool
  @Published private(set) var launchAtLogin: Bool
  @Published private(set) var copiedCompact: Bool = false

  // Antigravity tracker state
  @Published var agSelectedModel: String
  @Published private(set) var agManualResetAt: Date?
  @Published var agPickerDate: Date
  @Published var agManualRemainingPercent: Int?
  @Published var agNotifyOnReset: Bool
  @Published private(set) var agStatus: AntigravityStatusSummary

  private let loader = UsageLoader()
  private var refreshGeneration = 0
  private var lastStateFingerprint = LocalOpenCodeStateReader.stateFingerprint()
  private var lastLowContextNotifiedSessionID: String?
  private var notchHoverExitTask: Task<Void, Never>?
  private var widgetController: WidgetWindowController?

  private let visibleKey = "OCQuota.widgetVisible"
  private let onTopKey = "OCQuota.widgetAlwaysOnTop"
  private let compactKey = "OCQuota.widgetCompact"
  private let themeKey = "OCQuota.widgetTheme"
  private let notchPromoAppliedKey = "OCQuota.v21NotchActivated"
  private let opacityKey = "OCQuota.widgetOpacity"
  private let menuDropdownCompactKey = "OCQuota.menuDropdownCompact"
  private let menuHoverKey = "OCQuota.menuHoverToOpen"
  private let popoverThemeKey = "OCQuota.popoverTheme"
  private let refreshIntervalKey = "OCQuota.refreshIntervalSeconds"
  private let lowCtxThresholdKey = "OCQuota.lowContextThresholdPercent"
  private let menuModeKey = "OCQuota.menuBarDisplayMode"
  private let lowCtxNotifyKey = "OCQuota.notifyLowContext"
  private let agModelKey = "OCQuota.agSelectedModel"
  private let agResetKey = "OCQuota.agManualResetAt"
  private let agPercentKey = "OCQuota.agManualRemainingPercent"
  private let agNotifyKey = "OCQuota.agNotifyOnReset"
  private let agNotifiedResetKey = "OCQuota.agLastNotifiedResetAt"

  var menuBarTitle: String {
    if snapshot.errorMessage != nil || snapshot.limit <= 0 {
      return snapshot.title
    }
    let base: String
    switch menuBarDisplayMode {
    case .full:
      base = snapshot.title
    case .compact:
      base = "OC \(snapshot.remainingPercent)%"
    case .withAntigravity:
      let agSuffix: String
      if agStatus.isResetDue {
        agSuffix = " · AG ✓"
      } else if let resetAt = agStatus.resetAt {
        let secs = max(0, Int(resetAt.timeIntervalSinceNow))
        let hrs = secs / 3600
        let mins = (secs % 3600) / 60
        agSuffix = hrs > 0 ? " · AG \(hrs)h" : " · AG \(max(1, mins))m"
      } else {
        agSuffix = ""
      }
      base = "OC \(snapshot.remainingPercent)%\(agSuffix)"
    }
    return base
  }

  init() {
    let defaults = UserDefaults.standard
    let savedVisible = defaults.object(forKey: visibleKey) != nil ? defaults.bool(forKey: visibleKey) : true
    let savedOnTop = defaults.bool(forKey: onTopKey)
    let savedCompact = defaults.bool(forKey: compactKey)
    let savedTheme: WidgetTheme
    if !defaults.bool(forKey: notchPromoAppliedKey) {
      defaults.set(true, forKey: notchPromoAppliedKey)
      defaults.set(WidgetTheme.notchIsland.rawValue, forKey: themeKey)
      savedTheme = .notchIsland
    } else {
      savedTheme = defaults.string(forKey: themeKey).flatMap(WidgetTheme.init(rawValue:)) ?? .notchIsland
    }
    let savedOpacity = defaults.object(forKey: opacityKey) != nil ? defaults.double(forKey: opacityKey) : 1.0
    let savedMenuMode = defaults.string(forKey: menuModeKey).flatMap(MenuBarDisplayMode.init(rawValue:)) ?? .full
    let savedLowCtxNotify = defaults.object(forKey: lowCtxNotifyKey) != nil ? defaults.bool(forKey: lowCtxNotifyKey) : true
    let savedMenuHover = defaults.object(forKey: menuHoverKey) != nil ? defaults.bool(forKey: menuHoverKey) : true
    let savedRefreshInterval = defaults.object(forKey: refreshIntervalKey) != nil ? defaults.integer(forKey: refreshIntervalKey) : 20
    let savedLowCtxThreshold = defaults.object(forKey: lowCtxThresholdKey) != nil ? defaults.integer(forKey: lowCtxThresholdKey) : 15

    let savedAGModel = defaults.string(forKey: agModelKey) ?? "Gemini 4 Neon"
    let savedAGResetTs = defaults.double(forKey: agResetKey)
    let savedAGReset: Date? = savedAGResetTs > 0 ? Date(timeIntervalSince1970: savedAGResetTs) : nil
    let savedAGPct: Int? = defaults.object(forKey: agPercentKey) != nil ? defaults.integer(forKey: agPercentKey) : nil
    let savedAGNotify = defaults.object(forKey: agNotifyKey) != nil ? defaults.bool(forKey: agNotifyKey) : true

    self.widgetVisible = savedVisible
    self.widgetAlwaysOnTop = savedOnTop
    self.widgetCompact = savedCompact
    self.widgetTheme = savedTheme
    self.widgetOpacity = max(0.5, min(1.0, savedOpacity))
    self.menuDropdownCompact = defaults.bool(forKey: menuDropdownCompactKey)
    self.menuHoverToOpen = savedMenuHover
    self.popoverTheme = defaults.string(forKey: popoverThemeKey).flatMap(PopoverGlassTheme.init(rawValue:)) ?? .blackGlass
    self.refreshIntervalSeconds = [10, 20, 60].contains(savedRefreshInterval) ? savedRefreshInterval : 20
    self.lowContextThresholdPercent = [10, 15, 20, 30].contains(savedLowCtxThreshold) ? savedLowCtxThreshold : 15
    self.menuBarDisplayMode = savedMenuMode
    self.notifyLowContext = savedLowCtxNotify
    self.launchAtLogin = SMAppService.mainApp.status == .enabled

    self.agSelectedModel = savedAGModel
    self.agManualResetAt = savedAGReset
    self.agPickerDate = savedAGReset ?? Date().addingTimeInterval(AntigravityTracker.rollingWindowSeconds)
    self.agManualRemainingPercent = savedAGPct
    self.agNotifyOnReset = savedAGNotify

    let initialSnap = UsageSnapshot(
      title: "OC …",
      detail: "กำลังโหลด…",
      sessionName: "",
      sessionStatus: .none,
      modelName: "",
      remaining: 0,
      limit: 0,
      level: .normal,
      quotaSummary: nil
    )
    self.snapshot = initialSnap
    self.agStatus = AntigravityTracker.evaluate(
      activity: initialSnap.antigravityActivity,
      manualResetAt: savedAGReset
    )

    let controller = WidgetWindowController(store: self)
    self.widgetController = controller

    DispatchQueue.main.async { [weak self] in
      self?.widgetController?.sync()
    }

    refresh()
    // Poll local OpenCode Desktop/CLI model files every 2 seconds for near-instant model switch updates,
    // tick the Antigravity reset countdown, and perform full background refresh every 20 seconds.
    Task { [weak self] in
      var tick = 0
      while let self {
        try? await Task.sleep(for: .seconds(2))
        tick += 1
        self.evaluateAntigravityStatus()
        let fp = LocalOpenCodeStateReader.stateFingerprint()
        let maxTicks = max(5, self.refreshIntervalSeconds / 2)
        if fp != self.lastStateFingerprint {
          self.lastStateFingerprint = fp
          self.refresh(force: true)
          tick = 0
        } else if tick >= maxTicks {
          tick = 0
          self.refresh()
        }
      }
    }
  }

  func startAntigravity5hWindow() {
    let target = Date().addingTimeInterval(AntigravityTracker.rollingWindowSeconds)
    agManualResetAt = target
    agPickerDate = target
    UserDefaults.standard.set(target.timeIntervalSince1970, forKey: agResetKey)
    evaluateAntigravityStatus()
    widgetController?.applySettings()
  }

  func applyAntigravityPickerTime() {
    let cal = Calendar.current
    let comps = cal.dateComponents([.hour, .minute], from: agPickerDate)
    let target = AntigravityTracker.nextOccurrence(
      hour: comps.hour ?? 0,
      minute: comps.minute ?? 0,
      from: Date()
    )
    agManualResetAt = target
    agPickerDate = target
    UserDefaults.standard.set(target.timeIntervalSince1970, forKey: agResetKey)
    evaluateAntigravityStatus()
    widgetController?.applySettings()
  }

  func resetAntigravityToAuto() {
    agManualResetAt = nil
    UserDefaults.standard.removeObject(forKey: agResetKey)
    evaluateAntigravityStatus()
    widgetController?.applySettings()
  }

  func setAntigravityModel(_ model: String) {
    agSelectedModel = model
    UserDefaults.standard.set(model, forKey: agModelKey)
    widgetController?.applySettings()
  }

  func setAntigravityManualPercent(_ pct: Int?) {
    agManualRemainingPercent = pct
    if let pct {
      UserDefaults.standard.set(pct, forKey: agPercentKey)
    } else {
      UserDefaults.standard.removeObject(forKey: agPercentKey)
    }
    widgetController?.applySettings()
  }

  func persistAntigravityNotify(_ enabled: Bool) {
    UserDefaults.standard.set(enabled, forKey: agNotifyKey)
  }

  func openAntigravityApp() {
    let url = URL(fileURLWithPath: "/Applications/Antigravity.app")
    NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
  }

  func restartApp() {
    let bundlePath = Bundle.main.bundleURL.path
    let isAppBundle = bundlePath.hasSuffix(".app")
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/bin/sh")
    if isAppBundle {
      process.arguments = ["-c", "sleep 0.4; open \"$1\"", "_", bundlePath]
    } else if let exePath = Bundle.main.executablePath {
      process.arguments = ["-c", "sleep 0.4; \"$1\" &", "_", exePath]
    } else {
      return
    }
    try? process.run()
    NSApplication.shared.terminate(nil)
  }

  private func evaluateAntigravityStatus() {
    let evaluated = AntigravityTracker.evaluate(
      activity: snapshot.antigravityActivity,
      manualResetAt: agManualResetAt,
      now: Date()
    )
    agStatus = evaluated

    if agNotifyOnReset, evaluated.isResetDue, let resetAt = evaluated.resetAt {
      let ts = Int64(resetAt.timeIntervalSince1970)
      let lastNotified = Int64(UserDefaults.standard.double(forKey: agNotifiedResetKey))
      if ts != lastNotified {
        UserDefaults.standard.set(Double(ts), forKey: agNotifiedResetKey)
        if agManualRemainingPercent != nil {
          setAntigravityManualPercent(100)
        }
        sendMacNotification(
          title: "OCQuota · Antigravity",
          body: "ครบเวลารีเซ็ตโควต้า (\(agSelectedModel)) แล้ว พร้อมใช้งานต่อครับ"
        )
      }
    }
  }

  private func sendMacNotification(title: String, body: String) {
    let safeTitle = title.replacingOccurrences(of: "\"", with: "\\\"")
    let safeBody = body.replacingOccurrences(of: "\"", with: "\\\"")
    let script = "display notification \"\(safeBody)\" with title \"\(safeTitle)\" sound name \"Glass\""
    DispatchQueue.global(qos: .utility).async {
      let proc = Process()
      proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
      proc.arguments = ["-e", script]
      try? proc.run()
    }
  }

  func setWidgetVisible(_ visible: Bool) {
    widgetVisible = visible
    UserDefaults.standard.set(visible, forKey: visibleKey)
    widgetController?.sync()
  }

  func toggleWidgetVisible() {
    setWidgetVisible(!widgetVisible)
  }

  func toggleWidgetAlwaysOnTop() {
    setWidgetAlwaysOnTop(!widgetAlwaysOnTop)
  }

  func setWidgetAlwaysOnTop(_ onTop: Bool) {
    widgetAlwaysOnTop = onTop
    UserDefaults.standard.set(onTop, forKey: onTopKey)
    if !widgetVisible {
      setWidgetVisible(true)
    } else {
      widgetController?.applySettings()
    }
  }

  func toggleWidgetCompact() {
    setWidgetCompact(!widgetCompact)
  }

  func setWidgetCompact(_ compact: Bool) {
    widgetCompact = compact
    UserDefaults.standard.set(compact, forKey: compactKey)
    DispatchQueue.main.async { [weak self] in
      self?.widgetController?.applySettings()
    }
  }

  func resetWidgetPosition() {
    widgetController?.resetPosition()
  }

  func toggleMenuDropdownCompact() {
    setMenuDropdownCompact(!menuDropdownCompact)
  }

  func setMenuDropdownCompact(_ compact: Bool) {
    menuDropdownCompact = compact
    UserDefaults.standard.set(compact, forKey: menuDropdownCompactKey)
    DispatchQueue.main.async { [weak self] in
      self?.onMenuDropdownSizeChanged?()
    }
  }

  func toggleSettings() {
    showSettings.toggle()
    DispatchQueue.main.async { [weak self] in
      self?.onMenuDropdownSizeChanged?()
    }
  }

  func setMenuHoverToOpen(_ enabled: Bool) {
    menuHoverToOpen = enabled
    UserDefaults.standard.set(enabled, forKey: menuHoverKey)
  }

  func setPopoverTheme(_ theme: PopoverGlassTheme) {
    popoverTheme = theme
    UserDefaults.standard.set(theme.rawValue, forKey: popoverThemeKey)
  }

  func setRefreshInterval(_ seconds: Int) {
    refreshIntervalSeconds = seconds
    UserDefaults.standard.set(seconds, forKey: refreshIntervalKey)
  }

  func setLowContextThreshold(_ percent: Int) {
    lowContextThresholdPercent = percent
    UserDefaults.standard.set(percent, forKey: lowCtxThresholdKey)
  }

  func setNotifyLowContext(_ enabled: Bool) {
    notifyLowContext = enabled
    UserDefaults.standard.set(enabled, forKey: lowCtxNotifyKey)
  }

  func sendTestNotification() {
    sendMacNotification(
      title: "OCQuota · ทดสอบการแจ้งเตือน",
      body: "ระบบแจ้งเตือนพร้อมใช้งานแล้ว (Context < \(lowContextThresholdPercent)% และ Antigravity Reset)"
    )
  }

  func resetAllSettings() {
    setMenuBarDisplayMode(.full)
    setMenuHoverToOpen(true)
    setMenuDropdownCompact(false)
    setRefreshInterval(20)
    setWidgetTheme(.notchIsland)
    setWidgetOpacity(1.0)
    setWidgetAlwaysOnTop(false)
    setWidgetCompact(false)
    setNotifyLowContext(true)
    setLowContextThreshold(15)
    persistAntigravityNotify(true)
    agNotifyOnReset = true
    resetWidgetPosition()
  }

  func setWidgetTheme(_ theme: WidgetTheme) {
    notchHoverExitTask?.cancel()
    notchExpanded = false
    notchPinnedOpen = false
    widgetHovered = false
    widgetTheme = theme
    UserDefaults.standard.set(theme.rawValue, forKey: themeKey)
    if !widgetVisible {
      setWidgetVisible(true)
    } else {
      DispatchQueue.main.async { [weak self] in
        self?.widgetController?.applySettings()
      }
    }
  }

  func setWidgetHovered(_ hovering: Bool) {
    widgetHovered = hovering
  }

  func handleNotchHover(_ hovering: Bool) {
    notchHoverExitTask?.cancel()
    if hovering {
      if !notchExpanded {
        widgetController?.setNotchExpanded(true)
      }
    } else if !notchPinnedOpen {
      notchHoverExitTask = Task { [weak self] in
        try? await Task.sleep(for: .milliseconds(260))
        guard let self, !Task.isCancelled, !self.notchPinnedOpen else { return }
        self.widgetController?.setNotchExpanded(false)
      }
    }
  }

  func toggleNotchPin() {
    notchHoverExitTask?.cancel()
    if notchPinnedOpen {
      notchPinnedOpen = false
      widgetController?.setNotchExpanded(false)
    } else {
      notchPinnedOpen = true
      widgetController?.setNotchExpanded(true)
    }
  }

  func cycleWidgetTheme() {
    setWidgetTheme(widgetTheme.next())
  }

  func setWidgetOpacity(_ opacity: Double) {
    widgetOpacity = max(0.5, min(1.0, opacity))
    UserDefaults.standard.set(widgetOpacity, forKey: opacityKey)
    widgetController?.applySettings()
  }

  func setMenuBarDisplayMode(_ mode: MenuBarDisplayMode) {
    menuBarDisplayMode = mode
    UserDefaults.standard.set(mode.rawValue, forKey: menuModeKey)
  }

  func toggleNotifyLowContext() {
    notifyLowContext.toggle()
    UserDefaults.standard.set(notifyLowContext, forKey: lowCtxNotifyKey)
  }

  func toggleLaunchAtLogin() {
    do {
      if SMAppService.mainApp.status == .enabled {
        try SMAppService.mainApp.unregister()
      } else {
        try SMAppService.mainApp.register()
      }
    } catch {
      // Ignore if running outside signed app bundle
    }
    launchAtLogin = SMAppService.mainApp.status == .enabled
  }

  func copyCompactCommand() {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString("/compact", forType: .string)
    copiedCompact = true
    Task { [weak self] in
      try? await Task.sleep(for: .seconds(1.8))
      self?.copiedCompact = false
    }
  }

  private func checkLowContextAlert(_ snap: UsageSnapshot) {
    guard notifyLowContext, snap.limit > 0, let sid = snap.sessionID else { return }
    let threshold = lowContextThresholdPercent
    if snap.remainingPercent > threshold + 10 {
      if lastLowContextNotifiedSessionID == sid {
        lastLowContextNotifiedSessionID = nil
      }
      return
    }
    if snap.remainingPercent <= threshold && lastLowContextNotifiedSessionID != sid {
      lastLowContextNotifiedSessionID = sid
      sendMacNotification(
        title: "OCQuota · Context ใกล้เต็ม (\(snap.remainingPercent)%)",
        body: "Session \"\(snap.sessionName)\" เหลือ \(ContextMath.compactCount(snap.remaining)) tokens แนะนำใช้ /compact"
      )
    }
  }

  func selectSession(_ sessionID: String?) {
    selectedSessionID = sessionID
    refresh(force: true)
  }

  func refresh(force: Bool = false) {
    if isRefreshing && !force { return }
    refreshGeneration += 1
    let gen = refreshGeneration
    isRefreshing = true
    let currentLoader = loader
    let targetSession = selectedSessionID
    Task { [weak self] in
      let loaded = await Task.detached(priority: .userInitiated) {
        currentLoader.load(selectedSessionID: targetSession)
      }.value
      guard let self, self.refreshGeneration == gen else { return }
      self.snapshot = loaded
      self.evaluateAntigravityStatus()
      self.checkLowContextAlert(loaded)
      self.isRefreshing = false
      if self.widgetTheme != .notchIsland {
        self.widgetController?.applySettings()
      }
    }
  }
}
