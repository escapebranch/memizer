package `in`.alien501.memizer

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.ImageDecoder
import android.graphics.Paint
import android.graphics.RectF
import android.os.Build
import java.io.ByteArrayOutputStream
import java.io.File
import org.json.JSONArray
import org.json.JSONObject

/** One sticker in a pack: its file inside the pack's folder and what it shows. */
data class Sticker(val file: String, val emojis: List<String>, val text: String)

/** A sticker pack as WhatsApp sees it; the files sit in [StickerPacks.folder]. */
data class StickerPack(
    val identifier: String,
    val name: String,
    val version: String,
    val stickers: List<Sticker>,
)

/**
 * The sticker packs made from boards, kept as files so that WhatsApp can
 * read them through [StickerPackProvider] whether or not Memizer is running.
 *
 * Each pack is a folder under `files/sticker_packs/` named by its
 * identifier, holding `pack.json`, `tray.png` and one WebP per sticker. The
 * sizes and limits below are WhatsApp's; it rejects a pack that breaks any
 * of them. See https://github.com/WhatsApp/stickers/tree/main/Android.
 */
object StickerPacks {
    const val TRAY_FILE = "tray.png"
    const val PUBLISHER = "Memizer"

    /** WhatsApp lets one app offer ten packs. */
    const val MAX_PACKS = 10

    private const val MANIFEST = "pack.json"
    private const val STICKER_SIZE = 512
    private const val STICKER_MARGIN = 16
    private const val STICKER_MAX_BYTES = 100 * 1024
    private const val TRAY_SIZE = 96

    /** What an identifier may contain. It is used as a folder name, so this is also a safety check. */
    private val identifierPattern = Regex("[A-Za-z0-9_.-]{1,100}")
    private val filePattern = Regex("[A-Za-z0-9_-]{1,40}\\.(webp|png)")

    fun isValidIdentifier(identifier: String) =
        identifierPattern.matches(identifier) && identifier != "." && identifier != ".."

    private fun root(context: Context) = File(context.filesDir, "sticker_packs")

    fun folder(context: Context, identifier: String) = File(root(context), identifier)

    /** Every pack on disk. A folder that does not read as a pack is skipped. */
    fun all(context: Context): List<StickerPack> =
        root(context).listFiles().orEmpty()
            .filter { it.isDirectory && !it.name.startsWith(".") }
            .mapNotNull { read(context, it.name) }
            .sortedBy { it.name }

    fun read(context: Context, identifier: String): StickerPack? {
        if (!isValidIdentifier(identifier)) return null
        val manifest = File(folder(context, identifier), MANIFEST)
        return try {
            val json = JSONObject(manifest.readText())
            val stickers = json.getJSONArray("stickers")
            StickerPack(
                identifier = identifier,
                name = json.getString("name"),
                version = json.getString("version"),
                stickers = (0 until stickers.length()).map { index ->
                    val sticker = stickers.getJSONObject(index)
                    val emojis = sticker.getJSONArray("emojis")
                    Sticker(
                        file = sticker.getString("file"),
                        emojis = (0 until emojis.length()).map(emojis::getString),
                        text = sticker.optString("text"),
                    )
                },
            )
        } catch (e: Exception) {
            // Missing, half written, or not ours.
            null
        }
    }

    /**
     * A file of the pack that may be handed to WhatsApp, or null. Only the
     * names a pack is made of are accepted, so no path can lead elsewhere.
     */
    fun file(context: Context, identifier: String, name: String): File? {
        if (!isValidIdentifier(identifier) || !filePattern.matches(name)) return null
        return File(folder(context, identifier), name).takeIf { it.isFile }
    }

    /**
     * Makes, or remakes, the pack [identifier] from the pictures in
     * [sources] (file path and description). Returns how many became
     * stickers: a picture that cannot be read or squeezed under WhatsApp's
     * size limit is left out.
     *
     * The new pack is written beside the old one and swapped in whole, so
     * WhatsApp never reads a half-made pack.
     */
    fun write(
        context: Context,
        identifier: String,
        name: String,
        sources: List<Pair<String, String>>,
    ): Int {
        require(isValidIdentifier(identifier)) { "Not a usable pack identifier" }
        val staging = File(root(context), ".new-$identifier")
        staging.deleteRecursively()
        staging.mkdirs()

        val stickers = JSONArray()
        var tray: Bitmap? = null
        for ((path, text) in sources) {
            val square = squared(File(path)) ?: continue
            val bytes = webp(square) ?: continue
            val file = "%02d.webp".format(stickers.length() + 1)
            File(staging, file).writeBytes(bytes)
            if (tray == null) tray = square
            stickers.put(
                JSONObject()
                    .put("file", file)
                    // WhatsApp requires one to three emoji per sticker.
                    .put("emojis", JSONArray(listOf("😂")))
                    .put("text", text.take(125)),
            )
        }

        if (tray != null) {
            val icon = Bitmap.createScaledBitmap(tray, TRAY_SIZE, TRAY_SIZE, true)
            File(staging, TRAY_FILE).outputStream().use {
                icon.compress(Bitmap.CompressFormat.PNG, 100, it)
            }
        }
        File(staging, MANIFEST).writeText(
            JSONObject()
                .put("name", name.take(128))
                // A new value tells WhatsApp the pack's contents changed.
                .put("version", System.currentTimeMillis().toString())
                .put("stickers", stickers)
                .toString(),
        )

        val target = folder(context, identifier)
        target.deleteRecursively()
        staging.renameTo(target)
        return stickers.length()
    }

    fun remove(context: Context, identifier: String) {
        if (isValidIdentifier(identifier)) folder(context, identifier).deleteRecursively()
    }

    /**
     * The picture at [source] on a transparent 512 × 512 square, whole and
     * centred, or null when it cannot be read. WhatsApp accepts no other size.
     */
    private fun squared(source: File): Bitmap? {
        val picture = decode(source) ?: return null
        val room = (STICKER_SIZE - 2 * STICKER_MARGIN).toFloat()
        val scale = minOf(room / picture.width, room / picture.height)
        val width = picture.width * scale
        val height = picture.height * scale
        val left = (STICKER_SIZE - width) / 2
        val top = (STICKER_SIZE - height) / 2

        val square = Bitmap.createBitmap(STICKER_SIZE, STICKER_SIZE, Bitmap.Config.ARGB_8888)
        Canvas(square).drawBitmap(
            picture,
            null,
            RectF(left, top, left + width, top + height),
            Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG),
        )
        return square
    }

    /** Reads a picture at a size worth scaling down from, turned the right way up. */
    private fun decode(source: File): Bitmap? = try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            // ImageDecoder applies the rotation a camera records; BitmapFactory does not.
            ImageDecoder.decodeBitmap(ImageDecoder.createSource(source)) { decoder, info, _ ->
                // Drawing onto a canvas needs a bitmap held in ordinary memory.
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                val longest = maxOf(info.size.width, info.size.height)
                decoder.setTargetSampleSize(maxOf(1, longest / (STICKER_SIZE * 2)))
            }
        } else {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(source.path, bounds)
            val longest = maxOf(bounds.outWidth, bounds.outHeight)
            val options = BitmapFactory.Options().apply {
                inSampleSize = maxOf(1, longest / (STICKER_SIZE * 2))
            }
            BitmapFactory.decodeFile(source.path, options)
        }
    } catch (e: Exception) {
        null
    }

    /** [square] as WebP within WhatsApp's 100 KB, at the best quality that fits; null if none does. */
    private fun webp(square: Bitmap): ByteArray? {
        @Suppress("DEPRECATION")
        val format = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Bitmap.CompressFormat.WEBP_LOSSY
        } else {
            Bitmap.CompressFormat.WEBP
        }
        for (quality in 90 downTo 10 step 10) {
            val bytes = ByteArrayOutputStream().also { square.compress(format, quality, it) }
            if (bytes.size() <= STICKER_MAX_BYTES) return bytes.toByteArray()
        }
        return null
    }
}
