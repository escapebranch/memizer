package `in`.alien501.memizer

import java.io.ByteArrayOutputStream

/** What [AnimatedWebp.inspect] reads off a file. */
data class WebpInfo(val width: Int, val height: Int, val frames: Int, val durationMs: Int)

/**
 * Writes and inspects animated WebP files.
 *
 * Android can compress a single picture to WebP but not an animation. An
 * animation, though, is only a container around frames compressed one by
 * one, so this writes that container and leaves the compressing to Android:
 * no native library needed. The format is described at
 * https://developers.google.com/speed/webp/docs/riff_container.
 */
class AnimatedWebp(private val width: Int, private val height: Int) {
    private val frames = ByteArrayOutputStream()

    /** The size the finished file would have now. */
    val size get() = frames.size() + HEADER_BYTES

    /**
     * Adds a frame: [webp], a still WebP of [w] × [h], drawn over what is
     * already there with its corner at ([x], [y]). Both must be even; the
     * format stores them halved.
     */
    fun add(webp: ByteArray, x: Int, y: Int, w: Int, h: Int, durationMs: Int) {
        val picture = ByteArrayOutputStream()
        forEachChunk(webp, 12, webp.size) { type, start, size ->
            // The picture itself and its transparency; the rest is wrapping.
            if (type == "VP8 " || type == "VP8L" || type == "ALPH") {
                picture.chunk(type, webp.copyOfRange(start, start + size))
            }
        }
        val header = ByteArrayOutputStream()
        header.int24(x / 2)
        header.int24(y / 2)
        header.int24(w - 1)
        header.int24(h - 1)
        header.int24(durationMs)
        header.write(REPLACE_PIXELS)
        frames.chunk("ANMF", header.toByteArray() + picture.toByteArray())
    }

    fun toByteArray(): ByteArray {
        val body = ByteArrayOutputStream()
        body.write("WEBP".toByteArray())
        val features = ByteArrayOutputStream()
        features.write(HAS_ANIMATION or HAS_ALPHA)
        features.int24(0)
        features.int24(width - 1)
        features.int24(height - 1)
        body.chunk("VP8X", features.toByteArray())
        // A transparent background, looping for ever.
        body.chunk("ANIM", ByteArray(6))
        body.write(frames.toByteArray())

        val file = ByteArrayOutputStream()
        file.write("RIFF".toByteArray())
        file.int32(body.size())
        file.write(body.toByteArray())
        return file.toByteArray()
    }

    companion object {
        private const val HAS_ANIMATION = 0x02
        private const val HAS_ALPHA = 0x10

        /** The frame overwrites what is under it instead of blending with it. */
        private const val REPLACE_PIXELS = 0x02

        /** RIFF header, VP8X and ANIM: everything that is not a frame. */
        private const val HEADER_BYTES = 12 + 18 + 14

        /** Reads an animated WebP's size and length, or null if [bytes] is not one. */
        fun inspect(bytes: ByteArray): WebpInfo? {
            if (bytes.size < 30 || ascii(bytes, 0) != "RIFF" || ascii(bytes, 8) != "WEBP") return null
            var width = 0
            var height = 0
            var frames = 0
            var duration = 0
            forEachChunk(bytes, 12, bytes.size) { type, start, size ->
                if (type == "VP8X" && size >= 10) {
                    width = int24(bytes, start + 4) + 1
                    height = int24(bytes, start + 7) + 1
                } else if (type == "ANMF" && size >= 16) {
                    frames++
                    duration += int24(bytes, start + 12)
                }
            }
            return if (frames == 0) null else WebpInfo(width, height, frames, duration)
        }

        private fun forEachChunk(
            bytes: ByteArray,
            from: Int,
            to: Int,
            visit: (type: String, start: Int, size: Int) -> Unit,
        ) {
            var at = from
            while (at + 8 <= to) {
                val size = int24(bytes, at + 4) or ((bytes[at + 7].toInt() and 0xFF) shl 24)
                if (size < 0 || size > to - at - 8) return // Cut short or corrupt.
                visit(ascii(bytes, at), at + 8, size)
                at += 8 + size + (size and 1)
            }
        }

        private fun ascii(bytes: ByteArray, at: Int) = String(bytes, at, 4, Charsets.US_ASCII)

        private fun int24(bytes: ByteArray, at: Int) =
            (bytes[at].toInt() and 0xFF) or
                ((bytes[at + 1].toInt() and 0xFF) shl 8) or
                ((bytes[at + 2].toInt() and 0xFF) shl 16)

        // Every number in the format is little-endian.
        private fun ByteArrayOutputStream.int24(value: Int) {
            write(value)
            write(value shr 8)
            write(value shr 16)
        }

        private fun ByteArrayOutputStream.int32(value: Int) {
            int24(value)
            write(value shr 24)
        }

        private fun ByteArrayOutputStream.chunk(type: String, payload: ByteArray) {
            write(type.toByteArray())
            int32(payload.size)
            write(payload)
            if (payload.size % 2 == 1) write(0) // Chunks start on even bytes.
        }
    }
}
