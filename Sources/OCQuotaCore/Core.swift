import Foundation

/// Language used for user-facing strings produced by the core module.
public enum DisplayLanguage: String, Sendable {
  case th
  case en
}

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

/// Modality/tool capabilities reported by OpenCode's `/api/model`
/// (verified shape: `{"tools":true,"input":["text","image"],"output":["text"]}`).
public struct ModelCapabilities: Decodable, Sendable {
  public let tools: Bool?
  public let input: [String]?
  public let output: [String]?
}

public struct ModelVariant: Decodable, Sendable {
  public let id: String
}

public struct ModelInfo: Decodable, Sendable {
  public let id: String
  public let name: String?
  public let providerID: String?
  public let limit: ModelLimit?
  public let capabilities: ModelCapabilities?
  public let variants: [ModelVariant]?

  public var variantIDs: [String] {
    variants?.map(\.id) ?? []
  }
}

/// What a model can actually do, derived from the live `/api/model` payload.
public struct ModelCapabilityProfile: Equatable, Sendable {
  public let inputModalities: [String]
  public let outputModalities: [String]
  public let supportsTools: Bool
  public let reasoningVariantIDs: [String]
  public let contextLimit: Int?

  public init(
    inputModalities: [String] = [],
    outputModalities: [String] = [],
    supportsTools: Bool = false,
    reasoningVariantIDs: [String] = [],
    contextLimit: Int? = nil
  ) {
    self.inputModalities = inputModalities
    self.outputModalities = outputModalities
    self.supportsTools = supportsTools
    self.reasoningVariantIDs = reasoningVariantIDs
    self.contextLimit = contextLimit
  }

  public var supportsImageInput: Bool { inputModalities.contains("image") }
  public var supportsPDFInput: Bool { inputModalities.contains("pdf") }
  public var supportsAudioInput: Bool { inputModalities.contains("audio") }
  public var supportsVideoInput: Bool { inputModalities.contains("video") }
  public var supportsImageOutput: Bool { outputModalities.contains("image") }
  public var supportsReasoning: Bool { !reasoningVariantIDs.isEmpty }

  /// Short "good for" tags derived from the capability flags, in priority order.
  public func suitableForTags(language: DisplayLanguage = .th) -> [String] {
    var tags: [String] = []
    if supportsImageInput {
      tags.append(language == .th ? "งานที่มีภาพหรือ screenshot" : "Image/screenshot tasks")
    }
    if supportsVideoInput {
      tags.append(language == .th ? "วิเคราะห์วิดีโอ" : "Video analysis")
    }
    if supportsPDFInput {
      tags.append(language == .th ? "อ่านเอกสาร PDF" : "Reading PDF documents")
    }
    if supportsAudioInput {
      tags.append(language == .th ? "งานเสียง" : "Audio tasks")
    }
    if supportsReasoning {
      tags.append(language == .th ? "งานที่ต้องคิดหลายขั้น" : "Multi-step reasoning")
    }
    if supportsTools {
      tags.append(language == .th ? "งาน agent ใช้เครื่องมือ" : "Agentic tool use")
    }
    if (contextLimit ?? 0) >= 1_000_000 {
      tags.append(language == .th ? "เอกสาร/โค้ดขนาดใหญ่ (1M+)" : "Large codebases/docs (1M+)")
    }
    if supportsImageOutput {
      tags.append(language == .th ? "สร้างภาพ" : "Image generation")
    }
    return tags
  }
}

public struct ModelsResponse: Decodable, Sendable {
  public let data: [ModelInfo]
}

public enum UsageLevel: Equatable, Sendable {
  case normal
  case warning
  case critical
}

public struct ContextBurnRate: Equatable, Sendable {
  public let avgTokensPerTurn: Int
  public let estimatedTurnsRemaining: Int
  public let sampleCount: Int

  public init(avgTokensPerTurn: Int, estimatedTurnsRemaining: Int, sampleCount: Int) {
    self.avgTokensPerTurn = avgTokensPerTurn
    self.estimatedTurnsRemaining = estimatedTurnsRemaining
    self.sampleCount = sampleCount
  }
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

  /// Estimates how many assistant turns remain before the context window fills up,
  /// based on prompt growth across assistant turns since the last compaction.
  public static func burnRate(in response: ContextResponse, remaining: Int) -> ContextBurnRate? {
    let promptHistory: [Int] = response.data.compactMap { msg in
      guard msg.type == "assistant", let tok = msg.tokens else { return nil }
      let u = used(tokens: tok)
      return u > 0 ? u : nil
    }
    guard !promptHistory.isEmpty else { return nil }

    // Keep only the segment after the most recent compaction drop (when prompt size shrinks significantly)
    var segment: [Int] = []
    for val in promptHistory {
      if let prev = segment.last, val < Int(Double(prev) * 0.75) {
        segment = [val]
      } else {
        segment.append(val)
      }
    }

    let safeRemaining = max(0, remaining)
    if segment.count >= 2 {
      let recent = Array(segment.suffix(7))
      var deltas: [Int] = []
      for idx in 1..<recent.count {
        let delta = recent[idx] - recent[idx - 1]
        if delta > 0 {
          deltas.append(delta)
        }
      }
      let avgDelta: Int
      if !deltas.isEmpty {
        avgDelta = max(1, deltas.reduce(0, +) / deltas.count)
      } else {
        let span = max(1, recent.last! - recent.first!)
        avgDelta = max(1, span / max(1, recent.count - 1))
      }
      let turnsLeft = max(0, safeRemaining / avgDelta)
      return ContextBurnRate(
        avgTokensPerTurn: avgDelta,
        estimatedTurnsRemaining: turnsLeft,
        sampleCount: deltas.isEmpty ? 1 : deltas.count
      )
    }

    // Single turn so far: use first turn prompt size as rough baseline if meaningful
    if let only = segment.first, only >= 1_000 {
      let turnsLeft = max(0, safeRemaining / only)
      return ContextBurnRate(
        avgTokensPerTurn: only,
        estimatedTurnsRemaining: turnsLeft,
        sampleCount: 1
      )
    }
    return nil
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

  /// Capability profile for one model: exact provider+id match first,
  /// then falls back to id alone (same model is often listed by several providers).
  public static func modelProfile(
    in response: ModelsResponse?,
    modelID: String,
    providerID: String? = nil
  ) -> ModelCapabilityProfile? {
    guard let response else { return nil }
    let match: ModelInfo?
    if let providerID, !providerID.isEmpty,
       let exact = response.data.first(where: { $0.id == modelID && $0.providerID == providerID }) {
      match = exact
    } else {
      match = response.data.first(where: { $0.id == modelID })
    }
    guard let match else { return nil }
    return profile(for: match)
  }

  public static func profile(for model: ModelInfo) -> ModelCapabilityProfile {
    ModelCapabilityProfile(
      inputModalities: model.capabilities?.input ?? [],
      outputModalities: model.capabilities?.output ?? [],
      supportsTools: model.capabilities?.tools ?? false,
      reasoningVariantIDs: model.variantIDs,
      contextLimit: model.limit?.context
    )
  }

  /// Profiles keyed by `"providerID/id"` plus bare `id` (first listing wins
  /// for the bare key) so guide items can resolve either form.
  public static func profilesByKey(in response: ModelsResponse?) -> [String: ModelCapabilityProfile] {
    guard let response else { return [:] }
    var result: [String: ModelCapabilityProfile] = [:]
    for model in response.data {
      let profile = profile(for: model)
      let provider = model.providerID ?? ""
      if !provider.isEmpty {
        result["\(provider)/\(model.id)"] = profile
      }
      if result[model.id] == nil {
        result[model.id] = profile
      }
    }
    return result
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
    timeZone: TimeZone = .current,
    language: DisplayLanguage = .th
  ) -> String {
    let seconds = Int(resetDate.timeIntervalSince(now))
    let formatter = DateFormatter()
    formatter.timeZone = timeZone
    formatter.locale = Locale(identifier: language == .th ? "th_TH" : "en_US")
    formatter.calendar = Calendar(identifier: .gregorian)

    if seconds <= 0 {
      return language == .th ? "รีเซ็ตแล้ว" : "Reset"
    }

    let days = seconds / 86_400
    let hours = (seconds % 86_400) / 3_600
    let minutes = (seconds % 3_600) / 60

    let durationText: String
    if days > 0 {
      if language == .th {
        durationText = hours > 0 ? "อีก \(days) วัน \(hours) ชม." : "อีก \(days) วัน"
      } else {
        durationText = hours > 0 ? "in \(days)d \(hours)h" : "in \(days)d"
      }
      formatter.dateFormat = "d MMM HH:mm"
    } else if hours > 0 {
      if language == .th {
        durationText = minutes > 0 ? "อีก \(hours) ชม. \(minutes) นาที" : "อีก \(hours) ชม."
      } else {
        durationText = minutes > 0 ? "in \(hours)h \(minutes)m" : "in \(hours)h"
      }
      formatter.dateFormat = "HH:mm"
    } else {
      let mins = max(1, minutes)
      if language == .th {
        durationText = "อีก \(mins) นาที"
      } else {
        durationText = "in \(mins)m"
      }
      formatter.dateFormat = "HH:mm"
    }

    return "\(durationText) (\(formatter.string(from: resetDate)))"
  }
}
