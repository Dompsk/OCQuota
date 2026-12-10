import AppKit
import Foundation
import UserNotifications

/// Posts macOS user notifications via UNUserNotificationCenter, falling back to
/// `osascript display notification` when permission is denied or unavailable
/// (e.g. running outside a signed app bundle during development).
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
  static let shared = NotificationManager()

  /// Set by MenuBarController so clicking a notification opens the dropdown.
  var onOpenRequested: (@MainActor @Sendable () -> Void)?

  private let center = UNUserNotificationCenter.current()
  private var didSetDelegate = false

  override init() {
    super.init()
  }

  private func ensureDelegate() {
    guard !didSetDelegate else { return }
    didSetDelegate = true
    center.delegate = self
    let openAction = UNNotificationAction(identifier: "OCQUOTA_OPEN_ACTION", title: "Open OCQuota", options: [.foreground])
    let category = UNNotificationCategory(identifier: "OCQUOTA_OPEN", actions: [openAction], intentIdentifiers: [], options: [])
    center.setNotificationCategories([category])
  }

  func requestAuthorizationIfNeeded() {
    ensureDelegate()
    center.getNotificationSettings { settings in
      guard settings.authorizationStatus == .notDetermined else { return }
      self.center.requestAuthorization(options: [.alert, .sound]) { granted, error in
        if let error {
          print("[OCQuota] notification authorization error: \(error.localizedDescription)")
        } else if granted {
          print("[OCQuota] notification authorization granted")
        }
      }
    }
  }

  func post(title: String, body: String, identifier: String = UUID().uuidString) {
    ensureDelegate()
    center.getNotificationSettings { settings in
      switch settings.authorizationStatus {
      case .authorized, .provisional, .ephemeral:
        self.schedule(title: title, body: body, identifier: identifier)
      case .notDetermined:
        self.center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
          if granted {
            self.schedule(title: title, body: body, identifier: identifier)
          } else {
            self.postViaOsascript(title: title, body: body)
          }
        }
      default:
        self.postViaOsascript(title: title, body: body)
      }
    }
  }

  private func schedule(title: String, body: String, identifier: String) {
    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    content.sound = .default
    content.categoryIdentifier = "OCQUOTA_OPEN"
    content.threadIdentifier = "ocquota"
    let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
    center.add(request) { error in
      if let error {
        print("[OCQuota] failed to schedule notification: \(error.localizedDescription)")
        self.postViaOsascript(title: title, body: body)
      }
    }
  }

  private func postViaOsascript(title: String, body: String) {
    func escape(_ value: String) -> String {
      value
        .replacingOccurrences(of: "\\", with: "\\\\")
        .replacingOccurrences(of: "\"", with: "\\\"")
        .replacingOccurrences(of: "\n", with: " ")
    }
    let script = "display notification \"\(escape(body))\" with title \"\(escape(title))\" sound name \"Glass\""
    DispatchQueue.global(qos: .utility).async {
      let proc = Process()
      proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
      proc.arguments = ["-e", script]
      try? proc.run()
    }
  }

  // MARK: - UNUserNotificationCenterDelegate

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    [.banner, .sound]
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse
  ) async {
    await MainActor.run {
      self.onOpenRequested?()
    }
  }
}
