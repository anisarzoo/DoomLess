package com.doomless.app.doomless

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Receives scheduled alarms, morning check-in triggers, snooze actions,
 * notification "Pause Tonight", and home-screen widget toggles.
 */
class SunsetAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d("SunsetAlarmReceiver", "Received action=${intent.action}")
        when (intent.action) {
            SunsetScheduler.ACTION_SUNSET_REMINDER -> {
                SunsetScheduler.showAdvanceReminder(context)
                SunsetScheduler.scheduleAll(context)
            }
            SunsetScheduler.ACTION_MORNING_REMINDER -> {
                SunsetScheduler.showMorningReminder(context)
                SunsetScheduler.scheduleAll(context)
            }
            SunsetScheduler.ACTION_SUNSET_START -> {
                SunsetAccessibilityService.instance?.syncFromSchedule()
                SunsetScheduler.scheduleAll(context)
            }
            SunsetScheduler.ACTION_SUNSET_END -> {
                SunsetScheduler.recordAutoLogIfCompleted(context)
                SunsetAccessibilityService.instance?.syncFromSchedule()
                SunsetScheduler.scheduleAll(context)
            }
            SunsetScheduler.ACTION_SNOOZE_15 -> {
                SunsetScheduler.snooze(context, 15)
            }
            SunsetScheduler.ACTION_SNOOZE_END,
            SunsetScheduler.ACTION_RESUME_NOW -> {
                SunsetScheduler.resumeNow(context)
            }
            SunsetScheduler.ACTION_PAUSE_TONIGHT -> {
                SunsetScheduler.pauseTonight(context)
            }
            SunsetScheduler.ACTION_TOGGLE_SUNSET -> {
                SunsetScheduler.toggleSunset(context)
            }
        }
    }
}
