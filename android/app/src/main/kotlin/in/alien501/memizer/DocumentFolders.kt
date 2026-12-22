package `in`.alien501.memizer

import android.content.ContentResolver
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document

/** Helpers for folders the user picked through the system file browser. */
object DocumentFolders {
    /** A name the user will recognise, such as "Internal storage/Documents/Memes". */
    fun labelOf(resolver: ContentResolver, tree: Uri): String {
        val documentId = DocumentsContract.getTreeDocumentId(tree)
        val volume = documentId.substringBefore(':')
        val path = documentId.substringAfter(':', "")
        if (volume == "primary") {
            return if (path.isEmpty()) "Internal storage" else "Internal storage/$path"
        }
        // A cloud drive or SD card: ask the provider what it calls the folder.
        val folder = DocumentsContract.buildDocumentUriUsingTree(tree, documentId)
        return displayNameOf(resolver, folder) ?: path.ifEmpty { documentId }
    }

    fun displayNameOf(resolver: ContentResolver, document: Uri): String? = runCatching {
        resolver.query(document, arrayOf(Document.COLUMN_DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
    }.getOrNull()
}
