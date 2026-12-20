package player.android

import android.content.ContentUris
import android.content.Context
import android.provider.MediaStore
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import player.core.MusicSource
import player.core.PlayableMedia
import player.core.Track

/** Local music on the phone, read through Android's MediaStore (real tags, no file walking). */
class MediaStoreSource(private val context: Context) : MusicSource {
    override val id = "local"
    override val displayName = "On this phone"

    @Volatile private var cache: List<Track>? = null

    override suspend fun tracks(): List<Track> = cache ?: query().also { cache = it }

    fun invalidate() { cache = null }

    override suspend fun resolve(track: Track) = PlayableMedia(uri = track.locator)

    private suspend fun query(): List<Track> = withContext(Dispatchers.IO) {
        val collection = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.DURATION,
        )
        val tracks = mutableListOf<Track>()
        context.contentResolver.query(
            collection, projection,
            "${MediaStore.Audio.Media.IS_MUSIC} != 0", null,
            "${MediaStore.Audio.Media.ARTIST} COLLATE NOCASE, ${MediaStore.Audio.Media.ALBUM} COLLATE NOCASE, ${MediaStore.Audio.Media.TRACK}",
        )?.use { c ->
            val idCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val albumIdCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
            val durCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            while (c.moveToNext()) {
                val mediaId = c.getLong(idCol)
                tracks += Track(
                    id = mediaId.toString(),
                    sourceId = id,
                    title = c.getString(titleCol) ?: "Unknown",
                    artist = c.getString(artistCol)?.takeUnless { it == MediaStore.UNKNOWN_STRING },
                    album = c.getString(albumCol),
                    durationMs = c.getLong(durCol).takeIf { it > 0 },
                    locator = ContentUris.withAppendedId(collection, mediaId).toString(),
                    artworkUri = "content://media/external/audio/albumart/${c.getLong(albumIdCol)}",
                )
            }
        }
        tracks
    }
}
