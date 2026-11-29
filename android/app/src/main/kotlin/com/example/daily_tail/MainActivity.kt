package com.example.daily_tail

import android.Manifest
import android.content.Intent
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.media.RingtoneManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.net.Uri
import android.provider.OpenableColumns
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val channelName = "daily_tail/reminders"
    private val walkChannelName = "daily_tail/walk_tracker"
    private var walkChannel: MethodChannel? = null
    private val ringtoneRequestCode = 5017
    private val audioPickerRequestCode = 5018
    private val recordPermissionRequestCode = 5019

    private var ringtoneResult: MethodChannel.Result? = null
    private var audioPickerResult: MethodChannel.Result? = null
    private var recordPermissionResult: MethodChannel.Result? = null

    private var previewPlayer: MediaPlayer? = null
    private var mediaRecorder: MediaRecorder? = null
    private var currentRecordingPath: String? = null

    override fun onDestroy() {
        WalkTrackerService.stateListener = null
        stopPreviewSound()
        try {
            mediaRecorder?.release()
        } catch (_: Exception) {}
        mediaRecorder = null
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleAlarm" -> {
                        val args = call.arguments as? Map<*, *>
                        val id = (args?.get("id") as? Number)?.toInt()
                        val due = (args?.get("due") as? Number)?.toLong()
                        if (id == null || due == null) {
                            result.error("invalid_alarm", "Alarm details are missing.", null)
                            return@setMethodCallHandler
                        }
                        scheduleAlarm(id, due, args)
                        result.success(null)
                    }
                    "cancelAlarm" -> {
                        val args = call.arguments as? Map<*, *>
                        val id = (args?.get("id") as? Number)?.toInt()
                        if (id != null) cancelAlarm(id)
                        result.success(null)
                    }
                    "previewSound" -> {
                        val args = call.arguments as? Map<*, *>
                        previewSound(
                            args?.get("sound")?.toString() ?: "default",
                            args?.get("intensity")?.toString() ?: "normal",
                        )
                        result.success(null)
                    }
                    "stopPreviewSound" -> {
                        stopPreviewSound()
                        result.success(null)
                    }
                    "takePendingAlarmCompletions" -> {
                        val prefs = getSharedPreferences("daily_tail_alarms", Context.MODE_PRIVATE)
                        val ids = prefs.getStringSet("pending_completions", emptySet()).orEmpty().toList()
                        prefs.edit().remove("pending_completions").apply()
                        result.success(ids)
                    }
                    "pickRingtone" -> {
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
                    "pickAudioFile" -> {
                        if (audioPickerResult != null) {
                            result.error("picker_open", "Audio picker already open.", null)
                            return@setMethodCallHandler
                        }
                        audioPickerResult = result
                        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                            type = "audio/*"
                            addCategory(Intent.CATEGORY_OPENABLE)
                        }
                        startActivityForResult(Intent.createChooser(intent, "Choose audio alarm"), audioPickerRequestCode)
                    }
                    "checkRecordPermission" -> {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.RECORD_AUDIO,
                        ) == PackageManager.PERMISSION_GRANTED
                        result.success(granted)
                    }
                    "requestRecordPermission" -> {
                        if (ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.RECORD_AUDIO,
                            ) == PackageManager.PERMISSION_GRANTED
                        ) {
                            result.success(true)
                        } else {
                            recordPermissionResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.RECORD_AUDIO),
                                recordPermissionRequestCode,
                            )
                        }
                    }
                    "startRecording" -> {
                        try {
                            val dir = File(filesDir, "recorded_alarms").apply { mkdirs() }
                            val file = File(dir, "rec_${System.currentTimeMillis()}.m4a")
                            currentRecordingPath = file.absolutePath
                            mediaRecorder?.release()
                            mediaRecorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                                MediaRecorder(this)
                            } else {
                                @Suppress("DEPRECATION")
                                MediaRecorder()
                            }.apply {
                                setAudioSource(MediaRecorder.AudioSource.MIC)
                                setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                                setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
                                setOutputFile(file.absolutePath)
                                prepare()
                                start()
                            }
                            result.success(file.absolutePath)
                        } catch (e: Exception) {
                            currentRecordingPath = null
                            result.error("record_error", e.message, null)
                        }
                    }
                    "stopRecording" -> {
                        try {
                            mediaRecorder?.apply {
                                stop()
                                release()
                            }
                            mediaRecorder = null
                            result.success(currentRecordingPath)
                        } catch (e: Exception) {
                            mediaRecorder = null
                            result.error("record_stop_error", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        walkChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, walkChannelName).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "startWalk" -> {
                        val args = call.arguments as? Map<*, *>
                        val petName = args?.get("petName")?.toString()?.trim().orEmpty()
                        val intent = Intent(this, WalkTrackerService::class.java).apply {
                            action = WalkTrackerService.ACTION_START
                            putExtra(WalkTrackerService.EXTRA_PET_NAME, petName)
                        }
                        ContextCompat.startForegroundService(this, intent)
                        result.success(true)
                    }
                    "pauseWalk" -> {
                        val intent = Intent(this, WalkTrackerService::class.java).apply {
                            action = WalkTrackerService.ACTION_PAUSE
                        }
                        if (WalkTrackerService.hasActiveWalk) {
                            ContextCompat.startForegroundService(this, intent)
                        }
                        result.success(true)
                    }
                    "resumeWalk" -> {
                        val intent = Intent(this, WalkTrackerService::class.java).apply {
                            action = WalkTrackerService.ACTION_RESUME
                        }
                        ContextCompat.startForegroundService(this, intent)
                        result.success(true)
                    }
                    "finishWalk" -> {
                        if (WalkTrackerService.hasActiveWalk) {
                            val intent = Intent(this, WalkTrackerService::class.java).apply {
                                action = WalkTrackerService.ACTION_FINISH
                            }
                            startService(intent)
                        } else {
                            WalkTrackerService.resetState()
                        }
                        result.success(true)
                    }
                    "getWalkState" -> {
                        result.success(WalkTrackerService.getStateMap())
                    }
                    else -> result.notImplemented()
                }
            }
        }

        WalkTrackerService.stateListener = { state ->
            walkChannel?.invokeMethod("onWalkState", state)
        }
    }

    private fun alarmPendingIntent(id: Int, extras: Map<*, *>? = null): PendingIntent {
        val intent = Intent(this, PetAlarmReceiver::class.java).apply {
            action = "com.example.daily_tail.PET_ALARM"
            putExtra("alarm_id", id)
            if (extras != null) {
                putExtra("title", extras["title"]?.toString() ?: "Pet reminder")
                putExtra("pet", extras["pet"]?.toString() ?: "")
                putExtra("reminder_id", extras["reminderId"]?.toString() ?: "")
                putExtra("sound", extras["sound"]?.toString() ?: "default")
                putExtra("intensity", extras["intensity"]?.toString() ?: "normal")
                putExtra("vibrate", extras["vibrate"] as? Boolean ?: true)
            }
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        return PendingIntent.getBroadcast(this, id, intent, flags)
    }

    private fun scheduleAlarm(id: Int, due: Long, extras: Map<*, *>?) {
        val vibrate = extras?.get("vibrate") as? Boolean ?: true
        getSharedPreferences("daily_tail_alarms", Context.MODE_PRIVATE).edit()
            .putLong("alarm.$id.due", due)
            .putString("alarm.$id.title", extras?.get("title")?.toString() ?: "Pet reminder")
            .putString("alarm.$id.pet", extras?.get("pet")?.toString() ?: "")
            .putString("alarm.$id.reminderId", extras?.get("reminderId")?.toString() ?: "")
            .putString("alarm.$id.sound", extras?.get("sound")?.toString() ?: "default")
            .putString("alarm.$id.intensity", extras?.get("intensity")?.toString() ?: "normal")
            .putBoolean("alarm.$id.vibrate", vibrate)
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
            .remove("alarm.$id.reminderId")
            .remove("alarm.$id.sound")
            .remove("alarm.$id.intensity")
            .remove("alarm.$id.vibrate")
            .apply()
    }

    private fun previewSound(sound: String, intensity: String) {
        stopPreviewSound()
        if (sound == "silent") return
        val uri = if (sound.startsWith("custom:")) {
            val resourceId = resources.getIdentifier(sound.removePrefix("custom:"), "raw", packageName)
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
            previewPlayer = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
                setDataSource(this@MainActivity, uri)
                val volume = intensity.toFloatOrNull() ?: when (intensity) {
                    "quiet" -> 0.35f
                    "loud" -> 1.0f
                    else -> 0.72f
                }
                setVolume(volume, volume)
                setOnPreparedListener { it.start() }
                setOnCompletionListener { stopPreviewSound() }
                prepareAsync()
            }
        } catch (_: Exception) {
            stopPreviewSound()
        }
    }

    private fun stopPreviewSound() {
        previewPlayer?.let { player ->
            try { player.stop() } catch (_: IllegalStateException) { }
            player.release()
        }
        previewPlayer = null
    }

    @Deprecated("Deprecated by Android; retained for Flutter's activity result flow")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == ringtoneRequestCode) {
            val result = ringtoneResult ?: return
            ringtoneResult = null
            if (resultCode != RESULT_OK) {
                result.success(null)
                return
            }
            val selected = data?.getParcelableExtra<Uri>(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
            result.success(selected?.toString() ?: "silent")
            return
        }
        if (requestCode == audioPickerRequestCode) {
            val result = audioPickerResult ?: return
            audioPickerResult = null
            val uri = data?.data
            if (resultCode != RESULT_OK || uri == null) {
                result.success(null)
                return
            }
            try {
                var fileName = "Audio_${System.currentTimeMillis()}.mp3"
                contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                        if (nameIndex >= 0) {
                            val n = cursor.getString(nameIndex)
                            if (!n.isNullOrBlank()) fileName = n
                        }
                    }
                }
                val mediaDir = File(filesDir, "custom_media").apply { mkdirs() }
                val destFile = File(mediaDir, "${System.currentTimeMillis()}_$fileName")
                contentResolver.openInputStream(uri)?.use { inStream ->
                    FileOutputStream(destFile).use { outStream ->
                        inStream.copyTo(outStream)
                    }
                }
                result.success(mapOf(
                    "path" to destFile.absolutePath,
                    "uri" to Uri.fromFile(destFile).toString(),
                    "name" to fileName,
                ))
            } catch (e: Exception) {
                result.error("audio_pick_failed", e.message, null)
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == recordPermissionRequestCode) {
            val res = recordPermissionResult ?: return
            recordPermissionResult = null
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            res.success(granted)
        }
    }
}
