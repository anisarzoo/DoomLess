package com.doomless.app.doomless

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Receives scheduled AlarmManager triggers for sunset start, end, and advance reminders.
 */
class SunsetAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d("SunsetAlarmReceiver", "Received action=${intent.action}")
        when (intent.action) {
            SunsetScheduler.ACTION_SUNSET_REMINDER -> {
                SunsetScheduler.showAdvanceReminder(context)
                SunsetScheduler.scheduleAll(context)
            }
            SunsetScheduler.ACTION_SUNSET_START,
            SunsetScheduler.ACTION_SUNSET_END -> {
                SunsetAccessibilityService.instance?.syncFromSchedule()
                SunsetScheduler.scheduleAll(context)
            }
        }
    }
}

