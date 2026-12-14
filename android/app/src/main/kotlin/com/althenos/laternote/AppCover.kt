package com.althenos.laternote

import android.app.Activity
import android.view.WindowManager
import io.flutter.embedding.engine.FlutterEngine

/**
 * Hides the app's content in the app switcher while the app lock is on.
 * `FLAG_SECURE` works on every Android version, and also blocks screenshots.
 */
class AppCover(private val activity: Activity) : AppCoverHostApi {
    fun attach(engine: FlutterEngine) {
        AppCoverHostApi.setUp(engine.dartExecutor.binaryMessenger, this)
    }

    override fun setEnabled(enabled: Boolean) {
        if (enabled) {
            activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    override fun uncover() = Unit
}
