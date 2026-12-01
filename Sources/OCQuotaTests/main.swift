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

// MARK: - v3.0 Tests: Model Cache, SSE Parser, New Providers, Local Agent Scanners, Budget & Export

// 1. ModelCatalogCache hit, TTL expiry, and forceRefreshModels
do {
  final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    var modelFetches = 0
    func inc() { lock.lock(); modelFetches += 1; lock.unlock() }
    func get() -> Int { lock.lock(); defer { lock.unlock() }; return modelFetches }
  }
  let counter = Counter()
  let countingCLI = OpenCodeCLI { path in
    if path == "/api/model" {
      counter.inc()
      return Data(modelsJSON.utf8)
    }
    if path.hasPrefix("/api/experimental/session/stats") { return Data(dailyStatsJSON.utf8) }
    switch path {
    case "/api/session/active": return Data(emptyActiveJSON.utf8)
    case "/api/session?limit=10": return Data(recentSessionsJSON.utf8)
    case "/api/session/ses_1/context": return Data(context1JSON.utf8)
    case "/api/experimental/usage/limits": return Data(#"{"data":null}"#.utf8)
    case "/api/credential": return Data(credsJSON.utf8)
    case "/api/info": return Data(#"{"version":"2.4.3"}"#.utf8)
    default: throw UsageLoaderError.failed("unexpected CLI path \(path)")
    }
  }
  let cachedLoader = UsageLoader(
    cli: countingCLI,
    http: mockHTTP,
    toolScanner: mockTools,
    localModelReader: { LocalOpenCodeModelState() },
    modelCacheTTL: 300
  )
  _ = cachedLoader.load(now: fixedNow, timeZone: bkk)
  _ = cachedLoader.load(now: fixedNow.addingTimeInterval(60), timeZone: bkk)
  expect("model cache serves second load within TTL without refetch", counter.get(), 1)
  _ = cachedLoader.load(now: fixedNow.addingTimeInterval(350), timeZone: bkk)
  expect("model cache refetches after TTL expiry", counter.get(), 2)
  _ = cachedLoader.load(now: fixedNow.addingTimeInterval(360), timeZone: bkk, forceRefreshModels: true)
  expect("forceRefreshModels bypasses valid cache", counter.get(), 3)
}

// 2. SSE event parser
expect(
  "SSE ignores server.connected",
  OpenCodeEventWatcher.parseRelevantEventType(fromLine: #"data: {"id":"1","type":"server.connected","data":{}}"#),
  nil
)
expect(
  "SSE ignores heartbeat comments",
  OpenCodeEventWatcher.parseRelevantEventType(fromLine: ": heartbeat"),
  nil
)
expect(
  "SSE captures session.idle event",
  OpenCodeEventWatcher.parseRelevantEventType(fromLine: #"data: {"id":"2","type":"session.idle","data":{}}"#),
  "session.idle"
)
expect(
  "SSE captures message.updated event",
  OpenCodeEventWatcher.parseRelevantEventType(fromLine: #"data: {"id":"3","type":"message.updated","data":{}}"#),
  "message.updated"
)

// 3. New providers: LM Studio, DeepSeek, OpenAI/Anthropic/Groq
do {
  let lmResp = LMStudioModelsResponse(data: [
    LMStudioModelItem(id: "qwen2.5-coder-14b"),
    LMStudioModelItem(id: "llama-3.3-70b"),
  ])
  let lmCard = ProviderFormatter.lmStudioCard(models: lmResp)
  expect("lmstudio card online", lmCard?.isOnline, true)
  expect("lmstudio card badge shows count", lmCard?.statusBadge, "พร้อมใช้ (2)")
  expect("lmstudio card nil when offline", ProviderFormatter.lmStudioCard(models: nil), nil)

  let dsJSON = """
  { "is_available": true, "balance_infos": [ { "currency": "USD", "total_balance": "12.50", "granted_balance": "2.00", "topped_up_balance": "10.50" } ] }
  """
  let dsBal = try decode(DeepSeekBalanceResponse.self, dsJSON)
  let dsCard = ProviderFormatter.deepSeekCard(hasCredential: true, balance: dsBal, dailyStats: nil)
  expect("deepseek balance formatted", dsCard?.primaryMetric, "ยอดคงเหลือ $12.50")

  let openAICard = ProviderFormatter.apiProviderCard(
    id: "openai",
    name: "OpenAI API",
    providerIDs: ["openai"],
    dashboardURL: "https://platform.openai.com/usage",
    hasCredential: true,
    dailyStats: nil
  )
  expect("openai card shown when credential exists", openAICard?.statusBadge, "มี API Key")
  let hiddenGroq = ProviderFormatter.apiProviderCard(
    id: "groq",
    name: "Groq API",
    providerIDs: ["groq"],
    dashboardURL: "https://console.groq.com/settings/limits",
    hasCredential: false,
    dailyStats: nil
  )
  expect("groq card hidden when no credential and no usage", hiddenGroq, nil)
} catch {
  failures.append("v3 provider formatter test threw: \(error)")
}

// 4. LocalAgentScanner (Claude Code & Codex CLI fixture JSONL files)
do {
  let fm = FileManager.default
  let tmpBase = fm.temporaryDirectory.appendingPathComponent("ocquota-test-\(UUID().uuidString)")
  let claudeDir = tmpBase.appendingPathComponent("claude/projA")
  let codexDir = tmpBase.appendingPathComponent("codex/2026/11/27")
  try fm.createDirectory(at: claudeDir, withIntermediateDirectories: true)
  try fm.createDirectory(at: codexDir, withIntermediateDirectories: true)
  defer { try? fm.removeItem(at: tmpBase) }

  let isoFmt = ISO8601DateFormatter()
  let tsRecent = isoFmt.string(from: fixedNow.addingTimeInterval(-3600))
  let claudeLog = """
  {"type":"assistant","timestamp":"\(tsRecent)","message":{"model":"claude-sonnet-4-5","usage":{"input_tokens":1200,"output_tokens":300,"cache_read_input_tokens":4500,"cache_creation_input_tokens":0}}}
  """
  let claudeFile = claudeDir.appendingPathComponent("sess1.jsonl")
  try claudeLog.write(to: claudeFile, atomically: true, encoding: .utf8)
  try fm.setAttributes([.modificationDate: fixedNow], ofItemAtPath: claudeFile.path)

  let claudeScan = LocalAgentScanner.scanClaudeCode(projectsDir: tmpBase.appendingPathComponent("claude").path, now: fixedNow, timeZone: bkk)
  expect("claude scanner sums tokens today", claudeScan?.tokensToday, 6_000)
  expect("claude scanner sums tokens in 5h", claudeScan?.tokensIn5hWindow, 6_000)
  expect("claude scanner extracts model", claudeScan?.modelName, "claude-sonnet-4-5")

  let resetEpoch = Int(fixedNow.addingTimeInterval(7200).timeIntervalSince1970)
  let codexLog = """
  {"timestamp":"\(tsRecent)","type":"event_msg","payload":{"type":"token_count","info":{"total_token_usage":{"total_tokens":25000}},"rate_limits":{"primary":{"used_percent":35.0,"resets_at":\(resetEpoch)}}}}
  """
  let codexFile = codexDir.appendingPathComponent("rollout.jsonl")
  try codexLog.write(to: codexFile, atomically: true, encoding: .utf8)
  try fm.setAttributes([.modificationDate: fixedNow], ofItemAtPath: codexFile.path)

  let codexScan = LocalAgentScanner.scanCodexCLI(sessionsDir: tmpBase.appendingPathComponent("codex").path, now: fixedNow, timeZone: bkk)
  expect("codex scanner reads total tokens", codexScan?.tokensToday, 25_000)
  expect("codex scanner calculates remaining rate limit %", codexScan?.rateLimitRemainingPercent, 65)
} catch {
  failures.append("local agent scanner test threw: \(error)")
}

// 5. BudgetEvaluator & UsageReportExporter (CSV / JSON)
expect("budget disabled when limit is 0", BudgetEvaluator.evaluate(spentUSD: 12, limitUSD: 0).level, .disabled)
expect("budget ok below 80%", BudgetEvaluator.evaluate(spentUSD: 15, limitUSD: 50).level, .ok)
expect("budget warning at 80%", BudgetEvaluator.evaluate(spentUSD: 40, limitUSD: 50).level, .warning80)
expect("budget exceeded at 100%", BudgetEvaluator.evaluate(spentUSD: 55, limitUSD: 50).level, .exceeded100)

let csvReport = UsageReportExporter.makeCSV(from: defaultSnap, now: fixedNow, timeZone: bkk)
expect("CSV export starts with header row", csvReport.hasPrefix("section,date_or_id,name,provider,steps,tokens,cost_usd,detail\n"), true)
expect("CSV export includes daily_model big-pickle", csvReport.contains("daily_model") && csvReport.contains("big-pickle"), true)

let jsonReport = UsageReportExporter.makeJSON(from: defaultSnap, now: fixedNow, timeZone: bkk)
let jsonValid = (try? JSONSerialization.jsonObject(with: Data(jsonReport.utf8))) != nil
expect("JSON export produces valid JSON", jsonValid, true)
expect("JSON export includes version 3.0.0", jsonReport.contains("\"3.0.0\""), true)

// MARK: - v3.1 Tests: Context Burn Rate, AG Auto-Estimate & Transcript Scan, SSE Busy/Idle, Update Checker

// 1. Context Burn Rate (normal multi-turn & post-compaction segment)
do {
  let multiTurnJSON = """
  {
    "data": [
      { "type": "assistant", "tokens": { "input": 10000, "output": 500, "reasoning": 0, "cache": { "read": 0, "write": 0 } } },
      { "type": "assistant", "tokens": { "input": 10000, "output": 500, "reasoning": 0, "cache": { "read": 10000, "write": 0 } } },
      { "type": "assistant", "tokens": { "input": 10000, "output": 500, "reasoning": 0, "cache": { "read": 20000, "write": 0 } } }
    ]
  }
  """
  let ctxResp = try decode(ContextResponse.self, multiTurnJSON)
  let burn = ContextMath.burnRate(in: ctxResp, remaining: 100_000)
  expect("burnRate avg tokens per turn", burn?.avgTokensPerTurn, 10_000)
  expect("burnRate estimates 10 turns remaining", burn?.estimatedTurnsRemaining, 10)

  let compactedJSON = """
  {
    "data": [
      { "type": "assistant", "tokens": { "input": 180000, "output": 500, "reasoning": 0, "cache": { "read": 0, "write": 0 } } },
      { "type": "assistant", "tokens": { "input": 20000, "output": 500, "reasoning": 0, "cache": { "read": 0, "write": 0 } } },
      { "type": "assistant", "tokens": { "input": 25000, "output": 500, "reasoning": 0, "cache": { "read": 0, "write": 0 } } }
    ]
  }
  """
  let compactResp = try decode(ContextResponse.self, compactedJSON)
  let compactBurn = ContextMath.burnRate(in: compactResp, remaining: 50_000)
  expect("burnRate resets baseline after compaction drop", compactBurn?.avgTokensPerTurn, 5_000)
  expect("burnRate after compaction estimates 10 turns", compactBurn?.estimatedTurnsRemaining, 10)
} catch {
  failures.append("burnRate test threw: \(error)")
}

// 2. Antigravity Auto-Estimate % & Calibration
let agEstAuto = AntigravityTracker.estimateRemainingPercent(
  turnsInWindow: 20,
  referenceTurns: 80,
  calibratedPercent: nil,
  calibratedTurnsAtSet: nil,
  isResetDue: false
)
expect("AG auto estimate 20/80 turns -> 75%", agEstAuto.percent, 75)
expect("AG auto estimate flags isEstimated", agEstAuto.isEstimated, true)

let agEstCalibrated = AntigravityTracker.estimateRemainingPercent(
  turnsInWindow: 28,
  referenceTurns: 80,
  calibratedPercent: 60,
  calibratedTurnsAtSet: 20,
  isResetDue: false
)
expect("AG calibrated estimate drops 10% after +8/80 turns", agEstCalibrated.percent, 50)
expect("AG calibrated estimate flags isCalibrated", agEstCalibrated.isCalibrated, true)

let agEstResetDue = AntigravityTracker.estimateRemainingPercent(
  turnsInWindow: 80,
  referenceTurns: 80,
  calibratedPercent: 10,
  calibratedTurnsAtSet: 70,
  isResetDue: true
)
expect("AG estimate resets to 100% when reset due", agEstResetDue.percent, 100)

// 3. Antigravity transcript.jsonl scanner fixture
do {
  let fm = FileManager.default
  let tmpBrain = fm.temporaryDirectory.appendingPathComponent("ocquota-ag-test-\(UUID().uuidString)")
  let logsDir = tmpBrain.appendingPathComponent("conv-1/.system_generated/logs")
  try fm.createDirectory(at: logsDir, withIntermediateDirectories: true)
  defer { try? fm.removeItem(at: tmpBrain) }

  let iso = ISO8601DateFormatter()
  let t1 = iso.string(from: fixedNow.addingTimeInterval(-3600))
  let t2 = iso.string(from: fixedNow.addingTimeInterval(-1800))
  let tOld = iso.string(from: fixedNow.addingTimeInterval(-7 * 3600))
  let transcript = """
  {"type":"PLANNER_RESPONSE","created_at":"\(tOld)","model":"old-model","input_tokens":500,"output_tokens":100}
  {"type":"USER_INPUT","created_at":"\(t1)"}
  {"type":"PLANNER_RESPONSE","created_at":"\(t1)","model":"gemini-4-neon","input_tokens":1000,"output_tokens":200,"cache_read_tokens":300}
  {"type":"PLANNER_RESPONSE","created_at":"\(t2)","model":"gemini-4-neon","input_tokens":2000,"output_tokens":500,"cache_read_tokens":500}
  """
  let logFile = logsDir.appendingPathComponent("transcript.jsonl")
  try transcript.write(to: logFile, atomically: true, encoding: .utf8)
  try fm.setAttributes([.modificationDate: fixedNow], ofItemAtPath: logFile.path)

  let scannedAG = LocalToolInspector.scanAntigravityActivity(brainDir: tmpBrain.path, now: fixedNow)
  expect("AG transcript scanner counts 2 turns in 5h window", scannedAG.turnsInWindow, 2)
  expect("AG transcript scanner sums 4500 tokens in window", scannedAG.tokensInWindow, 4_500)
  expect("AG transcript scanner extracts model", scannedAG.detectedModel, "gemini-4-neon")
} catch {
  failures.append("AG transcript scanner test threw: \(error)")
}

// 4. SSE Busy / Idle activity state parser
expect(
  "SSE parses session.busy as true",
  OpenCodeEventWatcher.parseActivityBusyState(fromLine: #"data: {"type":"session.busy","data":{}}"#),
  true
)
expect(
  "SSE parses session.idle as false",
  OpenCodeEventWatcher.parseActivityBusyState(fromLine: #"data: {"type":"session.idle","data":{}}"#),
  false
)
expect(
  "SSE parses session.status busy as true",
  OpenCodeEventWatcher.parseActivityBusyState(fromLine: #"data: {"type":"session.status","data":{"status":{"type":"busy"}}}"#),
  true
)

// 5. SemVer UpdateChecker
expect("UpdateChecker 3.2.0 > 3.1.0", UpdateChecker.isNewer("v3.2.0", than: "3.1.0"), true)
expect("UpdateChecker 3.1.0 == 3.1.0", UpdateChecker.isNewer("v3.1.0", than: "3.1.0"), false)
expect("UpdateChecker 3.0.9 < 3.1.0", UpdateChecker.isNewer("v3.0.9", than: "3.1.0"), false)

let mockUpdateHTTP = HTTPClient { _ in
  Data(#"{"tag_name":"v3.2.0","html_url":"https://github.com/Dompsk/OCQuota/releases/tag/v3.2.0","body":"Notes"}"#.utf8)
}
let updateInfo = UpdateChecker.checkLatest(currentVersion: "3.1.0", http: mockUpdateHTTP)
expect("UpdateChecker detects available update", updateInfo?.isUpdateAvailable, true)
expect("UpdateChecker normalizes latestVersion", updateInfo?.latestVersion, "3.2.0")

if failures.isEmpty {
  print("ALL TESTS PASSED")
} else {
  FileHandle.standardError.write(Data("\(failures.count) test(s) failed\n".utf8))
  exit(1)
}
