import Foundation

/// Where the library lives, persisted across launches.
///
/// The app runs in the macOS App Sandbox. The `assets.music.read-only`
/// entitlement grants read access to ~/Music. Any other folder you pick is
/// remembered with a security-scoped bookmark, so access survives restarts.
enum LibraryLocation {
    private static let bookmarkKey = "libraryBookmark"

    /// The real ~/Music. Inside the sandbox, NSHomeDirectory() points at the app's container instead.
    static var defaultMusicFolder: URL {
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(fileURLWithPath: home).appendingPathComponent("Music", isDirectory: true)
    }

    /// The saved folder (with sandbox access started), or ~/Music.
    static func load() -> URL {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else { return defaultMusicFolder }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, bookmarkDataIsStale: &stale),
              url.startAccessingSecurityScopedResource() else {
            UserDefaults.standard.removeObject(forKey: bookmarkKey)
            return defaultMusicFolder
        }
        if stale { save(url) }
        return url
    }

    /// Persist a folder the user picked in the open panel.
    static func save(_ url: URL) {
        _ = url.startAccessingSecurityScopedResource()
        if let data = try? url.bookmarkData(options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
                                            includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(data, forKey: bookmarkKey)
        }
    }

    static func reset() { UserDefaults.standard.removeObject(forKey: bookmarkKey) }
}
