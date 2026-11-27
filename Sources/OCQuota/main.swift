import AppKit
import OCQuotaCore
import SwiftUI

enum PopoverTab: String, CaseIterable, Identifiable {
  case opencode = "OpenCode"
  case providers = "Providers"
  case otherTools = "AI อื่นๆ"

  var id: String { rawValue }
}

@main
struct OCQuotaApp: App {
  @StateObject private var store = UsageStore()

  var body: some Scene {
    MenuBarExtra {
      QuotaPopoverView(store: store)
    } label: {
      Text(store.snapshot.title)
        .monospacedDigit()
    }
    .menuBarExtraStyle(.window)
  }
}

struct QuotaPopoverView: View {
  @ObservedObject var store: UsageStore

  private var snap: UsageSnapshot { store.snapshot }

  var body: some View {
    VStack(alignment: .leading, spacing: 11) {
      headerSection

      Picker("", selection: $store.selectedTab) {
        ForEach(PopoverTab.allCases) { tab in
          Text(tab.rawValue).tag(tab)
        }
      }
      .pickerStyle(.segmented)
      .labelsHidden()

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
      .frame(height: 410)

      Divider()
      footerSection
    }
    .padding(14)
    .frame(width: 380)
  }

  // MARK: - Header

  private var headerSection: some View {
    HStack(alignment: .center, spacing: 8) {
      Text("OCQuota")
        .font(.headline)
      statusBadge
      Spacer()
      if store.isRefreshing {
        ProgressView()
          .controlSize(.small)
          .scaleEffect(0.75)
      } else {
        Text("อัปเดต \(timeString(snap.updatedAt))")
          .font(.caption2)
          .foregroundStyle(.secondary)
          .monospacedDigit()
      }
    }
  }

  private var statusBadge: some View {
    let color: Color
    let text: String
    if snap.errorMessage != nil {
      color = .red
      text = "เชื่อมต่อไม่ได้"
    } else {
      switch snap.sessionStatus {
      case .active:
        color = .green
        text = snap.sessionStatus.label
      case .recent:
        color = .blue
        text = store.selectedSessionID == nil ? snap.sessionStatus.label : "เลือก Session"
      case .none:
        color = .secondary
        text = snap.sessionStatus.label
      }
    }

    return HStack(spacing: 4) {
      Circle()
        .fill(color)
        .frame(width: 6, height: 6)
      Text(text)
        .font(.caption2.weight(.medium))
        .foregroundStyle(color)
    }
    .padding(.horizontal, 7)
    .padding(.vertical, 2)
    .background(color.opacity(0.14), in: Capsule())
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

        if let total = snap.sessionTotalTokens, total.totalTokens > 0 {
          Text("สะสมทั้ง session: \(ContextMath.compactCount(total.totalTokens)) tokens")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }

        HStack(spacing: 4) {
          Image(systemName: "arrow.counterclockwise")
            .font(.caption2)
            .foregroundStyle(.secondary)
          Text("Reset context: \(snap.contextResetHint)")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
      } else {
        Text(snap.detail)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
    }
    .padding(10)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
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
    .padding(10)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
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
    .padding(10)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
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
      if snap.externalTools.isEmpty {
        Text("ไม่พบแอป AI อื่นที่ติดตั้งในเครื่อง")
          .font(.caption)
          .foregroundStyle(.secondary)
          .padding(10)
      } else {
        ForEach(snap.externalTools) { tool in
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

  // MARK: - Footer

  private var footerSection: some View {
    HStack(spacing: 8) {
      Button {
        store.refresh()
      } label: {
        Label("Refresh", systemImage: "arrow.clockwise")
      }
      .buttonStyle(.bordered)
      .controlSize(.small)
      .disabled(store.isRefreshing)
      .keyboardShortcut("r")

      Button {
        store.toggleWidgetVisible()
      } label: {
        Label(
          store.widgetVisible ? "ซ่อนวิดเจ็ต" : "วิดเจ็ต",
          systemImage: store.widgetVisible ? "macwindow.badge.plus" : "macwindow"
        )
      }
      .buttonStyle(.bordered)
      .controlSize(.small)

      Menu {
        Button("OpenCode Console") { openURL(snap.consoleURL) }
        Button("OpenRouter Credits") { openURL("https://openrouter.ai/settings/credits") }
        Button("Google AI Studio Usage") { openURL("https://aistudio.google.com/usage") }
        Button("Claude Usage") { openURL("https://claude.ai/settings/usage") }
        Button("Gemini Web") { openURL("https://gemini.google.com") }
        Divider()
        Menu("สไตล์วิดเจ็ต (\(store.widgetTheme.shortName))") {
          ForEach(WidgetTheme.allCases) { theme in
            Button {
              store.setWidgetTheme(theme)
            } label: {
              if store.widgetTheme == theme {
                Label(theme.displayName, systemImage: "checkmark")
              } else {
                Text(theme.displayName)
              }
            }
          }
        }
        Button(store.widgetAlwaysOnTop ? "วางวิดเจ็ตบน Desktop" : "ให้วิดเจ็ตลอยทับหน้าต่างอื่น") {
          store.toggleWidgetAlwaysOnTop()
        }
        Button(store.widgetCompact ? "ขยายขนาดวิดเจ็ต" : "ย่อขนาดวิดเจ็ต") {
          store.toggleWidgetCompact()
        }
      } label: {
        Label("Consoles", systemImage: "safari")
      }
      .menuStyle(.borderedButton)
      .controlSize(.small)

      Spacer()

      Button("Quit") {
        NSApplication.shared.terminate(nil)
      }
      .buttonStyle(.plain)
      .font(.caption)
      .foregroundStyle(.secondary)
      .keyboardShortcut("q")
    }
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
    return GeometryReader { geo in
      ZStack(alignment: .leading) {
        Capsule()
          .fill(Color.primary.opacity(0.12))
        Capsule()
          .fill(tint)
          .frame(width: max(clamped > 0 ? 4 : 0, geo.size.width * clamped))
      }
    }
    .frame(height: 6)
  }

  private func levelColor(_ level: UsageLevel) -> Color {
    switch level {
    case .normal: return .green
    case .warning: return .orange
    case .critical: return .red
    }
  }

  private func quotaColor(remainingPercent: Int, limited: Bool) -> Color {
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
  @Published private(set) var snapshot: UsageSnapshot
  @Published private(set) var isRefreshing: Bool = false
  @Published private(set) var selectedSessionID: String? = nil
  @Published var selectedTab: PopoverTab = .opencode
  @Published var widgetVisible: Bool
  @Published var widgetAlwaysOnTop: Bool
  @Published var widgetCompact: Bool
  @Published var widgetTheme: WidgetTheme

  private let loader = UsageLoader()
  private var refreshGeneration = 0
  private var lastStateFingerprint = LocalOpenCodeStateReader.stateFingerprint()
  private var widgetController: WidgetWindowController?

  private let visibleKey = "OCQuota.widgetVisible"
  private let onTopKey = "OCQuota.widgetAlwaysOnTop"
  private let compactKey = "OCQuota.widgetCompact"
  private let themeKey = "OCQuota.widgetTheme"

  init() {
    let defaults = UserDefaults.standard
    let savedVisible = defaults.object(forKey: visibleKey) != nil ? defaults.bool(forKey: visibleKey) : true
    let savedOnTop = defaults.bool(forKey: onTopKey)
    let savedCompact = defaults.bool(forKey: compactKey)
    let savedTheme = defaults.string(forKey: themeKey).flatMap(WidgetTheme.init(rawValue:)) ?? .glassRing

    self.widgetVisible = savedVisible
    self.widgetAlwaysOnTop = savedOnTop
    self.widgetCompact = savedCompact
    self.widgetTheme = savedTheme

    snapshot = UsageSnapshot(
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

    let controller = WidgetWindowController(store: self)
    self.widgetController = controller

    DispatchQueue.main.async { [weak self] in
      self?.widgetController?.sync()
    }

    refresh()
    // Poll local OpenCode Desktop/CLI model files every 2 seconds for near-instant model switch updates,
    // and perform full background refresh every 20 seconds.
    Task { [weak self] in
      var tick = 0
      while let self {
        try? await Task.sleep(for: .seconds(2))
        tick += 1
        let fp = LocalOpenCodeStateReader.stateFingerprint()
        if fp != self.lastStateFingerprint {
          self.lastStateFingerprint = fp
          self.refresh(force: true)
          tick = 0
        } else if tick >= 10 {
          tick = 0
          self.refresh()
        }
      }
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
    widgetAlwaysOnTop.toggle()
    UserDefaults.standard.set(widgetAlwaysOnTop, forKey: onTopKey)
    if !widgetVisible {
      setWidgetVisible(true)
    } else {
      widgetController?.applySettings()
    }
  }

  func toggleWidgetCompact() {
    widgetCompact.toggle()
    UserDefaults.standard.set(widgetCompact, forKey: compactKey)
    DispatchQueue.main.async { [weak self] in
      self?.widgetController?.applySettings()
    }
  }

  func setWidgetTheme(_ theme: WidgetTheme) {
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

  func cycleWidgetTheme() {
    setWidgetTheme(widgetTheme.next())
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
      self.isRefreshing = false
      self.widgetController?.applySettings()
    }
  }
}
