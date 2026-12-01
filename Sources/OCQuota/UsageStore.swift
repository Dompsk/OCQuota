import AppKit
import OCQuotaCore
import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class UsageStore: ObservableObject {
  static let antigravityModelOptions = [
    "Gemini 4 Neon",
    "Gemini 4 Pro",
    "Gemini 4 Flash",
    "Claude Sonnet",
    "Claude Opus",
  ]

  static let budgetPresetOptions: [Double] = [0, 10, 20, 50, 100, 200]
  static let agQuotaReferencePresets: [Int] = [40, 80, 150, 300]
  static let appVersion: String = (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "3.1.0"

  @Published private(set) var snapshot: UsageSnapshot
  @Published private(set) var isRefreshing: Bool = false
  @Published private(set) var selectedSessionID: String? = nil
  @Published var selectedTab: PopoverTab = .opencode
  @Published var language: AppLanguage
  @Published private(set) var sseConnected: Bool = false
  @Published var widgetVisible: Bool
  @Published var widgetAlwaysOnTop: Bool
  @Published var widgetCompact: Bool
  @Published var widgetAutoHideFullScreen: Bool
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
  @Published var compactShowAGDetail: Bool = false
  @Published var menuHoverToOpen: Bool
  @Published var menuBarShowRing: Bool
  @Published var globalHotkeyEnabled: Bool
  @Published var popoverTheme: PopoverGlassTheme
  @Published var showSettings: Bool = false
  @Published var refreshIntervalSeconds: Int
  @Published var lowContextThresholdPercent: Int
  @Published var monthlyBudgetUSD: Double
  @Published private(set) var exportStatusMessage: String? = nil
  var onMenuDropdownSizeChanged: (() -> Void)?
  var onGlobalHotkeyEnabledChanged: ((Bool) -> Void)?
  @Published var menuBarDisplayMode: MenuBarDisplayMode
  @Published var notifyLowContext: Bool
  @Published private(set) var launchAtLogin: Bool
  @Published private(set) var copiedCompact: Bool = false

  // Live Response Timer state
  @Published private(set) var isAIResponding: Bool = false
  @Published private(set) var liveResponseElapsed: Double = 0
  @Published private(set) var lastResponseDuration: Double? = nil
  @Published private(set) var lastResponseTokensPerSec: Double? = nil

  // Update Checker state
  @Published private(set) var latestUpdate: ReleaseUpdateInfo? = nil
  @Published private(set) var isCheckingUpdates: Bool = false
  @Published private(set) var updateCheckNote: String? = nil

  // Antigravity tracker state
  @Published var agSelectedModel: String
  @Published private(set) var agManualResetAt: Date?
  @Published var agPickerDate: Date
  @Published var agManualRemainingPercent: Int?
  @Published private(set) var agCalibratedTurnsAtSet: Int?
  @Published var agQuotaReferenceTurns: Int
  @Published var agNotifyOnReset: Bool
  @Published private(set) var agStatus: AntigravityStatusSummary
  @Published private(set) var agQuotaEstimate: AntigravityQuotaEstimate

  private let loader = UsageLoader()
  private var eventWatcher: OpenCodeEventWatcher?
  private var responseStartedAt: Date?
  private var responseTickTask: Task<Void, Never>?
  private var refreshGeneration = 0
  private var lastStateFingerprint = LocalOpenCodeStateReader.stateFingerprint()
  private var lastLowContextNotifiedSessionID: String?
  private var notchHoverExitTask: Task<Void, Never>?
  private var widgetController: WidgetWindowController?

  private let languageKey = "OCQuota.language"
  private let visibleKey = "OCQuota.widgetVisible"
  private let onTopKey = "OCQuota.widgetAlwaysOnTop"
  private let compactKey = "OCQuota.widgetCompact"
  private let autoHideFullScreenKey = "OCQuota.widgetAutoHideFullScreen"
  private let themeKey = "OCQuota.widgetTheme"
  private let notchPromoAppliedKey = "OCQuota.v21NotchActivated"
  private let opacityKey = "OCQuota.widgetOpacity"
  private let menuDropdownCompactKey = "OCQuota.menuDropdownCompact"
  private let menuHoverKey = "OCQuota.menuHoverToOpen"
  private let menuRingKey = "OCQuota.menuBarShowRing"
  private let globalHotkeyKey = "OCQuota.globalHotkeyEnabled"
  private let popoverThemeKey = "OCQuota.popoverTheme"
  private let refreshIntervalKey = "OCQuota.refreshIntervalSeconds"
  private let lowCtxThresholdKey = "OCQuota.lowContextThresholdPercent"
  private let monthlyBudgetKey = "OCQuota.monthlyBudgetUSD"
  private let budgetNotified80Key = "OCQuota.budgetNotified80Month"
  private let budgetNotified100Key = "OCQuota.budgetNotified100Month"
  private let menuModeKey = "OCQuota.menuBarDisplayMode"
  private let lowCtxNotifyKey = "OCQuota.notifyLowContext"
  private let agModelKey = "OCQuota.agSelectedModel"
  private let agResetKey = "OCQuota.agManualResetAt"
  private let agPercentKey = "OCQuota.agManualRemainingPercent"
  private let agCalTurnsKey = "OCQuota.agCalibratedTurnsAtSet"
  private let agRefTurnsKey = "OCQuota.agQuotaReferenceTurns"
  private let agNotifyKey = "OCQuota.agNotifyOnReset"
  private let agNotifiedResetKey = "OCQuota.agLastNotifiedResetAt"
  private let lastUpdateCheckKey = "OCQuota.lastUpdateCheckTimestamp"

  var agPercentDisplayShort: String {
    if agStatus.isResetDue { return "100%" }
    return agQuotaEstimate.isEstimated ? "~\(agQuotaEstimate.percent)%" : "\(agQuotaEstimate.percent)%"
  }

  /// Convenience localization helper for Thai / English UI strings.
  func t(_ th: String, _ en: String) -> String {
    language == .th ? th : en
  }

  var monthlySpendUSD: Double {
    snapshot.monthlyUsage?.cost ?? snapshot.dailyUsage?.cost ?? 0.0
  }

  var budgetStatus: BudgetStatus {
    BudgetEvaluator.evaluate(spentUSD: monthlySpendUSD, limitUSD: monthlyBudgetUSD)
  }

  var menuBarTitle: String {
    if snapshot.errorMessage != nil || snapshot.limit <= 0 {
      return snapshot.title
    }
    switch menuBarDisplayMode {
    case .full:
      return snapshot.title
    case .compact:
      return "OC \(snapshot.remainingPercent)%"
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
      return "OC \(snapshot.remainingPercent)%\(agSuffix)"
    }
  }

  init() {
    let defaults = UserDefaults.standard
    let savedLang = defaults.string(forKey: languageKey).flatMap(AppLanguage.init(rawValue:)) ?? .th
    let savedVisible = defaults.object(forKey: visibleKey) != nil ? defaults.bool(forKey: visibleKey) : true
    let savedOnTop = defaults.bool(forKey: onTopKey)
    let savedCompact = defaults.bool(forKey: compactKey)
    let savedAutoHideFullScreen = defaults.object(forKey: autoHideFullScreenKey) != nil ? defaults.bool(forKey: autoHideFullScreenKey) : true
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
    let savedMenuRing = defaults.object(forKey: menuRingKey) != nil ? defaults.bool(forKey: menuRingKey) : true
    let savedGlobalHotkey = defaults.object(forKey: globalHotkeyKey) != nil ? defaults.bool(forKey: globalHotkeyKey) : true
    let savedRefreshInterval = defaults.object(forKey: refreshIntervalKey) != nil ? defaults.integer(forKey: refreshIntervalKey) : 20
    let savedLowCtxThreshold = defaults.object(forKey: lowCtxThresholdKey) != nil ? defaults.integer(forKey: lowCtxThresholdKey) : 15
    let savedBudget = defaults.double(forKey: monthlyBudgetKey)

    let savedAGModel = defaults.string(forKey: agModelKey) ?? "Gemini 4 Neon"
    let savedAGResetTs = defaults.double(forKey: agResetKey)
    let savedAGReset: Date? = savedAGResetTs > 0 ? Date(timeIntervalSince1970: savedAGResetTs) : nil
    let savedAGPct: Int? = defaults.object(forKey: agPercentKey) != nil ? defaults.integer(forKey: agPercentKey) : nil
    let savedAGCalTurns: Int? = defaults.object(forKey: agCalTurnsKey) != nil ? defaults.integer(forKey: agCalTurnsKey) : nil
    let savedAGRefTurns = defaults.object(forKey: agRefTurnsKey) != nil ? defaults.integer(forKey: agRefTurnsKey) : 80
    let savedAGNotify = defaults.object(forKey: agNotifyKey) != nil ? defaults.bool(forKey: agNotifyKey) : true

    self.language = savedLang
    self.widgetVisible = savedVisible
    self.widgetAlwaysOnTop = savedOnTop
    self.widgetCompact = savedCompact
    self.widgetAutoHideFullScreen = savedAutoHideFullScreen
    self.widgetTheme = savedTheme
    self.widgetOpacity = max(0.5, min(1.0, savedOpacity))
    self.menuDropdownCompact = defaults.bool(forKey: menuDropdownCompactKey)
    self.menuHoverToOpen = savedMenuHover
    self.menuBarShowRing = savedMenuRing
    self.globalHotkeyEnabled = savedGlobalHotkey
    self.popoverTheme = defaults.string(forKey: popoverThemeKey).flatMap(PopoverGlassTheme.init(rawValue:)) ?? .blackGlass
    self.refreshIntervalSeconds = [10, 20, 60].contains(savedRefreshInterval) ? savedRefreshInterval : 20
    self.lowContextThresholdPercent = [10, 15, 20, 30].contains(savedLowCtxThreshold) ? savedLowCtxThreshold : 15
    self.monthlyBudgetUSD = max(0, savedBudget)
    self.menuBarDisplayMode = savedMenuMode
    self.notifyLowContext = savedLowCtxNotify
    self.launchAtLogin = SMAppService.mainApp.status == .enabled

    let resolvedAGRefTurns = Self.agQuotaReferencePresets.contains(savedAGRefTurns) ? savedAGRefTurns : 80
    self.agSelectedModel = savedAGModel
    self.agManualResetAt = savedAGReset
    self.agPickerDate = savedAGReset ?? Date().addingTimeInterval(AntigravityTracker.rollingWindowSeconds)
    self.agManualRemainingPercent = savedAGPct
    self.agCalibratedTurnsAtSet = savedAGCalTurns
    self.agQuotaReferenceTurns = resolvedAGRefTurns
    self.agNotifyOnReset = savedAGNotify

    let initialSnap = UsageSnapshot(
      title: "OC …",
      detail: savedLang == .th ? "กำลังโหลด…" : "Loading…",
      sessionName: "",
      sessionStatus: .none,
      modelName: "",
      remaining: 0,
      limit: 0,
      level: .normal,
      quotaSummary: nil
    )
    self.snapshot = initialSnap
    let initialAGStatus = AntigravityTracker.evaluate(
      activity: initialSnap.antigravityActivity,
      manualResetAt: savedAGReset
    )
    self.agStatus = initialAGStatus
    self.agQuotaEstimate = AntigravityTracker.estimateRemainingPercent(
      turnsInWindow: initialSnap.antigravityActivity.turnsInWindow,
      referenceTurns: resolvedAGRefTurns,
      calibratedPercent: savedAGPct,
      calibratedTurnsAtSet: savedAGCalTurns,
      isResetDue: initialAGStatus.isResetDue
    )

    let controller = WidgetWindowController(store: self)
    self.widgetController = controller

    DispatchQueue.main.async { [weak self] in
      self?.widgetController?.sync()
    }

    startEventStream()
    refresh(force: true)
    checkForUpdatesIfNeeded()

    // Poll local OpenCode Desktop/CLI model files every 2 seconds for instant model-switch updates,
    // tick the Antigravity reset countdown, check full-screen auto-hide, and perform periodic fallback refresh.
    Task { [weak self] in
      var tick = 0
      while let self {
        try? await Task.sleep(for: .seconds(2))
        tick += 1
        self.evaluateAntigravityStatus()
        self.widgetController?.refreshFullScreenVisibility()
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

  private func startEventStream() {
    let watcher = OpenCodeEventWatcher(
      debounceMilliseconds: 650,
      onRelevantEvent: { [weak self] _ in
        Task { @MainActor [weak self] in
          self?.refresh()
        }
      },
      onActivityStateChanged: { [weak self] busy in
        Task { @MainActor [weak self] in
          self?.handleAIActivityTransition(isBusy: busy)
        }
      },
      onConnectionChanged: { [weak self] connected in
        Task { @MainActor [weak self] in
          self?.sseConnected = connected
        }
      }
    )
    self.eventWatcher = watcher
    watcher.start()
  }

  // MARK: - Live Response Timer

  private func handleAIActivityTransition(isBusy: Bool) {
    if isBusy {
      if !isAIResponding {
        isAIResponding = true
        responseStartedAt = Date()
        liveResponseElapsed = 0
        responseTickTask?.cancel()
        responseTickTask = Task { [weak self] in
          while let self, !Task.isCancelled, self.isAIResponding {
            try? await Task.sleep(for: .milliseconds(200))
            if let started = self.responseStartedAt {
              self.liveResponseElapsed = max(0, Date().timeIntervalSince(started))
            }
          }
        }
      }
    } else if isAIResponding {
      isAIResponding = false
      responseTickTask?.cancel()
      responseTickTask = nil
      if let started = responseStartedAt {
        let elapsed = max(0.1, Date().timeIntervalSince(started))
        lastResponseDuration = elapsed
        liveResponseElapsed = elapsed
        responseStartedAt = nil
        // Refresh immediately to capture output tokens for tok/s calculation
        refresh(force: true)
      }
    }
  }

  // MARK: - GitHub Update Checker

  private func checkForUpdatesIfNeeded() {
    let lastCheck = UserDefaults.standard.double(forKey: lastUpdateCheckKey)
    let twelveHours: TimeInterval = 12 * 3600
    if Date().timeIntervalSince1970 - lastCheck < twelveHours {
      return
    }
    checkForUpdates(manual: false)
  }

  func checkForUpdates(manual: Bool) {
    guard !isCheckingUpdates else { return }
    isCheckingUpdates = true
    if manual { updateCheckNote = nil }
    let current = Self.appVersion
    Task { [weak self] in
      let result = await Task.detached(priority: .utility) {
        UpdateChecker.checkLatest(currentVersion: current)
      }.value
      guard let self else { return }
      self.isCheckingUpdates = false
      UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: self.lastUpdateCheckKey)
      if let result {
        self.latestUpdate = result
        if manual {
          self.updateCheckNote = result.isUpdateAvailable
            ? self.t("พบเวอร์ชันใหม่ v\(result.latestVersion)!", "New version v\(result.latestVersion) available!")
            : self.t("ใช้งานเวอร์ชันล่าสุดแล้ว (v\(result.currentVersion)) ✓", "You're up to date (v\(result.currentVersion)) ✓")
        }
      } else if manual {
        self.updateCheckNote = self.t("ไม่สามารถเชื่อมต่อ GitHub ได้", "Could not reach GitHub")
      }
    }
  }

  // MARK: - Language & Budget & Export

  func setLanguage(_ lang: AppLanguage) {
    language = lang
    UserDefaults.standard.set(lang.rawValue, forKey: languageKey)
  }

  func setMonthlyBudgetUSD(_ amount: Double) {
    monthlyBudgetUSD = max(0, amount)
    UserDefaults.standard.set(monthlyBudgetUSD, forKey: monthlyBudgetKey)
    checkMonthlyBudgetAlert(snapshot)
  }

  func exportUsageReport(format: ExportFormat) {
    let content: String
    let ext: String
    let contentType: UTType

    switch format {
    case .csv:
      content = UsageReportExporter.makeCSV(from: snapshot)
      ext = "csv"
      contentType = .commaSeparatedText
    case .json:
      content = UsageReportExporter.makeJSON(from: snapshot)
      ext = "json"
      contentType = .json
    }

    let panel = NSSavePanel()
    panel.allowedContentTypes = [contentType]
    panel.nameFieldStringValue = UsageReportExporter.defaultFilename(format: ext)
    panel.canCreateDirectories = true
    panel.title = t("ส่งออกรายงานการใช้งาน OCQuota", "Export OCQuota Usage Report")

    NSApp.activate(ignoringOtherApps: true)
    let response = panel.runModal()
    guard response == .OK, let url = panel.url else { return }

    do {
      try content.write(to: url, atomically: true, encoding: .utf8)
      exportStatusMessage = t("บันทึก \(url.lastPathComponent) แล้ว ✓", "Saved \(url.lastPathComponent) ✓")
    } catch {
      exportStatusMessage = t("บันทึกไม่สำเร็จ: \(error.localizedDescription)", "Export failed: \(error.localizedDescription)")
    }

    Task { [weak self] in
      try? await Task.sleep(for: .seconds(3.5))
      self?.exportStatusMessage = nil
    }
  }

  // MARK: - Antigravity Controls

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
      let currentTurns = snapshot.antigravityActivity.turnsInWindow
      agCalibratedTurnsAtSet = currentTurns
      UserDefaults.standard.set(pct, forKey: agPercentKey)
      UserDefaults.standard.set(currentTurns, forKey: agCalTurnsKey)
    } else {
      agCalibratedTurnsAtSet = nil
      UserDefaults.standard.removeObject(forKey: agPercentKey)
      UserDefaults.standard.removeObject(forKey: agCalTurnsKey)
    }
    evaluateAntigravityStatus()
    widgetController?.applySettings()
  }

  func setAntigravityQuotaReferenceTurns(_ turns: Int) {
    agQuotaReferenceTurns = max(10, turns)
    UserDefaults.standard.set(agQuotaReferenceTurns, forKey: agRefTurnsKey)
    evaluateAntigravityStatus()
    widgetController?.applySettings()
  }

  func toggleCompactAGDetail() {
    compactShowAGDetail.toggle()
    DispatchQueue.main.async { [weak self] in
      self?.onMenuDropdownSizeChanged?()
    }
  }

  func openAntigravityTabInFullView() {
    compactShowAGDetail = false
    selectedTab = .otherTools
    showSettings = false
    setMenuDropdownCompact(false)
  }

  func persistAntigravityNotify(_ enabled: Bool) {
    UserDefaults.standard.set(enabled, forKey: agNotifyKey)
  }

  func openAntigravityApp() {
    let url = URL(fileURLWithPath: "/Applications/Antigravity.app")
    NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
  }

  func restartApp() {
    eventWatcher?.stop()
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

  // MARK: - Notifications

  private func evaluateAntigravityStatus() {
    let evaluated = AntigravityTracker.evaluate(
      activity: snapshot.antigravityActivity,
      manualResetAt: agManualResetAt,
      now: Date()
    )
    agStatus = evaluated
    agQuotaEstimate = AntigravityTracker.estimateRemainingPercent(
      turnsInWindow: snapshot.antigravityActivity.turnsInWindow,
      referenceTurns: agQuotaReferenceTurns,
      calibratedPercent: agManualRemainingPercent,
      calibratedTurnsAtSet: agCalibratedTurnsAtSet,
      isResetDue: evaluated.isResetDue
    )

    if agNotifyOnReset, evaluated.isResetDue, let resetAt = evaluated.resetAt {
      let ts = Int64(resetAt.timeIntervalSince1970)
      let lastNotified = Int64(UserDefaults.standard.double(forKey: agNotifiedResetKey))
      if ts != lastNotified {
        UserDefaults.standard.set(Double(ts), forKey: agNotifiedResetKey)
        if agManualRemainingPercent != nil {
          setAntigravityManualPercent(nil)
        }
        sendMacNotification(
          title: "OCQuota · Antigravity",
          body: t(
            "ครบเวลารีเซ็ตโควต้า (\(agSelectedModel)) แล้ว พร้อมใช้งานต่อครับ",
            "Quota reset reached for \(agSelectedModel). Ready to continue."
          )
        )
      }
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
        title: t(
          "OCQuota · Context ใกล้เต็ม (\(snap.remainingPercent)%)",
          "OCQuota · Low Context (\(snap.remainingPercent)%)"
        ),
        body: t(
          "Session \"\(snap.sessionName)\" เหลือ \(ContextMath.compactCount(snap.remaining)) tokens แนะนำใช้ /compact",
          "Session \"\(snap.sessionName)\" has \(ContextMath.compactCount(snap.remaining)) tokens left. Consider /compact."
        )
      )
    }
  }

  private func checkMonthlyBudgetAlert(_ snap: UsageSnapshot) {
    let status = BudgetEvaluator.evaluate(
      spentUSD: snap.monthlyUsage?.cost ?? snap.dailyUsage?.cost ?? 0.0,
      limitUSD: monthlyBudgetUSD
    )
    let monthKey = snap.monthlyUsage?.monthKey ?? BudgetEvaluator.monthKey(for: Date())
    let defaults = UserDefaults.standard

    switch status.level {
    case .exceeded100:
      if defaults.string(forKey: budgetNotified100Key) != monthKey {
        defaults.set(monthKey, forKey: budgetNotified100Key)
        sendMacNotification(
          title: t("OCQuota · เกินงบรายเดือนแล้ว!", "OCQuota · Monthly Budget Exceeded!"),
          body: String(
            format: t(
              "ค่าใช้จ่ายเดือนนี้ $%.2f / $%.0f (%d%%)",
              "Monthly spend reached $%.2f / $%.0f (%d%%)"
            ),
            status.spentUSD,
            status.limitUSD,
            status.usedPercent
          )
        )
      }
    case .warning80:
      if defaults.string(forKey: budgetNotified80Key) != monthKey {
        defaults.set(monthKey, forKey: budgetNotified80Key)
        sendMacNotification(
          title: t("OCQuota · งบรายเดือนถึง \(status.usedPercent)%", "OCQuota · Monthly Budget at \(status.usedPercent)%"),
          body: String(
            format: t(
              "ใช้ไปแล้ว $%.2f จากงบ $%.0f (เหลือ $%.2f)",
              "Spent $%.2f of $%.0f budget ($%.2f left)"
            ),
            status.spentUSD,
            status.limitUSD,
            status.remainingUSD
          )
        )
      }
    case .disabled, .ok:
      break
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

  func sendTestNotification() {
    sendMacNotification(
      title: t("OCQuota · ทดสอบการแจ้งเตือน", "OCQuota · Test Notification"),
      body: t(
        "ระบบแจ้งเตือนพร้อมใช้งานแล้ว (Context < \(lowContextThresholdPercent)%, Budget และ Antigravity Reset)",
        "Notifications active (Context < \(lowContextThresholdPercent)%, Budget & Antigravity Reset)"
      )
    )
  }

  // MARK: - Widget & Menu Bar Settings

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

  func setMenuBarShowRing(_ enabled: Bool) {
    menuBarShowRing = enabled
    UserDefaults.standard.set(enabled, forKey: menuRingKey)
  }

  func setGlobalHotkeyEnabled(_ enabled: Bool) {
    globalHotkeyEnabled = enabled
    UserDefaults.standard.set(enabled, forKey: globalHotkeyKey)
    onGlobalHotkeyEnabledChanged?(enabled)
  }

  func setWidgetAutoHideFullScreen(_ enabled: Bool) {
    widgetAutoHideFullScreen = enabled
    UserDefaults.standard.set(enabled, forKey: autoHideFullScreenKey)
    widgetController?.refreshFullScreenVisibility()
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

  func resetAllSettings() {
    setLanguage(.th)
    setPopoverTheme(.blackGlass)
    setMenuBarDisplayMode(.full)
    setMenuHoverToOpen(true)
    setMenuBarShowRing(true)
    setGlobalHotkeyEnabled(true)
    setMenuDropdownCompact(false)
    setRefreshInterval(20)
    setWidgetTheme(.notchIsland)
    setWidgetOpacity(1.0)
    setWidgetAlwaysOnTop(false)
    setWidgetCompact(false)
    setWidgetAutoHideFullScreen(true)
    setNotifyLowContext(true)
    setLowContextThreshold(15)
    setMonthlyBudgetUSD(0)
    setAntigravityQuotaReferenceTurns(80)
    setAntigravityManualPercent(nil)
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

  func selectSession(_ sessionID: String?) {
    selectedSessionID = sessionID
    refresh(force: true)
  }

  func refresh(force: Bool = false, forceModels: Bool = false) {
    if isRefreshing && !force { return }
    refreshGeneration += 1
    let gen = refreshGeneration
    isRefreshing = true
    let currentLoader = loader
    let targetSession = selectedSessionID
    Task { [weak self] in
      let loaded = await Task.detached(priority: .userInitiated) {
        currentLoader.load(selectedSessionID: targetSession, forceRefreshModels: forceModels)
      }.value
      guard let self, self.refreshGeneration == gen else { return }
      let prevOutput = (self.snapshot.lastTokens?.output ?? 0) + (self.snapshot.lastTokens?.reasoning ?? 0)
      self.snapshot = loaded
      // Sync live response timer fallback from session status & compute tok/s
      if loaded.sessionStatus == .active && !self.isAIResponding {
        self.handleAIActivityTransition(isBusy: true)
      } else if loaded.sessionStatus != .active && self.isAIResponding {
        self.handleAIActivityTransition(isBusy: false)
      }
      if let dur = self.lastResponseDuration, dur >= 0.2, let tok = loaded.lastTokens {
        let genTok = tok.output + tok.reasoning
        if genTok > 0 && genTok != prevOutput {
          self.lastResponseTokensPerSec = Double(genTok) / dur
        }
      }
      self.evaluateAntigravityStatus()
      self.checkLowContextAlert(loaded)
      self.checkMonthlyBudgetAlert(loaded)
      self.isRefreshing = false
      if self.widgetTheme != .notchIsland {
        self.widgetController?.applySettings()
      }
    }
  }
}
