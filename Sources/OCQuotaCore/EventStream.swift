import Foundation

/// Lightweight Server-Sent Events (SSE) subscriber for OpenCode's local `/api/event` stream.
/// Triggers a debounced callback whenever session, message, or model events arrive so
/// OCQuota updates almost instantaneously without hammering the server.
public final class OpenCodeEventWatcher: @unchecked Sendable {
  private struct LocalServiceConfig: Decodable {
    let url: String
    let password: String?
  }

  private struct SSEEnvelope: Decodable {
    struct PayloadData: Decodable {
      struct StatusObj: Decodable {
        let type: String?
      }
      let status: StatusObj?
    }
    let type: String?
    let data: PayloadData?
  }

  private let lock = NSLock()
  private var streamTask: Task<Void, Never>?
  private var debounceTask: Task<Void, Never>?
  private var isStopped = false

  private let debounceMilliseconds: UInt64
  private let onRelevantEvent: @Sendable (String) -> Void
  private let onActivityStateChanged: @Sendable (Bool) -> Void
  private let onConnectionChanged: @Sendable (Bool) -> Void

  /// Event types emitted by OpenCode that imply token/session/model state may have changed.
  public static let relevantEventPrefixes: [String] = [
    "session.",
    "message.",
    "model.",
    "credential.",
    "usage.",
  ]

  public init(
    debounceMilliseconds: UInt64 = 650,
    onRelevantEvent: @escaping @Sendable (String) -> Void,
    onActivityStateChanged: @escaping @Sendable (Bool) -> Void = { _ in },
    onConnectionChanged: @escaping @Sendable (Bool) -> Void = { _ in }
  ) {
    self.debounceMilliseconds = debounceMilliseconds
    self.onRelevantEvent = onRelevantEvent
    self.onActivityStateChanged = onActivityStateChanged
    self.onConnectionChanged = onConnectionChanged
  }

  deinit {
    stop()
  }

  public func start() {
    lock.lock()
    if streamTask != nil {
      lock.unlock()
      return
    }
    isStopped = false
    let task = Task.detached(priority: .utility) { [weak self] in
      guard let self else { return }
      await self.runLoop()
    }
    streamTask = task
    lock.unlock()
  }

  public func stop() {
    lock.lock()
    isStopped = true
    let task = streamTask
    let debounce = debounceTask
    streamTask = nil
    debounceTask = nil
    lock.unlock()

    task?.cancel()
    debounce?.cancel()
    onConnectionChanged(false)
  }

  /// Pure helper for unit testing SSE `data:` line classification.
  public static func parseRelevantEventType(fromLine line: String) -> String? {
    let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmed.hasPrefix("data:") else { return nil }
    let payload = trimmed.dropFirst("data:".count).trimmingCharacters(in: .whitespaces)
    guard !payload.isEmpty,
          let data = payload.data(using: .utf8),
          let envelope = try? JSONDecoder().decode(SSEEnvelope.self, from: data),
          let eventType = envelope.type,
          !eventType.isEmpty
    else { return nil }

    if eventType == "server.connected" || eventType == "server.heartbeat" {
      return nil
    }
    if relevantEventPrefixes.contains(where: { eventType.hasPrefix($0) }) {
      return eventType
    }
    return nil
  }

  /// Pure helper that detects busy/idle transitions from SSE lines for the Live Response Timer.
  /// Returns `true` when AI starts working, `false` when AI goes idle, or `nil` if unrelated.
  public static func parseActivityBusyState(fromLine line: String) -> Bool? {
    let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmed.hasPrefix("data:") else { return nil }
    let payload = trimmed.dropFirst("data:".count).trimmingCharacters(in: .whitespaces)
    guard !payload.isEmpty,
          let data = payload.data(using: .utf8),
          let envelope = try? JSONDecoder().decode(SSEEnvelope.self, from: data),
          let eventType = envelope.type
    else { return nil }

    if eventType == "session.idle" { return false }
    if eventType == "session.busy" { return true }
    if eventType == "session.status", let st = envelope.data?.status?.type?.lowercased() {
      if st == "busy" || st == "running" { return true }
      if st == "idle" { return false }
    }
    return nil
  }

  private func checkStopped() -> Bool {
    lock.lock()
    defer { lock.unlock() }
    return isStopped
  }

  private func scheduleDebouncedTrigger(eventType: String) {
    let delayMs = debounceMilliseconds
    let callback = onRelevantEvent

    lock.lock()
    debounceTask?.cancel()
    debounceTask = Task.detached(priority: .utility) {
      try? await Task.sleep(nanoseconds: delayMs * 1_000_000)
      guard !Task.isCancelled else { return }
      callback(eventType)
    }
    lock.unlock()
  }

  private func runLoop() async {
    var backoffSeconds: UInt64 = 2

    while !Task.isCancelled && !checkStopped() {
      guard let request = buildSSERequest() else {
        onConnectionChanged(false)
        try? await Task.sleep(nanoseconds: backoffSeconds * 1_000_000_000)
        backoffSeconds = min(15, backoffSeconds * 2)
        continue
      }

      do {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 90
        config.timeoutIntervalForResource = 0
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }

        let (bytes, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
          onConnectionChanged(false)
          try? await Task.sleep(nanoseconds: backoffSeconds * 1_000_000_000)
          backoffSeconds = min(15, backoffSeconds * 2)
          continue
        }

        backoffSeconds = 2
        onConnectionChanged(true)

        for try await line in bytes.lines {
          if Task.isCancelled || checkStopped() { break }
          if let busy = Self.parseActivityBusyState(fromLine: line) {
            onActivityStateChanged(busy)
          }
          if let eventType = Self.parseRelevantEventType(fromLine: line) {
            scheduleDebouncedTrigger(eventType: eventType)
          }
        }
      } catch {
        // Connection dropped or OpenCode server restarted — retry with backoff.
      }

      onConnectionChanged(false)
      if Task.isCancelled || checkStopped() { break }
      try? await Task.sleep(nanoseconds: backoffSeconds * 1_000_000_000)
      backoffSeconds = min(15, backoffSeconds * 2)
    }
  }

  private func buildSSERequest() -> URLRequest? {
    let home = FileManager.default.homeDirectoryForCurrentUser.path
    let servicePath = "\(home)/.local/state/opencode/service.json"
    guard let configData = FileManager.default.contents(atPath: servicePath),
          let config = try? JSONDecoder().decode(LocalServiceConfig.self, from: configData)
    else { return nil }

    let base = config.url.hasSuffix("/") ? String(config.url.dropLast()) : config.url
    guard let url = URL(string: "\(base)/api/event") else { return nil }

    var request = URLRequest(url: url, timeoutInterval: 90)
    request.httpMethod = "GET"
    request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
    request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
    if let password = config.password, !password.isEmpty {
      let token = Data("opencode:\(password)".utf8).base64EncodedString()
      request.setValue("Basic \(token)", forHTTPHeaderField: "Authorization")
    }
    return request
  }
}
