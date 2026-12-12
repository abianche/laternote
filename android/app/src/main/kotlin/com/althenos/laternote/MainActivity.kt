package com.althenos.laternote

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import java.io.ByteArrayOutputStream
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class MainActivity : FlutterActivity() {
    private val openedFiles = OpenedFiles(this)
    private val backupFolder = BackupFolder(this)

    override fun onCreate(savedInstanceState: Bundle?) {
        // A recreated activity has already handed its intent's file over.
        if (savedInstanceState == null) openedFiles.remember(intent)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        openedFiles.attach(flutterEngine)
        backupFolder.attach(flutterEngine)
    }

    @Deprecated("FlutterActivity is not a ComponentActivity, so it has no result API")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!backupFolder.onActivityResult(requestCode, resultCode, data)) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (openedFiles.remember(intent)) openedFiles.notifyOpened()
    }
}

/**
 * Letter files other apps open with Laternote. Remembers the latest one
 * until Dart takes it, and reads it off the main thread.
 */
private class OpenedFiles(private val activity: FlutterActivity) : OpenedFilesHostApi {
    private var pending: Uri? = null
    private var flutterApi: OpenedFilesFlutterApi? = null

    fun attach(engine: FlutterEngine) {
        val messenger = engine.dartExecutor.binaryMessenger
        OpenedFilesHostApi.setUp(messenger, this)
        flutterApi = OpenedFilesFlutterApi(messenger)
    }

    /** Keeps the file [intent] opens, if any; returns whether it had one. */
    fun remember(intent: Intent?): Boolean {
        val uri = intent?.takeIf { it.action == Intent.ACTION_VIEW }?.data ?: return false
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
}
