package com.example.employee_location_tracking

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import android.content.Intent
import com.company.app.location_tracking.LocationTrackingChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        LocationTrackingChannel.register(flutterEngine, this)
    }

    private fun startLocationService(employeeId: String) {
        val intent = Intent(this, com.company.app.location_tracking.LocationTrackingService::class.java)
        intent.putExtra("employee_id", employeeId)
        startForegroundService(intent)
    }

    private fun stopLocationService() {
        val intent = Intent(this, com.company.app.location_tracking.LocationTrackingService::class.java)
        stopService(intent)
    }
}
