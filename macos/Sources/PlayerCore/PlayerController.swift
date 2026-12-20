import Foundation
import Combine

/// The app-facing player. Owns the queue, asks the right `MusicSource` to
/// resolve each track, and drives a `PlaybackEngine`. Kotlin: `PlayerController`.
@MainActor
public final class PlayerController: ObservableObject {
    @Published public private(set) var state = PlayerState()

    private let engine: any PlaybackEngine
    private var sources: SourceRegistry
    private var queue = PlayQueue()
    private var loadTask: Task<Void, Never>?

    public init(engine: any PlaybackEngine, sources: SourceRegistry) {
        self.engine = engine
        self.sources = sources
        engine.onEnded = { [weak self] in
            guard let self else { return }
            self.playTrack(self.queue.onTrackEnded())
        }
        engine.onStateChange = { [weak self] e in
            guard let self else { return }
            self.state.isPlaying = e.isPlaying
            self.state.positionMs = e.positionMs
            self.state.durationMs = e.durationMs ?? self.state.current?.durationMs
            self.state.error = e.error
        }
    }

    /// Swap sources, e.g. after choosing a different library folder.
    public func setSources(_ registry: SourceRegistry) { sources = registry }

    public func playQueue(_ tracks: [Track], startIndex: Int = 0) {
        queue.set(tracks, startIndex: startIndex)
        playTrack(queue.current)
    }

    public func togglePlayPause() {
        guard state.current != nil else { return }
        state.isPlaying ? engine.pause() : engine.play()
    }

    public func next() { playTrack(queue.next()) }

    /// Restarts the current track if more than 3s in, otherwise goes back one.
    public func previous() {
        if state.positionMs > 3_000 { engine.seek(toMs: 0) } else { playTrack(queue.previous()) }
    }

    public func jump(to index: Int) { playTrack(queue.jump(to: index)) }
    public func seek(toMs ms: Int64) { engine.seek(toMs: ms) }

    public func setShuffle(_ enabled: Bool) {
        queue.setShuffle(enabled)
        publishQueue()
    }

    public func cycleRepeat() {
        switch queue.repeatMode {
        case .off: queue.repeatMode = .all
        case .all: queue.repeatMode = .one
        case .one: queue.repeatMode = .off
        }
        publishQueue()
    }

    private func playTrack(_ track: Track?) {
        publishQueue()
        guard let track else { engine.stop(); return }
        loadTask?.cancel()
        let registry = sources
        loadTask = Task { [weak self] in
            do {
                let media = try await registry.source(for: track).resolve(track)
                guard !Task.isCancelled, let self else { return }
                self.engine.load(media, track: track, startPlaying: true)
            } catch {
                self?.state.error = "Can't play \(track.title): \(error.localizedDescription)"
            }
        }
    }

    private func publishQueue() {
        let indexChanged = queue.currentIndex != state.index
        state.queue = queue.tracks
        state.index = queue.currentIndex
        state.shuffle = queue.shuffle
        state.repeatMode = queue.repeatMode
        if indexChanged { state.positionMs = 0 }
    }
}
