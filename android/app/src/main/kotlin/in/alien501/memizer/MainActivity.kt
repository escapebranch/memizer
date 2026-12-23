package `in`.alien501.memizer

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var backupFolder: BackupFolderChannel? = null
    private var publicMedia: PublicMediaChannel? = null
    private var stickerPacks: StickerPackChannel? = null
    private var incoming: IncomingMediaChannel? = null

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (backupFolder?.onActivityResult(requestCode, resultCode, data) == true) return
        if (publicMedia?.onActivityResult(requestCode, resultCode, data) == true) return
        if (stickerPacks?.onActivityResult(requestCode, resultCode, data) == true) return
        super.onActivityResult(requestCode, resultCode, data)
    }

    /** Something was shared to Memizer while it was already open. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        incoming?.receive(intent)
    }

    /** Takes back any temporary gallery copies whose time ran out meanwhile. */
    override fun onResume() {
        super.onResume()
        TemporaryCopies.sweep(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        backupFolder = BackupFolderChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        OriginalsChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        MediaManagementChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        publicMedia = PublicMediaChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        stickerPacks = StickerPackChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        WatchedFoldersChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        incoming = IncomingMediaChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        incoming?.receive(intent)

        // The Dart side of this channel is FileSharer (file_sharer.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "memizer/share")
            .setMethodCallHandler { call, result ->
                val path = call.argument<String>("path")
                val mimeType = call.argument<String>("mimeType")
                if (path == null || mimeType == null) {
                    result.error("bad_arguments", "path and mimeType are required", null)
                    return@setMethodCallHandler
                }

                val uri = try {
                    FileProvider.getUriForFile(this, "$packageName.media", File(path))
                } catch (e: IllegalArgumentException) {
                    // The file is outside the directory media_paths.xml allows.
                    result.error("not_shareable", e.message, null)
                    return@setMethodCallHandler
                }

                when (call.method) {
                    "copy" -> {
                        copyToClipboard(uri)
                        // Whether the system itself told the user: Android 13
                        // and later show their own "Copied" overlay.
                        result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU)
                    }
                    "shareToWhatsApp" ->
                        if (sendToWhatsApp(uri, mimeType)) {
                            result.success(null)
                        } else {
                            result.error("not_installed", "WhatsApp is not installed", null)
                        }
                    else -> result.notImplemented()
                }
            }
    }

    /** The system grants whichever app pastes the clip read access to [uri]. */
    private fun copyToClipboard(uri: Uri) {
        val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        clipboard.setPrimaryClip(ClipData.newUri(contentResolver, "Meme", uri))
    }

    /** Tries WhatsApp, then WhatsApp Business. False when neither is installed. */
    private fun sendToWhatsApp(uri: Uri, mimeType: String): Boolean {
        for (whatsApp in listOf("com.whatsapp", "com.whatsapp.w4b")) {
            val send = Intent(Intent.ACTION_SEND)
                .setType(mimeType)
                .putExtra(Intent.EXTRA_STREAM, uri)
                .setPackage(whatsApp)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            try {
                startActivity(send)
                return true
            } catch (e: ActivityNotFoundException) {
                // Not this one; try the next.
            }
        }
        return false
    }
}
