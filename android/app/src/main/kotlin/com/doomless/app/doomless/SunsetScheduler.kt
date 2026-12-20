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

/**
 * Battery-efficient sunset curve calculator and AlarmManager scheduler.
 *
 * Replaces the legacy 2-second foreground polling Dart isolate.
 */
object SunsetScheduler {
    private const val TAG = "SunsetScheduler"
    const val PREFS_NAME = "FlutterSharedPreferences"

    const val ACTION_SUNSET_START = "com.doomless.app.doomless.ACTION_SUNSET_START"
    const val ACTION_SUNSET_END = "com.doomless.app.doomless.ACTION_SUNSET_END"
    const val ACTION_SUNSET_REMINDER = "com.doomless.app.doomless.ACTION_SUNSET_REMINDER"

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
        val isWithinWindow: Boolean
    )

    fun getPrefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun readInt(prefs: SharedPreferences, key: String): Int? =
        (prefs.all[key] as? Number)?.toInt()

    fun readLong(prefs: SharedPreferences, key: String): Long? =
        (prefs.all[key] as? Number)?.toLong()

    fun readBool(prefs: SharedPreferences, key: String, default: Boolean): Boolean =
        (prefs.all[key] as? Boolean) ?: default

    fun calculateSigmoidProgress(elapsedMinutes: Double, totalDurationMinutes: Int): Double {
        if (elapsedMinutes <= 0.0) return 0.0
        if (totalDurationMinutes <= 0 || elapsedMinutes >= totalDurationMinutes) return 1.0

        val duration = totalDurationMinutes.toDouble()
        val k = 9.0 / duration
        val t0 = duration / 2.0

        fun s(t: Double): Double = 1.0 / (1.0 + exp(-k * (t - t0)))
        val s0 = s(0.0)
        val sT = s(duration)
        val st = s(elapsedMinutes)
        return ((st - s0) / (sT - s0)).coerceIn(0.0, 1.0)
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
                else -> calculateSigmoidProgress(elapsedMinutes, durationMinutes)
            }
            return Snapshot(progress = progress, isManual = true, isWithinWindow = true)
        }

        val isAutoEnabled = readBool(prefs, "flutter.isAutoSunsetEnabled", true)
        if (!isAutoEnabled) {
            return Snapshot(progress = 0.0, isManual = false, isWithinWindow = false)
        }

        val skippedUntilMs = readLong(prefs, "flutter.skippedUntilMs")
        if (skippedUntilMs != null && nowMs < skippedUntilMs) {
            return Snapshot(progress = 0.0, isManual = false, isWithinWindow = false)
        }

        val hour = readInt(prefs, "flutter.bedtimeHour") ?: return Snapshot(0.0, false, false)
        val minute = readInt(prefs, "flutter.bedtimeMinute") ?: return Snapshot(0.0, false, false)

        val cal = Calendar.getInstance().apply { timeInMillis = nowMs }
        val nowMinutes = cal.get(Calendar.HOUR_OF_DAY) * 60.0 +
            cal.get(Calendar.MINUTE) +
            cal.get(Calendar.SECOND) / 60.0
        val targetMinutes = hour * 60.0 + minute
        val diffMinutes = minutesUntilBedtime(nowMinutes, targetMinutes)

        return when {
            diffMinutes <= 0.0 && diffMinutes > -POST_BEDTIME_HOLD_MINUTES -> {
                Snapshot(progress = 1.0, isManual = false, isWithinWindow = true)
            }
            diffMinutes > durationMinutes || diffMinutes <= -POST_BEDTIME_HOLD_MINUTES -> {
                Snapshot(progress = 0.0, isManual = false, isWithinWindow = false)
            }
            else -> {
                val elapsed = durationMinutes - diffMinutes
                Snapshot(
                    progress = calculateSigmoidProgress(elapsed, durationMinutes),
                    isManual = false,
                    isWithinWindow = true
                )
            }
        }
    }

    /** Computes the next wall-clock occurrence of [hour]:[minute] offset by [offsetMinutes]. */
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

        cancelAll(context)

        val hour = readInt(prefs, "flutter.bedtimeHour") ?: return
        val minute = readInt(prefs, "flutter.bedtimeMinute") ?: return
        val duration = (readInt(prefs, "flutter.sunsetDurationMinutes")
            ?: DEFAULT_DURATION_MINUTES)
            .coerceIn(MIN_DURATION_MINUTES, MAX_DURATION_MINUTES)
        val isAutoEnabled = readBool(prefs, "flutter.isAutoSunsetEnabled", true)
        val isReminderEnabled = readBool(prefs, "flutter.isSunsetReminderEnabled", true)

        if (!isAutoEnabled) {
            Log.d(TAG, "Auto-sunset disabled; alarms cleared")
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
            Log.d(TAG, "Scheduled reminder=$reminderAtMs start=$startAtMs end=$endAtMs")
        } else {
            Log.d(TAG, "Scheduled start=$startAtMs end=$endAtMs (reminder off)")
        }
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

