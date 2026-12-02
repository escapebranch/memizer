package `in`.alien501.memizer

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Android 12's "media management" access: once the user grants it, the app
 * may delete photos and videos from the gallery without the system asking
 * for each batch. It is granted on a system settings screen, not a dialog.
 *
 * The Dart side is MediaManagement (media_management.dart).
 */
class MediaManagementChannel(private val activity: Activity, messenger: BinaryMessenger) {
    init {
        MethodChannel(messenger, "memizer/media_management").setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> result.success(status())
                "openSettings" -> {
                    openSettings()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun status(): String = when {
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S -> "unsupported"
        MediaStore.canManageMedia(activity) -> "granted"
        else -> "denied"
    }

    private fun openSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        val forThisApp = Intent(Settings.ACTION_REQUEST_MANAGE_MEDIA)
            .setData(Uri.parse("package:${activity.packageName}"))
        try {
            activity.startActivity(forThisApp)
        } catch (e: Exception) {
            // Some phones only offer the list of all apps.
            runCatching { activity.startActivity(Intent(Settings.ACTION_REQUEST_MANAGE_MEDIA)) }
        }
    }
}
