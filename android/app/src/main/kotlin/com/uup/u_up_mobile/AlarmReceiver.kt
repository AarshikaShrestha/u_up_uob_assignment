package com.uup.u_up_mobile

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import org.json.JSONObject

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val alarmJson = intent.getStringExtra("alarm_json") ?: return
        val alarm = JSONObject(alarmJson)
        AlarmScheduler.savePendingAlarm(context, alarmJson)
        if (intent.getBooleanExtra("repeating", false)) {
            AlarmScheduler.scheduleNextAlarm(context, alarm)
        } else if (intent.action == "com.uup.u_up_mobile.ALARM") {
            AlarmScheduler.removeOneTimeAlarm(context, alarm.optLong("id", -1))
        }

        val serviceIntent = Intent(context, AlarmRingingService::class.java)
            .putExtra("alarm_json", alarmJson)
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }
    }
}
