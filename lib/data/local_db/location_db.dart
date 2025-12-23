import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class LocationDb {
  static const _dbName = 'employee_location.db';
  static const _dbVersion = 2;

  static final LocationDb _instance = LocationDb._internal();
  factory LocationDb() => _instance;
  LocationDb._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _openDb();
    return _db!;
  }

  Future<Database> _openDb() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE location_points (
            id TEXT PRIMARY KEY,
            employee_id TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            timestamp INTEGER NOT NULL,
            accuracy REAL,
            speed REAL,
            is_synced INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE location_timelines (
            id TEXT PRIMARY KEY,
            employee_id TEXT NOT NULL,
            start_time INTEGER NOT NULL,
            end_time INTEGER NOT NULL,
            distance_meters REAL NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE location_timeline_points (
            timeline_id TEXT NOT NULL,
            point_id TEXT NOT NULL,
            PRIMARY KEY (timeline_id, point_id),
            FOREIGN KEY (timeline_id) REFERENCES location_timelines(id) ON DELETE CASCADE,
            FOREIGN KEY (point_id) REFERENCES location_points(id) ON DELETE CASCADE
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // Add employee_id column to existing tables
          await db.execute(
              'ALTER TABLE location_points ADD COLUMN employee_id TEXT NOT NULL DEFAULT ""');
          await db.execute(
              'ALTER TABLE location_timelines ADD COLUMN employee_id TEXT NOT NULL DEFAULT ""');
        }
      },
    );
  }
}
