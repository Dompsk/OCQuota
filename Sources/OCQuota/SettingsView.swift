import OCQuotaCore
import SwiftUI

struct SettingsContentView: View {
  @ObservedObject var store: UsageStore

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      // Section 1: Menu Bar & Window
      settingsCard(title: store.t("แถบเมนู & หน้าต่าง", "Menu Bar & Window"), icon: "menubar.rectangle") {
        HStack {
          Text(store.t("ภาษา / Language", "Language"))
            .font(.caption)
          Spacer()
          Picker("", selection: $store.language) {
            ForEach(AppLanguage.allCases) { lang in
              Text(lang.shortLabel).tag(lang)
            }
          }
          .labelsHidden()
          .pickerStyle(.segmented)
          .controlSize(.small)
          .frame(width: 120)
          .onChange(of: store.language) { _, newValue in
            store.setLanguage(newValue)
          }
        }

        HStack {
          Text(store.t("ธีมกระจก", "Glass Theme"))
            .font(.caption)
          Spacer()
          Picker("", selection: $store.popoverTheme) {
            ForEach(PopoverGlassTheme.allCases) { t in
              Text(t.label(for: store.language)).tag(t)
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
          Text(store.t("รูปแบบแถบเมนู", "Menu Bar Format"))
            .font(.caption)
          Spacer()
          Picker("", selection: $store.menuBarDisplayMode) {
            ForEach(MenuBarDisplayMode.allCases) { mode in
              Text(mode.label(for: store.language)).tag(mode)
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
          Text(store.t("ชี้เมาส์บนแถบเมนูเพื่อเปิดอัตโนมัติ", "Hover menu bar item to open"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.menuHoverToOpen) { _, newValue in
          store.setMenuHoverToOpen(newValue)
        }

        Toggle(isOn: $store.menuBarShowRing) {
          Text(store.t("แสดงไอคอนวงแหวนบนแถบเมนู", "Show mini ring icon in menu bar"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.menuBarShowRing) { _, newValue in
          store.setMenuBarShowRing(newValue)
        }

        Toggle(isOn: $store.globalHotkeyEnabled) {
          Text(store.t("คีย์ลัดเรียกเปิดจากทุกแอป (⌥⇧O)", "Global hotkey from any app (⌥⇧O)"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.globalHotkeyEnabled) { _, newValue in
          store.setGlobalHotkeyEnabled(newValue)
        }

        Toggle(isOn: $store.menuDropdownCompact) {
          Text(store.t("แสดงหน้าต่างแถบเมนูแบบย่อ", "Compact dropdown view"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.menuDropdownCompact) { _, newValue in
          store.setMenuDropdownCompact(newValue)
        }

        HStack {
          VStack(alignment: .leading, spacing: 1) {
            Text(store.t("รีเฟรชอัตโนมัติทุก", "Fallback refresh"))
              .font(.caption)
            Text(
              store.sseConnected
                ? store.t("SSE Live เชื่อมต่ออยู่ (อัปเดตทันที)", "SSE Live connected (instant updates)")
                : store.t("กำลังใช้โหมด Polling", "Polling mode active")
            )
            .font(.system(size: 9.5))
            .foregroundStyle(.secondary)
          }
          Spacer()
          Picker("", selection: $store.refreshIntervalSeconds) {
            Text(store.t("10 วิ", "10s")).tag(10)
            Text(store.t("20 วิ", "20s")).tag(20)
            Text(store.t("60 วิ", "60s")).tag(60)
          }
          .labelsHidden()
          .pickerStyle(.segmented)
          .controlSize(.small)
          .frame(width: 140)
          .onChange(of: store.refreshIntervalSeconds) { _, newValue in
            store.setRefreshInterval(newValue)
          }
        }
      }

      // Section 2: Desktop Widget
      settingsCard(title: store.t("วิดเจ็ตบนหน้าจอ", "Desktop Widget"), icon: "macwindow") {
        Toggle(isOn: $store.widgetVisible) {
          Text(store.t("แสดงวิดเจ็ต", "Show desktop widget"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.widgetVisible) { _, newValue in
          store.setWidgetVisible(newValue)
        }

        VStack(alignment: .leading, spacing: 5) {
          Text(store.t("สไตล์วิดเจ็ต", "Widget Style"))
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
            Text(store.t("ความโปร่งใสวิดเจ็ต", "Widget Opacity"))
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
            Text(store.t("ให้วิดเจ็ตลอยทับหน้าต่างอื่น", "Keep widget always on top"))
              .font(.caption)
          }
          .toggleStyle(.switch)
          .controlSize(.mini)
          .onChange(of: store.widgetAlwaysOnTop) { _, newValue in
            store.setWidgetAlwaysOnTop(newValue)
          }

          Toggle(isOn: $store.widgetCompact) {
            Text(store.t("ย่อขนาดวิดเจ็ต", "Compact widget"))
              .font(.caption)
          }
          .toggleStyle(.switch)
          .controlSize(.mini)
          .onChange(of: store.widgetCompact) { _, newValue in
            store.setWidgetCompact(newValue)
          }
        }

        Toggle(isOn: $store.widgetAutoHideFullScreen) {
          Text(store.t("ซ่อนวิดเจ็ตอัตโนมัติเมื่อเปิดเต็มจอ", "Auto-hide widget in full-screen"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.widgetAutoHideFullScreen) { _, newValue in
          store.setWidgetAutoHideFullScreen(newValue)
        }

        HStack {
          Spacer()
          Button(store.t("รีเซ็ตตำแหน่งวิดเจ็ต", "Reset Position")) {
            store.resetWidgetPosition()
          }
          .buttonStyle(.bordered)
          .controlSize(.mini)
        }
      }

      // Section 3: Alerts & Monthly Budget
      settingsCard(title: store.t("การแจ้งเตือน & งบรายเดือน", "Alerts & Monthly Budget"), icon: "bell.badge") {
        Toggle(isOn: $store.notifyLowContext) {
          Text(store.t("แจ้งเตือนเมื่อ Context ใกล้เต็ม", "Low context alert"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.notifyLowContext) { _, newValue in
          store.setNotifyLowContext(newValue)
        }

        if store.notifyLowContext {
          HStack {
            Text(store.t("เตือนเมื่อเหลือต่ำกว่า", "Alert below"))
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
          Text(store.t("แจ้งเตือนเมื่อ Antigravity ครบเวลารีเซ็ต", "Antigravity reset alert"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.agNotifyOnReset) { _, newValue in
          store.persistAntigravityNotify(newValue)
        }

        Divider().opacity(0.35)

        HStack {
          VStack(alignment: .leading, spacing: 1) {
            Text(store.t("งบค่าใช้จ่ายรายเดือน (USD)", "Monthly Spend Budget (USD)"))
              .font(.caption)
            Text(
              String(
                format: store.t("เดือนนี้ใช้ไป $%.2f (เตือนที่ 80%% & 100%%)", "Spent $%.2f this month (alerts at 80%% & 100%%)"),
                store.monthlySpendUSD
              )
            )
            .font(.system(size: 9.5))
            .foregroundStyle(.secondary)
            .monospacedDigit()
          }
          Spacer()
          Picker("", selection: $store.monthlyBudgetUSD) {
            Text(store.t("ปิด", "Off")).tag(0.0)
            Text("$10").tag(10.0)
            Text("$20").tag(20.0)
            Text("$50").tag(50.0)
            Text("$100").tag(100.0)
            Text("$200").tag(200.0)
          }
          .labelsHidden()
          .pickerStyle(.menu)
          .controlSize(.small)
          .frame(width: 82)
          .onChange(of: store.monthlyBudgetUSD) { _, newValue in
            store.setMonthlyBudgetUSD(newValue)
          }
        }

        HStack {
          Spacer()
          Button(store.t("ทดสอบแจ้งเตือน", "Test Alert")) {
            store.sendTestNotification()
          }
          .buttonStyle(.bordered)
          .controlSize(.mini)
        }
      }

      // Section 4: Data & Export
      settingsCard(title: store.t("ส่งออกรายงานการใช้งาน", "Export Usage Report"), icon: "square.and.arrow.up") {
        HStack(spacing: 8) {
          Button {
            store.exportUsageReport(format: .csv)
          } label: {
            Label("Export CSV", systemImage: "tablecells")
              .font(.caption)
          }
          .buttonStyle(.bordered)
          .controlSize(.small)

          Button {
            store.exportUsageReport(format: .json)
          } label: {
            Label("Export JSON", systemImage: "curlybraces")
              .font(.caption)
          }
          .buttonStyle(.bordered)
          .controlSize(.small)

          Spacer()
        }

        if let msg = store.exportStatusMessage {
          Text(msg)
            .font(.caption2)
            .foregroundStyle(.secondary)
        } else {
          Text(
            store.t(
              "รวมยอด Token วันนี้/เดือนนี้ แยกตามโมเดล กราฟ 7 วัน และ Providers",
              "Includes daily/monthly tokens, model breakdown, 7-day activity & providers"
            )
          )
          .font(.system(size: 9.5))
          .foregroundStyle(.secondary)
        }
      }

      // Section 5: System
      settingsCard(title: store.t("ระบบ", "System"), icon: "gearshape.2") {
        Toggle(isOn: Binding(
          get: { store.launchAtLogin },
          set: { _ in store.toggleLaunchAtLogin() }
        )) {
          Text(store.t("เปิดอัตโนมัติตอนเปิดเครื่อง", "Launch at Login"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)

        Divider().opacity(0.35)

        HStack(spacing: 8) {
          Button {
            store.checkForUpdates(manual: true)
          } label: {
            if store.isCheckingUpdates {
              Text(store.t("กำลังเช็ค…", "Checking…"))
            } else {
              Text(store.t("เช็คอัปเดต", "Check Updates"))
            }
          }
          .buttonStyle(.bordered)
          .controlSize(.mini)
          .disabled(store.isCheckingUpdates)

          if let upd = store.latestUpdate, upd.isUpdateAvailable {
            Button(store.t("อัปเดตเป็น v\(upd.latestVersion) ↗", "Update v\(upd.latestVersion) ↗")) {
              if let url = URL(string: upd.releaseURL) {
                NSWorkspace.shared.open(url)
              }
            }
            .buttonStyle(.link)
            .font(.caption2.weight(.semibold))
          } else if let note = store.updateCheckNote {
            Text(note)
              .font(.caption2)
              .foregroundStyle(.secondary)
              .lineLimit(1)
          }

          Spacer()
        }

        HStack(spacing: 8) {
          Button(store.t("รีสตาร์ทแอป", "Restart")) {
            store.restartApp()
          }
          .buttonStyle(.bordered)
          .controlSize(.small)

          Button(store.t("คืนค่าเริ่มต้น", "Reset Defaults")) {
            store.resetAllSettings()
          }
          .buttonStyle(.bordered)
          .controlSize(.small)

          Spacer()

          Text("v\(UsageStore.appVersion) · SSE")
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
    let isBlack = store.popoverTheme == .blackGlass
    return VStack(alignment: .leading, spacing: 8) {
      Label(title, systemImage: icon)
        .font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)
      content()
    }
    .padding(11)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      RoundedRectangle(cornerRadius: 14, style: .continuous)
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
          RoundedRectangle(cornerRadius: 14, style: .continuous)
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
    )
  }
}
