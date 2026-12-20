import SwiftUI
import PlayerCore

@main
struct PlayerApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup("Player") {
            ContentView()
                .environmentObject(model)
                .environmentObject(model.controller)
                .frame(minWidth: 720, minHeight: 480)
        }
        .commands {
            CommandMenu("Playback") {
                Button("Play/Pause") { model.controller.togglePlayPause() }
                    .keyboardShortcut("p", modifiers: .command)
                Button("Next") { model.controller.next() }
                    .keyboardShortcut(.rightArrow, modifiers: .command)
                Button("Previous") { model.controller.previous() }
                    .keyboardShortcut(.leftArrow, modifiers: .command)
            }
        }
    }
}

/// App wiring: source + engine → PlayerController. Kotlin counterpart: android/PlayerApp.kt.
@MainActor
final class AppModel: ObservableObject {
    let controller: PlayerController
    @Published private(set) var source: LocalFileSource
    @Published private(set) var libraryFolder: URL
    private var nowPlaying: NowPlaying?

    init() {
        let folder = LibraryLocation.load()
        let source = LocalFileSource(root: folder)
        self.libraryFolder = folder
        self.source = source
        self.controller = PlayerController(engine: AVPlayerEngine(), sources: SourceRegistry([source]))
        self.nowPlaying = NowPlaying(controller: controller)
    }

    func chooseFolder(_ url: URL) {
        LibraryLocation.save(url)
        libraryFolder = url
        source = LocalFileSource(root: url)
        controller.setSources(SourceRegistry([source]))
    }
}
