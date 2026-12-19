package com.uup.u_up_mobile

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.media.RingtoneManager
import android.util.Log
import java.io.File
import java.io.FileOutputStream
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.uup.u_up_mobile/alarms"
    private val notificationPermissionRequestCode = 7103
    private var alarmChannel: MethodChannel? = null
    private var pendingAlarms: List<Map<String, Any?>>? = null
    private var pendingScheduleResult: MethodChannel.Result? = null
    private var pendingExactPermissionResult: MethodChannel.Result? = null
    private var pendingFullScreenPermissionResult: MethodChannel.Result? = null
    private var pendingNotificationPermissionResult: MethodChannel.Result? = null
    private var pendingRingtoneResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        migrateLegacyRingtones()
        alarmChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        alarmChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleAlarms" -> {
                    try {
                        val alarms = call.argument<List<Map<String, Any?>>>("alarms")
                            ?: emptyList()
                        val preferences = getSharedPreferences("alarm_permissions", MODE_PRIVATE)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                            !preferences.getBoolean("notification_prompted", false) &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                            PackageManager.PERMISSION_GRANTED
                        ) {
                            preferences.edit().putBoolean("notification_prompted", true).apply()
                            pendingAlarms = alarms
                            pendingScheduleResult = result
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                notificationPermissionRequestCode
                            )
                            return@setMethodCallHandler
                        }
                        scheduleAlarms(alarms, result)
                    } catch (error: Exception) {
                        reportError("alarm_schedule_failed", error, result)
                    }
                }
                "requestExactAlarmPermission" -> {
                    if (hasExactAlarmPermission()) {
                        result.success(true)
                    } else {
                        pendingExactPermissionResult = result
                        try {
                            openExactAlarmSettings()
                        } catch (error: Exception) {
                            pendingExactPermissionResult = null
                            reportError(
                                "exact_alarm_permission_request_failed",
                                error,
                                result
                            )
                        }
                    }
                }
                "requestFullScreenIntentPermission" -> {
                    if (hasFullScreenIntentPermission()) {
                        result.success(true)
                    } else {
                        pendingFullScreenPermissionResult = result
                        try {
                            openFullScreenIntentSettings()
                        } catch (error: Exception) {
                            pendingFullScreenPermissionResult = null
                            reportError(
                                "full_screen_permission_request_failed",
                                error,
                                result
                            )
                        }
                    }
                }
                "requestNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                        PackageManager.PERMISSION_GRANTED
                    ) {
                        result.success(true)
                    } else {
                        pendingNotificationPermissionResult = result
                        requestPermissions(
                            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                            notificationPermissionRequestCode
                        )
                    }
                }
                "chooseRingtone" -> chooseRingtone(call.argument<String>("uri"), result)
                "setReminder" -> {
                    val reminder = call.argument<String>("reminder") ?: "Disabled"
                    AlarmScheduler.setReminder(this, reminder)
                    result.success(null)
                }
                "scheduleSnooze" -> {
                    try {
                        val alarm = call.argument<Map<String, Any?>>("alarm")
                            ?: throw IllegalArgumentException("Alarm details are missing")
                        val minutes = call.argument<Int>("minutes")
                            ?: throw IllegalArgumentException("Snooze duration is missing")
                        val snoozeCount = call.argument<Int>("snooze_count") ?: 1
                        AlarmScheduler.scheduleSnooze(this, alarm, minutes, snoozeCount)
                        result.success(null)
                    } catch (error: Exception) {
                        reportError("snooze_schedule_failed", error, result)
                    }
                }
                "takePendingAlarm" -> result.success(AlarmScheduler.takePendingAlarm(this))
                "stopRinging" -> {
                    stopService(Intent(this, AlarmRingingService::class.java))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun migrateLegacyRingtones() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
        val legacyDirectory = File(filesDir, "ringtones")
        val deviceDirectory = File(
            createDeviceProtectedStorageContext().filesDir,
            "ringtones",
        ).apply { mkdirs() }
        legacyDirectory.listFiles()?.forEach { legacyFile ->
            val deviceFile = File(deviceDirectory, legacyFile.name)
            if (legacyFile.isFile && !deviceFile.exists()) {
                legacyFile.inputStream().use { input ->
                    deviceFile.outputStream().use { output -> input.copyTo(output) }
                }
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != notificationPermissionRequestCode) return
        val notificationResult = pendingNotificationPermissionResult
        if (notificationResult != null) {
            pendingNotificationPermissionResult = null
            notificationResult.success(
                Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                    checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                    PackageManager.PERMISSION_GRANTED
            )
        }
        val alarms = pendingAlarms ?: return
        val result = pendingScheduleResult ?: return
        pendingAlarms = null
        pendingScheduleResult = null
        scheduleAlarms(alarms, result)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.getStringExtra("alarm_json")?.let {
            alarmChannel?.invokeMethod("alarmFired", it)
        }
    }

    @Deprecated("Deprecated in Android")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != RINGTONE_PICKER_REQUEST_CODE) return
        val result = pendingRingtoneResult ?: return
        pendingRingtoneResult = null
        if (resultCode != RESULT_OK) {
            result.success(null)
            return
        }
        try {
            val pickedUri = data?.getParcelableExtra<Uri>(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
                ?: throw IllegalStateException("No ringtone was selected")
            val ringtoneStream = contentResolver.openInputStream(pickedUri)
                ?: throw IllegalStateException("Could not read the selected ringtone")
            val ringtoneContext = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                createDeviceProtectedStorageContext()
            } else {
                this
            }
            val ringtoneDir = File(ringtoneContext.filesDir, "ringtones").apply { mkdirs() }
            val target = File(ringtoneDir, "alarm-${System.currentTimeMillis()}")
            ringtoneStream.use { input ->
                FileOutputStream(target).use { output -> input.copyTo(output) }
            }
            val title = RingtoneManager.getRingtone(this, pickedUri)
                ?.getTitle(this)
                ?.takeIf { it.isNotBlank() }
                ?: "Custom ringtone"
            result.success(mapOf("name" to title, "uri" to target.absolutePath))
        } catch (error: Exception) {
            reportError("ringtone_selection_failed", error, result)
        }
    }

    private fun chooseRingtone(existingUri: String?, result: MethodChannel.Result) {
        if (pendingRingtoneResult != null) {
            result.error("ringtone_picker_busy", "The ringtone picker is already open.", null)
            return
        }
        try {
            val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALARM)
                putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Choose alarm ringtone")
                putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
                existingUri?.let {
                    putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(it))
                }
            }
            pendingRingtoneResult = result
            startActivityForResult(intent, RINGTONE_PICKER_REQUEST_CODE)
        } catch (error: Exception) {
            pendingRingtoneResult = null
            reportError("ringtone_picker_failed", error, result)
        }
    }

    override fun onResume() {
        super.onResume()
        val permissionResult = pendingExactPermissionResult
        if (permissionResult != null) {
            pendingExactPermissionResult = null
            permissionResult.success(hasExactAlarmPermission())
        }
        val fullScreenPermissionResult = pendingFullScreenPermissionResult
        if (fullScreenPermissionResult != null) {
            pendingFullScreenPermissionResult = null
            fullScreenPermissionResult.success(hasFullScreenIntentPermission())
        }

        val result = pendingScheduleResult
        if (result != null) {
            pendingScheduleResult = null
            pendingAlarms = null
            if (!hasFullScreenIntentPermission()) {
                result.error(
                    "full_screen_intent_permission_denied",
                    "Enable full-screen alerts for U UP so alarms open the ringing screen.",
                    null
                )
                return
            }
            if (!hasExactAlarmPermission()) {
                result.error(
                    "exact_alarm_permission_denied",
                    "Allow exact alarms in Android settings, then try saving the alarm again.",
                    null
                )
                return
            }
            try {
                AlarmScheduler.schedulePendingAlarms(this)
                AlarmScheduler.rescheduleSavedAlarms(this)
                result.success(null)
            } catch (error: Exception) {
                reportError("alarm_schedule_failed", error, result)
            }
            return
        }

        if (hasExactAlarmPermission()) {
            AlarmScheduler.schedulePendingAlarms(this)
            AlarmScheduler.rescheduleSavedAlarms(this)
        }
    }

    private fun scheduleAlarms(
        alarms: List<Map<String, Any?>>,
        result: MethodChannel.Result
    ) {
        if (!hasFullScreenIntentPermission()) {
            AlarmScheduler.savePendingAlarms(this, alarms)
            pendingAlarms = alarms
            pendingScheduleResult = result
            openFullScreenIntentSettings()
        } else if (!hasExactAlarmPermission()) {
            AlarmScheduler.savePendingAlarms(this, alarms)
            pendingAlarms = alarms
            pendingScheduleResult = result
            openExactAlarmSettings()
        } else {
            AlarmScheduler.scheduleAll(this, alarms)
            result.success(null)
        }
    }

    private fun hasExactAlarmPermission(): Boolean {
        val manager = getSystemService(ALARM_SERVICE) as AlarmManager
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            manager.canScheduleExactAlarms()
    }

    private fun hasFullScreenIntentPermission(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE ||
            getSystemService(NotificationManager::class.java).canUseFullScreenIntent()

    private fun openExactAlarmSettings() {
        startActivity(
            Intent(
                Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                Uri.parse("package:$packageName")
            )
        )
    }

    private fun openFullScreenIntentSettings() {
        startActivity(
            Intent(
                Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                Uri.parse("package:$packageName")
            )
        )
    }

    private fun reportError(
        code: String,
        error: Exception,
        result: MethodChannel.Result
    ) {
        Log.e("AlarmScheduler", "Native alarm operation failed", error)
        val details = generateSequence<Throwable>(error) { it.cause }
            .joinToString(" <- ") { cause ->
                val message = cause.message?.takeIf { it.isNotBlank() }
                if (message == null) cause.javaClass.simpleName
                else "${cause.javaClass.simpleName}: $message"
            }
        result.error(code, details, null)
    }

    companion object {
        private const val RINGTONE_PICKER_REQUEST_CODE = 7104
    }
}
