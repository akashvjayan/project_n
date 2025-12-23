package com.company.app.location_tracking

import android.content.Context
import android.content.Intent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * MethodChannel + EventChannel bridge for Flutter:
 *
 * - MethodChannel: com.company.app/location_tracking
 *   - startTracking(employeeId)
 *   - stopTracking()
 *   - getLastKnownLocation()
 *
 * - EventChannel: com.company.app/location_tracking_stream
 *   - Emits location updates as maps, to be stored in Flutter SQLite.
 */
object LocationTrackingChannel : MethodChannel.MethodCallHandler {

    private const val METHOD_CHANNEL_NAME = "com.company.app/location_tracking"
    private const val EVENT_CHANNEL_NAME = "com.company.app/location_tracking_stream"

    private lateinit var appContext: Context
    private var eventSink: EventChannel.EventSink? = null

    fun register(engine: FlutterEngine, context: Context) {
        appContext = context.applicationContext

        val methodChannel = MethodChannel(
            engine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL_NAME
        )
        methodChannel.setMethodCallHandler(this)

        val eventChannel = EventChannel(
            engine.dartExecutor.binaryMessenger,
            EVENT_CHANNEL_NAME
        )
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startTracking" -> {
                val employeeId = call.argument<String>("employeeId") ?: ""
                startTracking(employeeId)
                result.success(null)
            }
            "stopTracking" -> {
                stopTracking()
                result.success(null)
            }
            "getLastKnownLocation" -> {
                // For brevity, this sample does not cache last location natively.
                // A production app can integrate FusedLocationProviderClient here.
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun startTracking(employeeId: String) {
        val intent = Intent(appContext, LocationTrackingService::class.java).apply {
            putExtra(LocationTrackingService.EXTRA_EMPLOYEE_ID, employeeId)
        }
        appContext.startForegroundService(intent)
    }

    private fun stopTracking() {
        val intent = Intent(appContext, LocationTrackingService::class.java)
        appContext.stopService(intent)
    }

    fun sendLocationUpdate(
        latitude: Double,
        longitude: Double,
        accuracy: Double?,
        speed: Double?,
        timestampMillis: Long,
        employeeId: String
    ) {
        val payload = hashMapOf<String, Any?>(
            "latitude" to latitude,
            "longitude" to longitude,
            "accuracy" to accuracy,
            "speed" to speed,
            "timestamp" to timestampMillis,
            "employeeId" to employeeId
        )
        eventSink?.success(payload)
    }
}


