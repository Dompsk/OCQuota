import AppKit
import Foundation
import Darwin
import SQLite3

public enum UsageLoaderError: Error, CustomStringConvertible, Sendable {
  case failed(String)

  public var description: String {
    switch self {
    case .failed(let message): return message
    }
  }
}

public struct OpenCodeCLI: Sendable {
  public typealias Runner = @Sendable (String) throws -> Data

  private let runner: Runner

  public init(runner: @escaping Runner) {
    self.runner = runner
  }

  public init() {
    self.runner = Self.system
  }

  public func get<T: Decodable>(_ path: String, as: T.Type) throws -> T {
    try JSONDecoder().decode(T.self, from: runner(path))
  }

  public func getRaw(_ path: String) throws -> Data {
    try runner(path)
  }

  private struct LocalServiceConfig: Decodable {
    let url: String
    let password: String?
  }

  /// Fast direct local HTTP request to the running OpenCode server via ~/.local/state/opencode/service.json.
  /// Falls back cleanly to `opencode api get` if service.json is unavailable or the local HTTP request fails.
  public static func system(_ path: String) throws -> Data {
    if let data = tryDirectLocalHTTP(path) {
      return data
    }
    return try cliSubprocess(path)
  }

  private static func tryDirectLocalHTTP(_ path: String) -> Data? {
    let home = FileManager.default.homeDirectoryForCurrentUser.path
    let servicePath = "\(home)/.local/state/opencode/service.json"
    guard let configData = FileManager.default.contents(atPath: servicePath),
          let config = try? JSONDecoder().decode(LocalServiceConfig.self, from: configData)
    else { return nil }

    let base = config.url.hasSuffix("/") ? String(config.url.dropLast()) : config.url
    let normalizedPath = path.hasPrefix("/") ? path : "/\(path)"
    guard let url = URL(string: base + normalizedPath) else { return nil }

    var request = URLRequest(url: url, timeoutInterval: 2.5)
    request.httpMethod = "GET"
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    if let password = config.password, !password.isEmpty {
      let token = Data("opencode:\(password)".utf8).base64EncodedString()
      request.setValue("Basic \(token)", forHTTPHeaderField: "Authorization")
    }

    return try? HTTPClient.system(request)
  }

  private static func cliSubprocess(_ path: String) throws -> Data {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = [
      "PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin",
      "opencode",
      "api",
      "get",
      path,
    ]
    let stdout = Pipe()
    let stderr = Pipe()
    process.standardOutput = stdout
    process.standardError = stderr
    try process.run()
    // Read both pipes concurrently so a chatty stderr cannot fill the pipe
    // buffer and deadlock the child; kill the child if it hangs past 10s.
    let outSlot = LockedSlot<Data>(Data())
    let errSlot = LockedSlot<Data>(Data())
    let readGroup = DispatchGroup()
    DispatchQueue.global(qos: .utility).async(group: readGroup) {
      outSlot.set(stdout.fileHandleForReading.readDataToEndOfFile())
    }
    DispatchQueue.global(qos: .utility).async(group: readGroup) {
      errSlot.set(stderr.fileHandleForReading.readDataToEndOfFile())
    }
    if readGroup.wait(timeout: .now() + 10) == .timedOut {
      process.terminate()
      // Escalate to SIGKILL if the child ignores SIGTERM (or a grandchild
      // keeps the pipe open); never block forever waiting for readers.
      if readGroup.wait(timeout: .now() + 2) == .timedOut {
        kill(process.processIdentifier, SIGKILL)
        _ = readGroup.wait(timeout: .now() + 2)
      }
    }
    process.waitUntilExit()
    let data = outSlot.get()
    let errorData = errSlot.get()

    guard process.terminationStatus == 0 else {
      let message = String(data: errorData, encoding: .utf8)?
        .trimmingCharacters(in: .whitespacesAndNewlines)
      throw UsageLoaderError.failed(message?.isEmpty == false ? message! : "opencode api failed")
    }
    return data
  }
}

public struct HTTPClient: Sendable {
  public typealias Fetcher = @Sendable (URLRequest) throws -> Data

  private let fetcher: Fetcher

  public init(fetcher: @escaping Fetcher) {
    self.fetcher = fetcher
  }

  public init() {
    self.fetcher = Self.system
  }

  public func get<T: Decodable>(
    _ urlString: String,
    headers: [String: String] = [:],
    timeout: TimeInterval = 4.0,
    as: T.Type
  ) throws -> T {
    guard let url = URL(string: urlString) else {
      throw UsageLoaderError.failed("Invalid URL: \(urlString)")
    }
    var request = URLRequest(url: url, timeoutInterval: timeout)
    request.httpMethod = "GET"
    for (k, v) in headers {
      request.setValue(v, forHTTPHeaderField: k)
    }
    let data = try fetcher(request)
    return try JSONDecoder().decode(T.self, from: data)
  }

  public static func system(_ request: URLRequest) throws -> Data {
    let semaphore = DispatchSemaphore(value: 0)
    let resultSlot = LockedSlot<Result<Data, Error>>(.failure(UsageLoaderError.failed("timeout")))
    let task = URLSession.shared.dataTask(with: request) { data, response, error in
      defer { semaphore.signal() }
      if let error {
        resultSlot.set(.failure(error))
        return
      }
      if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
        resultSlot.set(.failure(UsageLoaderError.failed("HTTP \(http.statusCode)")))
        return
      }
      resultSlot.set(.success(data ?? Data()))
    }
    task.resume()
    _ = semaphore.wait(timeout: .now() + 4.5)
    return try resultSlot.get().get()
  }
}

public enum LocalOpenCodeStateReader {
  private struct CLIModelFile: Decodable {
    struct Entry: Decodable {
      let providerID: String?
      let modelID: String
    }
    let recent: [Entry]?
  }

  private struct DraftPromptDoc: Decodable {
    struct ModelRef: Decodable {
      let providerID: String?
      let modelID: String
    }
    let model: ModelRef?
  }

  private struct TabsRecentState: Decodable {
    let key: String?
  }

  private struct WorkspaceModelSelection: Decodable {
    struct SessionChoiceEntry: Decodable {
      struct Choice: Decodable {
        let providerID: String?
        let modelID: String
      }
      let choice: Choice?
    }
    let session: [String: SessionChoiceEntry]?
  }

  private static func watchedPaths() -> [String] {
    let home = FileManager.default.homeDirectoryForCurrentUser.path
    return [
      "\(home)/Library/Application Support/ai.opencode.desktop/drafts.sqlite",
      "\(home)/Library/Application Support/ai.opencode.desktop/drafts.sqlite-wal",
      "\(home)/.local/state/opencode/model.json",
      "\(home)/.local/share/opencode/opencode.db-wal",
    ]
  }

  /// Fast O(1) stat fingerprint used to detect model/tab/session switches within 2 seconds.
  public static func stateFingerprint() -> String {
    let fm = FileManager.default
    return watchedPaths().map { path -> String in
      guard let attrs = try? fm.attributesOfItem(atPath: path) else { return "-" }
      let mtime = (attrs[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
      let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
      return "\(Int64(mtime * 1000)):\(size)"
    }.joined(separator: "|")
  }

  public static func read() -> LocalOpenCodeModelState {
    let fm = FileManager.default
    let home = fm.homeDirectoryForCurrentUser.path

    // 1. Read OpenCode CLI selected model from ~/.local/state/opencode/model.json
    let cliModelPath = "\(home)/.local/state/opencode/model.json"
    var cliModel: SessionModel?
    var cliUpdatedAt: Date?
    if let data = fm.contents(atPath: cliModelPath),
       let decoded = try? JSONDecoder().decode(CLIModelFile.self, from: data),
       let first = decoded.recent?.first
    {
      cliModel = SessionModel(id: first.modelID, providerID: first.providerID)
      cliUpdatedAt = (try? fm.attributesOfItem(atPath: cliModelPath))?[.modificationDate] as? Date
    }

    // 2. Read OpenCode Desktop active tab & live per-session / draft models from drafts.sqlite
    let draftsPath = "\(home)/Library/Application Support/ai.opencode.desktop/drafts.sqlite"
    let draftsWalPath = "\(draftsPath)-wal"
    var desktopModels: [String: SessionModel] = [:]
    var desktopActiveSessionID: String?
    var desktopActiveDraftID: String?
    var desktopDraftModel: SessionModel?
    var desktopUpdatedAt: Date?

    let dbMtime = (try? fm.attributesOfItem(atPath: draftsPath))?[.modificationDate] as? Date
    let walMtime = (try? fm.attributesOfItem(atPath: draftsWalPath))?[.modificationDate] as? Date
    if let a = dbMtime, let b = walMtime {
      desktopUpdatedAt = max(a, b)
    } else {
      desktopUpdatedAt = walMtime ?? dbMtime
    }

    if fm.fileExists(atPath: draftsPath) {
      var db: OpaquePointer?
      if sqlite3_open_v2(draftsPath, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db {
        defer { sqlite3_close(db) }
        sqlite3_busy_timeout(db, 200)

        // 2a. Read workspace:model-selection from state table (base layer)
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, "SELECT value FROM state WHERE key = 'workspace:model-selection';", -1, &stmt, nil) == SQLITE_OK {
          defer { sqlite3_finalize(stmt) }
          while sqlite3_step(stmt) == SQLITE_ROW {
            if let cStr = sqlite3_column_text(stmt, 0) {
              let jsonStr = String(cString: cStr)
              if let parsed = try? JSONDecoder().decode(WorkspaceModelSelection.self, from: Data(jsonStr.utf8)),
                 let sessions = parsed.session
              {
                for (sesID, entry) in sessions {
                  if let choice = entry.choice {
                    desktopModels[sesID] = SessionModel(id: choice.modelID, providerID: choice.providerID)
                  }
                }
              }
            }
          }
        }

        // 2b. Read document table prompt drafts (highest priority - written immediately on dropdown change)
        var docStmt: OpaquePointer?
        if sqlite3_prepare_v2(db, "SELECT key, value FROM document WHERE key LIKE '%:session:%:prompt';", -1, &docStmt, nil) == SQLITE_OK {
          defer { sqlite3_finalize(docStmt) }
          while sqlite3_step(docStmt) == SQLITE_ROW {
            guard let kPtr = sqlite3_column_text(docStmt, 0),
                  let vPtr = sqlite3_column_text(docStmt, 1)
            else { continue }
            let key = String(cString: kPtr)
            let val = String(cString: vPtr)
            if let sesID = extractSessionID(fromDocumentKey: key),
               let parsed = try? JSONDecoder().decode(DraftPromptDoc.self, from: Data(val.utf8)),
               let model = parsed.model
            {
              desktopModels[sesID] = SessionModel(id: model.modelID, providerID: model.providerID)
            }
          }
        }

        // 2c. Read active tab from state table (tabs.recent — can be /session/<id> OR draft:<uuid>)
        var tabStmt: OpaquePointer?
        if sqlite3_prepare_v2(db, "SELECT value FROM state WHERE key = 'tabs.recent' ORDER BY updated_at DESC LIMIT 1;", -1, &tabStmt, nil) == SQLITE_OK {
          defer { sqlite3_finalize(tabStmt) }
          if sqlite3_step(tabStmt) == SQLITE_ROW, let vPtr = sqlite3_column_text(tabStmt, 0) {
            let val = String(cString: vPtr)
            if let parsed = try? JSONDecoder().decode(TabsRecentState.self, from: Data(val.utf8)),
               let tabKey = parsed.key
            {
              if let range = tabKey.range(of: "/session/") {
                let candidate = String(tabKey[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !candidate.isEmpty {
                  desktopActiveSessionID = candidate
                }
              } else if tabKey.hasPrefix("draft:") {
                let candidate = String(tabKey.dropFirst("draft:".count)).trimmingCharacters(in: .whitespacesAndNewlines)
                if !candidate.isEmpty {
                  desktopActiveDraftID = candidate
                }
              }
            }
          }
        }

        // 2d. If active tab is a new draft tab, read its model from document table (`opencode.draft.<prefix>%:draft:prompt`)
        if let draftID = desktopActiveDraftID {
          let prefix = String(draftID.prefix(12))
          var draftStmt: OpaquePointer?
          if sqlite3_prepare_v2(
            db,
            "SELECT value FROM document WHERE key LIKE 'opencode.draft.' || ? || '%:draft:prompt' LIMIT 1;",
            -1,
            &draftStmt,
            nil
          ) == SQLITE_OK {
            defer { sqlite3_finalize(draftStmt) }
            sqlite3_bind_text(draftStmt, 1, (prefix as NSString).utf8String, -1, nil)
            if sqlite3_step(draftStmt) == SQLITE_ROW, let vPtr = sqlite3_column_text(draftStmt, 0) {
              let val = String(cString: vPtr)
              if let parsed = try? JSONDecoder().decode(DraftPromptDoc.self, from: Data(val.utf8)),
                 let model = parsed.model
              {
                desktopDraftModel = SessionModel(id: model.modelID, providerID: model.providerID)
              }
            }
          }
        }
      }
    }

    return LocalOpenCodeModelState(
      desktopActiveSessionID: desktopActiveSessionID,
      desktopActiveDraftID: desktopActiveDraftID,
      desktopDraftModel: desktopDraftModel,
      desktopSessionModels: desktopModels,
      desktopUpdatedAt: desktopUpdatedAt,
      cliRecentModel: cliModel,
      cliUpdatedAt: cliUpdatedAt
    )
  }

  private static func extractSessionID(fromDocumentKey key: String) -> String? {
    guard let start = key.range(of: ":session:"),
          let end = key.range(of: ":prompt", options: .backwards),
          start.upperBound < end.lowerBound
    else { return nil }
    return String(key[start.upperBound..<end.lowerBound])
  }
}

public enum LocalToolInspector {
  private struct GeminiGoogleAccounts: Decodable {
    let active: String?
  }

  private struct AGTranscriptEntry: Decodable {
    let type: String?
    let createdAt: String?
    let model: String?
    let inputTokens: Int?
    let outputTokens: Int?
    let cacheReadTokens: Int?

    enum CodingKeys: String, CodingKey {
      case type
      case createdAt = "created_at"
      case model
      case inputTokens = "input_tokens"
      case outputTokens = "output_tokens"
      case cacheReadTokens = "cache_read_tokens"
    }
  }

  public static func scanAntigravityActivity(now: Date = Date(), language: DisplayLanguage = .th) -> AntigravityActivityInfo {
    let home = FileManager.default.homeDirectoryForCurrentUser.path
    return scanAntigravityActivity(brainDir: "\(home)/.gemini/antigravity/brain", now: now, language: language)
  }

  public static func scanAntigravityActivity(brainDir: String, now: Date = Date(), language: DisplayLanguage = .th) -> AntigravityActivityInfo {
    let fm = FileManager.default
    let runningNames = Set(
      NSWorkspace.shared.runningApplications.compactMap { $0.localizedName?.lowercased() }
    )
    let hasAGApp = fm.fileExists(atPath: "/Applications/Antigravity.app")
    let hasAGIDE = fm.fileExists(atPath: "/Applications/Antigravity IDE.app")
    let agRunning = runningNames.contains { $0.contains("antigravity") }
    let apps = [hasAGApp ? "App" : nil, hasAGIDE ? "IDE" : nil].compactMap { $0 }.joined(separator: " + ")
    let summary = apps.isEmpty ? (language == .th ? (agRunning ? "กำลังทำงานบนเครื่อง" : "ยังไม่ได้ติดตั้ง") : (agRunning ? "Running locally" : "Not installed")) : "Antigravity \(apps)"

    // Estimate rolling 5-hour window & turn count from local ~/.gemini/antigravity/brain transcripts
    let windowStart = now.addingTimeInterval(-AntigravityTracker.rollingWindowSeconds)
    var earliest: Date?
    var latest: Date?
    var sessionCount = 0
    var turnsCount = 0
    var tokensSum = 0
    var latestModel: String?
    var latestModelDate: Date?

    let isoPlain = ISO8601DateFormatter()
    isoPlain.formatOptions = [.withInternetDateTime]
    let isoFrac = ISO8601DateFormatter()
    isoFrac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

    if let entries = try? fm.contentsOfDirectory(atPath: brainDir) {
      for entry in entries where !entry.hasPrefix(".") {
        let dirPath = "\(brainDir)/\(entry)"
        let transcriptPath = "\(dirPath)/.system_generated/logs/transcript.jsonl"
        let modDate: Date?
        if let attrs = try? fm.attributesOfItem(atPath: transcriptPath),
           let m = attrs[.modificationDate] as? Date
        {
          modDate = m
        } else if let attrs = try? fm.attributesOfItem(atPath: dirPath),
                  let m = attrs[.modificationDate] as? Date
        {
          modDate = m
        } else {
          modDate = nil
        }

        guard let m = modDate, m >= windowStart && m <= now.addingTimeInterval(60) else { continue }
        sessionCount += 1

        var parsedAnyTurnInFile = false
        if let attrs = try? fm.attributesOfItem(atPath: transcriptPath),
           let size = (attrs[.size] as? NSNumber)?.intValue,
           size > 0 && size <= 10 * 1024 * 1024,
           let data = fm.contents(atPath: transcriptPath),
           let text = String(data: data, encoding: .utf8)
        {
          for rawLine in text.split(separator: "\n") {
            guard rawLine.contains("PLANNER_RESPONSE"),
                  let lineData = rawLine.data(using: .utf8),
                  let item = try? JSONDecoder().decode(AGTranscriptEntry.self, from: lineData),
                  item.type == "PLANNER_RESPONSE",
                  let rawTS = item.createdAt,
                  let ts = isoFrac.date(from: rawTS) ?? isoPlain.date(from: rawTS),
                  ts >= windowStart && ts <= now.addingTimeInterval(60)
            else { continue }

            parsedAnyTurnInFile = true
            turnsCount += 1
            tokensSum += (item.inputTokens ?? 0) + (item.outputTokens ?? 0) + (item.cacheReadTokens ?? 0)
            if earliest == nil || ts < earliest! { earliest = ts }
            if latest == nil || ts > latest! { latest = ts }
            if let model = item.model, !model.isEmpty, latestModelDate == nil || ts >= latestModelDate! {
              latestModel = model
              latestModelDate = ts
            }
          }
        }

        if !parsedAnyTurnInFile {
          if earliest == nil || m < earliest! { earliest = m }
          if latest == nil || m > latest! { latest = m }
        }
      }
    }

    return AntigravityActivityInfo(
      isInstalled: hasAGApp || hasAGIDE,
      isRunning: agRunning,
      installedSummary: summary,
      earliestActivityInWindow: earliest,
      lastActivityAt: latest,
      sessionsInWindow: sessionCount,
      turnsInWindow: turnsCount,
      tokensInWindow: tokensSum,
      detectedModel: latestModel
    )
  }

  public static func scan(openCodeVersion: String? = nil, language: DisplayLanguage = .th) -> [ExternalToolDisplay] {
    let fm = FileManager.default
    let home = fm.homeDirectoryForCurrentUser.path
    let runningNames = Set(
      NSWorkspace.shared.runningApplications.compactMap { $0.localizedName?.lowercased() }
    )

    var tools: [ExternalToolDisplay] = []

    let agyBin = ["/Users/dompsk/.local/bin/agy", "/Users/dompsk/.gemini/bin/agy", "/opt/homebrew/bin/agy", "/usr/local/bin/agy"].first { fm.isExecutableFile(atPath: $0) }
    let geminiBin = ["/opt/homebrew/bin/gemini", "/usr/local/bin/gemini"].first { fm.isExecutableFile(atPath: $0) }
    let accountsPath = "\(home)/.gemini/google_accounts.json"
    let oauthPath = "\(home)/.gemini/oauth_creds.json"
    var geminiAccount: String?
    if let data = fm.contents(atPath: accountsPath),
       let decoded = try? JSONDecoder().decode(GeminiGoogleAccounts.self, from: data),
       let active = decoded.active, !active.isEmpty
    {
      geminiAccount = active
    }
    let hasGeminiOAuth = fm.fileExists(atPath: oauthPath)

    if geminiBin != nil || geminiAccount != nil {
      let badge: String
      let detail: String
      if let account = geminiAccount {
        badge = hasGeminiOAuth ? (language == .th ? "ล็อกอินแล้ว" : "Signed in") : (language == .th ? "ตั้งค่าแล้ว" : "Configured")
        detail = language == .th ? "บัญชี: \(account) · ดูโควต้าได้ใน Google AI Studio" : "Account: \(account) · View quota in Google AI Studio"
      } else {
        badge = (language == .th ? "ติดตั้งแล้ว" : "Installed")
        detail = language == .th ? "พบคำสั่ง gemini CLI แต่ยังไม่พบการล็อกอิน" : "Found gemini CLI but not signed in"
      }
      tools.append(
        ExternalToolDisplay(
          id: "gemini-cli",
          name: "Gemini CLI",
          statusBadge: badge,
          isRunning: hasGeminiOAuth,
          detail: detail,
          dashboardURL: "https://aistudio.google.com/usage",
          dashboardLabel: "AI Studio",
          isConnected: geminiAccount != nil
        )
      )
    }

    let hasClaudeApp = fm.fileExists(atPath: "/Applications/Claude.app")
    let claudeRunning = runningNames.contains { $0.contains("claude") }
    if hasClaudeApp || claudeRunning {
      tools.append(
        ExternalToolDisplay(
          id: "claude",
          name: "Claude",
          statusBadge: claudeRunning ? (language == .th ? "กำลังเปิดอยู่" : "Running") : (language == .th ? "ติดตั้งแล้ว" : "Installed"),
          isRunning: claudeRunning,
          detail: language == .th ? "โควต้าและรอบรีเซ็ตของ Claude ดูได้จากหน้า Usage บนเว็บ" : "View Claude quota and reset times on the Usage page",
          dashboardURL: "https://claude.ai/settings/usage",
          dashboardLabel: "Claude Usage",
          isConnected: claudeRunning
        )
      )
    }

    // Claude Code CLI (`~/.claude/projects` + `claude` binary)
    let claudeBin = ["/opt/homebrew/bin/claude", "/usr/local/bin/claude", "\(home)/.local/bin/claude"].first {
      fm.isExecutableFile(atPath: $0)
    }
    let claudeSummary = LocalAgentScanner.scanClaudeCode()
    if claudeBin != nil || claudeSummary != nil {
      let todayTok = claudeSummary?.tokensToday ?? 0
      let winTok = claudeSummary?.tokensIn5hWindow ?? 0
      let hasRecent = winTok > 0
      var detailParts: [String] = []
      if todayTok > 0 {
        detailParts.append(language == .th ? "วันนี้ \(ContextMath.compactCount(todayTok)) tokens" : "Today \(ContextMath.compactCount(todayTok)) tokens")
      }
      if let earliest = claudeSummary?.earliestIn5hWindow {
        let resetAt = earliest.addingTimeInterval(5 * 3600)
        if resetAt > Date() {
          detailParts.append(language == .th ? "รอบ 5 ชม. รีเซ็ต \(ContextMath.formatResetCountdown(until: resetAt, now: Date(), language: .th))" : "5h window resets \(ContextMath.formatResetCountdown(until: resetAt, now: Date(), language: .en))")
        }
      }
      if let m = claudeSummary?.modelName {
        detailParts.append(m)
      }
      if detailParts.isEmpty {
        detailParts.append(language == .th ? "พร้อมใช้งาน (ยังไม่มีการใช้งานใน 24 ชม. ล่าสุด)" : "Ready (no activity in the last 24h)")
      }
      tools.append(
        ExternalToolDisplay(
          id: "claude-code",
          name: "Claude Code",
          statusBadge: hasRecent ? (language == .th ? "ใช้งานใน 5 ชม." : "Active in last 5h") : (language == .th ? "ติดตั้งแล้ว" : "Installed"),
          isRunning: hasRecent,
          detail: detailParts.joined(separator: " · "),
          dashboardURL: "https://claude.ai/settings/usage",
          dashboardLabel: "Claude Usage",
          isConnected: hasRecent || claudeSummary?.modelName != nil
        )
      )
    }

    // Codex CLI / App (`~/.codex` + `codex` binary / `Codex.app`)
    let codexBin = ["/opt/homebrew/bin/codex", "/usr/local/bin/codex", "\(home)/.local/bin/codex"].first {
      fm.isExecutableFile(atPath: $0)
    }
    let hasCodexApp = fm.fileExists(atPath: "/Applications/Codex.app")
    let hasCodexDir = fm.fileExists(atPath: "\(home)/.codex")
    let codexRunning = runningNames.contains { $0.contains("codex") }
    let codexSummary = LocalAgentScanner.scanCodexCLI()
    if codexBin != nil || hasCodexApp || hasCodexDir || codexRunning {
      var detailParts: [String] = []
      if let pct = codexSummary?.rateLimitRemainingPercent {
        detailParts.append(language == .th ? "โควต้าเหลือ \(pct)%" : "Quota left \(pct)%")
      }
      if let resetAt = codexSummary?.rateLimitResetAt, resetAt > Date() {
        detailParts.append(language == .th ? "รีเซ็ต \(ContextMath.formatResetCountdown(until: resetAt, now: Date(), language: .th))" : "Resets \(ContextMath.formatResetCountdown(until: resetAt, now: Date(), language: .en))")
      }
      if let tok = codexSummary?.tokensToday, tok > 0 {
        detailParts.append(language == .th ? "วันนี้ \(ContextMath.compactCount(tok)) tokens" : "Today \(ContextMath.compactCount(tok)) tokens")
      }
      if detailParts.isEmpty {
        detailParts.append(
          fm.fileExists(atPath: "\(home)/.codex/auth.json")
            ? (language == .th ? "ล็อกอินแล้ว · ดูโควต้าเพิ่มเติมได้ที่ Codex Usage" : "Signed in · See Codex Usage for quota")
            : (language == .th ? "ติดตั้งแล้วในเครื่อง" : "Installed locally")
        )
      }
      let badge: String
      if let pct = codexSummary?.rateLimitRemainingPercent {
        badge = language == .th ? "เหลือ \(pct)%" : "\(pct)% left"
      } else if codexRunning {
        badge = (language == .th ? "กำลังเปิดอยู่" : "Running")
      } else if fm.fileExists(atPath: "\(home)/.codex/auth.json") {
        badge = (language == .th ? "ล็อกอินแล้ว" : "Signed in")
      } else {
        badge = (language == .th ? "ติดตั้งแล้ว" : "Installed")
      }
      tools.append(
        ExternalToolDisplay(
          id: "codex-cli",
          name: "Codex CLI",
          statusBadge: badge,
          isRunning: codexRunning || (codexSummary?.tokensIn5hWindow ?? 0) > 0,
          detail: detailParts.joined(separator: " · "),
          dashboardURL: "https://chatgpt.com/codex/settings/usage",
          dashboardLabel: "Codex Usage",
          remainingPercent: codexSummary?.rateLimitRemainingPercent,
          secondaryRemainingPercent: codexSummary?.secondaryRateLimitRemainingPercent,
          secondaryResetText: codexSummary?.secondaryRateLimitResetAt.map { ContextMath.formatResetCountdown(until: $0, now: Date()) },
          isConnected: fm.fileExists(atPath: "\(home)/.codex/auth.json")
        )
      )
    }

    // AGY CLI (Antigravity) - quota via `agy usage --json`
    let agyVersionPath = home + "/.gemini/bin/agy.version.json"
    let hasAgy = agyBin != nil
    if hasAgy {
      var detailParts = [String]()
      var remainingPercent: Int? = nil
      if let data = try? Data(contentsOf: URL(fileURLWithPath: agyVersionPath)),
         let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
         let version = json["version"] as? String, version.isEmpty == false {
        detailParts.append("v" + version)
      }
      if let bin = agyBin {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: bin)
        proc.arguments = ["usage", "--json"]
        let outPipe = Pipe()
        proc.standardOutput = outPipe
        proc.standardError = Pipe()
        let group = DispatchGroup()
        group.enter()
        DispatchQueue.global(qos: .utility).async {
          defer { group.leave() }
          _ = outPipe.fileHandleForReading.readDataToEndOfFile()
        }
        do {
          try proc.run()
          if group.wait(timeout: .now() + 5) == .timedOut {
            proc.terminate()
          } else {
            proc.waitUntilExit()
            let data = outPipe.fileHandleForReading.readDataToEndOfFile()
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let resp = json["response"] as? String,
               let respData = resp.data(using: .utf8),
               let usage = try? JSONSerialization.jsonObject(with: respData) as? [String: Any],
               let groups = usage["groups"] as? [[String: Any]] {
              var lowest: Double = 1.0
              var earliestReset: Date? = nil
              for group in groups {
                let name = (group["name"] as? String) ?? "Group"
                if let buckets = group["buckets"] as? [[String: Any]] {
                  for bucket in buckets {
                    if let frac = bucket["remaining_fraction"] as? Double {
                      lowest = min(lowest, frac)
                    }
                    if let reset = bucket["reset_time"] as? String {
                      let f = ISO8601DateFormatter()
                      f.formatOptions = [.withInternetDateTime]
                      if let d = f.date(from: reset), earliestReset == nil || d < earliestReset! {
                        earliestReset = d
                      }
                    }
                  }
                  if let first = buckets.first, let frac = first["remaining_fraction"] as? Double {
                    detailParts.append(name + ": " + String(Int((frac * 100).rounded())) + "%")
                  }
                }
              }
              remainingPercent = Int((lowest * 100).rounded())
              if let reset = earliestReset {
                detailParts.append("รีเซ็ต " + ContextMath.formatResetCountdown(until: reset, now: Date()))
              }
            }
          }
        } catch {
          detailParts.append(language == .th ? "อ่านโควต้าไม่ได้" : "Could not read quota")
        }
      }
      if detailParts.isEmpty {
        detailParts.append(fm.fileExists(atPath: home + "/.gemini/oauth_creds.json")
          ? (language == .th ? "ล็อกอินแล้ว" : "Signed in")
          : (language == .th ? "ติดตั้งแล้ว" : "Installed"))
      }
      let badge: String
      if let pct = remainingPercent {
        badge = language == .th ? "เหลือ \(pct)%" : "\(pct)% left"
      } else {
        badge = language == .th ? "ติดตั้งแล้ว" : "Installed"
      }
      let isRunning = runningNames.contains { $0.contains("agy") || $0.contains("antigravity") }
      tools.append(
        ExternalToolDisplay(
          id: "agy",
          name: "AGY CLI (Antigravity)",
          statusBadge: badge,
          isRunning: isRunning,
          detail: detailParts.joined(separator: " · "),
          dashboardURL: "https://antigravity.google",
          dashboardLabel: "Antigravity",
          remainingPercent: remainingPercent,
          isConnected: true
        )
      )
    }

    let hasAGApp = fm.fileExists(atPath: "/Applications/Antigravity.app")
    let hasAGIDE = fm.fileExists(atPath: "/Applications/Antigravity IDE.app")
    let agRunning = runningNames.contains { $0.contains("antigravity") }
    if hasAGApp || hasAGIDE || agRunning {
      let apps = [hasAGApp ? "App" : nil, hasAGIDE ? "IDE" : nil].compactMap { $0 }.joined(separator: " + ")
      tools.append(
        ExternalToolDisplay(
          id: "antigravity",
          name: "Antigravity",
          statusBadge: agRunning ? (language == .th ? "กำลังเปิดอยู่" : "Running") : (language == .th ? "ติดตั้งแล้ว" : "Installed"),
          isRunning: agRunning,
          detail: language == .th ? (apps.isEmpty ? "กำลังทำงานบนเครื่อง" : "ติดตั้ง: Antigravity \(apps)") : (apps.isEmpty ? "Running locally" : "Installed: Antigravity \(apps)"),
          isConnected: agRunning
        )
      )
    }

    let hasOCApp = fm.fileExists(atPath: "/Applications/OpenCode.app")
    let ocRunning = runningNames.contains { $0.contains("opencode") } || openCodeVersion != nil
    if hasOCApp || ocRunning {
      let verText = openCodeVersion.map { "v\($0)" } ?? (language == .th ? "Server พร้อมใช้งาน" : "Server ready")
      tools.append(
        ExternalToolDisplay(
          id: "opencode-app",
          name: "OpenCode",
          statusBadge: ocRunning ? (language == .th ? "กำลังทำงาน" : "Running") : (language == .th ? "ติดตั้งแล้ว" : "Installed"),
          isRunning: ocRunning,
          detail: "OpenCode CLI/App (\(verText))",
          dashboardURL: "https://opencode.ai/console",
          dashboardLabel: "Console",
          isConnected: openCodeVersion != nil
        )
      )
    }

    return ExternalToolDisplay.sortedForDisplay(tools)
  }
}

private final class LockedSlot<T>: @unchecked Sendable {
  private let lock = NSLock()
  private var storage: T

  init(_ value: T) {
    self.storage = value
  }

  func set(_ value: T) {
    lock.lock()
    storage = value
    lock.unlock()
  }

  func get() -> T {
    lock.lock()
    defer { lock.unlock() }
    return storage
  }
}

/// Thread-safe in-memory TTL cache for OpenCode's `/api/model` catalog (~300KB)
/// so frequent refreshes avoid repeatedly transferring and decoding hundreds of model definitions.
public final class ModelCatalogCache: @unchecked Sendable {
  private let lock = NSLock()
  private let ttl: TimeInterval
  private var cached: ModelsResponse?
  private var cachedAt: Date?

  public init(ttl: TimeInterval = 300) {
    self.ttl = ttl
  }

  public func validValue(now: Date) -> ModelsResponse? {
    lock.lock()
    defer { lock.unlock() }
    guard let cached, let cachedAt, now.timeIntervalSince(cachedAt) < ttl else {
      return nil
    }
    return cached
  }

  public func store(_ value: ModelsResponse, now: Date) {
    lock.lock()
    cached = value
    cachedAt = now
    lock.unlock()
  }

  public func invalidate() {
    lock.lock()
    cached = nil
    cachedAt = nil
    lock.unlock()
  }
}

/// Thread-safe TTL cache for raw JSON payloads (stats, credentials, limits, info)
/// so back-to-back refreshes do not re-fetch unchanged endpoints.
public final class TTLDataCache: @unchecked Sendable {
  private struct Entry {
    let data: Data
    let storedAt: Date
  }

  private let lock = NSLock()
  private var entries: [String: Entry] = [:]

  public init() {}

  public func data(forKey key: String, ttl: TimeInterval, now: Date) -> Data? {
    lock.lock()
    defer { lock.unlock() }
    guard let entry = entries[key], now.timeIntervalSince(entry.storedAt) < ttl else { return nil }
    return entry.data
  }

  public func store(_ data: Data, forKey key: String, now: Date) {
    lock.lock()
    defer { lock.unlock() }
    entries[key] = Entry(data: data, storedAt: now)
  }

  public func invalidate() {
    lock.lock()
    defer { lock.unlock() }
    entries.removeAll()
  }
}

public struct UsageLoader: Sendable {
  public typealias ToolScanner = @Sendable (String?, DisplayLanguage) -> [ExternalToolDisplay]
  public typealias LocalModelReader = @Sendable () -> LocalOpenCodeModelState
  public typealias AntigravityScanner = @Sendable (Date, DisplayLanguage) -> AntigravityActivityInfo

  private let cli: OpenCodeCLI
  private let http: HTTPClient
  private let toolScanner: ToolScanner
  private let localModelReader: LocalModelReader
  private let antigravityScanner: AntigravityScanner
  private let modelCache: ModelCatalogCache
  private let dataCache: TTLDataCache

  public init(
    cli: OpenCodeCLI = OpenCodeCLI(),
    http: HTTPClient = HTTPClient(),
    toolScanner: @escaping ToolScanner = { version, language in LocalToolInspector.scan(openCodeVersion: version, language: language) },
    localModelReader: @escaping LocalModelReader = LocalOpenCodeStateReader.read,
    antigravityScanner: @escaping AntigravityScanner = { now, language in LocalToolInspector.scanAntigravityActivity(now: now, language: language) },
    modelCacheTTL: TimeInterval = 300
  ) {
    self.cli = cli
    self.http = http
    self.toolScanner = toolScanner
    self.localModelReader = localModelReader
    self.antigravityScanner = antigravityScanner
    self.modelCache = ModelCatalogCache(ttl: modelCacheTTL)
    self.dataCache = TTLDataCache()
  }

  public func invalidateModelCache() {
    modelCache.invalidate()
    dataCache.invalidate()
  }

  public func load(
    selectedSessionID: String? = nil,
    now: Date = Date(),
    timeZone: TimeZone = .current,
    forceRefreshModels: Bool = false,
    language: DisplayLanguage = .th
  ) -> UsageSnapshot {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let startOfToday = calendar.startOfDay(for: now)
    let startOfTodayMs = Int64(startOfToday.timeIntervalSince1970 * 1000.0)
    let startOf7Days = calendar.date(byAdding: .day, value: -6, to: startOfToday) ?? startOfToday
    let startOf7DaysMs = Int64(startOf7Days.timeIntervalSince1970 * 1000.0)
    let monthComps = calendar.dateComponents([.year, .month], from: now)
    let startOfMonth = calendar.date(from: monthComps) ?? startOfToday
    let startOfMonthMs = Int64(startOfMonth.timeIntervalSince1970 * 1000.0)
    let tzEncoded = timeZone.identifier.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "UTC"
    // Force-refresh (menu Refresh button) bypasses every cache; ordinary
    // SSE/polling refreshes reuse payloads younger than their TTL.
    let bypassCache = forceRefreshModels
    let cliForCache = cli
    let dataCacheRef = dataCache
    func fetchCached<T: Decodable>(_ path: String, ttl: TimeInterval, as type: T.Type) -> T? {
      if !bypassCache, let data = dataCacheRef.data(forKey: path, ttl: ttl, now: now) {
        return try? JSONDecoder().decode(type, from: data)
      }
      // Only cache payloads that actually decode, so one malformed response
      // is not re-served for the whole TTL.
      guard let data = try? cliForCache.getRaw(path),
            let decoded = try? JSONDecoder().decode(type, from: data)
      else { return nil }
      dataCacheRef.store(data, forKey: path, now: now)
      return decoded
    }
    let statsPath = "/api/experimental/session/stats?from=\(startOfTodayMs)&timezone=\(tzEncoded)"
    let weeklyStatsPath = "/api/experimental/session/stats?from=\(startOf7DaysMs)&timezone=\(tzEncoded)"
    let monthlyStatsPath = "/api/experimental/session/stats?from=\(startOfMonthMs)&timezone=\(tzEncoded)"

    let localModelState = localModelReader()

    let group = DispatchGroup()
    let queue = DispatchQueue.global(qos: .userInitiated)

    let activeSlot = LockedSlot<Result<ActiveSessionsResponse, Error>?>(nil)
    let recentSlot = LockedSlot<SessionListResponse?>(nil)
    let modelsSlot = LockedSlot<Result<ModelsResponse, Error>?>(nil)
    let quotaSlot = LockedSlot<ParsedQuota?>(nil)
    let statsSlot = LockedSlot<SessionStatsResponse?>(nil)
    let weeklyStatsSlot = LockedSlot<SessionStatsResponse?>(nil)
    let monthlyStatsSlot = LockedSlot<SessionStatsResponse?>(nil)
    let credsSlot = LockedSlot<CredentialsResponse?>(nil)
    let infoSlot = LockedSlot<OpenCodeInfoResponse?>(nil)
    let ollamaTagsSlot = LockedSlot<OllamaTagsResponse?>(nil)
    let ollamaPSSlot = LockedSlot<OllamaPSResponse?>(nil)
    let lmStudioSlot = LockedSlot<LMStudioModelsResponse?>(nil)

    group.enter()
    queue.async {
      defer { group.leave() }
      activeSlot.set(Result { try cli.get("/api/session/active", as: ActiveSessionsResponse.self) })
    }

    group.enter()
    queue.async {
      defer { group.leave() }
      recentSlot.set(try? cli.get("/api/session?limit=30", as: SessionListResponse.self))
    }

    if !forceRefreshModels, let cachedModels = modelCache.validValue(now: now) {
      modelsSlot.set(.success(cachedModels))
    } else {
      group.enter()
      queue.async {
        defer { group.leave() }
        let result = Result { try cli.get("/api/model", as: ModelsResponse.self) }
        if case .success(let fetched) = result {
          modelCache.store(fetched, now: now)
        }
        modelsSlot.set(result)
      }
    }

    group.enter()
    queue.async {
      defer { group.leave() }
      if !bypassCache, let data = dataCache.data(forKey: "/api/experimental/usage/limits", ttl: 30, now: now) {
        quotaSlot.set(QuotaFormatter.parse(from: data, now: now, timeZone: timeZone, language: language))
      } else if let data = try? cli.getRaw("/api/experimental/usage/limits") {
        dataCache.store(data, forKey: "/api/experimental/usage/limits", now: now)
        quotaSlot.set(QuotaFormatter.parse(from: data, now: now, timeZone: timeZone, language: language))
      }
    }

    group.enter()
    queue.async {
      defer { group.leave() }
      statsSlot.set(fetchCached(statsPath, ttl: 20, as: SessionStatsResponse.self))
    }

    group.enter()
    queue.async {
      defer { group.leave() }
      weeklyStatsSlot.set(fetchCached(weeklyStatsPath, ttl: 20, as: SessionStatsResponse.self))
    }

    group.enter()
    queue.async {
      defer { group.leave() }
      monthlyStatsSlot.set(fetchCached(monthlyStatsPath, ttl: 20, as: SessionStatsResponse.self))
    }

    group.enter()
    queue.async {
      defer { group.leave() }
      credsSlot.set(fetchCached("/api/credential", ttl: 30, as: CredentialsResponse.self))
    }

    group.enter()
    queue.async {
      defer { group.leave() }
      infoSlot.set(fetchCached("/api/info", ttl: 300, as: OpenCodeInfoResponse.self))
    }

    group.enter()
    queue.async {
      defer { group.leave() }
      ollamaTagsSlot.set(try? http.get("http://127.0.0.1:11434/api/tags", timeout: 1.5, as: OllamaTagsResponse.self))
    }

    group.enter()
    queue.async {
      defer { group.leave() }
      ollamaPSSlot.set(try? http.get("http://127.0.0.1:11434/api/ps", timeout: 1.5, as: OllamaPSResponse.self))
    }

    group.enter()
    queue.async {
      defer { group.leave() }
      lmStudioSlot.set(try? http.get("http://127.0.0.1:1234/v1/models", timeout: 1.2, as: LMStudioModelsResponse.self))
    }

    group.wait()

    let parsedQuota = quotaSlot.get()
    let dailyStats = statsSlot.get()
    let weeklyStats = weeklyStatsSlot.get()
    let monthlyStats = monthlyStatsSlot.get()
    let recentSessions = recentSlot.get()
    let creds = credsSlot.get()?.data ?? []
    let openCodeVersion = infoSlot.get()?.version

    let openRouterKey = creds.first { $0.integrationID == "openrouter" && $0.active }?.value?.key
    let hasGoogleKey = creds.contains { $0.integrationID == "google" && $0.active && ($0.value?.key?.isEmpty == false) }
    let deepSeekKey = creds.first { $0.integrationID == "deepseek" && $0.active }?.value?.key
    let hasOpenAIKey = creds.contains { $0.integrationID == "openai" && $0.active && ($0.value?.key?.isEmpty == false) }
    let hasAnthropicKey = creds.contains { $0.integrationID == "anthropic" && $0.active && ($0.value?.key?.isEmpty == false) }
    let hasGroqKey = creds.contains { $0.integrationID == "groq" && $0.active && ($0.value?.key?.isEmpty == false) }

    let orKeySlot = LockedSlot<OpenRouterKeyData?>(nil)
    let orCreditsSlot = LockedSlot<OpenRouterCreditsData?>(nil)
    let deepSeekBalanceSlot = LockedSlot<DeepSeekBalanceResponse?>(nil)
    let phase2Group = DispatchGroup()

    if let openRouterKey, !openRouterKey.isEmpty {
      let headers = ["Authorization": "Bearer \(openRouterKey)"]
      phase2Group.enter()
      queue.async {
        defer { phase2Group.leave() }
        orKeySlot.set((try? http.get("https://openrouter.ai/api/v1/key", headers: headers, as: OpenRouterKeyResponse.self))?.data)
      }
      phase2Group.enter()
      queue.async {
        defer { phase2Group.leave() }
        orCreditsSlot.set((try? http.get("https://openrouter.ai/api/v1/credits", headers: headers, as: OpenRouterCreditsResponse.self))?.data)
      }
    }

    if let deepSeekKey, !deepSeekKey.isEmpty {
      let headers = ["Authorization": "Bearer \(deepSeekKey)"]
      phase2Group.enter()
      queue.async {
        defer { phase2Group.leave() }
        deepSeekBalanceSlot.set(try? http.get("https://api.deepseek.com/user/balance", headers: headers, as: DeepSeekBalanceResponse.self))
      }
    }

    let externalTools = toolScanner(openCodeVersion, language)
    let agActivity = antigravityScanner(now, language)

    func buildProviders() -> [ProviderCardDisplay] {
      var list: [ProviderCardDisplay] = [
        ProviderFormatter.openRouterCard(
          keyData: orKeySlot.get(),
          credits: orCreditsSlot.get(),
          hasCredential: openRouterKey != nil,
          now: now,
          timeZone: timeZone,
          language: language
        ),
        ProviderFormatter.googleCard(
          hasCredential: hasGoogleKey,
          dailyStats: dailyStats?.data,
          language: language
        ),
        ProviderFormatter.ollamaCard(
          tags: ollamaTagsSlot.get(),
          ps: ollamaPSSlot.get(),
          language: language
        ),
      ]
      if let lmCard = ProviderFormatter.lmStudioCard(models: lmStudioSlot.get(), language: language) {
        list.append(lmCard)
      }
      if let dsCard = ProviderFormatter.deepSeekCard(
        hasCredential: deepSeekKey != nil,
        balance: deepSeekBalanceSlot.get(),
         dailyStats: dailyStats?.data,
         language: language
       ) {
        list.append(dsCard)
      }
      if let openAICard = ProviderFormatter.apiProviderCard(
        id: "openai",
        name: "OpenAI API",
        providerIDs: ["openai"],
        dashboardURL: "https://platform.openai.com/usage",
        hasCredential: hasOpenAIKey,
        dailyStats: dailyStats?.data,
        language: language
      ) {
        list.append(openAICard)
      }
      if let anthropicCard = ProviderFormatter.apiProviderCard(
        id: "anthropic",
        name: "Anthropic API",
        providerIDs: ["anthropic"],
        dashboardURL: "https://console.anthropic.com/settings/billing",
        hasCredential: hasAnthropicKey,
        dailyStats: dailyStats?.data,
        language: language
      ) {
        list.append(anthropicCard)
      }
      if let groqCard = ProviderFormatter.apiProviderCard(
        id: "groq",
        name: "Groq API",
        providerIDs: ["groq"],
        dashboardURL: "https://console.groq.com/settings/limits",
        hasCredential: hasGroqKey,
        dailyStats: dailyStats?.data,
        language: language
      ) {
        list.append(groqCard)
      }
      return ProviderFormatter.sortedForDisplay(list)
    }

    do {
      guard let activeResult = activeSlot.get() else {
        throw UsageLoaderError.failed(language == .th ? "ไม่ได้รับข้อมูล active session" : "No active session data received")
      }
      let active = try activeResult.get()

      let targetSessionID: String?
      if selectedSessionID == LocalOpenCodeModelState.cliSentinelID
          || selectedSessionID == LocalOpenCodeModelState.draftSentinelID
      {
        targetSessionID = nil
      } else if let selectedSessionID {
        targetSessionID = selectedSessionID
      } else if let activeID = active.data.keys.sorted().first {
        targetSessionID = activeID
      } else if let desktopID = localModelState.desktopActiveSessionID,
                recentSessions?.data.contains(where: { $0.id == desktopID }) == true
      {
        targetSessionID = desktopID
      } else if localModelState.desktopDraftModel != nil {
        targetSessionID = nil
      } else {
        targetSessionID = recentSessions?.data.first?.id
      }

      var sessionDetail: SessionDetailResponse?
      var context: ContextResponse?
      var models: ModelsResponse?

      if let sessionID = targetSessionID {
        let contextSlot = LockedSlot<Result<ContextResponse, Error>?>(nil)
        let detailSlot = LockedSlot<SessionDetailResponse?>(nil)

        let alreadyInRecent = recentSessions?.data.contains { $0.id == sessionID } ?? false
        if !alreadyInRecent {
          phase2Group.enter()
          queue.async {
            defer { phase2Group.leave() }
            detailSlot.set(try? cli.get("/api/session/\(sessionID)", as: SessionDetailResponse.self))
          }
        }

        phase2Group.enter()
        queue.async {
          defer { phase2Group.leave() }
          contextSlot.set(Result { try cli.get("/api/session/\(sessionID)/context", as: ContextResponse.self) })
        }

        phase2Group.wait()

        sessionDetail = detailSlot.get()
        if let ctxResult = contextSlot.get() {
          context = try ctxResult.get()
        }
        if let modelsResult = modelsSlot.get() {
          models = try modelsResult.get()
        } else {
          models = try cli.get("/api/model", as: ModelsResponse.self)
        }
      } else {
        phase2Group.wait()
        if let modelsResult = modelsSlot.get() {
          models = try? modelsResult.get()
        }
      }

      return SnapshotBuilder.make(
        active: active,
        recentSessions: recentSessions,
        selectedSessionID: selectedSessionID,
        session: sessionDetail,
        context: context,
        models: models,
        localModelState: localModelState,
        parsedQuota: parsedQuota,
        dailyStats: dailyStats,
        weeklyStats: weeklyStats,
        monthlyStats: monthlyStats,
        providers: buildProviders(),
        externalTools: externalTools,
        antigravityActivity: agActivity,
        fetchError: nil,
        now: now,
        timeZone: timeZone,
        language: language
      )
    } catch {
      phase2Group.wait()
      return SnapshotBuilder.make(
        active: nil,
        recentSessions: recentSessions,
        selectedSessionID: selectedSessionID,
        session: nil,
        context: nil,
        models: nil,
        localModelState: localModelState,
        parsedQuota: parsedQuota,
        dailyStats: dailyStats,
        weeklyStats: weeklyStats,
        monthlyStats: monthlyStats,
        providers: buildProviders(),
        externalTools: externalTools,
        antigravityActivity: agActivity,
        fetchError: String(describing: error),
        now: now,
        timeZone: timeZone,
        language: language
      )
    }
  }
}
