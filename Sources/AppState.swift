import SwiftUI
import AVFoundation
import AppKit

@MainActor
class AppState: ObservableObject {
    @Published var isRecording = false {
        didSet { notifyChange() }
    }
    @Published var isProcessing = false {
        didSet { notifyChange() }
    }
    @Published var statusMessage = "Ready" {
        didSet { notifyChange() }
    }
    @Published var lastTranscript = "" {
        didSet { notifyChange() }
    }
    @Published var apiKey: String {
        didSet {
            UserDefaults.standard.set(apiKey, forKey: "voxtral_api_key")
        }
    }

    let audioRecorder = AudioRecorder()
    let voxtralClient = VoxtralClient()
    let textInjector = TextInjector()
    let hotkeyManager = HotkeyManager()

    init() {
        self.apiKey = UserDefaults.standard.string(forKey: "voxtral_api_key") ?? ""
        setupHotkey()
    }

    func setupHotkey() {
        hotkeyManager.onHotkeyPressed = { [weak self] in
            Task { @MainActor in
                self?.toggleRecording()
            }
        }
        hotkeyManager.startListening()
    }

    func toggleRecording() {
        if isRecording {
            stopAndTranscribe()
        } else {
            startRecording()
        }
    }

    private func startRecording() {
        guard !apiKey.isEmpty else {
            statusMessage = "Set API key in Settings"
            NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        do {
            try audioRecorder.startRecording()
            isRecording = true
            statusMessage = "Recording... (Option+Shift+D to stop)"
            NSSound(named: "Pop")?.play()
        } catch {
            statusMessage = "Mic error: \(error.localizedDescription)"
        }
    }

    private func stopAndTranscribe() {
        guard let audioURL = audioRecorder.stopRecording() else {
            statusMessage = "No audio recorded"
            isRecording = false
            return
        }

        isRecording = false
        isProcessing = true
        statusMessage = "Transcribing..."
        NSSound(named: "Tink")?.play()

        Task {
            do {
                let transcript = try await voxtralClient.transcribe(
                    audioURL: audioURL,
                    apiKey: apiKey
                )
                self.lastTranscript = transcript
                self.statusMessage = "Ready"
                self.isProcessing = false

                self.textInjector.pasteText(transcript)
                NSSound(named: "Glass")?.play()

                // Clean up temp file
                try? FileManager.default.removeItem(at: audioURL)
            } catch {
                self.statusMessage = "Error: \(error.localizedDescription)"
                self.isProcessing = false
            }
        }
    }

    private func notifyChange() {
        NotificationCenter.default.post(name: .appStateChanged, object: nil)
    }
}
