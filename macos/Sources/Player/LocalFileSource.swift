import AVFoundation
import PlayerCore

/// Local audio files under one folder, with tags read by AVFoundation.
/// Kotlin counterpart: android/MediaStoreSource.kt.
actor LocalFileSource: MusicSource {
    nonisolated let id = "local"
    nonisolated let displayName = "Local files"

    private let root: URL
    private var cache: [Track]?

    static let audioExtensions: Set<String> = ["mp3", "m4a", "aac", "alac", "flac", "wav", "aif", "aiff", "caf"]

    init(root: URL) { self.root = root.resolvingSymlinksInPath().standardizedFileURL }

    func tracks() async throws -> [Track] {
        if let cache { return cache }
        let scanned = await scan()
        cache = scanned
        return scanned
    }

    func resolve(_ track: Track) async throws -> PlayableMedia {
        let url = URL(fileURLWithPath: track.locator).resolvingSymlinksInPath().standardizedFileURL
        // Only ever play files inside the library folder.
        guard url.path.hasPrefix(root.path + "/") else { throw PlayerError.outsideLibrary }
        guard FileManager.default.fileExists(atPath: url.path) else { throw PlayerError.fileMissing }
        return PlayableMedia(url: url)
    }

    private func scan() async -> [Track] {
        let urls = audioFiles()
        let rootPath = root.path
        // Read tags concurrently, 8 files at a time.
        var tracks: [Track] = []
        tracks.reserveCapacity(urls.count)
        for chunkStart in stride(from: 0, to: urls.count, by: 8) {
            let chunk = urls[chunkStart..<min(chunkStart + 8, urls.count)]
            await withTaskGroup(of: Track.self) { group in
                for url in chunk { group.addTask { await Self.readTrack(url, rootPath: rootPath) } }
                for await t in group { tracks.append(t) }
            }
        }
        return tracks.sorted {
            ($0.artist?.lowercased() ?? "", $0.album?.lowercased() ?? "", $0.locator)
                < ($1.artist?.lowercased() ?? "", $1.album?.lowercased() ?? "", $1.locator)
        }
    }

    private func audioFiles() -> [URL] {
        guard let e = FileManager.default.enumerator(
            at: root, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }
        var out: [URL] = []
        for case let url as URL in e where Self.audioExtensions.contains(url.pathExtension.lowercased()) {
            out.append(url)
        }
        return out
    }

    private static func readTrack(_ url: URL, rootPath: String) async -> Track {
        let relative = String(url.standardizedFileURL.path.dropFirst(rootPath.count + 1))
        let parts = relative.split(separator: "/").map(String.init)
        // Folder-layout fallback (Artist/Album/NN Title.ext) when tags are missing.
        var title = url.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: #"^\d{1,3}[\s._-]+"#, with: "", options: .regularExpression)
        var artist = parts.count >= 3 ? parts[parts.count - 3] : nil
        var album = parts.count >= 2 ? parts[parts.count - 2] : nil
        var durationMs: Int64?

        let asset = AVURLAsset(url: url)
        if let items = try? await asset.load(.commonMetadata) {
            if let v = await string(items, .commonIdentifierTitle) { title = v }
            if let v = await string(items, .commonIdentifierArtist) { artist = v }
            if let v = await string(items, .commonIdentifierAlbumName) { album = v }
        }
        if let d = try? await asset.load(.duration), d.isNumeric { durationMs = Int64(d.seconds * 1000) }

        return Track(id: relative, sourceId: "local", title: title, artist: artist,
                     album: album, durationMs: durationMs, locator: url.path)
    }

    private static func string(_ items: [AVMetadataItem], _ id: AVMetadataIdentifier) async -> String? {
        guard let item = AVMetadataItem.metadataItems(from: items, filteredByIdentifier: id).first,
              let value = try? await item.load(.stringValue),
              !value.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        return value
    }
}
