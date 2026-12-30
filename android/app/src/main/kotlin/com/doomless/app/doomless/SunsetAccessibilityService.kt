package com.doomless.app.doomless

import android.accessibilityservice.AccessibilityService
import android.animation.ValueAnimator
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.animation.AccelerateDecelerateInterpolator
import android.widget.FrameLayout
import android.widget.TextView
import kotlin.math.abs

/**
 * System-level Accessibility Service applying smoothly animated warmth tones,
 * customizable max dim floors, per-app exemptions & "soften earlier" profiles,
 * a dismissible 2-second breathing cue, volume capping, and gentle haptics.
 *
 * Strictly never reads screen content, nodes, or keystrokes.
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
        private const val OVERLAY_FADE_MS = 650L
        private const val SOFTEN_EARLIER_BOOST = 0.25
        private const val BREATH_CUE_COOLDOWN_MS = 120_000L

        @Volatile
        var instance: SunsetAccessibilityService? = null
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    private var windowManager: WindowManager? = null
    private var overlayView: FrameLayout? = null
    private var warmthView: View? = null
    private var dimmingView: View? = null
    private var breathBanner: TextView? = null
    private var sharedPrefs: SharedPreferences? = null
    private var audioManager: AudioManager? = null
    private var vibrator: Vibrator? = null

    private var currentIntensity = 0.0
    private var currentWarmAlpha = 0
    private var currentDimAlpha = 0
    private var lastWarmRgb = SunsetScheduler.WarmthRgb(255, 140, 0, 115)
    private var overlayAnimator: ValueAnimator? = null
    private var isPreviewOverride = false
    private var isForegroundAppExempt = false
    private var isForegroundAppSoftenEarlier = false
    private var lastInteractionTimeMs: Long = System.currentTimeMillis()
    private var lastScrollHapticMs: Long = 0L
    private var lastNotificationPct: Int = -1
    private val lastBreathCueByPkg = mutableMapOf<String, Long>()

    private var isScheduleLoopRunning = false
    private var isAudioLoopRunning = false
    private var isHeartbeatLoopRunning = false
    private var isScreenInteractive = true
    private var isScreenReceiverRegistered = false

    private val screenStateReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    isScreenInteractive = false
                    stopScheduleLoop()
                    stopAudioLoop()
                    stopHeartbeatLoop()
                }
                Intent.ACTION_SCREEN_ON,
                Intent.ACTION_USER_PRESENT -> {
                    isScreenInteractive = true
                    syncFromSchedule()
                }
            }
        }
    }

    private val hideBreathBannerRunnable = Runnable {
        breathBanner?.animate()?.alpha(0f)?.setDuration(350L)?.withEndAction {
            breathBanner?.visibility = View.GONE
        }?.start()
    }

    private val scheduleTickRunnable = object : Runnable {
        override fun run() {
            isScheduleLoopRunning = false
            if (isPreviewOverride) return
            val prefs = sharedPrefs ?: return
            val snapshot = SunsetScheduler.computeSnapshot(prefs)
            applyIntensityOnMain(snapshot.progress, isPreview = false)
            SunsetScheduler.notifySurfaces(this@SunsetAccessibilityService)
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
            if (isAudioEnabled && !isForegroundAppExempt) {
                capMediaVolume(effectiveIntensity())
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
            if (!isForegroundAppExempt &&
                idleMs <= HEARTBEAT_IDLE_SHUTOFF_MS &&
                effectiveIntensity() >= SunsetScheduler.HEARTBEAT_START_PROGRESS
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
                key.startsWith("flutter.module") ||
                    key == "flutter.exemptPackagesCsv" ||
                    key == "flutter.softenEarlierPackagesCsv" ||
                    key == "flutter.warmthTone" ||
                    key == "flutter.maxDimPercentInt" -> {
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
                    key == "flutter.weekendBedtimeHour" ||
                    key == "flutter.weekendBedtimeMinute" ||
                    key == "flutter.isWeekendScheduleEnabled" ||
                    key == "flutter.curvePreset" ||
                    key == "flutter.sunsetDurationMinutes" ||
                    key == "flutter.isAutoSunsetEnabled" ||
                    key == "flutter.isManualSunsetActive" ||
                    key == "flutter.manualSunsetStartTime" ||
                    key == "flutter.skippedUntilMs" ||
                    key == "flutter.snoozeUntilMs" -> {
                    syncFromSchedule()
                }
            }
        }

    private fun effectiveIntensity(): Double {
        if (currentIntensity <= 0.0) return 0.0
        return if (isForegroundAppSoftenEarlier && !isPreviewOverride) {
            (currentIntensity + SOFTEN_EARLIER_BOOST).coerceAtMost(1.0)
        } else {
            currentIntensity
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

        if (!isScreenReceiverRegistered) {
            val filter = IntentFilter().apply {
                addAction(Intent.ACTION_SCREEN_OFF)
                addAction(Intent.ACTION_SCREEN_ON)
                addAction(Intent.ACTION_USER_PRESENT)
            }
            registerReceiver(screenStateReceiver, filter)
            isScreenReceiverRegistered = true
        }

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
        if (overlayView?.isAttachedToWindow == true) return
        if (overlayView != null) {
            try {
                windowManager?.removeView(overlayView)
            } catch (_: Exception) {}
            overlayView = null
            warmthView = null
            dimmingView = null
            breathBanner = null
        }

        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        overlayView = FrameLayout(this)

        warmthView = View(this).apply {
            setBackgroundColor(Color.argb(currentWarmAlpha, lastWarmRgb.r, lastWarmRgb.g, lastWarmRgb.b))
        }
        dimmingView = View(this).apply {
            setBackgroundColor(Color.argb(currentDimAlpha, 0, 0, 0))
        }
        breathBanner = TextView(this).apply {
            text = "Take a slow breath…"
            setTextColor(Color.parseColor("#FFF1D6"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            gravity = Gravity.CENTER
            setPadding(48, 28, 48, 28)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#E6181723"))
                cornerRadius = 48f
            }
            alpha = 0f
            visibility = View.GONE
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
        overlayView?.addView(
            breathBanner,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.WRAP_CONTENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.TOP or Gravity.CENTER_HORIZONTAL
            ).apply {
                topMargin = 180
            }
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

    private fun maybeShowBreathCue(pkg: String) {
        if (currentIntensity < 0.70 || isPreviewOverride) return
        val now = System.currentTimeMillis()
        val last = lastBreathCueByPkg[pkg] ?: 0L
        if (now - last < BREATH_CUE_COOLDOWN_MS) return
        lastBreathCueByPkg[pkg] = now

        mainHandler.post {
            val banner = breathBanner ?: return@post
            mainHandler.removeCallbacks(hideBreathBannerRunnable)
            banner.visibility = View.VISIBLE
            banner.animate().alpha(1f).setDuration(350L).start()
            mainHandler.postDelayed(hideBreathBannerRunnable, 2_200L)
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        val pkg = event.packageName?.toString() ?: ""

        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED && pkg.isNotEmpty()) {
            if (pkg != "com.android.systemui") {
                val prefs = sharedPrefs
                val exempt = prefs?.let { SunsetScheduler.readExemptPackages(it) } ?: emptySet()
                val soften = prefs?.let { SunsetScheduler.readSoftenEarlierPackages(it) } ?: emptySet()

                val shouldExempt = !isPreviewOverride && exempt.contains(pkg)
                val shouldSoften = !isPreviewOverride && !shouldExempt && soften.contains(pkg)

                if (shouldExempt != isForegroundAppExempt ||
                    shouldSoften != isForegroundAppSoftenEarlier
                ) {
                    isForegroundAppExempt = shouldExempt
                    isForegroundAppSoftenEarlier = shouldSoften
                    mainHandler.post { animateOverlayToTarget() }
                }

                if (shouldSoften) {
                    maybeShowBreathCue(pkg)
                }
            }
        }

        if (currentIntensity <= 0.02 || pkg == packageName || isForegroundAppExempt) return

        lastInteractionTimeMs = System.currentTimeMillis()

        val isInteractionEnabled = sharedPrefs?.let {
            SunsetScheduler.readBool(it, "flutter.moduleInteraction", true)
        } ?: true
        if (!isInteractionEnabled) return

        if (event.eventType == AccessibilityEvent.TYPE_VIEW_SCROLLED &&
            effectiveIntensity() >= 0.35
        ) {
            triggerScrollResistance()
        }
    }

    private fun triggerScrollResistance() {
        val now = System.currentTimeMillis()
        if (now - lastScrollHapticMs < 160L) return
        lastScrollHapticMs = now

        try {
            val tickAmplitude = (effectiveIntensity() * 60).toInt().coerceIn(15, 60)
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

    fun setSunsetIntensity(intensity: Double, isPreview: Boolean = false) {
        val clamped = intensity.coerceIn(0.0, 1.0)
        mainHandler.post {
            applyIntensityOnMain(clamped, isPreview = isPreview)
        }
    }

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
        if (overlayView == null || overlayView?.isAttachedToWindow != true) {
            setupOverlay()
        }

        isPreviewOverride = isPreview
        currentIntensity = targetIntensity.coerceIn(0.0, 1.0)

        if (isPreview) {
            isForegroundAppExempt = false
            isForegroundAppSoftenEarlier = false
            stopScheduleLoop()
        }

        animateOverlayToTarget()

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

    private fun animateOverlayToTarget() {
        val prefs = sharedPrefs
        val isVisualEnabled = prefs?.let {
            SunsetScheduler.readBool(it, "flutter.moduleVisual", true)
        } ?: true
        val warmRgb = prefs?.let { SunsetScheduler.readWarmthTone(it) }
            ?: SunsetScheduler.WarmthRgb(255, 140, 0, 115)
        val maxDimAlpha = ((prefs?.let { SunsetScheduler.readMaxDimPercent(it) }
            ?: SunsetScheduler.DEFAULT_MAX_DIM_PERCENT) * 255.0).toInt().coerceIn(50, 220)

        val effectiveVisual = if (isVisualEnabled && !isForegroundAppExempt) {
            effectiveIntensity()
        } else {
            0.0
        }

        val targetWarm = (effectiveVisual * warmRgb.maxAlpha).toInt().coerceIn(0, warmRgb.maxAlpha)
        val targetDim = (effectiveVisual * maxDimAlpha).toInt().coerceIn(0, maxDimAlpha)
        val toneChanged = warmRgb != lastWarmRgb
        lastWarmRgb = warmRgb

        if (!toneChanged && targetWarm == currentWarmAlpha && targetDim == currentDimAlpha) return

        overlayAnimator?.cancel()
        val startWarm = currentWarmAlpha
        val startDim = currentDimAlpha
        val duration = if (isPreviewOverride) 180L else OVERLAY_FADE_MS

        overlayAnimator = ValueAnimator.ofFloat(0f, 1f).apply {
            this.duration = duration
            interpolator = AccelerateDecelerateInterpolator()
            addUpdateListener { anim ->
                val f = anim.animatedValue as Float
                currentWarmAlpha = (startWarm + (targetWarm - startWarm) * f).toInt()
                currentDimAlpha = (startDim + (targetDim - startDim) * f).toInt()
                warmthView?.setBackgroundColor(Color.argb(currentWarmAlpha, warmRgb.r, warmRgb.g, warmRgb.b))
                dimmingView?.setBackgroundColor(Color.argb(currentDimAlpha, 0, 0, 0))
                overlayView?.invalidate()
            }
            start()
        }
    }

    private fun ensureScheduleLoop() {
        if (!isScreenInteractive) return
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
        if (!isScreenInteractive) return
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
        if (!isScreenInteractive) return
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

            val launchPending = PendingIntent.getActivity(
                this,
                0,
                Intent(this, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val snoozePending = PendingIntent.getBroadcast(
                this,
                2011,
                Intent(this, SunsetAlarmReceiver::class.java).apply {
                    action = SunsetScheduler.ACTION_SNOOZE_15
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val pausePending = PendingIntent.getBroadcast(
                this,
                2010,
                Intent(this, SunsetAlarmReceiver::class.java).apply {
                    action = SunsetScheduler.ACTION_PAUSE_TONIGHT
                },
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
                .setContentIntent(launchPending)
                .addAction(Notification.Action.Builder(null, "Snooze 15m", snoozePending).build())
                .addAction(Notification.Action.Builder(null, "Pause Tonight", pausePending).build())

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

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        mainHandler.post {
            if (currentIntensity > 0.0) {
                setupOverlay()
                animateOverlayToTarget()
            }
        }
    }

    private fun unregisterScreenReceiver() {
        if (isScreenReceiverRegistered) {
            try {
                unregisterReceiver(screenStateReceiver)
            } catch (_: Exception) {}
            isScreenReceiverRegistered = false
        }
    }

    override fun onUnbind(intent: Intent?): Boolean {
        Log.d(TAG, "Service unbound")
        mainHandler.removeCallbacks(hideBreathBannerRunnable)
        overlayAnimator?.cancel()
        stopScheduleLoop()
        stopAudioLoop()
        stopHeartbeatLoop()
        unregisterScreenReceiver()
        hideSunsetNotification()
        if (instance === this) {
            instance = null
        }
        return super.onUnbind(intent)
    }

    override fun onInterrupt() {
        Log.d(TAG, "Service interrupted")
    }

    override fun onDestroy() {
        super.onDestroy()
        mainHandler.removeCallbacks(hideBreathBannerRunnable)
        overlayAnimator?.cancel()
        stopScheduleLoop()
        stopAudioLoop()
        stopHeartbeatLoop()
        unregisterScreenReceiver()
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
            breathBanner = null
        }
        instance = null
        Log.d(TAG, "Service destroyed")
    }
}
