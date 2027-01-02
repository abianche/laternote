package com.althenos.laternote

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.content.pm.ActivityInfo
import android.content.res.Configuration
import android.net.Uri
import android.os.Bundle
import androidx.core.content.IntentCompat
import androidx.window.layout.WindowMetricsCalculator
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import java.io.ByteArrayOutputStream
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/** A fragment activity, which the system unlock prompt (`local_auth`) needs. */
class MainActivity : FlutterFragmentActivity() {
    private val openedFiles = OpenedFiles(this)
    private val backupFolder = BackupFolder(this)

    override fun onCreate(savedInstanceState: Bundle?) {
        // A recreated activity has already handed its intent's file over.
        if (savedInstanceState == null) openedFiles.remember(intent)
        super.onCreate(savedInstanceState)
        rotateOnLargeScreens()
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        // A foldable was opened or closed.
        rotateOnLargeScreens()
    }

    /**
     * Lifts the manifest's portrait lock on tablets and open foldables.
     * Android 16 ignores the lock there; older versions don't.
     */
    private fun rotateOnLargeScreens() {
        // The whole screen: while the lock letterboxes the app, its
        // configuration only has the size of its narrower window.
        val screen = WindowMetricsCalculator.getOrCreate().computeMaximumWindowMetrics(this).bounds
        val width = minOf(screen.width(), screen.height()) / resources.displayMetrics.density
        requestedOrientation = if (width >= 600) {
            ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
        } else {
            ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        openedFiles.attach(flutterEngine)
        backupFolder.attach(flutterEngine)
        AppCover(this).attach(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (openedFiles.remember(intent)) openedFiles.notifyOpened()
    }
}

/**
 * Letter files other apps open with Laternote or share to it. Remembers the
 * latest one until Dart takes it, and reads it off the main thread.
 */
private class OpenedFiles(private val activity: Activity) : OpenedFilesHostApi {
    private var pending: Uri? = null
    private var flutterApi: OpenedFilesFlutterApi? = null

    fun attach(engine: FlutterEngine) {
        val messenger = engine.dartExecutor.binaryMessenger
        OpenedFilesHostApi.setUp(messenger, this)
        flutterApi = OpenedFilesFlutterApi(messenger)
    }

    /** Keeps the file [intent] opens or shares, if any; returns whether it had one. */
    fun remember(intent: Intent?): Boolean {
        // Reopening the app from Recents repeats the intent that started it,
        // whose file was already handed over.
        if (intent == null || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) {
            return false
        }
        val uri = when (intent.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND ->
                IntentCompat.getParcelableExtra(intent, Intent.EXTRA_STREAM, Uri::class.java)
            else -> null
        } ?: return false
        synchronized(this) { pending = uri }
        return true
    }

    fun notifyOpened() {
        val api = flutterApi ?: return
        CoroutineScope(Dispatchers.Main).launch {
            // Dart also takes the file when it starts, so a missed call
            // loses nothing.
            runCatching { api.fileOpened() }
        }
    }

    override fun takeOpenedFile(maxBytes: Long): ByteArray? {
        val uri = synchronized(this) { pending.also { pending = null } } ?: return null
        refusePrivate(uri)
        try {
            val stream = activity.contentResolver.openInputStream(uri)
                ?: throw FlutterError("unreadable", null, null)
            return stream.use { input ->
                val out = ByteArrayOutputStream()
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    val read = input.read(buffer)
                    if (read < 0) break
                    out.write(buffer, 0, read)
                    if (out.size() > maxBytes) throw FlutterError("too_large", null, null)
                }
                out.toByteArray()
            }
        } catch (e: FlutterError) {
            throw e
        } catch (e: Exception) {
            throw FlutterError("unreadable", e.message, null)
        }
    }

    /**
     * Fails if [uri] could reach the app's own storage. It is read with the
     * app's access, not that of the app that sent it, so a `file` address or
     * one of the app's own providers (plugins add some) would let any app
     * choose a private file to read.
     */
    private fun refusePrivate(uri: Uri) {
        // Android ignores a user ID before the "@" when it looks up a provider.
        val authority = uri.authority?.substringAfterLast('@')
        if (uri.scheme != ContentResolver.SCHEME_CONTENT || authority == null) {
            throw FlutterError("refused_address", null, null)
        }
        // Null for providers of apps that Android hides from this one.
        val provider = activity.packageManager.resolveContentProvider(authority, 0)
        if (provider?.packageName == activity.packageName) {
            throw FlutterError("own_file", null, null)
        }
    }
}
