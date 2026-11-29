package com.example.daily_tail

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import java.util.Locale
import kotlin.math.max

class WalkTrackerService : Service(), LocationListener {

    companion object {
        const val CHANNEL_ID = "daily_tail_walk_tracker"
        const val NOTIFICATION_ID = 42001

        const val ACTION_START = "com.example.daily_tail.walk.START"
        const val ACTION_PAUSE = "com.example.daily_tail.walk.PAUSE"
        const val ACTION_RESUME = "com.example.daily_tail.walk.RESUME"
        const val ACTION_FINISH = "com.example.daily_tail.walk.FINISH"
        const val EXTRA_PET_NAME = "petName"

        @Volatile
        var hasActiveWalk: Boolean = false
            private set

        @Volatile
        var isWalking: Boolean = false
            private set

        @Volatile
        var petName: String = ""
            private set

        @Volatile
        var accumulatedMs: Long = 0L
            private set

        @Volatile
        var segmentStartElapsedMs: Long = 0L
            private set

        @Volatile
        var distanceMeters: Double = 0.0
            private set

        @Volatile
        var currentSpeedKmh: Double = 0.0
            private set

        @Volatile
        var lastAccuracyMeters: Double? = null
            private set

        private val routePoints = mutableListOf<Pair<Double, Double>>()
        private var lastAcceptedLocation: Location? = null
        private var smoothedLat: Double? = null
        private var smoothedLon: Double? = null

        var stateListener: ((Map<String, Any?>) -> Unit)? = null

        fun getSecondsWalked(): Int {
            val runningMs = if (isWalking && segmentStartElapsedMs > 0L) {
                (SystemClock.elapsedRealtime() - segmentStartElapsedMs).coerceAtLeast(0L)
            } else {
                0L
            }
            return ((accumulatedMs + runningMs) / 1000L).toInt()
        }

        fun getStateMap(): Map<String, Any?> {
            val pointsCopy: List<Map<String, Double>> = synchronized(routePoints) {
                routePoints.map { mapOf("lat" to it.first, "lng" to it.second) }
            }
            return mapOf(
                "hasActiveWalk" to hasActiveWalk,
                "isWalking" to isWalking,
                "petName" to petName,
                "secondsWalked" to getSecondsWalked(),
                "distanceKm" to (distanceMeters / 1000.0),
                "currentSpeedKmh" to currentSpeedKmh,
                "accuracyMeters" to lastAccuracyMeters,
                "points" to pointsCopy
            )
        }

        fun resetState() {
            hasActiveWalk = false
            isWalking = false
            petName = ""
            accumulatedMs = 0L
            segmentStartElapsedMs = 0L
            distanceMeters = 0.0
            currentSpeedKmh = 0.0
            lastAccuracyMeters = null
            lastAcceptedLocation = null
            smoothedLat = null
            smoothedLon = null
            synchronized(routePoints) {
                routePoints.clear()
            }
        }
    }

    private lateinit var locationManager: LocationManager
    private var wakeLock: PowerManager.WakeLock? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var isForegroundStarted = false

    private val tickRunnable = object : Runnable {
        override fun run() {
            if (!isWalking) return
            updateNotification()
            notifyListener()
            mainHandler.postDelayed(this, 1000L)
        }
    }

    override fun onCreate() {
        super.onCreate()
        locationManager = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> {
                val requestedPet = intent.getStringExtra(EXTRA_PET_NAME)?.trim().orEmpty()
                if (!hasActiveWalk) {
                    resetState()
                    hasActiveWalk = true
                    petName = requestedPet
                } else if (requestedPet.isNotEmpty()) {
                    petName = requestedPet
                }
                resumeTracking()
            }
            ACTION_RESUME -> {
                if (!hasActiveWalk) {
                    hasActiveWalk = true
                }
                resumeTracking()
            }
            ACTION_PAUSE -> {
                pauseTracking()
            }
            ACTION_FINISH -> {
                finishTracking()
            }
            else -> {
                if (hasActiveWalk) {
                    ensureForeground()
                    if (isWalking) {
                        startLocationUpdates()
                        scheduleTick()
                    }
                } else {
                    stopSelf()
                }
            }
        }
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        stopLocationUpdates()
        mainHandler.removeCallbacks(tickRunnable)
        releaseWakeLock()
        super.onDestroy()
    }

    private fun resumeTracking() {
        if (isWalking) {
            ensureForeground()
            updateNotification()
            notifyListener()
            return
        }
        isWalking = true
        segmentStartElapsedMs = SystemClock.elapsedRealtime()
        acquireWakeLock()
        ensureForeground()
        startLocationUpdates()
        scheduleTick()
        updateNotification()
        notifyListener()
    }

    private fun pauseTracking() {
        if (isWalking && segmentStartElapsedMs > 0L) {
            accumulatedMs += (SystemClock.elapsedRealtime() - segmentStartElapsedMs).coerceAtLeast(0L)
        }
        isWalking = false
        segmentStartElapsedMs = 0L
        currentSpeedKmh = 0.0
        // Clear anchor so resuming after a pause never draws a jump line.
        lastAcceptedLocation = null
        smoothedLat = null
        smoothedLon = null

        mainHandler.removeCallbacks(tickRunnable)
        stopLocationUpdates()
        releaseWakeLock()
        ensureForeground()
        updateNotification()
        notifyListener()
    }

    private fun finishTracking() {
        mainHandler.removeCallbacks(tickRunnable)
        stopLocationUpdates()
        releaseWakeLock()
        resetState()
        notifyListener()
        isForegroundStarted = false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    private fun scheduleTick() {
        mainHandler.removeCallbacks(tickRunnable)
        mainHandler.postDelayed(tickRunnable, 1000L)
    }

    private fun ensureForeground() {
        val notification = buildNotification()
        if (!isForegroundStarted) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            isForegroundStarted = true
        }
    }

    private fun startLocationUpdates() {
        val fineGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        val coarseGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED

        if (!fineGranted && !coarseGranted) return

        try {
            locationManager.removeUpdates(this)
            if (locationManager.isProviderEnabled(LocationManager.GPS_PROVIDER)) {
                locationManager.requestLocationUpdates(
                    LocationManager.GPS_PROVIDER,
                    1500L,
                    2f,
                    this,
                    Looper.getMainLooper()
                )
            }
            if (locationManager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)) {
                locationManager.requestLocationUpdates(
                    LocationManager.NETWORK_PROVIDER,
                    4000L,
                    5f,
                    this,
                    Looper.getMainLooper()
                )
            }
        } catch (_: SecurityException) {
        } catch (_: Exception) {
        }
    }

    private fun stopLocationUpdates() {
        try {
            locationManager.removeUpdates(this)
        } catch (_: Exception) {
        }
    }

    override fun onLocationChanged(location: Location) {
        if (!isWalking) return

        val accuracy = if (location.hasAccuracy()) location.accuracy.toDouble() else 12.0
        if (accuracy > 25.0) return

        lastAccuracyMeters = accuracy

        val prevAccepted = lastAcceptedLocation
        if (prevAccepted == null) {
            lastAcceptedLocation = location
            smoothedLat = location.latitude
            smoothedLon = location.longitude
            synchronized(routePoints) {
                routePoints.add(Pair(location.latitude, location.longitude))
            }
            currentSpeedKmh = if (location.hasSpeed() && location.speed >= 0f) {
                (location.speed * 3.6).coerceIn(0.0, 25.0)
            } else {
                0.0
            }
            updateNotification()
            notifyListener()
            return
        }

        val rawMeters = prevAccepted.distanceTo(location).toDouble()
        val elapsedSeconds = ((location.time - prevAccepted.time).coerceAtLeast(1L)) / 1000.0
        val minStepMeters = max(5.0, accuracy * 0.55)
        if (rawMeters < minStepMeters) return

        val impliedMps = rawMeters / elapsedSeconds
        if (impliedMps > 6.5 || rawMeters > 120.0) return

        if (location.hasSpeed() && location.speed >= 0f && location.speed < 0.28f && rawMeters < 12.0) {
            return
        }

        val alpha = (1.0 - (accuracy / 40.0)).coerceIn(0.45, 0.85)
        val anchorLat = smoothedLat ?: prevAccepted.latitude
        val anchorLon = smoothedLon ?: prevAccepted.longitude
        val nextLat = anchorLat + alpha * (location.latitude - anchorLat)
        val nextLon = anchorLon + alpha * (location.longitude - anchorLon)

        val results = FloatArray(1)
        Location.distanceBetween(anchorLat, anchorLon, nextLat, nextLon, results)
        val stepMeters = results[0].toDouble()
        if (stepMeters < 2.0) return

        distanceMeters += stepMeters
        smoothedLat = nextLat
        smoothedLon = nextLon
        lastAcceptedLocation = location
        synchronized(routePoints) {
            routePoints.add(Pair(nextLat, nextLon))
        }

        val gpsSpeedKmh = if (location.hasSpeed() && location.speed > 0.25f) {
            location.speed * 3.6
        } else {
            (stepMeters / elapsedSeconds) * 3.6
        }
        currentSpeedKmh = gpsSpeedKmh.coerceIn(0.0, 25.0)

        updateNotification()
        notifyListener()
    }

    @Deprecated("Deprecated in Java")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
    override fun onProviderEnabled(provider: String) {}
    override fun onProviderDisabled(provider: String) {}

    private fun acquireWakeLock() {
        if (wakeLock?.isHeld == true) return
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "DailyTail::WalkTrackerWakeLock").apply {
            setReferenceCounted(false)
            acquire(6 * 60 * 60 * 1000L)
        }
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {
        }
        wakeLock = null
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Walk Tracker",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Live walk tracking status and pause/play controls"
                setShowBadge(false)
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val openPendingIntent = PendingIntent.getActivity(
            this,
            4201,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val toggleAction = if (isWalking) ACTION_PAUSE else ACTION_RESUME
        val toggleLabel = if (isWalking) "Pause" else "Play"
        val toggleIcon = if (isWalking) {
            android.R.drawable.ic_media_pause
        } else {
            android.R.drawable.ic_media_play
        }
        val toggleIntent = Intent(this, WalkTrackerService::class.java).apply {
            action = toggleAction
        }
        val togglePendingIntent = PendingIntent.getService(
            this,
            if (isWalking) 4202 else 4203,
            toggleIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val seconds = getSecondsWalked()
        val distanceKm = distanceMeters / 1000.0
        val avgSpeedKmh = if (seconds > 0) (distanceKm / (seconds / 3600.0)) else 0.0
        val labelPet = petName.ifBlank { "your pet" }
        val title = if (isWalking) "Walking $labelPet" else "Walk paused · $labelPet"
        val content = "${formatDuration(seconds)} · ${String.format(Locale.US, "%.2f", distanceKm)} km · ${String.format(Locale.US, "%.1f", avgSpeedKmh)} km/h"

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(content)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setCategory(NotificationCompat.CATEGORY_WORKOUT)
            .setContentIntent(openPendingIntent)
            .addAction(toggleIcon, toggleLabel, togglePendingIntent)
            .build()
    }

    private fun updateNotification() {
        val manager = getSystemService(NotificationManager::class.java)
        manager.notify(NOTIFICATION_ID, buildNotification())
    }

    private fun notifyListener() {
        val snapshot = getStateMap()
        mainHandler.post {
            stateListener?.invoke(snapshot)
        }
    }

    private fun formatDuration(totalSeconds: Int): String {
        val mins = totalSeconds / 60
        val secs = totalSeconds % 60
        return String.format(Locale.US, "%02d:%02d", mins, secs)
    }
}
