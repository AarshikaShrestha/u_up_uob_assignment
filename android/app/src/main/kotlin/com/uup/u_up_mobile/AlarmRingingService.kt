package com.uup.u_up_mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.os.VibrationEffect
import android.os.PowerManager
import android.os.Vibrator
import android.util.Log
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.exp
import kotlin.math.sin
import kotlin.math.PI

class AlarmRingingService : Service() {
    private var player: MediaPlayer? = null
    private var ringtoneFile: File? = null
    private var vibrator: Vibrator? = null
    private var playbackWakeLock: PowerManager.WakeLock? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        acquirePlaybackWakeLock()
        val alarm = JSONObject(intent?.getStringExtra("alarm_json") ?: "{}")
        val label = alarm.optString("label", "Alarm").ifBlank { "Alarm" }
        val notificationManager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notificationManager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "Alarms",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Scheduled alarm alerts"
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    setSound(null, null)
                }
            )
        }

        val openApp = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java).apply {
                setFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                putExtra("alarm_json", intent?.getStringExtra("alarm_json"))
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val notificationBuilder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val notification = notificationBuilder
            .setSmallIcon(R.drawable.ic_alarm_notification)
            .setContentTitle(label)
            .setContentText("Your alarm is ringing. Tap to complete the wake-up challenge.")
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setFullScreenIntent(openApp, true)
            .setContentIntent(openApp)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        startRingtone(
            alarm.optString("sound", "Cheerful Morning"),
            alarm.optString("sound_uri", ""),
            alarm.optDouble("volume", 0.85).toFloat()
        )
        if (alarm.optBoolean("vibrate", true)) startVibration()
        return START_STICKY
    }

    override fun onDestroy() {
        stopRingtonePlayback()
        vibrator?.cancel()
        vibrator = null
        playbackWakeLock?.let { lock ->
            if (lock.isHeld) lock.release()
        }
        playbackWakeLock = null
        super.onDestroy()
    }

    private fun stopRingtonePlayback() {
        player?.run {
            setOnPreparedListener(null)
            setOnErrorListener(null)
            if (isPlaying) stop()
            release()
        }
        player = null
        ringtoneFile?.delete()
        ringtoneFile = null
        playbackWakeLock?.let { lock ->
            if (lock.isHeld) lock.release()
        }
        playbackWakeLock = null
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun startRingtone(sound: String, soundUri: String, volume: Float) {
        if (player != null) return
        val deviceContext = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            createDeviceProtectedStorageContext()
        } else {
            this
        }
        val customFile = soundUri.takeIf { it.isNotBlank() }?.let { path ->
            val original = File(path)
            if (original.isFile) original else {
                File(File(deviceContext.filesDir, "ringtones"), original.name)
                    .takeIf { it.isFile }
            }
        }
        val audioPath = if (customFile?.isFile == true) {
            customFile.absolutePath
        } else {
            val file = File(deviceContext.cacheDir, "scheduled-alarm.wav")
            FileOutputStream(file).use { it.write(generateWav(sound)) }
            ringtoneFile = file
            file.absolutePath
        }

        try {
            player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                isLooping = true
                setVolume(volume.coerceIn(0f, 1f), volume.coerceIn(0f, 1f))
                setDataSource(audioPath)
                setOnPreparedListener { it.start() }
                setOnErrorListener { failedPlayer, what, extra ->
                    Log.e("AlarmRingingService", "Alarm playback failed ($what, $extra)")
                    failedPlayer.release()
                    player = null
                    if (customFile?.isFile == true) {
                        startRingtone(sound, "", volume)
                    }
                    true
                }
                prepareAsync()
            }
        } catch (error: Exception) {
            Log.e("AlarmRingingService", "Could not start alarm playback", error)
            player?.release()
            player = null
            if (customFile?.isFile == true) {
                startRingtone(sound, "", volume)
            }
        }
    }

    private fun acquirePlaybackWakeLock() {
        val lock = playbackWakeLock ?: (getSystemService(POWER_SERVICE) as PowerManager)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "u_up_mobile:AlarmRinging")
            .also { playbackWakeLock = it }
        if (!lock.isHeld) lock.acquire(10 * 60 * 1000L)
    }

    private fun generateWav(soundName: String): ByteArray {
        val sampleRate = 22050
        val sampleCount = (sampleRate * 2.5).toInt()
        val bytes = ByteBuffer.allocate(44 + sampleCount * 2).order(ByteOrder.LITTLE_ENDIAN)
        bytes.put("RIFF".toByteArray())
        bytes.putInt(36 + sampleCount * 2)
        bytes.put("WAVE".toByteArray())
        bytes.put("fmt ".toByteArray())
        bytes.putInt(16)
        bytes.putShort(1)
        bytes.putShort(1)
        bytes.putInt(sampleRate)
        bytes.putInt(sampleRate * 2)
        bytes.putShort(2)
        bytes.putShort(16)
        bytes.put("data".toByteArray())
        bytes.putInt(sampleCount * 2)

        val chimeFrequencies = doubleArrayOf(523.25, 659.25, 783.99, 1046.50)
        val morningFrequencies = doubleArrayOf(523.25, 659.25, 783.99, 987.77, 1046.50)
        for (index in 0 until sampleCount) {
            val time = index.toDouble() / sampleRate
            val sample = when {
                soundName.contains("Radar") -> {
                    val cycle = time % 0.8
                    when {
                        cycle < 0.15 -> sin(2 * PI * 880 * time) * (1 - cycle / 0.15)
                        cycle in 0.2..<0.35 ->
                            sin(2 * PI * 1174 * time) * (1 - (cycle - 0.2) / 0.15)
                        else -> 0.0
                    }
                }
                soundName.contains("Chimes") -> {
                    val noteIndex = ((time / 0.6) % chimeFrequencies.size).toInt()
                    val noteTime = time % 0.6
                    sin(2 * PI * chimeFrequencies[noteIndex] * noteTime) * exp(-3.0 * noteTime)
                }
                else -> {
                    val noteIndex = ((time / 0.35) % morningFrequencies.size).toInt()
                    val noteTime = time % 0.35
                    val frequency = morningFrequencies[noteIndex]
                    val envelope = exp(-3.5 * noteTime)
                    (sin(2 * PI * frequency * noteTime) +
                        0.3 * sin(2 * PI * frequency * 2 * noteTime)) * envelope
                }
            }
            val sampleValue = (sample * 24000).toInt().coerceIn(-32768, 32767)
            bytes.putShort(sampleValue.toShort())
        }
        return bytes.array()
    }

    private fun startVibration() {
        try {
            vibrator = getSystemService(Vibrator::class.java)
            val pattern = longArrayOf(0, 700, 500)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0))
            } else {
                @Suppress("DEPRECATION")
                vibrator?.vibrate(pattern, 0)
            }
        } catch (error: SecurityException) {
            Log.e("AlarmRingingService", "Vibration permission is unavailable", error)
        }
    }

    companion object {
        private const val CHANNEL_ID = "scheduled_alarm_channel"
        private const val NOTIFICATION_ID = 7102
    }
}
