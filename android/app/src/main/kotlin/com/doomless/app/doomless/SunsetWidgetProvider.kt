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
 * Minimal obsidian home-screen widget displaying tonight's bedtime/progress
 * and a one-tap Start / Pause action.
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
                isActive -> "${(snapshot.progress * 100).toInt().coerceIn(1, 100)}% winding down"
                snapshot.isSkipped -> "Paused tonight"
                snapshot.bedtimeHour != null && snapshot.bedtimeMinute != null ->
                    "Bedtime ${formatTime12(snapshot.bedtimeHour, snapshot.bedtimeMinute)}"
                else -> "Tap to set bedtime"
            }

            val buttonLabel = if (isActive) "Pause" else "Start"

            val launchIntent = Intent(context, MainActivity::class.java)
            val launchPending = PendingIntent.getActivity(
                context,
                4001,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val toggleIntent = Intent(context, SunsetAlarmReceiver::class.java).apply {
                action = SunsetScheduler.ACTION_TOGGLE_SUNSET
            }
            val togglePending = PendingIntent.getBroadcast(
                context,
                4002,
                toggleIntent,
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

