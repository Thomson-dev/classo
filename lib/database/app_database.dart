import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Clean database helper managing the single 'timetable_subjects' table.
class AppDatabase {
  AppDatabase._internal();
  static final AppDatabase instance = AppDatabase._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'classo.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: (Database db, int version) async {
        await _createTables(db);
      },
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        await _createTables(db);
      },
      onOpen: (Database db) async {
        // Guarantees table exists even on previously created local database files
        await _createTables(db);
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS timetable_subjects (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        course_code TEXT NOT NULL,
        type TEXT NOT NULL,
        weekday INTEGER NOT NULL,
        start_hour INTEGER NOT NULL,
        start_minute INTEGER NOT NULL,
        end_hour INTEGER NOT NULL,
        end_minute INTEGER NOT NULL,
        building TEXT NOT NULL,
        room TEXT NOT NULL,
        color_value INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_preferences (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  /// 1. Insert or update a timetable subject
  Future<int> insertSubject(Map<String, dynamic> subjectMap) async {
    final db = await database;
    final rowId = await db.insert(
      'timetable_subjects',
      subjectMap,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    debugPrint('SQLite inserted subject: ${subjectMap['title']} (day ${subjectMap['weekday']})');
    return rowId;
  }

  /// 2. Get all timetable subjects
  Future<List<Map<String, dynamic>>> getSubjects() async {
    final db = await database;
    final results = await db.query(
      'timetable_subjects',
      orderBy: 'weekday ASC, start_hour ASC, start_minute ASC',
    );
    debugPrint('SQLite loaded ${results.length} subjects');
    return results;
  }

  /// 3. Delete a timetable subject by ID
  Future<int> deleteSubject(String id) async {
    final db = await database;
    return await db.delete(
      'timetable_subjects',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 4. Check if user has completed onboarding
  Future<bool> isOnboardingCompleted() async {
    final db = await database;
    final results = await db.query(
      'app_preferences',
      where: 'key = ?',
      whereArgs: ['onboarding_completed'],
    );
    if (results.isEmpty) {
      return false;
    }
    return results.first['value'] == 'true';
  }

  /// 5. Mark onboarding as completed
  Future<void> setOnboardingCompleted() async {
    final db = await database;
    await db.insert(
      'app_preferences',
      {'key': 'onboarding_completed', 'value': 'true'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// 6. Check if class nudge reminders master switch is enabled (defaults to true)
  Future<bool> isNudgeRemindersEnabled() async {
    final db = await database;
    final results = await db.query(
      'app_preferences',
      where: 'key = ?',
      whereArgs: ['nudge_reminders_enabled'],
    );
    if (results.isEmpty) {
      return true;
    }
    return results.first['value'] == 'true';
  }

  /// 7. Set class nudge reminders master switch
  Future<void> setNudgeRemindersEnabled(bool enabled) async {
    final db = await database;
    await db.insert(
      'app_preferences',
      {'key': 'nudge_reminders_enabled', 'value': enabled ? 'true' : 'false'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// 8. Check if class-time DND automation master switch is enabled (defaults to true)
  Future<bool> isDndScheduledForClasses() async {
    final db = await database;
    final results = await db.query(
      'app_preferences',
      where: 'key = ?',
      whereArgs: ['dnd_scheduled_for_classes'],
    );
    if (results.isEmpty) {
      return true;
    }
    return results.first['value'] == 'true';
  }

  /// 9. Set class-time DND automation master switch
  Future<void> setDndScheduledForClasses(bool enabled) async {
    final db = await database;
    await db.insert(
      'app_preferences',
      {'key': 'dnd_scheduled_for_classes', 'value': enabled ? 'true' : 'false'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}