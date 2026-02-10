# VoxtralDictate

macOS menu bar dictation app. Hold a hotkey, speak, release, and the transcript is pasted at your cursor. Uses the [Voxtral Transcribe](https://mistral.ai/news/voxtral-transcribe-2) batch API by Mistral.

## Usage

- **Option+Shift+D** toggles recording on/off (works globally in any app)
- Sound feedback: Pop (start recording), Tink (stop/transcribing), Glass (text pasted)
- Red "REC" label in menu bar while recording
- Transcribed text is pasted at the current cursor position via clipboard + simulated Cmd+V
- "Copy Last Transcript" in the menu as fallback

## Setup

1. Get a Mistral API key at [console.mistral.ai](https://console.mistral.ai)
2. Build and run the app
3. Click the mic icon in the menu bar, go to Settings, enter the API key
4. Grant Accessibility permission (required for text paste). The menu shows a "Grant Accessibility Permission..." button that triggers the macOS prompt.
5. Restart the app after granting Accessibility (AXIsProcessTrusted caches per process)

## Build

Requires [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```
xcodegen generate
xcodebuild build -project VoxtralDictate.xcodeproj -scheme VoxtralDictate -configuration Debug
open ~/Library/Developer/Xcode/DerivedData/VoxtralDictate-*/Build/Products/Debug/VoxtralDictate.app
```

## Architecture

```
Sources/
  VoxtralDictateApp.swift   - App entry point, NSStatusItem menu bar, settings view
  AppState.swift             - Shared state, orchestrates record/transcribe/paste flow
  AudioRecorder.swift        - AVAudioEngine mic capture, writes to temp WAV file
  VoxtralClient.swift        - Multipart POST to Voxtral batch API (voxtral-mini-latest)
  SystemIntegration.swift    - Carbon RegisterEventHotKey (global hotkey), CGEvent paste
Resources/
  Info.plist                 - LSUIElement=true (menu bar only, no Dock icon)
  VoxtralDictate.entitlements - Audio input entitlement
project.yml                  - XcodeGen project spec
```

## Permissions

| Permission | Why | How |
|---|---|---|
| Microphone | Audio capture | Automatic system prompt on first use |
| Accessibility | CGEvent paste (Cmd+V simulation) | Must be manually granted in System Settings, or via the menu button |

## License

MIT
