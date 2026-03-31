// lib/services/database_service.dart
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../core/models/sensor_data.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'incubator.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE sensor_readings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            temperature REAL NOT NULL,
            humidity REAL NOT NULL,
            heart_rate REAL NOT NULL,
            ecg_value REAL NOT NULL,
            bilirubin REAL NOT NULL,
            lamp_on INTEGER NOT NULL DEFAULT 0,
            fan_on INTEGER NOT NULL DEFAULT 0,
            timestamp INTEGER NOT NULL
          )
        ''');
        // Index on timestamp for fast range queries
        await db.execute(
            'CREATE INDEX idx_timestamp ON sensor_readings(timestamp)');
      },
    );
  }

  Future<void> insertReading(SensorData data) async {
    final db = await database;
    await db.insert('sensor_readings', data.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<SensorData>> getReadings({
    required DateTime from,
    required DateTime to,
  }) async {
    final db = await database;
    final rows = await db.query(
      'sensor_readings',
      where: 'timestamp >= ? AND timestamp <= ?',
      whereArgs: [
        from.millisecondsSinceEpoch,
        to.millisecondsSinceEpoch,
      ],
      orderBy: 'timestamp ASC',
    );
    return rows.map(SensorData.fromMap).toList();
  }

  /// Delete readings older than [days] days to manage storage
  Future<void> pruneOldReadings({int days = 90}) async {
    final db = await database;
    final cutoff =
        DateTime.now().subtract(Duration(days: days)).millisecondsSinceEpoch;
    await db.delete('sensor_readings',
        where: 'timestamp < ?', whereArgs: [cutoff]);
  }
}

