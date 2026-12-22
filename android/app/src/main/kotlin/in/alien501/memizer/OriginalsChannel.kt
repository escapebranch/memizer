package `in`.alien501.memizer

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.FileNotFoundException
import kotlin.concurrent.thread

/**
 * Removes documents the user imported through the system file browser from
 * where they were picked. The file picker plugin takes lasting read/write
 * permission for each one; this deletes the document, or gives the
 * permission back.
 *
 * The Dart side is DocumentOriginalsAccess (document_originals_access.dart).
 */
class OriginalsChannel(private val context: Context, messenger: BinaryMessenger) {
    init {
        MethodChannel(messenger, "memizer/originals").setMethodCallHandler { call, result ->
            val uri = call.argument<String>("uri")?.let(Uri::parse)
            if (uri == null) {
                result.error("bad_arguments", "uri is required", null)
                return@setMethodCallHandler
            }
            when (call.method) {
                // Providers may do disk or network work; keep it off the UI thread.
                "delete" -> thread {
                    val gone = delete(uri)
                    if (gone) release(uri)
                    context.mainExecutor.execute { result.success(gone) }
                }
                "release" -> {
                    release(uri)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** True when the document is gone: deleted now, or already missing. */
    private fun delete(uri: Uri): Boolean {
        val resolver = context.contentResolver
        try {
            if (DocumentsContract.deleteDocument(resolver, uri)) return true
        } catch (e: FileNotFoundException) {
            return true
        } catch (e: Exception) {
            // Refused, unsupported, or the permission is gone; decided below.
        }
        return !exists(uri)
    }

    private fun exists(uri: Uri): Boolean = try {
        val columns = arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
        context.contentResolver.query(uri, columns, null, null, null)
            ?.use { it.moveToFirst() } ?: false
    } catch (e: SecurityException) {
        // No permission left to look. Report it as still there, so nothing
        // is ever called removed that might not be.
        true
    } catch (e: Exception) {
        false
    }

    private fun release(uri: Uri) {
        val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        try {
            context.contentResolver.releasePersistableUriPermission(uri, flags)
        } catch (e: SecurityException) {
            // Nothing was held for it.
        }
    }
}
