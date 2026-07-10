package com.doomless.app.doomless

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.doomless.app/sunset_engine"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "setSunsetIntensity" -> {
                    val intensity = call.argument<Double>("intensity")
                    if (intensity != null) {
                        val service = SunsetAccessibilityService.instance
                        if (service != null) {
                            service.setSunsetIntensity(intensity)
                            result.success(true)
                        } else {
                            result.error("UNAVAILABLE", "Accessibility service not running", null)
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "Intensity is required", null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.doomless.app/accessibility").setMethodCallHandler { call, result ->
            if (call.method == "openAccessibilitySettings") {
                android.widget.Toast.makeText(
                    this,
                    "Look for 'Downloaded apps' -> Tap 'DoomLess'",
                    android.widget.Toast.LENGTH_LONG
                ).show()
                val intent = android.content.Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS)
                startActivity(intent)
                result.success(true)
            } else if (call.method == "isAccessibilityEnabled") {
                val am = getSystemService(android.content.Context.ACCESSIBILITY_SERVICE) as android.view.accessibility.AccessibilityManager
                val enabledServices = android.provider.Settings.Secure.getString(
                    contentResolver,
                    android.provider.Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
                )
                val isEnabled = enabledServices?.contains(packageName) == true
                result.success(isEnabled)
            } else {
                result.notImplemented()
            }
        }
    }
}
