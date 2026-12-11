package com.feedbackdemo.app

import android.app.Activity
import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException

/**
 * Writes files into the public Downloads collection.
 *
 * On Android 10+ this goes through MediaStore (scoped storage) so no storage
 * permission is needed. On older devices it falls back to the public Downloads
 * directory.
 */
class MediaStoreBridge(private val activity: Activity) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "remoteward/media_store"
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "saveToDownloads" -> {
                val path = call.argument<String>("path")
                val displayName = call.argument<String>("displayName")
                val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                if (path.isNullOrBlank() || displayName.isNullOrBlank()) {
                    result.error("bad_args", "path and displayName are required", null)
                    return
                }
                runOffMainThread(result) {
                    val source = File(path)
                    if (!source.exists()) {
                        throw IOException("Source file is missing: $path")
                    }
                    saveBytes(source.readBytes(), displayName, mimeType)
                }
            }

            "saveTextToDownloads" -> {
                val displayName = call.argument<String>("displayName")
                val mimeType = call.argument<String>("mimeType") ?: "text/plain"
                val contents = call.argument<String>("contents")
                if (displayName.isNullOrBlank() || contents == null) {
                    result.error("bad_args", "displayName and contents are required", null)
                    return
                }
                runOffMainThread(result) {
                    saveBytes(contents.toByteArray(Charsets.UTF_8), displayName, mimeType)
                }
            }

            else -> result.notImplemented()
        }
    }

    private fun runOffMainThread(
        result: MethodChannel.Result,
        work: () -> Map<String, Any>,
    ) {
        Thread {
            try {
                val saved = work()
                activity.runOnUiThread { result.success(saved) }
            } catch (error: Throwable) {
                activity.runOnUiThread {
                    result.error("save_failed", error.message ?: "Could not save the file", null)
                }
            }
        }.start()
    }

    private fun saveBytes(bytes: ByteArray, displayName: String, mimeType: String): Map<String, Any> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, displayName)
                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val resolver = activity.contentResolver
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IOException("Could not create a Downloads entry")
            resolver.openOutputStream(uri).use { stream ->
                if (stream == null) throw IOException("Could not open $uri for writing")
                stream.write(bytes)
            }
            val publish = ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) }
            resolver.update(uri, publish, null, null)
            return mapOf(
                "uri" to uri.toString(),
                "displayName" to displayName,
                "sizeBytes" to bytes.size,
            )
        }

        @Suppress("DEPRECATION")
        val downloads = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        if (!downloads.exists() && !downloads.mkdirs()) {
            throw IOException("Could not create the Downloads folder")
        }
        val target = uniqueFile(downloads, displayName)
        target.writeBytes(bytes)
        return mapOf(
            "uri" to target.toURI().toString(),
            "displayName" to target.name,
            "sizeBytes" to bytes.size,
        )
    }

    private fun uniqueFile(directory: File, displayName: String): File {
        var candidate = File(directory, displayName)
        if (!candidate.exists()) return candidate
        val dot = displayName.lastIndexOf('.')
        val base = if (dot > 0) displayName.substring(0, dot) else displayName
        val extension = if (dot > 0) displayName.substring(dot) else ""
        var index = 1
        while (candidate.exists()) {
            candidate = File(directory, "$base ($index)$extension")
            index++
        }
        return candidate
    }
}
