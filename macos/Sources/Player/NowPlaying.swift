import Combine
import MediaPlayer
import PlayerCore

/// Media keys, AirPods/headphone buttons and Control Center's Now Playing widget.
/// Kotlin counterpart: android/PlaybackService.kt (media session).
@MainActor
final class NowPlaying {
    private var cancellable: AnyCancellable?

    init(controller: PlayerController) {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak controller] _ in
            guard let c = controller, c.state.current != nil else { return .noActionableNowPlayingItem }
            if !c.state.isPlaying { c.togglePlayPause() }
            return .success
        }
        center.pauseCommand.addTarget { [weak controller] _ in
            guard let c = controller else { return .commandFailed }
            if c.state.isPlaying { c.togglePlayPause() }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak controller] _ in
            controller?.togglePlayPause(); return .success
        }
        center.nextTrackCommand.addTarget { [weak controller] _ in
            controller?.next(); return .success
        }
        center.previousTrackCommand.addTarget { [weak controller] _ in
            controller?.previous(); return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak controller] event in
            guard let e = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            controller?.seek(toMs: Int64(e.positionTime * 1000)); return .success
        }

        cancellable = controller.$state
            .removeDuplicates { $0.current?.key == $1.current?.key && $0.isPlaying == $1.isPlaying
                && abs($0.positionMs - $1.positionMs) < 2_000 && $0.durationMs == $1.durationMs }
            .sink { state in Self.publish(state) }
    }

    private static func publish(_ state: PlayerState) {
        let info = MPNowPlayingInfoCenter.default()
        guard let track = state.current else {
            info.nowPlayingInfo = nil
            info.playbackState = .stopped
            return
        }
        var dict: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: Double(state.positionMs) / 1000,
            MPNowPlayingInfoPropertyPlaybackRate: state.isPlaying ? 1.0 : 0.0,
        ]
        if let a = track.artist { dict[MPMediaItemPropertyArtist] = a }
        if let a = track.album { dict[MPMediaItemPropertyAlbumTitle] = a }
        if let d = state.durationMs { dict[MPMediaItemPropertyPlaybackDuration] = Double(d) / 1000 }
        info.nowPlayingInfo = dict
        info.playbackState = state.isPlaying ? .playing : .paused
    }
}
