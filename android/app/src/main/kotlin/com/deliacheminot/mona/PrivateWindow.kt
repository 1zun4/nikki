package com.deliacheminot.mona

import android.app.Activity
import android.os.Build
import android.view.WindowManager.LayoutParams
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler

/**
 * @agent claude-opus-5-6
 */
class PrivateWindow : FlutterPlugin, ActivityAware, MethodCallHandler {
    private var channel: MethodChannel? = null
    private var activity: Activity? = null
    private var isPrivate = false
    private var allowsScreenshots = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, "net.ccbluex.nikki/private_window")
            .also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        update()
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "update") {
            result.notImplemented()
            return
        }
        isPrivate = call.argument<Boolean>("isPrivate") == true
        allowsScreenshots = call.argument<Boolean>("allowsScreenshots") == true
        update()
        result.success(null)
    }

    private fun update() {
        val current = activity ?: return
        if (isPrivate && !allowsScreenshots) {
            current.window.addFlags(LayoutParams.FLAG_SECURE)
        } else {
            current.window.clearFlags(LayoutParams.FLAG_SECURE)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            current.setRecentsScreenshotEnabled(!isPrivate)
        }
    }
}
