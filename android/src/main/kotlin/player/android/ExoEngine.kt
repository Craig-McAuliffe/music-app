package player.android

import android.content.Context
import android.net.Uri
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import player.core.EngineState
import player.core.PlayableMedia
import player.core.PlaybackEngine
import player.core.Track

/** [PlaybackEngine] on ExoPlayer. Holds one item at a time; the shared PlayerController owns the queue. */
class ExoEngine(context: Context, scope: CoroutineScope) : PlaybackEngine {
    val player: ExoPlayer = ExoPlayer.Builder(context)
        .setAudioAttributes(
            AudioAttributes.Builder().setUsage(C.USAGE_MEDIA).setContentType(C.AUDIO_CONTENT_TYPE_MUSIC).build(),
            /* handleAudioFocus = */ true,
        )
        .setHandleAudioBecomingNoisy(true) // pause when headphones are unplugged
        .build()

    private val _state = MutableStateFlow(EngineState())
    override val state: StateFlow<EngineState> = _state.asStateFlow()
    override var onEnded: (() -> Unit)? = null

    init {
        player.addListener(object : Player.Listener {
            override fun onIsPlayingChanged(isPlaying: Boolean) = _state.update { it.copy(isPlaying = isPlaying) }
            override fun onPlaybackStateChanged(playbackState: Int) {
                if (playbackState == Player.STATE_READY) {
                    _state.update { it.copy(durationMs = player.duration.takeIf { d -> d != C.TIME_UNSET }) }
                }
                if (playbackState == Player.STATE_ENDED) onEnded?.invoke()
            }
            override fun onPlayerError(error: PlaybackException) =
                _state.update { it.copy(error = "Couldn't play this file (${error.errorCodeName})") }
        })
        // ExoPlayer doesn't push position updates, so poll while playing.
        scope.launch {
            while (isActive) {
                if (player.isPlaying) _state.update { it.copy(positionMs = player.currentPosition) }
                delay(500)
            }
        }
    }

    override fun load(media: PlayableMedia, track: Track, startPlaying: Boolean) {
        val scheme = Uri.parse(media.uri).scheme
        if (scheme !in ALLOWED_SCHEMES) {
            _state.update { it.copy(error = "Refusing to load unsupported URI") }
            return
        }
        val item = MediaItem.Builder()
            .setUri(Uri.parse(media.uri))
            .setMediaId(track.key)
            .setMediaMetadata(
                MediaMetadata.Builder()
                    .setTitle(track.title)
                    .setArtist(track.artist)
                    .setAlbumTitle(track.album)
                    .setArtworkUri(track.artworkUri?.let(Uri::parse))
                    .build(),
            )
            .build()
        _state.update { it.copy(positionMs = 0, durationMs = track.durationMs, error = null) }
        player.setMediaItem(item)
        player.prepare()
        player.playWhenReady = startPlaying
    }

    override fun play() = player.play()
    override fun pause() = player.pause()
    override fun seekTo(positionMs: Long) {
        player.seekTo(positionMs)
        _state.update { it.copy(positionMs = positionMs) }
    }
    override fun stop() = player.stop()
    override fun release() = player.release()

    private companion object {
        val ALLOWED_SCHEMES = setOf("content", "file", "https")
    }
}
