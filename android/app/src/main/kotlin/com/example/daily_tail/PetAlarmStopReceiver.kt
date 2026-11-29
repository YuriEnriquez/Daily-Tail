package com.example.daily_tail

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PetAlarmStopReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == PetAlarmService.ACTION_MARK_COMPLETED) {
            val reminderId = intent.getStringExtra("reminder_id").orEmpty()
            if (reminderId.isNotBlank()) {
                val prefs = context.getSharedPreferences("daily_tail_alarms", Context.MODE_PRIVATE)
                val pending = prefs.getStringSet("pending_completions", emptySet())
                    .orEmpty().toMutableSet()
                pending.add(reminderId)
                prefs.edit().putStringSet("pending_completions", pending).apply()
            }
            val alarmId = intent.getIntExtra("alarm_id", -1)
            if (alarmId >= 0) {
                context.getSharedPreferences("daily_tail_alarms", Context.MODE_PRIVATE).edit()
                    .remove("alarm.$alarmId.due")
                    .remove("alarm.$alarmId.title")
                    .remove("alarm.$alarmId.pet")
                    .remove("alarm.$alarmId.reminderId")
                    .remove("alarm.$alarmId.sound")
                    .remove("alarm.$alarmId.intensity")
                    .apply()
            }
        }
        context.stopService(Intent(context, PetAlarmService::class.java))
        if (intent.action == PetAlarmService.ACTION_MARK_COMPLETED) {
            context.packageManager.getLaunchIntentForPackage(context.packageName)?.let { launch ->
                launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                context.startActivity(launch)
            }
        }
    }
}
