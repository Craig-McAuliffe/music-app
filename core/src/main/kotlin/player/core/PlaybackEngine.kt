package player.core

import kotlinx.coroutines.flow.StateFlow

/** Low-level audio output for one item at a time (ExoPlayer on Android). */
interface PlaybackEngine {
    val state: StateFlow<EngineState>

    /** Called when the current item finishes on its own. */
    var onEnded: (() -> Unit)?

    /** [track] is for display (notifications, now-playing), not for locating the audio. */
    fun load(media: PlayableMedia, track: Track, startPlaying: Boolean = true)
    fun play()
    fun pause()
    fun seekTo(positionMs: Long)
    fun stop()
    fun release()
}

data class EngineState(
    val isPlaying: Boolean = false,
    val positionMs: Long = 0,
    val durationMs: Long? = null,
    val error: String? = null,
)
