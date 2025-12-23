import '../entities/location_point.dart';
import '../entities/location_timeline_entry.dart';

abstract class LocationRepository {
  Stream<LocationPoint> watchCurrentLocation();

  Future<void> saveLocationPoint(LocationPoint point);

  Future<List<LocationPoint>> getUnsyncedLocationPoints();

  Future<void> markPointsAsSynced(List<String> ids);

  Future<List<LocationTimelineEntry>> getTimelinesForDay(DateTime day);

  Future<List<LocationTimelineEntry>> getTimelinesForEmployeeAndDay(
      String employeeId, DateTime day);

  Future<void> saveTimelineEntry(LocationTimelineEntry entry);

  Future<void> generateTimelinesForEmployeeAndDay(
      String employeeId, DateTime day);

  Future<List<String>> getAllEmployeeIds();
}
