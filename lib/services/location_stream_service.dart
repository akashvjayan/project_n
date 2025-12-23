import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/entities/location_point.dart';
import '../domain/repositories/location_repository.dart';

/// Listens to native EventChannel stream and persists incoming location
/// updates into the local SQLite database via [LocationRepository].
///
/// Channel name must match the Android `LocationTrackingChannel`.
class LocationStreamService {
  static const _eventChannelName = 'com.company.app/location_tracking_stream';
  static const EventChannel _eventChannel = EventChannel(_eventChannelName);

  StreamSubscription<dynamic>? _sub;
  String? _currentEmployeeId;

  void start(String employeeId, LocationRepository repository) {
    _currentEmployeeId = employeeId;
    _sub ??= _eventChannel.receiveBroadcastStream().listen(
      (event) async {
        if (event is! Map || _currentEmployeeId == null) return;
        final map = Map<String, dynamic>.from(event);

        final point = LocationPoint(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          employeeId: _currentEmployeeId!,
          latitude: (map['latitude'] as num).toDouble(),
          longitude: (map['longitude'] as num).toDouble(),
          timestamp: DateTime.fromMillisecondsSinceEpoch(
            (map['timestamp'] as num).toInt(),
          ),
          accuracy: (map['accuracy'] as num?)?.toDouble(),
          speed: (map['speed'] as num?)?.toDouble(),
          isSynced: false,
        );

        await repository.saveLocationPoint(point);
      },
      onError: (error) {
        // In production, forward this to your logging/analytics system.
      },
    );
  }

  void stop() {
    _currentEmployeeId = null;
    _sub?.cancel();
    _sub = null;
  }

  void dispose() {
    stop();
  }
}
