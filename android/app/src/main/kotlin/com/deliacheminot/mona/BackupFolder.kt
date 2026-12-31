package com.deliacheminot.mona

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.PluginRegistry.ActivityResultListener
import io.flutter.plugin.common.StandardMethodCodec
import java.io.IOException

/**
 * @agent claude-opus-5-6
 * @agent gemini-4-neon
 */
class BackupFolder : FlutterPlugin, ActivityAware, MethodCallHandler, ActivityResultListener {
    private lateinit var channel: MethodChannel
    private lateinit var content: ContentResolver
    private var activity: ActivityPluginBinding? = null
    private var picked: MethodChannel.Result? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        content = binding.applicationContext.contentResolver
        channel = MethodChannel(
            binding.binaryMessenger,
            "net.ccbluex.nikki/backup_folder",
            StandardMethodCodec.INSTANCE,
            binding.binaryMessenger.makeBackgroundTaskQueue(),
        )
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) =
        channel.setMethodCallHandler(null)

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivity() {
        activity?.removeActivityResultListener(this)
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "pick" -> pick(result)
                "write" -> result.success(
                    write(Uri.parse(call.argument("folder")), call.argument("name")!!, call.argument("content")!!)
                )
                "delete" -> result.success(delete(Uri.parse(call.arguments())))
                "release" -> result.success(release(Uri.parse(call.arguments())))
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("backup_folder", e.message, null)
        }
    }

    private fun pick(result: MethodChannel.Result) {
        val activity = checkNotNull(activity).activity
        activity.runOnUiThread {
            picked = result
            activity.startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), PICK)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK) return false
        val result = picked ?: return true
        picked = null
        try {
            result.success(data?.data?.takeIf { resultCode == Activity.RESULT_OK }?.let {
                content.takePersistableUriPermission(it, READ_AND_WRITE)
                mapOf("uri" to it.toString(), "name" to name(it))
            })
        } catch (e: Exception) {
            result.error("backup_folder", e.message, null)
        }
        return true
    }

    private fun document(folder: Uri): Uri =
        DocumentsContract.buildDocumentUriUsingTree(folder, DocumentsContract.getTreeDocumentId(folder))

    private fun name(folder: Uri): String =
        content.query(document(folder), arrayOf(Document.COLUMN_DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
            ?: folder.lastPathSegment.orEmpty()

    private fun write(folder: Uri, name: String, content: String): String {
        val file = DocumentsContract.createDocument(this.content, document(folder), "application/json", name)
            ?: throw IOException("$name was not created")
        try {
            (this.content.openOutputStream(file) ?: throw IOException("$name was not opened"))
                .use { it.write(content.toByteArray()) }
        } catch (e: Exception) {
            delete(file)
            throw e
        }
        return file.toString()
    }

    private fun delete(file: Uri): Boolean =
        runCatching { DocumentsContract.deleteDocument(content, file) }.getOrDefault(false)

    private fun release(folder: Uri): Boolean =
        runCatching { content.releasePersistableUriPermission(folder, READ_AND_WRITE) }.isSuccess

    private companion object {
        const val PICK = 7301
        const val READ_AND_WRITE =
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
    }
}
