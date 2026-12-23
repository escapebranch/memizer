package `in`.alien501.memizer

import android.content.Context
import android.net.Uri
import android.webkit.MimeTypeMap
import java.io.File
import java.util.UUID

/**
 * Copies media other apps and folders hold (`content://` addresses) into
 * this app's cache, as ordinary files that the Dart side can import. Dart
 * deletes each copy once it is in the vault.
 */
object MediaCopies {
    /** Copies [uri] and returns the new file, or null when it cannot be read. */
    fun copy(context: Context, uri: Uri, name: String? = null): File? {
        val resolver = context.contentResolver
        val copies = File(context.cacheDir, "incoming")
        // Each copy has a folder of its own, so that it can keep its name.
        // Clear away the ones Dart has emptied; delete() spares the others.
        copies.listFiles()?.forEach { it.delete() }
        val target = File(
            File(copies, UUID.randomUUID().toString()).apply { mkdirs() },
            fileName(name ?: DocumentFolders.displayNameOf(resolver, uri), resolver.getType(uri)),
        )
        return try {
            resolver.openInputStream(uri)!!.use { input ->
                target.outputStream().use(input::copyTo)
            }
            target
        } catch (e: Exception) {
            // Gone, or the permission to read it is.
            target.parentFile?.deleteRecursively()
            null
        }
    }

    /**
     * A safe file name. Names come from other apps and are not to be
     * trusted: anything that could be a path is dropped, and an extension
     * is added when the name has none, since imports go by extension.
     */
    private fun fileName(name: String?, mimeType: String?): String {
        val bare = name.orEmpty().substringAfterLast('/').substringAfterLast('\\')
            .replace(Regex("[\\p{Cntrl}:*?\"<>|]"), "").trimStart('.').takeLast(100)
            .ifEmpty { "Shared" }
        if (bare.substringAfterLast('.', "").length in 2..4) return bare
        val extension = MimeTypeMap.getSingleton().getExtensionFromMimeType(mimeType) ?: return bare
        return "$bare.$extension"
    }
}
