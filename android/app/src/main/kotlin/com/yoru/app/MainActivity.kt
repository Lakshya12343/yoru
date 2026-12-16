package com.yoru.app

import android.app.PictureInPictureParams
import android.content.pm.ActivityInfo
import android.provider.Settings
import android.view.OrientationEventListener
import android.content.res.Configuration
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import android.database.Cursor
import android.util.Rational
import java.io.File
import java.security.MessageDigest
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.ryanheise.audioservice.AudioServiceActivity

class MainActivity : AudioServiceActivity() {
    private val channelName = "com.yoru.app/pip"
    private val libraryChannelName = "com.yoru.app/local_library"
    private var pipEnabled = false
    private var methodChannel: MethodChannel? = null
    private var libraryChannel: MethodChannel? = null
    private var orientationListener: OrientationEventListener? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        libraryChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, libraryChannelName)
        libraryChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "scanTree", "materializeUri", "releaseTree" -> Thread {
                    try {
                        val value: Any? = when (call.method) {
                            "scanTree" -> scanTree(call.argument<String>("treeUri")!!)
                            "materializeUri" -> materializeUri(
                                call.argument<String>("uri")!!,
                                call.argument<String>("name") ?: "media",
                            )
                            else -> {
                                releaseTree(call.argument<String>("treeUri")!!)
                                null
                            }
                        }
                        runOnUiThread { result.success(value) }
                    } catch (error: Exception) {
                        runOnUiThread {
                            result.error(
                                "LOCAL_LIBRARY",
                                error.message ?: "Local library operation failed",
                                null,
                            )
                        }
                    }
                }.start()
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.yoru.app/orientation")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "lock" -> {
                        lockOrientation(call.arguments == "landscape")
                        result.success(null)
                    }
                    "release" -> {
                        releaseOrientation()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "enter" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                        result.success(false)
                    } else {
                        pipEnabled = true
                        enterPictureInPictureMode(pipParams())
                        result.success(true)
                    }
                }
                "setEnabled" -> {
                    pipEnabled = call.argument<Boolean>("enabled") ?: false
                    updatePipParams()
                    result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                }
                else -> result.notImplemented()
            }
        }
    }

    // Rotates at once, then hands control back to auto-rotate as soon as the
    // device is held that way. With auto-rotate off the lock stays.
    private fun lockOrientation(landscape: Boolean) {
        orientationListener?.disable()
        requestedOrientation = if (landscape) {
            ActivityInfo.SCREEN_ORIENTATION_USER_LANDSCAPE
        } else {
            ActivityInfo.SCREEN_ORIENTATION_USER_PORTRAIT
        }
        @Suppress("DEPRECATION")
        val rotation = windowManager.defaultDisplay.rotation
        val upright = rotation == android.view.Surface.ROTATION_0 ||
            rotation == android.view.Surface.ROTATION_180
        val naturalLandscape = upright ==
            (resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE)
        orientationListener = object : OrientationEventListener(this) {
            override fun onOrientationChanged(angle: Int) {
                if (angle == ORIENTATION_UNKNOWN) return
                val sideways = angle in 60..120 || angle in 240..300
                val level = angle <= 30 || angle >= 330 || angle in 150..210
                if (!sideways && !level) return
                val heldLandscape = sideways != naturalLandscape
                val autoRotate = Settings.System.getInt(
                    contentResolver,
                    Settings.System.ACCELEROMETER_ROTATION,
                    0,
                ) == 1
                if (heldLandscape == landscape && autoRotate) releaseOrientation()
            }
        }.also { it.enable() }
    }

    private fun releaseOrientation() {
        orientationListener?.disable()
        orientationListener = null
        requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
    }

    override fun onDestroy() {
        orientationListener?.disable()
        super.onDestroy()
    }

    private fun pipParams(): PictureInPictureParams =
        PictureInPictureParams.Builder()
            .setAspectRatio(Rational(16, 9))
            .apply {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    setAutoEnterEnabled(pipEnabled)
                }
            }
            .build()

    private fun updatePipParams() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            setPictureInPictureParams(pipParams())
        }
    }

    private fun scanTree(treeUriValue: String): List<Map<String, Any?>> {
        val treeUri = Uri.parse(treeUriValue)
        val rootId = DocumentsContract.getTreeDocumentId(treeUri)
        val rows = mutableListOf<Map<String, Any?>>()
        scanDocumentChildren(treeUri, rootId, rows)
        return rows
    }

    private fun scanDocumentChildren(
        treeUri: Uri,
        parentId: String,
        rows: MutableList<Map<String, Any?>>,
    ) {
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentId)
        val columns = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
        )
        val cursor: Cursor? = contentResolver.query(childrenUri, columns, null, null, null)
        cursor?.use {
            val idIndex = it.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
            val nameIndex = it.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
            val mimeIndex = it.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_MIME_TYPE)
            val sizeIndex = it.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_SIZE)
            while (it.moveToNext()) {
                val id = it.getString(idIndex)
                val name = it.getString(nameIndex) ?: continue
                val mime = it.getString(mimeIndex) ?: "application/octet-stream"
                val uri = DocumentsContract.buildDocumentUriUsingTree(treeUri, id)
                val parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, parentId)
                if (mime == DocumentsContract.Document.MIME_TYPE_DIR) {
                    scanDocumentChildren(treeUri, id, rows)
                } else if (name.substringAfterLast('.', "").lowercase() in setOf(
                        "mp4", "mkv", "srt", "ass", "jpg", "jpeg", "png", "webp",
                    )
                ) {
                    rows.add(
                        mapOf(
                            "name" to name,
                            "uri" to uri.toString(),
                            "parentUri" to parentUri.toString(),
                            "mimeType" to mime,
                            "size" to if (it.isNull(sizeIndex)) null else it.getLong(sizeIndex),
                        ),
                    )
                }
            }
        }
    }

    private fun materializeUri(uriValue: String, name: String): String {
        val uri = Uri.parse(uriValue)
        val safeName = name.substringAfterLast('/').replace(Regex("[^A-Za-z0-9._-]"), "_")
        val digest = MessageDigest.getInstance("SHA-256")
            .digest(uriValue.toByteArray())
            .take(12)
            .joinToString("") { "%02x".format(it) }
        val directory = File(filesDir, "local_library_media").apply { mkdirs() }
        val destination = File(directory, "${digest}_$safeName")
        if (!destination.exists()) {
            val input = contentResolver.openInputStream(uri)
                ?: throw IllegalStateException("Cannot read the selected document")
            input.use { source ->
                destination.outputStream().use { output -> source.copyTo(output) }
            }
        }
        return destination.absolutePath
    }

    private fun releaseTree(treeUriValue: String) {
        val uri = Uri.parse(treeUriValue)
        contentResolver.releasePersistableUriPermission(
            uri,
            android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION,
        )
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (pipEnabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            enterPictureInPictureMode(pipParams())
        }
    }

    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: Configuration,
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        methodChannel?.invokeMethod("pipChanged", isInPictureInPictureMode)
    }
}
