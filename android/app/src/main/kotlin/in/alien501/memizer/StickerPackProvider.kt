package `in`.alien501.memizer

import android.content.ContentProvider
import android.content.ContentValues
import android.content.UriMatcher
import android.content.res.AssetFileDescriptor
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.ParcelFileDescriptor

/**
 * How WhatsApp reads the sticker packs in [StickerPacks]. WhatsApp defines
 * this interface: the four addresses, the column names and the MIME types
 * below are its contract and must not be renamed.
 *
 * Exported, but readable only by apps holding `com.whatsapp.sticker.READ`
 * (see AndroidManifest.xml), and it serves nothing except sticker files:
 * no path in a request can reach the vault.
 */
class StickerPackProvider : ContentProvider() {
    private lateinit var authority: String
    private val matcher = UriMatcher(UriMatcher.NO_MATCH)

    override fun onCreate(): Boolean {
        authority = authority(context!!.packageName)
        matcher.addURI(authority, "metadata", ALL_PACKS)
        matcher.addURI(authority, "metadata/*", ONE_PACK)
        matcher.addURI(authority, "stickers/*", STICKERS)
        matcher.addURI(authority, "stickers_asset/*/*", FILE)
        return true
    }

    override fun query(
        uri: Uri,
        projection: Array<String>?,
        selection: String?,
        selectionArgs: Array<String>?,
        sortOrder: String?,
    ): Cursor {
        val context = context!!
        val cursor = when (matcher.match(uri)) {
            ALL_PACKS -> packs(StickerPacks.complete(context))
            ONE_PACK -> packs(StickerPacks.complete(context).filter { it.identifier == uri.lastPathSegment })
            STICKERS -> stickers(StickerPacks.read(context, uri.lastPathSegment!!))
            else -> throw IllegalArgumentException("Unknown URI: $uri")
        }
        cursor.setNotificationUri(context.contentResolver, uri)
        return cursor
    }

    private fun packs(packs: List<StickerPack>): MatrixCursor {
        val cursor = MatrixCursor(
            arrayOf(
                "sticker_pack_identifier",
                "sticker_pack_name",
                "sticker_pack_publisher",
                "sticker_pack_icon",
                "android_play_store_link",
                "ios_app_download_link",
                "sticker_pack_publisher_email",
                "sticker_pack_publisher_website",
                "sticker_pack_privacy_policy_website",
                "sticker_pack_license_agreement_website",
                "image_data_version",
                "whatsapp_will_not_cache_stickers",
                "animated_sticker_pack",
            ),
        )
        for (pack in packs) {
            cursor.addRow(
                arrayOf<Any>(
                    pack.identifier,
                    pack.name,
                    StickerPacks.PUBLISHER,
                    StickerPacks.TRAY_FILE,
                    "", "", "", "", "", "",
                    pack.version,
                    0,
                    if (pack.animated) 1 else 0,
                ),
            )
        }
        return cursor
    }

    private fun stickers(pack: StickerPack?): MatrixCursor {
        val cursor = MatrixCursor(
            arrayOf(
                "sticker_file_name",
                "sticker_emoji",
                "sticker_accessibility_text",
                // Read by WhatsApp 2.26.48.10 and later; ignored before that.
                "sticker_sound_file_name",
            ),
        )
        for (sticker in pack?.stickers.orEmpty()) {
            cursor.addRow(arrayOf<Any?>(sticker.file, sticker.emoji, sticker.text, sticker.sound))
        }
        return cursor
    }

    override fun openAssetFile(uri: Uri, mode: String): AssetFileDescriptor? {
        if (matcher.match(uri) != FILE) return null
        val segments = uri.pathSegments
        val file = StickerPacks.file(context!!, segments[1], segments[2]) ?: return null
        return AssetFileDescriptor(
            ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY),
            0,
            AssetFileDescriptor.UNKNOWN_LENGTH,
        )
    }

    override fun getType(uri: Uri): String = when (matcher.match(uri)) {
        ALL_PACKS -> "vnd.android.cursor.dir/vnd.$authority.metadata"
        ONE_PACK -> "vnd.android.cursor.item/vnd.$authority.metadata"
        STICKERS -> "vnd.android.cursor.dir/vnd.$authority.stickers"
        FILE -> when (uri.lastPathSegment?.substringAfterLast('.')) {
            "png" -> "image/png"
            "m4a" -> "audio/mp4"
            else -> "image/webp"
        }
        else -> throw IllegalArgumentException("Unknown URI: $uri")
    }

    // Read-only: WhatsApp never writes here, and nothing else may.
    override fun insert(uri: Uri, values: ContentValues?): Uri? =
        throw UnsupportedOperationException()

    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<String>?): Int =
        throw UnsupportedOperationException()

    override fun update(
        uri: Uri,
        values: ContentValues?,
        selection: String?,
        selectionArgs: Array<String>?,
    ): Int = throw UnsupportedOperationException()

    companion object {
        private const val ALL_PACKS = 1
        private const val ONE_PACK = 2
        private const val STICKERS = 3
        private const val FILE = 4

        /** Must match `android:authorities` of this provider in AndroidManifest.xml. */
        fun authority(packageName: String) = "$packageName.stickercontentprovider"
    }
}
