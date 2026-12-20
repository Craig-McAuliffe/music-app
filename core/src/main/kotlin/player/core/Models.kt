package player.core

/** A playable track, whatever source it came from. */
data class Track(
    /** Unique within its source. */
    val id: String,
    /** Id of the [MusicSource] that produced it, e.g. "local". */
    val sourceId: String,
    val title: String,
    val artist: String? = null,
    val album: String? = null,
    val durationMs: Long? = null,
    /** Source-specific locator: a file path, content:// URI, or a remote id. */
    val locator: String,
    val artworkUri: String? = null,
) {
    val key: String get() = "$sourceId:$id"
}

/**
 * What a playback engine actually needs to play a track. Streaming sources can
 * add auth headers here instead of baking tokens into URLs.
 */
data class PlayableMedia(
    val uri: String,
    val headers: Map<String, String> = emptyMap(),
)

enum class RepeatMode { OFF, ALL, ONE }

/** Snapshot of the player, rendered by both UIs. */
data class PlayerState(
    val queue: List<Track> = emptyList(),
    val index: Int = -1,
    val isPlaying: Boolean = false,
    val positionMs: Long = 0,
    val durationMs: Long? = null,
    val shuffle: Boolean = false,
    val repeat: RepeatMode = RepeatMode.OFF,
    val error: String? = null,
) {
    val current: Track? get() = queue.getOrNull(index)
}
