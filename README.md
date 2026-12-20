# Player

A personal music player for macOS and Android. It plays local files now, and
streaming sources can be added later. All code is yours to change.

## How it's organised

| Folder | What it is |
|---|---|
| `macos/` | macOS app in **Swift**: SwiftUI, AVFoundation for audio, MediaPlayer for media keys and Control Center. Apple frameworks only, with **zero package dependencies**. |
| `android/` | Android app in **Kotlin**: Jetpack Compose, Media3 ExoPlayer, background playback service. |
| `core/` | Kotlin player logic used by Android. |
| `macos/Sources/PlayerCore/` | The same player logic in Swift, type for type. |

The two apps share a design, not code. Each has the same pieces with the same names:

| Concept | Swift (macOS) | Kotlin (Android) |
|---|---|---|
| Track, PlayerState, PlayableMedia | `PlayerCore/Models.swift` | `core/.../Models.kt` |
| Source interface | `MusicSource` protocol | `MusicSource` interface |
| Queue, shuffle, repeat | `PlayQueue.swift` | `PlayQueue.kt` |
| Player logic | `PlayerController.swift` | `PlayerController.kt` |
| Audio engine | `AVPlayerEngine.swift` | `ExoEngine.kt` |
| Local library | `LocalFileSource.swift` (file tags via AVFoundation) | `MediaStoreSource.kt` |
| System controls | `NowPlaying.swift` | `PlaybackService.kt` |
| Wiring and UI | `PlayerApp.swift`, `ContentView.swift` | `PlayerApp.kt`, `MainActivity.kt` |

A feature built on one side translates directly to the other. The queue tests exist on both sides (`PlayQueueTests.swift`, `PlayQueueTest.kt`) and should stay identical.

## Build

Everything is built on GitHub's machines. Nothing is built or downloaded on your Mac apart from the finished app.

- `.github/workflows/build.yml` runs on every push to `main`, or by hand under Actions → build → Run workflow. Download from the run's Artifacts:
  - `macos-app`: `Player-macos.zip` with `Player.app` inside
  - `android-apk`: the debug APK
- The macOS build downloads nothing at all: it's Swift against Apple's own frameworks.
- The Android build resolves Kotlin and AndroidX libraries through Gradle, on GitHub's machine. The Gradle files (`settings.gradle.kts`, `build.gradle.kts`, `core/`, `android/build.gradle.kts`, `gradle/`) are the Android build recipe only.
- `.github/workflows/lock-deps.yml`: run it by hand after the first green build and whenever you change Android dependency versions, then commit the files from its `locks` artifact. They pin every Android dependency by version and SHA-256.

## Run on the Mac

1. Download `Player-macos.zip` from the run's Artifacts, unzip it and move `Player.app` to /Applications.
2. First launch: right-click → Open. The app is ad-hoc signed, not notarized, so macOS quarantines the download once. Alternatively run `xattr -dr com.apple.quarantine /Applications/Player.app`.
3. It reads `~/Music` by default. Use the folder button in the toolbar to pick another folder; it's remembered.

Double-click a track to play. Media keys, AirPods controls and Control Center work. ⌘P plays or pauses, and ⌘← / ⌘→ skip tracks.
Formats: MP3, AAC/M4A, ALAC, FLAC, WAV, AIFF, CAF. Ogg/Opus aren't supported by AVFoundation.

## Run on Android

Copy the APK from the `android-apk` artifact to the phone and open it to install. You'll need to allow installs from that app once.

## Adding a streaming source later

1. Write the source on both sides: a type conforming to `MusicSource` (Swift) and a class implementing it (Kotlin), each with `tracks()`, `search()` and `resolve()`. `resolve()` returns a URL plus auth headers.
2. Register it in `AppModel` (`PlayerApp.swift`) and in `PlayerApp.kt`.
3. Allow network access, which is deliberately off today:
   - macOS: add `com.apple.security.network.client` to `macos/Support/Player.entitlements`
   - Android: add the `INTERNET` permission to `AndroidManifest.xml`

Sources are compiled into the apps, never downloaded or loaded at runtime. That was Echo's main security problem.

See `SECURITY.md` for the privacy and security choices.
