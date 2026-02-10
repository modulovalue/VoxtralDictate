import Cocoa
import Carbon.HIToolbox

// MARK: - Global Hotkey Manager (Carbon RegisterEventHotKey)

class HotkeyManager {
    var onHotkeyPressed: (() -> Void)?
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?

    func startListening() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        // Install a Carbon event handler for hotkey events
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            hotKeyCallback,
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerRef
        )
        guard status == noErr else {
            print("[HotkeyManager] Failed to install event handler: \(status)")
            return
        }

        // Register Option+Shift+D as the global hotkey
        var hotKeyID = EventHotKeyID(
            signature: OSType(0x56444854), // "VDHT"
            id: 1
        )
        let modifiers: UInt32 = UInt32(optionKey | shiftKey)
        let regStatus = RegisterEventHotKey(
            UInt32(kVK_ANSI_D),
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
        if regStatus != noErr {
            print("[HotkeyManager] Failed to register hotkey: \(regStatus)")
        } else {
            print("[HotkeyManager] Registered Option+Shift+D")
        }
    }

    func stopListening() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
        if let ref = eventHandlerRef {
            RemoveEventHandler(ref)
            eventHandlerRef = nil
        }
    }

    deinit {
        stopListening()
    }
}

// C-compatible callback for Carbon event handler
private func hotKeyCallback(
    _ nextHandler: EventHandlerCallRef?,
    _ event: EventRef?,
    _ userData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let userData = userData else { return OSStatus(eventNotHandledErr) }
    let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
    DispatchQueue.main.async {
        manager.onHotkeyPressed?()
    }
    return noErr
}

// MARK: - Text Injector

class TextInjector {
    func pasteText(_ text: String) {
        print("[TextInjector] Accessibility trusted: \(AXIsProcessTrusted())")
        print("[TextInjector] Frontmost app: \(NSWorkspace.shared.frontmostApplication?.localizedName ?? "none")")

        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        print("[TextInjector] Text on clipboard, will paste in 200ms")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            print("[TextInjector] Pasting now to: \(NSWorkspace.shared.frontmostApplication?.localizedName ?? "none")")

            let src = CGEventSource(stateID: .combinedSessionState)
            let vDown = CGEvent(keyboardEventSource: src, virtualKey: UInt16(kVK_ANSI_V), keyDown: true)
            let vUp = CGEvent(keyboardEventSource: src, virtualKey: UInt16(kVK_ANSI_V), keyDown: false)
            vDown?.flags = .maskCommand
            vUp?.flags = .maskCommand
            vDown?.post(tap: .cgSessionEventTap)
            vUp?.post(tap: .cgSessionEventTap)
            print("[TextInjector] CGEvent posted")
        }
    }
}
