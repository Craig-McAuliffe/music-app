import SwiftUI
import PlayerCore

/// Library list plus now-playing bar. Kotlin counterpart: android/MainActivity.kt.
struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var controller: PlayerController
    @State private var library: [Track] = []
    @State private var query = ""
    @State private var loading = true
    @State private var pickingFolder = false
    @State private var selection = Set<Track.ID>()

    var body: some View {
        VStack(spacing: 0) {
            trackList
            Divider()
            NowPlayingBar()
        }
        .searchable(text: $query, prompt: "Search \(library.count) tracks")
        .toolbar {
            ToolbarItem {
                Button { pickingFolder = true } label: {
                    Label(model.libraryFolder.lastPathComponent, systemImage: "folder")
                }
                .help("Choose music folder")
            }
        }
        .fileImporter(isPresented: $pickingFolder, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result { model.chooseFolder(url) }
        }
        .task(id: TaskKey(folder: model.libraryFolder, query: query)) {
            loading = library.isEmpty
            library = (try? await model.source.search(query)) ?? []
            loading = false
        }
    }

    @ViewBuilder private var trackList: some View {
        if loading {
            ProgressView("Reading your library…").frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if library.isEmpty {
            ContentUnavailableView(
                query.isEmpty ? "No music found" : "No matches",
                systemImage: "music.note",
                description: Text(query.isEmpty ? "Add audio files to \(model.libraryFolder.path) or choose another folder." : "")
            )
        } else {
            Table(library, selection: $selection) {
                TableColumn("Title") { t in
                    Text(t.title).fontWeight(controller.state.current?.key == t.key ? .semibold : .regular)
                }
                TableColumn("Artist") { t in Text(t.artist ?? "").foregroundStyle(.secondary) }
                TableColumn("Album") { t in Text(t.album ?? "").foregroundStyle(.secondary) }
                TableColumn("Time") { t in Text(formatTime(t.durationMs ?? 0)).monospacedDigit().foregroundStyle(.secondary) }
                    .width(56)
            }
            // Double-click (or Return) plays from that track.
            .contextMenu(forSelectionType: Track.ID.self) { _ in } primaryAction: { ids in
                guard let id = ids.first, let i = library.firstIndex(where: { $0.id == id }) else { return }
                controller.playQueue(library, startIndex: i)
            }
        }
    }

    private struct TaskKey: Equatable { let folder: URL; let query: String }
}

struct NowPlayingBar: View {
    @EnvironmentObject private var controller: PlayerController
    @State private var scrubbing: Double?

    var body: some View {
        let s = controller.state
        let duration = Double(s.durationMs ?? 0)
        VStack(spacing: 6) {
            HStack {
                Text(formatTime(Int64(scrubbing ?? Double(s.positionMs)))).monospacedDigit()
                Slider(
                    value: Binding(get: { scrubbing ?? Double(s.positionMs) }, set: { scrubbing = $0 }),
                    in: 0...max(duration, 1),
                    onEditingChanged: { editing in
                        if !editing, let v = scrubbing { controller.seek(toMs: Int64(v)); scrubbing = nil }
                    }
                )
                .disabled(duration <= 0)
                Text(formatTime(Int64(duration))).monospacedDigit()
            }
            .font(.caption).foregroundStyle(.secondary)

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.current?.title ?? "Nothing playing").font(.headline).lineLimit(1)
                    Text(s.error ?? [s.current?.artist, s.current?.album].compactMap { $0 }.joined(separator: " · "))
                        .font(.subheadline).lineLimit(1)
                        .foregroundStyle(s.error != nil ? .red : .secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button { controller.setShuffle(!s.shuffle) } label: { Image(systemName: "shuffle") }
                    .foregroundStyle(s.shuffle ? Color.accentColor : .secondary)
                Button(action: controller.previous) { Image(systemName: "backward.fill") }
                Button(action: controller.togglePlayPause) {
                    Image(systemName: s.isPlaying ? "pause.circle.fill" : "play.circle.fill").font(.system(size: 30))
                }
                Button(action: controller.next) { Image(systemName: "forward.fill") }
                Button(action: controller.cycleRepeat) {
                    Image(systemName: s.repeatMode == .one ? "repeat.1" : "repeat")
                }
                .foregroundStyle(s.repeatMode == .off ? .secondary : Color.accentColor)
            }
            .buttonStyle(.borderless)
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
    }
}

func formatTime(_ ms: Int64) -> String {
    let s = max(ms, 0) / 1000
    return String(format: "%d:%02d", s / 60, s % 60)
}
