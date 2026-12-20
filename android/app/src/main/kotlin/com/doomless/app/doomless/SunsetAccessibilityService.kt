package com.doomless.app.doomless

import android.accessibilityservice.AccessibilityService
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.graphics.PixelFormat
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.widget.FrameLayout
import kotlin.math.abs

/**
 * System-level Accessibility Service applying visual warmth/dimming,
 * media volume capping, and gentle tactile scroll friction during sunset.
 */
class SunsetAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "SunsetAccessibilitySvc"
        private const val SUNSET_CHANNEL_ID = "doomless_sunset_channel"
        private const val SUNSET_NOTIFICATION_ID = 1001
        private const val SCHEDULE_TICK_MS = 15_000L
        private const val AUDIO_CAP_INTERVAL_MS = 2_000L
        private const val HEARTBEAT_INTERVAL_MS = 12_000L
        private const val HEARTBEAT_IDLE_SHUTOFF_MS = 45_000L
        private const val MAX_WARM_ALPHA = 110 // ~43% amber sunset warmth
        private const val MAX_DIM_ALPHA = 180  // ~70% dim (keeps emergency UI legible)

        @Volatile
        var instance: SunsetAccessibilityService? = null
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    private var windowManager: WindowManager? = null
    private var overlayView: FrameLayout? = null
    private var warmthView: View? = null
    private var dimmingView: View? = null
    private var sharedPrefs: SharedPreferences? = null
    private var audioManager: AudioManager? = null
    private var vibrator: Vibrator? = null

    private var currentIntensity = 0.0
    private var isPreviewOverride = false
    private var lastInteractionTimeMs: Long = System.currentTimeMillis()
    private var lastScrollHapticMs: Long = 0L
    private var lastNotificationPct: Int = -1

    private var isScheduleLoopRunning = false
    private var isAudioLoopRunning = false
    private var isHeartbeatLoopRunning = false

    private val scheduleTickRunnable = object : Runnable {
        override fun run() {
            isScheduleLoopRunning = false
            if (isPreviewOverride) return
            val prefs = sharedPrefs ?: return
            val snapshot = SunsetScheduler.computeSnapshot(prefs)
            applyIntensityOnMain(snapshot.progress, isPreview = false)
            if (snapshot.isWithinWindow) {
                isScheduleLoopRunning = true
                mainHandler.postDelayed(this, SCHEDULE_TICK_MS)
            } else {
                SunsetScheduler.scheduleAll(this@SunsetAccessibilityService)
            }
        }
    }

    private val audioCapRunnable = object : Runnable {
        override fun run() {
            isAudioLoopRunning = false
            if (currentIntensity <= 0.0) return
            val isAudioEnabled = sharedPrefs?.let {
                SunsetScheduler.readBool(it, "flutter.moduleAudio", true)
            } ?: true
            if (isAudioEnabled) {
                capMediaVolume(currentIntensity)
            }
            isAudioLoopRunning = true
            mainHandler.postDelayed(this, AUDIO_CAP_INTERVAL_MS)
        }
    }

    private val heartbeatRunnable = object : Runnable {
        override fun run() {
            isHeartbeatLoopRunning = false
            if (currentIntensity <= 0.0) return

            val isHapticEnabled = sharedPrefs?.let {
                SunsetScheduler.readBool(it, "flutter.moduleHaptic", true)
            } ?: true
            if (!isHapticEnabled) return

            val idleMs = System.currentTimeMillis() - lastInteractionTimeMs
            if (idleMs <= HEARTBEAT_IDLE_SHUTOFF_MS &&
                currentIntensity >= SunsetScheduler.HEARTBEAT_START_PROGRESS
            ) {
                triggerHeartbeat()
            }

            isHeartbeatLoopRunning = true
            mainHandler.postDelayed(this, HEARTBEAT_INTERVAL_MS)
        }
    }

    private val prefListener =
        SharedPreferences.OnSharedPreferenceChangeListener { prefs, key ->
            when {
                key == null -> return@OnSharedPreferenceChangeListener
                key.startsWith("flutter.module") -> {
                    mainHandler.post {
                        applyIntensityOnMain(currentIntensity, isPreview = isPreviewOverride)
                    }
                }
                key == "flutter.sunset_intensity" -> {
                    if (!isPreviewOverride) {
                        val intensity = prefs.getString(key, "0.0")?.toDoubleOrNull() ?: 0.0
                        if (abs(intensity - currentIntensity) >= 0.005) {
                            setSunsetIntensity(intensity, isPreview = false)
                        }
                    }
                }
                key == "flutter.bedtimeHour" ||
                    key == "flutter.bedtimeMinute" ||
                    key == "flutter.sunsetDurationMinutes" ||
                    key == "flutter.isAutoSunsetEnabled" ||
                    key == "flutter.isManualSunsetActive" ||
                    key == "flutter.manualSunsetStartTime" ||
                    key == "flutter.skippedUntilMs" -> {
                    syncFromSchedule()
                }
            }
        }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        Log.d(TAG, "Service connected")

        audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        vibrator = resolveVibrator()

        setupOverlay()

        sharedPrefs = SunsetScheduler.getPrefs(this)
        sharedPrefs?.registerOnSharedPreferenceChangeListener(prefListener)

        SunsetScheduler.scheduleAll(this)
        syncFromSchedule()
    }

    private fun resolveVibrator(): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    private fun setupOverlay() {
        if (overlayView != null) return
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        overlayView = FrameLayout(this)

        warmthView = View(this).apply {
            setBackgroundColor(Color.argb(0, 255, 140, 0))
        }
        dimmingView = View(this).apply {
            setBackgroundColor(Color.argb(0, 0, 0, 0))
        }
        overlayView?.addView(
            warmthView,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        )
        overlayView?.addView(
            dimmingView,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        )

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }

        try {
            windowManager?.addView(overlayView, params)
            Log.d(TAG, "Overlay view added")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to add overlay view", e)
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || currentIntensity <= 0.02) return
        val pkg = event.packageName?.toString() ?: ""
        if (pkg == packageName) return

        lastInteractionTimeMs = System.currentTimeMillis()

        val isInteractionEnabled = sharedPrefs?.let {
            SunsetScheduler.readBool(it, "flutter.moduleInteraction", true)
        } ?: true
        if (!isInteractionEnabled) return

        if (event.eventType == AccessibilityEvent.TYPE_VIEW_SCROLLED &&
            currentIntensity >= 0.35
        ) {
            triggerScrollResistance()
        }
    }

    private fun triggerScrollResistance() {
        val now = System.currentTimeMillis()
        if (now - lastScrollHapticMs < 160L) return
        lastScrollHapticMs = now

        try {
            val tickAmplitude = (currentIntensity * 60).toInt().coerceIn(15, 60)
            val effect = VibrationEffect.createOneShot(10L, tickAmplitude)
            vibrator?.vibrate(effect)
        } catch (e: Exception) {
            Log.d(TAG, "Scroll resistance vibration skipped: ${e.message}")
        }
    }

    private fun triggerHeartbeat() {
        try {
            val timings = longArrayOf(0, 30, 100, 30)
            val amplitudes = intArrayOf(0, 50, 0, 50)
            val effect = VibrationEffect.createWaveform(timings, amplitudes, -1)
            vibrator?.vibrate(effect)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to vibrate heartbeat", e)
        }
    }

    private fun capMediaVolume(intensity: Double) {
        val manager = audioManager ?: return
        try {
            val maxVol = manager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            val currentVol = manager.getStreamVolume(AudioManager.STREAM_MUSIC)
            val capPercentage = 1.0 - (0.6 * intensity)
            val maxAllowedVol = (maxVol * capPercentage).toInt()
            if (currentVol > maxAllowedVol) {
                manager.setStreamVolume(AudioManager.STREAM_MUSIC, maxAllowedVol, 0)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to cap volume", e)
        }
    }

    /** Applies an explicit intensity (from Flutter MethodChannel or preview mode). */
    fun setSunsetIntensity(intensity: Double, isPreview: Boolean = false) {
        val clamped = intensity.coerceIn(0.0, 1.0)
        mainHandler.post {
            applyIntensityOnMain(clamped, isPreview = isPreview)
        }
    }

    /** Recomputes sunset state from persisted bedtime schedule and starts/stops ticking. */
    fun syncFromSchedule() {
        mainHandler.post {
            if (isPreviewOverride) return@post
            val prefs = sharedPrefs ?: return@post
            val snapshot = SunsetScheduler.computeSnapshot(prefs)
            applyIntensityOnMain(snapshot.progress, isPreview = false)
            if (snapshot.isWithinWindow) {
                ensureScheduleLoop()
            } else {
                stopScheduleLoop()
            }
        }
    }

    private fun applyIntensityOnMain(targetIntensity: Double, isPreview: Boolean) {
        if (overlayView == null) setupOverlay()

        isPreviewOverride = isPreview
        currentIntensity = targetIntensity.coerceIn(0.0, 1.0)

        if (isPreview) {
            stopScheduleLoop()
        }

        val isVisualEnabled = sharedPrefs?.let {
            SunsetScheduler.readBool(it, "flutter.moduleVisual", true)
        } ?: true

        val effectiveVisual = if (isVisualEnabled) currentIntensity else 0.0
        val wAlpha = (effectiveVisual * MAX_WARM_ALPHA).toInt().coerceIn(0, MAX_WARM_ALPHA)
        val dAlpha = (effectiveVisual * MAX_DIM_ALPHA).toInt().coerceIn(0, MAX_DIM_ALPHA)

        warmthView?.setBackgroundColor(Color.argb(wAlpha, 255, 140, 0))
        dimmingView?.setBackgroundColor(Color.argb(dAlpha, 0, 0, 0))
        overlayView?.invalidate()

        if (currentIntensity > 0.0) {
            ensureAudioLoop()
            ensureHeartbeatLoop()
            showSunsetNotification(currentIntensity)
        } else {
            stopAudioLoop()
            stopHeartbeatLoop()
            hideSunsetNotification()
        }
    }

    private fun ensureScheduleLoop() {
        if (!isScheduleLoopRunning) {
            isScheduleLoopRunning = true
            mainHandler.postDelayed(scheduleTickRunnable, SCHEDULE_TICK_MS)
        }
    }

    private fun stopScheduleLoop() {
        mainHandler.removeCallbacks(scheduleTickRunnable)
        isScheduleLoopRunning = false
    }

    private fun ensureAudioLoop() {
        val isAudioEnabled = sharedPrefs?.let {
            SunsetScheduler.readBool(it, "flutter.moduleAudio", true)
        } ?: true
        if (!isAudioEnabled) {
            stopAudioLoop()
            return
        }
        if (!isAudioLoopRunning) {
            isAudioLoopRunning = true
            mainHandler.post(audioCapRunnable)
        }
    }

    private fun stopAudioLoop() {
        mainHandler.removeCallbacks(audioCapRunnable)
        isAudioLoopRunning = false
    }

    private fun ensureHeartbeatLoop() {
        val isHapticEnabled = sharedPrefs?.let {
            SunsetScheduler.readBool(it, "flutter.moduleHaptic", true)
        } ?: true
        if (!isHapticEnabled) {
            stopHeartbeatLoop()
            return
        }
        if (!isHeartbeatLoopRunning) {
            isHeartbeatLoopRunning = true
            mainHandler.postDelayed(heartbeatRunnable, HEARTBEAT_INTERVAL_MS)
        }
    }

    private fun stopHeartbeatLoop() {
        mainHandler.removeCallbacks(heartbeatRunnable)
        isHeartbeatLoopRunning = false
    }

    private fun showSunsetNotification(intensity: Double) {
        val progressPct = (intensity * 100).toInt().coerceIn(1, 100)
        if (progressPct == lastNotificationPct) return
        lastNotificationPct = progressPct

        try {
            val notificationManager =
                getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    SUNSET_CHANNEL_ID,
                    "Sunset Wind-Down",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Displays ongoing wind-down status during active sunset."
                    setShowBadge(false)
                }
                notificationManager.createNotificationChannel(channel)
            }

            val launchIntent = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                this,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(this, SUNSET_CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(this)
            }

            builder.setContentTitle("DoomLess • Wind-Down Active")
                .setContentText("Screen softening gently ($progressPct%)")
                .setSmallIcon(R.drawable.ic_stat_sunset)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setContentIntent(pendingIntent)

            notificationManager.notify(SUNSET_NOTIFICATION_ID, builder.build())
        } catch (e: Exception) {
            Log.e(TAG, "Failed to show sunset notification", e)
        }
    }

    private fun hideSunsetNotification() {
        lastNotificationPct = -1
        try {
            val notificationManager =
                getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.cancel(SUNSET_NOTIFICATION_ID)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to hide sunset notification", e)
        }
    }

    override fun onInterrupt() {
        Log.d(TAG, "Service interrupted")
    }

    override fun onDestroy() {
        super.onDestroy()
        stopScheduleLoop()
        stopAudioLoop()
        stopHeartbeatLoop()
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
        Log.d(TAG, "Service destroyed")
    }
}
