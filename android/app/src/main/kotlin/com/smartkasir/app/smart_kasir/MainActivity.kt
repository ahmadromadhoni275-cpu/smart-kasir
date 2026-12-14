package com.smartkasir.app.smart_kasir

import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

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

                    else -> result.notImplemented()
                }
            }
    }
}
