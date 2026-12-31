package com.deliacheminot.mona

import android.content.ClipData
import android.content.ClipDescription
import android.content.ClipboardManager
import android.content.Context
import android.os.Build
import android.os.PersistableBundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** @agent gemini-4-neon */
class MainActivity : FlutterFragmentActivity() {
    private var secureCount = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(BackupFolder())
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "net.ccbluex.nikki/privacy")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "acquireSecure" -> {
                        secureCount += 1
                        if (secureCount == 1) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(null)
                    }
                    "releaseSecure" -> {
                        if (secureCount > 0) {
                            secureCount -= 1
                            if (secureCount == 0) {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            }
                        }
                        result.success(null)
                    }
                    "copySensitive" -> {
                        val text = call.arguments as? String
                        if (text == null) {
                            result.error("invalid", "text required", null)
                        } else {
                            val clip = ClipData.newPlainText("", text)
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                clip.description.extras = PersistableBundle().apply {
                                    putBoolean(ClipDescription.EXTRA_IS_SENSITIVE, true)
                                }
                            }
                            val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                            clipboard.setPrimaryClip(clip)
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
