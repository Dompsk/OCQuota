import Foundation

/// One day of rolled-up usage, persisted locally so charts can span 30 days
/// even though the OpenCode stats API only returns aggregates per range.
public struct UsageHistoryEntry: Codable, Equatable, Sendable {
  public let date: String // yyyy-MM-dd in the local time zone used when recorded
  public var tokens: Int
  public var steps: Int
  public var costUSD: Double

  public init(date: String, tokens: Int, steps: Int, costUSD: Double) {
    self.date = date
    self.tokens = tokens
    self.steps = steps
    self.costUSD = costUSD
  }
}

public struct HistoryChartPoint: Equatable, Identifiable, Sendable {
  public let id: String
  public let date: String
  public let shortLabel: String
  public let tokens: Int
  public let steps: Int
  public let costUSD: Double
  public let isToday: Bool

  public init(date: String, shortLabel: String, tokens: Int, steps: Int, costUSD: Double, isToday: Bool) {
    self.id = date
    self.date = date
    self.shortLabel = shortLabel
    self.tokens = tokens
    self.steps = steps
    self.costUSD = costUSD
    self.isToday = isToday
  }
}

/// JSON-file-backed daily usage history. Corrupt or missing files simply
/// start empty. Entries older than 90 days before the newest entry are pruned.
public final class UsageHistoryStore: @unchecked Sendable {
  private let lock = NSLock()
  private let fileURL: URL
  private var entriesByDate: [String: UsageHistoryEntry] = [:]

  public init(fileURL: URL) {
    self.fileURL = fileURL
    load()
  }

  public convenience init() {
    let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
      ?? FileManager.default.temporaryDirectory
    let dir = support.appendingPathComponent("OCQuota", isDirectory: true)
    self.init(fileURL: dir.appendingPathComponent("usage-history.json"))
  }

  public static func dayKey(for date: Date, timeZone: TimeZone = .current) -> String {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = timeZone
    let formatter = DateFormatter()
    formatter.calendar = cal
    formatter.timeZone = timeZone
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter.string(from: date)
  }

  /// Records (or updates) one day. Within-day stats are cumulative, so the
  /// maximum observed value for the day wins.
  public func record(date: String, tokens: Int, steps: Int, costUSD: Double) {
    record(UsageHistoryEntry(date: date, tokens: tokens, steps: steps, costUSD: costUSD), merge: true)
  }

  /// Inserts an entry only when that day has no data yet (used to seed from
  /// the 7-day activity series without overwriting real daily rollups).
  public func recordIfAbsent(_ entry: UsageHistoryEntry) {
    record(entry, merge: false)
  }

  private func record(_ entry: UsageHistoryEntry, merge: Bool) {
    lock.lock()
    defer { lock.unlock() }
    if let existing = entriesByDate[entry.date] {
      guard merge else { return }
      let merged = UsageHistoryEntry(
        date: entry.date,
        tokens: max(existing.tokens, entry.tokens),
        steps: max(existing.steps, entry.steps),
        costUSD: max(existing.costUSD, entry.costUSD)
      )
      guard merged != existing else { return }
      entriesByDate[entry.date] = merged
    } else {
      entriesByDate[entry.date] = entry
    }
    pruneLocked()
    saveLocked()
  }

  public func entries() -> [UsageHistoryEntry] {
    lock.lock()
    defer { lock.unlock() }
    return entriesByDate.values.sorted { $0.date < $1.date }
  }

  /// Contiguous chart points for the last `days` days ending today, zero-padded.
  public func chartPoints(
    days: Int = 30,
    now: Date = Date(),
    timeZone: TimeZone = .current,
    language: DisplayLanguage = .th
  ) -> [HistoryChartPoint] {
    let all = entries()
    let byDate = Dictionary(uniqueKeysWithValues: all.map { ($0.date, $0) })
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = timeZone
    let startOfToday = cal.startOfDay(for: now)
    let weekdayLabels = language == .th
      ? ["อา", "จ", "อ", "พ", "พฤ", "ศ", "ส"]
      : ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    let dayFormatter = DateFormatter()
    dayFormatter.calendar = cal
    dayFormatter.timeZone = timeZone
    dayFormatter.locale = Locale(identifier: "en_US_POSIX")
    dayFormatter.dateFormat = "d"

    return (0..<max(1, days)).compactMap { idx in
      let offset = idx - (max(1, days) - 1)
      guard let day = cal.date(byAdding: .day, value: offset, to: startOfToday) else { return nil }
      let key = Self.dayKey(for: day, timeZone: timeZone)
      let entry = byDate[key]
      let weekdayIdx = max(1, min(7, cal.component(.weekday, from: day))) - 1
      let label = language == .th ? weekdayLabels[weekdayIdx] : "\(weekdayLabels[weekdayIdx]) \(dayFormatter.string(from: day))"
      return HistoryChartPoint(
        date: key,
        shortLabel: label,
        tokens: entry?.tokens ?? 0,
        steps: entry?.steps ?? 0,
        costUSD: entry?.costUSD ?? 0,
        isToday: offset == 0
      )
    }
  }

  // MARK: - Persistence

  private func load() {
    guard let data = try? Data(contentsOf: fileURL),
          let decoded = try? JSONDecoder().decode([UsageHistoryEntry].self, from: data)
    else { return }
    for entry in decoded {
      entriesByDate[entry.date] = entry
    }
    pruneLocked()
  }

  private func saveLocked() {
    let sorted = entriesByDate.values.sorted { $0.date < $1.date }
    guard let data = try? JSONEncoder().encode(sorted) else { return }
    try? FileManager.default.createDirectory(
      at: fileURL.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    try? data.write(to: fileURL, options: [.atomic])
  }

  /// Drops entries more than 90 days before the newest entry (yyyy-MM-dd
    /// strings sort lexicographically in chronological order).
  private func pruneLocked() {
    guard let newest = entriesByDate.keys.max() else { return }
    let cutoff = Self.dateString(newest, addingDays: -90) ?? newest
    entriesByDate = entriesByDate.filter { $0.key >= cutoff }
  }

  private static func dateString(_ dayKey: String, addingDays days: Int) -> String? {
    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd"
    guard let date = formatter.date(from: dayKey),
          let shifted = Calendar(identifier: .gregorian).date(byAdding: .day, value: days, to: date)
    else { return nil }
    return formatter.string(from: shifted)
  }
}
