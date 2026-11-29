package com.example.daily_tail

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.app.AlarmManager
import android.app.PendingIntent

class PetAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            restoreScheduledAlarms(context)
            return
        }
        val service = Intent(context, PetAlarmService::class.java).apply {
            action = PetAlarmService.ACTION_START
            putExtras(intent)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(service)
        } else {
            context.startService(service)
        }
    }

    private fun restoreScheduledAlarms(context: Context) {
        val prefs = context.getSharedPreferences("daily_tail_alarms", Context.MODE_PRIVATE)
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()
        val ids = prefs.all.keys
            .filter { it.startsWith("alarm.") && it.endsWith(".due") }
            .mapNotNull { it.removePrefix("alarm.").removeSuffix(".due").toIntOrNull() }
        for (id in ids) {
            val due = prefs.getLong("alarm.$id.due", 0L)
            if (due <= now) continue
            val alarm = Intent(context, PetAlarmReceiver::class.java).apply {
                action = "com.example.daily_tail.PET_ALARM"
                putExtra("alarm_id", id)
                putExtra("title", prefs.getString("alarm.$id.title", "Pet reminder"))
                putExtra("pet", prefs.getString("alarm.$id.pet", ""))
                putExtra("reminder_id", prefs.getString("alarm.$id.reminderId", ""))
                putExtra("sound", prefs.getString("alarm.$id.sound", "default"))
                putExtra("intensity", prefs.getString("alarm.$id.intensity", "normal"))
                putExtra("vibrate", prefs.getBoolean("alarm.$id.vibrate", true))
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            val pending = PendingIntent.getBroadcast(context, id, alarm, flags)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms())) {
                manager.setAlarmClock(AlarmManager.AlarmClockInfo(due, null), pending)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, due, pending)
            } else {
                manager.setExact(AlarmManager.RTC_WAKEUP, due, pending)
            }
        }
    }
}
