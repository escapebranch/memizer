package `in`.alien501.memizer

import android.app.Activity
import android.content.ContentUris
import android.content.Context
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.FileNotFoundException
import kotlin.concurrent.thread

/**
 * Looks into the places auto-import watches. There are two kinds, because
 * Android closes some folders (Download itself, for one) to the folder
 * picker while the gallery can still see the pictures in them:
 *
 *  - an album: photos and videos, through the gallery (needs photo access);
 *  - a folder the user picked, with any kind of file, sounds included.
 *
 * What is new, and what to do about it, is decided in Dart. The Dart side
 * is DeviceWatchedFolders (device_watched_folders.dart).
 */
class WatchedFoldersChannel(private val context: Activity, messenger: BinaryMessenger) {
    init {
        MethodChannel(messenger, "memizer/watched_folders").setMethodCallHandler { call, result ->
            fun argument(name: String) = call.argument<String>(name)!!
            when (call.method) {
                "albums" -> answer(result) { albums() }
                "files" -> answer(result) {
                    val id = argument("id")
                    if (call.argument<Boolean>("isAlbum")!!) albumFiles(id) else folderFiles(Uri.parse(id))
                }
                "copy" -> answer(result) {
                    MediaCopies.copy(context, Uri.parse(argument("location")), argument("name"))?.path
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun answer(result: MethodChannel.Result, work: () -> Any?) {
        thread(name = "watched-folders") {
            val outcome = runCatching(work)
            context.runOnUiThread {
                when (val error = outcome.exceptionOrNull()) {
                    null -> result.success(outcome.getOrNull())
                    // Deleted, moved, or the permission was taken back.
                    is SecurityException, is FileNotFoundException, is IllegalArgumentException ->
                        result.error("access_lost", error.message, null)
                    else -> result.error("failed", error.message, null)
                }
            }
        }
    }

    /** Every gallery album with its name and how many photos and videos it holds, fullest first. */
    private fun albums(): List<Map<String, Any>> {
        val names = mutableMapOf<String, String>()
        val counts = mutableMapOf<String, Int>()
        queryMedia(null) { _, _, albumId, album ->
            names[albumId] = album
            counts[albumId] = (counts[albumId] ?: 0) + 1
        }
        return names.keys
            // Memizer's own album: what is moved out must not come straight back.
            .filter { names[it] != "Memizer" }
            .sortedByDescending { counts[it] }
            .map { mapOf("id" to it, "label" to names[it]!!, "count" to counts[it]!!) }
    }

    private fun albumFiles(albumId: String): List<Map<String, String>> {
        val files = mutableListOf<Map<String, String>>()
        queryMedia(albumId) { id, name, _, _ ->
            files += mapOf(
                "key" to id.toString(),
                "name" to name,
                "location" to ContentUris.withAppendedId(MEDIA, id).toString(),
            )
        }
        return files
    }

    private fun queryMedia(
        albumId: String?,
        visit: (id: Long, name: String, albumId: String, album: String) -> Unit,
    ) {
        val files = MediaStore.Files.FileColumns.MEDIA_TYPE
        val pictures = MediaStore.Files.FileColumns.MEDIA_TYPE_IMAGE
        val videos = MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO
        val inAlbum = if (albumId == null) "" else " AND bucket_id = ?"
        context.contentResolver.query(
            MEDIA,
            // The bucket columns exist on every version, but only Android 10
            // gave them public names here.
            arrayOf("_id", "_display_name", "bucket_id", "bucket_display_name"),
            "$files IN ($pictures, $videos)$inAlbum",
            albumId?.let { arrayOf(it) },
            null,
        )?.use { rows ->
            while (rows.moveToNext()) {
                visit(
                    rows.getLong(0),
                    rows.getString(1) ?: continue,
                    rows.getString(2) ?: continue,
                    rows.getString(3) ?: "Phone storage",
                )
            }
        }
    }

    /** The files directly inside a picked folder. Folders within it are not entered. */
    private fun folderFiles(tree: Uri): List<Map<String, String>> {
        val files = mutableListOf<Map<String, String>>()
        val rows = context.contentResolver.query(
            DocumentsContract.buildChildDocumentsUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree)),
            arrayOf(Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME, Document.COLUMN_MIME_TYPE),
            null, null, null,
        ) ?: throw FileNotFoundException("The folder did not answer")
        rows.use {
            while (it.moveToNext()) {
                if (it.getString(2) == Document.MIME_TYPE_DIR) continue
                val id = it.getString(0)
                files += mapOf(
                    "key" to id,
                    "name" to (it.getString(1) ?: continue),
                    "location" to DocumentsContract.buildDocumentUriUsingTree(tree, id).toString(),
                )
            }
        }
        return files
    }

    private companion object {
        val MEDIA: Uri = MediaStore.Files.getContentUri("external")
    }
}
