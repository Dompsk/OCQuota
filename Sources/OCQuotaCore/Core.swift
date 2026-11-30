import Foundation

public struct CacheUsage: Decodable, Equatable, Sendable {
  public let read: Int
  public let write: Int

  public init(read: Int, write: Int) {
    self.read = read
    self.write = write
  }
}

public struct TokenUsage: Decodable, Equatable, Sendable {
  public let input: Int
  public let output: Int
  public let reasoning: Int
  public let cache: CacheUsage

  public init(input: Int, output: Int, reasoning: Int, cache: CacheUsage) {
    self.input = input
    self.output = output
    self.reasoning = reasoning
    self.cache = cache
  }

  public var promptTokens: Int {
    input + cache.read + cache.write
  }

  public var totalTokens: Int {
    input + output + reasoning + cache.read + cache.write
  }
}

public struct ContextMessage: Decodable, Sendable {
  public let type: String
  public let tokens: TokenUsage?
}

public struct ContextResponse: Decodable, Sendable {
  public let data: [ContextMessage]
}

public struct ModelLimit: Decodable, Sendable {
  public let context: Int
  public let input: Int?
  public let output: Int?

  public init(context: Int, input: Int? = nil, output: Int? = nil) {
    self.context = context
    self.input = input
    self.output = output
  }
}

public struct ModelInfo: Decodable, Sendable {
  public let id: String
  public let name: String?
  public let providerID: String?
  public let limit: ModelLimit?
}

public struct ModelsResponse: Decodable, Sendable {
  public let data: [ModelInfo]
}

public enum UsageLevel: Equatable, Sendable {
  case normal
  case warning
  case critical
}

public enum ContextMath {
  public static func used(tokens: TokenUsage) -> Int {
    tokens.promptTokens
  }

  public static func remaining(contextLimit: Int, tokens: TokenUsage) -> Int {
    max(0, contextLimit - used(tokens: tokens))
  }

  public static func remainingPercent(remaining: Int, limit: Int) -> Int {
    guard limit > 0 else { return 0 }
    let ratio = Double(max(0, min(remaining, limit))) / Double(limit)
    return Int((ratio * 100.0).rounded())
  }

  public static func cacheHitPercent(tokens: TokenUsage) -> Int? {
    let prompt = tokens.promptTokens
    guard prompt > 0 else { return nil }
    let ratio = Double(tokens.cache.read) / Double(prompt)
    return max(0, min(100, Int((ratio * 100.0).rounded())))
  }

  public static func menuTitle(_ remaining: Int) -> String {
    compactCount(remaining)
  }

  public static func compactCount(_ value: Int) -> String {
    let absVal = abs(value)
    let sign = value < 0 ? "-" : ""
    if absVal >= 1_000_000 {
      let millions = Double(absVal) / 1_000_000.0
      return "\(sign)\(String(format: "%.1fM", millions))"
    }
    if absVal >= 1_000 {
      return "\(sign)\(absVal / 1_000)k"
    }
    return "\(value)"
  }

  public static func grouped(_ value: Int) -> String {
    let digits = String(abs(value))
    var result = ""
    for (index, character) in digits.enumerated() {
      if index > 0 && (digits.count - index) % 3 == 0 { result += "," }
      result.append(character)
    }
    return value < 0 ? "-" + result : result
  }

  public static func level(remaining: Int, limit: Int) -> UsageLevel {
    guard limit > 0 else { return .critical }
    let ratio = Double(remaining) / Double(limit)
    if ratio > 0.3 { return .normal }
    if ratio >= 0.1 { return .warning }
    return .critical
  }

  public static func lastAssistantTokens(in response: ContextResponse) -> TokenUsage? {
    response.data.last { $0.type == "assistant" && $0.tokens != nil }?.tokens
  }

  public static func contextLimit(
    in response: ModelsResponse,
    modelID: String,
    providerID: String? = nil
  ) -> Int? {
    if let providerID, !providerID.isEmpty,
       let exact = response.data.first(where: { $0.id == modelID && $0.providerID == providerID })?.limit?.context
    {
      return exact
    }
    return response.data.first { $0.id == modelID }?.limit?.context
  }

  public static func modelDisplayName(
    in response: ModelsResponse?,
    modelID: String,
    providerID: String? = nil
  ) -> String {
    guard let response else { return modelID }
    if let providerID, !providerID.isEmpty,
       let exact = response.data.first(where: { $0.id == modelID && $0.providerID == providerID })?.name,
       !exact.isEmpty
    {
      return exact
    }
    if let match = response.data.first(where: { $0.id == modelID })?.name, !match.isEmpty {
      return match
    }
    return modelID
  }

  public static func nextLocalMidnight(from now: Date, calendar: Calendar = .current) -> Date {
    let startOfToday = calendar.startOfDay(for: now)
    return calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? startOfToday.addingTimeInterval(86_400)
  }

  public static func nextUTCMidnight(from now: Date) -> Date {
    var utcCalendar = Calendar(identifier: .gregorian)
    utcCalendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let startOfUTCDay = utcCalendar.startOfDay(for: now)
    return utcCalendar.date(byAdding: .day, value: 1, to: startOfUTCDay) ?? startOfUTCDay.addingTimeInterval(86_400)
  }

  public static func formatResetCountdown(
    until resetDate: Date,
    now: Date,
    timeZone: TimeZone = .current
  ) -> String {
    let seconds = Int(resetDate.timeIntervalSince(now))
    let formatter = DateFormatter()
    formatter.timeZone = timeZone
    formatter.locale = Locale(identifier: "th_TH")
    formatter.calendar = Calendar(identifier: .gregorian)

    if seconds <= 0 {
      return "รีเซ็ตแล้ว"
    }

    let days = seconds / 86_400
    let hours = (seconds % 86_400) / 3_600
    let minutes = (seconds % 3_600) / 60

    let durationText: String
    if days > 0 {
      durationText = hours > 0 ? "อีก \(days) วัน \(hours) ชม." : "อีก \(days) วัน"
      formatter.dateFormat = "d MMM HH:mm"
    } else if hours > 0 {
      durationText = minutes > 0 ? "อีก \(hours) ชม. \(minutes) นาที" : "อีก \(hours) ชม."
      formatter.dateFormat = "HH:mm"
    } else {
      let mins = max(1, minutes)
      durationText = "อีก \(mins) นาที"
      formatter.dateFormat = "HH:mm"
    }

    return "\(durationText) (\(formatter.string(from: resetDate)))"
  }
}
