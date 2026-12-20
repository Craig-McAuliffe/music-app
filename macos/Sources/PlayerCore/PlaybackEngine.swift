import Foundation

/// Low-level audio output for one item at a time. Kotlin: `PlaybackEngine`.
/// Implementations call their callbacks on the main thread.
@MainActor
public protocol PlaybackEngine: AnyObject {
    var onStateChange: ((EngineState) -> Void)? { get set }
    /// Called when the current item finishes on its own.
    var onEnded: (() -> Void)? { get set }

    /// `track` is for display (Now Playing), not for locating the audio.
    func load(_ media: PlayableMedia, track: Track, startPlaying: Bool)
    func play()
    func pause()
    func seek(toMs positionMs: Int64)
    func stop()
}

public struct EngineState: Sendable {
    public var isPlaying = false
    public var positionMs: Int64 = 0
    public var durationMs: Int64?
    public var error: String?
    public init() {}
}
