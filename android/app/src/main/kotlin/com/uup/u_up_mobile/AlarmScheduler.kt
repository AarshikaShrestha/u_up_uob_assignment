package com.uup.u_up_mobile

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.UserManager
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

internal object AlarmScheduler {
    private const val PREFERENCES = "scheduled_alarms"
    private const val ALARMS_KEY = "alarms"
    private const val PENDING_ALARMS_KEY = "pending_alarms"
    private const val ALARM_ACTION = "com.uup.u_up_mobile.ALARM"
    private const val SNOOZE_ACTION = "com.uup.u_up_mobile.SNOOZE"
    private const val PENDING_ALARM_KEY = "pending_alarm"
    private const val REMINDER_KEY = "reminder"
    private const val REMINDER_ACTION = "com.uup.u_up_mobile.REMINDER"
    private const val BEDTIME_REMINDER_ID = -7105L

    fun savePendingAlarms(context: Context, alarms: List<Map<String, Any?>>) {
        val json = JSONArray()
        alarms.forEach { json.put(JSONObject(it)) }
        val preferences = alarmPreferences(context)
        val previous = preferences.getString(ALARMS_KEY, null)
        if (previous != null) {
            val oldAlarms = JSONArray(previous)
            for (index in 0 until oldAlarms.length()) {
                cancel(context, oldAlarms.getJSONObject(index).optLong("id", -1))
            }
        }
        preferences.edit()
            .putString(ALARMS_KEY, json.toString())
            .putString(PENDING_ALARMS_KEY, json.toString())
            .apply()
        scheduleReminders(context, json)
    }

    fun schedulePendingAlarms(context: Context) {
        val preferences = alarmPreferences(context)
        val saved = preferences.getString(PENDING_ALARMS_KEY, null) ?: return
        val alarms = JSONArray(saved)
        val alarmList = (0 until alarms.length()).map { index ->
            val alarm = alarms.getJSONObject(index)
            alarm.keys().asSequence().associateWith { key -> alarm.get(key) }
        }
        scheduleAll(context, alarmList)
        preferences.edit().remove(PENDING_ALARMS_KEY).apply()
    }

    fun scheduleAll(context: Context, alarms: List<Map<String, Any?>>) {
        val preferences = alarmPreferences(context)
        val previous = preferences.getString(ALARMS_KEY, null)
        if (previous != null) {
            val oldAlarms = JSONArray(previous)
            for (index in 0 until oldAlarms.length()) {
                cancel(context, oldAlarms.getJSONObject(index).optLong("id", -1))
            }
        }
        val json = JSONArray()
        alarms.forEach { json.put(JSONObject(it)) }
        preferences.edit().putString(ALARMS_KEY, json.toString()).apply()

        alarms.forEach { alarm ->
            if (alarm["is_enabled"] == true || alarm["is_enabled"] == 1) {
                val days = (alarm["repeat_days"] as? String).orEmpty().split(',')
                try {
                    scheduleNext(
                        context,
                        JSONObject(alarm),
                        repeating = !days.contains("Once")
                    )
                } catch (error: Exception) {
                    val identifier = alarm["id"] ?: "unknown"
                    val time = alarm["time"] ?: "unknown"
                    throw IllegalStateException(
                        "Could not schedule alarm $identifier at $time",
                        error
                    )
                }
            } else {
                cancel(context, (alarm["id"] as? Number)?.toLong() ?: return@forEach)
            }
        }
        scheduleReminders(context, json)
    }

    fun scheduleSnooze(
        context: Context,
        alarm: Map<String, Any?>,
        minutes: Int,
        snoozeCount: Int
    ) {
        require(minutes in 1..60) { "Snooze duration must be between 1 and 60 minutes" }
        val alarmJson = JSONObject(alarm)
        alarmJson.put("snooze_count", snoozeCount)
        val id = alarmJson.optLong("id", -1)
        require(id >= 0) { "Alarm id is missing" }
        val intent = alarmIntent(context, alarmJson, SNOOZE_ACTION, repeating = false)
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            snoozeRequestCode(id),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val at = System.currentTimeMillis() + minutes * 60_000L
        setAlarmClock(context, at, pendingIntent)
    }

    fun rescheduleSavedAlarms(context: Context) {
        rescheduleSavedReminders(context)
        val manager = alarmManager(context)
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S &&
            !manager.canScheduleExactAlarms()
        ) return
        val saved = alarmPreferences(context)
            .getString(ALARMS_KEY, null) ?: return
        val alarms = JSONArray(saved)
        for (index in 0 until alarms.length()) {
            val alarm = alarms.getJSONObject(index)
            val enabled = alarm.opt("is_enabled") == true ||
                (alarm.opt("is_enabled") as? Number)?.toInt() == 1
            if (enabled) {
                val repeating = !alarm.optString("repeat_days", "")
                    .split(',')
                    .map { it.trim() }
                    .contains("Once")
                try {
                    scheduleNext(context, alarm, repeating)
                } catch (error: Exception) {
                    android.util.Log.e(
                        "AlarmScheduler",
                        "Could not restore alarm ${alarm.optLong("id", -1)} after restart",
                        error,
                    )
                }
            }
        }
    }

    fun setReminder(context: Context, reminder: String) {
        val preferences = alarmPreferences(context)
        preferences.edit().putString(REMINDER_KEY, reminder).apply()
        val saved = preferences.getString(ALARMS_KEY, null)
        scheduleReminders(context, saved?.let(::JSONArray) ?: JSONArray())
    }

    fun rescheduleSavedReminders(context: Context) {
        val preferences = alarmPreferences(context)
        val saved = preferences.getString(ALARMS_KEY, null)
        scheduleReminders(context, saved?.let(::JSONArray) ?: JSONArray())
    }

    fun scheduleNextAlarm(context: Context, alarm: JSONObject) {
        scheduleNext(context, alarm, repeating = true)
    }

    fun savePendingAlarm(context: Context, alarmJson: String) {
        alarmPreferences(context)
            .edit()
            .putString(PENDING_ALARM_KEY, alarmJson)
            .apply()
    }

    fun takePendingAlarm(context: Context): String? {
        val preferences = alarmPreferences(context)
        val alarm = preferences.getString(PENDING_ALARM_KEY, null)
        preferences.edit().remove(PENDING_ALARM_KEY).apply()
        return alarm
    }

    fun removeOneTimeAlarm(context: Context, id: Long) {
        val preferences = alarmPreferences(context)
        val saved = preferences.getString(ALARMS_KEY, null) ?: return
        val alarms = JSONArray(saved)
        val remaining = JSONArray()
        for (index in 0 until alarms.length()) {
            val alarm = alarms.getJSONObject(index)
            if (alarm.optLong("id") != id) remaining.put(alarm)
        }
        preferences.edit().putString(ALARMS_KEY, remaining.toString()).apply()
    }

    private fun scheduleNext(context: Context, alarm: JSONObject, repeating: Boolean) {
        val id = alarm.optLong("id", -1)
        if (id < 0) return
        val days = alarm.optString("repeat_days", "")
            .split(',')
            .map { it.trim() }
            .filter { it.isNotEmpty() }
        val parsedTime = SimpleDateFormat("hh:mm a", Locale.US).apply { isLenient = false }
            .parse(alarm.optString("time")) ?: return
        val time = Calendar.getInstance().apply { this.time = parsedTime }
        val now = System.currentTimeMillis()
        var next: Long? = null
        for (dayOffset in 0..7) {
            val candidate = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, dayOffset)
                set(Calendar.HOUR_OF_DAY, time.get(Calendar.HOUR_OF_DAY))
                set(Calendar.MINUTE, time.get(Calendar.MINUTE))
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val dayName = SimpleDateFormat("EEE", Locale.US).format(candidate.time)
            val dayMatches = days.contains("Daily") ||
                days.contains("All") ||
                days.contains(dayName) ||
                (days.contains("Once") && dayOffset == 0)
            if (dayMatches && candidate.timeInMillis > now) {
                next = candidate.timeInMillis
                break
            }
        }
        val triggerAt = next ?: return

        val intent = alarmIntent(context, alarm, ALARM_ACTION, repeating)
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        setAlarmClock(context, triggerAt, pendingIntent)
    }

    private fun alarmIntent(
        context: Context,
        alarm: JSONObject,
        action: String,
        repeating: Boolean
    ): Intent = Intent(context, AlarmReceiver::class.java).apply {
        this.action = action
        putExtra("alarm_json", alarm.toString())
        putExtra("repeating", repeating)
    }

    private fun cancel(context: Context, id: Long) {
        cancelPendingIntent(context, id.hashCode(), ALARM_ACTION)
        cancelPendingIntent(context, snoozeRequestCode(id), SNOOZE_ACTION)
        cancelReminder(context, id)
    }

    private fun scheduleReminders(context: Context, alarms: JSONArray) {
        val preferences = alarmPreferences(context)
        val reminder = preferences.getString(REMINDER_KEY, "Before Alarm (30 min)") ?: "Disabled"
        for (index in 0 until alarms.length()) {
            cancelReminder(context, alarms.getJSONObject(index).optLong("id", -1))
        }
        cancelReminder(context, BEDTIME_REMINDER_ID)
        when (reminder) {
            "Before Alarm (30 min)" -> {
                for (index in 0 until alarms.length()) {
                    val alarm = alarms.getJSONObject(index)
                    val enabled = alarm.opt("is_enabled") == true ||
                        (alarm.opt("is_enabled") as? Number)?.toInt() == 1
                    if (!enabled) continue
                    val alarmId = alarm.optLong("id", -1)
                    if (alarmId < 0) continue
                    nextReminderTime(alarm)?.let { at ->
                        scheduleReminder(
                            context,
                            alarmId,
                            at,
                            "Alarm in 30 minutes",
                            "${alarm.optString("label", "Alarm")} at ${alarm.optString("time")}",
                        )
                    }
                }
            }
            "Bedtime 22:30", "Bedtime 23:00" -> {
                val time = reminder.substringAfterLast(' ')
                val at = nextDailyTime(time) ?: return
                scheduleReminder(
                    context,
                    BEDTIME_REMINDER_ID,
                    at,
                    "Bedtime reminder",
                    "It is time to get ready for bed.",
                )
            }
        }
    }

    private fun nextReminderTime(alarm: JSONObject): Long? {
        val days = alarm.optString("repeat_days", "")
            .split(',')
            .map { it.trim() }
            .filter { it.isNotEmpty() }
        val parsedTime = SimpleDateFormat("hh:mm a", Locale.US).apply { isLenient = false }
            .parse(alarm.optString("time")) ?: return null
        val time = Calendar.getInstance().apply { this.time = parsedTime }
        val now = System.currentTimeMillis()
        for (dayOffset in 0..7) {
            val candidate = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, dayOffset)
                set(Calendar.HOUR_OF_DAY, time.get(Calendar.HOUR_OF_DAY))
                set(Calendar.MINUTE, time.get(Calendar.MINUTE))
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val dayName = SimpleDateFormat("EEE", Locale.US).format(candidate.time)
            val dayMatches = days.contains("Daily") || days.contains("All") ||
                days.contains(dayName) || (days.contains("Once") && dayOffset == 0)
            val reminderAt = candidate.timeInMillis - 30 * 60_000L
            if (dayMatches && candidate.timeInMillis > now && reminderAt > now) return reminderAt
        }
        return null
    }

    private fun nextDailyTime(value: String): Long? {
        val parsedTime = SimpleDateFormat("HH:mm", Locale.US).apply { isLenient = false }
            .parse(value) ?: return null
        val time = Calendar.getInstance().apply { this.time = parsedTime }
        val now = System.currentTimeMillis()
        val candidate = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, time.get(Calendar.HOUR_OF_DAY))
            set(Calendar.MINUTE, time.get(Calendar.MINUTE))
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= now) add(Calendar.DAY_OF_YEAR, 1)
        }
        return candidate.timeInMillis
    }

    private fun scheduleReminder(
        context: Context,
        id: Long,
        at: Long,
        title: String,
        message: String,
    ) {
        val intent = Intent(context, ReminderReceiver::class.java)
            .setAction(REMINDER_ACTION)
            .putExtra("notification_id", id.hashCode())
            .putExtra("title", title)
            .putExtra("message", message)
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            reminderRequestCode(id),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val manager = alarmManager(context)
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M) {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pendingIntent)
        } else {
            manager.set(AlarmManager.RTC_WAKEUP, at, pendingIntent)
        }
    }

    private fun cancelReminder(context: Context, id: Long) {
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            reminderRequestCode(id),
            Intent(context, ReminderReceiver::class.java).setAction(REMINDER_ACTION),
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        ) ?: return
        alarmManager(context).cancel(pendingIntent)
        pendingIntent.cancel()
    }

    private fun cancelPendingIntent(context: Context, requestCode: Int, action: String) {
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode,
            Intent(context, AlarmReceiver::class.java).setAction(action),
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        ) ?: return
        alarmManager(context).cancel(pendingIntent)
        pendingIntent.cancel()
    }

    private fun alarmManager(context: Context) =
        context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    private fun alarmPreferences(context: Context): SharedPreferences {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            return context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        }
        val deviceContext = context.createDeviceProtectedStorageContext()
        val devicePreferences = deviceContext.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val userManager = context.getSystemService(Context.USER_SERVICE) as UserManager
        if (!userManager.isUserUnlocked || devicePreferences.contains(ALARMS_KEY)) {
            return devicePreferences
        }

        val credentialPreferences = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val legacyValues = credentialPreferences.all
        if (legacyValues.isNotEmpty()) {
            devicePreferences.edit().apply {
                legacyValues.forEach { (key, value) ->
                    when (value) {
                        is String -> putString(key, value)
                        is Int -> putInt(key, value)
                        is Long -> putLong(key, value)
                        is Boolean -> putBoolean(key, value)
                        is Float -> putFloat(key, value)
                        is Set<*> -> putStringSet(key, value.filterIsInstance<String>().toSet())
                    }
                }
            }.apply()
        }
        return devicePreferences
    }

    private fun setAlarmClock(context: Context, at: Long, pendingIntent: PendingIntent) {
        val manager = alarmManager(context)
        val showIntent = PendingIntent.getActivity(
            context,
            pendingIntent.hashCode() xor 0x20000000,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, showIntent), pendingIntent)
    }

    private fun snoozeRequestCode(id: Long) = id.hashCode() xor 0x40000000
    private fun reminderRequestCode(id: Long) = id.hashCode() xor 0x10000000
}
