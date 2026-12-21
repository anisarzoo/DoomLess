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
import java.util.Calendar
import kotlin.math.exp
import kotlin.math.max

/**
 * Single source of truth on Android for curve math, weekend bedtimes,
 * exempt packages, AlarmManager wakeups, Quick Settings tile, and home widget.
 */
object SunsetScheduler {
    private const val TAG = "SunsetScheduler"
    const val PREFS_NAME = "FlutterSharedPreferences"

    const val ACTION_SUNSET_START = "com.doomless.app.doomless.ACTION_SUNSET_START"
    const val ACTION_SUNSET_END = "com.doomless.app.doomless.ACTION_SUNSET_END"
    const val ACTION_SUNSET_REMINDER = "com.doomless.app.doomless.ACTION_SUNSET_REMINDER"
    const val ACTION_PAUSE_TONIGHT = "com.doomless.app.doomless.ACTION_PAUSE_TONIGHT"
    const val ACTION_TOGGLE_SUNSET = "com.doomless.app.doomless.ACTION_TOGGLE_SUNSET"

    private const val REQ_START = 2001
    private const val REQ_END = 2002
    private const val REQ_REMINDER = 2003

    const val REMINDER_CHANNEL_ID = "doomless_reminders_channel"
    const val REMINDER_NOTIFICATION_ID = 1002

    const val DEFAULT_DURATION_MINUTES = 45
    const val MIN_DURATION_MINUTES = 15
    const val MAX_DURATION_MINUTES = 120
    const val POST_BEDTIME_HOLD_MINUTES = 120
    const val REMINDER_LEAD_MINUTES = 30
    const val HEARTBEAT_START_PROGRESS = 0.67

    data class Snapshot(
        val progress: Double,
        val isManual: Boolean,
        val isWithinWindow: Boolean,
        val isSkipped: Boolean,
        val bedtimeHour: Int?,
        val bedtimeMinute: Int?
    )

    fun getPrefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun readInt(prefs: SharedPreferences, key: String): Int? =
        (prefs.all[key] as? Number)?.toInt()

    fun readLong(prefs: SharedPreferences, key: String): Long? =
        (prefs.all[key] as? Number)?.toLong()

    fun readBool(prefs: SharedPreferences, key: String, default: Boolean): Boolean =
        (prefs.all[key] as? Boolean) ?: default

    fun readExemptPackages(prefs: SharedPreferences): Set<String> {
        val csv = prefs.getString("flutter.exemptPackagesCsv", "") ?: ""
        return csv.split(',').map { it.trim() }.filter { it.isNotEmpty() }.toSet()
    }

    private fun curveParams(presetId: String?): Pair<Double, Double> {
        return when (presetId) {
            "gentle" -> 8.0 to 0.62
            "early_soften" -> 8.0 to 0.36
            else -> 9.0 to 0.50 // balanced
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

    fun computeSnapshot(prefs: SharedPreferences, nowMs: Long = System.currentTimeMillis()): Snapshot {
        val cal = Calendar.getInstance().apply { timeInMillis = nowMs }
        val bedtime = effectiveBedtime(prefs, cal)
        val presetId = prefs.getString("flutter.curvePreset", "balanced")
        val durationMinutes = (readInt(prefs, "flutter.sunsetDurationMinutes")
            ?: DEFAULT_DURATION_MINUTES)
            .coerceIn(MIN_DURATION_MINUTES, MAX_DURATION_MINUTES)

        val isManualActive = readBool(prefs, "flutter.isManualSunsetActive", false)
        val manualStartMs = readLong(prefs, "flutter.manualSunsetStartTime")
        if (isManualActive && manualStartMs != null) {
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
                bedtimeHour = bedtime?.first,
                bedtimeMinute = bedtime?.second
            )
        }

        val isAutoEnabled = readBool(prefs, "flutter.isAutoSunsetEnabled", true)
        if (!isAutoEnabled) {
            return Snapshot(0.0, false, false, false, bedtime?.first, bedtime?.second)
        }

        val skippedUntilMs = readLong(prefs, "flutter.skippedUntilMs")
        if (skippedUntilMs != null && nowMs < skippedUntilMs) {
            return Snapshot(0.0, false, false, true, bedtime?.first, bedtime?.second)
        }

        if (bedtime == null) {
            return Snapshot(0.0, false, false, false, null, null)
        }

        val nowMinutes = cal.get(Calendar.HOUR_OF_DAY) * 60.0 +
            cal.get(Calendar.MINUTE) +
            cal.get(Calendar.SECOND) / 60.0
        val targetMinutes = bedtime.first * 60.0 + bedtime.second
        val diffMinutes = minutesUntilBedtime(nowMinutes, targetMinutes)

        return when {
            diffMinutes <= 0.0 && diffMinutes > -POST_BEDTIME_HOLD_MINUTES -> {
                Snapshot(1.0, false, true, false, bedtime.first, bedtime.second)
            }
            diffMinutes > durationMinutes || diffMinutes <= -POST_BEDTIME_HOLD_MINUTES -> {
                Snapshot(0.0, false, false, false, bedtime.first, bedtime.second)
            }
            else -> {
                val elapsed = durationMinutes - diffMinutes
                val progress = calculateSigmoidProgress(elapsed, durationMinutes, presetId)
                Snapshot(progress, false, true, false, bedtime.first, bedtime.second)
            }
        }
    }

    fun startManualSunset(context: Context) {
        val prefs = getPrefs(context)
        val nowMs = System.currentTimeMillis()
        prefs.edit()
            .remove("flutter.skippedUntilMs")
            .putBoolean("flutter.isManualSunsetActive", true)
            .putLong("flutter.manualSunsetStartTime", nowMs)
            .putLong("flutter.activeSessionStartMs", nowMs)
            .apply()
        SunsetAccessibilityService.instance?.syncFromSchedule()
        scheduleAll(context)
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
        if (snapshot.progress > 0.0 || snapshot.isManual) {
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

    fun scheduleAll(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val prefs = getPrefs(context)
        val nowMs = System.currentTimeMillis()
        val cal = Calendar.getInstance().apply { timeInMillis = nowMs }

        cancelAll(context)

        val bedtime = effectiveBedtime(prefs, cal)
        if (bedtime == null) {
            notifySurfaces(context)
            return
        }
        val (hour, minute) = bedtime
        val duration = (readInt(prefs, "flutter.sunsetDurationMinutes")
            ?: DEFAULT_DURATION_MINUTES)
            .coerceIn(MIN_DURATION_MINUTES, MAX_DURATION_MINUTES)
        val isAutoEnabled = readBool(prefs, "flutter.isAutoSunsetEnabled", true)
        val isReminderEnabled = readBool(prefs, "flutter.isSunsetReminderEnabled", true)

        if (!isAutoEnabled) {
            Log.d(TAG, "Auto-sunset disabled; alarms cleared")
            notifySurfaces(context)
            return
        }

        val startAtMs = nextOccurrenceMs(hour, minute, -duration, nowMs)
        alarmManager.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            startAtMs,
            pendingIntentFor(context, ACTION_SUNSET_START, REQ_START)
        )

        val endAtMs = nextOccurrenceMs(hour, minute, POST_BEDTIME_HOLD_MINUTES, nowMs)
        alarmManager.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            endAtMs,
            pendingIntentFor(context, ACTION_SUNSET_END, REQ_END)
        )

        if (isReminderEnabled) {
            val reminderAtMs = nextOccurrenceMs(
                hour,
                minute,
                -(duration + REMINDER_LEAD_MINUTES),
                nowMs
            )
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                reminderAtMs,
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
    }

    fun showAdvanceReminder(context: Context) {
        val prefs = getPrefs(context)
        if (!readBool(prefs, "flutter.isAutoSunsetEnabled", true) ||
            !readBool(prefs, "flutter.isSunsetReminderEnabled", true)
        ) {
            return
        }
        val skippedUntilMs = readLong(prefs, "flutter.skippedUntilMs")
        if (skippedUntilMs != null && System.currentTimeMillis() < skippedUntilMs) {
            return
        }

        try {
            val notificationManager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    REMINDER_CHANNEL_ID,
                    "Sunset Reminders",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Gentle advance notice before your evening wind-down begins."
                    setShowBadge(false)
                }
                notificationManager.createNotificationChannel(channel)
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                1,
                launchIntent,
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
                .setContentIntent(pendingIntent)

            notificationManager.notify(REMINDER_NOTIFICATION_ID, builder.build())
        } catch (e: Exception) {
            Log.w(TAG, "Failed to post advance reminder notification: ${e.message}")
        }
    }
}
