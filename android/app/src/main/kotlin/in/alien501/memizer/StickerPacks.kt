package `in`.alien501.memizer

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import java.io.File
import org.json.JSONArray
import org.json.JSONObject

/**
 * One sticker in a pack. [source] and [soundSource] say which memes the
 * image and the sound were made from, so that saving a pack again only
 * converts what is new.
 */
data class Sticker(
    val file: String,
    val source: String,
    val emoji: String,
    val text: String,
    val sound: String?,
    val soundSource: String?,
)

/** A sticker pack; its files sit in [StickerPacks.folder]. */
data class StickerPack(
    val identifier: String,
    val name: String,
    val version: String,
    val animated: Boolean,
    val stickers: List<Sticker>,
)

/** A sticker as the user asked for it. The paths are null when the vault no longer has the file. */
class StickerRequest(
    val source: String,
    val path: String?,
    val emoji: String,
    val text: String,
    val soundSource: String?,
    val soundPath: String?,
)

/** What a save left out: sources that could not be converted. */
class SaveResult(val failed: List<String>, val soundless: List<String>)

/**
 * The user's sticker packs, kept as files so that WhatsApp can read them
 * through [StickerPackProvider] whether or not Memizer is running.
 *
 * Each pack is a folder under `files/sticker_packs/` named by its
 * identifier, holding `pack.json`, `tray.png`, one WebP per sticker and an
 * M4A for each sound. The limits are WhatsApp's; it rejects a pack that
 * breaks any of them. See https://github.com/WhatsApp/stickers.
 */
object StickerPacks {
    const val TRAY_FILE = "tray.png"
    const val PUBLISHER = "Memizer"
    const val MIN_STICKERS = 3

    private const val MANIFEST = "pack.json"
    private const val TRAY_SIZE = 96
    private const val MAX_NAME = 128
    private const val MAX_TEXT = 125

    /** Used as a folder name, so this is also a safety check. */
    private val identifierPattern = Regex("[A-Za-z0-9_-]{1,100}")
    private val filePattern = Regex("[A-Za-z0-9_-]{1,40}\\.(webp|png|m4a)")

    fun isValidIdentifier(identifier: String) = identifierPattern.matches(identifier)

    private fun root(context: Context) = File(context.filesDir, "sticker_packs")

    fun folder(context: Context, identifier: String) = File(root(context), identifier)

    /** Every pack on disk. A folder that does not read as a pack is skipped. */
    fun all(context: Context): List<StickerPack> =
        root(context).listFiles().orEmpty()
            .mapNotNull { read(context, it.name) }
            .sortedBy { it.name.lowercase() }

    /** The packs WhatsApp may see. One with too few stickers is still being put together. */
    fun complete(context: Context) = all(context).filter { it.stickers.size >= MIN_STICKERS }

    fun read(context: Context, identifier: String): StickerPack? {
        if (!isValidIdentifier(identifier)) return null
        return try {
            val json = JSONObject(File(folder(context, identifier), MANIFEST).readText())
            val stickers = json.getJSONArray("stickers")
            StickerPack(
                identifier = identifier,
                name = json.getString("name"),
                version = json.getString("version"),
                animated = json.optBoolean("animated"),
                stickers = (0 until stickers.length()).map { sticker(stickers.getJSONObject(it)) },
            )
        } catch (e: Exception) {
            null // Missing, half written, or not ours.
        }
    }

    private fun sticker(json: JSONObject): Sticker {
        val file = json.getString("file")
        return Sticker(
            file = file,
            // Packs made by version 1.0.4 do not say where a sticker came from.
            source = json.optString("source").ifEmpty { "file-$file" },
            emoji = json.getJSONArray("emojis").getString(0),
            text = json.optString("text"),
            sound = json.optString("sound").ifEmpty { null },
            soundSource = json.optString("soundSource").ifEmpty { null },
        )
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
     * Makes the pack [identifier], replacing the one of that name if there
     * is one. Stickers already converted for the pack [previous] are taken
     * over from it. [progress] is told how many stickers are done.
     *
     * The new pack is written beside the old one and swapped in whole, so
     * WhatsApp never reads a half-made pack.
     */
    fun save(
        context: Context,
        identifier: String,
        previous: String?,
        name: String,
        animated: Boolean,
        requests: List<StickerRequest>,
        progress: (Int) -> Unit,
    ): SaveResult {
        require(isValidIdentifier(identifier)) { "Not a usable pack identifier" }
        val old = previous?.let { read(context, it) }
        val oldFolder = old?.let { folder(context, it.identifier) }
        val staging = File(root(context), ".new-$identifier")
        staging.deleteRecursively()
        staging.mkdirs()

        val stickers = JSONArray()
        val failed = mutableListOf<String>()
        val soundless = mutableListOf<String>()
        var tray: File? = null
        for ((index, request) in requests.withIndex()) {
            val number = "%02d".format(stickers.length() + 1)
            val image = File(staging, "$number.webp")
            val made = old?.stickers?.find { it.source == request.source }
            if (made != null && old.animated == animated) {
                File(oldFolder, made.file).copyTo(image)
            } else {
                // A meme gone from the vault is made again from the pack's own copy.
                val source = request.path?.let(::File) ?: made?.let { File(oldFolder, it.file) }
                val bytes = source?.let {
                    if (animated) StickerImages.animated(it) else StickerImages.still(it)
                }
                if (bytes == null) {
                    failed += request.source
                    progress(index + 1)
                    continue
                }
                image.writeBytes(bytes)
            }
            if (tray == null) tray = image

            val sound = request.soundSource?.let { soundSource ->
                val target = File(staging, "$number.m4a")
                val heard = old?.stickers?.find { it.soundSource == soundSource }?.sound
                val kept = heard?.let { File(oldFolder, it) }?.takeIf { it.isFile }
                val ok = when {
                    kept != null -> kept.copyTo(target).isFile
                    request.soundPath != null -> StickerSounds.convert(File(request.soundPath), target)
                    else -> false
                }
                if (!ok) {
                    target.delete()
                    soundless += request.source
                }
                target.name.takeIf { ok }
            }

            stickers.put(
                JSONObject()
                    .put("file", image.name)
                    .put("source", request.source)
                    .put("emojis", JSONArray(listOf(request.emoji)))
                    .put("text", request.text.take(MAX_TEXT))
                    .apply {
                        if (sound != null) put("sound", sound).put("soundSource", request.soundSource)
                    },
            )
            progress(index + 1)
        }

        if (tray != null) writeTray(tray, File(staging, TRAY_FILE), oldFolder)
        writeManifest(staging, name, animated, stickers)

        val target = folder(context, identifier)
        target.deleteRecursively()
        staging.renameTo(target)
        if (previous != null && previous != identifier) remove(context, previous)
        return SaveResult(failed, soundless)
    }

    fun remove(context: Context, identifier: String) {
        if (isValidIdentifier(identifier)) folder(context, identifier).deleteRecursively()
    }

    private fun writeManifest(folder: File, name: String, animated: Boolean, stickers: JSONArray) {
        File(folder, MANIFEST).writeText(
            JSONObject()
                .put("name", name.take(MAX_NAME))
                // A new value tells WhatsApp the pack's contents changed.
                .put("version", System.currentTimeMillis().toString())
                .put("animated", animated)
                .put("stickers", stickers)
                .toString(),
        )
    }

    /** The pack's icon in WhatsApp: its first sticker, small. */
    private fun writeTray(sticker: File, target: File, oldFolder: File?) {
        val picture = BitmapFactory.decodeFile(sticker.path)
        if (picture == null) {
            // Before Android 9, an animated WebP cannot be read back.
            val before = oldFolder?.let { File(it, TRAY_FILE) }?.takeIf { it.isFile }
            if (before != null) before.copyTo(target) else blankTray(target)
            return
        }
        png(Bitmap.createScaledBitmap(picture, TRAY_SIZE, TRAY_SIZE, true), target)
    }

    private fun blankTray(target: File) = png(
        Bitmap.createBitmap(TRAY_SIZE, TRAY_SIZE, Bitmap.Config.ARGB_8888).apply {
            eraseColor(0xFF09090B.toInt())
        },
        target,
    )

    private fun png(picture: Bitmap, target: File) = target.outputStream().use {
        picture.compress(Bitmap.CompressFormat.PNG, 100, it)
    }
}
