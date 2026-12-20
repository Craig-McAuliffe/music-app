package player.core

import kotlin.random.Random

/**
 * Pure queue logic: ordering, shuffle and repeat, with no I/O.
 * Both platforms use this so next/previous behave the same everywhere.
 */
class PlayQueue(private val random: Random = Random.Default) {
    var tracks: List<Track> = emptyList()
        private set

    /** Play order as indices into [tracks]. Identity when shuffle is off. */
    private var order: List<Int> = emptyList()
    private var position: Int = -1

    var shuffle: Boolean = false
        private set
    var repeat: RepeatMode = RepeatMode.OFF

    val currentIndex: Int get() = order.getOrNull(position) ?: -1
    val current: Track? get() = tracks.getOrNull(currentIndex)

    fun set(newTracks: List<Track>, startIndex: Int = 0) {
        tracks = newTracks
        rebuildOrder(keepIndex = if (newTracks.isEmpty()) -1 else startIndex.coerceIn(0, newTracks.lastIndex))
    }

    fun setShuffle(enabled: Boolean) {
        if (enabled == shuffle) return
        shuffle = enabled
        rebuildOrder(keepIndex = currentIndex)
    }

    /** Next track for an explicit "next" press. Repeat-one is ignored, as users expect. */
    fun next(): Track? = advance(userInitiated = true)

    /** Next track when the current one ends on its own. */
    fun onTrackEnded(): Track? = advance(userInitiated = false)

    fun previous(): Track? {
        if (order.isEmpty()) return null
        position = when {
            position > 0 -> position - 1
            repeat == RepeatMode.ALL -> order.lastIndex
            else -> 0
        }
        return current
    }

    fun jumpTo(index: Int): Track? {
        val p = order.indexOf(index)
        if (p < 0) return null
        position = p
        return current
    }

    private fun advance(userInitiated: Boolean): Track? {
        if (order.isEmpty()) return null
        if (!userInitiated && repeat == RepeatMode.ONE) return current
        return when {
            position < order.lastIndex -> { position++; current }
            repeat == RepeatMode.ALL -> {
                if (shuffle) rebuildOrder(keepIndex = -1)
                position = 0
                current
            }
            else -> null
        }
    }

    private fun rebuildOrder(keepIndex: Int) {
        val indices = tracks.indices.toList()
        order = if (!shuffle) indices else {
            val rest = indices.filter { it != keepIndex }.shuffled(random)
            if (keepIndex in indices) listOf(keepIndex) + rest else rest
        }
        position = if (keepIndex in indices) order.indexOf(keepIndex) else if (order.isEmpty()) -1 else 0
    }
}
