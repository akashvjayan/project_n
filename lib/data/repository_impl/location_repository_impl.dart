import 'package:sqflite/sqflite.dart';

import '../../domain/entities/location_point.dart';
import '../../domain/entities/location_timeline_entry.dart';
import '../../domain/repositories/location_repository.dart';
import '../../domain/usecases/calculate_distance_usecase.dart';
import '../../domain/usecases/generate_timelines_usecase.dart';
import '../local_db/location_db.dart';

class LocationRepositoryImpl implements LocationRepository {
  final LocationDb _dbProvider;
  final CalculateDistanceUseCase _calculateDistance;
  final GenerateTimelinesUseCase _generateTimelines;

  LocationRepositoryImpl(
      this._dbProvider, this._calculateDistance, this._generateTimelines);

  @override
  Stream<LocationPoint> watchCurrentLocation() {
    // This repository is storage-focused; actual streaming location comes from native.
    // Expose a placeholder Stream here; actual app should wire MethodChannel events
    // into a higher-level service that talks to this repository.
    return const Stream.empty();
  }

  @override
  Future<void> saveLocationPoint(LocationPoint point) async {
    final db = await _dbProvider.database;
    await db.insert(
      'location_points',
      {
        'id': point.id,
        'employee_id': point.employeeId,
        'latitude': point.latitude,
        'longitude': point.longitude,
        'timestamp': point.timestamp.millisecondsSinceEpoch,
        'accuracy': point.accuracy,
        'speed': point.speed,
        'is_synced': point.isSynced ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<LocationPoint>> getUnsyncedLocationPoints() async {
    final db = await _dbProvider.database;
    final rows = await db.query(
      'location_points',
      where: 'is_synced = ?',
      whereArgs: [0],
      orderBy: 'timestamp ASC',
    );
    return rows
        .map(
          (e) => LocationPoint(
            id: e['id'] as String,
            employeeId: e['employee_id'] as String,
            latitude: (e['latitude'] as num).toDouble(),
            longitude: (e['longitude'] as num).toDouble(),
            timestamp:
                DateTime.fromMillisecondsSinceEpoch(e['timestamp'] as int),
            accuracy: (e['accuracy'] as num?)?.toDouble(),
            speed: (e['speed'] as num?)?.toDouble(),
            isSynced: (e['is_synced'] as int) == 1,
          ),
        )
        .toList();
  }

  @override
  Future<void> markPointsAsSynced(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _dbProvider.database;
    final batch = db.batch();
    for (final id in ids) {
      batch.update(
        'location_points',
        {'is_synced': 1},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<List<LocationTimelineEntry>> getTimelinesForDay(DateTime day) async {
    final db = await _dbProvider.database;
    final startOfDay = DateTime(day.year, day.month, day.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final timelines = await db.query(
      'location_timelines',
      where: 'start_time >= ? AND start_time < ?',
      whereArgs: [
        startOfDay.millisecondsSinceEpoch,
        endOfDay.millisecondsSinceEpoch,
      ],
      orderBy: 'start_time ASC',
    );

    final result = <LocationTimelineEntry>[];
    for (final row in timelines) {
      final timelineId = row['id'] as String;
      final pointsRows = await db.rawQuery('''
        SELECT p.* FROM location_points p
        INNER JOIN location_timeline_points tp ON p.id = tp.point_id
        WHERE tp.timeline_id = ?
        ORDER BY p.timestamp ASC
      ''', [timelineId]);

      final points = pointsRows
          .map(
            (e) => LocationPoint(
              id: e['id'] as String,
              employeeId: e['employee_id'] as String,
              latitude: (e['latitude'] as num).toDouble(),
              longitude: (e['longitude'] as num).toDouble(),
              timestamp:
                  DateTime.fromMillisecondsSinceEpoch(e['timestamp'] as int),
              accuracy: (e['accuracy'] as num?)?.toDouble(),
              speed: (e['speed'] as num?)?.toDouble(),
              isSynced: (e['is_synced'] as int) == 1,
            ),
          )
          .toList();

      result.add(
        LocationTimelineEntry(
          id: timelineId,
          employeeId: row['employee_id'] as String,
          startTime:
              DateTime.fromMillisecondsSinceEpoch(row['start_time'] as int),
          endTime: DateTime.fromMillisecondsSinceEpoch(row['end_time'] as int),
          distanceMeters: (row['distance_meters'] as num).toDouble(),
          points: points,
        ),
      );
    }

    return result;
  }

  @override
  Future<void> saveTimelineEntry(LocationTimelineEntry entry) async {
    final db = await _dbProvider.database;
    final batch = db.batch();

    batch.insert(
      'location_timelines',
      {
        'id': entry.id,
        'employee_id': entry.employeeId,
        'start_time': entry.startTime.millisecondsSinceEpoch,
        'end_time': entry.endTime.millisecondsSinceEpoch,
        'distance_meters': entry.distanceMeters,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    for (final point in entry.points) {
      batch.insert(
        'location_timeline_points',
        {
          'timeline_id': entry.id,
          'point_id': point.id,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    await batch.commit(noResult: true);
  }

  @override
  Future<List<LocationTimelineEntry>> getTimelinesForEmployeeAndDay(
      String employeeId, DateTime day) async {
    final db = await _dbProvider.database;
    final startOfDay = DateTime(day.year, day.month, day.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final timelines = await db.query(
      'location_timelines',
      where: 'employee_id = ? AND start_time >= ? AND start_time < ?',
      whereArgs: [
        employeeId,
        startOfDay.millisecondsSinceEpoch,
        endOfDay.millisecondsSinceEpoch,
      ],
      orderBy: 'start_time ASC',
    );

    final result = <LocationTimelineEntry>[];
    for (final row in timelines) {
      final timelineId = row['id'] as String;
      final pointsRows = await db.rawQuery('''
        SELECT p.* FROM location_points p
        INNER JOIN location_timeline_points tp ON p.id = tp.point_id
        WHERE tp.timeline_id = ? AND p.employee_id = ?
        ORDER BY p.timestamp ASC
      ''', [timelineId, employeeId]);

      final points = pointsRows
          .map(
            (e) => LocationPoint(
              id: e['id'] as String,
              employeeId: e['employee_id'] as String,
              latitude: (e['latitude'] as num).toDouble(),
              longitude: (e['longitude'] as num).toDouble(),
              timestamp:
                  DateTime.fromMillisecondsSinceEpoch(e['timestamp'] as int),
              accuracy: (e['accuracy'] as num?)?.toDouble(),
              speed: (e['speed'] as num?)?.toDouble(),
              isSynced: (e['is_synced'] as int) == 1,
            ),
          )
          .toList();

      result.add(
        LocationTimelineEntry(
          id: timelineId,
          employeeId: employeeId,
          startTime:
              DateTime.fromMillisecondsSinceEpoch(row['start_time'] as int),
          endTime: DateTime.fromMillisecondsSinceEpoch(row['end_time'] as int),
          distanceMeters: (row['distance_meters'] as num).toDouble(),
          points: points,
        ),
      );
    }

    return result;
  }

  @override
  Future<void> generateTimelinesForEmployeeAndDay(
      String employeeId, DateTime day) async {
    final db = await _dbProvider.database;
    final startOfDay = DateTime(day.year, day.month, day.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    // Get all points for the employee on that day, sorted by timestamp
    final pointsRows = await db.query(
      'location_points',
      where: 'employee_id = ? AND timestamp >= ? AND timestamp < ?',
      whereArgs: [
        employeeId,
        startOfDay.millisecondsSinceEpoch,
        endOfDay.millisecondsSinceEpoch
      ],
      orderBy: 'timestamp ASC',
    );

    final points = pointsRows
        .map((e) => LocationPoint(
              id: e['id'] as String,
              employeeId: e['employee_id'] as String,
              latitude: (e['latitude'] as num).toDouble(),
              longitude: (e['longitude'] as num).toDouble(),
              timestamp:
                  DateTime.fromMillisecondsSinceEpoch(e['timestamp'] as int),
              accuracy: (e['accuracy'] as num?)?.toDouble(),
              speed: (e['speed'] as num?)?.toDouble(),
              isSynced: (e['is_synced'] as int) == 1,
            ))
        .toList();

    if (points.isEmpty) return;

    // Generate timelines using the usecase
    final timelines = _generateTimelines.call(points);

    // Save the timelines
    final batch = db.batch();
    for (final timeline in timelines) {
      batch.insert(
        'location_timelines',
        {
          'id': timeline.id,
          'employee_id': timeline.employeeId,
          'start_time': timeline.startTime.millisecondsSinceEpoch,
          'end_time': timeline.endTime.millisecondsSinceEpoch,
          'distance_meters': timeline.distanceMeters,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      for (final point in timeline.points) {
        batch.insert(
          'location_timeline_points',
          {
            'timeline_id': timeline.id,
            'point_id': point.id,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<List<String>> getAllEmployeeIds() async {
    final db = await _dbProvider.database;
    final rows =
        await db.rawQuery('SELECT DISTINCT employee_id FROM location_points');
    return rows.map((row) => row['employee_id'] as String).toList();
  }
}
