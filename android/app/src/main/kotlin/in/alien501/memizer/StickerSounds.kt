package `in`.alien501.memizer

import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.abs

/**
 * Turns a sound, or a video's soundtrack, into one a sticker may carry:
 * mono AAC in an `.m4a`, under ten seconds and 256 KB, and without the
 * "edit list" that WhatsApp refuses. Longer sounds are cut off.
 */
object StickerSounds {
    /** A little under ten seconds: AAC pads the end of what it is given. */
    private const val MAX_MS = 9_800
    private const val MAX_BYTES = 256 * 1024
    private const val BIT_RATE = 64_000
    private const val TIMEOUT_US = 10_000L

    /** Quiet sounds are raised to near full volume, but no more than this. */
    private const val MAX_GAIN = 4f

    private class Sound(val samples: ShortArray, val sampleRate: Int)

    /** Writes [source]'s sound to [target]. False when it has none that can be read. */
    fun convert(source: File, target: File): Boolean = try {
        val sound = decode(source)
        if (sound == null || sound.samples.isEmpty()) {
            false
        } else {
            encode(normalized(sound), target)
            removeEditLists(target)
            target.length() in 1..MAX_BYTES
        }
    } catch (e: Exception) {
        // The codecs report a file they cannot handle in many ways.
        false
    }

    private fun decode(source: File): Sound? {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(source.path)
            val track = (0 until extractor.trackCount).firstOrNull {
                extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true
            } ?: return null
            extractor.selectTrack(track)
            val format = extractor.getTrackFormat(track)
            val decoder = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
            try {
                decoder.configure(format, null, null, 0)
                decoder.start()
                return drain(extractor, decoder, format)
            } finally {
                decoder.release()
            }
        } finally {
            extractor.release()
        }
    }

    private fun drain(extractor: MediaExtractor, decoder: MediaCodec, input: MediaFormat): Sound {
        val pcm = ByteArrayOutputStream()
        val info = MediaCodec.BufferInfo()
        var channels = input.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        var rate = input.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        var fed = false
        while (true) {
            if (!fed) {
                val index = decoder.dequeueInputBuffer(TIMEOUT_US)
                if (index >= 0) {
                    val size = extractor.readSampleData(decoder.getInputBuffer(index)!!, 0)
                    if (size < 0) {
                        decoder.queueInputBuffer(index, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                        fed = true
                    } else {
                        decoder.queueInputBuffer(index, 0, size, extractor.sampleTime, 0)
                        extractor.advance()
                    }
                }
            }
            val index = decoder.dequeueOutputBuffer(info, TIMEOUT_US)
            if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                // The decoder's word is final: HE-AAC doubles the rate the file states.
                channels = decoder.outputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                rate = decoder.outputFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            } else if (index >= 0) {
                val bytes = ByteArray(info.size)
                decoder.getOutputBuffer(index)!!.apply { position(info.offset) }.get(bytes)
                pcm.write(bytes)
                decoder.releaseOutputBuffer(index, false)
                val enough = rate.toLong() * MAX_MS / 1000 * channels * 2
                if (pcm.size() >= enough || info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
            }
        }

        // Down to one channel, by averaging.
        val interleaved = ByteBuffer.wrap(pcm.toByteArray()).order(ByteOrder.nativeOrder()).asShortBuffer()
        val length = minOf(interleaved.remaining() / channels, (rate.toLong() * MAX_MS / 1000).toInt())
        val mono = ShortArray(length) { at ->
            var sum = 0
            for (channel in 0 until channels) sum += interleaved.get(at * channels + channel)
            (sum / channels).toShort()
        }
        return Sound(mono, rate)
    }

    private fun normalized(sound: Sound): Sound {
        val peak = sound.samples.maxOf { abs(it.toInt()) }
        if (peak == 0) return sound
        val gain = (Short.MAX_VALUE * 0.9f / peak).coerceAtMost(MAX_GAIN)
        val samples = ShortArray(sound.samples.size) { (sound.samples[it] * gain).toInt().toShort() }
        return Sound(samples, sound.sampleRate)
    }

    private fun encode(sound: Sound, target: File) {
        val mime = MediaFormat.MIMETYPE_AUDIO_AAC
        val format = MediaFormat.createAudioFormat(mime, sound.sampleRate, 1)
        format.setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
        format.setInteger(MediaFormat.KEY_BIT_RATE, BIT_RATE)

        val encoder = MediaCodec.createEncoderByType(mime)
        val muxer = MediaMuxer(target.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        try {
            encoder.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            encoder.start()
            val info = MediaCodec.BufferInfo()
            var track = -1
            var at = 0
            var fed = false
            while (true) {
                if (!fed) {
                    val index = encoder.dequeueInputBuffer(TIMEOUT_US)
                    if (index >= 0) {
                        val buffer = encoder.getInputBuffer(index)!!.order(ByteOrder.nativeOrder())
                        val count = minOf(buffer.remaining() / 2, sound.samples.size - at)
                        buffer.asShortBuffer().put(sound.samples, at, count)
                        val time = at * 1_000_000L / sound.sampleRate
                        at += count
                        fed = at == sound.samples.size
                        val flags = if (fed) MediaCodec.BUFFER_FLAG_END_OF_STREAM else 0
                        encoder.queueInputBuffer(index, 0, count * 2, time, flags)
                    }
                }
                val index = encoder.dequeueOutputBuffer(info, TIMEOUT_US)
                if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    track = muxer.addTrack(encoder.outputFormat)
                    muxer.start()
                } else if (index >= 0) {
                    val isSetup = info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
                    if (!isSetup && info.size > 0) {
                        muxer.writeSampleData(track, encoder.getOutputBuffer(index)!!, info)
                    }
                    encoder.releaseOutputBuffer(index, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                }
            }
            muxer.stop()
        } finally {
            encoder.release()
            muxer.release()
        }
    }

    /**
     * Relabels every `moov/trak/edts` box as `free`, which readers skip.
     * Android's muxer may write one; WhatsApp rejects a pack that has any.
     */
    private fun removeEditLists(file: File) {
        val bytes = file.readBytes()
        var found = false
        boxes(bytes, 0, bytes.size, "moov") { moov, moovEnd ->
            boxes(bytes, moov, moovEnd, "trak") { trak, trakEnd ->
                boxes(bytes, trak, trakEnd, "edts") { edts, _ ->
                    "free".toByteArray().copyInto(bytes, edts - 4)
                    found = true
                }
            }
        }
        if (found) file.writeBytes(bytes)
    }

    /** Calls [visit] with the start and end of the contents of each [type] box in a range. */
    private fun boxes(bytes: ByteArray, from: Int, to: Int, type: String, visit: (Int, Int) -> Unit) {
        var at = from
        while (at + 8 <= to) {
            val size = ByteBuffer.wrap(bytes, at, 4).int
            if (size < 8 || size > to - at) return
            if (String(bytes, at + 4, 4, Charsets.US_ASCII) == type) visit(at + 8, at + size)
            at += size
        }
    }
}
