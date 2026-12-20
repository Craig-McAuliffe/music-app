import AVFoundation
import PlayerCore

/// `PlaybackEngine` on AVFoundation, Apple's built-in audio stack.
/// Plays MP3, AAC/M4A, ALAC, FLAC, WAV, AIFF and CAF. Not Ogg/Opus.
/// Kotlin counterpart: android/ExoEngine.kt.
@MainActor
final class AVPlayerEngine: PlaybackEngine {
    var onStateChange: ((EngineState) -> Void)?
    var onEnded: (() -> Void)?

    private let player = AVPlayer()
    private var state = EngineState() { didSet { onStateChange?(state) } }
    private var timeObserver: Any?
    private var statusObservation: NSKeyValueObservation?
    private var itemStatusObservation: NSKeyValueObservation?
    private var endObserver: NSObjectProtocol?

    init() {
        player.automaticallyWaitsToMinimizeStalling = true
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.5, preferredTimescale: 600), queue: .main
        ) { [weak self] time in
            MainActor.assumeIsolated { self?.state.positionMs = time.ms }
        }
        statusObservation = player.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            let playing = player.timeControlStatus != .paused
            Task { @MainActor in self?.state.isPlaying = playing }
        }
    }

    func load(_ media: PlayableMedia, track: Track, startPlaying: Bool) {
        guard media.url.isFileURL || media.url.scheme == "https" else {
            state.error = "Refusing to load unsupported URL"
            return
        }
        // Headers for future streaming sources. This options key is widely used
        // but not formally documented by Apple.
        let options: [String: Any] = media.headers.isEmpty ? [:] : ["AVURLAssetHTTPHeaderFieldsKey": media.headers]
        let item = AVPlayerItem(asset: AVURLAsset(url: media.url, options: options))

        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = NotificationCenter.default.addObserver(
            forName: AVPlayerItem.didPlayToEndTimeNotification, object: item, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.onEnded?() }
        }
        itemStatusObservation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            let duration = item.duration.isNumeric ? item.duration.ms : nil
            let failed = item.status == .failed ? (item.error?.localizedDescription ?? "Couldn't play this file") : nil
            Task { @MainActor in
                guard let self else { return }
                if let duration { self.state.durationMs = duration }
                if let failed { self.state.error = failed; self.state.isPlaying = false }
            }
        }

        state.positionMs = 0
        state.durationMs = track.durationMs
        state.error = nil
        player.replaceCurrentItem(with: item)
        if startPlaying { player.play() }
    }

    func play() { player.play() }
    func pause() { player.pause() }

    func seek(toMs positionMs: Int64) {
        player.seek(to: CMTime(value: positionMs, timescale: 1000), toleranceBefore: .zero, toleranceAfter: .zero)
        state.positionMs = positionMs
    }

    func stop() {
        player.pause()
        player.replaceCurrentItem(with: nil)
        state = EngineState()
    }
}

private extension CMTime {
    var ms: Int64 { isNumeric ? Int64(seconds * 1000) : 0 }
}
