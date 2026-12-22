package `in`.alien501.memizer

import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import kotlin.concurrent.thread

/**
 * Writes copies of vault media to places other apps can see: the phone's
 * gallery (optionally only for a while; see [TemporaryCopies]) or a folder
 * the user picks.
 *
 * The Dart side of this channel is PublicMedia (public_media.dart).
 */
class PublicMediaChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val mainThread = Handler(Looper.getMainLooper())
    private var pendingPick: MethodChannel.Result? = null

    init {
        MethodChannel(messenger, "memizer/public_media").setMethodCallHandler { call, result ->
            when (call.method) {
                "pickFolder" -> pickFolder(result)
                "saveToGallery", "saveToFolder" -> {
                    val path = call.argument<String>("path")
                    val name = call.argument<String>("name")
                    val mimeType = call.argument<String>("mimeType")
                    if (path == null || name == null || mimeType == null) {
                        result.error("bad_arguments", "path, name and mimeType are required", null)
                        return@setMethodCallHandler
                    }
                    val folder = call.argument<String>("folder")
                    val keepForSeconds = call.argument<Number>("keepForSeconds")?.toLong()
                    // Copying a video can take a while; it must not block the UI.
                    inBackground(result) {
                        if (call.method == "saveToFolder") {
                            saveToFolder(Uri.parse(folder!!), File(path), name, mimeType)
                        } else {
                            saveToGallery(File(path), name, mimeType, keepForSeconds)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Returns where the copy went, as the user would describe it. */
    private fun saveToGallery(source: File, name: String, mimeType: String, keepForSeconds: Long?): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            throw UnsupportedOperationException("Needs Android 10 or later")
        }
        val volume = MediaStore.VOLUME_EXTERNAL_PRIMARY
        val (collection, directory) = when {
            mimeType.startsWith("image/") ->
                MediaStore.Images.Media.getContentUri(volume) to Environment.DIRECTORY_PICTURES
            mimeType.startsWith("video/") ->
                MediaStore.Video.Media.getContentUri(volume) to Environment.DIRECTORY_MOVIES
            mimeType.startsWith("audio/") ->
                MediaStore.Audio.Media.getContentUri(volume) to Environment.DIRECTORY_MUSIC
            else ->
                MediaStore.Downloads.getContentUri(volume) to Environment.DIRECTORY_DOWNLOADS
        }
        val resolver = activity.contentResolver
        val folder = "$directory/Memizer"
        val uri = resolver.insert(
            collection,
            ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, name)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, folder)
                // Hidden from other apps until it is complete.
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            },
        ) ?: throw IOException("The gallery did not accept the file")

        // Written down before the copy, so even a crash halfway through
        // leaves nothing behind for good.
        if (keepForSeconds != null) TemporaryCopies.track(activity, uri, keepForSeconds)
        try {
            val output = resolver.openOutputStream(uri) ?: throw IOException("Could not open the file")
            output.use { out -> source.inputStream().use { it.copyTo(out) } }
            resolver.update(
                uri,
                ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) },
                null, null,
            )
        } catch (e: Exception) {
            runCatching { resolver.delete(uri, null, null) }
            throw e
        }
        return folder
    }

    private fun saveToFolder(tree: Uri, source: File, name: String, mimeType: String) {
        val resolver = activity.contentResolver
        val folder = DocumentsContract.buildDocumentUriUsingTree(
            tree, DocumentsContract.getTreeDocumentId(tree),
        )
        // If `name` is taken, the provider picks a variant such as "name (1)".
        val created = DocumentsContract.createDocument(resolver, folder, mimeType, name)
            ?: throw IOException("Could not create the file")
        try {
            val output = resolver.openOutputStream(created) ?: throw IOException("Could not open the file")
            output.use { out -> source.inputStream().use { it.copyTo(out) } }
        } catch (e: Exception) {
            runCatching { DocumentsContract.deleteDocument(resolver, created) }
            throw e
        }
    }

    /** The grant lasts while the app runs, which is all a one-off export needs. */
    private fun pickFolder(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("busy", "A folder is already being chosen", null)
            return
        }
        pendingPick = result
        activity.startActivityForResult(
            Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            ),
            PICK_FOLDER,
        )
    }

    /** Returns true when the result was for this channel. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_FOLDER) return false
        val result = pendingPick ?: return true
        pendingPick = null

        val tree = data?.data
        if (resultCode != Activity.RESULT_OK || tree == null) {
            result.success(null) // Cancelled.
        } else {
            result.success(
                mapOf(
                    "id" to tree.toString(),
                    "label" to DocumentFolders.labelOf(activity.contentResolver, tree),
                ),
            )
        }
        return true
    }

    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) {
        thread(name = "public-media") {
            val outcome = runCatching(work)
            mainThread.post {
                when (val error = outcome.exceptionOrNull()) {
                    null -> result.success(outcome.getOrNull().takeIf { it is String })
                    is UnsupportedOperationException -> result.error("unsupported", error.message, null)
                    else -> result.error("save_failed", error.message, null)
                }
            }
        }
    }

    private companion object {
        const val PICK_FOLDER = 0x4D46
    }
}
