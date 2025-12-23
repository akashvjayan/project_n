import 'package:flutter/services.dart';

/// Bridge to native Android location tracking via MethodChannel.
///
/// Channel name: com.company.app/location_tracking
class LocationMethodChannel {
  static const _channelName = 'com.company.app/location_tracking';
  static const _methodChannel = MethodChannel(_channelName);

  /// Start background/foreground tracking for the currently logged-in employee.
  /// [employeeId] is provided by the existing auth module.
  static Future<void> startTracking({
    required String employeeId,
  }) async {
    await _methodChannel.invokeMethod('startTracking', {
      'employeeId': employeeId,
    });
  }

  /// Stop tracking, should be called on logout.
  static Future<void> stopTracking() async {
    await _methodChannel.invokeMethod('stopTracking');
  }

  /// Request a one-time location point from native layer (for debug/UI refresh).
  static Future<Map<String, dynamic>?> getLastKnownLocation() async {
    final result = await _methodChannel.invokeMethod('getLastKnownLocation');
    if (result is Map) {
      return Map<String, dynamic>.from(result);
    }
    return null;
  }
}


