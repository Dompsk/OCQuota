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
    switch self {
    case .active: return "กำลังทำงาน"
    case .recent: return "Session ล่าสุด"
    case .none: return "ไม่มี Session"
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
    switch self {
    case .manual: return "ตั้งเวลาเอง"
    case .autoEstimated: return "ประมาณอัตโนมัติ (รอบ 5 ชม.)"
    case .none: return "ยังไม่เริ่มรอบ"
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
  public static let rollingWindowSeconds: TimeInterval = 5 * 3600

  public static func evaluate(
    activity: AntigravityActivityInfo,
    manualResetAt: Date?,
    now: Date = Date(),
    timeZone: TimeZone = .current
  ) -> AntigravityStatusSummary {
    if let manualResetAt {
      let remaining = manualResetAt.timeIntervalSince(now)
      let isDue = remaining <= 0
      let elapsed = rollingWindowSeconds - max(0, remaining)
      let progress = max(0.0, min(1.0, elapsed / rollingWindowSeconds))
      let text = isDue
        ? "ครบเวลารีเซ็ตแล้ว!"
        : ContextMath.formatResetCountdown(until: manualResetAt, now: now, timeZone: timeZone)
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
        let text = ContextMath.formatResetCountdown(until: estimated, now: now, timeZone: timeZone)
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
      resetText: "พร้อมใช้งาน (กดเริ่มรอบ 5 ชม. หรือตั้งเวลา)",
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

  public init(
    id: String,
    name: String,
    statusBadge: String,
    isRunning: Bool,
    detail: String,
    dashboardURL: String? = nil,
    dashboardLabel: String? = nil
  ) {
    self.id = id
    self.name = name
    self.statusBadge = statusBadge
    self.isRunning = isRunning
    self.detail = detail
    self.dashboardURL = dashboardURL
    self.dashboardLabel = dashboardLabel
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
    timeZone: TimeZone = .current
  ) -> UsageSnapshot {
    let resolvedQuotaMeters = parsedQuota?.meters ?? []
    let resolvedQuotaSummary = parsedQuota?.summary ?? quota
    let resolvedConsoleURL = parsedQuota?.usageURL ?? defaultConsoleURL
    let dailyDisplay = makeDailyUsage(
      from: dailyStats?.data,
      weeklyActivitySource: weeklyStats?.data.activity,
      now: now,
      timeZone: timeZone
    )
    let monthlyDisplay = makeMonthlyUsage(from: monthlyStats?.data, now: now, timeZone: timeZone)
    let activeKeys = Set((active?.data ?? [:]).keys)
    let choices = makeSessionChoices(
      recentSessions: recentSessions,
      activeKeys: activeKeys,
      localModelState: localModelState,
      models: models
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
          detail: "เหลือ \(ContextMath.grouped(limit)) / \(ContextMath.grouped(limit)) tokens (100%)",
          sessionID: LocalOpenCodeModelState.cliSentinelID,
          sessionName: "OpenCode CLI (พร้อมพิมพ์)",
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
          detail: "เหลือ \(ContextMath.grouped(limit)) / \(ContextMath.grouped(limit)) tokens (100%)",
          sessionID: LocalOpenCodeModelState.draftSentinelID,
          sessionName: "แท็บใหม่ (Draft)",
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
        detail: "ยังไม่มี session ใน OpenCode",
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
        updatedAt: now
      )
    }

    let sessionName = (chosenDetail?.title?.isEmpty == false ? chosenDetail?.title : nil) ?? chosenID
    // Prefer Desktop's live selected draft model for this session so switching models updates immediately
    let effectiveModel = localModelState.desktopSessionModels[chosenID] ?? chosenDetail?.model
    let modelID = effectiveModel?.id ?? "unknown"
    let providerName = effectiveModel?.providerID ?? ""
    let modelDisplayName = ContextMath.modelDisplayName(in: models, modelID: modelID, providerID: providerName)
    let status: SessionStatus = activeKeys.contains(chosenID) ? .active : .recent

    guard let models,
          let limit = ContextMath.contextLimit(in: models, modelID: modelID, providerID: providerName)
    else {
      return UsageSnapshot(
        title: "OC ?",
        detail: "อ่านขนาด context ของโมเดลไม่ได้",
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
      detail: "เหลือ \(ContextMath.grouped(remaining)) / \(ContextMath.grouped(limit)) tokens (\(pct)%)",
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
      updatedAt: now
    )
  }

  private static func makeSessionChoices(
    recentSessions: SessionListResponse?,
    activeKeys: Set<String>,
    localModelState: LocalOpenCodeModelState,
    models: ModelsResponse?
  ) -> [SessionChoice] {
    var list: [SessionChoice] = []

    if let draftModel = localModelState.desktopDraftModel {
      let display = ContextMath.modelDisplayName(in: models, modelID: draftModel.id, providerID: draftModel.providerID)
      list.append(
        SessionChoice(
          id: LocalOpenCodeModelState.draftSentinelID,
          title: "แท็บใหม่ OpenCode (Draft)",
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
          title: "OpenCode CLI (โมเดลปัจจุบัน)",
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
    timeZone: TimeZone
  ) -> DailyUsageDisplay? {
    guard let info else { return nil }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let midnight = ContextMath.nextLocalMidnight(from: now, calendar: calendar)
    let resetText = ContextMath.formatResetCountdown(until: midnight, now: now, timeZone: timeZone)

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
      timeZone: timeZone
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
    timeZone: TimeZone
  ) -> [DailyActivityPoint] {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let startOfToday = calendar.startOfDay(for: now)

    let isoFormatter = DateFormatter()
    isoFormatter.calendar = calendar
    isoFormatter.timeZone = timeZone
    isoFormatter.locale = Locale(identifier: "en_US_POSIX")
    isoFormatter.dateFormat = "yyyy-MM-dd"

    let thaiWeekdays = ["อา", "จ", "อ", "พ", "พฤ", "ศ", "ส"]
    let byDate = Dictionary(entries.map { ($0.date, $0.steps) }, uniquingKeysWith: +)

    return (-6...0).compactMap { offset in
      guard let day = calendar.date(byAdding: .day, value: offset, to: startOfToday) else { return nil }
      let dateStr = isoFormatter.string(from: day)
      let weekdayIdx = max(1, min(7, calendar.component(.weekday, from: day))) - 1
      return DailyActivityPoint(
        date: dateStr,
        shortLabel: thaiWeekdays[weekdayIdx],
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
    timeZone: TimeZone = .current
  ) -> ProviderCardDisplay {
    let dashboard = "https://openrouter.ai/settings/credits"
    guard hasCredential else {
      return ProviderCardDisplay(
        id: "openrouter",
        name: "OpenRouter",
        statusBadge: "ยังไม่เชื่อมต่อ",
        isOnline: false,
        primaryMetric: "ยังไม่ได้ใส่ API Key ใน OpenCode",
        dashboardURL: dashboard
      )
    }

    guard let keyData else {
      return ProviderCardDisplay(
        id: "openrouter",
        name: "OpenRouter",
        statusBadge: "มี API Key",
        isOnline: true,
        primaryMetric: "โหลดยอดคงเหลือจาก OpenRouter ไม่ได้",
        dashboardURL: dashboard
      )
    }

    let creditTotal = credits?.totalCredits ?? 0
    let creditUsed = credits?.totalUsage ?? keyData.usage ?? 0
    let creditLeft = max(0.0, creditTotal - creditUsed)

    if creditTotal > 0 {
      let pctLeft = Int(((creditLeft / creditTotal) * 100.0).rounded())
      var secondary = String(format: "ใช้ไป $%.2f / $%.2f", creditUsed, creditTotal)
      if let free = keyData.freeModelDailyRequests {
        secondary += " · ฟรีวันนี้เหลือ \(free.remaining)/\(free.limit) req"
      }
      let utcMidnight = ContextMath.nextUTCMidnight(from: now)
      let reset = "รีเซ็ตโควต้าฟรี (00:00 UTC): \(ContextMath.formatResetCountdown(until: utcMidnight, now: now, timeZone: timeZone))"
      return ProviderCardDisplay(
        id: "openrouter",
        name: "OpenRouter",
        statusBadge: "เชื่อมต่อแล้ว",
        isOnline: true,
        primaryMetric: String(format: "เครดิตคงเหลือ $%.2f (%d%%)", creditLeft, pctLeft),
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
      let reset = "รีเซ็ตรอบวัน (00:00 UTC): \(ContextMath.formatResetCountdown(until: utcMidnight, now: now, timeZone: timeZone))"
      let creditNote = String(format: "เครดิตเติมเงิน $%.2f · วงเงินคีย์ $%.0f", creditLeft, keyData.limit ?? 0)
      return ProviderCardDisplay(
        id: "openrouter",
        name: "OpenRouter",
        statusBadge: keyData.isFreeTier == true ? "Free Tier" : "เชื่อมต่อแล้ว",
        isOnline: true,
        primaryMetric: "โควต้าโมเดลฟรีเหลือ \(free.remaining) / \(free.limit) req/วัน (\(pctLeft)%)",
        secondaryMetric: creditNote,
        progressRemainingPercent: pctLeft,
        resetText: reset,
        dashboardURL: dashboard
      )
    }

    return ProviderCardDisplay(
      id: "openrouter",
      name: "OpenRouter",
      statusBadge: "เชื่อมต่อแล้ว",
      isOnline: true,
      primaryMetric: String(format: "เครดิตคงเหลือ $%.2f (ใช้ไป $%.2f)", creditLeft, creditUsed),
      dashboardURL: dashboard
    )
  }

  public static func googleCard(
    hasCredential: Bool,
    dailyStats: SessionStatsInfo?
  ) -> ProviderCardDisplay {
    let dashboard = "https://aistudio.google.com/usage"
    let googleModels = (dailyStats?.models ?? []).filter { $0.model.providerID == "google" }
    let tokensToday = googleModels.reduce(0) { $0 + $1.tokens.totalTokens }

    if !hasCredential {
      return ProviderCardDisplay(
        id: "google",
        name: "Google Gemini API",
        statusBadge: "ยังไม่เชื่อมต่อ",
        isOnline: false,
        primaryMetric: "ยังไม่ได้ใส่ API Key ใน OpenCode",
        dashboardURL: dashboard
      )
    }

    let primary = tokensToday > 0
      ? "ใช้ผ่าน OpenCode วันนี้ \(ContextMath.compactCount(tokensToday)) tokens"
      : "พร้อมใช้งาน (วันนี้ยังไม่ได้เรียกผ่าน OpenCode)"
    return ProviderCardDisplay(
      id: "google",
      name: "Google Gemini API",
      statusBadge: "มี API Key",
      isOnline: true,
      primaryMetric: primary,
      secondaryMetric: "Google API ไม่มี endpoint ดูโควต้าอัตโนมัติ — กดดูใน AI Studio",
      dashboardURL: dashboard
    )
  }

  public static func ollamaCard(
    tags: OllamaTagsResponse?,
    ps: OllamaPSResponse?
  ) -> ProviderCardDisplay {
    guard let tags else {
      return ProviderCardDisplay(
        id: "ollama",
        name: "Ollama (Local)",
        statusBadge: "ไม่ได้รัน",
        isOnline: false,
        primaryMetric: "ไม่พบเซิร์ฟเวอร์ที่ localhost:11434",
        secondaryMetric: "โมเดลรันบนเครื่องฟรี ไม่จำกัด token"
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
      firstSummary = "ยังไม่ได้ดาวน์โหลดโมเดล"
    }

    let runningText = runningNames.isEmpty
      ? "พร้อมใช้งาน (รันในเครื่อง ไม่มี limit/reset)"
      : "กำลังโหลดใน RAM: \(runningNames.joined(separator: ", "))"

    return ProviderCardDisplay(
      id: "ollama",
      name: "Ollama (Local)",
      statusBadge: runningNames.isEmpty ? "พร้อมใช้ (\(modelCount))" : "กำลังรัน",
      isOnline: true,
      primaryMetric: firstSummary,
      secondaryMetric: runningText
    )
  }

  public static func lmStudioCard(models: LMStudioModelsResponse?) -> ProviderCardDisplay? {
    guard let models else { return nil }
    let count = models.data.count
    let primary = models.data.first?.id ?? "ยังไม่ได้โหลดโมเดลใน LM Studio"
    let secondary = count > 1
      ? "พร้อมใช้ทั้งหมด \(count) โมเดล (localhost:1234 · ฟรีบนเครื่อง)"
      : "เซิร์ฟเวอร์ทำงานที่ localhost:1234 (รันบนเครื่อง ไม่จำกัด token)"
    return ProviderCardDisplay(
      id: "lmstudio",
      name: "LM Studio (Local)",
      statusBadge: count > 0 ? "พร้อมใช้ (\(count))" : "ออนไลน์",
      isOnline: true,
      primaryMetric: primary,
      secondaryMetric: secondary
    )
  }

  public static func deepSeekCard(
    hasCredential: Bool,
    balance: DeepSeekBalanceResponse?,
    dailyStats: SessionStatsInfo?
  ) -> ProviderCardDisplay? {
    let dashboard = "https://platform.deepseek.com/usage"
    let dsModels = (dailyStats?.models ?? []).filter { $0.model.providerID == "deepseek" }
    let tokensToday = dsModels.reduce(0) { $0 + $1.tokens.totalTokens }
    guard hasCredential || tokensToday > 0 else { return nil }

    if let info = balance?.balanceInfos?.first {
      let currencySymbol = info.currency == "USD" ? "$" : (info.currency == "CNY" ? "¥" : "\(info.currency) ")
      let primary = "ยอดคงเหลือ \(currencySymbol)\(info.totalBalance)"
      var parts: [String] = []
      if let topped = info.toppedUpBalance, !topped.isEmpty {
        parts.append("เติมเงิน \(currencySymbol)\(topped)")
      }
      if let granted = info.grantedBalance, !granted.isEmpty, granted != "0.00" {
        parts.append("โบนัส \(currencySymbol)\(granted)")
      }
      if tokensToday > 0 {
        parts.append("วันนี้ \(ContextMath.compactCount(tokensToday)) tokens")
      }
      return ProviderCardDisplay(
        id: "deepseek",
        name: "DeepSeek API",
        statusBadge: balance?.isAvailable == false ? "เครดิตหมด" : "เชื่อมต่อแล้ว",
        isOnline: balance?.isAvailable ?? true,
        primaryMetric: primary,
        secondaryMetric: parts.isEmpty ? nil : parts.joined(separator: " · "),
        dashboardURL: dashboard
      )
    }

    let primary = tokensToday > 0
      ? "ใช้ผ่าน OpenCode วันนี้ \(ContextMath.compactCount(tokensToday)) tokens"
      : "มี API Key พร้อมใช้งานใน OpenCode"
    return ProviderCardDisplay(
      id: "deepseek",
      name: "DeepSeek API",
      statusBadge: "มี API Key",
      isOnline: true,
      primaryMetric: primary,
      secondaryMetric: "ดูยอดเครดิตและ Usage เพิ่มเติมใน DeepSeek Platform",
      dashboardURL: dashboard
    )
  }

  public static func apiProviderCard(
    id: String,
    name: String,
    providerIDs: [String],
    dashboardURL: String,
    hasCredential: Bool,
    dailyStats: SessionStatsInfo?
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
        primary = String(format: "วันนี้ %@ tokens ($%.4f)", ContextMath.compactCount(tokensToday), costToday)
      } else {
        primary = "ใช้ผ่าน OpenCode วันนี้ \(ContextMath.compactCount(tokensToday)) tokens"
      }
    } else {
      primary = "พร้อมใช้งาน (วันนี้ยังไม่ได้เรียกผ่าน OpenCode)"
    }

    return ProviderCardDisplay(
      id: id,
      name: name,
      statusBadge: hasCredential ? "มี API Key" : "ใช้งานวันนี้",
      isOnline: true,
      primaryMetric: primary,
      secondaryMetric: "ดูเครดิตและขีดจำกัดการใช้งานแบบละเอียดใน Dashboard",
      dashboardURL: dashboardURL
    )
  }
}

public enum QuotaFormatter {
  public static func parse(
    from data: Data,
    now: Date = Date(),
    timeZone: TimeZone = .current
  ) -> ParsedQuota? {
    if let decoded = try? JSONDecoder().decode(UsageLimitsResponse.self, from: data),
       let info = decoded.data
    {
      var meters: [QuotaMeterDisplay] = []

      if let go = info.go {
        meters.append(makeGoMeter(id: "rolling", label: "Rolling", meter: go.rolling, now: now, timeZone: timeZone))
        meters.append(makeGoMeter(id: "weekly", label: "Weekly", meter: go.weekly, now: now, timeZone: timeZone))
        meters.append(makeGoMeter(id: "monthly", label: "Monthly", meter: go.monthly, now: now, timeZone: timeZone))
      }

      for (idx, budget) in info.budgets.enumerated() {
        let remainingUSD = max(0.0, budget.limit - budget.spent)
        let pctLeft = budget.limit > 0
          ? Int(((remainingUSD / budget.limit) * 100.0).rounded())
          : 0
        let pctUsed = max(0, min(100, 100 - pctLeft))
        let resetDate = Date(timeIntervalSince1970: budget.resetsAt / 1000.0)
        let resetText = ContextMath.formatResetCountdown(until: resetDate, now: now, timeZone: timeZone)
        let label = info.budgets.count == 1 ? "Budget" : "Budget #\(idx + 1)"
        meters.append(
          QuotaMeterDisplay(
            id: "budget-\(budget.id)",
            label: label,
            remainingPercent: pctLeft,
            usedPercent: pctUsed,
            limited: remainingUSD <= 0 && budget.limit > 0,
            remainingText: String(format: "เหลือ $%.2f / $%.2f (%d%%)", remainingUSD, budget.limit, pctLeft),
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
      let resetText = resetDate.map { ContextMath.formatResetCountdown(until: $0, now: now, timeZone: timeZone) } ?? "—"
      return QuotaMeterDisplay(
        id: key,
        label: key,
        remainingPercent: leftPct,
        usedPercent: usedPct,
        limited: (meter["limited"] as? Bool) ?? (leftPct == 0),
        remainingText: "เหลือ \(leftPct)%",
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
    timeZone: TimeZone
  ) -> QuotaMeterDisplay {
    let usedPct = max(0, min(100, Int(meter.percent.rounded())))
    let leftPct = max(0, min(100, 100 - usedPct))
    let resetDate = Date(timeIntervalSince1970: meter.resetsAt / 1000.0)
    let resetText = ContextMath.formatResetCountdown(until: resetDate, now: now, timeZone: timeZone)
    let remainingText = meter.limited ? "เต็มโควต้า (0%)" : "เหลือ \(leftPct)% (ใช้ไป \(usedPct)%)"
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
