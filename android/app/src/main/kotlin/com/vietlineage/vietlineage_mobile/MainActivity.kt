package com.vietlineage.vietlineage_mobile

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.IOException

class MainActivity : FlutterActivity() {
    private data class PendingImage(val bytes: ByteArray, val reply: MethodChannel.Result)

    private var pendingImage: PendingImage? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vietlineage/restoration_documents")
            .setMethodCallHandler { call, reply ->
                if (call.method != "saveImage") {
                    reply.notImplemented()
                    return@setMethodCallHandler
                }
                val bytes = call.argument<ByteArray>("bytes")
                val name = call.argument<String>("name")
                val mimeType = call.argument<String>("mimeType")
                if (pendingImage != null || bytes == null || name == null ||
                    (mimeType != "image/jpeg" && mimeType != "image/png")) {
                    reply.error("SAVE_IMAGE", null, null)
                    return@setMethodCallHandler
                }

                val picker = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = mimeType
                    putExtra(Intent.EXTRA_TITLE, name)
                }
                pendingImage = PendingImage(bytes, reply)
                try {
                    startActivityForResult(picker, CREATE_RESTORATION_IMAGE)
                } catch (error: RuntimeException) {
                    pendingImage = null
                    reply.error("SAVE_IMAGE", null, null)
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != CREATE_RESTORATION_IMAGE) return
        val image = pendingImage ?: return
        val destination = data?.data
        if (resultCode != Activity.RESULT_OK || destination == null) {
            pendingImage = null
            image.reply.success(false)
            return
        }
        Thread {
            val saved = try {
                val output = contentResolver.openOutputStream(destination)
                    ?: throw IOException("No document output stream")
                output.use { it.write(image.bytes) }
                true
            } catch (error: IOException) {
                false
            } catch (error: SecurityException) {
                false
            }
            runOnUiThread {
                pendingImage = null
                if (saved) image.reply.success(true)
                else image.reply.error("SAVE_IMAGE", null, null)
            }
        }.start()
    }

    private companion object {
        const val CREATE_RESTORATION_IMAGE = 7361
    }
}
