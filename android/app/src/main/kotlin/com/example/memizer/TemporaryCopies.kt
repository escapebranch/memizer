package `in`.alien501.memizer

import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import java.util.concurrent.TimeUnit

/**
 * Copies of memes placed in the phone's gallery for a few minutes, and the
 * promise to take every one of them out again.
 *
 * Each copy is written down with its expiry before anything else happens,
 * and [sweep] deletes whatever has expired. Three things call it, so that a
 * copy cannot outlive the app being closed, killed or the phone restarting:
 * a timer while the app is running, a WorkManager job, and the app coming
 * to the foreground.
 */
object TemporaryCopies {
    private const val PREFERENCES = "temporary_copies"
    private const val ENTRIES = "entries"

    /** Records that [uri] must be deleted once [seconds] have passed. */
    fun track(context: Context, uri: Uri, seconds: Long) {
        val app = context.applicationContext
        val expiry = System.currentTimeMillis() + seconds * 1000
        synchronized(this) {
            write(app, read(app) + "$expiry|$uri")
        }
        // A moment late, so the sweep finds the copy already expired.
        val delay = seconds + 2
        Handler(Looper.getMainLooper()).postDelayed({ sweep(app) }, delay * 1000)
        WorkManager.getInstance(app).enqueue(
            OneTimeWorkRequestBuilder<SweepWorker>()
                .setInitialDelay(delay, TimeUnit.SECONDS)
                .build(),
        )
    }

    /** Deletes every copy whose time is up. Safe to call at any moment. */
    fun sweep(context: Context) {
        val app = context.applicationContext
        val now = System.currentTimeMillis()
        synchronized(this) {
            val remaining = read(app).filterNot { entry ->
                val expiry = entry.substringBefore('|').toLongOrNull()
                val uri = Uri.parse(entry.substringAfter('|'))
                // A malformed entry can never be acted on; drop it.
                expiry == null || (expiry <= now && delete(app, uri))
            }
            write(app, remaining.toSet())
        }
    }

    /** True when the copy is gone, including when the user removed it first. */
    private fun delete(context: Context, uri: Uri): Boolean = try {
        context.contentResolver.delete(uri, null, null)
        true
    } catch (e: SecurityException) {
        // No longer this app's to delete; retrying would never succeed.
        true
    } catch (e: Exception) {
        false // Storage is busy or unavailable; the next sweep tries again.
    }

    private fun read(context: Context): Set<String> =
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            .getStringSet(ENTRIES, emptySet()).orEmpty()

    private fun write(context: Context, entries: Set<String>) {
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            .edit().putStringSet(ENTRIES, entries).apply()
    }
}

/** Runs [TemporaryCopies.sweep] when the app itself may no longer be alive. */
class SweepWorker(context: Context, parameters: WorkerParameters) : Worker(context, parameters) {
    override fun doWork(): Result {
        TemporaryCopies.sweep(applicationContext)
        return Result.success()
    }
}
