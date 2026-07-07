package com.doomless.app.doomless

import android.accessibilityservice.AccessibilityService
import android.graphics.Color
import android.graphics.PixelFormat
import android.util.Log
import android.view.Gravity
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.widget.FrameLayout

class SunsetAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "SunsetAccessibilityService"
        var instance: SunsetAccessibilityService? = null
    }

    private var windowManager: WindowManager? = null
    private var overlayView: FrameLayout? = null
    private var sharedPrefs: android.content.SharedPreferences? = null

    private val prefListener = android.content.SharedPreferences.OnSharedPreferenceChangeListener { prefs, key ->
        if (key == "flutter.sunset_intensity") {
            val intensityStr = prefs.getString(key, "0.0") ?: "0.0"
            setSunsetIntensity(intensityStr.toDoubleOrNull() ?: 0.0)
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        Log.d(TAG, "Service connected")
        
        setupOverlay()

        sharedPrefs = getSharedPreferences("FlutterSharedPreferences", android.content.Context.MODE_PRIVATE)
        sharedPrefs?.registerOnSharedPreferenceChangeListener(prefListener)
        
        val initialStr = sharedPrefs?.getString("flutter.sunset_intensity", "0.0") ?: "0.0"
        setSunsetIntensity(initialStr.toDoubleOrNull() ?: 0.0)
    }

    private fun setupOverlay() {
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        overlayView = FrameLayout(this)
        
        // Initial color is completely transparent
        overlayView?.setBackgroundColor(Color.argb(0, 15, 15, 20))

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
            WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT
        )
        params.gravity = Gravity.TOP or Gravity.START
        
        // Ensure the overlay draws into the notch/cutout area (status bar)
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.P) {
            params.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }

        try {
            windowManager?.addView(overlayView, params)
            Log.d(TAG, "Overlay view added successfully")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to add overlay view", e)
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        
        when (event.eventType) {
            AccessibilityEvent.TYPE_VIEW_SCROLLED -> {
                // Future scroll interception logic
            }
        }
    }

    override fun onInterrupt() {
        Log.d(TAG, "Service interrupted")
    }

    override fun onDestroy() {
        super.onDestroy()
        sharedPrefs?.unregisterOnSharedPreferenceChangeListener(prefListener)
        if (overlayView != null) {
            try {
                windowManager?.removeView(overlayView)
            } catch (e: Exception) {
                Log.e(TAG, "Failed to remove overlay view", e)
            }
            overlayView = null
        }
        instance = null
        Log.d(TAG, "Service destroyed")
    }

    fun setSunsetIntensity(intensity: Double) {
        Log.d(TAG, "Sunset intensity updated to \$intensity")
        
        // Calculate alpha based on intensity (0.0 to 1.0)
        // Max alpha is 200 (out of 255) to ensure screen is still slightly visible at 100%
        val maxAlpha = 200
        val alpha = (intensity * maxAlpha).toInt().coerceIn(0, maxAlpha)
        
        // Use a warm, deep charcoal / amber tint
        val color = Color.argb(alpha, 25, 15, 5)
        
        // Need to run on UI thread if this is called from another thread
        overlayView?.post {
            overlayView?.setBackgroundColor(color)
        }
    }
}
