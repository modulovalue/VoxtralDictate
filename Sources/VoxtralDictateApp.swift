import SwiftUI

@main
struct VoxtralDictateApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            SettingsView()
                .environmentObject(appDelegate.appState)
        }
    }
}

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    let appState = AppState()
    private var statusItem: NSStatusItem!
    private var observer: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateStatusIcon()
        buildMenu()

        // Observe state changes to update the icon
        observer = NotificationCenter.default.addObserver(
            forName: .appStateChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateStatusIcon()
            self?.buildMenu()
        }
    }

    private func updateStatusIcon() {
        guard let button = statusItem.button else { return }

        if appState.isRecording {
            let config = NSImage.SymbolConfiguration(paletteColors: [.systemRed])
            button.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "Recording")?
                .withSymbolConfiguration(config)
            button.image?.isTemplate = false
            button.attributedTitle = NSAttributedString(
                string: " REC",
                attributes: [.foregroundColor: NSColor.systemRed, .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .bold)]
            )
        } else if appState.isProcessing {
            let config = NSImage.SymbolConfiguration(paletteColors: [.systemOrange])
            button.image = NSImage(systemSymbolName: "ellipsis.circle", accessibilityDescription: "Transcribing")?
                .withSymbolConfiguration(config)
            button.image?.isTemplate = false
            button.attributedTitle = NSAttributedString(string: "")
        } else {
            button.image = NSImage(systemSymbolName: "mic", accessibilityDescription: "VoxtralDictate")
            button.image?.isTemplate = true
            button.attributedTitle = NSAttributedString(string: "")
        }
    }

    private func buildMenu() {
        let menu = NSMenu()

        let statusItem = NSMenuItem(title: appState.statusMessage, action: nil, keyEquivalent: "")
        statusItem.isEnabled = false
        menu.addItem(statusItem)

        menu.addItem(.separator())

        let toggleTitle = appState.isRecording ? "Stop Recording" : "Start Recording"
        let toggleItem = NSMenuItem(title: toggleTitle, action: #selector(toggleRecording), keyEquivalent: "")
        toggleItem.target = self
        toggleItem.isEnabled = !appState.isProcessing
        menu.addItem(toggleItem)

        if !appState.lastTranscript.isEmpty {
            menu.addItem(.separator())

            let transcriptItem = NSMenuItem(
                title: String(appState.lastTranscript.prefix(80)),
                action: nil,
                keyEquivalent: ""
            )
            transcriptItem.isEnabled = false
            menu.addItem(transcriptItem)

            let copyItem = NSMenuItem(title: "Copy Last Transcript", action: #selector(copyTranscript), keyEquivalent: "c")
            copyItem.target = self
            menu.addItem(copyItem)
        }

        menu.addItem(.separator())

        let testItem = NSMenuItem(title: "Test Paste (3s delay, switch apps!)", action: #selector(testPaste), keyEquivalent: "")
        testItem.target = self
        menu.addItem(testItem)

        if AXIsProcessTrusted() {
            let accessItem = NSMenuItem(title: "Accessibility: Granted", action: nil, keyEquivalent: "")
            accessItem.isEnabled = false
            menu.addItem(accessItem)
        } else {
            let accessItem = NSMenuItem(title: "Grant Accessibility Permission...", action: #selector(openAccessibility), keyEquivalent: "")
            accessItem.target = self
            menu.addItem(accessItem)
        }

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let quitItem = NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        self.statusItem.menu = menu
    }

    @objc private func toggleRecording() {
        appState.toggleRecording()
    }

    @objc private func copyTranscript() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(appState.lastTranscript, forType: .string)
        NSSound(named: "Pop")?.play()
    }

    @objc private func testPaste() {
        // 3 second delay so user can click into another app
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            self.appState.textInjector.pasteText("Hello from VoxtralDictate!")
        }
    }

    @objc private func openAccessibility() {
        // This prompts macOS to show its own dialog with the app pre-identified
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    @objc private func openSettings() {
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

extension Notification.Name {
    static let appStateChanged = Notification.Name("appStateChanged")
}

struct SettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        Form {
            Section("Voxtral API") {
                SecureField("API Key", text: $appState.apiKey)
                    .textFieldStyle(.roundedBorder)

                Text("Get your API key at console.mistral.ai")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Usage") {
                Text("Global hotkey: Option + Shift + D (toggle recording)")
                Text("Or click the mic icon in the menu bar.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Permissions Required") {
                Text("Microphone - for audio capture")
                Text("Accessibility - for text paste (System Settings > Privacy > Accessibility)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .frame(width: 420, height: 260)
    }
}
