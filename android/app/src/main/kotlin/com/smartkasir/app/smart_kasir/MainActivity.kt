package com.smartkasir.app.smart_kasir

import android.content.ContentValues
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val deviceChannel = "com.smartkasir.app/device_info"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, deviceChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getDeviceInfo" -> {
                        val androidId = Settings.Secure.getString(
                            contentResolver,
                            Settings.Secure.ANDROID_ID
                        ) ?: ""

                        val manufacturer = (Build.MANUFACTURER ?: "").trim()
                        val model = (Build.MODEL ?: "").trim()
                        val rawName = when {
                            model.isEmpty() -> manufacturer.ifEmpty { "Android Device" }
                            manufacturer.isEmpty() -> model
                            model.startsWith(manufacturer, ignoreCase = true) -> model
                            else -> "$manufacturer $model"
                        }
                        val formattedName = rawName.replaceFirstChar {
                            if (it.isLowerCase()) it.titlecase() else it.toString()
                        }
                        val release = (Build.VERSION.RELEASE ?: "").trim()
                        val deviceName = if (release.isNotEmpty()) {
                            "$formattedName (Android $release)"
                        } else {
                            formattedName
                        }.take(95)

                        result.success(
                            mapOf(
                                "androidId" to androidId,
                                "deviceName" to deviceName
                            )
                        )
                    }

                    "getAppVersion" -> {
                        try {
                            val pkgInfo = packageManager.getPackageInfo(packageName, 0)
                            val versionName = pkgInfo.versionName ?: "1.0.0"
                            val buildNumber = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                pkgInfo.longVersionCode.toInt()
                            } else {
                                @Suppress("DEPRECATION")
                                pkgInfo.versionCode
                            }
                            result.success(
                                mapOf(
                                    "versionName" to versionName,
                                    "buildNumber" to buildNumber
                                )
                            )
                        } catch (e: Exception) {
                            result.success(
                                mapOf(
                                    "versionName" to "1.0.0",
                                    "buildNumber" to 1
                                )
                            )
                        }
                    }

                    "saveQrisToGallery" -> {
                        try {
                            val rawBytes = call.argument<ByteArray>("bytes")
                            if (rawBytes == null || rawBytes.isEmpty()) {
                                result.error("INVALID_ARGS", "Data gambar QRIS kosong.", null)
                                return@setMethodCallHandler
                            }

                            val fileName = (call.argument<String>("fileName") ?: "QRIS_SmartKasir.png")
                                .replace(Regex("[^a-zA-Z0-9._-]"), "_")
                            val title = (call.argument<String>("title") ?: "Smart Kasir").trim()
                                .ifEmpty { "Smart Kasir" }
                            val amount = (call.argument<String>("amount") ?: "").trim()
                            val subtitle = (call.argument<String>("subtitle") ?: "").trim()

                            val finalBytes = composeBrandedQrisPng(rawBytes, title, amount, subtitle)
                            val savedLocation = savePngToGallery(finalBytes, fileName)
                            result.success(savedLocation)
                        } catch (e: Exception) {
                            result.error("SAVE_FAILED", e.message ?: "Gagal menyimpan QRIS ke Galeri.", null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun composeBrandedQrisPng(
        rawBytes: ByteArray,
        title: String,
        amount: String,
        subtitle: String
    ): ByteArray {
        val qrBitmap = BitmapFactory.decodeByteArray(rawBytes, 0, rawBytes.size) ?: return rawBytes

        val cardW = 900
        val cardH = 1180
        val out = Bitmap.createBitmap(cardW, cardH, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)

        // Latar belakang putih bersih
        canvas.drawColor(Color.WHITE)

        // Header biru khas Smart Kasir
        val headerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#0284C7")
            style = Paint.Style.FILL
        }
        canvas.drawRect(0f, 0f, cardW.toFloat(), 175f, headerPaint)

        // Badge "QRIS" + Nama Smart Kasir
        val badgePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#E0F2FE")
            textSize = 30f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textAlign = Paint.Align.CENTER
        }
        canvas.drawText("PEMBAYARAN QRIS", cardW / 2f, 64f, badgePaint)

        val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textSize = 52f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textAlign = Paint.Align.CENTER
        }
        canvas.drawText(title, cardW / 2f, 134f, titlePaint)

        // Subjudul (Paket / Order ID)
        if (subtitle.isNotEmpty()) {
            val subPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#475569")
                textSize = 28f
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
                textAlign = Paint.Align.CENTER
            }
            canvas.drawText(subtitle, cardW / 2f, 232f, subPaint)
        }

        // Kotak bingkai QRIS
        val qrBoxSize = 620
        val qrLeft = (cardW - qrBoxSize) / 2
        val qrTop = 265
        val frameRect = RectF(
            (qrLeft - 24).toFloat(),
            (qrTop - 24).toFloat(),
            (qrLeft + qrBoxSize + 24).toFloat(),
            (qrTop + qrBoxSize + 24).toFloat()
        )
        val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#CBD5E1")
            style = Paint.Style.STROKE
            strokeWidth = 3f
        }
        canvas.drawRoundRect(frameRect, 28f, 28f, borderPaint)

        // Gambar QRIS tajam (tanpa blur)
        val qrPaint = Paint().apply {
            isFilterBitmap = false
            isAntiAlias = false
        }
        val destRect = Rect(qrLeft, qrTop, qrLeft + qrBoxSize, qrTop + qrBoxSize)
        canvas.drawBitmap(qrBitmap, null, destRect, qrPaint)

        // Kotak Nominal
        if (amount.isNotEmpty()) {
            val pillRect = RectF(110f, 945f, (cardW - 110).toFloat(), 1065f)
            val pillBg = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#E0F2FE")
                style = Paint.Style.FILL
            }
            val pillBorder = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#38BDF8")
                style = Paint.Style.STROKE
                strokeWidth = 2.5f
            }
            canvas.drawRoundRect(pillRect, 24f, 24f, pillBg)
            canvas.drawRoundRect(pillRect, 24f, 24f, pillBorder)

            val labelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#0369A1")
                textSize = 24f
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
                textAlign = Paint.Align.CENTER
            }
            canvas.drawText("TOTAL BAYAR (HARUS PERSIS)", cardW / 2f, 985f, labelPaint)

            val amountPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#0F172A")
                textSize = 48f
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
                textAlign = Paint.Align.CENTER
            }
            canvas.drawText(amount, cardW / 2f, 1042f, amountPaint)
        }

        // Keterangan bawah
        val footerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#64748B")
            textSize = 24f
            textAlign = Paint.Align.CENTER
        }
        canvas.drawText(
            "Scan dari Galeri melalui aplikasi m-banking atau e-wallet Anda",
            cardW / 2f,
            1128f,
            footerPaint
        )

        val baos = ByteArrayOutputStream()
        out.compress(Bitmap.CompressFormat.PNG, 100, baos)
        qrBitmap.recycle()
        out.recycle()
        return baos.toByteArray()
    }

    private fun savePngToGallery(bytes: ByteArray, fileName: String): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, fileName)
                put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/SmartKasir")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val resolver = contentResolver
            val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                ?: throw RuntimeException("Gagal membuat file di Galeri.")

            resolver.openOutputStream(uri)?.use { stream ->
                stream.write(bytes)
                stream.flush()
            } ?: throw RuntimeException("Gagal menulis data gambar ke Galeri.")

            values.clear()
            values.put(MediaStore.Images.Media.IS_PENDING, 0)
            resolver.update(uri, values, null, null)

            return "Galeri → Pictures/SmartKasir/$fileName"
        } else {
            @Suppress("DEPRECATION")
            val dir = File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES),
                "SmartKasir"
            )
            if (!dir.exists()) {
                dir.mkdirs()
            }
            val file = File(dir, fileName)
            FileOutputStream(file).use { stream ->
                stream.write(bytes)
                stream.flush()
            }
            MediaScannerConnection.scanFile(this, arrayOf(file.absolutePath), arrayOf("image/png"), null)
            return "Galeri → Pictures/SmartKasir/$fileName"
        }
    }
}
