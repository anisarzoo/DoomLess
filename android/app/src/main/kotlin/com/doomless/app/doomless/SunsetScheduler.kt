package com.doomless.app.doomless

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.util.Log
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import kotlin.math.ceil
import kotlin.math.exp
import kotlin.math.max

/**
 * Single source of truth on Android for curve math, warmth tones, weekend
 * bedtimes, snooze, per-app profiles, auto-logging, reminders, tile & widget.
 */
object SunsetScheduler {
    private const val TAG = "SunsetScheduler"
    const val PREFS_NAME = "FlutterSharedPreferences"

    const val ACTION_SUNSET_START = "com.doomless.app.doomless.ACTION_SUNSET_START"
    const val ACTION_SUNSET_END = "com.doomless.app.doomless.ACTION_SUNSET_END"
    const val ACTION_SUNSET_REMINDER = "com.doomless.app.doomless.ACTION_SUNSET_REMINDER"
    const val ACTION_MORNING_REMINDER = "com.doomless.app.doomless.ACTION_MORNING_REMINDER"
    const val ACTION_PAUSE_TONIGHT = "com.doomless.app.doomless.ACTION_PAUSE_TONIGHT"
    const val ACTION_SNOOZE_15 = "com.doomless.app.doomless.ACTION_SNOOZE_15"
    const val ACTION_SNOOZE_END = "com.doomless.app.doomless.ACTION_SNOOZE_END"
    const val ACTION_RESUME_NOW = "com.doomless.app.doomless.ACTION_RESUME_NOW"
    const val ACTION_TOGGLE_SUNSET = "com.doomless.app.doomless.ACTION_TOGGLE_SUNSET"

    private const val REQ_START = 2001
    private const val REQ_END = 2002
    private const val REQ_REMINDER = 2003
    private const val REQ_MORNING = 2004
    private const val REQ_SNOOZE_END = 2005

    const val REMINDER_CHANNEL_ID = "doomless_reminders_channel"
    const val REMINDER_NOTIFICATION_ID = 1002
    const val MORNING_NOTIFICATION_ID = 1003
    const val EXTRA_INITIAL_ROUTE = "doomless_initial_route"
    const val ROUTE_MORNING_REFLECTION = "morning_reflection"

    const val DEFAULT_DURATION_MINUTES = 45
    const val MIN_DURATION_MINUTES = 15
    const val MAX_DURATION_MINUTES = 120
    const val POST_BEDTIME_HOLD_MINUTES = 120
    const val REMINDER_LEAD_MINUTES = 30
    const val HEARTBEAT_START_PROGRESS = 0.67
    const val DEFAULT_MAX_DIM_PERCENT = 0.70

    data class WarmthRgb(val r: Int, val g: Int, val b: Int, val maxAlpha: Int)

    data class Snapshot(
        val progress: Double,
        val isManual: Boolean,
        val isWithinWindow: Boolean,
        val isSkipped: Boolean,
        val isSnoozed: Boolean,
        val snoozeMinutesLeft: Int,
        val minutesUntilStart: Int?,
        val bedtimeHour: Int?,
        val bedtimeMinute: Int?
    )

    fun getPrefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun readInt(prefs: SharedPreferences, key: String): Int? =
        (prefs.all[key] as? Number)?.toInt()

    fun readLong(prefs: SharedPreferences, key: String): Long? =
        (prefs.all[key] as? Number)?.toLong()

    fun readDouble(prefs: SharedPreferences, key: String, default: Double): Double {
        val raw = prefs.all[key]
        return when (raw) {
            is Number -> raw.toDouble()
            is String -> raw.toDoubleOrNull() ?: default
            else -> default
        }
    }

    fun readBool(prefs: SharedPreferences, key: String, default: Boolean): Boolean =
        (prefs.all[key] as? Boolean) ?: default

    fun readWarmthTone(prefs: SharedPreferences): WarmthRgb {
        return when (prefs.getString("flutter.warmthTone", "amber")) {
            "candlelight" -> WarmthRgb(255, 178, 92, 96)
            "ember_red" -> WarmthRgb(215, 58, 28, 126)
            else -> WarmthRgb(255, 140, 0, 115)
        }
    }

    fun readMaxDimPercent(prefs: SharedPreferences): Double {
        val pct = readInt(prefs, "flutter.maxDimPercentInt")
            ?: (DEFAULT_MAX_DIM_PERCENT * 100.0).toInt()
        return (pct.coerceIn(20, 85)) / 100.0
    }

    private fun readCsvSet(prefs: SharedPreferences, key: String): Set<String> {
        val csv = prefs.getString(key, "") ?: ""
        return csv.split(',').map { it.trim() }.filter { it.isNotEmpty() }.toSet()
    }

    fun readExemptPackages(prefs: SharedPreferences): Set<String> =
        readCsvSet(prefs, "flutter.exemptPackagesCsv")

    fun readSoftenEarlierPackages(prefs: SharedPreferences): Set<String> =
        readCsvSet(prefs, "flutter.softenEarlierPackagesCsv")

    private fun curveParams(presetId: String?): Pair<Double, Double> {
        return when (presetId) {
            "gentle" -> 8.0 to 0.62
            "early_soften" -> 8.0 to 0.36
            else -> 9.0 to 0.50
        }
    }

    fun calculateSigmoidProgress(
        elapsedMinutes: Double,
        totalDurationMinutes: Int,
        presetId: String? = "balanced"
    ): Double {
        if (elapsedMinutes <= 0.0) return 0.0
        if (totalDurationMinutes <= 0 || elapsedMinutes >= totalDurationMinutes) return 1.0

        val duration = totalDurationMinutes.toDouble()
        val (steepnessFactor, midpointRatio) = curveParams(presetId)
        val k = steepnessFactor / duration
        val t0 = duration * midpointRatio

        fun s(t: Double): Double = 1.0 / (1.0 + exp(-k * (t - t0)))
        val s0 = s(0.0)
        val sT = s(duration)
        val st = s(elapsedMinutes)
        return ((st - s0) / (sT - s0)).coerceIn(0.0, 1.0)
    }

    private fun isWeekendNight(cal: Calendar): Boolean {
        val day = cal.get(Calendar.DAY_OF_WEEK)
        return day == Calendar.FRIDAY || day == Calendar.SATURDAY
    }

    private fun effectiveBedtime(prefs: SharedPreferences, cal: Calendar): Pair<Int, Int>? {
        if (readBool(prefs, "flutter.isWeekendScheduleEnabled", false) && isWeekendNight(cal)) {
            val wh = readInt(prefs, "flutter.weekendBedtimeHour")
            val wm = readInt(prefs, "flutter.weekendBedtimeMinute")
            if (wh != null && wm != null) return wh to wm
        }
        val h = readInt(prefs, "flutter.bedtimeHour") ?: return null
        val m = readInt(prefs, "flutter.bedtimeMinute") ?: return null
        return h to m
    }

    private fun minutesUntilBedtime(nowMinutes: Double, targetMinutes: Double): Double {
        var target = targetMinutes
        if (target < 12 * 60 && nowMinutes > 12 * 60) {
            target += 24 * 60
        } else if (nowMinutes < 12 * 60 && target > 12 * 60) {
            target -= 24 * 60
        }
        return target - nowMinutes
    }

    fun formatCountdown(totalMinutes: Int): String {
        if (totalMinutes <= 1) return "1m"
        val h = totalMinutes / 60
        val m = totalMinutes % 60
        return when {
            h == 0 -> "${m}m"
            m == 0 -> "${h}h"
            else -> "${h}h ${m}m"
        }
    }

    fun computeSnapshot(prefs: SharedPreferences, nowMs: Long = System.currentTimeMillis()): Snapshot {
        val cal = Calendar.getInstance().apply { timeInMillis = nowMs }
        val bedtime = effectiveBedtime(prefs, cal)
        val presetId = prefs.getString("flutter.curvePreset", "balanced")
        val durationMinutes = (readInt(prefs, "flutter.sunsetDurationMinutes")
            ?: DEFAULT_DURATION_MINUTES)
            .coerceIn(MIN_DURATION_MINUTES, MAX_DURATION_MINUTES)

        // Gradual dawn clear: if manual sunset ran > 4h and it's morning (6-11 AM), auto-clear
        val isManualActive = readBool(prefs, "flutter.isManualSunsetActive", false)
        val manualStartMs = readLong(prefs, "flutter.manualSunsetStartTime")
        if (isManualActive && manualStartMs != null) {
            val hourNow = cal.get(Calendar.HOUR_OF_DAY)
            val elapsedHours = (nowMs - manualStartMs) / 3_600_000.0
            if (hourNow in 6..11 && elapsedHours >= 4.0) {
                prefs.edit()
                    .putBoolean("flutter.isManualSunsetActive", false)
                    .remove("flutter.manualSunsetStartTime")
                    .apply()
            }
        }

        val snoozeUntilMs = readLong(prefs, "flutter.snoozeUntilMs")
        if (snoozeUntilMs != null && nowMs < snoozeUntilMs) {
            val minsLeft = ceil((snoozeUntilMs - nowMs) / 60_000.0).toInt().coerceAtLeast(1)
            return Snapshot(
                progress = 0.0,
                isManual = false,
                isWithinWindow = false,
                isSkipped = false,
                isSnoozed = true,
                snoozeMinutesLeft = minsLeft,
                minutesUntilStart = null,
                bedtimeHour = bedtime?.first,
                bedtimeMinute = bedtime?.second
            )
        }

        val stillManual = readBool(prefs, "flutter.isManualSunsetActive", false)
        if (stillManual && manualStartMs != null) {
            val elapsedMinutes = (nowMs - manualStartMs) / 60_000.0
            val progress = when {
                elapsedMinutes <= 0.0 -> 0.0
                elapsedMinutes >= durationMinutes -> 1.0
                else -> calculateSigmoidProgress(elapsedMinutes, durationMinutes, presetId)
            }
            return Snapshot(
                progress = progress,
                isManual = true,
                isWithinWindow = true,
                isSkipped = false,
                isSnoozed = false,
                snoozeMinutesLeft = 0,
                minutesUntilStart = null,
                bedtimeHour = bedtime?.first,
                bedtimeMinute = bedtime?.second
            )
        }

        val isAutoEnabled = readBool(prefs, "flutter.isAutoSunsetEnabled", true)
        if (!isAutoEnabled) {
            return Snapshot(0.0, false, false, false, false, 0, null, bedtime?.first, bedtime?.second)
        }

        val skippedUntilMs = readLong(prefs, "flutter.skippedUntilMs")
        if (skippedUntilMs != null && nowMs < skippedUntilMs) {
            return Snapshot(0.0, false, false, true, false, 0, null, bedtime?.first, bedtime?.second)
        }

        if (bedtime == null) {
            return Snapshot(0.0, false, false, false, false, 0, null, null, null)
        }

        val nowMinutes = cal.get(Calendar.HOUR_OF_DAY) * 60.0 +
            cal.get(Calendar.MINUTE) +
            cal.get(Calendar.SECOND) / 60.0
        val targetMinutes = bedtime.first * 60.0 + bedtime.second
        val diffMinutes = minutesUntilBedtime(nowMinutes, targetMinutes)

        return when {
            diffMinutes <= 0.0 && diffMinutes > -POST_BEDTIME_HOLD_MINUTES -> {
                Snapshot(1.0, false, true, false, false, 0, null, bedtime.first, bedtime.second)
            }
            diffMinutes > durationMinutes || diffMinutes <= -POST_BEDTIME_HOLD_MINUTES -> {
                var startOffset = diffMinutes - durationMinutes
                while (startOffset <= 0.0) startOffset += 24 * 60.0
                Snapshot(
                    progress = 0.0,
                    isManual = false,
                    isWithinWindow = false,
                    isSkipped = false,
                    isSnoozed = false,
                    snoozeMinutesLeft = 0,
                    minutesUntilStart = startOffset.toInt().coerceAtLeast(1),
                    bedtimeHour = bedtime.first,
                    bedtimeMinute = bedtime.second
                )
            }
            else -> {
                val elapsed = durationMinutes - diffMinutes
                val progress = calculateSigmoidProgress(elapsed, durationMinutes, presetId)
                Snapshot(progress, false, true, false, false, 0, null, bedtime.first, bedtime.second)
            }
        }
    }

    /** Queues a completed wind-down night for Dart to persist into Drift SQLite. */
    fun recordAutoLogIfCompleted(context: Context) {
        val prefs = getPrefs(context)
        val nowMs = System.currentTimeMillis()
        val skippedUntilMs = readLong(prefs, "flutter.skippedUntilMs")
        if (skippedUntilMs != null && nowMs < skippedUntilMs) return
        if (!readBool(prefs, "flutter.isAutoSunsetEnabled", true)) return

        val duration = (readInt(prefs, "flutter.sunsetDurationMinutes")
            ?: DEFAULT_DURATION_MINUTES)
            .coerceIn(MIN_DURATION_MINUTES, MAX_DURATION_MINUTES)

        val key = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date(nowMs))
        val existing = prefs.getString("flutter.pendingAutoLogsCsv", "") ?: ""
        if (existing.contains("$key:")) return
        val updated = if (existing.isBlank()) "$key:$duration" else "$existing,$key:$duration"
        prefs.edit().putString("flutter.pendingAutoLogsCsv", updated).apply()
        Log.d(TAG, "Queued auto-logged night $key ($duration min)")
    }

    fun startManualSunset(context: Context) {
        val prefs = getPrefs(context)
        val nowMs = System.currentTimeMillis()
        prefs.edit()
            .remove("flutter.skippedUntilMs")
            .remove("flutter.snoozeUntilMs")
            .putBoolean("flutter.isManualSunsetActive", true)
            .putLong("flutter.manualSunsetStartTime", nowMs)
            .putLong("flutter.activeSessionStartMs", nowMs)
            .apply()
        SunsetAccessibilityService.instance?.syncFromSchedule()
        scheduleAll(context)
        notifySurfaces(context)
    }

    fun snooze(context: Context, minutes: Int) {
        val prefs = getPrefs(context)
        val snoozeEndMs = System.currentTimeMillis() + minutes * 60_000L
        prefs.edit()
            .putLong("flutter.snoozeUntilMs", snoozeEndMs)
            .putString("flutter.sunset_intensity", "0.0")
            .apply()

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            snoozeEndMs,
            pendingIntentFor(context, ACTION_SNOOZE_END, REQ_SNOOZE_END)
        )
        SunsetAccessibilityService.instance?.syncFromSchedule()
        notifySurfaces(context)
    }

    fun resumeNow(context: Context) {
        val prefs = getPrefs(context)
        prefs.edit().remove("flutter.snoozeUntilMs").apply()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.cancel(pendingIntentFor(context, ACTION_SNOOZE_END, REQ_SNOOZE_END))
        SunsetAccessibilityService.instance?.syncFromSchedule()
        notifySurfaces(context)
    }

    fun pauseTonight(context: Context) {
        val prefs = getPrefs(context)
        val nowMs = System.currentTimeMillis()
        val cal = Calendar.getInstance().apply { timeInMillis = nowMs }
        val bedtime = effectiveBedtime(prefs, cal)

        val editor = prefs.edit()
            .putBoolean("flutter.isManualSunsetActive", false)
            .remove("flutter.manualSunsetStartTime")
            .remove("flutter.snoozeUntilMs")
            .remove("flutter.activeSessionStartMs")
            .putString("flutter.sunset_intensity", "0.0")

        if (bedtime != null) {
            val nowMinutes = cal.get(Calendar.HOUR_OF_DAY) * 60.0 +
                cal.get(Calendar.MINUTE) +
                cal.get(Calendar.SECOND) / 60.0
            val diffMinutes = minutesUntilBedtime(nowMinutes, bedtime.first * 60.0 + bedtime.second)
            val endOffsetMs = max(0L, ((diffMinutes + POST_BEDTIME_HOLD_MINUTES) * 60_000.0).toLong())
            editor.putLong("flutter.skippedUntilMs", nowMs + endOffsetMs)
        }
        editor.apply()

        SunsetAccessibilityService.instance?.syncFromSchedule()
        scheduleAll(context)
        notifySurfaces(context)
    }

    fun toggleSunset(context: Context) {
        val snapshot = computeSnapshot(getPrefs(context))
        if (snapshot.isSnoozed) {
            resumeNow(context)
        } else if (snapshot.progress > 0.0 || snapshot.isManual) {
            pauseTonight(context)
        } else {
            startManualSunset(context)
        }
    }

    fun notifySurfaces(context: Context) {
        SunsetWidgetProvider.updateAll(context)
        SunsetTileService.requestRefresh(context)
    }

    private fun nextOccurrenceMs(hour: Int, minute: Int, offsetMinutes: Int, nowMs: Long): Long {
        val cal = Calendar.getInstance().apply {
            timeInMillis = nowMs
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            add(Calendar.MINUTE, offsetMinutes)
        }
        while (cal.timeInMillis <= nowMs + 1_000L) {
            cal.add(Calendar.DAY_OF_YEAR, 1)
        }
        return cal.timeInMillis
    }

    private fun pendingIntentFor(context: Context, action: String, requestCode: Int): PendingIntent {
        val intent = Intent(context, SunsetAlarmReceiver::class.java).apply {
            this.action = action
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private data class UpcomingWindow(
        val startAtMs: Long,
        val endAtMs: Long,
        val reminderAtMs: Long
    )

    /**
     * Resolves the next sunset window by checking today, tomorrow, and the day
     * after so weekend bedtime overrides always apply to the target night's day.
     */
    private fun findNextUpcomingWindow(
        prefs: SharedPreferences,
        duration: Int,
        nowMs: Long
    ): UpcomingWindow? {
        for (dayOffset in 0..2) {
            val dayCal = Calendar.getInstance().apply {
                timeInMillis = nowMs
                add(Calendar.DAY_OF_YEAR, dayOffset)
            }
            val (hour, minute) = effectiveBedtime(prefs, dayCal) ?: continue
            val bedtimeCal = Calendar.getInstance().apply {
                timeInMillis = dayCal.timeInMillis
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val startAtMs = bedtimeCal.timeInMillis - duration * 60_000L
            if (startAtMs > nowMs + 1_000L) {
                val endAtMs = bedtimeCal.timeInMillis + POST_BEDTIME_HOLD_MINUTES * 60_000L
                val reminderAtMs = startAtMs - REMINDER_LEAD_MINUTES * 60_000L
                return UpcomingWindow(startAtMs, endAtMs, reminderAtMs)
            }
        }
        return null
    }

    fun scheduleAll(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val prefs = getPrefs(context)
        val nowMs = System.currentTimeMillis()

        cancelAll(context)

        val isMorningEnabled = readBool(prefs, "flutter.isMorningReminderEnabled", true)
        if (isMorningEnabled) {
            val mh = readInt(prefs, "flutter.morningReminderHour") ?: 8
            val mm = readInt(prefs, "flutter.morningReminderMinute") ?: 30
            val morningAtMs = nextOccurrenceMs(mh, mm, 0, nowMs)
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                morningAtMs,
                pendingIntentFor(context, ACTION_MORNING_REMINDER, REQ_MORNING)
            )
        }

        val isAutoEnabled = readBool(prefs, "flutter.isAutoSunsetEnabled", true)
        if (!isAutoEnabled) {
            notifySurfaces(context)
            return
        }

        val duration = (readInt(prefs, "flutter.sunsetDurationMinutes")
            ?: DEFAULT_DURATION_MINUTES)
            .coerceIn(MIN_DURATION_MINUTES, MAX_DURATION_MINUTES)
        val upcoming = findNextUpcomingWindow(prefs, duration, nowMs)
        if (upcoming == null) {
            notifySurfaces(context)
            return
        }

        alarmManager.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            upcoming.startAtMs,
            pendingIntentFor(context, ACTION_SUNSET_START, REQ_START)
        )

        alarmManager.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            upcoming.endAtMs,
            pendingIntentFor(context, ACTION_SUNSET_END, REQ_END)
        )

        val isReminderEnabled = readBool(prefs, "flutter.isSunsetReminderEnabled", true)
        if (isReminderEnabled && upcoming.reminderAtMs > nowMs + 1_000L) {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                upcoming.reminderAtMs,
                pendingIntentFor(context, ACTION_SUNSET_REMINDER, REQ_REMINDER)
            )
        }

        notifySurfaces(context)
    }

    fun cancelAll(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.cancel(pendingIntentFor(context, ACTION_SUNSET_START, REQ_START))
        alarmManager.cancel(pendingIntentFor(context, ACTION_SUNSET_END, REQ_END))
        alarmManager.cancel(pendingIntentFor(context, ACTION_SUNSET_REMINDER, REQ_REMINDER))
        alarmManager.cancel(pendingIntentFor(context, ACTION_MORNING_REMINDER, REQ_MORNING))
        alarmManager.cancel(pendingIntentFor(context, ACTION_SNOOZE_END, REQ_SNOOZE_END))
    }

    private fun ensureReminderChannel(context: Context): NotificationManager {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                REMINDER_CHANNEL_ID,
                "Sunset & Morning Notes",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Gentle advance wind-down notice and optional morning reflection check-in."
                setShowBadge(false)
            }
            manager.createNotificationChannel(channel)
        }
        return manager
    }

    fun showAdvanceReminder(context: Context) {
        val prefs = getPrefs(context)
        if (!readBool(prefs, "flutter.isAutoSunsetEnabled", true) ||
            !readBool(prefs, "flutter.isSunsetReminderEnabled", true)
        ) {
            return
        }
        val skippedUntilMs = readLong(prefs, "flutter.skippedUntilMs")
        if (skippedUntilMs != null && System.currentTimeMillis() < skippedUntilMs) return

        try {
            val manager = ensureReminderChannel(context)
            val launchPending = PendingIntent.getActivity(
                context,
                1,
                Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, REMINDER_CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }

            builder.setContentTitle("Sunset begins in $REMINDER_LEAD_MINUTES minutes")
                .setContentText("Your evening is softening gently. No rush — finish up at your pace.")
                .setSmallIcon(R.drawable.ic_stat_sunset)
                .setAutoCancel(true)
                .setContentIntent(launchPending)

            manager.notify(REMINDER_NOTIFICATION_ID, builder.build())
        } catch (e: Exception) {
            Log.w(TAG, "Failed to post advance reminder: ${e.message}")
        }
    }

    fun showMorningReminder(context: Context) {
        val prefs = getPrefs(context)
        if (!readBool(prefs, "flutter.isMorningReminderEnabled", true)) return

        try {
            val manager = ensureReminderChannel(context)
            val launchPending = PendingIntent.getActivity(
                context,
                2,
                Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                    putExtra(EXTRA_INITIAL_ROUTE, ROUTE_MORNING_REFLECTION)
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, REMINDER_CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }

            builder.setContentTitle("Good morning")
                .setContentText("Take a calm moment to note how rested you feel today.")
                .setSmallIcon(R.drawable.ic_stat_sunset)
                .setAutoCancel(true)
                .setContentIntent(launchPending)

            manager.notify(MORNING_NOTIFICATION_ID, builder.build())
        } catch (e: Exception) {
            Log.w(TAG, "Failed to post morning reminder: ${e.message}")
        }
    }

    fun oemKeepAliveGuide(): Map<String, String> {
        val maker = Build.MANUFACTURER.orEmpty().lowercase(Locale.ROOT)
        return when {
            maker.contains("vivo") || maker.contains("iqoo") -> mapOf(
                "manufacturer" to "vivo",
                "title" to "Keep active on vivo / OriginOS",
                "steps" to "Settings → Apps → DoomLess → Battery → Allow high background power usage, and enable Autostart in iManager."
            )
            maker.contains("xiaomi") || maker.contains("redmi") || maker.contains("poco") -> mapOf(
                "manufacturer" to "Xiaomi",
                "title" to "Keep active on Xiaomi / HyperOS",
                "steps" to "Settings → Apps → DoomLess → Battery saver → No restrictions, and enable Background autostart."
            )
            maker.contains("oppo") || maker.contains("realme") -> mapOf(
                "manufacturer" to "Oppo",
                "title" to "Keep active on Oppo / ColorOS",
                "steps" to "Settings → Apps → DoomLess → Battery usage → Allow background activity & Allow auto launch."
            )
            maker.contains("oneplus") -> mapOf(
                "manufacturer" to "OnePlus",
                "title" to "Keep active on OnePlus / OxygenOS",
                "steps" to "Settings → Apps → DoomLess → Battery usage → Allow background activity and lock DoomLess in Recents."
            )
            maker.contains("samsung") -> mapOf(
                "manufacturer" to "Samsung",
                "title" to "Keep active on Samsung / One UI",
                "steps" to "Settings → Apps → DoomLess → Battery → Unrestricted, and remove from Sleeping apps."
            )
            else -> mapOf(
                "manufacturer" to Build.MANUFACTURER.orEmpty(),
                "title" to "Keep active in background",
                "steps" to "Settings → Apps → DoomLess → Battery → Unrestricted so Android does not pause the dimming service."
            )
        }
    }
}
