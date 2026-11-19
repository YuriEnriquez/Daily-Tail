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
import androidx.core.app.NotificationCompat

class PetAlarmService : Service() {
    private var player: MediaPlayer? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }
        val title = intent?.getStringExtra("title")?.takeIf { it.isNotBlank() } ?: "Pet reminder"
        val pet = intent?.getStringExtra("pet")?.takeIf { it.isNotBlank() }
        val sound = intent?.getStringExtra("sound") ?: "default"
        val intensity = intent?.getStringExtra("intensity") ?: "normal"
        startForeground(NOTIFICATION_ID, buildNotification(title, pet))
        startRinging(sound, intensity)
        return START_NOT_STICKY
    }

    private fun buildNotification(title: String, pet: String?): Notification {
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
        return NotificationCompat.Builder(this, channelId)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(if (pet == null) "Reminder: $title" else "$pet · $title")
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(contentPending)
            .addAction(0, "Stop alarm", stopPending)
            .build()
    }

    private fun startRinging(sound: String, intensity: String) {
        player?.release()
        player = null
        if (sound == "silent") return
        val uri = if (sound.startsWith("custom:")) {
            val rawName = sound.removePrefix("custom:")
            val resourceId = resources.getIdentifier(rawName, "raw", packageName)
            if (resourceId == 0) return
            Uri.parse("android.resource://$packageName/$resourceId")
        } else if (sound == "default" || sound.isBlank()) {
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        } else {
            Uri.parse(sound)
        } ?: return
        try {
            val volume = when (intensity) {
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

    override fun onDestroy() {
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
        private const val NOTIFICATION_ID = 7003
    }
}
