package `in`.alien501.memizer

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

/**
 * Makes WhatsApp sticker packs and asks WhatsApp to add them. The packs
 * themselves are kept by [StickerPacks] and read by WhatsApp through
 * [StickerPackProvider].
 *
 * The Dart side is WhatsAppStickerPackStore (whatsapp_sticker_pack_store.dart).
 */
class StickerPackChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "memizer/stickers")

    /** Answered when WhatsApp's "add this pack?" screen closes. */
    private var pending: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "list" -> inBackground(result) { StickerPacks.all(activity).map(::describe) }
                "save" -> inBackground(result) { save(call) }
                "remove" -> inBackground(result) { StickerPacks.remove(activity, call.id) }
                "add" -> add(call.id, call.argument<String>("name").orEmpty(), result)
                "sendOnce" -> inBackground(result) {
                    sendOnce(File(call.argument<String>("path")!!), call.argument<Boolean>("animated")!!)
                }
                else -> result.notImplemented()
            }
        }
    }

    private val MethodCall.id get() = argument<String>("id")!!

    /** Converting media takes seconds; none of it may hold up the UI. */
    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) {
        thread(name = "stickers") {
            val outcome = runCatching(work)
            activity.runOnUiThread {
                outcome.fold(
                    onSuccess = { result.success(if (it == Unit) null else it) },
                    onFailure = { result.error("failed", it.message, null) },
                )
            }
        }
    }

    private fun describe(pack: StickerPack) = mapOf(
        "id" to pack.identifier,
        "name" to pack.name,
        "animated" to pack.animated,
        "stickers" to pack.stickers.map {
            mapOf(
                "source" to it.source,
                "path" to File(StickerPacks.folder(activity, pack.identifier), it.file).path,
                "emoji" to it.emoji,
                "text" to it.text,
                "soundSource" to it.soundSource,
            )
        },
    )

    private fun save(call: MethodCall): Map<String, Any> {
        val requests = call.argument<List<Map<String, String?>>>("stickers")!!.map {
            StickerRequest(
                source = it["source"]!!,
                path = it["path"],
                emoji = it["emoji"]!!,
                text = it["text"].orEmpty(),
                soundSource = it["soundSource"],
                soundPath = it["soundPath"],
            )
        }
        val result = StickerPacks.save(
            context = activity,
            identifier = call.id,
            previous = call.argument("previous"),
            name = call.argument("name")!!,
            animated = call.argument("animated")!!,
            requests = requests,
            progress = { done -> activity.runOnUiThread { channel.invokeMethod("progress", done) } },
        )
        return mapOf("failed" to result.failed, "soundless" to result.soundless)
    }

    /** Opens WhatsApp's confirmation screen for the pack. The intent is WhatsApp's own. */
    private fun add(identifier: String, name: String, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "Another pack is being added", null)
            return
        }
        val intent = Intent("com.whatsapp.intent.action.ENABLE_STICKER_PACK")
            .putExtra("sticker_pack_id", identifier)
            .putExtra("sticker_pack_authority", StickerPackProvider.authority(activity.packageName))
            .putExtra("sticker_pack_name", name)
        try {
            pending = result
            activity.startActivityForResult(intent, REQUEST)
        } catch (e: ActivityNotFoundException) {
            pending = null
            result.success("no_whatsapp")
        }
    }

    /**
     * Converts one file and opens WhatsApp's "send to" screen with it.
     * Returns "sent", "failed" (could not be converted) or "no_whatsapp".
     *
     * WhatsApp documents packs only. This type is what its own stickers
     * carry; a version that ignores it sends the sticker as a picture.
     */
    private fun sendOnce(source: File, animated: Boolean): String {
        val bytes = (if (animated) StickerImages.animated(source) else StickerImages.still(source))
            ?: return "failed"
        val folder = File(activity.cacheDir, "sticker").apply { mkdirs() }
        val file = File(folder, "sticker.webp").apply { writeBytes(bytes) }
        val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.media", file)
        for (whatsApp in listOf("com.whatsapp", "com.whatsapp.w4b")) {
            val send = Intent(Intent.ACTION_SEND)
                .setType("image/webp.wasticker")
                .putExtra(Intent.EXTRA_STREAM, uri)
                .setPackage(whatsApp)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            try {
                activity.startActivity(send)
                return "sent"
            } catch (e: ActivityNotFoundException) {
                // Not this one; try the next.
            }
        }
        return "no_whatsapp"
    }

    /** Returns true when the result was this channel's. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST) return false
        val result = pending ?: return true
        pending = null
        // When WhatsApp turns a pack down it says why in this extra.
        val refusal = data?.getStringExtra("validation_error")
        when {
            resultCode == Activity.RESULT_OK -> result.success("added")
            refusal != null -> result.error("rejected", refusal, null)
            else -> result.success("cancelled")
        }
        return true
    }

    private companion object {
        const val REQUEST = 4203
    }
}
