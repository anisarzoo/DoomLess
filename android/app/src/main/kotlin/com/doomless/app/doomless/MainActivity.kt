package com.doomless.app.doomless

import android.Manifest
import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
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
        private const val REQ_PICK_JSON = 3002
    }

    private var pendingNotificationResult: MethodChannel.Result? = null
    private var pendingPickJsonResult: MethodChannel.Result? = null
    private var engineChannel: MethodChannel? = null
    private var initialRouteExtra: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initialRouteExtra = intent?.getStringExtra(SunsetScheduler.EXTRA_INITIAL_ROUTE)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ENGINE_CHANNEL)
        engineChannel = channel
        channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "consumeInitialRoute" -> {
                        val route = initialRouteExtra
                        initialRouteExtra = null
                        result.success(route)
                    }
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
                        SunsetScheduler.notifySurfaces(this)
                        result.success(true)
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    }
                    "isDeviceCharging" -> {
                        val bm = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
                        result.success(bm.isCharging)
                    }
                    "getOemKeepAliveGuide" -> {
                        result.success(SunsetScheduler.oemKeepAliveGuide())
                    }
                    "openBatterySettings" -> {
                        openBatteryOptimizationSettings()
                        result.success(true)
                    }
                    "getLaunchableApps" -> {
                        result.success(queryLaunchableApps())
                    }
                    "shareText" -> {
                        val text = call.argument<String>("text") ?: ""
                        val subject = call.argument<String>("subject") ?: "DoomLess Export"
                        val intent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_SUBJECT, subject)
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        startActivity(Intent.createChooser(intent, subject))
                        result.success(true)
                    }
                    "pickJsonFile" -> {
                        pendingPickJsonResult?.success(null)
                        pendingPickJsonResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                            putExtra(
                                Intent.EXTRA_MIME_TYPES,
                                arrayOf("application/json", "text/plain")
                            )
                        }
                        startActivityForResult(intent, REQ_PICK_JSON)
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

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val route = intent.getStringExtra(SunsetScheduler.EXTRA_INITIAL_ROUTE)
        if (!route.isNullOrEmpty()) {
            engineChannel?.invokeMethod("openRoute", route)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_PICK_JSON) {
            val callback = pendingPickJsonResult
            pendingPickJsonResult = null
            if (resultCode != Activity.RESULT_OK) {
                callback?.success(null)
                return
            }
            val uri = data?.data
            if (uri == null) {
                callback?.success(null)
                return
            }
            try {
                val text = contentResolver.openInputStream(uri)
                    ?.bufferedReader()
                    ?.use { it.readText() }
                callback?.success(text)
            } catch (e: Exception) {
                callback?.error("READ_FAILED", e.message, null)
            }
        }
    }

    private fun openBatteryOptimizationSettings() {
        try {
            startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        } catch (_: Exception) {
            try {
                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.fromParts("package", packageName, null)
                }
                startActivity(intent)
            } catch (_: Exception) {
                Toast.makeText(
                    this,
                    "Open Settings → Apps → DoomLess → Battery → Unrestricted",
                    Toast.LENGTH_LONG
                ).show()
            }
        }
    }

    private fun queryLaunchableApps(): List<Map<String, String>> {
        val intent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val pm = packageManager
        val resolved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(intent, 0)
        }
        return resolved
            .mapNotNull { info ->
                val pkg = info.activityInfo?.packageName ?: return@mapNotNull null
                if (pkg == packageName) return@mapNotNull null
                val label = info.loadLabel(pm).toString()
                mapOf("packageName" to pkg, "label" to label)
            }
            .distinctBy { it["packageName"] }
            .sortedBy { it["label"]?.lowercase() }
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
        if (SunsetAccessibilityService.instance != null) return true
        val component = ComponentName(this, SunsetAccessibilityService::class.java)
        val expectedFull = component.flattenToString()
        val expectedShort = component.flattenToShortString()
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabledServices
            .split(':')
            .any {
                it.equals(expectedFull, ignoreCase = true) ||
                    it.equals(expectedShort, ignoreCase = true)
            }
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
