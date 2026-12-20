import Foundation

/// A playable track, whatever source it came from. Kotlin: `player.core.Track`.
public struct Track: Identifiable, Hashable, Sendable {
    /// Unique within its source.
    public let id: String
    /// Id of the `MusicSource` that produced it, e.g. "local".
    public let sourceId: String
    public var title: String
    public var artist: String?
    public var album: String?
    public var durationMs: Int64?
    /// Source-specific locator: a file path or a remote id.
    public let locator: String

    public var key: String { "\(sourceId):\(id)" }

    public init(id: String, sourceId: String, title: String, artist: String? = nil,
                album: String? = nil, durationMs: Int64? = nil, locator: String) {
        self.id = id; self.sourceId = sourceId; self.title = title; self.artist = artist
        self.album = album; self.durationMs = durationMs; self.locator = locator
    }
}

/// What an engine needs to play a track. Streaming sources can add auth headers
/// here instead of baking tokens into URLs. Kotlin: `PlayableMedia`.
public struct PlayableMedia: Sendable {
    public let url: URL
    public let headers: [String: String]
    public init(url: URL, headers: [String: String] = [:]) { self.url = url; self.headers = headers }
}

public enum RepeatMode: Sendable { case off, all, one }

/// Snapshot of the player, rendered by the UI. Kotlin: `PlayerState`.
public struct PlayerState: Sendable {
    public var queue: [Track] = []
    public var index: Int = -1
    public var isPlaying = false
    public var positionMs: Int64 = 0
    public var durationMs: Int64?
    public var shuffle = false
    public var repeatMode: RepeatMode = .off
    public var error: String?

    public var current: Track? { queue.indices.contains(index) ? queue[index] : nil }
    public init() {}
}
