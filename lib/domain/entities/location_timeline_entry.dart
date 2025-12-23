import 'location_point.dart';

class LocationTimelineEntry {
  final String id; // UUID
  final String employeeId;
  final DateTime startTime;
  final DateTime endTime;
  final double distanceMeters;
  final List<LocationPoint> points;

  const LocationTimelineEntry({
    required this.id,
    required this.employeeId,
    required this.startTime,
    required this.endTime,
    required this.distanceMeters,
    required this.points,
  });
}
