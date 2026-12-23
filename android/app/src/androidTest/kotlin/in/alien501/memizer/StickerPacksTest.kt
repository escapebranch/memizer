package `in`.alien501.memizer

import android.content.Context
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.net.Uri
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import kotlin.math.abs
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Makes real sticker packs on a device and holds them to WhatsApp's rules,
 * which are strict: one bad file and it refuses the whole pack.
 *
 *     cd android && ./gradlew app:connectedDebugAndroidTest
 */
@RunWith(AndroidJUnit4::class)
class StickerPacksTest {
    private val context: Context = InstrumentationRegistry.getInstrumentation().targetContext
    private val id = "test-pack"

    @After
    fun cleanUp() {
        StickerPacks.remove(context, id)
        StickerPacks.remove(context, "test-other")
    }

    /** A file from this test's assets, as one on disk. */
    private fun asset(name: String): File {
        val file = File(context.cacheDir, "test-$name")
        InstrumentationRegistry.getInstrumentation().context.assets.open(name)
            .use { input -> file.outputStream().use(input::copyTo) }
        return file
    }

    private fun request(source: String, file: String?, sound: String? = null) = StickerRequest(
        source = source,
        path = file?.let { asset(it).path },
        emoji = "😂",
        text = "Text of $source",
        soundSource = sound,
        soundPath = sound?.let { asset(it).path },
    )

    private fun save(
        animated: Boolean,
        vararg requests: StickerRequest,
        previous: String? = null,
        identifier: String = id,
    ) = StickerPacks.save(context, identifier, previous, "Test", animated, requests.toList()) {}

    private fun fileOf(sticker: Sticker) = File(StickerPacks.folder(context, id), sticker.file)

    @Test
    fun stillStickersAreTheRightSize() {
        val bytes = StickerImages.still(asset("still.png"))!!
        assertTrue(bytes.size <= 100 * 1024)
        val picture = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
        assertEquals(512, picture.width)
        assertEquals(512, picture.height)
        assertNull("a still is not an animation", AnimatedWebp.inspect(bytes))
    }

    @Test
    fun gifsVideosAndStillsBecomeAnimations() {
        for (name in listOf("moving.gif", "clip.mp4", "still.png")) {
            val bytes = StickerImages.animated(asset(name))!!
            val info = AnimatedWebp.inspect(bytes)!!
            assertTrue("$name: ${bytes.size} bytes", bytes.size <= 500 * 1024)
            assertEquals(name, 512, info.width)
            assertEquals(name, 512, info.height)
            assertTrue("$name: ${info.frames} frames", info.frames > 1)
            assertTrue("$name: ${info.durationMs} ms", info.durationMs in 16..10_000)
        }
    }

    @Test
    fun theQuickVideoReaderSeesWhatTheSystemSees() {
        val clip = asset("clip.mp4")
        val mine = VideoFrames.read(clip, listOf(0, 1000, 5000), 480)!!
        val system = MediaMetadataRetriever().apply { setDataSource(clip.path) }
        for ((index, time) in listOf(0, 1000, 5000).withIndex()) {
            val theirs = system.getFrameAtTime(time * 1000L, MediaMetadataRetriever.OPTION_CLOSEST)!!
            var difference = 0L
            for (y in 0 until 360 step 7) for (x in 0 until 480 step 7) {
                val a = mine[index].getPixel(x, y)
                val b = theirs.getPixel(x, y)
                for (shift in 0..16 step 8) difference += abs((a shr shift and 0xFF) - (b shr shift and 0xFF))
            }
            val average = difference / (52 * 69 * 3)
            // Android versions differ a little in how they convert colours.
            assertTrue("frame at $time ms is off by $average", average < 20)
        }
    }

    @Test
    fun anAnimatedStickerIsKeptAsItIs() {
        val first = StickerImages.animated(asset("moving.gif"))!!
        val file = File(context.cacheDir, "test-ready.webp").apply { writeBytes(first) }
        assertTrue(first.contentEquals(StickerImages.animated(file)))
    }

    @Test
    fun soundsAreShortSmallAndHaveNoEditList() {
        for (name in listOf("long.mp3", "clip.mp4")) {
            val target = File(context.cacheDir, "test-sound.m4a")
            assertTrue(name, StickerSounds.convert(asset(name), target))
            assertTrue(name, target.length() <= 256 * 1024)
            assertFalse(name, String(target.readBytes(), Charsets.ISO_8859_1).contains("edts"))
            val retriever = MediaMetadataRetriever().apply { setDataSource(target.path) }
            val length = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)!!.toInt()
            assertTrue("$name: $length ms", length in 9_000..10_000)
        }
    }

    @Test
    fun aPictureHasNoSound() {
        assertFalse(StickerSounds.convert(asset("still.png"), File(context.cacheDir, "test-none.m4a")))
    }

    @Test
    fun savingAgainKeepsWhatWasConverted() {
        save(false, request("a", "still.png"), request("b", "still.png"), request("c", "still.png", "long.mp3"))
        val before = StickerPacks.read(context, id)!!
        val sound = File(StickerPacks.folder(context, id), before.stickers[2].sound!!).readBytes()
        Thread.sleep(2)

        // The vault no longer has the files; the pack keeps its own copies.
        val gone = StickerRequest("c", null, "🔥", "New text", "long.mp3", null)
        val result = save(false, gone, request("a", null), request("x", null), previous = id)

        val after = StickerPacks.read(context, id)!!
        assertEquals(listOf("x"), result.failed)
        assertEquals(listOf("c", "a"), after.stickers.map { it.source })
        assertEquals("🔥", after.stickers[0].emoji)
        assertTrue(sound.contentEquals(File(StickerPacks.folder(context, id), after.stickers[0].sound!!).readBytes()))
        assertTrue(fileOf(after.stickers[1]).isFile)
        assertNotEquals("WhatsApp must see a new version", before.version, after.version)
    }

    @Test
    fun aNewIdentifierReplacesTheOldPack() {
        save(false, request("a", "still.png"))
        save(true, request("a", "still.png"), previous = id, identifier = "test-other")
        assertNull(StickerPacks.read(context, id))
        assertTrue(StickerPacks.read(context, "test-other")!!.animated)
    }

    @Test
    fun packsFromVersion104StillOpen() {
        save(false, request("a", "still.png"))
        File(StickerPacks.folder(context, id), "pack.json").writeText(
            """{"name":"Old","version":"1","stickers":[{"file":"01.webp","emojis":["😂"],"text":"t"}]}""",
        )
        val pack = StickerPacks.read(context, id)!!
        assertEquals("file-01.webp", pack.stickers.single().source)
        assertFalse(pack.animated)
        val result = save(false, request("file-01.webp", null), previous = id)
        assertTrue(result.failed.isEmpty())
    }

    @Test
    fun aStillPackCanStartToMoveWithoutItsMemes() {
        save(false, request("a", "still.png"))
        val result = save(
            true, request("a", null), request("b", "moving.gif"),
            previous = id, identifier = "test-other",
        )
        assertTrue(result.failed.isEmpty())
        val folder = StickerPacks.folder(context, "test-other")
        for (sticker in StickerPacks.read(context, "test-other")!!.stickers) {
            assertTrue(AnimatedWebp.inspect(File(folder, sticker.file).readBytes())!!.frames > 1)
        }
    }

    @Test
    fun onlyPackFilesCanBeReached() {
        save(false, request("a", "still.png"))
        assertNotNull(StickerPacks.file(context, id, "01.webp"))
        for (name in listOf("pack.json", "../$id/01.webp", "..", "")) {
            assertNull(name, StickerPacks.file(context, id, name))
        }
        assertNull(StickerPacks.file(context, "..", "01.webp"))
    }

    @Test
    fun whatsAppSeesOnlyFinishedPacks() {
        val packs = Uri.parse("content://${StickerPackProvider.authority(context.packageName)}/metadata")
        fun count() = context.contentResolver.query(packs, null, null, null, null)!!.use { rows ->
            var found = 0
            while (rows.moveToNext()) if (rows.getString(0) == id) found++
            found
        }
        save(false, request("a", "still.png"), request("b", "still.png"))
        assertEquals("two stickers are not a pack yet", 0, count())
        save(false, request("a", null), request("b", null), request("c", "still.png"), previous = id)
        assertEquals(1, count())
    }
}
