package player.core

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

/**
 * The app-facing player, identical on both platforms. Owns the queue, asks the
 * right [MusicSource] to resolve each track, and drives a [PlaybackEngine].
 */
class PlayerController(
    private val engine: PlaybackEngine,
    private val sources: SourceRegistry,
    private val scope: CoroutineScope,
) {
    private val queue = PlayQueue()
    private val _state = MutableStateFlow(PlayerState())
    val state: StateFlow<PlayerState> = _state.asStateFlow()
    private var loadJob: Job? = null

    init {
        // Engines may call back from their own threads; hop onto the controller's scope.
        engine.onEnded = { scope.launch { playTrack(queue.onTrackEnded()) } }
        scope.launch {
            engine.state.collect { e ->
                _state.update {
                    it.copy(
                        isPlaying = e.isPlaying,
                        positionMs = e.positionMs,
                        durationMs = e.durationMs ?: it.current?.durationMs,
                        error = e.error,
                    )
                }
            }
        }
    }

    fun playQueue(tracks: List<Track>, startIndex: Int = 0) {
        queue.set(tracks, startIndex)
        playTrack(queue.current)
    }

    fun togglePlayPause() {
        val s = _state.value
        when {
            s.current == null -> return
            s.isPlaying -> engine.pause()
            else -> engine.play()
        }
    }

    fun next() = playTrack(queue.next())

    /** Restarts the current track if more than 3s in, otherwise goes back one. */
    fun previous() {
        if (_state.value.positionMs > 3_000) engine.seekTo(0) else playTrack(queue.previous())
    }

    fun jumpTo(index: Int) = playTrack(queue.jumpTo(index))
    fun seekTo(positionMs: Long) = engine.seekTo(positionMs)

    fun setShuffle(enabled: Boolean) {
        queue.setShuffle(enabled)
        publishQueue()
    }

    fun cycleRepeat() {
        queue.repeat = when (queue.repeat) {
            RepeatMode.OFF -> RepeatMode.ALL
            RepeatMode.ALL -> RepeatMode.ONE
            RepeatMode.ONE -> RepeatMode.OFF
        }
        publishQueue()
    }

    fun release() = engine.release()

    private fun playTrack(track: Track?) {
        publishQueue()
        if (track == null) {
            engine.stop()
            return
        }
        loadJob?.cancel()
        loadJob = scope.launch {
            val media = runCatching { sources.forTrack(track).resolve(track) }
                .getOrElse { err ->
                    _state.update { it.copy(error = "Can't play ${track.title}: ${err.message}") }
                    return@launch
                }
            engine.load(media, track, startPlaying = true)
        }
    }

    private fun publishQueue() {
        _state.update {
            it.copy(
                queue = queue.tracks,
                index = queue.currentIndex,
                shuffle = queue.shuffle,
                repeat = queue.repeat,
                positionMs = if (queue.currentIndex != it.index) 0 else it.positionMs,
            )
        }
    }
}
