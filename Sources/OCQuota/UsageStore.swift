import AppKit
import OCQuotaCore
import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

/// Throttled, thread-safe cache for the external-tool filesystem scan.
private final class ThrottledToolScanner: @unchecked Sendable {
  private let lock = NSLock()
  private let interval: TimeInterval
  private var lastRun: Date = .distantPast
  private var cachedVersion: String?
  private var cachedLanguage: DisplayLanguage = .th
  private var cached: [ExternalToolDisplay] = []

  init(interval: TimeInterval = 30) {
    self.interval = interval
  }

  func scan(openCodeVersion version: String?, now: Date, language: DisplayLanguage = .th) -> [ExternalToolDisplay] {
    lock.lock()
    let stale = now.timeIntervalSince(lastRun) >= interval || cachedVersion != version || cachedLanguage != language
    if !stale {
      let result = cached
      lock.unlock()
      return result
    }
    lock.unlock()

    let result = LocalToolInspector.scan(openCodeVersion: version, language: language)

    lock.lock()
    cached = result
    cachedVersion = version
    cachedLanguage = language
    lastRun = now
    lock.unlock()
    return result
  }

  func invalidate() {
    lock.lock()
    lastRun = .distantPast
    lock.unlock()
  }
}

/// Throttled, thread-safe cache for the Antigravity transcript scan.
private final class ThrottledAntigravityScanner: @unchecked Sendable {
  private let lock = NSLock()
  private let interval: TimeInterval
  private var lastRun: Date = .distantPast
  private var cachedLanguage: DisplayLanguage = .th
  private var cached = AntigravityActivityInfo()

  init(interval: TimeInterval = 20) {
    self.interval = interval
  }

  func scan(now: Date, language: DisplayLanguage = .th) -> AntigravityActivityInfo {
    lock.lock()
    if now.timeIntervalSince(lastRun) < interval && cachedLanguage == language {
      let result = cached
      lock.unlock()
      return result
    }
    lock.unlock()

    let result = LocalToolInspector.scanAntigravityActivity(now: now, language: language)

    lock.lock()
    cached = result
    cachedLanguage = language
    lastRun = now
    lock.unlock()
    return result
  }

  func invalidate() {
    lock.lock()
    lastRun = .distantPast
    lock.unlock()
  }
}

private let throttledToolScanner = ThrottledToolScanner(interval: 30)
private let throttledAntigravityScanner = ThrottledAntigravityScanner(interval: 20)

/// Thread-safe mirror of the scan toggles so the loader's @Sendable closures can read them.
private final class ScanSettingsHolder: @unchecked Sendable {
  private let lock = NSLock()
  private var extEnabled = true
  private var agEnabled = true

  var isExternalToolsEnabled: Bool {
    lock.lock()
    defer { lock.unlock() }
    return extEnabled
  }

  var isAntigravityEnabled: Bool {
    lock.lock()
    defer { lock.unlock() }
    return agEnabled
  }

  func update(ext: Bool? = nil, ag: Bool? = nil) {
    lock.lock()
    defer { lock.unlock() }
    if let ext { extEnabled = ext }
    if let ag { agEnabled = ag }
  }
}

private let scanSettings = ScanSettingsHolder()

@MainActor
final class UsageStore: ObservableObject {
  static let antigravityModelOptions = AntigravityModelGuideItem.allModels.map(\.name)
  static let budgetPresetOptions: [Double] = [0, 10, 20, 50, 100, 200]
  static let agQuotaReferencePresets: [Int] = [40, 80, 150, 300]
  static let appVersion: String = (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "3.4.0"

  @Published private(set) var snapshot: UsageSnapshot
  @Published private(set) var historyPoints: [HistoryChartPoint] = []
  @Published private(set) var isRefreshing: Bool = false
  @Published private(set) var selectedSessionID: String? = nil
  @Published var selectedTab: PopoverTab = .opencode
  @Published var sessionSearchText: String = ""
  @Published private(set) var diagnosticsStatusMessage: String? = nil
  @Published var language: AppLanguage
  @Published private(set) var sseConnected: Bool = false
  @Published var menuDropdownShown: Bool = false
  @Published var menuContentRevealed: Bool = false
  @Published var menuAnchorWidth: CGFloat = 124
  @Published var menuDropdownPinned: Bool = false
  @Published var menuDropdownCompact: Bool
  @Published var compactShowAGDetail: Bool = false
  @Published var menuHoverToOpen: Bool
  @Published var menuBarShowRing: Bool
  @Published var hideMenuBarItem: Bool
  @Published var globalHotkeyEnabled: Bool
  @Published var popoverTheme: PopoverGlassTheme
  @Published var showSettings: Bool = false
  @Published var showAGGuide: Bool = false
  @Published var showDailyDetails = false
  @Published var showOtherProviders = false
  @Published var codexCopiedModelID: String?
  @Published var showCodexGuide = false
  @Published var showOCGuide: Bool = false
  @Published var ocGuideGroup: OpenCodeModelGuideItem.Group = .go
  @Published var ocExpandedModelID: String? = nil
  @Published var ocCopiedModelID: String? = nil
  var isGuideOpen: Bool { showAGGuide || showOCGuide || showCodexGuide }
  @Published var refreshIntervalSeconds: Int
  @Published var lowContextThresholdPercent: Int
  @Published var monthlyBudgetUSD: Double
  @Published private(set) var exportStatusMessage: String? = nil
  var onMenuDropdownSizeChanged: (() -> Void)?
  var onGlobalHotkeyEnabledChanged: ((Bool) -> Void)?
  @Published var menuBarDisplayMode: MenuBarDisplayMode
  @Published var notifyLowContext: Bool
  @Published var notifyProviderQuota: Bool
  @Published var providerQuotaThresholdPercent: Int
  @Published var notifyBudget: Bool
  @Published var scanExternalTools: Bool
  @Published var scanAntigravity: Bool
  /// Draft text for the custom-budget field in Settings (not persisted directly).
  @Published var budgetDraftText: String = ""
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

  /// Re-enabled external-tool & Antigravity filesystem scans, but throttled/cached so refreshes stay fast.
  private let loader = UsageLoader(
    toolScanner: { version, language in
      scanSettings.isExternalToolsEnabled
        ? throttledToolScanner.scan(openCodeVersion: version, now: Date(), language: language)
        : []
    },
    antigravityScanner: { now, language in
      scanSettings.isAntigravityEnabled
        ? throttledAntigravityScanner.scan(now: now, language: language)
        : AntigravityActivityInfo()
    }
  )
  private let historyStore = UsageHistoryStore()
  private var eventWatcher: OpenCodeEventWatcher?
  private var responseStartedAt: Date?
  private var responseTickTask: Task<Void, Never>?
  private var refreshGeneration = 0
  private var lastStateFingerprint = LocalOpenCodeStateReader.stateFingerprint()
  private var lastLowContextNotifiedSessionID: String?
  private var lastHistoryRecordAt: Date = .distantPast

  private let languageKey = "OCQuota.language"
  private let menuDropdownCompactKey = "OCQuota.menuDropdownCompact"
  private let menuHoverKey = "OCQuota.menuHoverToOpen"
  private let menuRingKey = "OCQuota.menuBarShowRing"
  private let hideMenuBarKey = "OCQuota.hideMenuBarItem"
  private let globalHotkeyKey = "OCQuota.globalHotkeyEnabled"
  private let popoverThemeKey = "OCQuota.popoverTheme"
  private let refreshIntervalKey = "OCQuota.refreshIntervalSeconds"
  private let lowCtxThresholdKey = "OCQuota.lowContextThresholdPercent"
  private let monthlyBudgetKey = "OCQuota.monthlyBudgetUSD"
  private let budgetNotified80Key = "OCQuota.budgetNotified80Month"
  private let budgetNotified100Key = "OCQuota.budgetNotified100Month"
  private let menuModeKey = "OCQuota.menuBarDisplayMode"
  private let lowCtxNotifyKey = "OCQuota.notifyLowContext"
  private let providerQuotaNotifyKey = "OCQuota.notifyProviderQuota"
  private let providerQuotaThresholdKey = "OCQuota.providerQuotaThresholdPercent"
  private let budgetNotifyKey = "OCQuota.notifyBudget"
  private let scanToolsKey = "OCQuota.scanExternalTools"
  private let scanAGKey = "OCQuota.scanAntigravity"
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
    let base = BudgetEvaluator.evaluate(spentUSD: monthlySpendUSD, limitUSD: monthlyBudgetUSD)
    return BudgetStatus(
      spentUSD: base.spentUSD,
      limitUSD: base.limitUSD,
      usedPercent: base.usedPercent,
      remainingUSD: base.remainingUSD,
      level: base.level,
      projectedMonthEndUSD: BudgetEvaluator.forecast(spentUSD: base.spentUSD, limitUSD: base.limitUSD)
    )
  }

  var menuBarTitle: String {
    if snapshot.errorMessage != nil {
      return "!"
    }
    // AG/Provider modes must work even when there is no OpenCode session
    // (limit == 0), so they are resolved before the limit guard below.
    switch menuBarDisplayMode {
    case .agPercent:
      return "AG \(agPercentDisplayShort)"
    case .providerPercent:
      if let card = snapshot.providers.first(where: { $0.progressRemainingPercent != nil }),
         let pct = card.progressRemainingPercent {
        return "\(card.name) \(pct)%"
      }
      return snapshot.limit > 0 ? "\(snapshot.remainingPercent)%" : snapshot.title
    case .percentOnly:
      return snapshot.limit > 0 ? "\(snapshot.remainingPercent)%" : "—"
    case .compact:
      return snapshot.limit > 0 ? "OC \(snapshot.remainingPercent)%" : snapshot.title
    case .full:
      return snapshot.title
    }
  }

  init() {
    let defaults = UserDefaults.standard
    let savedLang = defaults.string(forKey: languageKey).flatMap(AppLanguage.init(rawValue:)) ?? .systemDefault
    let savedMenuMode = defaults.string(forKey: menuModeKey).flatMap(MenuBarDisplayMode.init(rawValue:)) ?? .percentOnly
    let savedLowCtxNotify = defaults.object(forKey: lowCtxNotifyKey) != nil ? defaults.bool(forKey: lowCtxNotifyKey) : true
    let savedMenuHover = defaults.object(forKey: menuHoverKey) != nil ? defaults.bool(forKey: menuHoverKey) : true
    let savedMenuRing = defaults.object(forKey: menuRingKey) != nil ? defaults.bool(forKey: menuRingKey) : true
    let savedHideMenuBar = defaults.bool(forKey: hideMenuBarKey)
    let savedGlobalHotkey = defaults.object(forKey: globalHotkeyKey) != nil ? defaults.bool(forKey: globalHotkeyKey) : true
    let savedRefreshInterval = defaults.object(forKey: refreshIntervalKey) != nil ? defaults.integer(forKey: refreshIntervalKey) : 20
    let savedLowCtxThreshold = defaults.object(forKey: lowCtxThresholdKey) != nil ? defaults.integer(forKey: lowCtxThresholdKey) : 15
    let savedBudget = defaults.double(forKey: monthlyBudgetKey)

    let savedAGModel = defaults.string(forKey: agModelKey) ?? "Gemini 4 Hydrogen"
    let savedAGResetTs = defaults.double(forKey: agResetKey)
    let savedAGReset: Date? = savedAGResetTs > 0 ? Date(timeIntervalSince1970: savedAGResetTs) : nil
    let savedAGPct: Int? = defaults.object(forKey: agPercentKey) != nil ? defaults.integer(forKey: agPercentKey) : nil
    let savedAGCalTurns: Int? = defaults.object(forKey: agCalTurnsKey) != nil ? defaults.integer(forKey: agCalTurnsKey) : nil
    let savedAGRefTurns = defaults.object(forKey: agRefTurnsKey) != nil ? defaults.integer(forKey: agRefTurnsKey) : 80
    let savedAGNotify = defaults.object(forKey: agNotifyKey) != nil ? defaults.bool(forKey: agNotifyKey) : true
    let savedProviderQuotaNotify = defaults.object(forKey: providerQuotaNotifyKey) != nil ? defaults.bool(forKey: providerQuotaNotifyKey) : true
    let savedBudgetNotify = defaults.object(forKey: budgetNotifyKey) != nil ? defaults.bool(forKey: budgetNotifyKey) : true
    let savedScanTools = defaults.object(forKey: scanToolsKey) != nil ? defaults.bool(forKey: scanToolsKey) : true
    let savedScanAG = defaults.object(forKey: scanAGKey) != nil ? defaults.bool(forKey: scanAGKey) : true

    self.language = savedLang
    self.menuDropdownCompact = defaults.bool(forKey: menuDropdownCompactKey)
    self.menuHoverToOpen = savedMenuHover
    self.menuBarShowRing = savedMenuRing
    self.hideMenuBarItem = savedHideMenuBar
    self.globalHotkeyEnabled = savedHideMenuBar ? true : savedGlobalHotkey
    self.popoverTheme = defaults.string(forKey: popoverThemeKey).flatMap(PopoverGlassTheme.init(rawValue:)) ?? .blackGlass
    self.refreshIntervalSeconds = [10, 20, 30, 60, 120].contains(savedRefreshInterval) ? savedRefreshInterval : 20
    let resolvedLowContextThreshold = [5, 10, 15, 20, 25, 30, 40, 50].contains(savedLowCtxThreshold) ? savedLowCtxThreshold : 15
    self.lowContextThresholdPercent = resolvedLowContextThreshold
    let savedProviderQuotaThreshold = defaults.integer(forKey: providerQuotaThresholdKey)
    self.providerQuotaThresholdPercent = (1...90).contains(savedProviderQuotaThreshold) ? savedProviderQuotaThreshold : resolvedLowContextThreshold
    self.monthlyBudgetUSD = max(0, savedBudget)
    self.menuBarDisplayMode = savedMenuMode
    self.notifyLowContext = savedLowCtxNotify
    self.notifyProviderQuota = savedProviderQuotaNotify
    self.notifyBudget = savedBudgetNotify
    self.scanExternalTools = savedScanTools
    self.scanAntigravity = savedScanAG
    scanSettings.update(ext: savedScanTools, ag: savedScanAG)
    self.launchAtLogin = SMAppService.mainApp.status == .enabled

    let resolvedAGRefTurns = Self.agQuotaReferencePresets.contains(savedAGRefTurns) ? savedAGRefTurns : AntigravityTracker.defaultReferenceTurns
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
      manualResetAt: savedAGReset,
      language: savedLang.displayLanguage
    )
    self.agStatus = initialAGStatus
    self.agQuotaEstimate = AntigravityTracker.estimateRemainingPercent(
      turnsInWindow: initialSnap.antigravityActivity.turnsInWindow,
      referenceTurns: resolvedAGRefTurns,
      calibratedPercent: savedAGPct,
      calibratedTurnsAtSet: savedAGCalTurns,
      isResetDue: initialAGStatus.isResetDue
    )

    self.historyPoints = historyStore.chartPoints(days: 30, language: savedLang.displayLanguage)
    startEventStream()
    refresh(force: true)
    checkForUpdatesIfNeeded()

    // Poll local OpenCode Desktop/CLI model files every 2 seconds for instant model-switch updates,
    // tick the Antigravity reset countdown, and perform periodic fallback refresh.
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
          // With SSE live the cached endpoints are enough for model/tab
          // switches; only bypass every cache when SSE is disconnected.
          self.refresh(force: !self.sseConnected)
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
      onActivityStateChanged: { [weak self] sessionID, busy in
        Task { @MainActor [weak self] in
          self?.handleAIActivityTransition(sessionID: sessionID, isBusy: busy)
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

  private func handleAIActivityTransition(sessionID: String? = nil, isBusy: Bool) {
    // Ignore busy/idle events for other sessions so the live timer only
    // tracks the session currently shown (manual selection wins, then Auto).
    if let sessionID {
      let manualID = selectedSessionID.flatMap { $0.hasPrefix("__") ? nil : $0 }
      let snapshotID = snapshot.sessionID.flatMap { $0.hasPrefix("__") ? nil : $0 }
      if let targetID = manualID ?? snapshotID, sessionID != targetID {
        return
      }
    }
    if isBusy {
      if !isAIResponding {
        isAIResponding = true
        responseStartedAt = Date()
        liveResponseElapsed = 0
        responseTickTask?.cancel()
        responseTickTask = Task { [weak self] in
          while let self, !Task.isCancelled, self.isAIResponding {
            try? await Task.sleep(for: .milliseconds(200))
            // Only publish when the panel is on screen; ticking @Published
            // 5x/sec while hidden re-renders the popover for nobody and
            // lands mid-animation when the user expands during a response.
            if self.menuDropdownShown, let started = self.responseStartedAt {
              let elapsed = max(0, Date().timeIntervalSince(started))
              if elapsed != self.liveResponseElapsed {
                self.liveResponseElapsed = elapsed
              }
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
    historyPoints = historyStore.chartPoints(days: 30, language: lang.displayLanguage)
    evaluateAntigravityStatus()
    refresh(force: true)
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
      content = UsageReportExporter.makeJSON(from: snapshot, appVersion: Self.appVersion)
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
  }

  func resetAntigravityToAuto() {
    agManualResetAt = nil
    UserDefaults.standard.removeObject(forKey: agResetKey)
    evaluateAntigravityStatus()
  }

  func setAntigravityModel(_ model: String) {
    agSelectedModel = model
    UserDefaults.standard.set(model, forKey: agModelKey)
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
  }

  func setAntigravityQuotaReferenceTurns(_ turns: Int) {
    agQuotaReferenceTurns = max(10, turns)
    UserDefaults.standard.set(agQuotaReferenceTurns, forKey: agRefTurnsKey)
    evaluateAntigravityStatus()
  }

  func toggleCompactAGDetail() {
    compactShowAGDetail.toggle()
  }

  func toggleAGGuide() {
    showAGGuide.toggle()
    if showAGGuide {
      showSettings = false
      showCodexGuide = false
      showOCGuide = false
    }
    DispatchQueue.main.async { [weak self] in
      self?.onMenuDropdownSizeChanged?()
    }
  }

  func toggleOCGuide() {
    showOCGuide.toggle()
    if showOCGuide {
      showCodexGuide = false
      showSettings = false
      showAGGuide = false
    }
    DispatchQueue.main.async { [weak self] in
      self?.onMenuDropdownSizeChanged?()
    }
  }

  func toggleCodexGuide() {
    showCodexGuide.toggle()
    if showCodexGuide {
      showOCGuide = false
      showSettings = false
      showAGGuide = false
    }
    DispatchQueue.main.async { [weak self] in
      self?.onMenuDropdownSizeChanged?()
    }
  }

  func persistAntigravityNotify(_ enabled: Bool) {
    UserDefaults.standard.set(enabled, forKey: agNotifyKey)
    if enabled {
      NotificationManager.shared.requestAuthorizationIfNeeded()
    }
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
      now: Date(),
      language: language.displayLanguage
    )
    if agStatus != evaluated {
      agStatus = evaluated
    }
    let newQuotaEstimate = AntigravityTracker.estimateRemainingPercent(
      turnsInWindow: snapshot.antigravityActivity.turnsInWindow,
      referenceTurns: agQuotaReferenceTurns,
      calibratedPercent: agManualRemainingPercent,
      calibratedTurnsAtSet: agCalibratedTurnsAtSet,
      isResetDue: evaluated.isResetDue
    )
    if agQuotaEstimate != newQuotaEstimate {
      agQuotaEstimate = newQuotaEstimate
    }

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

  private func providerQuotaDayKey() -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter.string(from: Date())
  }

  private func checkProviderQuotaAlerts(_ snap: UsageSnapshot) {
    guard notifyProviderQuota else { return }
    let threshold = providerQuotaThresholdPercent
    let todayKey = providerQuotaDayKey()

    for meter in snap.quotaMeters {
      guard meter.remainingPercent <= threshold else { continue }
      let key = "OCQuota.providerQuotaNotified.meter.\(meter.id)"
      guard UserDefaults.standard.string(forKey: key) != todayKey else { continue }
      UserDefaults.standard.set(todayKey, forKey: key)
      sendMacNotification(
        title: t("OCQuota · โควต้าเหลือน้อย (\(meter.remainingPercent)%)", "OCQuota · Low Quota (\(meter.remainingPercent)%)"),
        body: t(
          "\(meter.label) เหลือ \(meter.remainingPercent)% — \(meter.resetText)",
          "\(meter.label) has \(meter.remainingPercent)% left — \(meter.resetText)"
        )
      )
    }

    for card in snap.providers {
      guard let pct = card.progressRemainingPercent, pct <= threshold else { continue }
      let key = "OCQuota.providerQuotaNotified.provider.\(card.id)"
      guard UserDefaults.standard.string(forKey: key) != todayKey else { continue }
      UserDefaults.standard.set(todayKey, forKey: key)
      sendMacNotification(
        title: t("OCQuota · โควต้า \(card.name) เหลือน้อย (\(pct)%)", "OCQuota · \(card.name) Low Quota (\(pct)%)"),
        body: t(
          "\(card.name): \(card.primaryMetric)",
          "\(card.name): \(card.primaryMetric)"
        )
      )
    }

    for tool in snap.externalTools {
      guard let pct = tool.remainingPercent, pct <= threshold else { continue }
      let key = "OCQuota.providerQuotaNotified.tool.\(tool.id)"
      guard UserDefaults.standard.string(forKey: key) != todayKey else { continue }
      UserDefaults.standard.set(todayKey, forKey: key)
      sendMacNotification(
        title: t("OCQuota · โควต้า \(tool.name) เหลือน้อย (\(pct)%)", "OCQuota · \(tool.name) Low Quota (\(pct)%)"),
        body: t(
          "\(tool.name): \(tool.detail)",
          "\(tool.name): \(tool.detail)"
        )
      )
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
    guard notifyBudget else { return }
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
    NotificationManager.shared.post(title: title, body: body)
  }

  func sendTestNotification() {
    sendMacNotification(
      title: t("OCQuota · ทดสอบการแจ้งเตือน", "OCQuota · Test Notification"),
      body: t(
        "ระบบแจ้งเตือนพร้อมใช้งานแล้ว (Context, โควต้า Provider, Budget และ Antigravity Reset)",
        "Notifications active (Context, provider quota, budget & Antigravity reset)"
      )
    )
  }

  // MARK: - Menu Bar Settings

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
    if showSettings {
      showAGGuide = false
      showCodexGuide = false
      showOCGuide = false
    }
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

  func setHideMenuBarItem(_ hidden: Bool) {
    hideMenuBarItem = hidden
    UserDefaults.standard.set(hidden, forKey: hideMenuBarKey)
    if hidden && !globalHotkeyEnabled {
      setGlobalHotkeyEnabled(true)
    }
  }

  func setGlobalHotkeyEnabled(_ enabled: Bool) {
    globalHotkeyEnabled = enabled
    UserDefaults.standard.set(enabled, forKey: globalHotkeyKey)
    onGlobalHotkeyEnabledChanged?(enabled)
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
    if enabled {
      NotificationManager.shared.requestAuthorizationIfNeeded()
    }
  }

  func setNotifyProviderQuota(_ enabled: Bool) {
    notifyProviderQuota = enabled
    UserDefaults.standard.set(enabled, forKey: providerQuotaNotifyKey)
    if enabled {
      NotificationManager.shared.requestAuthorizationIfNeeded()
    }
  }

  func setProviderQuotaThreshold(_ percent: Int) {
    providerQuotaThresholdPercent = max(1, min(90, percent))
    UserDefaults.standard.set(providerQuotaThresholdPercent, forKey: providerQuotaThresholdKey)
  }

  func setNotifyBudget(_ enabled: Bool) {
    notifyBudget = enabled
    UserDefaults.standard.set(enabled, forKey: budgetNotifyKey)
    if enabled {
      NotificationManager.shared.requestAuthorizationIfNeeded()
    }
  }

  func setScanExternalTools(_ enabled: Bool) {
    scanExternalTools = enabled
    scanSettings.update(ext: enabled)
    UserDefaults.standard.set(enabled, forKey: scanToolsKey)
    refresh(force: true)
  }

  func setScanAntigravity(_ enabled: Bool) {
    scanAntigravity = enabled
    scanSettings.update(ag: enabled)
    UserDefaults.standard.set(enabled, forKey: scanAGKey)
    refresh(force: true)
  }

  func resetAllSettings() {
    setLanguage(.systemDefault)
    setPopoverTheme(.blackGlass)
    setMenuBarDisplayMode(.percentOnly)
    setMenuHoverToOpen(true)
    setMenuBarShowRing(true)
    setHideMenuBarItem(false)
    setGlobalHotkeyEnabled(true)
    setMenuDropdownCompact(false)
    setRefreshInterval(20)
    setNotifyLowContext(true)
    setLowContextThreshold(15)
    setNotifyProviderQuota(true)
    setProviderQuotaThreshold(15)
    setNotifyBudget(true)
    setScanExternalTools(true)
    setScanAntigravity(true)
    setMonthlyBudgetUSD(0)
    setAntigravityQuotaReferenceTurns(80)
    setAntigravityManualPercent(nil)
    persistAntigravityNotify(true)
    agNotifyOnReset = true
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

  func copyDiagnostics() {
    let updatedISO = ISO8601DateFormatter().string(from: snapshot.updatedAt)
    let text = """
    OCQuota diagnostics
    version: \(Self.appVersion)
    opencode: \(snapshot.externalTools.first(where: { $0.id == "opencode-app" })?.detail ?? "-")
    language: \(language.rawValue)
    sseConnected: \(sseConnected)
    lastUpdated: \(updatedISO)
    error: \(snapshot.errorMessage ?? "-")
    session: \(snapshot.sessionName) (\(snapshot.sessionID ?? "-"))
    model: \(snapshot.modelName) (\(snapshot.providerName))
    remaining: \(snapshot.remaining)/\(snapshot.limit) (\(snapshot.remainingPercent)%)
    providers: \(snapshot.providers.count), tools: \(snapshot.externalTools.count), quotaMeters: \(snapshot.quotaMeters.count)
    ag: \(agPercentDisplayShort) reset=\(agStatus.resetText)
    """
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
    diagnosticsStatusMessage = t("คัดลอกข้อมูลวินิจฉัยแล้ว ✓", "Diagnostics copied ✓")
    Task { [weak self] in
      try? await Task.sleep(for: .seconds(3.5))
      self?.diagnosticsStatusMessage = nil
    }
  }

  func selectSession(_ sessionID: String?) {
    selectedSessionID = sessionID
    sessionSearchText = ""
    refresh(force: true)
  }

  func refresh(force: Bool = false, forceModels: Bool = false) {
    if isRefreshing && !force { return }
    refreshGeneration += 1
    let gen = refreshGeneration
    isRefreshing = true
    let currentLoader = loader
    let targetSession = selectedSessionID
    let languageForLoad = language.displayLanguage
    // A forced refresh (button, session switch, model switch while SSE is
    // down) must also bypass loader + scanner caches, otherwise the user
    // sees stale catalog/quota/tool data for up to their TTLs.
    let effectiveForceModels = force || forceModels
    if effectiveForceModels {
      throttledToolScanner.invalidate()
      throttledAntigravityScanner.invalidate()
    }
    Task { [weak self] in
      let loaded = await Task.detached(priority: .userInitiated) {
        currentLoader.load(selectedSessionID: targetSession, forceRefreshModels: effectiveForceModels, language: languageForLoad)
      }.value
      guard let self, self.refreshGeneration == gen else { return }
      let prevOutput = (self.snapshot.lastTokens?.output ?? 0) + (self.snapshot.lastTokens?.reasoning ?? 0)
      let prevSessionID = self.snapshot.sessionID
      self.snapshot = loaded
      if loaded.sessionStatus == .active && !self.isAIResponding {
        self.handleAIActivityTransition(sessionID: loaded.sessionID, isBusy: true)
      } else if loaded.sessionStatus != .active && self.isAIResponding {
        self.handleAIActivityTransition(sessionID: loaded.sessionID, isBusy: false)
      }
      if let dur = self.lastResponseDuration, dur >= 0.2, let tok = loaded.lastTokens,
         loaded.sessionID != nil, loaded.sessionID == prevSessionID {
        let genTok = tok.output + tok.reasoning
        if genTok > 0 && genTok != prevOutput {
          self.lastResponseTokensPerSec = Double(genTok) / dur
        }
      }
      if let daily = loaded.dailyUsage {
        let todayKey = UsageHistoryStore.dayKey(for: loaded.updatedAt)
        let sameDayAsLastRecord = UsageHistoryStore.dayKey(for: self.lastHistoryRecordAt) == todayKey
        // History only needs daily granularity: write at most once a minute
        // (and immediately on day change) instead of on every streaming refresh.
        if !sameDayAsLastRecord || loaded.updatedAt.timeIntervalSince(self.lastHistoryRecordAt) >= 60 {
          self.lastHistoryRecordAt = loaded.updatedAt
          self.historyStore.record(date: todayKey, tokens: daily.tokens.totalTokens, steps: daily.steps, costUSD: daily.cost)
          for pt in daily.weeklyActivity where !pt.isToday {
            self.historyStore.recordIfAbsent(UsageHistoryEntry(date: pt.date, tokens: 0, steps: pt.steps, costUSD: 0))
          }
          self.historyPoints = self.historyStore.chartPoints(days: 30, now: loaded.updatedAt, language: self.language.displayLanguage)
        }
      }
      self.evaluateAntigravityStatus()
      self.checkLowContextAlert(loaded)
      self.checkMonthlyBudgetAlert(loaded)
      self.checkProviderQuotaAlerts(loaded)
      self.isRefreshing = false
    }
  }
}
