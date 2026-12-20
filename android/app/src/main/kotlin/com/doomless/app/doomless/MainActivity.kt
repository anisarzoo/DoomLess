package com.doomless.app.doomless

import android.Manifest
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import android.widget.Toast
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val ENGINE_CHANNEL = "com.doomless.app/sunset_engine"
        private const val ACCESSIBILITY_CHANNEL = "com.doomless.app/accessibility"
        private const val REQ_POST_NOTIFICATIONS = 3001
    }

    private var pendingNotificationResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ENGINE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setSunsetIntensity" -> {
                        val intensity = call.argument<Double>("intensity")
                        val isPreview = call.argument<Boolean>("isPreview") ?: false
                        if (intensity != null) {
                            val service = SunsetAccessibilityService.instance
                            if (service != null) {
                                service.setSunsetIntensity(intensity, isPreview = isPreview)
                                result.success(true)
                            } else {
                                result.error("UNAVAILABLE", "Accessibility service not running", null)
                            }
                        } else {
                            result.error("INVALID_ARGUMENT", "Intensity is required", null)
                        }
                    }
                    "syncSchedule" -> {
                        SunsetScheduler.scheduleAll(this)
                        SunsetAccessibilityService.instance?.syncFromSchedule()
                        result.success(true)
                    }
                    "cancelAlarms" -> {
                        SunsetScheduler.cancelAll(this)
                        SunsetAccessibilityService.instance?.setSunsetIntensity(0.0, isPreview = false)
                        result.success(true)
                    }
                    "isNotificationPermissionGranted" -> {
                        result.success(isNotificationsGranted())
                    }
                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                            isNotificationsGranted()
                        ) {
                            result.success(true)
                        } else {
                            pendingNotificationResult?.success(false)
                            pendingNotificationResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQ_POST_NOTIFICATIONS
                            )
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ACCESSIBILITY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openAccessibilitySettings" -> {
                        Toast.makeText(
                            this,
                            "Find 'DoomLess' in Accessibility settings and switch it on",
                            Toast.LENGTH_LONG
                        ).show()
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(true)
                    }
                    "isAccessibilityEnabled" -> {
                        result.success(isDoomLessAccessibilityEnabled())
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun isNotificationsGranted(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun isDoomLessAccessibilityEnabled(): Boolean {
        val expectedComponent = ComponentName(this, SunsetAccessibilityService::class.java)
            .flattenToString()
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabledServices
            .split(':')
            .any { it.equals(expectedComponent, ignoreCase = true) }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotificationResult?.success(granted)
            pendingNotificationResult = null
        }
    }
}
