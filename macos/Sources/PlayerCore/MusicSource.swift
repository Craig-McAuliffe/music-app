import Foundation

/// The extension point for every place music can come from. Kotlin: `MusicSource`.
///
/// Today: local files. Later, each streaming service is another conforming type
/// compiled into the app. Deliberately no runtime plugin loading.
public protocol MusicSource: Sendable {
    var id: String { get }
    var displayName: String { get }
    func tracks() async throws -> [Track]
    func search(_ query: String) async throws -> [Track]
    /// Turn a track into something an engine can play. Called just before playback.
    func resolve(_ track: Track) async throws -> PlayableMedia
}

public extension MusicSource {
    /// Default search is a case-insensitive match over the library. Remote sources should override it.
    func search(_ query: String) async throws -> [Track] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        let all = try await tracks()
        guard !q.isEmpty else { return all }
        return all.filter { t in
            [t.title, t.artist, t.album].compactMap { $0 }.contains { $0.lowercased().contains(q) }
        }
    }
}

/// Looks up the source for a track. Kotlin: `SourceRegistry`.
public struct SourceRegistry: Sendable {
    private let byId: [String: any MusicSource]
    public let all: [any MusicSource]

    public init(_ sources: [any MusicSource]) {
        all = sources
        byId = Dictionary(sources.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    public func source(for track: Track) throws -> any MusicSource {
        guard let s = byId[track.sourceId] else { throw PlayerError.noSource(track.sourceId) }
        return s
    }
}

public enum PlayerError: LocalizedError {
    case noSource(String)
    case outsideLibrary
    case fileMissing

    public var errorDescription: String? {
        switch self {
        case .noSource(let id): return "No source registered for '\(id)'"
        case .outsideLibrary: return "File is outside the library folder"
        case .fileMissing: return "File no longer exists"
        }
    }
}
