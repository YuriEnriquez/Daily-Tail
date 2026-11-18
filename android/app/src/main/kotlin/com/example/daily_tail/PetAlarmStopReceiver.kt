package com.example.daily_tail

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PetAlarmStopReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        context.stopService(Intent(context, PetAlarmService::class.java))
    }
}
