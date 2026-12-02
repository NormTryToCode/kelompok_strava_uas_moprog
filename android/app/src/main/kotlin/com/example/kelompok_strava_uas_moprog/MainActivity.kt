package com.example.kelompok_strava_uas_moprog

import android.content.ClipData
import android.content.ClipboardManager
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.speech.tts.TextToSpeech
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.Locale

class MainActivity : FlutterActivity() {
    private val shareChannel = "kelompok_strava_uas_moprog/club_share"
    private val activityShareChannel = "kelompok_strava_uas_moprog/activity_share"
    private val trackerNativeChannel = "kelompok_strava_uas_moprog/tracker_native"
    private var tts: TextToSpeech? = null
    private var ttsReady = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, shareChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getShareTargets" -> result.success(getInstalledShareTargets())
                    "shareToApp" -> {
                        val text = call.argument<String>("text") ?: ""
                        val imagePath = call.argument<String>("imagePath")
                        val packageName = call.argument<String>("packageName")
                        val activityName = call.argument<String>("activityName")
                        val ok = if (packageName.isNullOrEmpty()) {
                            false
                        } else {
                            launchDirectShare(text, imagePath, packageName, activityName)
                        }
                        result.success(ok)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, activityShareChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getImageShareTargets" -> {
                        val imageTargets = getInstalledShareTargets()
                            .filterIsInstance<Map<*, *>>()
                            .filter { it["supportsImage"] == true }
                        result.success(imageTargets)
                    }
                    "copyImageToClipboard" -> {
                        val imagePath = call.argument<String>("imagePath") ?: ""
                        result.success(copyImageToClipboard(imagePath))
                    }
                    "saveImageToGallery" -> {
                        val imagePath = call.argument<String>("imagePath") ?: ""
                        val fileName = call.argument<String>("fileName") ?: "stride_activity.png"
                        result.success(saveImageToGallery(imagePath, fileName))
                    }
                    "shareImageToPackage" -> {
                        val imagePath = call.argument<String>("imagePath")
                        val text = call.argument<String>("text") ?: ""
                        val packageName = call.argument<String>("packageName")
                        val activityName = call.argument<String>("activityName")
                        val ok = if (packageName.isNullOrEmpty() || imagePath.isNullOrEmpty()) {
                            false
                        } else {
                            launchDirectShare(text, imagePath, packageName, activityName)
                        }
                        result.success(ok)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, trackerNativeChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setKeepScreenOn" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        runOnUiThread {
                            if (enabled) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            }
                        }
                        result.success(true)
                    }
                    "speak" -> {
                        val text = call.argument<String>("text") ?: ""
                        speakText(text)
                        result.success(true)
                    }
                    "stopSpeaking" -> {
                        tts?.stop()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun speakText(text: String) {
        if (text.isBlank()) return
        if (tts == null) {
            tts = TextToSpeech(applicationContext) { status ->
                ttsReady = status == TextToSpeech.SUCCESS
                if (ttsReady) {
                    tts?.language = Locale.US
                    tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "stride_split_cue")
                }
            }
            return
        }
        if (ttsReady) {
            tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "stride_split_cue")
        }
    }

    override fun onDestroy() {
        tts?.stop()
        tts?.shutdown()
        tts = null
        ttsReady = false
        super.onDestroy()
    }

    private fun queryHandlers(mimeType: String): List<ResolveInfo> {
        val intent = Intent(Intent.ACTION_SEND).apply { type = mimeType }
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.queryIntentActivities(
                intent,
                PackageManager.ResolveInfoFlags.of(0)
            )
        } else {
            @Suppress("DEPRECATION")
            packageManager.queryIntentActivities(intent, 0)
        }
    }

    private fun getInstalledShareTargets(): List<Any> {
        val imagePackages = queryHandlers("image/*")
            .mapNotNull { it.activityInfo?.packageName }
            .toSet()

        val combined = LinkedHashMap<String, ResolveInfo>()
        for (info in queryHandlers("image/*") + queryHandlers("text/plain")) {
            val pkg = info.activityInfo?.packageName ?: continue
            if (pkg == applicationContext.packageName) continue
            combined.putIfAbsent(pkg, info)
        }

        return combined.values.map { info ->
            val pkg = info.activityInfo?.packageName ?: ""
            val activity = info.activityInfo?.name ?: ""
            mapOf<String, Any>(
                "label" to info.loadLabel(packageManager).toString(),
                "packageName" to pkg,
                "activityName" to activity,
                "supportsImage" to imagePackages.contains(pkg),
                "icon" to drawableToPngBytes(info.loadIcon(packageManager))
            )
        }
    }

    private fun drawableToPngBytes(drawable: Drawable): ByteArray {
        val size = 96
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, canvas.width, canvas.height)
        drawable.draw(canvas)
        val stream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
        bitmap.recycle()
        return stream.toByteArray()
    }

    private fun launchDirectShare(
        text: String,
        imagePath: String?,
        packageName: String,
        activityName: String?
    ): Boolean {
        return try {
            val file = imagePath?.let { File(it) }?.takeIf { it.exists() }
            val intent = Intent(Intent.ACTION_SEND).apply {
                if (file != null) {
                    val uri = FileProvider.getUriForFile(
                        this@MainActivity,
                        "${applicationContext.packageName}.club_share_provider",
                        file
                    )
                    type = "image/png"
                    putExtra(Intent.EXTRA_STREAM, uri)
                    if (text.isNotEmpty()) putExtra(Intent.EXTRA_TEXT, text)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                } else {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_TEXT, text)
                }

                if (!activityName.isNullOrEmpty()) {
                    setClassName(packageName, activityName)
                } else {
                    setPackage(packageName)
                }
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun copyImageToClipboard(imagePath: String): Boolean {
        return try {
            val file = File(imagePath).takeIf { it.exists() } ?: return false
            val uri = FileProvider.getUriForFile(
                this,
                "${applicationContext.packageName}.club_share_provider",
                file
            )
            val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
                ?: return false
            val clip = ClipData.newUri(contentResolver, "Stride Activity Template", uri)
            clipboard.setPrimaryClip(clip)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun saveImageToGallery(imagePath: String, fileName: String): String? {
        return try {
            val source = File(imagePath).takeIf { it.exists() } ?: return null
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Images.Media.DISPLAY_NAME, fileName)
                    put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                    put(
                        MediaStore.Images.Media.RELATIVE_PATH,
                        "${Environment.DIRECTORY_PICTURES}/Stride"
                    )
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
                val uri = contentResolver.insert(
                    MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                    values
                ) ?: return null

                contentResolver.openOutputStream(uri)?.use { out ->
                    source.inputStream().use { input -> input.copyTo(out) }
                } ?: return null

                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                contentResolver.update(uri, values, null, null)
                uri.toString()
            } else {
                val dir = getExternalFilesDir(Environment.DIRECTORY_PICTURES) ?: filesDir
                if (!dir.exists()) dir.mkdirs()
                val dest = File(dir, fileName)
                source.copyTo(dest, overwrite = true)
                dest.absolutePath
            }
        } catch (_: Exception) {
            null
        }
    }
}