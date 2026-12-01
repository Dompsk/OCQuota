import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
  let store = UsageStore()
  private var menuBarController: MenuBarController?

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.accessory)
    let controller = MenuBarController(store: store)
    menuBarController = controller
    store.onMenuDropdownSizeChanged = { [weak controller] in
      controller?.resizeDropdownForCurrentMode()
    }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    // Never open a blank default window when re-launching OCQuota.app
    return false
  }
}

@main
@MainActor
enum OCQuotaMain {
  private static var appDelegate: AppDelegate?

  static func main() {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    appDelegate = delegate
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
  }
}
