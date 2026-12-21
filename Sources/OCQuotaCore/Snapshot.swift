import Foundation

// MARK: - OpenCode API Models

public struct ActiveSession: Decodable, Sendable {
  public let type: String
}

public struct ActiveSessionsResponse: Decodable, Sendable {
  public let data: [String: ActiveSession]
}

public struct SessionModel: Decodable, Equatable, Sendable {
  public let id: String
  public let providerID: String?

  public init(id: String, providerID: String? = nil) {
    self.id = id
    self.providerID = providerID
  }
}

public struct SessionTimestamps: Decodable, Sendable {
  public let created: Double?
  public let updated: Double?
  public let busy: Double?
  public let idle: Double?
  public let viewed: Double?
}

public struct SessionDetail: Decodable, Sendable {
  public let id: String?
  public let title: String?
  public let model: SessionModel?
  public let tokens: TokenUsage?
  public let cost: Double?
  public let time: SessionTimestamps?
}

public struct SessionDetailResponse: Decodable, Sendable {
  public let data: SessionDetail
}

public struct SessionListResponse: Decodable, Sendable {
  public let data: [SessionDetail]
}

public struct SessionStatsModelBreakdown: Decodable, Equatable, Sendable {
  public let model: SessionModel
  public let steps: Int
  public let tokens: TokenUsage
  public let cost: Double

  public init(model: SessionModel, steps: Int, tokens: TokenUsage, cost: Double) {
    self.model = model
    self.steps = steps
    self.tokens = tokens
    self.cost = cost
  }
}

public struct SessionStatsActivityEntry: Decodable, Equatable, Sendable {
  public let date: String
  public let steps: Int

  public init(date: String, steps: Int) {
    self.date = date
    self.steps = steps
  }
}

public struct SessionStatsInfo: Decodable, Sendable {
  public let sessions: Int
  public let prompts: Int
  public let steps: Int
  public let tokens: TokenUsage
  public let cost: Double
  public let models: [SessionStatsModelBreakdown]?
  public let activity: [SessionStatsActivityEntry]?
}

public struct DailyActivityPoint: Equatable, Identifiable, Sendable {
  public let id: String
  public let date: String
  public let shortLabel: String
  public let steps: Int
  public let isToday: Bool

  public init(date: String, shortLabel: String, steps: Int, isToday: Bool) {
    self.id = date
    self.date = date
    self.shortLabel = shortLabel
    self.steps = steps
    self.isToday = isToday
  }
}

public struct SessionStatsResponse: Decodable, Sendable {
  public let data: SessionStatsInfo
}

public struct CredentialValue: Decodable, Sendable {
  public let type: String?
  public let key: String?
}

public struct CredentialItem: Decodable, Sendable {
  public let id: String
  public let integrationID: String
  public let label: String?
  public let active: Bool
  public let value: CredentialValue?
}

public struct CredentialsResponse: Decodable, Sendable {
  public let data: [CredentialItem]
}

public struct OpenCodeInfoResponse: Decodable, Sendable {
  public let version: String?
}

// MARK: - OpenCode Usage Limits Models

public struct UsageLimitsWorkspace: Decodable, Sendable {
  public let id: String
  public let name: String?
  public let usageURL: String
}

public struct UsageLimitsMeter: Decodable, Sendable {
  public let percent: Double
  public let limited: Bool
  public let resetsAt: Double
}

public struct UsageLimitsGo: Decodable, Sendable {
  public let rolling: UsageLimitsMeter
  public let weekly: UsageLimitsMeter
  public let monthly: UsageLimitsMeter
}

public struct UsageLimitsBudget: Decodable, Sendable {
  public let id: String
  public let limit: Double
  public let spent: Double
  public let resetsAt: Double
}

public struct UsageLimitsInfo: Decodable, Sendable {
  public let workspace: UsageLimitsWorkspace
  public let go: UsageLimitsGo?
  public let budgets: [UsageLimitsBudget]
}

public struct UsageLimitsResponse: Decodable, Sendable {
  public let data: UsageLimitsInfo?
}

// MARK: - External Provider API Models (OpenRouter, Ollama)

public struct OpenRouterFreeRequests: Decodable, Equatable, Sendable {
  public let used: Int
  public let limit: Int
  public let remaining: Int
}

public struct OpenRouterKeyData: Decodable, Sendable {
  public let label: String?
  public let limit: Double?
  public let limitRemaining: Double?
  public let limitReset: String?
  public let usage: Double?
  public let usageDaily: Double?
  public let usageMonthly: Double?
  public let isFreeTier: Bool?
  public let freeModelDailyRequests: OpenRouterFreeRequests?

  enum CodingKeys: String, CodingKey {
    case label
    case limit
    case limitRemaining = "limit_remaining"
    case limitReset = "limit_reset"
    case usage
    case usageDaily = "usage_daily"
    case usageMonthly = "usage_monthly"
    case isFreeTier = "is_free_tier"
    case freeModelDailyRequests = "free_model_daily_requests"
  }
}

public struct OpenRouterKeyResponse: Decodable, Sendable {
  public let data: OpenRouterKeyData
}

public struct OpenRouterCreditsData: Decodable, Sendable {
  public let totalCredits: Double
  public let totalUsage: Double

  public init(totalCredits: Double, totalUsage: Double) {
    self.totalCredits = totalCredits
    self.totalUsage = totalUsage
  }

  enum CodingKeys: String, CodingKey {
    case totalCredits = "total_credits"
    case totalUsage = "total_usage"
  }
}

public struct OpenRouterCreditsResponse: Decodable, Sendable {
  public let data: OpenRouterCreditsData
}

public struct OllamaModelDetails: Decodable, Sendable {
  public let parameterSize: String?
  public let quantizationLevel: String?
  public let contextLength: Int?

  enum CodingKeys: String, CodingKey {
    case parameterSize = "parameter_size"
    case quantizationLevel = "quantization_level"
    case contextLength = "context_length"
  }
}

public struct OllamaModelItem: Decodable, Sendable {
  public let name: String
  public let size: Int64?
  public let details: OllamaModelDetails?
}

public struct OllamaTagsResponse: Decodable, Sendable {
  public let models: [OllamaModelItem]
}

public struct OllamaRunningModel: Decodable, Sendable {
  public let name: String
}

public struct OllamaPSResponse: Decodable, Sendable {
  public let models: [OllamaRunningModel]
}

public struct LMStudioModelItem: Decodable, Sendable {
  public let id: String

  public init(id: String) {
    self.id = id
  }
}

public struct LMStudioModelsResponse: Decodable, Sendable {
  public let data: [LMStudioModelItem]

  public init(data: [LMStudioModelItem]) {
    self.data = data
  }
}

public struct DeepSeekBalanceInfo: Decodable, Sendable {
  public let currency: String
  public let totalBalance: String
  public let grantedBalance: String?
  public let toppedUpBalance: String?

  enum CodingKeys: String, CodingKey {
    case currency
    case totalBalance = "total_balance"
    case grantedBalance = "granted_balance"
    case toppedUpBalance = "topped_up_balance"
  }
}

public struct DeepSeekBalanceResponse: Decodable, Sendable {
  public let isAvailable: Bool?
  public let balanceInfos: [DeepSeekBalanceInfo]?

  enum CodingKeys: String, CodingKey {
    case isAvailable = "is_available"
    case balanceInfos = "balance_infos"
  }
}

public struct MonthlyUsageSummary: Equatable, Sendable {
  public let monthKey: String
  public let sessions: Int
  public let prompts: Int
  public let steps: Int
  public let tokens: TokenUsage
  public let cost: Double

  public init(
    monthKey: String,
    sessions: Int,
    prompts: Int,
    steps: Int,
    tokens: TokenUsage,
    cost: Double
  ) {
    self.monthKey = monthKey
    self.sessions = sessions
    self.prompts = prompts
    self.steps = steps
    self.tokens = tokens
    self.cost = cost
  }
}

// MARK: - Display Models

public enum SessionStatus: String, Equatable, Sendable {
  case active
  case recent
  case none

  public var label: String {
    label(for: .th)
  }

  public func label(for language: DisplayLanguage) -> String {
    switch (self, language) {
    case (.active, .th): return "กำลังทำงาน"
    case (.active, .en): return "Active"
    case (.recent, .th): return "Session ล่าสุด"
    case (.recent, .en): return "Latest session"
    case (.none, .th): return "ไม่มี Session"
    case (.none, .en): return "No session"
    }
  }
}

public struct SessionChoice: Equatable, Identifiable, Sendable {
  public let id: String
  public let title: String
  public let modelID: String
  public let providerID: String
  public let isActive: Bool
  public let totalTokens: Int

  public init(
    id: String,
    title: String,
    modelID: String,
    providerID: String,
    isActive: Bool,
    totalTokens: Int
  ) {
    self.id = id
    self.title = title
    self.modelID = modelID
    self.providerID = providerID
    self.isActive = isActive
    self.totalTokens = totalTokens
  }
}

public struct ModelUsageRow: Equatable, Identifiable, Sendable {
  public let id: String
  public let modelID: String
  public let providerID: String
  public let steps: Int
  public let totalTokens: Int
  public let cost: Double

  public init(
    id: String,
    modelID: String,
    providerID: String,
    steps: Int,
    totalTokens: Int,
    cost: Double
  ) {
    self.id = id
    self.modelID = modelID
    self.providerID = providerID
    self.steps = steps
    self.totalTokens = totalTokens
    self.cost = cost
  }
}

public struct QuotaMeterDisplay: Equatable, Identifiable, Sendable {
  public let id: String
  public let label: String
  public let remainingPercent: Int
  public let usedPercent: Int
  public let limited: Bool
  public let remainingText: String
  public let resetText: String
  public let resetsAt: Date?

  public init(
    id: String,
    label: String,
    remainingPercent: Int,
    usedPercent: Int,
    limited: Bool,
    remainingText: String,
    resetText: String,
    resetsAt: Date?
  ) {
    self.id = id
    self.label = label
    self.remainingPercent = remainingPercent
    self.usedPercent = usedPercent
    self.limited = limited
    self.remainingText = remainingText
    self.resetText = resetText
    self.resetsAt = resetsAt
  }
}

public struct DailyUsageDisplay: Equatable, Sendable {
  public let sessions: Int
  public let prompts: Int
  public let steps: Int
  public let tokens: TokenUsage
  public let cost: Double
  public let resetText: String
  public let models: [ModelUsageRow]
  public let weeklyActivity: [DailyActivityPoint]

  public init(
    sessions: Int,
    prompts: Int,
    steps: Int,
    tokens: TokenUsage,
    cost: Double,
    resetText: String,
    models: [ModelUsageRow] = [],
    weeklyActivity: [DailyActivityPoint] = []
  ) {
    self.sessions = sessions
    self.prompts = prompts
    self.steps = steps
    self.tokens = tokens
    self.cost = cost
    self.resetText = resetText
    self.models = models
    self.weeklyActivity = weeklyActivity
  }
}

public struct ProviderCardDisplay: Equatable, Identifiable, Sendable {
  public let id: String
  public let name: String
  public let statusBadge: String
  public let isOnline: Bool
  public let primaryMetric: String
  public let secondaryMetric: String?
  public let progressRemainingPercent: Int?
  public let resetText: String?
  public let dashboardURL: String?

  public init(
    id: String,
    name: String,
    statusBadge: String,
    isOnline: Bool,
    primaryMetric: String,
    secondaryMetric: String? = nil,
    progressRemainingPercent: Int? = nil,
    resetText: String? = nil,
    dashboardURL: String? = nil
  ) {
    self.id = id
    self.name = name
    self.statusBadge = statusBadge
    self.isOnline = isOnline
    self.primaryMetric = primaryMetric
    self.secondaryMetric = secondaryMetric
    self.progressRemainingPercent = progressRemainingPercent
    self.resetText = resetText
    self.dashboardURL = dashboardURL
  }

  /// Unified display tier shared with local tools: quota-bearing first,
  /// then connected/active, then installed-only/offline.
  public var displayTier: Int {
    if isOnline && progressRemainingPercent != nil { return 0 }
    if isOnline { return 1 }
    return 3
  }
}

public struct AntigravityActivityInfo: Equatable, Sendable {
  public let isInstalled: Bool
  public let isRunning: Bool
  public let installedSummary: String
  public let earliestActivityInWindow: Date?
  public let lastActivityAt: Date?
  public let sessionsInWindow: Int
  public let turnsInWindow: Int
  public let tokensInWindow: Int
  public let detectedModel: String?

  public init(
    isInstalled: Bool = false,
    isRunning: Bool = false,
    installedSummary: String = "",
    earliestActivityInWindow: Date? = nil,
    lastActivityAt: Date? = nil,
    sessionsInWindow: Int = 0,
    turnsInWindow: Int = 0,
    tokensInWindow: Int = 0,
    detectedModel: String? = nil
  ) {
    self.isInstalled = isInstalled
    self.isRunning = isRunning
    self.installedSummary = installedSummary
    self.earliestActivityInWindow = earliestActivityInWindow
    self.lastActivityAt = lastActivityAt
    self.sessionsInWindow = sessionsInWindow
    self.turnsInWindow = turnsInWindow
    self.tokensInWindow = tokensInWindow
    self.detectedModel = detectedModel
  }
}

public struct AntigravityQuotaEstimate: Equatable, Sendable {
  public let percent: Int
  public let isEstimated: Bool
  public let isCalibrated: Bool
  public let turnsUsedInWindow: Int
  public let referenceTurns: Int

  public init(
    percent: Int,
    isEstimated: Bool,
    isCalibrated: Bool,
    turnsUsedInWindow: Int,
    referenceTurns: Int
  ) {
    self.percent = percent
    self.isEstimated = isEstimated
    self.isCalibrated = isCalibrated
    self.turnsUsedInWindow = turnsUsedInWindow
    self.referenceTurns = referenceTurns
  }
}

public enum AntigravityResetSource: Equatable, Sendable {
  case manual
  case autoEstimated
  case none

  public var label: String {
    label(for: .th)
  }

  public func label(for language: DisplayLanguage) -> String {
    switch (self, language) {
    case (.manual, .th): return "ตั้งเวลาเอง"
    case (.manual, .en): return "Manual time"
    case (.autoEstimated, .th): return "ประมาณอัตโนมัติ (รอบ 5 ชม.)"
    case (.autoEstimated, .en): return "Auto-estimated (5h window)"
    case (.none, .th): return "ยังไม่เริ่มรอบ"
    case (.none, .en): return "Window not started"
    }
  }
}

public struct AntigravityStatusSummary: Equatable, Sendable {
  public let resetAt: Date?
  public let source: AntigravityResetSource
  public let resetText: String
  public let isResetDue: Bool
  public let windowProgress: Double

  public init(
    resetAt: Date?,
    source: AntigravityResetSource,
    resetText: String,
    isResetDue: Bool,
    windowProgress: Double
  ) {
    self.resetAt = resetAt
    self.source = source
    self.resetText = resetText
    self.isResetDue = isResetDue
    self.windowProgress = windowProgress
  }
}

public enum AntigravityTracker {
  public static let defaultReferenceTurns = 80
  public static let rollingWindowSeconds: TimeInterval = 5 * 3600

  public static func evaluate(
    activity: AntigravityActivityInfo,
    manualResetAt: Date?,
    now: Date = Date(),
    timeZone: TimeZone = .current,
    language: DisplayLanguage = .th
  ) -> AntigravityStatusSummary {
    if let manualResetAt {
      let remaining = manualResetAt.timeIntervalSince(now)
      let isDue = remaining <= 0
      let elapsed = rollingWindowSeconds - max(0, remaining)
      let progress = max(0.0, min(1.0, elapsed / rollingWindowSeconds))
      let text = isDue
        ? (language == .th ? "ครบเวลารีเซ็ตแล้ว!" : "Reset time reached!")
        : ContextMath.formatResetCountdown(until: manualResetAt, now: now, timeZone: timeZone, language: language)
      return AntigravityStatusSummary(
        resetAt: manualResetAt,
        source: .manual,
        resetText: text,
        isResetDue: isDue,
        windowProgress: progress
      )
    }

    if let earliest = activity.earliestActivityInWindow {
      let estimated = earliest.addingTimeInterval(rollingWindowSeconds)
      let remaining = estimated.timeIntervalSince(now)
      if remaining > 0 {
        let elapsed = now.timeIntervalSince(earliest)
        let progress = max(0.0, min(1.0, elapsed / rollingWindowSeconds))
        let text = ContextMath.formatResetCountdown(until: estimated, now: now, timeZone: timeZone, language: language)
        return AntigravityStatusSummary(
          resetAt: estimated,
          source: .autoEstimated,
          resetText: text,
          isResetDue: false,
          windowProgress: progress
        )
      }
    }

    return AntigravityStatusSummary(
      resetAt: nil,
      source: .none,
      resetText: language == .th
        ? "พร้อมใช้งาน (กดเริ่มรอบ 5 ชม. หรือตั้งเวลา)"
        : "Ready (start 5h window or set time)",
      isResetDue: false,
      windowProgress: 0
    )
  }

  public static func nextOccurrence(hour: Int, minute: Int, from now: Date, timeZone: TimeZone = .current) -> Date {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = timeZone
    var comps = cal.dateComponents([.year, .month, .day], from: now)
    comps.hour = hour
    comps.minute = minute
    comps.second = 0
    guard let todayCandidate = cal.date(from: comps) else {
      return now.addingTimeInterval(rollingWindowSeconds)
    }
    if todayCandidate > now.addingTimeInterval(30) {
      return todayCandidate
    }
    return cal.date(byAdding: .day, value: 1, to: todayCandidate) ?? todayCandidate.addingTimeInterval(86_400)
  }

  /// Auto-estimates remaining Antigravity quota % from real 5-hour transcript turns,
  /// optionally anchored to a user calibration point so it keeps decreasing naturally as new turns happen.
  public static func estimateRemainingPercent(
    turnsInWindow: Int,
    referenceTurns: Int,
    calibratedPercent: Int?,
    calibratedTurnsAtSet: Int?,
    isResetDue: Bool
  ) -> AntigravityQuotaEstimate {
    let safeRef = max(10, referenceTurns)
    let safeTurns = max(0, turnsInWindow)

    if isResetDue {
      return AntigravityQuotaEstimate(
        percent: 100,
        isEstimated: true,
        isCalibrated: false,
        turnsUsedInWindow: 0,
        referenceTurns: safeRef
      )
    }

    if let calPct = calibratedPercent {
      let baseTurns = calibratedTurnsAtSet ?? safeTurns
      let deltaTurns = max(0, safeTurns - baseTurns)
      let deltaPct = Int((Double(deltaTurns) / Double(safeRef) * 100.0).rounded())
      let adjusted = max(0, min(100, calPct - deltaPct))
      return AntigravityQuotaEstimate(
        percent: adjusted,
        isEstimated: deltaTurns > 0,
        isCalibrated: true,
        turnsUsedInWindow: safeTurns,
        referenceTurns: safeRef
      )
    }

    let ratio = Double(safeTurns) / Double(safeRef)
    let remaining = max(0, min(100, Int(((1.0 - ratio) * 100.0).rounded())))
    return AntigravityQuotaEstimate(
      percent: remaining,
      isEstimated: true,
      isCalibrated: false,
      turnsUsedInWindow: safeTurns,
      referenceTurns: safeRef
    )
  }
}

public struct ExternalToolDisplay: Equatable, Identifiable, Sendable {
  public let id: String
  public let name: String
  public let statusBadge: String
  public let isRunning: Bool
  public let detail: String
  public let dashboardURL: String?
  public let dashboardLabel: String?
  public let remainingPercent: Int?
  public let secondaryRemainingPercent: Int?
  public let secondaryResetText: String?
  /// True when the tool is actually linked on this machine (signed in,
  /// authenticated, server responding) as opposed to merely installed.
  public let isConnected: Bool

  public init(
    id: String,
    name: String,
    statusBadge: String,
    isRunning: Bool,
    detail: String,
    dashboardURL: String? = nil,
    dashboardLabel: String? = nil,
    remainingPercent: Int? = nil,
    secondaryRemainingPercent: Int? = nil,
    secondaryResetText: String? = nil,
    isConnected: Bool = false
  ) {
    self.id = id
    self.name = name
    self.statusBadge = statusBadge
    self.isRunning = isRunning
    self.detail = detail
    self.dashboardURL = dashboardURL
    self.dashboardLabel = dashboardLabel
    self.remainingPercent = remainingPercent
    self.secondaryRemainingPercent = secondaryRemainingPercent
    self.secondaryResetText = secondaryResetText
    self.isConnected = isConnected
  }

  /// Unified display tier shared with providers: quota-bearing first,
  /// then connected+running, then connected, then installed-only.
  public var displayTier: Int {
    if remainingPercent != nil || secondaryRemainingPercent != nil { return 0 }
    if isConnected && isRunning { return 1 }
    if isConnected { return 2 }
    return 3
  }

  /// Connected/active local tools first (quota-bearing or connected+running,
  /// then connected, then installed-only), stable within each tier. Applied
  /// on every scan so login/logout/launch changes re-order automatically.
  public static func sortedForDisplay(_ tools: [ExternalToolDisplay]) -> [ExternalToolDisplay] {
    return tools.enumerated()
      .sorted { lhs, rhs in
        let lt = lhs.element.displayTier
        let rt = rhs.element.displayTier
        return lt != rt ? lt < rt : lhs.offset < rhs.offset
      }
      .map(\.element)
  }
}

public struct ParsedQuota: Equatable, Sendable {
  public let workspaceName: String?
  public let usageURL: String?
  public let meters: [QuotaMeterDisplay]
  public let summary: String?

  public init(
    workspaceName: String?,
    usageURL: String?,
    meters: [QuotaMeterDisplay],
    summary: String?
  ) {
    self.workspaceName = workspaceName
    self.usageURL = usageURL
    self.meters = meters
    self.summary = summary
  }
}

public struct UsageSnapshot: Sendable {
  public let title: String
  public let detail: String
  public let sessionID: String?
  public let sessionName: String
  public let sessionStatus: SessionStatus
  public let modelName: String
  public let providerName: String
  public let used: Int
  public let remaining: Int
  public let limit: Int
  public let remainingPercent: Int
  public let lastTokens: TokenUsage?
  public let sessionTotalTokens: TokenUsage?
  public let burnRate: ContextBurnRate?
  public let level: UsageLevel
  public let availableSessions: [SessionChoice]
  public let quotaMeters: [QuotaMeterDisplay]
  public let quotaSummary: String?
  public let consoleURL: String
  public let dailyUsage: DailyUsageDisplay?
  public let monthlyUsage: MonthlyUsageSummary?
  public let providers: [ProviderCardDisplay]
  public let externalTools: [ExternalToolDisplay]
  public let antigravityActivity: AntigravityActivityInfo
  public let modelCapabilities: ModelCapabilityProfile?
  public let modelProfilesByKey: [String: ModelCapabilityProfile]
  public let contextResetHint: String
  public let updatedAt: Date
  public let errorMessage: String?

  public init(
    title: String,
    detail: String,
    sessionID: String? = nil,
    sessionName: String,
    sessionStatus: SessionStatus = .none,
    modelName: String,
    providerName: String = "",
    used: Int = 0,
    remaining: Int,
    limit: Int,
    remainingPercent: Int = 0,
    lastTokens: TokenUsage? = nil,
    sessionTotalTokens: TokenUsage? = nil,
    burnRate: ContextBurnRate? = nil,
    level: UsageLevel,
    availableSessions: [SessionChoice] = [],
    quotaMeters: [QuotaMeterDisplay] = [],
    quotaSummary: String?,
    consoleURL: String = "https://opencode.ai/console",
    dailyUsage: DailyUsageDisplay? = nil,
    monthlyUsage: MonthlyUsageSummary? = nil,
    providers: [ProviderCardDisplay] = [],
    externalTools: [ExternalToolDisplay] = [],
    antigravityActivity: AntigravityActivityInfo = AntigravityActivityInfo(),
    modelCapabilities: ModelCapabilityProfile? = nil,
    modelProfilesByKey: [String: ModelCapabilityProfile] = [:],
    contextResetHint: String = "เริ่ม Session ใหม่ หรือใช้คำสั่ง /compact",
    updatedAt: Date = Date(),
    errorMessage: String? = nil
  ) {
    self.title = title
    self.detail = detail
    self.sessionID = sessionID
    self.sessionName = sessionName
    self.sessionStatus = sessionStatus
    self.modelName = modelName
    self.providerName = providerName
    self.used = used
    self.remaining = remaining
    self.limit = limit
    self.remainingPercent = remainingPercent
    self.lastTokens = lastTokens
    self.sessionTotalTokens = sessionTotalTokens
    self.burnRate = burnRate
    self.level = level
    self.availableSessions = availableSessions
    self.quotaMeters = quotaMeters
    self.quotaSummary = quotaSummary
    self.consoleURL = consoleURL
    self.dailyUsage = dailyUsage
    self.monthlyUsage = monthlyUsage
    self.providers = providers
    self.externalTools = externalTools
    self.antigravityActivity = antigravityActivity
    self.modelCapabilities = modelCapabilities
    self.modelProfilesByKey = modelProfilesByKey
    self.contextResetHint = contextResetHint
    self.updatedAt = updatedAt
    self.errorMessage = errorMessage
  }
}

public struct LocalOpenCodeModelState: Equatable, Sendable {
  public static let cliSentinelID = "__cli_current__"
  public static let draftSentinelID = "__desktop_draft__"

  public let desktopActiveSessionID: String?
  public let desktopActiveDraftID: String?
  public let desktopDraftModel: SessionModel?
  public let desktopSessionModels: [String: SessionModel]
  public let desktopUpdatedAt: Date?
  public let cliRecentModel: SessionModel?
  public let cliUpdatedAt: Date?

  public init(
    desktopActiveSessionID: String? = nil,
    desktopActiveDraftID: String? = nil,
    desktopDraftModel: SessionModel? = nil,
    desktopSessionModels: [String: SessionModel] = [:],
    desktopUpdatedAt: Date? = nil,
    cliRecentModel: SessionModel? = nil,
    cliUpdatedAt: Date? = nil
  ) {
    self.desktopActiveSessionID = desktopActiveSessionID
    self.desktopActiveDraftID = desktopActiveDraftID
    self.desktopDraftModel = desktopDraftModel
    self.desktopSessionModels = desktopSessionModels
    self.desktopUpdatedAt = desktopUpdatedAt
    self.cliRecentModel = cliRecentModel
    self.cliUpdatedAt = cliUpdatedAt
  }
}

// MARK: - Snapshot Builder & Formatters

public enum SnapshotBuilder {
  public static let defaultConsoleURL = "https://opencode.ai/console"

  public static func make(
    active: ActiveSessionsResponse?,
    recentSessions: SessionListResponse? = nil,
    selectedSessionID: String? = nil,
    session: SessionDetailResponse?,
    context: ContextResponse?,
    models: ModelsResponse?,
    localModelState: LocalOpenCodeModelState = LocalOpenCodeModelState(),
    parsedQuota: ParsedQuota? = nil,
    quota: String? = nil,
    dailyStats: SessionStatsResponse? = nil,
    weeklyStats: SessionStatsResponse? = nil,
    monthlyStats: SessionStatsResponse? = nil,
    providers: [ProviderCardDisplay] = [],
    externalTools: [ExternalToolDisplay] = [],
    antigravityActivity: AntigravityActivityInfo = AntigravityActivityInfo(),
    fetchError: String?,
    now: Date = Date(),
    timeZone: TimeZone = .current,
    language: DisplayLanguage = .th
  ) -> UsageSnapshot {
    let resolvedQuotaMeters = parsedQuota?.meters ?? []
    let resolvedQuotaSummary = parsedQuota?.summary ?? quota
    let resolvedConsoleURL = parsedQuota?.usageURL ?? defaultConsoleURL
    let dailyDisplay = makeDailyUsage(
      from: dailyStats?.data,
      weeklyActivitySource: weeklyStats?.data.activity,
      now: now,
      timeZone: timeZone,
      language: language
    )
    let monthlyDisplay = makeMonthlyUsage(from: monthlyStats?.data, now: now, timeZone: timeZone)
    let resolvedProfiles = ContextMath.profilesByKey(in: models)
    let cliProfile = localModelState.cliRecentModel.flatMap {
      ContextMath.modelProfile(in: models, modelID: $0.id, providerID: $0.providerID)
    }
    let draftProfile = localModelState.desktopDraftModel.flatMap {
      ContextMath.modelProfile(in: models, modelID: $0.id, providerID: $0.providerID)
    }
    let activeKeys = Set((active?.data ?? [:]).keys)
    let choices = makeSessionChoices(
      recentSessions: recentSessions,
      activeKeys: activeKeys,
      localModelState: localModelState,
      models: models,
      language: language
    )

    if let fetchError {
      return UsageSnapshot(
        title: "OC !",
        detail: fetchError,
        sessionName: "",
        sessionStatus: .none,
        modelName: "",
        remaining: 0,
        limit: 0,
        level: .critical,
        availableSessions: choices,
        quotaMeters: resolvedQuotaMeters,
        quotaSummary: resolvedQuotaSummary,
        consoleURL: resolvedConsoleURL,
        dailyUsage: dailyDisplay,
        monthlyUsage: monthlyDisplay,
        providers: providers,
        externalTools: externalTools,
        antigravityActivity: antigravityActivity,
        modelCapabilities: nil,
        modelProfilesByKey: resolvedProfiles,
        contextResetHint: language == .th ? "เริ่ม Session ใหม่ หรือใช้คำสั่ง /compact" : "Start a new session or run /compact",
        updatedAt: now,
        errorMessage: fetchError
      )
    }

    // Check if showing OpenCode CLI's currently selected model (manual or auto when CLI was modified most recently)
    let autoActiveID = active?.data.keys.sorted().first
    let shouldShowCLIAuto: Bool = {
      guard selectedSessionID == nil, autoActiveID == nil, localModelState.cliRecentModel != nil,
            let cliTime = localModelState.cliUpdatedAt
      else { return false }
      let desktopTime = localModelState.desktopUpdatedAt ?? .distantPast
      let latestSessionMs = recentSessions?.data.first?.time?.updated ?? 0
      let latestSessionDate = Date(timeIntervalSince1970: latestSessionMs / 1000.0)
      return cliTime > desktopTime && cliTime > latestSessionDate
    }()

    if selectedSessionID == LocalOpenCodeModelState.cliSentinelID || shouldShowCLIAuto,
       let cliModel = localModelState.cliRecentModel
    {
      let displayName = ContextMath.modelDisplayName(in: models, modelID: cliModel.id, providerID: cliModel.providerID)
      let providerName = cliModel.providerID ?? ""
      if let models, let limit = ContextMath.contextLimit(in: models, modelID: cliModel.id, providerID: cliModel.providerID) {
        let zero = TokenUsage(input: 0, output: 0, reasoning: 0, cache: CacheUsage(read: 0, write: 0))
        return UsageSnapshot(
          title: "OC \(ContextMath.menuTitle(limit)) · 100%",
          detail: language == .th ? "เหลือ \(ContextMath.grouped(limit)) / \(ContextMath.grouped(limit)) tokens (100%)" : "\(ContextMath.grouped(limit)) / \(ContextMath.grouped(limit)) tokens left (100%)",
          sessionID: LocalOpenCodeModelState.cliSentinelID,
          sessionName: language == .th ? "OpenCode CLI (พร้อมพิมพ์)" : "OpenCode CLI (ready to type)",
          sessionStatus: .recent,
          modelName: displayName,
          providerName: providerName,
          used: 0,
          remaining: limit,
          limit: limit,
          remainingPercent: 100,
          lastTokens: zero,
          sessionTotalTokens: nil,
          level: .normal,
          availableSessions: choices,
          quotaMeters: resolvedQuotaMeters,
          quotaSummary: resolvedQuotaSummary,
          consoleURL: resolvedConsoleURL,
          dailyUsage: dailyDisplay,
          monthlyUsage: monthlyDisplay,
          providers: providers,
          externalTools: externalTools,
          antigravityActivity: antigravityActivity,
          modelCapabilities: cliProfile,
        modelProfilesByKey: resolvedProfiles,
        contextResetHint: language == .th ? "เริ่ม Session ใหม่ หรือใช้คำสั่ง /compact" : "Start a new session or run /compact",
        updatedAt: now
        )
      }
    }

    // Check if showing OpenCode Desktop's active new draft tab (before sending first message)
    let shouldShowDesktopDraftAuto: Bool = {
      guard selectedSessionID == nil,
            autoActiveID == nil,
            localModelState.desktopActiveSessionID == nil,
            localModelState.desktopDraftModel != nil,
            !shouldShowCLIAuto
      else { return false }
      return true
    }()

    if selectedSessionID == LocalOpenCodeModelState.draftSentinelID || shouldShowDesktopDraftAuto,
       let draftModel = localModelState.desktopDraftModel
    {
      let displayName = ContextMath.modelDisplayName(in: models, modelID: draftModel.id, providerID: draftModel.providerID)
      let providerName = draftModel.providerID ?? ""
      if let models, let limit = ContextMath.contextLimit(in: models, modelID: draftModel.id, providerID: draftModel.providerID) {
        let zero = TokenUsage(input: 0, output: 0, reasoning: 0, cache: CacheUsage(read: 0, write: 0))
        return UsageSnapshot(
          title: "OC \(ContextMath.menuTitle(limit)) · 100%",
          detail: language == .th ? "เหลือ \(ContextMath.grouped(limit)) / \(ContextMath.grouped(limit)) tokens (100%)" : "\(ContextMath.grouped(limit)) / \(ContextMath.grouped(limit)) tokens left (100%)",
          sessionID: LocalOpenCodeModelState.draftSentinelID,
          sessionName: language == .th ? "แท็บใหม่ (Draft)" : "New tab (Draft)",
          sessionStatus: .recent,
          modelName: displayName,
          providerName: providerName,
          used: 0,
          remaining: limit,
          limit: limit,
          remainingPercent: 100,
          lastTokens: zero,
          sessionTotalTokens: nil,
          level: .normal,
          availableSessions: choices,
          quotaMeters: resolvedQuotaMeters,
          quotaSummary: resolvedQuotaSummary,
          consoleURL: resolvedConsoleURL,
          dailyUsage: dailyDisplay,
          monthlyUsage: monthlyDisplay,
          providers: providers,
          externalTools: externalTools,
          antigravityActivity: antigravityActivity,
          modelCapabilities: draftProfile,
        modelProfilesByKey: resolvedProfiles,
        contextResetHint: language == .th ? "เริ่ม Session ใหม่ หรือใช้คำสั่ง /compact" : "Start a new session or run /compact",
        updatedAt: now
        )
      }
    }

    let chosenID: String?
    if let selectedSessionID,
       selectedSessionID != LocalOpenCodeModelState.cliSentinelID,
       selectedSessionID != LocalOpenCodeModelState.draftSentinelID
    {
      chosenID = selectedSessionID
    } else if let autoActiveID {
      chosenID = autoActiveID
    } else if let desktopID = localModelState.desktopActiveSessionID,
              recentSessions?.data.contains(where: { $0.id == desktopID }) == true
    {
      chosenID = desktopID
    } else {
      chosenID = recentSessions?.data.first?.id
    }

    let matchedFromRecent = chosenID.flatMap { id in
      recentSessions?.data.first { $0.id == id }
    }
    let chosenDetail = session?.data ?? matchedFromRecent

    guard let chosenID else {
      return UsageSnapshot(
        title: menuTitleForNoSession(quotaMeters: resolvedQuotaMeters),
        detail: language == .th ? "ยังไม่มี session ใน OpenCode" : "No session in OpenCode yet",
        sessionName: "",
        sessionStatus: .none,
        modelName: "",
        remaining: 0,
        limit: 0,
        level: .normal,
        availableSessions: choices,
        quotaMeters: resolvedQuotaMeters,
        quotaSummary: resolvedQuotaSummary,
        consoleURL: resolvedConsoleURL,
        dailyUsage: dailyDisplay,
        monthlyUsage: monthlyDisplay,
        providers: providers,
        externalTools: externalTools,
        antigravityActivity: antigravityActivity,
        modelCapabilities: nil,
        modelProfilesByKey: resolvedProfiles,
        contextResetHint: language == .th ? "เริ่ม Session ใหม่ หรือใช้คำสั่ง /compact" : "Start a new session or run /compact",
        updatedAt: now
      )
    }

    let sessionName = (chosenDetail?.title?.isEmpty == false ? chosenDetail?.title : nil) ?? chosenID
    // Prefer Desktop's live selected draft model for this session so switching models updates immediately
    let effectiveModel = localModelState.desktopSessionModels[chosenID] ?? chosenDetail?.model
    let modelID = effectiveModel?.id ?? "unknown"
    let providerName = effectiveModel?.providerID ?? ""
    let modelDisplayName = ContextMath.modelDisplayName(in: models, modelID: modelID, providerID: providerName)
    let mainProfile = ContextMath.modelProfile(in: models, modelID: modelID, providerID: providerName)
    let status: SessionStatus = activeKeys.contains(chosenID) ? .active : .recent

    guard let models,
          let limit = ContextMath.contextLimit(in: models, modelID: modelID, providerID: providerName)
    else {
      return UsageSnapshot(
        title: "OC ?",
        detail: language == .th ? "อ่านขนาด context ของโมเดลไม่ได้" : "Could not read model context limit",
        sessionID: chosenID,
        sessionName: sessionName,
        sessionStatus: status,
        modelName: modelDisplayName,
        providerName: providerName,
        remaining: 0,
        limit: 0,
        sessionTotalTokens: chosenDetail?.tokens,
        level: .normal,
        availableSessions: choices,
        quotaMeters: resolvedQuotaMeters,
        quotaSummary: resolvedQuotaSummary,
        consoleURL: resolvedConsoleURL,
        dailyUsage: dailyDisplay,
        monthlyUsage: monthlyDisplay,
        providers: providers,
        externalTools: externalTools,
        antigravityActivity: antigravityActivity,
        modelCapabilities: mainProfile,
        modelProfilesByKey: resolvedProfiles,
        contextResetHint: language == .th ? "เริ่ม Session ใหม่ หรือใช้คำสั่ง /compact" : "Start a new session or run /compact",
        updatedAt: now
      )
    }

    let lastTokens = context.flatMap(ContextMath.lastAssistantTokens)
      ?? TokenUsage(input: 0, output: 0, reasoning: 0, cache: CacheUsage(read: 0, write: 0))
    let used = ContextMath.used(tokens: lastTokens)
    let remaining = ContextMath.remaining(contextLimit: limit, tokens: lastTokens)
    let pct = ContextMath.remainingPercent(remaining: remaining, limit: limit)
    let burnRate = context.flatMap { ContextMath.burnRate(in: $0, remaining: remaining) }

    return UsageSnapshot(
      title: "OC \(ContextMath.menuTitle(remaining)) · \(pct)%",
      detail: language == .th ? "เหลือ \(ContextMath.grouped(remaining)) / \(ContextMath.grouped(limit)) tokens (\(pct)%)" : "\(ContextMath.grouped(remaining)) / \(ContextMath.grouped(limit)) tokens left (\(pct)%)",
      sessionID: chosenID,
      sessionName: sessionName,
      sessionStatus: status,
      modelName: modelDisplayName,
      providerName: providerName,
      used: used,
      remaining: remaining,
      limit: limit,
      remainingPercent: pct,
      lastTokens: lastTokens,
      sessionTotalTokens: chosenDetail?.tokens,
      burnRate: burnRate,
      level: ContextMath.level(remaining: remaining, limit: limit),
      availableSessions: choices,
      quotaMeters: resolvedQuotaMeters,
      quotaSummary: resolvedQuotaSummary,
      consoleURL: resolvedConsoleURL,
      dailyUsage: dailyDisplay,
      monthlyUsage: monthlyDisplay,
      providers: providers,
      externalTools: externalTools,
      antigravityActivity: antigravityActivity,
      modelCapabilities: mainProfile,
      modelProfilesByKey: resolvedProfiles,
      contextResetHint: language == .th ? "เริ่ม Session ใหม่ หรือใช้คำสั่ง /compact" : "Start a new session or run /compact",
      updatedAt: now
    )
  }

  private static func makeSessionChoices(
    recentSessions: SessionListResponse?,
    activeKeys: Set<String>,
    localModelState: LocalOpenCodeModelState,
    models: ModelsResponse?,
    language: DisplayLanguage = .th
  ) -> [SessionChoice] {
    var list: [SessionChoice] = []

    if let draftModel = localModelState.desktopDraftModel {
      let display = ContextMath.modelDisplayName(in: models, modelID: draftModel.id, providerID: draftModel.providerID)
      list.append(
        SessionChoice(
          id: LocalOpenCodeModelState.draftSentinelID,
          title: language == .th ? "แท็บใหม่ OpenCode (Draft)" : "New OpenCode tab (Draft)",
          modelID: display,
          providerID: draftModel.providerID ?? "",
          isActive: false,
          totalTokens: 0
        )
      )
    }

    if let cliModel = localModelState.cliRecentModel {
      let display = ContextMath.modelDisplayName(in: models, modelID: cliModel.id, providerID: cliModel.providerID)
      list.append(
        SessionChoice(
          id: LocalOpenCodeModelState.cliSentinelID,
          title: language == .th ? "OpenCode CLI (โมเดลปัจจุบัน)" : "OpenCode CLI (current model)",
          modelID: display,
          providerID: cliModel.providerID ?? "",
          isActive: false,
          totalTokens: 0
        )
      )
    }

    for item in recentSessions?.data ?? [] {
      guard let id = item.id else { continue }
      let title = (item.title?.isEmpty == false ? item.title : nil) ?? id
      let effectiveModel = localModelState.desktopSessionModels[id] ?? item.model
      let modelID = effectiveModel?.id ?? "unknown"
      let providerID = effectiveModel?.providerID ?? ""
      let display = ContextMath.modelDisplayName(in: models, modelID: modelID, providerID: providerID)
      list.append(
        SessionChoice(
          id: id,
          title: title,
          modelID: display,
          providerID: providerID,
          isActive: activeKeys.contains(id),
          totalTokens: item.tokens?.totalTokens ?? 0
        )
      )
    }
    return list
  }

  private static func menuTitleForNoSession(quotaMeters: [QuotaMeterDisplay]) -> String {
    if let first = quotaMeters.first {
      return "OC \(first.remainingPercent)%"
    }
    return "OC —"
  }

  private static func makeDailyUsage(
    from info: SessionStatsInfo?,
    weeklyActivitySource: [SessionStatsActivityEntry]?,
    now: Date,
    timeZone: TimeZone,
    language: DisplayLanguage = .th
  ) -> DailyUsageDisplay? {
    guard let info else { return nil }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let midnight = ContextMath.nextLocalMidnight(from: now, calendar: calendar)
    let resetText = ContextMath.formatResetCountdown(until: midnight, now: now, timeZone: timeZone, language: language)

    let modelRows: [ModelUsageRow] = (info.models ?? [])
      .map { entry in
        let pid = entry.model.providerID ?? ""
        return ModelUsageRow(
          id: "\(pid)::\(entry.model.id)",
          modelID: entry.model.id,
          providerID: pid,
          steps: entry.steps,
          totalTokens: entry.tokens.totalTokens,
          cost: entry.cost
        )
      }
      .sorted { $0.totalTokens > $1.totalTokens }

    let weeklyPoints = makeWeeklyActivityPoints(
      entries: weeklyActivitySource ?? info.activity ?? [],
      now: now,
      timeZone: timeZone,
      language: language
    )

    return DailyUsageDisplay(
      sessions: info.sessions,
      prompts: info.prompts,
      steps: info.steps,
      tokens: info.tokens,
      cost: info.cost,
      resetText: resetText,
      models: modelRows,
      weeklyActivity: weeklyPoints
    )
  }

  private static func makeMonthlyUsage(
    from info: SessionStatsInfo?,
    now: Date,
    timeZone: TimeZone
  ) -> MonthlyUsageSummary? {
    guard let info else { return nil }
    return MonthlyUsageSummary(
      monthKey: BudgetEvaluator.monthKey(for: now, timeZone: timeZone),
      sessions: info.sessions,
      prompts: info.prompts,
      steps: info.steps,
      tokens: info.tokens,
      cost: info.cost
    )
  }

  public static func makeWeeklyActivityPoints(
    entries: [SessionStatsActivityEntry],
    now: Date,
    timeZone: TimeZone,
    language: DisplayLanguage = .th
  ) -> [DailyActivityPoint] {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let startOfToday = calendar.startOfDay(for: now)

    let isoFormatter = DateFormatter()
    isoFormatter.calendar = calendar
    isoFormatter.timeZone = timeZone
    isoFormatter.locale = Locale(identifier: "en_US_POSIX")
    isoFormatter.dateFormat = "yyyy-MM-dd"

    let weekdayLabels = language == .th
      ? ["อา", "จ", "อ", "พ", "พฤ", "ศ", "ส"]
      : ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    let byDate = Dictionary(entries.map { ($0.date, $0.steps) }, uniquingKeysWith: +)

    return (-6...0).compactMap { offset in
      guard let day = calendar.date(byAdding: .day, value: offset, to: startOfToday) else { return nil }
      let dateStr = isoFormatter.string(from: day)
      let weekdayIdx = max(1, min(7, calendar.component(.weekday, from: day))) - 1
      return DailyActivityPoint(
        date: dateStr,
        shortLabel: weekdayLabels[weekdayIdx],
        steps: byDate[dateStr] ?? 0,
        isToday: offset == 0
      )
    }
  }
}

public enum ProviderFormatter {
  public static func openRouterCard(
    keyData: OpenRouterKeyData?,
    credits: OpenRouterCreditsData?,
    hasCredential: Bool,
    now: Date = Date(),
    timeZone: TimeZone = .current,
    language: DisplayLanguage = .th
  ) -> ProviderCardDisplay {
    let dashboard = "https://openrouter.ai/settings/credits"
    guard hasCredential else {
      return ProviderCardDisplay(
        id: "openrouter",
        name: "OpenRouter",
        statusBadge: language == .th ? "ยังไม่เชื่อมต่อ" : "Not connected",
        isOnline: false,
        primaryMetric: language == .th ? "ยังไม่ได้ใส่ API Key ใน OpenCode" : "No API key in OpenCode",
        dashboardURL: dashboard
      )
    }

    guard let keyData else {
      return ProviderCardDisplay(
        id: "openrouter",
        name: "OpenRouter",
        statusBadge: language == .th ? "มี API Key" : "API key set",
        isOnline: true,
        primaryMetric: language == .th ? "โหลดยอดคงเหลือจาก OpenRouter ไม่ได้" : "Could not load OpenRouter balance",
        dashboardURL: dashboard
      )
    }

    let creditTotal = credits?.totalCredits ?? 0
    let creditUsed = credits?.totalUsage ?? keyData.usage ?? 0
    let creditLeft = max(0.0, creditTotal - creditUsed)

    if creditTotal > 0 {
      let pctLeft = Int(((creditLeft / creditTotal) * 100.0).rounded())
      var secondary = String(format: language == .th ? "ใช้ไป $%.2f / $%.2f" : "Used $%.2f / $%.2f", creditUsed, creditTotal)
      if let free = keyData.freeModelDailyRequests {
        secondary += language == .th
          ? " · ฟรีวันนี้เหลือ \(free.remaining)/\(free.limit) req"
          : " · Free today: \(free.remaining)/\(free.limit) req"
      }
      let utcMidnight = ContextMath.nextUTCMidnight(from: now)
      let resetPrefix = language == .th ? "รีเซ็ตโควต้าฟรี (00:00 UTC):" : "Free quota reset (00:00 UTC):"
      let reset = "\(resetPrefix) \(ContextMath.formatResetCountdown(until: utcMidnight, now: now, timeZone: timeZone, language: language))"
      return ProviderCardDisplay(
        id: "openrouter",
        name: "OpenRouter",
        statusBadge: language == .th ? "เชื่อมต่อแล้ว" : "Connected",
        isOnline: true,
        primaryMetric: String(format: language == .th ? "เครดิตคงเหลือ $%.2f (%d%%)" : "Credit left $%.2f (%d%%)", creditLeft, pctLeft),
        secondaryMetric: secondary,
        progressRemainingPercent: pctLeft,
        resetText: reset,
        dashboardURL: dashboard
      )
    }

    if let free = keyData.freeModelDailyRequests {
      let pctLeft = free.limit > 0
        ? Int(((Double(free.remaining) / Double(free.limit)) * 100.0).rounded())
        : 0
      let utcMidnight = ContextMath.nextUTCMidnight(from: now)
      let resetPrefix = language == .th ? "รีเซ็ตรอบวัน (00:00 UTC):" : "Daily reset (00:00 UTC):"
      let reset = "\(resetPrefix) \(ContextMath.formatResetCountdown(until: utcMidnight, now: now, timeZone: timeZone, language: language))"
      let creditNote = String(format: language == .th ? "เครดิตเติมเงิน $%.2f · วงเงินคีย์ $%.0f" : "Credit $%.2f · Key limit $%.0f", creditLeft, keyData.limit ?? 0)
      return ProviderCardDisplay(
        id: "openrouter",
        name: "OpenRouter",
        statusBadge: keyData.isFreeTier == true ? "Free Tier" : (language == .th ? "เชื่อมต่อแล้ว" : "Connected"),
        isOnline: true,
        primaryMetric: language == .th
          ? "โควต้าโมเดลฟรีเหลือ \(free.remaining) / \(free.limit) req/วัน (\(pctLeft)%)"
          : "Free model quota: \(free.remaining) / \(free.limit) req/day (\(pctLeft)%)",
        secondaryMetric: creditNote,
        progressRemainingPercent: pctLeft,
        resetText: reset,
        dashboardURL: dashboard
      )
    }

    return ProviderCardDisplay(
      id: "openrouter",
      name: "OpenRouter",
      statusBadge: language == .th ? "เชื่อมต่อแล้ว" : "Connected",
      isOnline: true,
      primaryMetric: String(format: language == .th ? "เครดิตคงเหลือ $%.2f (ใช้ไป $%.2f)" : "Credit left $%.2f (used $%.2f)", creditLeft, creditUsed),
      dashboardURL: dashboard
    )
  }

  public static func googleCard(
    hasCredential: Bool,
    dailyStats: SessionStatsInfo?,
    language: DisplayLanguage = .th
  ) -> ProviderCardDisplay {
    let dashboard = "https://aistudio.google.com/usage"
    let googleModels = (dailyStats?.models ?? []).filter { $0.model.providerID == "google" }
    let tokensToday = googleModels.reduce(0) { $0 + $1.tokens.totalTokens }

    if !hasCredential {
      return ProviderCardDisplay(
        id: "google",
        name: "Google Gemini API",
        statusBadge: language == .th ? "ยังไม่เชื่อมต่อ" : "Not connected",
        isOnline: false,
        primaryMetric: language == .th ? "ยังไม่ได้ใส่ API Key ใน OpenCode" : "No API key in OpenCode",
        dashboardURL: dashboard
      )
    }

    let primary = tokensToday > 0
      ? (language == .th
          ? "ใช้ผ่าน OpenCode วันนี้ \(ContextMath.compactCount(tokensToday)) tokens"
          : "Used via OpenCode today: \(ContextMath.compactCount(tokensToday)) tokens")
      : (language == .th
          ? "พร้อมใช้งาน (วันนี้ยังไม่ได้เรียกผ่าน OpenCode)"
          : "Ready (no calls today via OpenCode)")
    return ProviderCardDisplay(
      id: "google",
      name: "Google Gemini API",
      statusBadge: language == .th ? "มี API Key" : "API key set",
      isOnline: true,
      primaryMetric: primary,
      secondaryMetric: language == .th
        ? "Google API ไม่มี endpoint ดูโควต้าอัตโนมัติ — กดดูใน AI Studio"
        : "Google API has no automatic quota endpoint — view in AI Studio",
      dashboardURL: dashboard
    )
  }

  public static func ollamaCard(
    tags: OllamaTagsResponse?,
    ps: OllamaPSResponse?,
    language: DisplayLanguage = .th
  ) -> ProviderCardDisplay {
    guard let tags else {
      return ProviderCardDisplay(
        id: "ollama",
        name: "Ollama (Local)",
        statusBadge: language == .th ? "ไม่ได้รัน" : "Not running",
        isOnline: false,
        primaryMetric: language == .th ? "ไม่พบเซิร์ฟเวอร์ที่ localhost:11434" : "No server at localhost:11434",
        secondaryMetric: language == .th ? "โมเดลรันบนเครื่องฟรี ไม่จำกัด token" : "Local models are free with no token limits"
      )
    }

    let modelCount = tags.models.count
    let runningNames = (ps?.models ?? []).map(\.name)
    let firstModel = tags.models.first
    let firstSummary: String
    if let m = firstModel {
      let ctx = m.details?.contextLength.map { " · \(ContextMath.compactCount($0)) ctx" } ?? ""
      firstSummary = "\(m.name)\(ctx)"
    } else {
      firstSummary = language == .th ? "ยังไม่ได้ดาวน์โหลดโมเดล" : "No model downloaded yet"
    }

    let runningText = runningNames.isEmpty
      ? (language == .th ? "พร้อมใช้งาน (รันในเครื่อง ไม่มี limit/reset)" : "Ready (local, no limits/resets)")
      : (language == .th ? "กำลังโหลดใน RAM: \(runningNames.joined(separator: ", "))" : "Loaded in RAM: \(runningNames.joined(separator: ", "))")

    return ProviderCardDisplay(
      id: "ollama",
      name: "Ollama (Local)",
      statusBadge: runningNames.isEmpty
        ? (language == .th ? "พร้อมใช้ (\(modelCount))" : "Ready (\(modelCount))")
        : (language == .th ? "กำลังรัน" : "Running"),
      isOnline: true,
      primaryMetric: firstSummary,
      secondaryMetric: runningText
    )
  }

  /// Connected providers first so the ones actually configured/running sit on
  /// top of the Providers tab, re-sorted automatically on every refresh.
  /// Tier 1: connected with a measurable quota remaining; Tier 2: connected;
  /// Tier 3: not connected. Original order is preserved within each tier.
  public static func sortedForDisplay(_ cards: [ProviderCardDisplay]) -> [ProviderCardDisplay] {
    return cards.enumerated()
      .sorted { lhs, rhs in
        let lt = lhs.element.displayTier
        let rt = rhs.element.displayTier
        return lt != rt ? lt < rt : lhs.offset < rhs.offset
      }
      .map(\.element)
  }

  public static func lmStudioCard(models: LMStudioModelsResponse?, language: DisplayLanguage = .th) -> ProviderCardDisplay? {
    guard let models else { return nil }
    let count = models.data.count
    let primary = models.data.first?.id ?? (language == .th ? "ยังไม่ได้โหลดโมเดลใน LM Studio" : "No model loaded in LM Studio")
    let secondary = count > 1
      ? (language == .th
          ? "พร้อมใช้ทั้งหมด \(count) โมเดล (localhost:1234 · ฟรีบนเครื่อง)"
          : "Ready: \(count) models (localhost:1234 · free local)")
      : (language == .th
          ? "เซิร์ฟเวอร์ทำงานที่ localhost:1234 (รันบนเครื่อง ไม่จำกัด token)"
          : "Server running at localhost:1234 (local, unlimited tokens)")
    return ProviderCardDisplay(
      id: "lmstudio",
      name: "LM Studio (Local)",
      statusBadge: count > 0
        ? (language == .th ? "พร้อมใช้ (\(count))" : "Ready (\(count))")
        : (language == .th ? "ออนไลน์" : "Online"),
      isOnline: true,
      primaryMetric: primary,
      secondaryMetric: secondary
    )
  }

  public static func deepSeekCard(
    hasCredential: Bool,
    balance: DeepSeekBalanceResponse?,
    dailyStats: SessionStatsInfo?,
    language: DisplayLanguage = .th
  ) -> ProviderCardDisplay? {
    let dashboard = "https://platform.deepseek.com/usage"
    let dsModels = (dailyStats?.models ?? []).filter { $0.model.providerID == "deepseek" }
    let tokensToday = dsModels.reduce(0) { $0 + $1.tokens.totalTokens }
    guard hasCredential || tokensToday > 0 else { return nil }

    if let info = balance?.balanceInfos?.first {
      let currencySymbol = info.currency == "USD" ? "$" : (info.currency == "CNY" ? "¥" : "\(info.currency) ")
      let primary = language == .th
        ? "ยอดคงเหลือ \(currencySymbol)\(info.totalBalance)"
        : "Balance \(currencySymbol)\(info.totalBalance)"
      var parts: [String] = []
      if let topped = info.toppedUpBalance, !topped.isEmpty {
        parts.append(language == .th ? "เติมเงิน \(currencySymbol)\(topped)" : "Top-up \(currencySymbol)\(topped)")
      }
      if let granted = info.grantedBalance, !granted.isEmpty, granted != "0.00" {
        parts.append(language == .th ? "โบนัส \(currencySymbol)\(granted)" : "Bonus \(currencySymbol)\(granted)")
      }
      if tokensToday > 0 {
        parts.append(language == .th ? "วันนี้ \(ContextMath.compactCount(tokensToday)) tokens" : "Today \(ContextMath.compactCount(tokensToday)) tokens")
      }
      return ProviderCardDisplay(
        id: "deepseek",
        name: "DeepSeek API",
        statusBadge: balance?.isAvailable == false
          ? (language == .th ? "เครดิตหมด" : "No credit")
          : (language == .th ? "เชื่อมต่อแล้ว" : "Connected"),
        isOnline: balance?.isAvailable ?? true,
        primaryMetric: primary,
        secondaryMetric: parts.isEmpty ? nil : parts.joined(separator: " · "),
        dashboardURL: dashboard
      )
    }

    let primary = tokensToday > 0
      ? (language == .th
          ? "ใช้ผ่าน OpenCode วันนี้ \(ContextMath.compactCount(tokensToday)) tokens"
          : "Used via OpenCode today: \(ContextMath.compactCount(tokensToday)) tokens")
      : (language == .th ? "มี API Key พร้อมใช้งานใน OpenCode" : "API key ready in OpenCode")
    return ProviderCardDisplay(
      id: "deepseek",
      name: "DeepSeek API",
      statusBadge: language == .th ? "มี API Key" : "API key set",
      isOnline: true,
      primaryMetric: primary,
      secondaryMetric: language == .th ? "ดูยอดเครดิตและ Usage เพิ่มเติมใน DeepSeek Platform" : "View credit and usage in DeepSeek Platform",
      dashboardURL: dashboard
    )
  }

  public static func apiProviderCard(
    id: String,
    name: String,
    providerIDs: [String],
    dashboardURL: String,
    hasCredential: Bool,
    dailyStats: SessionStatsInfo?,
    language: DisplayLanguage = .th
  ) -> ProviderCardDisplay? {
    let matched = (dailyStats?.models ?? []).filter { row in
      guard let pid = row.model.providerID?.lowercased() else { return false }
      return providerIDs.contains(pid)
    }
    let tokensToday = matched.reduce(0) { $0 + $1.tokens.totalTokens }
    let costToday = matched.reduce(0.0) { $0 + $1.cost }
    guard hasCredential || tokensToday > 0 else { return nil }

    let primary: String
    if tokensToday > 0 {
      if costToday > 0 {
        primary = String(format: language == .th ? "วันนี้ %@ tokens ($%.4f)" : "Today %@ tokens ($%.4f)", ContextMath.compactCount(tokensToday), costToday)
      } else {
        primary = language == .th
          ? "ใช้ผ่าน OpenCode วันนี้ \(ContextMath.compactCount(tokensToday)) tokens"
          : "Used via OpenCode today: \(ContextMath.compactCount(tokensToday)) tokens"
      }
    } else {
      primary = language == .th
        ? "พร้อมใช้งาน (วันนี้ยังไม่ได้เรียกผ่าน OpenCode)"
        : "Ready (no calls today via OpenCode)"
    }

    return ProviderCardDisplay(
      id: id,
      name: name,
      statusBadge: hasCredential
        ? (language == .th ? "มี API Key" : "API key set")
        : (language == .th ? "ใช้งานวันนี้" : "Used today"),
      isOnline: true,
      primaryMetric: primary,
      secondaryMetric: language == .th ? "ดูเครดิตและขีดจำกัดการใช้งานแบบละเอียดใน Dashboard" : "View credits and limits in Dashboard",
      dashboardURL: dashboardURL
    )
  }
}

public enum QuotaFormatter {
  public static func parse(
    from data: Data,
    now: Date = Date(),
    timeZone: TimeZone = .current,
    language: DisplayLanguage = .th
  ) -> ParsedQuota? {
    if let decoded = try? JSONDecoder().decode(UsageLimitsResponse.self, from: data),
       let info = decoded.data
    {
      var meters: [QuotaMeterDisplay] = []

      if let go = info.go {
        meters.append(makeGoMeter(id: "rolling", label: "Rolling", meter: go.rolling, now: now, timeZone: timeZone, language: language))
        meters.append(makeGoMeter(id: "weekly", label: "Weekly", meter: go.weekly, now: now, timeZone: timeZone, language: language))
        meters.append(makeGoMeter(id: "monthly", label: "Monthly", meter: go.monthly, now: now, timeZone: timeZone, language: language))
      }

      for (idx, budget) in info.budgets.enumerated() {
        let remainingUSD = max(0.0, budget.limit - budget.spent)
        let pctLeft = budget.limit > 0
          ? Int(((remainingUSD / budget.limit) * 100.0).rounded())
          : 0
        let pctUsed = max(0, min(100, 100 - pctLeft))
        let resetDate = Date(timeIntervalSince1970: budget.resetsAt / 1000.0)
        let resetText = ContextMath.formatResetCountdown(until: resetDate, now: now, timeZone: timeZone, language: language)
        let label = info.budgets.count == 1 ? "Budget" : "Budget #\(idx + 1)"
        meters.append(
          QuotaMeterDisplay(
            id: "budget-\(budget.id)",
            label: label,
            remainingPercent: pctLeft,
            usedPercent: pctUsed,
            limited: remainingUSD <= 0 && budget.limit > 0,
            remainingText: String(format: language == .th ? "เหลือ $%.2f / $%.2f (%d%%)" : "$%.2f left of $%.2f (%d%%)", remainingUSD, budget.limit, pctLeft),
            resetText: resetText,
            resetsAt: resetDate
          )
        )
      }

      let summaryParts = meters.map { "\($0.label) \($0.remainingPercent)% left" }
      return ParsedQuota(
        workspaceName: info.workspace.name,
        usageURL: info.workspace.usageURL,
        meters: meters,
        summary: summaryParts.isEmpty ? nil : summaryParts.joined(separator: " · ")
      )
    }

    guard
      let object = try? JSONSerialization.jsonObject(with: data),
      let root = object as? [String: Any],
      let quota = root["data"],
      !(quota is NSNull)
    else { return nil }

    guard let rawMeters = quota as? [String: Any] else {
      return ParsedQuota(workspaceName: nil, usageURL: nil, meters: [], summary: "configured")
    }

    let meters: [QuotaMeterDisplay] = rawMeters.keys.sorted().compactMap { key in
      guard let meter = rawMeters[key] as? [String: Any] else { return nil }
      let percentDouble: Double
      if let d = meter["percent"] as? Double {
        percentDouble = d
      } else if let i = meter["percent"] as? Int {
        percentDouble = Double(i)
      } else {
        return nil
      }
      let usedPct = max(0, min(100, Int(percentDouble.rounded())))
      let leftPct = max(0, min(100, 100 - usedPct))
      let resetDate = (meter["resetsAt"] as? Double).map { Date(timeIntervalSince1970: $0 / 1000.0) }
      let resetText = resetDate.map { ContextMath.formatResetCountdown(until: $0, now: now, timeZone: timeZone, language: language) } ?? "—"
      return QuotaMeterDisplay(
        id: key,
        label: key,
        remainingPercent: leftPct,
        usedPercent: usedPct,
        limited: (meter["limited"] as? Bool) ?? (leftPct == 0),
        remainingText: language == .th ? "เหลือ \(leftPct)%" : "\(leftPct)% left",
        resetText: resetText,
        resetsAt: resetDate
      )
    }

    let summary = meters.isEmpty
      ? "configured"
      : meters.map { "\($0.label) \($0.remainingPercent)% left" }.joined(separator: " · ")
    return ParsedQuota(workspaceName: nil, usageURL: nil, meters: meters, summary: summary)
  }

  public static func summary(from data: Data) -> String? {
    parse(from: data)?.summary
  }

  private static func makeGoMeter(
    id: String,
    label: String,
    meter: UsageLimitsMeter,
    now: Date,
    timeZone: TimeZone,
    language: DisplayLanguage = .th
  ) -> QuotaMeterDisplay {
    let usedPct = max(0, min(100, Int(meter.percent.rounded())))
    let leftPct = max(0, min(100, 100 - usedPct))
    let resetDate = Date(timeIntervalSince1970: meter.resetsAt / 1000.0)
    let resetText = ContextMath.formatResetCountdown(until: resetDate, now: now, timeZone: timeZone, language: language)
    let remainingText = meter.limited
      ? (language == .th ? "เต็มโควต้า (0%)" : "Quota full (0%)")
      : (language == .th ? "เหลือ \(leftPct)% (ใช้ไป \(usedPct)%)" : "\(leftPct)% left (\(usedPct)% used)")
    return QuotaMeterDisplay(
      id: id,
      label: label,
      remainingPercent: leftPct,
      usedPercent: usedPct,
      limited: meter.limited,
      remainingText: remainingText,
      resetText: resetText,
      resetsAt: resetDate
    )
  }
}
