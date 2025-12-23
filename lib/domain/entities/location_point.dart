class LocationPoint {
  final String id; // UUID
  final String employeeId;
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final double? accuracy; // meters
  final double? speed; // m/s
  final bool isSynced;

  const LocationPoint({
    required this.id,
    required this.employeeId,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.accuracy,
    this.speed,
    required this.isSynced,
  });
}
