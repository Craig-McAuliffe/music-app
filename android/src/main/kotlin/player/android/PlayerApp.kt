package player.android

import android.app.Application
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import player.core.PlayerController
import player.core.SourceRegistry

/**
 * Holds the single shared player for the whole process, so the UI and the
 * background PlaybackService see the same queue. Mirrors macos/Sources/Player/PlayerApp.swift (AppModel).
 */
class PlayerApp : Application() {
    val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    lateinit var localSource: MediaStoreSource private set
    lateinit var engine: ExoEngine private set
    lateinit var controller: PlayerController private set

    override fun onCreate() {
        super.onCreate()
        localSource = MediaStoreSource(this)
        engine = ExoEngine(this, scope)
        controller = PlayerController(engine, SourceRegistry(listOf(localSource)), scope)
    }
}
