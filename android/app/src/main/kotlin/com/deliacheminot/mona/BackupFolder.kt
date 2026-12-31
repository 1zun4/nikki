package com.deliacheminot.mona

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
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
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

/**
 * @agent claude-opus-5-6
 * @agent gemini-4-neon
 */
class BackupFolder : FlutterPlugin, ActivityAware, MethodCallHandler, ActivityResultListener {
    private var channel: MethodChannel? = null
    private var content: ContentResolver? = null
    @Volatile
    private var activity: ActivityPluginBinding? = null
    private var picked: MethodChannel.Result? = null
    private val main = Handler(Looper.getMainLooper())
    private val io = Executors.newSingleThreadExecutor()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        content = binding.applicationContext.contentResolver
        channel = MethodChannel(
            binding.binaryMessenger,
            "net.ccbluex.nikki/backup_folder",
            StandardMethodCodec.INSTANCE,
            binding.binaryMessenger.makeBackgroundTaskQueue(),
        ).also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        content = null
        io.shutdown()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivity() {
        activity?.removeActivityResultListener(this)
        activity = null
        main.post {
            picked?.success(null)
            picked = null
        }
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() {
        activity?.removeActivityResultListener(this)
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "pick" -> pick(result)
                "write" -> result.success(
                    write(
                        Uri.parse(requireNotNull(call.argument<String>("folder"))),
                        requireNotNull(call.argument<String>("name")),
                        File(requireNotNull(call.argument<String>("path"))),
                    )
                )
                "delete" -> result.success(delete(Uri.parse(requireNotNull(call.arguments as? String))))
                "release" -> result.success(release(Uri.parse(requireNotNull(call.arguments as? String))))
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("backup_folder", e.message, null)
        }
    }

    private fun pick(result: MethodChannel.Result) {
        val current = activity?.activity
        if (current == null) {
            result.error("backup_folder", "no activity", null)
            return
        }
        current.runOnUiThread {
            picked?.success(null)
            picked = result
            try {
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
                    READ_AND_WRITE or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
                )
                current.startActivityForResult(intent, PICK)
            } catch (e: Exception) {
                picked = null
                result.error("backup_folder", e.message, null)
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK) return false
        val result = picked ?: return true
        picked = null
        val uri = data?.data?.takeIf { resultCode == Activity.RESULT_OK }
        if (uri == null) {
            result.success(null)
            return true
        }
        io.execute {
            try {
                val store = requireNotNull(content)
                store.takePersistableUriPermission(uri, READ_AND_WRITE)
                val label = name(store, uri)
                main.post { result.success(mapOf("uri" to uri.toString(), "name" to label)) }
            } catch (e: Exception) {
                main.post { result.error("backup_folder", e.message, null) }
            }
        }
        return true
    }

    private fun document(folder: Uri): Uri =
        DocumentsContract.buildDocumentUriUsingTree(folder, DocumentsContract.getTreeDocumentId(folder))

    private fun name(store: ContentResolver, folder: Uri): String =
        store.query(document(folder), arrayOf(Document.COLUMN_DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
            ?: folder.lastPathSegment.orEmpty()

    private fun write(folder: Uri, name: String, backup: File): String {
        val store = requireNotNull(content)
        val file = DocumentsContract.createDocument(store, document(folder), "application/zip", name)
            ?: throw IOException("$name was not created")
        try {
            (store.openOutputStream(file) ?: throw IOException("$name was not opened"))
                .use { out -> backup.inputStream().use { it.copyTo(out) } }
        } catch (e: Exception) {
            delete(file)
            throw e
        }
        return file.toString()
    }

    private fun delete(file: Uri): Boolean =
        runCatching { DocumentsContract.deleteDocument(requireNotNull(content), file) }.getOrDefault(false)

    private fun release(folder: Uri): Boolean =
        runCatching { requireNotNull(content).releasePersistableUriPermission(folder, READ_AND_WRITE) }.isSuccess

    private companion object {
        const val PICK = 7301
        const val READ_AND_WRITE =
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
    }
}
