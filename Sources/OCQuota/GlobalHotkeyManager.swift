import Carbon.HIToolbox
import Foundation

/// Registers a system-wide global hotkey (`⌥⇧O` — Option + Shift + O) via Carbon HIToolbox.
/// Does NOT require macOS Accessibility permissions.
@MainActor
final class GlobalHotkeyManager {
  nonisolated(unsafe) private var hotKeyRef: EventHotKeyRef?
  nonisolated(unsafe) private var eventHandlerRef: EventHandlerRef?
  private var onTrigger: (() -> Void)?

  private static let signature: OSType = 0x4F435154 // 'OCQT'
  private static let hotKeyID: UInt32 = 1

  init(onTrigger: @escaping () -> Void) {
    self.onTrigger = onTrigger
    installHandler()
  }

  deinit {
    if let ref = hotKeyRef {
      UnregisterEventHotKey(ref)
    }
    if let handler = eventHandlerRef {
      RemoveEventHandler(handler)
    }
  }

  func setEnabled(_ enabled: Bool) {
    if enabled {
      register()
    } else {
      unregister()
    }
  }

  private func installHandler() {
    var eventSpec = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard),
      eventKind: UInt32(kEventHotKeyPressed)
    )
    let selfPtr = Unmanaged.passUnretained(self).toOpaque()
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, userData -> OSStatus in
        guard let userData, let event else { return noErr }
        var hkID = EventHotKeyID()
        let status = GetEventParameter(
          event,
          EventParamName(kEventParamDirectObject),
          EventParamType(typeEventHotKeyID),
          nil,
          MemoryLayout<EventHotKeyID>.size,
          nil,
          &hkID
        )
        guard status == noErr, hkID.signature == GlobalHotkeyManager.signature else { return noErr }
        let manager = Unmanaged<GlobalHotkeyManager>.fromOpaque(userData).takeUnretainedValue()
        Task { @MainActor in
          manager.onTrigger?()
        }
        return noErr
      },
      1,
      &eventSpec,
      selfPtr,
      &eventHandlerRef
    )
  }

  private func register() {
    guard hotKeyRef == nil else { return }
    let id = EventHotKeyID(signature: Self.signature, id: Self.hotKeyID)
    var ref: EventHotKeyRef?
    let modifiers = UInt32(optionKey | shiftKey)
    let status = RegisterEventHotKey(
      UInt32(kVK_ANSI_O),
      modifiers,
      id,
      GetApplicationEventTarget(),
      0,
      &ref
    )
    if status == noErr {
      hotKeyRef = ref
    }
  }

  private func unregister() {
    if let ref = hotKeyRef {
      UnregisterEventHotKey(ref)
      hotKeyRef = nil
    }
  }
}
