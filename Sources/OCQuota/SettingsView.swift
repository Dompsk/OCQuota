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

        Toggle(isOn: $store.hideMenuBarItem) {
          Text(store.t("ซ่อนจากแถบเมนูด้านบน (เปิดด้วย ⌥⇧O)", "Hide from menu bar (open with ⌥⇧O)"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.hideMenuBarItem) { _, newValue in
          store.setHideMenuBarItem(newValue)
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
            Text(store.t("30 วิ", "30s")).tag(30)
            Text(store.t("60 วิ", "60s")).tag(60)
            Text(store.t("120 วิ", "120s")).tag(120)
          }
          .labelsHidden()
          .pickerStyle(.menu)
          .controlSize(.small)
          .frame(width: 110)
          .onChange(of: store.refreshIntervalSeconds) { _, newValue in
            store.setRefreshInterval(newValue)
          }
        }
      }

      // Section 2: Alerts & Monthly Budget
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
              ForEach([5, 10, 15, 20, 25, 30, 40, 50], id: \.self) { value in
                Text("\(value)%").tag(value)
              }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .controlSize(.mini)
            .frame(width: 84)
            .onChange(of: store.lowContextThresholdPercent) { _, newValue in
              store.setLowContextThreshold(newValue)
            }
          }
        }

        Toggle(isOn: $store.notifyProviderQuota) {
          Text(store.t("แจ้งเตือนเมื่อโควต้า Provider เหลือน้อย", "Provider low-quota alert"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.notifyProviderQuota) { _, newValue in
          store.setNotifyProviderQuota(newValue)
        }

        if store.notifyProviderQuota {
          HStack {
            Text(store.t("เตือนโควต้าเมื่อเหลือต่ำกว่า", "Quota alert below"))
              .font(.caption2)
              .foregroundStyle(.secondary)
            Spacer()
            Picker("", selection: $store.providerQuotaThresholdPercent) {
              ForEach([5, 10, 15, 20, 25, 30, 40, 50], id: \.self) { value in
                Text("\(value)%").tag(value)
              }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .controlSize(.mini)
            .frame(width: 84)
            .onChange(of: store.providerQuotaThresholdPercent) { _, newValue in
              store.setProviderQuotaThreshold(newValue)
            }
          }
        }

        Toggle(isOn: $store.notifyBudget) {
          Text(store.t("แจ้งเตือนงบรายเดือน (80% / 100%)", "Monthly budget alerts (80% / 100%)"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.notifyBudget) { _, newValue in
          store.setNotifyBudget(newValue)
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
            if store.monthlyBudgetUSD > 0 && !UsageStore.budgetPresetOptions.contains(store.monthlyBudgetUSD) {
              Text(String(format: "$%g", store.monthlyBudgetUSD)).tag(store.monthlyBudgetUSD)
            }
          }
          .labelsHidden()
          .pickerStyle(.menu)
          .controlSize(.small)
          .frame(width: 82)
          .onChange(of: store.monthlyBudgetUSD) { _, newValue in
            store.setMonthlyBudgetUSD(newValue)
            store.budgetDraftText = newValue > 0 ? String(format: "%g", newValue) : ""
          }

          TextField("$", text: $store.budgetDraftText)
            .frame(width: 64)
            .controlSize(.mini)
            .multilineTextAlignment(.trailing)
            .help(store.t("กรอกงบเองแล้วกด Enter", "Type a custom budget and press Enter"))
            .onSubmit {
              if let value = Double(store.budgetDraftText), value.isFinite, value >= 0, value <= 100_000 {
                store.setMonthlyBudgetUSD(value)
              } else {
                store.budgetDraftText = store.monthlyBudgetUSD > 0 ? String(format: "%g", store.monthlyBudgetUSD) : ""
              }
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

      // Section 3: Antigravity & Local Tools
      settingsCard(title: store.t("Antigravity & เครื่องมือในเครื่อง", "Antigravity & Local Tools"), icon: "gauge.with.dots.needle.33percent") {
        HStack {
          VStack(alignment: .leading, spacing: 1) {
            Text(store.t("โมเดลที่ติดตาม", "Tracked model"))
              .font(.caption)
            Text("\(store.agSelectedModel) · AG \(store.agPercentDisplayShort)")
              .font(.system(size: 9.5))
              .foregroundStyle(.secondary)
              .monospacedDigit()
          }
          Spacer()
          Text(store.agStatus.resetText)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }

        Toggle(isOn: $store.agNotifyOnReset) {
          Text(store.t("แจ้งเตือนเมื่อครบรอบรีเซ็ต Antigravity", "Notify when Antigravity window resets"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.agNotifyOnReset) { _, newValue in
          store.persistAntigravityNotify(newValue)
        }

        HStack(spacing: 8) {
          Button(store.t("เริ่มรอบ 5 ชม.", "Start 5h window")) {
            store.startAntigravity5hWindow()
          }
          .buttonStyle(.bordered)
          .controlSize(.mini)

          Button(store.t("เปิด Antigravity", "Open Antigravity")) {
            store.openAntigravityApp()
          }
          .buttonStyle(.bordered)
          .controlSize(.mini)

          Spacer()
        }

        Toggle(isOn: $store.scanExternalTools) {
          Text(store.t("สแกนเครื่องมือในเครื่อง (Claude Code, Codex ฯลฯ)", "Scan local tools (Claude Code, Codex, etc.)"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.scanExternalTools) { _, newValue in
          store.setScanExternalTools(newValue)
        }

        Toggle(isOn: $store.scanAntigravity) {
          Text(store.t("สแกนกิจกรรม Antigravity", "Scan Antigravity activity"))
            .font(.caption)
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .onChange(of: store.scanAntigravity) { _, newValue in
          store.setScanAntigravity(newValue)
        }

        Text(store.t(
          "เครื่องมือในเครื่อง (Gemini CLI, Claude Code, Codex CLI ฯลฯ) แสดงในแท็บ Providers รายละเอียดรอบ 5 ชม. เปิดได้จากโหมดย่อในแถบเมนู",
          "Local tools (Gemini CLI, Claude Code, Codex CLI, etc.) appear in the Providers tab. The 5-hour detail is available from compact menu-bar view."
        ))
        .font(.system(size: 9.5))
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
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

        Divider().opacity(0.35)

        VStack(alignment: .leading, spacing: 4) {
          Text(store.t("วินิจฉัย / Diagnostics", "Diagnostics"))
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)

          HStack {
            Text(store.t("SSE Live", "SSE Live"))
              .font(.caption2)
              .foregroundStyle(.secondary)
            Spacer()
            Text(store.sseConnected ? store.t("เชื่อมต่ออยู่", "Connected") : store.t("ไม่ได้เชื่อมต่อ (ใช้ Polling)", "Disconnected (polling)"))
              .font(.caption2)
              .monospacedDigit()
          }

          HStack {
            Text(store.t("อัปเดตล่าสุด", "Last updated"))
              .font(.caption2)
              .foregroundStyle(.secondary)
            Spacer()
            Text(store.snapshot.updatedAt, style: .time)
              .font(.caption2)
              .monospacedDigit()
          }

          HStack {
            Text(store.t("ข้อผิดพลาดล่าสุด", "Last error"))
              .font(.caption2)
              .foregroundStyle(.secondary)
            Spacer()
            Text(store.snapshot.errorMessage ?? store.t("ไม่มี", "None"))
              .font(.caption2)
              .foregroundStyle(store.snapshot.errorMessage == nil ? Color.secondary : Color.red)
              .lineLimit(1)
              .truncationMode(.middle)
          }

          HStack(spacing: 8) {
            Button(store.t("คัดลอกข้อมูลวินิจฉัย", "Copy Diagnostics")) {
              store.copyDiagnostics()
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)

            if let msg = store.diagnosticsStatusMessage {
              Text(msg)
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            Spacer()
          }
        }
      }
    }
    .onAppear {
      if store.budgetDraftText.isEmpty && store.monthlyBudgetUSD > 0 {
        store.budgetDraftText = String(format: "%g", store.monthlyBudgetUSD)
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
