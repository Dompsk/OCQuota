import Foundation

// MARK: - Monthly Spend Budget Evaluation

public enum BudgetAlertLevel: Equatable, Sendable {
  case disabled
  case ok
  case warning80
  case exceeded100
}

public struct BudgetStatus: Equatable, Sendable {
  public let spentUSD: Double
  public let limitUSD: Double
  public let usedPercent: Int
  public let remainingUSD: Double
  public let level: BudgetAlertLevel
  public let projectedMonthEndUSD: Double?

  public init(
    spentUSD: Double,
    limitUSD: Double,
    usedPercent: Int,
    remainingUSD: Double,
    level: BudgetAlertLevel,
    projectedMonthEndUSD: Double? = nil
  ) {
    self.spentUSD = spentUSD
    self.limitUSD = limitUSD
    self.usedPercent = usedPercent
    self.remainingUSD = remainingUSD
    self.level = level
    self.projectedMonthEndUSD = projectedMonthEndUSD
  }
}

public enum BudgetEvaluator {
  public static func evaluate(spentUSD: Double, limitUSD: Double) -> BudgetStatus {
    let safeSpent = max(0.0, spentUSD)
    guard limitUSD > 0 else {
      return BudgetStatus(
        spentUSD: safeSpent,
        limitUSD: 0,
        usedPercent: 0,
        remainingUSD: 0,
        level: .disabled
      )
    }

    let ratio = safeSpent / limitUSD
    let usedPct = Int((ratio * 100.0).rounded())
    let remaining = max(0.0, limitUSD - safeSpent)
    let level: BudgetAlertLevel
    if ratio >= 1.0 {
      level = .exceeded100
    } else if ratio >= 0.8 {
      level = .warning80
    } else {
      level = .ok
    }

    return BudgetStatus(
      spentUSD: safeSpent,
      limitUSD: limitUSD,
      usedPercent: usedPct,
      remainingUSD: remaining,
      level: level
    )
  }

  /// Linear projection of month-end spend from the average daily spend so far.
  /// Returns nil when no budget is set, nothing was spent, or it is too early
  /// in the month (< day 3) for the projection to mean anything.
  public static func forecast(
    spentUSD: Double,
    limitUSD: Double,
    now: Date = Date(),
    timeZone: TimeZone = .current
  ) -> Double? {
    guard limitUSD > 0, spentUSD > 0 else { return nil }
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = timeZone
    let day = cal.component(.day, from: now)
    guard day >= 3, let range = cal.range(of: .day, in: .month, for: now) else { return nil }
    return spentUSD * Double(range.count) / Double(day)
  }

  public static func monthKey(for date: Date, timeZone: TimeZone = .current) -> String {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = timeZone
    let formatter = DateFormatter()
    formatter.calendar = cal
    formatter.timeZone = timeZone
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM"
    return formatter.string(from: date)
  }
}

// MARK: - Usage Report Export (CSV & JSON)

public enum UsageReportExporter {
  public struct ExportReportPayload: Encodable, Sendable {
    public struct ContextSection: Encodable, Sendable {
      public let sessionName: String
      public let modelName: String
      public let providerName: String
      public let usedTokens: Int
      public let remainingTokens: Int
      public let contextLimit: Int
      public let remainingPercent: Int
    }

    public struct DailySection: Encodable, Sendable {
      public let sessions: Int
      public let prompts: Int
      public let steps: Int
      public let inputTokens: Int
      public let outputTokens: Int
      public let reasoningTokens: Int
      public let cacheReadTokens: Int
      public let cacheWriteTokens: Int
      public let totalTokens: Int
      public let costUSD: Double
    }

    public struct MonthlySection: Encodable, Sendable {
      public let month: String
      public let sessions: Int
      public let prompts: Int
      public let steps: Int
      public let totalTokens: Int
      public let costUSD: Double
    }

    public struct ModelEntry: Encodable, Sendable {
      public let provider: String
      public let model: String
      public let steps: Int
      public let totalTokens: Int
      public let costUSD: Double
    }

    public struct ActivityEntry: Encodable, Sendable {
      public let date: String
      public let steps: Int
    }

    public struct ProviderEntry: Encodable, Sendable {
      public let id: String
      public let name: String
      public let status: String
      public let online: Bool
      public let metric: String
      public let remainingPercent: Int?
      public let resetText: String?
    }

    public struct QuotaMeterEntry: Encodable, Sendable {
      public let id: String
      public let label: String
      public let remainingPercent: Int
      public let usedPercent: Int
      public let remainingText: String
      public let resetText: String
      public let resetsAt: String?
    }

    public struct ToolEntry: Encodable, Sendable {
      public let id: String
      public let name: String
      public let status: String
      public let online: Bool
      public let detail: String
      public let remainingPercent: Int?
    }

    public let exportedAt: String
    public let version: String
    public let context: ContextSection
    public let dailyUsage: DailySection?
    public let monthlyUsage: MonthlySection?
    public let dailyModels: [ModelEntry]
    public let weeklyActivity: [ActivityEntry]
    public let providers: [ProviderEntry]
    public let quotaMeters: [QuotaMeterEntry]
    public let externalTools: [ToolEntry]
  }

  public static func defaultFilename(format: String, now: Date = Date(), timeZone: TimeZone = .current) -> String {
    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.timeZone = timeZone
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd"
    return "ocquota-usage-\(formatter.string(from: now)).\(format)"
  }

  public static func makeCSV(from snapshot: UsageSnapshot, now: Date = Date(), timeZone: TimeZone = .current) -> String {
    let iso = ISO8601DateFormatter()
    iso.timeZone = timeZone
    let exportedAt = iso.string(from: now)

    var lines: [String] = []
    lines.append("section,date_or_id,name,provider,steps,tokens,cost_usd,detail")

    // 1. Current context row
    lines.append(
      csvRow([
        "context",
        exportedAt,
        snapshot.modelName,
        snapshot.providerName,
        "0",
        "\(snapshot.used)",
        "0.0000",
        "remaining=\(snapshot.remaining)/\(snapshot.limit) (\(snapshot.remainingPercent)%)",
      ])
    )

    // 2. Daily summary
    if let daily = snapshot.dailyUsage {
      lines.append(
        csvRow([
          "daily_summary",
          exportedAt,
          "Today",
          "opencode",
          "\(daily.steps)",
          "\(daily.tokens.totalTokens)",
          String(format: "%.4f", daily.cost),
          "sessions=\(daily.sessions); prompts=\(daily.prompts); in=\(daily.tokens.input); out=\(daily.tokens.output); cache=\(daily.tokens.cache.read + daily.tokens.cache.write)",
        ])
      )

      for row in daily.models {
        lines.append(
          csvRow([
            "daily_model",
            exportedAt,
            row.modelID,
            row.providerID,
            "\(row.steps)",
            "\(row.totalTokens)",
            String(format: "%.4f", row.cost),
            "",
          ])
        )
      }

      for pt in daily.weeklyActivity {
        lines.append(
          csvRow([
            "weekly_activity",
            pt.date,
            pt.shortLabel,
            "opencode",
            "\(pt.steps)",
            "0",
            "0.0000",
            pt.isToday ? "today" : "",
          ])
        )
      }
    }

    // 3. Monthly summary
    if let monthly = snapshot.monthlyUsage {
      lines.append(
        csvRow([
          "monthly_summary",
          monthly.monthKey,
          "Month Total",
          "opencode",
          "\(monthly.steps)",
          "\(monthly.tokens.totalTokens)",
          String(format: "%.4f", monthly.cost),
          "sessions=\(monthly.sessions); prompts=\(monthly.prompts)",
        ])
      )
    }

    // 4. Providers
    for provider in snapshot.providers {
      lines.append(
        csvRow([
          "provider",
          provider.id,
          provider.name,
          provider.isOnline ? "online" : "offline",
          "0",
          "0",
          "0.0000",
          "\(provider.statusBadge): \(provider.primaryMetric)",
        ])
      )
    }

    // 5. Quota meters
    for meter in snapshot.quotaMeters {
      lines.append(
        csvRow([
          "quota_meter",
          meter.id,
          meter.label,
          "",
          "0",
          "0",
          "0.0000",
          "used=\(meter.usedPercent)% remaining=\(meter.remainingPercent)% \(meter.remainingText) · \(meter.resetText)",
        ])
      )
    }

    // 6. External tools
    for tool in snapshot.externalTools {
      lines.append(
        csvRow([
          "tool",
          tool.id,
          tool.name,
          tool.isRunning ? "running" : "installed",
          "0",
          "0",
          "0.0000",
          tool.remainingPercent.map { "remaining=\($0)% \(tool.detail)" } ?? tool.detail,
        ])
      )
    }

    return lines.joined(separator: "\n") + "\n"
  }

  public static func makeJSON(from snapshot: UsageSnapshot, now: Date = Date(), timeZone: TimeZone = .current, appVersion: String = "unknown") -> String {
    let iso = ISO8601DateFormatter()
    iso.timeZone = timeZone

    let dailySection: ExportReportPayload.DailySection? = snapshot.dailyUsage.map { d in
      ExportReportPayload.DailySection(
        sessions: d.sessions,
        prompts: d.prompts,
        steps: d.steps,
        inputTokens: d.tokens.input,
        outputTokens: d.tokens.output,
        reasoningTokens: d.tokens.reasoning,
        cacheReadTokens: d.tokens.cache.read,
        cacheWriteTokens: d.tokens.cache.write,
        totalTokens: d.tokens.totalTokens,
        costUSD: d.cost
      )
    }

    let monthlySection: ExportReportPayload.MonthlySection? = snapshot.monthlyUsage.map { m in
      ExportReportPayload.MonthlySection(
        month: m.monthKey,
        sessions: m.sessions,
        prompts: m.prompts,
        steps: m.steps,
        totalTokens: m.tokens.totalTokens,
        costUSD: m.cost
      )
    }

    let payload = ExportReportPayload(
      exportedAt: iso.string(from: now),
      version: appVersion,
      context: ExportReportPayload.ContextSection(
        sessionName: snapshot.sessionName,
        modelName: snapshot.modelName,
        providerName: snapshot.providerName,
        usedTokens: snapshot.used,
        remainingTokens: snapshot.remaining,
        contextLimit: snapshot.limit,
        remainingPercent: snapshot.remainingPercent
      ),
      dailyUsage: dailySection,
      monthlyUsage: monthlySection,
      dailyModels: (snapshot.dailyUsage?.models ?? []).map {
        ExportReportPayload.ModelEntry(
          provider: $0.providerID,
          model: $0.modelID,
          steps: $0.steps,
          totalTokens: $0.totalTokens,
          costUSD: $0.cost
        )
      },
      weeklyActivity: (snapshot.dailyUsage?.weeklyActivity ?? []).map {
        ExportReportPayload.ActivityEntry(date: $0.date, steps: $0.steps)
      },
      providers: snapshot.providers.map {
        ExportReportPayload.ProviderEntry(
          id: $0.id,
          name: $0.name,
          status: $0.statusBadge,
          online: $0.isOnline,
          metric: $0.primaryMetric,
          remainingPercent: $0.progressRemainingPercent,
          resetText: $0.resetText
        )
      },
      quotaMeters: snapshot.quotaMeters.map {
        ExportReportPayload.QuotaMeterEntry(
          id: $0.id,
          label: $0.label,
          remainingPercent: $0.remainingPercent,
          usedPercent: $0.usedPercent,
          remainingText: $0.remainingText,
          resetText: $0.resetText,
          resetsAt: $0.resetsAt.map { iso.string(from: $0) }
        )
      },
      externalTools: snapshot.externalTools.map {
        ExportReportPayload.ToolEntry(
          id: $0.id,
          name: $0.name,
          status: $0.statusBadge,
          online: $0.isRunning,
          detail: $0.detail,
          remainingPercent: $0.remainingPercent
        )
      }
    )

    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    guard let data = try? encoder.encode(payload),
          let str = String(data: data, encoding: .utf8)
    else { return "{}\n" }
    return str + "\n"
  }

  private static func csvRow(_ columns: [String]) -> String {
    columns.map { col in
      if col.contains(",") || col.contains("\"") || col.contains("\n") {
        return "\"\(col.replacingOccurrences(of: "\"", with: "\"\""))\""
      }
      return col
    }.joined(separator: ",")
  }
}

// MARK: - GitHub Release Update Checker

public struct ReleaseUpdateInfo: Equatable, Sendable {
  public let currentVersion: String
  public let latestVersion: String
  public let isUpdateAvailable: Bool
  public let releaseURL: String
  public let releaseNotes: String?

  public init(
    currentVersion: String,
    latestVersion: String,
    isUpdateAvailable: Bool,
    releaseURL: String,
    releaseNotes: String? = nil
  ) {
    self.currentVersion = currentVersion
    self.latestVersion = latestVersion
    self.isUpdateAvailable = isUpdateAvailable
    self.releaseURL = releaseURL
    self.releaseNotes = releaseNotes
  }
}

public enum UpdateChecker {
  private struct GitHubRelease: Decodable {
    let tagName: String
    let htmlUrl: String?
    let body: String?

    enum CodingKeys: String, CodingKey {
      case tagName = "tag_name"
      case htmlUrl = "html_url"
      case body
    }
  }

  private struct GitHubTag: Decodable {
    let name: String
  }

  public static func normalizeVersion(_ raw: String) -> String {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.hasPrefix("v") || trimmed.hasPrefix("V") ? String(trimmed.dropFirst()) : trimmed
  }

  /// Returns true if `candidate` is strictly newer than `current` using semantic version components.
  public static func isNewer(_ candidate: String, than current: String) -> Bool {
    let a = parseComponents(normalizeVersion(candidate))
    let b = parseComponents(normalizeVersion(current))
    let maxLen = max(a.count, b.count)
    for idx in 0..<maxLen {
      let av = idx < a.count ? a[idx] : 0
      let bv = idx < b.count ? b[idx] : 0
      if av != bv { return av > bv }
    }
    return false
  }

  private static func parseComponents(_ version: String) -> [Int] {
    let main = version.split(separator: "-", maxSplits: 1).first.map(String.init) ?? version
    return main.split(separator: ".").map { Int($0) ?? 0 }
  }

  public static func checkLatest(
    repo: String = "Dompsk/OCQuota",
    currentVersion: String,
    http: HTTPClient = HTTPClient()
  ) -> ReleaseUpdateInfo? {
    let headers = [
      "Accept": "application/vnd.github+json",
      "User-Agent": "OCQuota/\(currentVersion)",
    ]

    if let release = try? http.get(
      "https://api.github.com/repos/\(repo)/releases/latest",
      headers: headers,
      timeout: 4.0,
      as: GitHubRelease.self
    ) {
      let latest = normalizeVersion(release.tagName)
      let url = release.htmlUrl ?? "https://github.com/\(repo)/releases/tag/\(release.tagName)"
      return ReleaseUpdateInfo(
        currentVersion: normalizeVersion(currentVersion),
        latestVersion: latest,
        isUpdateAvailable: isNewer(latest, than: currentVersion),
        releaseURL: url,
        releaseNotes: release.body
      )
    }

    if let tags = try? http.get(
      "https://api.github.com/repos/\(repo)/tags?per_page=5",
      headers: headers,
      timeout: 4.0,
      as: [GitHubTag].self
    ), let newest = tags.first {
      let latest = normalizeVersion(newest.name)
      return ReleaseUpdateInfo(
        currentVersion: normalizeVersion(currentVersion),
        latestVersion: latest,
        isUpdateAvailable: isNewer(latest, than: currentVersion),
        releaseURL: "https://github.com/\(repo)/releases/tag/\(newest.name)"
      )
    }

    return nil
  }
}
