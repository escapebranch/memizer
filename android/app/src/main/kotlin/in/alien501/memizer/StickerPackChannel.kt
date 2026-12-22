package `in`.alien501.memizer

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/**
 * Turns pictures into a WhatsApp sticker pack and asks WhatsApp to add it.
 * The pack itself is kept by [StickerPacks] and read by WhatsApp through
 * [StickerPackProvider].
 *
 * The Dart side is WhatsAppStickerExporter (whatsapp_sticker_exporter.dart).
 */
class StickerPackChannel(private val activity: Activity, messenger: BinaryMessenger) {
    /** Answered when WhatsApp's "add this pack?" screen closes. */
    private var pending: MethodChannel.Result? = null

    init {
        MethodChannel(messenger, "memizer/stickers").setMethodCallHandler { call, result ->
            val identifier = call.argument<String>("id")
            if (identifier == null || !StickerPacks.isValidIdentifier(identifier)) {
                result.error("bad_arguments", "a usable pack id is required", null)
                return@setMethodCallHandler
            }
            when (call.method) {
                "build" -> {
                    val name = call.argument<String>("name").orEmpty()
                    val sources = call.argument<List<Map<String, String>>>("stickers").orEmpty()
                        .map { it["path"].orEmpty() to it["text"].orEmpty() }
                    val isNew = StickerPacks.read(activity, identifier) == null
                    if (isNew && StickerPacks.all(activity).size >= StickerPacks.MAX_PACKS) {
                        result.error("too_many_packs", "WhatsApp allows ten packs per app", null)
                        return@setMethodCallHandler
                    }
                    // Decoding and compressing thirty pictures takes a while.
                    thread {
                        val outcome = runCatching {
                            StickerPacks.write(activity, identifier, name, sources)
                        }
                        activity.runOnUiThread {
                            outcome.fold(
                                onSuccess = { result.success(it) },
                                onFailure = { result.error("build_failed", it.message, null) },
                            )
                        }
                    }
                }
                "add" -> add(identifier, call.argument<String>("name").orEmpty(), result)
                "exists" -> result.success(StickerPacks.read(activity, identifier) != null)
                "remove" -> {
                    StickerPacks.remove(activity, identifier)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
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
