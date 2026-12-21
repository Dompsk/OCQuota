import Foundation

/// Usage statistics extracted from local AI coding agent session logs (Claude Code, Codex CLI).
public struct LocalAgentUsageSummary: Equatable, Sendable {
  public let tokensToday: Int
  public let tokensIn5hWindow: Int
  public let sessionsToday: Int
  public let earliestIn5hWindow: Date?
  public let latestActivityAt: Date?
  public let modelName: String?
  public let rateLimitRemainingPercent: Int?
  public let rateLimitResetAt: Date?
  public let rateLimitWindowMinutes: Int?
  public let secondaryRateLimitRemainingPercent: Int?
  public let secondaryRateLimitResetAt: Date?
  public let secondaryRateLimitWindowMinutes: Int?
  public let planType: String?
  public let hasCredits: Bool?
  public let creditBalance: String?

  public init(
    tokensToday: Int = 0,
    tokensIn5hWindow: Int = 0,
    sessionsToday: Int = 0,
    earliestIn5hWindow: Date? = nil,
    latestActivityAt: Date? = nil,
    modelName: String? = nil,
    rateLimitRemainingPercent: Int? = nil,
    rateLimitResetAt: Date? = nil,
    rateLimitWindowMinutes: Int? = nil,
    secondaryRateLimitRemainingPercent: Int? = nil,
    secondaryRateLimitResetAt: Date? = nil,
    secondaryRateLimitWindowMinutes: Int? = nil,
    planType: String? = nil,
    hasCredits: Bool? = nil,
    creditBalance: String? = nil
  ) {
    self.tokensToday = tokensToday
    self.tokensIn5hWindow = tokensIn5hWindow
    self.sessionsToday = sessionsToday
    self.earliestIn5hWindow = earliestIn5hWindow
    self.latestActivityAt = latestActivityAt
    self.modelName = modelName
    self.rateLimitRemainingPercent = rateLimitRemainingPercent
    self.rateLimitResetAt = rateLimitResetAt
    self.rateLimitWindowMinutes = rateLimitWindowMinutes
    self.secondaryRateLimitRemainingPercent = secondaryRateLimitRemainingPercent
    self.secondaryRateLimitResetAt = secondaryRateLimitResetAt
    self.secondaryRateLimitWindowMinutes = secondaryRateLimitWindowMinutes
    self.planType = planType
    self.hasCredits = hasCredits
    self.creditBalance = creditBalance
  }
}

/// Safe, read-only local log scanner for Claude Code (`~/.claude/projects`)
/// and Codex CLI (`~/.codex/sessions`). Only inspects recent JSONL files
/// modified within the last 24 hours so scanning remains fast (< 5ms).
public enum LocalAgentScanner {
  private static let fiveHours: TimeInterval = 5 * 3600
  private static let maxRecentFiles = 30
  private static let maxFileBytes = 8 * 1024 * 1024

  // MARK: - Claude Code (`~/.claude/projects/**/*.jsonl`)

  private struct ClaudeLogLine: Decodable {
    struct MessageBody: Decodable {
      struct UsageBody: Decodable {
        let inputTokens: Int?
        let outputTokens: Int?
        let cacheReadInputTokens: Int?
        let cacheCreationInputTokens: Int?

        enum CodingKeys: String, CodingKey {
          case inputTokens = "input_tokens"
          case outputTokens = "output_tokens"
          case cacheReadInputTokens = "cache_read_input_tokens"
          case cacheCreationInputTokens = "cache_creation_input_tokens"
        }

        var total: Int {
          (inputTokens ?? 0) + (outputTokens ?? 0) + (cacheReadInputTokens ?? 0) + (cacheCreationInputTokens ?? 0)
        }
      }

      let model: String?
      let usage: UsageBody?
    }

    let type: String?
    let timestamp: String?
    let message: MessageBody?
  }

  public static func scanClaudeCode(
    projectsDir: String? = nil,
    now: Date = Date(),
    timeZone: TimeZone = .current
  ) -> LocalAgentUsageSummary? {
    let fm = FileManager.default
    let root = projectsDir ?? "\(fm.homeDirectoryForCurrentUser.path)/.claude/projects"
    guard fm.fileExists(atPath: root) else { return nil }

    let files = recentJSONLFiles(in: root, cutoff: now.addingTimeInterval(-86_400))
    guard !files.isEmpty else { return LocalAgentUsageSummary() }

    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let startOfToday = calendar.startOfDay(for: now)
    let windowStart = now.addingTimeInterval(-fiveHours)

    var tokensToday = 0
    var tokens5h = 0
    var activeFiles = Set<String>()
    var earliest5h: Date?
    var latestAt: Date?
    var latestModel: String?

    for path in files {
      guard let data = readSmallFile(path),
            let text = String(data: data, encoding: .utf8)
      else { continue }

      for rawLine in text.split(separator: "\n") {
        guard rawLine.contains("\"usage\""),
              let lineData = rawLine.data(using: .utf8),
              let entry = try? JSONDecoder().decode(ClaudeLogLine.self, from: lineData),
              let usage = entry.message?.usage
        else { continue }

        let total = usage.total
        guard total > 0 else { continue }

        let ts = entry.timestamp.flatMap(parseISO8601)
        if let ts {
          if ts >= startOfToday {
            tokensToday += total
            activeFiles.insert(path)
          }
          if ts >= windowStart && ts <= now.addingTimeInterval(60) {
            tokens5h += total
            if earliest5h == nil || ts < earliest5h! { earliest5h = ts }
          }
          if latestAt == nil || ts > latestAt! {
            latestAt = ts
            if let model = entry.message?.model, !model.isEmpty {
              latestModel = model
            }
          }
        } else {
          tokensToday += total
          activeFiles.insert(path)
          if let model = entry.message?.model, !model.isEmpty {
            latestModel = model
          }
        }
      }
    }

    return LocalAgentUsageSummary(
      tokensToday: tokensToday,
      tokensIn5hWindow: tokens5h,
      sessionsToday: activeFiles.count,
      earliestIn5hWindow: earliest5h,
      latestActivityAt: latestAt,
      modelName: latestModel
    )
  }

  // MARK: - Codex CLI (`~/.codex/sessions/**/*.jsonl`)

  private struct CodexLogLine: Decodable {
    struct Payload: Decodable {
      struct TokenInfo: Decodable {
        struct TokenBreakdown: Decodable {
          let totalTokens: Int?
          let inputTokens: Int?
          let outputTokens: Int?

          enum CodingKeys: String, CodingKey {
            case totalTokens = "total_tokens"
            case inputTokens = "input_tokens"
            case outputTokens = "output_tokens"
          }

          var resolvedTotal: Int {
            if let totalTokens, totalTokens > 0 { return totalTokens }
            return (inputTokens ?? 0) + (outputTokens ?? 0)
          }
        }

        let totalTokenUsage: TokenBreakdown?
        let lastTokenUsage: TokenBreakdown?

        enum CodingKeys: String, CodingKey {
          case totalTokenUsage = "total_token_usage"
          case lastTokenUsage = "last_token_usage"
        }
      }

      struct RateLimits: Decodable {
        struct Window: Decodable {
          let usedPercent: Double?
          let windowMinutes: Int?
          var remaining: Int? { usedPercent.map { Int(max(0, min(100, 100 - $0)).rounded()) } }
          var resetDate: Date? {
            guard let epoch = resetsAt, epoch > 0 else { return nil }
            return Date(timeIntervalSince1970: epoch > 10_000_000_000 ? epoch / 1000 : epoch)
          }
          let resetsAt: Double?

          enum CodingKeys: String, CodingKey {
            case usedPercent = "used_percent"
            case windowMinutes = "window_minutes"
            case resetsAt = "resets_at"
          }
        }
        struct Credits: Decodable {
          let has_credits: Bool?
          let unlimited: Bool?
          let balance: String?
          enum CodingKeys: String, CodingKey { case has_credits, unlimited, balance }
          init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            has_credits = try values.decodeIfPresent(Bool.self, forKey: .has_credits)
            unlimited = try values.decodeIfPresent(Bool.self, forKey: .unlimited)
            balance = (try? values.decode(String.self, forKey: .balance))
              ?? (try? values.decode(Decimal.self, forKey: .balance)).map { NSDecimalNumber(decimal: $0).stringValue }
          }
        }
        let primary: Window?
        let secondary: Window?
        let plan_type: String?
        let credits: Credits?
      }

      let type: String?
      let model: String?
      let info: TokenInfo?
      let rateLimits: RateLimits?

      enum CodingKeys: String, CodingKey {
        case type
        case model
        case info
        case rateLimits = "rate_limits"
      }
    }

    let timestamp: String?
    let type: String?
    let payload: Payload?
  }

  public static func scanCodexCLI(
    sessionsDir: String? = nil,
    now: Date = Date(),
    timeZone: TimeZone = .current
  ) -> LocalAgentUsageSummary? {
    let fm = FileManager.default
    let root = sessionsDir ?? "\(fm.homeDirectoryForCurrentUser.path)/.codex/sessions"
    guard fm.fileExists(atPath: root) else { return nil }

    let files = recentJSONLFiles(in: root, cutoff: now.addingTimeInterval(-86_400))
    guard !files.isEmpty else { return LocalAgentUsageSummary() }

    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let startOfToday = calendar.startOfDay(for: now)
    let windowStart = now.addingTimeInterval(-fiveHours)

    var tokensToday = 0
    var tokens5h = 0
    var sessionsToday = 0
    var earliest5h: Date?
    var latestAt: Date?
    var latestModel: String?
    var latestRateLimitAt: Date?
    var limits: CodexLogLine.Payload.RateLimits?

    for path in files {
      guard let data = readSmallFile(path),
            let text = String(data: data, encoding: .utf8)
      else { continue }

      var sessionMaxTotal = 0
      var sessionInToday = false
      var sessionIn5h = false
      var sessionModel: String?
      var sessionLatestTs: Date?

      for rawLine in text.split(separator: "\n") {
        guard let lineData = rawLine.data(using: .utf8),
              let entry = try? JSONDecoder().decode(CodexLogLine.self, from: lineData)
        else { continue }

        let ts = entry.timestamp.flatMap(parseISO8601)
        if let m = entry.payload?.model, !m.isEmpty {
          sessionModel = m
        }

        guard entry.type == "event_msg", entry.payload?.type == "token_count" else { continue }

        if let ts {
          if ts >= startOfToday { sessionInToday = true }
          if ts >= windowStart && ts <= now.addingTimeInterval(60) {
            sessionIn5h = true
            if earliest5h == nil || ts < earliest5h! { earliest5h = ts }
          }
          if sessionLatestTs == nil || ts > sessionLatestTs! {
            sessionLatestTs = ts
          }
        } else {
          sessionInToday = true
        }

        let totalVal = entry.payload?.info?.totalTokenUsage?.resolvedTotal
          ?? entry.payload?.info?.lastTokenUsage?.resolvedTotal
          ?? 0
        if totalVal > sessionMaxTotal {
          sessionMaxTotal = totalVal
        }

        if let reading = entry.payload?.rateLimits, let ts, ts >= (latestRateLimitAt ?? .distantPast) {
          latestRateLimitAt = ts
          limits = reading
        }
      }

      if sessionInToday && sessionMaxTotal > 0 {
        tokensToday += sessionMaxTotal
        sessionsToday += 1
      }
      if sessionIn5h && sessionMaxTotal > 0 {
        tokens5h += sessionMaxTotal
      }
      if let ts = sessionLatestTs, latestAt == nil || ts > latestAt! {
        latestAt = ts
        if let sessionModel { latestModel = sessionModel }
      } else if latestModel == nil, let sessionModel {
        latestModel = sessionModel
      }
    }

    return LocalAgentUsageSummary(
      tokensToday: tokensToday,
      tokensIn5hWindow: tokens5h,
      sessionsToday: sessionsToday,
      earliestIn5hWindow: earliest5h,
      latestActivityAt: latestAt,
      modelName: latestModel,
      rateLimitRemainingPercent: limits?.primary?.remaining,
      rateLimitResetAt: limits?.primary?.resetDate,
      rateLimitWindowMinutes: limits?.primary?.windowMinutes,
      secondaryRateLimitRemainingPercent: limits?.secondary?.remaining,
      secondaryRateLimitResetAt: limits?.secondary?.resetDate,
      secondaryRateLimitWindowMinutes: limits?.secondary?.windowMinutes,
      planType: limits?.plan_type,
      hasCredits: limits?.credits?.has_credits,
      creditBalance: limits?.credits?.balance
    )
  }

  // MARK: - Helpers

  private static func recentJSONLFiles(in root: String, cutoff: Date) -> [String] {
    let fm = FileManager.default
    let rootURL = URL(fileURLWithPath: root, isDirectory: true)
    guard let enumerator = fm.enumerator(
      at: rootURL,
      includingPropertiesForKeys: [.contentModificationDateKey, .isRegularFileKey],
      options: [.skipsHiddenFiles]
    ) else { return [] }

    var candidates: [(path: String, mtime: Date)] = []
    for case let url as URL in enumerator {
      guard url.pathExtension == "jsonl" else { continue }
      guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .isRegularFileKey]),
            values.isRegularFile == true,
            let mtime = values.contentModificationDate,
            mtime >= cutoff
      else { continue }
      candidates.append((url.path, mtime))
    }

    return candidates
      .sorted { $0.mtime > $1.mtime }
      .prefix(maxRecentFiles)
      .map(\.path)
  }

  private static func readSmallFile(_ path: String) -> Data? {
    let fm = FileManager.default
    guard let attrs = try? fm.attributesOfItem(atPath: path),
          let size = (attrs[.size] as? NSNumber)?.intValue,
          size > 0 && size <= maxFileBytes
    else { return nil }
    return fm.contents(atPath: path)
  }

  private static func parseISO8601(_ raw: String) -> Date? {
    let frac = ISO8601DateFormatter()
    frac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let d = frac.date(from: raw) { return d }
    let plain = ISO8601DateFormatter()
    plain.formatOptions = [.withInternetDateTime]
    return plain.date(from: raw)
  }
}
