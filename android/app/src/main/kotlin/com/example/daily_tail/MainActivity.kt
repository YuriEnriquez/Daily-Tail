package com.example.daily_tail

import android.content.Intent
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.os.Build
import android.media.RingtoneManager
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "daily_tail/reminders"
    private val ringtoneRequestCode = 5017
    private var ringtoneResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "scheduleAlarm") {
                    val args = call.arguments as? Map<*, *>
                    val id = (args?.get("id") as? Number)?.toInt()
                    val due = (args?.get("due") as? Number)?.toLong()
                    if (id == null || due == null) {
                        result.error("invalid_alarm", "Alarm details are missing.", null)
                        return@setMethodCallHandler
                    }
                    scheduleAlarm(id, due, args)
                    result.success(null)
                    return@setMethodCallHandler
                }
                if (call.method == "cancelAlarm") {
                    val args = call.arguments as? Map<*, *>
                    val id = (args?.get("id") as? Number)?.toInt()
                    if (id != null) cancelAlarm(id)
                    result.success(null)
                    return@setMethodCallHandler
                }
                if (call.method != "pickRingtone") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                if (ringtoneResult != null) {
                    result.error("picker_open", "The sound picker is already open.", null)
                    return@setMethodCallHandler
                }
                ringtoneResult = result
                val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                    putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALARM)
                    putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Choose reminder sound")
                    putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, true)
                    putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                }
                startActivityForResult(intent, ringtoneRequestCode)
            }
    }

    private fun alarmPendingIntent(id: Int, extras: Map<*, *>? = null): PendingIntent {
        val intent = Intent(this, PetAlarmReceiver::class.java).apply {
            action = "com.example.daily_tail.PET_ALARM"
            putExtra("alarm_id", id)
            if (extras != null) {
                putExtra("title", extras["title"]?.toString() ?: "Pet reminder")
                putExtra("pet", extras["pet"]?.toString() ?: "")
                putExtra("sound", extras["sound"]?.toString() ?: "default")
                putExtra("intensity", extras["intensity"]?.toString() ?: "normal")
            }
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        return PendingIntent.getBroadcast(this, id, intent, flags)
    }

    private fun scheduleAlarm(id: Int, due: Long, extras: Map<*, *>?) {
        getSharedPreferences("daily_tail_alarms", Context.MODE_PRIVATE).edit()
            .putLong("alarm.$id.due", due)
            .putString("alarm.$id.title", extras?.get("title")?.toString() ?: "Pet reminder")
            .putString("alarm.$id.pet", extras?.get("pet")?.toString() ?: "")
            .putString("alarm.$id.sound", extras?.get("sound")?.toString() ?: "default")
            .putString("alarm.$id.intensity", extras?.get("intensity")?.toString() ?: "normal")
            .apply()
        val manager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pending = alarmPendingIntent(id, extras)
        val showApp = PendingIntent.getActivity(
            this,
            id,
            packageManager.getLaunchIntentForPackage(packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0),
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms())) {
            manager.setAlarmClock(AlarmManager.AlarmClockInfo(due, showApp), pending)
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, due, pending)
        } else {
            manager.setExact(AlarmManager.RTC_WAKEUP, due, pending)
        }
    }

    private fun cancelAlarm(id: Int) {
        val manager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        manager.cancel(alarmPendingIntent(id))
        getSharedPreferences("daily_tail_alarms", Context.MODE_PRIVATE).edit()
            .remove("alarm.$id.due")
            .remove("alarm.$id.title")
            .remove("alarm.$id.pet")
            .remove("alarm.$id.sound")
            .remove("alarm.$id.intensity")
            .apply()
    }

    @Deprecated("Deprecated by Android; retained for Flutter's activity result flow")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != ringtoneRequestCode) return
        val result = ringtoneResult ?: return
        ringtoneResult = null
        if (resultCode != RESULT_OK) {
            result.success(null)
            return
        }
        val selected = data?.getParcelableExtra<Uri>(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
        result.success(selected?.toString() ?: "silent")
    }
}
