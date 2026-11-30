import Darwin
import Foundation
import OCQuotaCore

if CommandLine.arguments.contains("--live") {
  let snapshot = UsageLoader().load()
  print("title=\(snapshot.title)")
  print("status=\(snapshot.sessionStatus.label)")
  print("detail=\(snapshot.detail)")
  print("session=\(snapshot.sessionName) (available=\(snapshot.availableSessions.count))")
  print("model=\(snapshot.modelName) (\(snapshot.providerName))")
  if let daily = snapshot.dailyUsage {
    print("daily=\(daily.tokens.totalTokens) tokens (\(daily.prompts) prompts, \(daily.steps) steps) | reset=\(daily.resetText)")
    for row in daily.models {
      print("  model[\(row.modelID)]=\(row.totalTokens) tokens (\(row.steps) steps)")
    }
  }
  print("providers=\(snapshot.providers.count)")
  for p in snapshot.providers {
    print("  [\(p.name)] \(p.statusBadge) | \(p.primaryMetric) | reset=\(p.resetText ?? "-")")
  }
  print("tools=\(snapshot.externalTools.count)")
  for t in snapshot.externalTools {
    print("  [\(t.name)] \(t.statusBadge) | \(t.detail)")
  }
  if let err = snapshot.errorMessage {
    print("error=\(err)")
  }
  exit(0)
}

nonisolated(unsafe) var failures: [String] = []

func expect<T: Equatable>(_ name: String, _ actual: T, _ expected: T) {
  if actual == expected {
    print("PASS \(name)")
  } else {
    let message = "\(name): expected \(expected), got \(actual)"
    failures.append(message)
    print("FAIL \(message)")
  }
}

func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
  try JSONDecoder().decode(type, from: Data(json.utf8))
}

let bkk = TimeZone(identifier: "Asia/Bangkok")!
let fixedNow = Date(timeIntervalSince1970: 1_795_764_600) // 2026-11-27 14:30:00 +07:00

let tokens = TokenUsage(
  input: 855,
  output: 147,
  reasoning: 47,
  cache: CacheUsage(read: 52_736, write: 0)
)
expect("used sums prompt tokens", ContextMath.used(tokens: tokens), 53_591)
expect("remaining subtracts prompt tokens", ContextMath.remaining(contextLimit: 200_000, tokens: tokens), 146_409)
expect("remainingPercent rounds properly", ContextMath.remainingPercent(remaining: 146_409, limit: 200_000), 73)
expect("cacheHitPercent calculates cache read ratio", ContextMath.cacheHitPercent(tokens: tokens), 98)
expect("compactCount formats millions", ContextMath.compactCount(4_884_646), "4.9M")

let weeklySample = SnapshotBuilder.makeWeeklyActivityPoints(
  entries: [
    SessionStatsActivityEntry(date: "2026-11-27", steps: 95),
    SessionStatsActivityEntry(date: "2026-11-25", steps: 12),
  ],
  now: fixedNow,
  timeZone: bkk
)
expect("weeklyActivity always produces 7 days", weeklySample.count, 7)
expect("weeklyActivity last day is today with 95 steps", weeklySample.last?.steps, 95)
expect("weeklyActivity marks last day isToday", weeklySample.last?.isToday, true)
expect("weeklyActivity pads missing day with 0", weeklySample[5].steps, 0)
expect(
  "reset countdown formats hours and minutes",
  ContextMath.formatResetCountdown(until: fixedNow.addingTimeInterval(2 * 3600 + 15 * 60), now: fixedNow, timeZone: bkk),
  "อีก 2 ชม. 15 นาที (16:45)"
)
expect(
  "nextUTCMidnight formats 07:00 Bangkok time",
  ContextMath.formatResetCountdown(until: ContextMath.nextUTCMidnight(from: fixedNow), now: fixedNow, timeZone: bkk),
  "อีก 16 ชม. 30 นาที (07:00)"
)

let activeJSON = """
{ "data": { "ses_a": { "type": "running" } } }
"""
let emptyActiveJSON = """
{ "data": {} }
"""
let recentSessionsJSON = """
{
  "data": [
    {
      "id": "ses_1",
      "title": "เซสชันหลัก",
      "model": { "id": "big-pickle", "providerID": "opencode" },
      "tokens": { "input": 10000, "output": 2000, "reasoning": 500, "cache": { "read": 90000, "write": 0 } }
    },
    {
      "id": "ses_2",
      "title": "เซสชันรอง",
      "model": { "id": "hy4-flash-free", "providerID": "opencode" },
      "tokens": { "input": 3000, "output": 500, "reasoning": 0, "cache": { "read": 10000, "write": 0 } }
    }
  ]
}
"""
let modelsJSON = """
{
  "data": [
    { "id": "big-pickle", "limit": { "context": 200000 } },
    { "id": "hy4-flash-free", "limit": { "context": 1048576 } }
  ]
}
"""
let context1JSON = """
{ "data": [ { "type": "assistant", "tokens": { "input": 855, "output": 147, "reasoning": 47, "cache": { "read": 52736, "write": 0 } } } ] }
"""
let context2JSON = """
{ "data": [ { "type": "assistant", "tokens": { "input": 20000, "output": 500, "reasoning": 0, "cache": { "read": 80000, "write": 0 } } } ] }
"""
let dailyStatsJSON = """
{
  "data": {
    "sessions": 4,
    "prompts": 8,
    "steps": 96,
    "tokens": { "input": 220233, "output": 21832, "reasoning": 28996, "cache": { "read": 4813312, "write": 0 } },
    "cost": 0,
    "models": [
      {
        "model": { "id": "hy4-flash-free", "providerID": "opencode" },
        "steps": 2,
        "tokens": { "input": 21836, "output": 714, "reasoning": 309, "cache": { "read": 5888, "write": 0 } },
        "cost": 0
      },
      {
        "model": { "id": "big-pickle", "providerID": "opencode" },
        "steps": 94,
        "tokens": { "input": 198397, "output": 21118, "reasoning": 28687, "cache": { "read": 4807424, "write": 0 } },
        "cost": 0
      }
    ]
  }
}
"""
let credsJSON = """
{
  "data": [
    { "id": "c1", "integrationID": "openrouter", "label": "OpenRouter", "active": true, "value": { "type": "key", "key": "sk-or-test" } },
    { "id": "c2", "integrationID": "google", "label": "Google", "active": true, "value": { "type": "key", "key": "goog-test" } }
  ]
}
"""
let orKeyJSON = """
{
  "data": {
    "label": "sk-or-test",
    "limit": 50,
    "limit_remaining": 50,
    "usage": 0,
    "is_free_tier": true,
    "free_model_daily_requests": { "used": 10, "limit": 50, "remaining": 40 }
  }
}
"""
let orCreditsJSON = """
{ "data": { "total_credits": 0, "total_usage": 0 } }
"""
let ollamaTagsJSON = """
{ "models": [ { "name": "qwen2.5:7b-instruct-q4_K_M", "size": 4683087332, "details": { "context_length": 32768 } } ] }
"""
let ollamaPSJSON = """
{ "models": [] }
"""

// Test OpenRouter, Google, Ollama formatters
do {
  let keyData = try decode(OpenRouterKeyResponse.self, orKeyJSON).data
  let creditsData = try decode(OpenRouterCreditsResponse.self, orCreditsJSON).data
  let orCard = ProviderFormatter.openRouterCard(
    keyData: keyData,
    credits: creditsData,
    hasCredential: true,
    now: fixedNow,
    timeZone: bkk
  )
  expect("openrouter free tier remaining req", orCard.primaryMetric, "โควต้าโมเดลฟรีเหลือ 40 / 50 req/วัน (80%)")
  expect("openrouter free tier remaining percent", orCard.progressRemainingPercent, 80)
  expect("openrouter reset uses UTC midnight in local TZ", orCard.resetText, "รีเซ็ตรอบวัน (00:00 UTC): อีก 16 ชม. 30 นาที (07:00)")

  let paidCredits = OpenRouterCreditsData(totalCredits: 20, totalUsage: 5)
  let paidCard = ProviderFormatter.openRouterCard(
    keyData: keyData,
    credits: paidCredits,
    hasCredential: true,
    now: fixedNow,
    timeZone: bkk
  )
  expect("openrouter paid credits remaining", paidCard.primaryMetric, "เครดิตคงเหลือ $15.00 (75%)")
  expect("openrouter paid progress", paidCard.progressRemainingPercent, 75)

  let tags = try decode(OllamaTagsResponse.self, ollamaTagsJSON)
  let ps = try decode(OllamaPSResponse.self, ollamaPSJSON)
  let ollamaCard = ProviderFormatter.ollamaCard(tags: tags, ps: ps)
  expect("ollama online badge", ollamaCard.statusBadge, "พร้อมใช้ (1)")
  expect("ollama model & context", ollamaCard.primaryMetric, "qwen2.5:7b-instruct-q4_K_M · 32k ctx")
} catch {
  failures.append("provider formatter decoding threw: \(error)")
}

// Test UsageLoader with session switching, per-model breakdown, providers, and tools
let mockCLI = OpenCodeCLI { path in
  if path.hasPrefix("/api/experimental/session/stats") { return Data(dailyStatsJSON.utf8) }
  switch path {
  case "/api/session/active": return Data(emptyActiveJSON.utf8)
  case "/api/session?limit=10": return Data(recentSessionsJSON.utf8)
  case "/api/session/ses_1/context": return Data(context1JSON.utf8)
  case "/api/session/ses_2/context": return Data(context2JSON.utf8)
  case "/api/model": return Data(modelsJSON.utf8)
  case "/api/experimental/usage/limits": return Data(#"{"data":null}"#.utf8)
  case "/api/credential": return Data(credsJSON.utf8)
  case "/api/info": return Data(#"{"version":"2.4.2"}"#.utf8)
  default: throw UsageLoaderError.failed("unexpected CLI path \(path)")
  }
}

let mockHTTP = HTTPClient { request in
  switch request.url?.absoluteString {
  case "https://openrouter.ai/api/v1/key": return Data(orKeyJSON.utf8)
  case "https://openrouter.ai/api/v1/credits": return Data(orCreditsJSON.utf8)
  case "http://127.0.0.1:11434/api/tags": return Data(ollamaTagsJSON.utf8)
  case "http://127.0.0.1:11434/api/ps": return Data(ollamaPSJSON.utf8)
  default: throw UsageLoaderError.failed("unexpected URL \(request.url?.absoluteString ?? "")")
  }
}

let mockTools: UsageLoader.ToolScanner = { version in
  [ExternalToolDisplay(id: "gemini-cli", name: "Gemini CLI", statusBadge: "ล็อกอินแล้ว", isRunning: true, detail: "v\(version ?? "")")]
}

let loader = UsageLoader(
  cli: mockCLI,
  http: mockHTTP,
  toolScanner: mockTools,
  localModelReader: { LocalOpenCodeModelState() }
)

let defaultSnap = loader.load(selectedSessionID: nil, now: fixedNow, timeZone: bkk)
expect("default loads latest session", defaultSnap.sessionName, "เซสชันหลัก")
expect("availableSessions lists all recent sessions", defaultSnap.availableSessions.count, 2)
expect("daily models sorted by tokens desc", defaultSnap.dailyUsage?.models.first?.modelID, "big-pickle")
expect("providers returns 3 cards (OpenRouter, Google, Ollama)", defaultSnap.providers.count, 3)
expect("external tools populated", defaultSnap.externalTools.first?.name, "Gemini CLI")

let switchedSnap = loader.load(selectedSessionID: "ses_2", now: fixedNow, timeZone: bkk)
expect("switching session selects ses_2", switchedSnap.sessionName, "เซสชันรอง")
expect("switched session uses ses_2 model", switchedSnap.modelName, "hy4-flash-free")
expect("switched session remaining uses ses_2 context", switchedSnap.remaining, 948_576)
expect("switched session title updates", switchedSnap.title, "OC 948k · 90%")

// Test Desktop live draft model override (user switched model in Desktop UI without sending a new prompt)
let desktopOverrideLoader = UsageLoader(
  cli: mockCLI,
  http: mockHTTP,
  toolScanner: mockTools,
  localModelReader: {
    LocalOpenCodeModelState(
      desktopActiveSessionID: "ses_1",
      desktopSessionModels: ["ses_1": SessionModel(id: "hy4-flash-free", providerID: "opencode")],
      desktopUpdatedAt: fixedNow,
      cliRecentModel: SessionModel(id: "big-pickle", providerID: "opencode"),
      cliUpdatedAt: fixedNow.addingTimeInterval(-600)
    )
  }
)
let overrideSnap = desktopOverrideLoader.load(selectedSessionID: nil, now: fixedNow, timeZone: bkk)
expect("desktop draft model overrides session model immediately", overrideSnap.modelName, "hy4-flash-free")
expect("desktop draft model recalculates context limit to 1M", overrideSnap.limit, 1_048_576)
expect("desktop draft model recalculates remaining tokens", overrideSnap.remaining, 994_985)
expect("availableSessions includes CLI option plus recent sessions", overrideSnap.availableSessions.count, 3)

// Test CLI manual selection
let cliSnap = desktopOverrideLoader.load(selectedSessionID: LocalOpenCodeModelState.cliSentinelID, now: fixedNow, timeZone: bkk)
expect("CLI selection shows CLI label", cliSnap.sessionName, "OpenCode CLI (พร้อมพิมพ์)")
expect("CLI selection shows CLI model", cliSnap.modelName, "big-pickle")
expect("CLI selection shows full context limit", cliSnap.remaining, 200_000)

// Test Desktop new draft tab (user opened a fresh tab and picked Big Pickle before sending a message)
let draftTabLoader = UsageLoader(
  cli: mockCLI,
  http: mockHTTP,
  toolScanner: mockTools,
  localModelReader: {
    LocalOpenCodeModelState(
      desktopActiveSessionID: nil,
      desktopActiveDraftID: "69beceeb-1676-482c-ae23-a74ea1c18e48",
      desktopDraftModel: SessionModel(id: "big-pickle", providerID: "opencode"),
      desktopUpdatedAt: fixedNow,
      cliRecentModel: SessionModel(id: "hy4-flash-free", providerID: "opencode"),
      cliUpdatedAt: fixedNow.addingTimeInterval(-600)
    )
  }
)
let draftSnap = draftTabLoader.load(selectedSessionID: nil, now: fixedNow, timeZone: bkk)
expect("draft tab shows Draft label", draftSnap.sessionName, "แท็บใหม่ (Draft)")
expect("draft tab uses selected Big Pickle model", draftSnap.modelName, "big-pickle")
expect("draft tab shows 100% remaining of 200k", draftSnap.title, "OC 200k · 100%")

let failingLoader = UsageLoader(
  cli: OpenCodeCLI { _ in throw UsageLoaderError.failed("service down") },
  http: mockHTTP,
  toolScanner: mockTools,
  localModelReader: { LocalOpenCodeModelState() }
)
let failSnap = failingLoader.load(now: fixedNow, timeZone: bkk)
expect("failing loader surfaces error", failSnap.detail, "service down")
expect("failing loader still shows local Ollama & tools", failSnap.externalTools.count, 1)

// Real UsageLimits.Info parsing
let rollingResetMs = (fixedNow.timeIntervalSince1970 + 2 * 3600 + 15 * 60) * 1000
let realLimitsJSON = """
{
  "data": {
    "workspace": { "id": "ws_1", "name": "My WS", "usageURL": "https://opencode.ai/console/ws_1/usage" },
    "go": {
      "rolling": { "percent": 30, "limited": false, "resetsAt": \(rollingResetMs) },
      "weekly": { "percent": 15, "limited": false, "resetsAt": \(rollingResetMs) },
      "monthly": { "percent": 50, "limited": false, "resetsAt": \(rollingResetMs) }
    },
    "budgets": [ { "id": "b1", "limit": 100, "spent": 25.5, "resetsAt": \(rollingResetMs) } ]
  }
}
"""
let parsedQuota = QuotaFormatter.parse(from: Data(realLimitsJSON.utf8), now: fixedNow, timeZone: bkk)
expect("real limits parses 4 meters", parsedQuota?.meters.count, 4)
expect("real limits rolling reset", parsedQuota?.meters.first?.resetText, "อีก 2 ชม. 15 นาที (16:45)")

// Test Antigravity 5h rolling tracker (auto estimate, manual override, due notification)
let agActivity = AntigravityActivityInfo(
  isInstalled: true,
  isRunning: true,
  installedSummary: "Antigravity App + IDE",
  earliestActivityInWindow: fixedNow.addingTimeInterval(-2 * 3600), // started 2h ago -> 3h remaining
  lastActivityAt: fixedNow.addingTimeInterval(-300),
  sessionsInWindow: 2
)
let agAuto = AntigravityTracker.evaluate(activity: agActivity, manualResetAt: nil, now: fixedNow, timeZone: bkk)
expect("antigravity auto source", agAuto.source, .autoEstimated)
expect("antigravity auto countdown 3h", agAuto.resetText, "อีก 3 ชม. (17:30)")
expect("antigravity auto not yet due", agAuto.isResetDue, false)

let agManualFuture = AntigravityTracker.evaluate(
  activity: agActivity,
  manualResetAt: fixedNow.addingTimeInterval(90 * 60),
  now: fixedNow,
  timeZone: bkk
)
expect("antigravity manual overrides auto", agManualFuture.source, .manual)
expect("antigravity manual countdown 1h30m", agManualFuture.resetText, "อีก 1 ชม. 30 นาที (16:00)")

let agManualDue = AntigravityTracker.evaluate(
  activity: agActivity,
  manualResetAt: fixedNow.addingTimeInterval(-5),
  now: fixedNow,
  timeZone: bkk
)
expect("antigravity manual due flag", agManualDue.isResetDue, true)
expect("antigravity manual due text", agManualDue.resetText, "ครบเวลารีเซ็ตแล้ว!")

let nextOccurrenceSameDay = AntigravityTracker.nextOccurrence(hour: 17, minute: 30, from: fixedNow, timeZone: bkk)
expect(
  "nextOccurrence later same day",
  ContextMath.formatResetCountdown(until: nextOccurrenceSameDay, now: fixedNow, timeZone: bkk),
  "อีก 3 ชม. (17:30)"
)

if failures.isEmpty {
  print("ALL TESTS PASSED")
} else {
  FileHandle.standardError.write(Data("\(failures.count) test(s) failed\n".utf8))
  exit(1)
}
