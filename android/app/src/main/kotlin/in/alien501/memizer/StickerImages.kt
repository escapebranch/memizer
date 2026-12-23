@file:Suppress("DEPRECATION") // Movie: still the only GIF reader that can seek.

package `in`.alien501.memizer

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.ImageDecoder
import android.graphics.Movie
import android.graphics.Paint
import android.graphics.RectF
import android.media.MediaMetadataRetriever
import android.os.Build
import java.io.ByteArrayOutputStream
import java.io.File
import kotlin.math.abs

/**
 * Turns pictures, GIFs and videos into sticker images that meet WhatsApp's
 * rules: WebP, 512 × 512, a still under 100 KB or an animation under 500 KB
 * and ten seconds.
 *
 * Each function returns null when the file cannot be read, or cannot be
 * made small enough.
 */
object StickerImages {
    private const val SIDE = 512
    private const val MARGIN = 16f
    private const val STILL_MAX_BYTES = 100 * 1024
    private const val ANIMATED_MAX_BYTES = 500 * 1024
    private const val MAX_DURATION_MS = 10_000

    private const val FRAMES_PER_SECOND = 10

    /**
     * Frames are held in memory while the right quality is searched for, a
     * megabyte each. Sixty gives ten a second for six seconds, and fewer
     * per second for longer clips. Before Android 8 they have to fit in the
     * app's own small heap.
     */
    private val maxFrames = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) 60 else 30

    private class Frame(val picture: Bitmap, val durationMs: Int)

    /** A still sticker from a picture. For a GIF, its first frame. */
    fun still(source: File): ByteArray? {
        val square = picture(source)?.let(::squared) ?: return null
        for (quality in 90 downTo 10 step 10) {
            val bytes = square.webp(quality)
            if (bytes.size <= STILL_MAX_BYTES) return bytes
        }
        return null
    }

    /**
     * An animated sticker from a GIF, a video or an animated sticker; at
     * most its first ten seconds.
     *
     * WhatsApp does not allow a still among animated stickers, so a plain
     * picture becomes an animation of two identical frames.
     */
    fun animated(source: File): ByteArray? = try {
        ready(source) ?: animation(source)
    } catch (e: OutOfMemoryError) {
        // One picture too large for this phone must not cost the whole pack.
        null
    }

    private fun animation(source: File): ByteArray? {
        val frames = gifFrames(source)
            ?: videoFrames(source)
            ?: picture(source)?.let(::squared)?.let { listOf(Frame(it, 500), Frame(it, 500)) }
            ?: return null

        // From best to worst: first give up quality, then smoothness.
        for ((quality, step) in listOf(75 to 1, 50 to 1, 30 to 1, 35 to 2, 15 to 2, 15 to 4)) {
            encode(frames, quality, step)?.let { return it }
        }
        return null
    }

    /** [source] as it is, when it already is a valid animated sticker. */
    private fun ready(source: File): ByteArray? {
        if (source.extension.lowercase() != "webp" || source.length() > ANIMATED_MAX_BYTES) return null
        val bytes = source.readBytes()
        val info = AnimatedWebp.inspect(bytes) ?: return null
        val valid = info.width == SIDE && info.height == SIDE && info.frames > 1 &&
            info.durationMs in 1..MAX_DURATION_MS
        return if (valid) bytes else null
    }

    /**
     * Packs every [step]th frame at [quality], or returns null as soon as
     * the result is too large.
     *
     * After the first, a frame stores only the rectangle that changed, which
     * is what keeps an animation with a quiet background small.
     */
    private fun encode(frames: List<Frame>, quality: Int, step: Int): ByteArray? {
        val file = AnimatedWebp(SIDE, SIDE)
        val shown = IntArray(SIDE * SIDE)
        val next = IntArray(SIDE * SIDE)
        val groups = frames.chunked(step)

        for ((index, group) in groups.withIndex()) {
            val picture = group.first().picture
            val duration = group.sumOf { it.durationMs }
            picture.getPixels(next, 0, SIDE, 0, 0, SIDE, SIDE)
            // An unchanged frame still counts as one: keep a token corner.
            val area = if (index == 0) Area(0, 0, SIDE, SIDE) else changed(shown, next) ?: Area(0, 0, 2, 2)
            val part = if (index == 0) picture else {
                Bitmap.createBitmap(picture, area.left, area.top, area.width, area.height)
            }
            file.add(part.webp(quality), area.left, area.top, area.width, area.height, duration)
            if (file.size > ANIMATED_MAX_BYTES) return null
            for (y in area.top until area.top + area.height) {
                val row = y * SIDE + area.left
                next.copyInto(shown, row, row, row + area.width)
            }
        }
        return file.toByteArray()
    }

    private class Area(val left: Int, val top: Int, val width: Int, val height: Int)

    /** The smallest rectangle holding every visible difference, or null for none. */
    private fun changed(before: IntArray, after: IntArray): Area? {
        var left = SIDE
        var top = SIDE
        var right = -1
        var bottom = -1
        for (y in 0 until SIDE) {
            for (x in 0 until SIDE) {
                val i = y * SIDE + x
                if (before[i] == after[i] || !visiblyDifferent(before[i], after[i])) continue
                if (x < left) left = x
                if (x > right) right = x
                if (y < top) top = y
                bottom = y
            }
        }
        if (right < 0) return null
        // The format can only start a frame on even pixels.
        left = left and 1.inv()
        top = top and 1.inv()
        return Area(left, top, right - left + 1, bottom - top + 1)
    }

    /** Ignores the flicker that video compression leaves in still areas. */
    private fun visiblyDifferent(a: Int, b: Int): Boolean {
        for (shift in 0..24 step 8) {
            if (abs(((a ushr shift) and 0xFF) - ((b ushr shift) and 0xFF)) > 8) return true
        }
        return false
    }

    private fun gifFrames(source: File): List<Frame>? {
        if (source.extension.lowercase() != "gif") return null
        val movie = Movie.decodeFile(source.path) ?: return null
        if (movie.width() <= 0 || movie.height() <= 0 || movie.duration() <= 0) return null
        return frames(movie.duration()) { time ->
            movie.setTime(time)
            val picture = Bitmap.createBitmap(movie.width(), movie.height(), Bitmap.Config.ARGB_8888)
            movie.draw(Canvas(picture), 0f, 0f)
            picture
        }
    }

    private fun videoFrames(source: File): List<Frame>? {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(source.path)
            if (retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_HAS_VIDEO) == null) return null
            val duration = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toIntOrNull() ?: return null
            VideoFrames.read(source, times(duration), SIDE, ::squared)?.takeIf { it.size > 1 }?.let { pictures ->
                val each = duration.coerceAtMost(MAX_DURATION_MS) / pictures.size
                return pictures.map { Frame(it, each) }
            }
            // Slow, but reads what the quick way cannot.
            return frames(duration) { time ->
                retriever.getFrameAtTime(time * 1000L, MediaMetadataRetriever.OPTION_CLOSEST)
            }
        } catch (e: RuntimeException) {
            return null // Not a video, or one this phone cannot decode.
        } finally {
            retriever.release()
        }
    }

    /** Evenly spaced moments in a clip of [length] ms, up to ten seconds in. */
    private fun times(length: Int): List<Int> {
        val duration = length.coerceAtMost(MAX_DURATION_MS)
        val count = (duration * FRAMES_PER_SECOND / 1000).coerceIn(2, maxFrames)
        return List(count) { it * duration / count }
    }

    /** Samples a clip of [length] ms. Null when fewer than two frames can be read. */
    private fun frames(length: Int, read: (time: Int) -> Bitmap?): List<Frame>? {
        val times = times(length)
        val each = length.coerceAtMost(MAX_DURATION_MS) / times.size
        return times
            .mapNotNull { time -> read(time)?.let { Frame(squared(it), each) } }
            .takeIf { it.size > 1 }
    }

    /** Reads a picture at a size worth scaling down from, turned the right way up. */
    private fun picture(source: File): Bitmap? = try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            // ImageDecoder applies the rotation a camera records; BitmapFactory does not.
            ImageDecoder.decodeBitmap(ImageDecoder.createSource(source)) { decoder, info, _ ->
                // Drawing onto a canvas needs a bitmap held in ordinary memory.
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                val longest = maxOf(info.size.width, info.size.height)
                decoder.setTargetSampleSize(maxOf(1, longest / (SIDE * 2)))
            }
        } else {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(source.path, bounds)
            val longest = maxOf(bounds.outWidth, bounds.outHeight)
            BitmapFactory.decodeFile(
                source.path,
                BitmapFactory.Options().apply { inSampleSize = maxOf(1, longest / (SIDE * 2)) },
            )
        }
    } catch (e: Exception) {
        null
    }

    /** [picture] whole and centred on a transparent 512 × 512 square. */
    private fun squared(picture: Bitmap): Bitmap {
        val room = SIDE - 2 * MARGIN
        val scale = minOf(room / picture.width, room / picture.height)
        val width = picture.width * scale
        val height = picture.height * scale
        val left = (SIDE - width) / 2
        val top = (SIDE - height) / 2

        val square = Bitmap.createBitmap(SIDE, SIDE, Bitmap.Config.ARGB_8888)
        Canvas(square).drawBitmap(
            picture,
            null,
            RectF(left, top, left + width, top + height),
            Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG),
        )
        return square
    }

    private fun Bitmap.webp(quality: Int): ByteArray {
        val format = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Bitmap.CompressFormat.WEBP_LOSSY
        } else {
            Bitmap.CompressFormat.WEBP
        }
        return ByteArrayOutputStream().also { compress(format, quality, it) }.toByteArray()
    }
}
