import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
  let store = UsageStore()
  private var menuBarController: MenuBarController?
  private var hotkeyManager: GlobalHotkeyManager?

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.accessory)
    let controller = MenuBarController(store: store)
    menuBarController = controller
    store.onMenuDropdownSizeChanged = { [weak controller] in
      controller?.resizeDropdownForCurrentMode()
    }

    let hk = GlobalHotkeyManager { [weak controller] in
      controller?.toggleDropdownFromHotkey()
    }
    hk.setEnabled(store.globalHotkeyEnabled)
    hotkeyManager = hk
    store.onGlobalHotkeyEnabledChanged = { [weak hk] enabled in
      hk?.setEnabled(enabled)
    }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    // If menu bar icon is hidden, re-opening OCQuota.app pops open the panel so the user is never locked out.
    if store.hideMenuBarItem {
      menuBarController?.toggleDropdownFromHotkey()
    }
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
