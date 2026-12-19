package com.uup.u_up_mobile

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class AlarmBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try {
            AlarmScheduler.rescheduleSavedAlarms(context)
        } catch (error: Exception) {
            Log.e("AlarmBootReceiver", "Could not restore alarms after device restart", error)
        }
    }
}
