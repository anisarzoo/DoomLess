package com.doomless.app.doomless

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Re-registers sunset alarms after device reboot, clock change, or timezone change.
 */
class SunsetBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            Log.d("SunsetBootReceiver", "Rescheduling alarms after $action")
            SunsetScheduler.scheduleAll(context)
            SunsetAccessibilityService.instance?.syncFromSchedule()
        }
    }
}

