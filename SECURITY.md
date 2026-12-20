# Security and privacy choices

## No outside communication, enforced by the OS
- **No analytics, crash reporting, update checks, or lyric or metadata lookups.** None exist in either app.
- **macOS:**
  - The app runs in the **App Sandbox with no network entitlement**, so macOS itself blocks all network access.
  - It can only read: `~/Music` (read-only) and folders you explicitly pick (read-only, remembered via a security-scoped bookmark).
- **Android:** no `INTERNET` permission, so Android blocks all network access.
- Both engines refuse anything that isn't a local file or an HTTPS URL. Android only receives MediaStore `content://` URIs today.

## Nothing downloaded on your Mac
- Both apps are built on GitHub Actions with a read-only token and no stored credentials (`persist-credentials: false`). Your Mac only downloads the finished app.
- **macOS app: zero third-party dependencies.** Swift + SwiftUI + AVFoundation + MediaPlayer, all part of macOS. The build fetches nothing.
- **Android app: a short dependency list.** Kotlin coroutines, AndroidX Compose/Activity and Media3, all from Google and JetBrains. After running the `lock-deps` workflow and committing its output, every dependency is pinned in `*/gradle.lockfile` and checksum-verified in `gradle/verification-metadata.xml`.
- **Still to do:** pin the GitHub Actions to commit SHAs. Dependabot is configured to propose updates.

## Lessons from the Echo and Feishin reviews, applied
| Problem seen | Here |
|---|---|
| Echo loaded plugin code at runtime with no signature check | Sources are compiled in; there is no plugin loading |
| Echo auto-updated plugins silently | No updater of any kind |
| Echo's media service accepted any app | Android `PlaybackService` accepts only this app and trusted system controllers |
| Echo allowed cleartext HTTP everywhere | No network at all yet; engines accept HTTPS only |
| Feishin's UI could choose which binary and flags ran | No external processes: audio is AVFoundation and Media3 in-process |
| Feishin loaded remote analytics JS | Nothing remote is loaded |
| Feishin had no navigation guard on a privileged window | Native UIs, no web views |

## Known gaps
- **The macOS app is ad-hoc signed, not notarized.** That's fine for your own Mac. Distributing it would need an Apple Developer ID.
- **Android release builds use the debug key.** Create your own keystore before relying on it. Keep it out of the repo.
- **`LocalFileSource` (macOS) only plays files that resolve inside the library folder**, including symlinks to other drives. Loosen this deliberately if you need it.
