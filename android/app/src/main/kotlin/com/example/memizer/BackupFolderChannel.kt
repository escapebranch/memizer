package `in`.alien501.memizer

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import kotlin.concurrent.thread

/**
 * Lets the user choose a folder once, and writes backups into it from then
 * on — a folder outside the app, so the backup survives an uninstall.
 *
 * The Dart side of this channel is BackupFolderAccess
 * (backup_folder_access.dart). A folder's "id" is its document-tree URI,
 * for which the app holds a persisted read/write grant.
 */
class BackupFolderChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val mainThread = Handler(Looper.getMainLooper())
    private var pendingPick: MethodChannel.Result? = null

    init {
        MethodChannel(messenger, "memizer/backup_folder").setMethodCallHandler { call, result ->
            when (call.method) {
                "pick" -> pick(result)
                "write" -> {
                    val folder = call.argument<String>("folder")
                    val source = call.argument<String>("source")
                    val name = call.argument<String>("name")
                    if (folder == null || source == null || name == null) {
                        result.error("bad_arguments", "folder, source and name are required", null)
                    } else {
                        writeInBackground(Uri.parse(folder), File(source), name, result)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun pick(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("busy", "A folder is already being chosen", null)
            return
        }
        pendingPick = result
        activity.startActivityForResult(
            Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                .addFlags(READ_WRITE or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION),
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
            return true
        }
        try {
            // Without this the grant would end when the app is next closed.
            activity.contentResolver.takePersistableUriPermission(tree, READ_WRITE)
        } catch (e: SecurityException) {
            // The provider does not allow lasting access to this folder.
            result.error("access_lost", e.message, null)
            return true
        }
        result.success(mapOf("id" to tree.toString(), "label" to labelOf(tree)))
        return true
    }

    /** A name the user will recognise, such as "Internal storage/Documents/Memes". */
    private fun labelOf(tree: Uri): String {
        val documentId = DocumentsContract.getTreeDocumentId(tree)
        val volume = documentId.substringBefore(':')
        val path = documentId.substringAfter(':', "")
        if (volume == "primary") {
            return if (path.isEmpty()) "Internal storage" else "Internal storage/$path"
        }
        // A cloud drive or SD card: ask the provider what it calls the folder.
        val folder = DocumentsContract.buildDocumentUriUsingTree(tree, documentId)
        return displayNameOf(folder) ?: path.ifEmpty { documentId }
    }

    /** Copying a whole vault can take a while; it must not block the UI. */
    private fun writeInBackground(tree: Uri, source: File, name: String, result: MethodChannel.Result) {
        thread(name = "backup-write") {
            val outcome = runCatching { write(tree, source, name) }
            mainThread.post {
                when (val error = outcome.exceptionOrNull()) {
                    null -> result.success(null)
                    // The folder was deleted or moved, or the grant was revoked.
                    is SecurityException, is FileNotFoundException, is IllegalArgumentException ->
                        result.error("access_lost", error.message, null)
                    else -> result.error("write_failed", error.message, null)
                }
            }
        }
    }

    /**
     * Writes [source] into the folder as [name], then removes older backups.
     *
     * The new file is written in full before anything is deleted, so a write
     * that fails halfway never costs the user the backup they already had.
     */
    private fun write(tree: Uri, source: File, name: String) {
        val resolver = activity.contentResolver
        val folderId = DocumentsContract.getTreeDocumentId(tree)
        val folder = DocumentsContract.buildDocumentUriUsingTree(tree, folderId)

        // If `name` is taken, the provider picks a variant such as "name (1)".
        val created = DocumentsContract.createDocument(resolver, folder, "application/zip", name)
            ?: throw IOException("Could not create the backup file")
        try {
            val output = resolver.openOutputStream(created)
                ?: throw IOException("Could not open the backup file")
            output.use { out -> source.inputStream().use { it.copyTo(out) } }
        } catch (e: Exception) {
            runCatching { DocumentsContract.deleteDocument(resolver, created) }
            throw e
        }

        // Older backups: exactly `name`, or a "name (n)" variant of it.
        val stem = Regex.escape(name.substringBeforeLast('.'))
        val extension = Regex.escape(name.substringAfterLast('.'))
        val isBackup = Regex("^$stem( \\(\\d+\\))?\\.$extension$")
        val createdId = DocumentsContract.getDocumentId(created)
        val older = mutableListOf<String>()
        resolver.query(
            DocumentsContract.buildChildDocumentsUriUsingTree(tree, folderId),
            arrayOf(Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME),
            null, null, null,
        )?.use { rows ->
            while (rows.moveToNext()) {
                val id = rows.getString(0)
                val displayName = rows.getString(1) ?: continue
                if (id != createdId && isBackup.matches(displayName)) older += id
            }
        }
        for (id in older) {
            runCatching {
                DocumentsContract.deleteDocument(
                    resolver, DocumentsContract.buildDocumentUriUsingTree(tree, id),
                )
            }
        }
        // If the provider had to pick a variant, take the plain name back now
        // that it is free. Renaming a file to the name it already has would
        // make the provider pick a variant again, hence the check. Cosmetic
        // if it fails.
        if (displayNameOf(created) != name) {
            runCatching { DocumentsContract.renameDocument(resolver, created, name) }
        }
    }

    private fun displayNameOf(document: Uri): String? = runCatching {
        activity.contentResolver
            .query(document, arrayOf(Document.COLUMN_DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
    }.getOrNull()

    private companion object {
        const val PICK_FOLDER = 0x4D45 // "ME"
        const val READ_WRITE =
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
    }
}
