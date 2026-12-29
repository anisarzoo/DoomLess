package com.doomless.app.doomless

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import java.util.Locale

/**
 * Minimal obsidian home-screen widget showing live sunset countdown, snooze
 * status, or active progress with a one-tap Start / Pause / Resume action.
 */
class SunsetWidgetProvider : AppWidgetProvider() {
    companion object {
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, SunsetWidgetProvider::class.java)
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun formatTime12(hour: Int, minute: Int): String {
            val period = if (hour >= 12) "PM" else "AM"
            val h12 = when {
                hour == 0 -> 12
                hour > 12 -> hour - 12
                else -> hour
            }
            return String.format(Locale.getDefault(), "%d:%02d %s", h12, minute, period)
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            widgetId: Int
        ) {
            val snapshot = SunsetScheduler.computeSnapshot(SunsetScheduler.getPrefs(context))
            val isActive = snapshot.progress > 0.0 || snapshot.isManual

            val statusText = when {
                snapshot.isSnoozed -> "Snoozed • ${snapshot.snoozeMinutesLeft}m left"
                isActive -> "${(snapshot.progress * 100).toInt().coerceIn(1, 100)}% winding down"
                snapshot.isSkipped -> "Paused tonight"
                snapshot.minutesUntilStart != null ->
                    "Starts in ${SunsetScheduler.formatCountdown(snapshot.minutesUntilStart)}"
                snapshot.bedtimeHour != null && snapshot.bedtimeMinute != null ->
                    "Bedtime ${formatTime12(snapshot.bedtimeHour, snapshot.bedtimeMinute)}"
                else -> "Tap to set bedtime"
            }

            val buttonLabel = when {
                snapshot.isSnoozed -> "Resume"
                isActive -> "Pause"
                else -> "Start"
            }

            val launchPending = PendingIntent.getActivity(
                context,
                4001,
                Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val togglePending = PendingIntent.getBroadcast(
                context,
                4002,
                Intent(context, SunsetAlarmReceiver::class.java).apply {
                    action = SunsetScheduler.ACTION_TOGGLE_SUNSET
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val views = RemoteViews(context.packageName, R.layout.sunset_widget).apply {
                setTextViewText(R.id.widget_status, statusText)
                setTextViewText(R.id.widget_action, buttonLabel)
                setOnClickPendingIntent(R.id.widget_root, launchPending)
                setOnClickPendingIntent(R.id.widget_action, togglePending)
            }
            manager.updateAppWidget(widgetId, views)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        updateAll(context)
    }
}
