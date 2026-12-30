package com.example.employeer_app

import android.Manifest
import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Base64
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : FlutterActivity() {
    private val channelName = "com.example.employeer_app/updater"
    private val ringtoneChannelName = "com.example.employeer_app/ringtone"
    private lateinit var methodChannel: MethodChannel
    private var activeRingtone: Ringtone? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingImageResult: MethodChannel.Result? = null
    private val pickImageRequestCode = 2048

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ringtoneChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startDefaultRingtone" -> {
                        try {
                            activeRingtone?.stop()
                            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
                                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                            val rt = RingtoneManager.getRingtone(applicationContext, uri)
                            if (rt != null) {
                                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                    rt.isLooping = true
                                }
                                rt.play()
                                activeRingtone = rt
                                result.success(true)
                            } else {
                                result.success(false)
                            }
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }

                    "stopDefaultRingtone" -> {
                        try {
                            activeRingtone?.stop()
                            activeRingtone = null
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getAppVersionInfo" -> {
                    try {
                        val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            packageManager.getPackageInfo(
                                packageName,
                                PackageManager.PackageInfoFlags.of(0)
                            )
                        } else {
                            @Suppress("DEPRECATION")
                            packageManager.getPackageInfo(packageName, 0)
                        }
                        val buildCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            pkgInfo.longVersionCode
                        } else {
                            @Suppress("DEPRECATION")
                            pkgInfo.versionCode.toLong()
                        }
                        result.success(
                            mapOf(
                                "version" to (pkgInfo.versionName ?: "1.0.0"),
                                "build" to buildCode.toInt()
                            )
                        )
                    } catch (e: Exception) {
                        result.error("VERSION_ERROR", e.message, null)
                    }
                }

                "compressImageBytes" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    if (bytes == null || bytes.isEmpty()) {
                        result.error("EMPTY_BYTES", "Image bytes are empty", null)
                        return@setMethodCallHandler
                    }
                    Thread {
                        try {
                            val decoded = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                            if (decoded == null) {
                                mainHandler.post {
                                    result.error("DECODE_FAILED", "Could not decode image", null)
                                }
                                return@Thread
                            }
                            val target = Bitmap.createScaledBitmap(decoded, 240, 240, true)
                            val baos = ByteArrayOutputStream()
                            target.compress(Bitmap.CompressFormat.JPEG, 78, baos)
                            if (target != decoded) decoded.recycle()
                            decoded.recycle()
                            val b64 = Base64.encodeToString(baos.toByteArray(), Base64.NO_WRAP)
                            mainHandler.post { result.success(b64) }
                        } catch (e: Exception) {
                            mainHandler.post { result.error("COMPRESS_FAILED", e.message, null) }
                        }
                    }.start()
                }

                "pickProfileImage" -> {
                    if (pendingImageResult != null) {
                        pendingImageResult?.success(null)
                        pendingImageResult = null
                    }
                    pendingImageResult = result
                    try {
                        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                            type = "image/*"
                            addCategory(Intent.CATEGORY_OPENABLE)
                        }
                        @Suppress("DEPRECATION")
                        startActivityForResult(
                            Intent.createChooser(intent, "Select Profile Photo"),
                            pickImageRequestCode
                        )
                    } catch (e: Exception) {
                        pendingImageResult = null
                        result.error("PICK_FAILED", e.message, null)
                    }
                }

                "showUpdateNotification" -> {
                    val title = call.argument<String>("title") ?: "New Update Available"
                    val body = call.argument<String>("body") ?: "Tap to update the app."
                    showLocalUpdateNotification(title, body)
                    result.success(true)
                }

                "startUpdate" -> {
                    val url = call.argument<String>("url")?.trim() ?: ""
                    if (url.isEmpty()) {
                        result.error("EMPTY_URL", "Update URL is empty.", null)
                        return@setMethodCallHandler
                    }
                    handleUpdateUrl(url, result)
                }

                "openExternalUrl" -> {
                    val url = call.argument<String>("url")?.trim() ?: ""
                    if (url.isEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun showLocalUpdateNotification(title: String, body: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) {
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    1009
                )
                return
            }
        }

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channelId = "app_updates_channel"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                "App Updates",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notifications when a new app version is available"
            }
            manager.createNotificationChannel(channel)
        }

        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val pendingIntent = PendingIntent.getActivity(this, 101, launchIntent, pendingFlags)

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            android.app.Notification.Builder(this, channelId)
        } else {
            @Suppress("DEPRECATION")
            android.app.Notification.Builder(this)
        }

        val notification = builder
            .setSmallIcon(android.R.drawable.stat_sys_download_done)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .build()

        manager.notify(202601, notification)
    }

    private fun isDirectApkUrl(url: String): Boolean {
        val lower = url.lowercase()
        return lower.endsWith(".apk") ||
            lower.contains(".apk?") ||
            (lower.contains("firebasestorage.googleapis.com") && lower.contains("apk")) ||
            (lower.contains("releases/download") && lower.contains(".apk"))
    }

    private fun handleUpdateUrl(url: String, result: MethodChannel.Result) {
        if (!isDirectApkUrl(url)) {
            try {
                val browserIntent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(browserIntent)
                result.success("browser")
            } catch (e: Exception) {
                result.error("OPEN_FAILED", e.message, null)
            }
            return
        }

        Thread {
            try {
                val targetDir = externalCacheDir ?: cacheDir
                val outFile = File(targetDir, "employeer_app_update.apk")
                if (outFile.exists()) outFile.delete()

                var connection = URL(url).openConnection() as HttpURLConnection
                connection.instanceFollowRedirects = true
                connection.connectTimeout = 20000
                connection.readTimeout = 30000
                connection.connect()

                var code = connection.responseCode
                var redirectCount = 0
                while ((code == HttpURLConnection.HTTP_MOVED_TEMP ||
                        code == HttpURLConnection.HTTP_MOVED_PERM ||
                        code == 307 ||
                        code == 308) && redirectCount < 5
                ) {
                    val nextUrl = connection.getHeaderField("Location") ?: break
                    connection.disconnect()
                    connection = URL(nextUrl).openConnection() as HttpURLConnection
                    connection.instanceFollowRedirects = true
                    connection.connectTimeout = 20000
                    connection.readTimeout = 30000
                    connection.connect()
                    code = connection.responseCode
                    redirectCount++
                }

                if (code !in 200..299) {
                    connection.disconnect()
                    mainHandler.post {
                        result.error("HTTP_$code", "Download failed with HTTP $code", null)
                    }
                    return@Thread
                }

                val contentLength = connection.contentLengthLong
                BufferedInputStream(connection.inputStream).use { input ->
                    FileOutputStream(outFile).use { output ->
                        val buffer = ByteArray(16 * 1024)
                        var downloaded = 0L
                        var lastProgress = -1
                        while (true) {
                            val read = input.read(buffer)
                            if (read == -1) break
                            output.write(buffer, 0, read)
                            downloaded += read
                            if (contentLength > 0) {
                                val pct = ((downloaded * 100) / contentLength).toInt().coerceIn(0, 100)
                                if (pct != lastProgress) {
                                    lastProgress = pct
                                    mainHandler.post {
                                        methodChannel.invokeMethod("onDownloadProgress", pct / 100.0)
                                    }
                                }
                            }
                        }
                        output.flush()
                    }
                }
                connection.disconnect()

                mainHandler.post {
                    try {
                        val apkUri = FileProvider.getUriForFile(
                            this,
                            "$packageName.fileprovider",
                            outFile
                        )
                        val installIntent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(apkUri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        startActivity(installIntent)
                        result.success("apk_installer")
                    } catch (e: Exception) {
                        result.error("INSTALL_FAILED", e.message, null)
                    }
                }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error("DOWNLOAD_FAILED", e.message, null)
                }
            }
        }.start()
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pickImageRequestCode) return
        val callback = pendingImageResult
        pendingImageResult = null
        if (callback == null) return

        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            callback.success(null)
            return
        }

        val uri = data.data!!
        Thread {
            try {
                val base64 = decodeAndResizeToBase64(uri, maxSize = 800)
                mainHandler.post { callback.success(base64) }
            } catch (e: Exception) {
                mainHandler.post { callback.error("IMAGE_DECODE_FAILED", e.message, null) }
            }
        }.start()
    }

    private fun decodeAndResizeToBase64(uri: Uri, maxSize: Int): String? {
        val boundsOpts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        contentResolver.openInputStream(uri)?.use {
            BitmapFactory.decodeStream(it, null, boundsOpts)
        }
        if (boundsOpts.outWidth <= 0 || boundsOpts.outHeight <= 0) return null

        var sampleSize = 1
        while (boundsOpts.outWidth / sampleSize > maxSize * 2 ||
            boundsOpts.outHeight / sampleSize > maxSize * 2
        ) {
            sampleSize *= 2
        }

        val decodeOpts = BitmapFactory.Options().apply { inSampleSize = sampleSize }
        val decoded = contentResolver.openInputStream(uri)?.use {
            BitmapFactory.decodeStream(it, null, decodeOpts)
        } ?: return null

        val ratio = minOf(
            maxSize.toFloat() / decoded.width,
            maxSize.toFloat() / decoded.height,
            1.0f
        )
        val targetW = (decoded.width * ratio).toInt().coerceAtLeast(1)
        val targetH = (decoded.height * ratio).toInt().coerceAtLeast(1)
        val scaled = if (ratio < 1.0f) {
            Bitmap.createScaledBitmap(decoded, targetW, targetH, true)
        } else {
            decoded
        }

        val baos = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.JPEG, 78, baos)
        if (scaled != decoded) decoded.recycle()
        scaled.recycle()
        return Base64.encodeToString(baos.toByteArray(), Base64.NO_WRAP)
    }
}
