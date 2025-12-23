package com.company.app.location_tracking

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.os.Build
import android.os.IBinder
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import com.google.android.gms.location.*
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch
import kotlin.math.roundToInt

/**
 * Foreground service responsible for battery-optimized background location tracking.
 *
 * Uses FusedLocationProviderClient with balanced power accuracy,
 * adaptive intervals (2–5 minutes), and distance threshold to avoid redundant points.
 *
 * This service should be started only after successful employee login
 * and stopped on logout, via the Flutter MethodChannel bridge.
 */
class LocationTrackingService : Service() {

    companion object {
      const val CHANNEL_ID = "employee_location_tracking_channel"
      const val NOTIFICATION_ID = 1001
      const val EXTRA_EMPLOYEE_ID = "employee_id"
    }

    private lateinit var fusedLocationClient: FusedLocationProviderClient
    private lateinit var locationRequest: LocationRequest
    private var lastLocation: Location? = null
    private val serviceJob = Job()
    private val serviceScope = CoroutineScope(Dispatchers.IO + serviceJob)

    override fun onCreate() {
        super.onCreate()
        fusedLocationClient = LocationServices.getFusedLocationProviderClient(this)

        // Balanced power accuracy with 2–5 minute interval.
        locationRequest = LocationRequest.Builder(
            3 * 60 * 1000L // 3 minutes default
        ).apply {
            setMinUpdateIntervalMillis(2 * 60 * 1000L)
            setMaxUpdateDelayMillis(5 * 60 * 1000L)
            setPriority(Priority.PRIORITY_BALANCED_POWER_ACCURACY)
        }.build()

        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val employeeId = intent?.getStringExtra(EXTRA_EMPLOYEE_ID) ?: ""
        startForeground(NOTIFICATION_ID, buildNotification(employeeId))
        startLocationUpdates(employeeId)
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        super.onDestroy()
        stopLocationUpdates()
        serviceJob.cancel()
    }

    private fun startLocationUpdates(employeeId: String) {
        if (ActivityCompat.checkSelfPermission(
                this,
                Manifest.permission.ACCESS_FINE_LOCATION
            ) != PackageManager.PERMISSION_GRANTED &&
            ActivityCompat.checkSelfPermission(
                this,
                Manifest.permission.ACCESS_COARSE_LOCATION
            ) != PackageManager.PERMISSION_GRANTED
        ) {
            // Permissions must be granted from Flutter side before starting this service.
            stopSelf()
            return
        }

        fusedLocationClient.requestLocationUpdates(
            locationRequest,
            object : LocationCallback() {
                override fun onLocationResult(result: LocationResult) {
                    super.onLocationResult(result)
                    val location = result.lastLocation ?: return

                    // Distance-based filtering to avoid redundant points.
                    val last = lastLocation
                    lastLocation = location
                    if (last != null) {
                        val distance = last.distanceTo(location) // meters
                        if (distance < 30f) {
                            // Skip updates if employee hasn't moved at least 30 meters.
                            return
                        }
                    }

                    serviceScope.launch {
                        persistLocationPoint(location, employeeId)
                    }
                }
            },
            mainLooper
        )
    }

    private fun stopLocationUpdates() {
        fusedLocationClient.removeLocationUpdates(object : LocationCallback() {})
    }

    private fun persistLocationPoint(location: Location, employeeId: String) {
        // This is where you would persist to local SQLite (via Room or raw).
        // To keep this module decoupled, the actual DB schema is defined in Flutter.
        // A production app can either:
        // 1) Write to a small native table and expose points via MethodChannel, or
        // 2) Emit events over MethodChannel so Flutter can store in its own SQLite.
        //
        // Here we send the point to Flutter through a broadcast channel (see LocationTrackingChannel).
        LocationTrackingChannel.sendLocationUpdate(
            latitude = location.latitude,
            longitude = location.longitude,
            accuracy = location.accuracy.toDouble(),
            speed = if (location.hasSpeed()) location.speed.toDouble() else null,
            timestampMillis = location.time,
            employeeId = employeeId
        )
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Employee Location Tracking",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Background location tracking for employees"
                setShowBadge(false)
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(employeeId: String): Notification {
        val launchIntent =
            packageManager.getLaunchIntentForPackage(packageName) ?: Intent()
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            launchIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Location tracking enabled")
            .setContentText("Tracking movement for employee $employeeId")
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }
}


