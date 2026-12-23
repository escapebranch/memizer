package `in`.alien501.memizer

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import androidx.core.content.IntentCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/**
 * Receives media that other apps share to Memizer.
 *
 * What arrives is copied and held until the Dart side asks for it with
 * "take"; "arrived" tells a running app that there is something to ask for.
 * The Dart side is IncomingMedia (incoming_media.dart).
 */
class IncomingMediaChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "memizer/incoming")
    private val waiting = mutableListOf<String>()
    private var unreadable = 0

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "take" -> {
                    result.success(mapOf("paths" to waiting.toList(), "unreadable" to unreadable))
                    waiting.clear()
                    unreadable = 0
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Call with the intent that started or re-opened the app. */
    fun receive(intent: Intent?) {
        // Opened again from the recent apps list: the same share, already taken.
        if (intent == null || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val shared = when (intent.action) {
            Intent.ACTION_SEND ->
                listOfNotNull(IntentCompat.getParcelableExtra(intent, Intent.EXTRA_STREAM, Uri::class.java))
            Intent.ACTION_SEND_MULTIPLE ->
                IntentCompat.getParcelableArrayListExtra(intent, Intent.EXTRA_STREAM, Uri::class.java)
                    .orEmpty()
            else -> return
        }
        // Never again for this intent, e.g. when the activity is recreated.
        intent.action = Intent.ACTION_MAIN

        // Only content addresses: a file path could name Memizer's own private files.
        val readable = shared.filter { it.scheme == ContentResolver.SCHEME_CONTENT }
        thread(name = "incoming") {
            val copies = readable.mapNotNull { MediaCopies.copy(activity, it)?.path }
            activity.runOnUiThread {
                waiting += copies
                unreadable += shared.size - copies.size
                channel.invokeMethod("arrived", null)
            }
        }
    }
}
