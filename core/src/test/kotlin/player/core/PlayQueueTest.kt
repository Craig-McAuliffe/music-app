package player.core

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import kotlin.random.Random

class PlayQueueTest {
    private val tracks = (0 until 5).map { Track(id = "$it", sourceId = "t", title = "T$it", locator = "$it") }

    @Test fun `plays in order and stops at end`() {
        val q = PlayQueue().apply { set(tracks, 3) }
        assertEquals("3", q.current?.id)
        assertEquals("4", q.next()?.id)
        assertNull(q.next())
    }

    @Test fun `repeat all wraps`() {
        val q = PlayQueue().apply { set(tracks, 4); repeat = RepeatMode.ALL }
        assertEquals("0", q.next()?.id)
        assertEquals("4", q.previous()?.id)
    }

    @Test fun `repeat one only applies to natural end`() {
        val q = PlayQueue().apply { set(tracks, 1); repeat = RepeatMode.ONE }
        assertEquals("1", q.onTrackEnded()?.id)
        assertEquals("2", q.next()?.id)
    }

    @Test fun `shuffle keeps current track and visits all`() {
        val q = PlayQueue(Random(42)).apply { set(tracks, 2); setShuffle(true) }
        assertEquals("2", q.current?.id)
        val seen = mutableSetOf(q.current!!.id)
        while (true) seen += (q.next() ?: break).id
        assertEquals(tracks.map { it.id }.toSet(), seen)
    }
}
