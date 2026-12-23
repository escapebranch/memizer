package `in`.alien501.memizer

import android.graphics.Bitmap
import android.graphics.ImageFormat
import android.graphics.Matrix
import android.media.Image
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import java.io.File

/**
 * Reads evenly spaced frames from a video by decoding it once, start to
 * finish. `MediaMetadataRetriever` starts over from a key frame for every
 * picture asked of it, which takes many times longer.
 */
object VideoFrames {
    private const val TIMEOUT_US = 10_000L

    /**
     * The frames shown at each of [times] (in ms, ascending), no larger
     * than [side] either way, turned upright and passed through [finish]
     * (one by one, so that only the results are held). Null when this phone's
     * decoder cannot be read this way, as with HDR video.
     */
    fun read(
        source: File,
        times: List<Int>,
        side: Int,
        finish: (Bitmap) -> Bitmap = { it },
    ): List<Bitmap>? {
        val extractor = MediaExtractor()
        var decoder: MediaCodec? = null
        try {
            extractor.setDataSource(source.path)
            val track = (0 until extractor.trackCount).firstOrNull {
                extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("video/") == true
            } ?: return null
            extractor.selectTrack(track)
            val format = extractor.getTrackFormat(track)
            format.setInteger(
                MediaFormat.KEY_COLOR_FORMAT,
                MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible,
            )
            val rotation = if (format.containsKey(KEY_ROTATION)) format.getInteger(KEY_ROTATION) else 0
            decoder = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
            decoder.configure(format, null, null, 0)
            decoder.start()
            return drain(extractor, decoder, times) { finish(upright(bitmap(it, side), rotation)) }
        } catch (e: Exception) {
            return null
        } finally {
            decoder?.release()
            extractor.release()
        }
    }

    private fun drain(
        extractor: MediaExtractor,
        decoder: MediaCodec,
        times: List<Int>,
        picture: (Image) -> Bitmap,
    ): List<Bitmap>? {
        val frames = mutableListOf<Bitmap>()
        val info = MediaCodec.BufferInfo()
        var fed = false
        while (frames.size < times.size) {
            if (!fed) {
                val index = decoder.dequeueInputBuffer(TIMEOUT_US)
                if (index >= 0) {
                    val size = extractor.readSampleData(decoder.getInputBuffer(index)!!, 0)
                    fed = size < 0
                    if (fed) {
                        decoder.queueInputBuffer(index, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                    } else {
                        decoder.queueInputBuffer(index, 0, size, extractor.sampleTime, 0)
                        extractor.advance()
                    }
                }
            }
            val index = decoder.dequeueOutputBuffer(info, TIMEOUT_US)
            if (index < 0) continue
            if (info.size > 0 && info.presentationTimeUs >= times[frames.size] * 1000L) {
                val image = decoder.getOutputImage(index)
                if (image == null || image.format != ImageFormat.YUV_420_888) return null
                val frame = image.use(picture)
                // A slow video shows one frame across several of the times.
                while (frames.size < times.size && info.presentationTimeUs >= times[frames.size] * 1000L) {
                    frames += frame
                }
            }
            decoder.releaseOutputBuffer(index, false)
            if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
        }
        return frames
    }

    /** Converts a decoded frame from video colours (YUV), shrinking it on the way. */
    private fun bitmap(image: Image, side: Int): Bitmap {
        val crop = image.cropRect
        val shrink = maxOf(1f, maxOf(crop.width(), crop.height()) / side.toFloat())
        val width = (crop.width() / shrink).toInt()
        val height = (crop.height() / shrink).toInt()
        val (luma, blue, red) = image.planes
        val y = ByteArray(luma.buffer.remaining()).also(luma.buffer::get)
        val u = ByteArray(blue.buffer.remaining()).also(blue.buffer::get)
        val v = ByteArray(red.buffer.remaining()).also(red.buffer::get)

        // High-definition video uses a slightly different recipe for colour.
        val hd = crop.height() >= 720 || crop.width() >= 1280
        val redFromV = if (hd) 1.793f else 1.596f
        val greenFromU = if (hd) 0.213f else 0.392f
        val greenFromV = if (hd) 0.533f else 0.813f
        val blueFromU = if (hd) 2.112f else 2.017f

        val pixels = IntArray(width * height)
        for (row in 0 until height) {
            val sourceRow = crop.top + (row * shrink).toInt()
            for (column in 0 until width) {
                val sourceColumn = crop.left + (column * shrink).toInt()
                val colour = sourceRow / 2 * blue.rowStride + sourceColumn / 2 * blue.pixelStride
                val brightness =
                    1.164f * ((y[sourceRow * luma.rowStride + sourceColumn * luma.pixelStride].toInt() and 0xFF) - 16)
                val cu = (u[colour].toInt() and 0xFF) - 128
                val cv = (v[colour].toInt() and 0xFF) - 128
                pixels[row * width + column] = (0xFF shl 24) or
                    (channel(brightness + redFromV * cv) shl 16) or
                    (channel(brightness - greenFromU * cu - greenFromV * cv) shl 8) or
                    channel(brightness + blueFromU * cu)
            }
        }
        return Bitmap.createBitmap(pixels, width, height, Bitmap.Config.ARGB_8888)
    }

    private fun channel(value: Float) = value.toInt().coerceIn(0, 255)

    private fun upright(picture: Bitmap, degrees: Int): Bitmap {
        if (degrees == 0) return picture
        val turn = Matrix().apply { postRotate(degrees.toFloat()) }
        return Bitmap.createBitmap(picture, 0, 0, picture.width, picture.height, turn, true)
    }

    private const val KEY_ROTATION = "rotation-degrees"
}
