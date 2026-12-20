package player.android

import androidx.media3.common.ForwardingPlayer
import androidx.media3.common.Player
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService

/**
 * Keeps playback alive in the background and provides the media notification,
 * lock-screen and Bluetooth controls.
 */
class PlaybackService : MediaSessionService() {
    private var session: MediaSession? = null

    override fun onCreate() {
        super.onCreate()
        val app = application as PlayerApp
        session = MediaSession.Builder(this, QueueAwarePlayer(app)).build()
    }

    // Only this app and trusted system controllers (SystemUI, Bluetooth, Android
    // Auto). Echo accepted any app on the device here.
    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaSession? =
        session.takeIf { controllerInfo.isTrusted || controllerInfo.packageName == packageName }

    override fun onDestroy() {
        session?.release() // the player itself belongs to PlayerApp
        session = null
        super.onDestroy()
    }
}

/**
 * ExoPlayer only ever holds the current track, so on its own the notification
 * would grey out next/previous. This forwards those buttons to the shared queue.
 */
private class QueueAwarePlayer(private val app: PlayerApp) : ForwardingPlayer(app.engine.player) {
    private val queueCommands = Player.Commands.Builder()
        .addAll(
            Player.COMMAND_SEEK_TO_NEXT, Player.COMMAND_SEEK_TO_NEXT_MEDIA_ITEM,
            Player.COMMAND_SEEK_TO_PREVIOUS, Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM,
        ).build()

    override fun getAvailableCommands(): Player.Commands =
        super.getAvailableCommands().buildUpon().addAll(queueCommands).build()

    override fun isCommandAvailable(command: Int): Boolean =
        queueCommands.contains(command) || super.isCommandAvailable(command)

    override fun hasNextMediaItem() = true
    override fun hasPreviousMediaItem() = true
    override fun seekToNext() = app.controller.next()
    override fun seekToNextMediaItem() = app.controller.next()
    override fun seekToPrevious() = app.controller.previous()
    override fun seekToPreviousMediaItem() = app.controller.previous()
}
