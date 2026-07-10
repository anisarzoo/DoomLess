package com.doomless.app.doomless

import android.accessibilityservice.AccessibilityService
import android.graphics.Color
import android.graphics.PixelFormat
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.widget.FrameLayout
import android.media.AudioManager
import android.content.Context
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.os.Vibrator
import android.os.VibrationEffect
import android.os.Build

class SunsetAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "SunsetAccessibilityService"
        var instance: SunsetAccessibilityService? = null
    }

    private var windowManager: WindowManager? = null
    private var overlayView: FrameLayout? = null
    private var warmthView: View? = null
    private var dimmingView: View? = null
    private var sharedPrefs: android.content.SharedPreferences? = null
    private var audioManager: AudioManager? = null
    private var vibrator: Vibrator? = null

    private val stutterHandler = android.os.Handler(android.os.Looper.getMainLooper())
    private var isStutterBlocking = false
    private var currentIntensity = 0.0
    private var lastInteractionTimeMs: Long = System.currentTimeMillis()

    private val heartbeatHandler = android.os.Handler(android.os.Looper.getMainLooper())

    private val stutterRunnable = object : Runnable {
        override fun run() {
            if (currentIntensity <= 0.0) {
                setOverlayBlocking(false)
                isStutterBlocking = false
                updateSystemAnimationScales(0.0)
                return
            }

            val isInteractionEnabled = sharedPrefs?.getBoolean("flutter.moduleInteraction", true) ?: true
            val isAudioEnabled = sharedPrefs?.getBoolean("flutter.moduleAudio", true) ?: true

            if (isInteractionEnabled && currentIntensity > 0.2) {
                // Ensure idle touches pass through cleanly
                if (isStutterBlocking) {
                    setOverlayBlocking(false)
                    isStutterBlocking = false
                }
                stutterHandler.postDelayed(this, 300L)
            } else {
                setOverlayBlocking(false)
                isStutterBlocking = false
                stutterHandler.postDelayed(this, 300L)
            }

            if (isAudioEnabled) {
                capMediaVolume(currentIntensity)
            }
        }
    }

    private fun updateSystemAnimationScales(intensity: Double) {
        try {
            val scale = if (intensity <= 0.0) 1.0f else (1.0f + (intensity * 2.0f).toFloat())
            android.provider.Settings.Global.putFloat(contentResolver, android.provider.Settings.Global.ANIMATOR_DURATION_SCALE, scale)
            android.provider.Settings.Global.putFloat(contentResolver, android.provider.Settings.Global.TRANSITION_ANIMATION_SCALE, scale)
            android.provider.Settings.Global.putFloat(contentResolver, android.provider.Settings.Global.WINDOW_ANIMATION_SCALE, scale)
            Log.d(TAG, "SUCCESS: System animation scales set to ${scale}x")
        } catch (e: Exception) {
            Log.e(TAG, "FAILED: Cannot set system animation scales — WRITE_SECURE_SETTINGS not granted. Error: ${e.message}")
        }
    }

    private val heartbeatRunnable = object : Runnable {
        override fun run() {
            if (currentIntensity <= 0.0) return

            val isHapticEnabled = sharedPrefs?.getBoolean("flutter.moduleHaptic", true) ?: true
            if (!isHapticEnabled) return

            // Auto-shutoff: if no touch/scroll events for 45 seconds (phone put down), pause haptics
            val idleMs = System.currentTimeMillis() - lastInteractionTimeMs
            if (idleMs > 45_000L) {
                heartbeatHandler.postDelayed(this, 5000L)
                return
            }

            // Start heartbeat only when intensity >= 50%
            if (currentIntensity < 0.5) {
                heartbeatHandler.postDelayed(this, 5000L)
                return
            }
            
            // Soothing heartbeat rhythm: gentle double pulse every 12 seconds instead of continuous 1s buzzing
            triggerHeartbeat()
            heartbeatHandler.postDelayed(this, 12000L)
        }
    }

    private fun triggerHeartbeat() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val timings = longArrayOf(0, 30, 100, 30)
                val amplitudes = intArrayOf(0, 50, 0, 50)
                val effect = VibrationEffect.createWaveform(timings, amplitudes, -1)
                vibrator?.vibrate(effect)
            } else {
                @Suppress("DEPRECATION")
                vibrator?.vibrate(longArrayOf(0, 30, 100, 30), -1)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to vibrate", e)
        }
    }

    private fun capMediaVolume(intensity: Double) {
        if (audioManager == null) return
        try {
            val maxVol = audioManager!!.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            val currentVol = audioManager!!.getStreamVolume(AudioManager.STREAM_MUSIC)
            
            // Volume cap: 100% -> 40% (linear)
            // cap = 1.0 - (0.6 * intensity)
            val capPercentage = 1.0 - (0.6 * intensity)
            val maxAllowedVol = (maxVol * capPercentage).toInt()
            
            if (currentVol > maxAllowedVol) {
                audioManager!!.setStreamVolume(AudioManager.STREAM_MUSIC, maxAllowedVol, 0)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to cap volume", e)
        }
    }

    private fun setOverlayBlocking(isBlocking: Boolean) {
        overlayView?.let { view ->
            val params = view.layoutParams as WindowManager.LayoutParams
            val wasBlocking = (params.flags and WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE) == 0
            if (isBlocking == wasBlocking) return

            if (isBlocking) {
                // Remove FLAG_NOT_TOUCHABLE so overlay consumes touches
                params.flags = params.flags and WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE.inv()
            } else {
                // Add FLAG_NOT_TOUCHABLE so touches pass through to system
                params.flags = params.flags or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
            }
            try {
                windowManager?.updateViewLayout(view, params)
            } catch (e: Exception) {
                Log.e(TAG, "Failed to update layout params", e)
            }
        }
    }

    private val prefListener = android.content.SharedPreferences.OnSharedPreferenceChangeListener { prefs, key ->
        if (key == "flutter.sunset_intensity" || key?.startsWith("flutter.module") == true) {
            val intensityStr = prefs.getString("flutter.sunset_intensity", "0.0") ?: "0.0"
            setSunsetIntensity(intensityStr.toDoubleOrNull() ?: 0.0)
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        Log.d(TAG, "Service connected")
        
        audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        
        setupOverlay()

        sharedPrefs = getSharedPreferences("FlutterSharedPreferences", android.content.Context.MODE_PRIVATE)
        sharedPrefs?.registerOnSharedPreferenceChangeListener(prefListener)
        
        val initialStr = sharedPrefs?.getString("flutter.sunset_intensity", "0.0") ?: "0.0"
        setSunsetIntensity(initialStr.toDoubleOrNull() ?: 0.0)
    }

    private fun setupOverlay() {
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        overlayView = FrameLayout(this)
        
        warmthView = View(this).apply {
            setBackgroundColor(Color.argb(0, 255, 140, 0))
        }
        dimmingView = View(this).apply {
            setBackgroundColor(Color.argb(0, 0, 0, 0))
        }
        overlayView?.addView(warmthView, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
        overlayView?.addView(dimmingView, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))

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
        if (event == null || currentIntensity <= 0.02) return
        val isInteractionEnabled = sharedPrefs?.getBoolean("flutter.moduleInteraction", true) ?: true
        if (!isInteractionEnabled) return
        
        // Skip events from our own app to keep DoomLess responsive
        val pkg = event.packageName?.toString() ?: ""
        if (pkg == "com.doomless.app.doomless") return

        lastInteractionTimeMs = System.currentTimeMillis()

        when (event.eventType) {
            AccessibilityEvent.TYPE_VIEW_SCROLLED -> {
                // Heavy scroll viscosity: makes doom-scrolling feel like wading through molasses
                if (!isStutterBlocking) {
                    isStutterBlocking = true
                    setOverlayBlocking(true)
                    val viscousDelay = (200L + (currentIntensity * 400L).toLong()).coerceIn(200L, 600L)
                    Log.d(TAG, "Scroll viscosity: blocking for ${viscousDelay}ms")
                    stutterHandler.postDelayed({
                        setOverlayBlocking(false)
                        isStutterBlocking = false
                    }, viscousDelay)
                }
            }
            AccessibilityEvent.TYPE_VIEW_CLICKED -> {
                // Touch lag: every tap in other apps feels slightly delayed/heavy
                if (!isStutterBlocking) {
                    isStutterBlocking = true
                    setOverlayBlocking(true)
                    val tapDelay = (50L + (currentIntensity * 150L).toLong()).coerceIn(50L, 200L)
                    Log.d(TAG, "Tap lag: blocking for ${tapDelay}ms")
                    stutterHandler.postDelayed({
                        setOverlayBlocking(false)
                        isStutterBlocking = false
                    }, tapDelay)
                }
            }
            AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED -> {
                // Transition pause: simulates slow app opening/closing without WRITE_SECURE_SETTINGS
                if (!isStutterBlocking) {
                    isStutterBlocking = true
                    setOverlayBlocking(true)
                    val transitionDelay = (100L + (currentIntensity * 300L).toLong()).coerceIn(100L, 400L)
                    Log.d(TAG, "Transition pause: blocking for ${transitionDelay}ms on window: $pkg")
                    stutterHandler.postDelayed({
                        setOverlayBlocking(false)
                        isStutterBlocking = false
                    }, transitionDelay)
                }
            }
        }
    }

    override fun onInterrupt() {
        Log.d(TAG, "Service interrupted")
    }

    override fun onDestroy() {
        super.onDestroy()
        hideSunsetNotification()
        sharedPrefs?.unregisterOnSharedPreferenceChangeListener(prefListener)
        if (overlayView != null) {
            try {
                windowManager?.removeView(overlayView)
            } catch (e: Exception) {
                Log.e(TAG, "Failed to remove overlay view", e)
            }
            overlayView = null
            warmthView = null
            dimmingView = null
        }
        instance = null
        stutterHandler.removeCallbacks(stutterRunnable)
        heartbeatHandler.removeCallbacks(heartbeatRunnable)
        Log.d(TAG, "Service destroyed")
    }

    private var currentAnimator: android.animation.ValueAnimator? = null

    fun setSunsetIntensity(intensity: Double) {
        Log.d(TAG, "Sunset intensity target updated to $intensity")
        
        val startIntensity = currentIntensity
        val targetIntensity = intensity

        if (targetIntensity > 0.0) {
            stutterHandler.removeCallbacks(stutterRunnable)
            stutterHandler.post(stutterRunnable)
            
            heartbeatHandler.removeCallbacks(heartbeatRunnable)
            heartbeatHandler.post(heartbeatRunnable)
            showSunsetNotification(targetIntensity)
        } else {
            hideSunsetNotification()
        }

        android.os.Handler(android.os.Looper.getMainLooper()).post {
            if (overlayView == null) {
                setupOverlay()
            }

            currentAnimator?.cancel()
            currentIntensity = targetIntensity
            updateSystemAnimationScales(targetIntensity)

            // Apply strong visible warmth and dimming
            val maxWarmAlpha = 135 // Rich warm amber sunset glow
            val maxDimAlpha = 225  // Deep soothing twilight dim
            val wAlpha = (targetIntensity * maxWarmAlpha).toInt().coerceIn(0, maxWarmAlpha)
            val dAlpha = (targetIntensity * maxDimAlpha).toInt().coerceIn(0, maxDimAlpha)

            warmthView?.setBackgroundColor(Color.argb(wAlpha, 255, 140, 0))
            dimmingView?.setBackgroundColor(Color.argb(dAlpha, 0, 0, 0))
            overlayView?.invalidate()

            Log.d(TAG, "Applied visual sunset: warmAlpha=$wAlpha, dimAlpha=$dAlpha")

            if (targetIntensity <= 0.0) {
                setOverlayBlocking(false)
                stutterHandler.removeCallbacks(stutterRunnable)
                heartbeatHandler.removeCallbacks(heartbeatRunnable)
                hideSunsetNotification()
            }
        }
    }

    private fun showSunsetNotification(intensity: Double) {
        try {
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channelId = "doomless_sunset_channel"
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    channelId,
                    "Sunset Wind-Down",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Displays ongoing wind-down status during sunset"
                    setShowBadge(false)
                }
                notificationManager.createNotificationChannel(channel)
            }

            val launchIntent = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntentFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val pendingIntent = PendingIntent.getActivity(this, 0, launchIntent, pendingIntentFlags)

            val progressPct = (intensity * 100).toInt().coerceIn(1, 100)
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(this, channelId)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(this)
            }

            builder.setContentTitle("DoomLess • Sunset Active")
                .setContentText("Screen wind-down in progress ($progressPct%) • Tap to open")
                .setSmallIcon(android.R.drawable.ic_lock_idle_low_battery)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setContentIntent(pendingIntent)

            notificationManager.notify(1001, builder.build())
        } catch (e: Exception) {
            Log.e(TAG, "Failed to show sunset notification", e)
        }
    }

    private fun hideSunsetNotification() {
        try {
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.cancel(1001)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to hide sunset notification", e)
        }
    }
}
