package player.core

/**
 * The extension point for every place music can come from.
 *
 * Today there is one implementation per platform for local files. A streaming
 * service later becomes another implementation of this interface, compiled into
 * the app. Deliberately no runtime plugin loading: that was the main security
 * problem found in Echo.
 */
interface MusicSource {
    /** Stable id, stored in [Track.sourceId]. */
    val id: String
    val displayName: String

    /** The whole library this source exposes. Fine for local files; paged APIs can come later. */
    suspend fun tracks(): List<Track>

    /** Default search is a case-insensitive match over the library. Remote sources should override it. */
    suspend fun search(query: String): List<Track> {
        val q = query.trim().lowercase()
        if (q.isEmpty()) return tracks()
        return tracks().filter { t ->
            listOfNotNull(t.title, t.artist, t.album).any { it.lowercase().contains(q) }
        }
    }

    /** Turn a track into something an engine can play. Called just before playback. */
    suspend fun resolve(track: Track): PlayableMedia
}

/** Looks up the source for a track. */
class SourceRegistry(sources: List<MusicSource>) {
    private val byId = sources.associateBy { it.id }
    val all: List<MusicSource> = sources
    fun forTrack(track: Track): MusicSource =
        byId[track.sourceId] ?: error("No source registered for '${track.sourceId}'")
}
