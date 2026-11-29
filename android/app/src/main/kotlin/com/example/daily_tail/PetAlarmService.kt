package com.example.daily_tail

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat
import java.io.File

class PetAlarmService : Service() {
    private var player: MediaPlayer? = null
    private var vibrator: Vibrator? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }
        val title = intent?.getStringExtra("title")?.takeIf { it.isNotBlank() } ?: "Pet reminder"
        val alarmId = intent?.getIntExtra("alarm_id", -1) ?: -1
        val pet = intent?.getStringExtra("pet")?.takeIf { it.isNotBlank() }
        val reminderId = intent?.getStringExtra("reminder_id") ?: ""
        val sound = intent?.getStringExtra("sound") ?: "default"
        val intensity = intent?.getStringExtra("intensity") ?: "normal"
        val vibrate = intent?.getBooleanExtra("vibrate", true) ?: true
        startForeground(NOTIFICATION_ID, buildNotification(title, pet, reminderId, alarmId))
        startRinging(sound, intensity, vibrate)
        return START_NOT_STICKY
    }

    private fun buildNotification(title: String, pet: String?, reminderId: String, alarmId: Int): Notification {
        val channelId = "daily_tail_ringing_alarm"
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && manager.getNotificationChannel(channelId) == null) {
            manager.createNotificationChannel(
                NotificationChannel(channelId, "Ringing pet alarms", NotificationManager.IMPORTANCE_HIGH).apply {
                    setSound(null, null)
                    setBypassDnd(false)
                    description = "Ongoing alarm controls for Daily Tail reminders"
                },
            )
        }
        val stopIntent = Intent(this, PetAlarmStopReceiver::class.java).apply {
            action = ACTION_STOP
        }
        val stopPending = PendingIntent.getBroadcast(
            this,
            7001,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0),
        )
        val openIntent = packageManager.getLaunchIntentForPackage(packageName)
        val contentPending = openIntent?.let {
            PendingIntent.getActivity(
                this,
                7002,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0),
            )
        }
        val completedIntent = Intent(this, PetAlarmStopReceiver::class.java).apply {
            action = ACTION_MARK_COMPLETED
            putExtra("reminder_id", reminderId)
            putExtra("alarm_id", alarmId)
        }
        val completedPending = PendingIntent.getBroadcast(
            this,
            7004,
            completedIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0),
        )
        return NotificationCompat.Builder(this, channelId)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(if (pet == null) "Reminder: $title" else "$pet · $title")
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(contentPending)
            .addAction(0, "Mark completed", completedPending)
            .addAction(0, "Stop alarm", stopPending)
            .build()
    }

    private fun startRinging(sound: String, intensity: String, vibrate: Boolean) {
        player?.release()
        player = null
        if (vibrate) {
            startVibrating()
        }
        if (sound == "silent") return
        val uri = if (sound.startsWith("custom:")) {
            val rawName = sound.removePrefix("custom:")
            val resourceId = resources.getIdentifier(rawName, "raw", packageName)
            if (resourceId == 0) return
            Uri.parse("android.resource://$packageName/$resourceId")
        } else if (sound == "default" || sound.isBlank()) {
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        } else if (sound.startsWith("/") || sound.startsWith("file://")) {
            val path = if (sound.startsWith("file://")) Uri.parse(sound).path ?: sound.removePrefix("file://") else sound
            val file = File(path)
            if (!file.exists()) return
            Uri.fromFile(file)
        } else {
            Uri.parse(sound)
        } ?: return
        try {
            val volume = intensity.toFloatOrNull() ?: when (intensity) {
                "quiet" -> 0.35f
                "loud" -> 1.0f
                else -> 0.72f
            }
            player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
                setDataSource(this@PetAlarmService, uri)
                isLooping = true
                setVolume(volume, volume)
                setOnPreparedListener { it.start() }
                prepareAsync()
            }
        } catch (_: Exception) {
            player?.release()
            player = null
        }
    }

    private fun startVibrating() {
        stopVibrating()
        try {
            vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                manager?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
            val pattern = longArrayOf(0, 600, 400)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0))
            } else {
                @Suppress("DEPRECATION")
                vibrator?.vibrate(pattern, 0)
            }
        } catch (_: Exception) {}
    }

    private fun stopVibrating() {
        try {
            vibrator?.cancel()
        } catch (_: Exception) {}
        vibrator = null
    }

    override fun onDestroy() {
        stopVibrating()
        player?.stopSafely()
        player?.release()
        player = null
        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(NOTIFICATION_ID)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun MediaPlayer.stopSafely() {
        try { stop() } catch (_: IllegalStateException) { }
    }

    companion object {
        const val ACTION_START = "com.example.daily_tail.START_PET_ALARM"
        const val ACTION_STOP = "com.example.daily_tail.STOP_PET_ALARM"
        const val ACTION_MARK_COMPLETED = "com.example.daily_tail.MARK_REMINDER_COMPLETED"
        private const val NOTIFICATION_ID = 7003
    }
}
