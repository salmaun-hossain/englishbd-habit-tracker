import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../../features/habits/habit_engine.dart';

/// The first local schema is deliberately limited to simple weekday habits.
/// Schedule versions and occurrence records are separate from displayed names.
class HabitDatabase {
  HabitDatabase._(this.db);
  final Database db;
  static Future<HabitDatabase> open({
    DatabaseFactory? factory,
    String? filePath,
  }) async {
    final selectedFactory = factory ?? databaseFactory;
    final directory = filePath == null
        ? await selectedFactory.getDatabasesPath()
        : null;
    final db = await selectedFactory.openDatabase(
      filePath ?? path.join(directory!, 'habit_tracker.db'),
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await db.execute('''CREATE TABLE habits (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL CHECK(length(trim(name)) BETWEEN 1 AND 120),
          created_utc TEXT NOT NULL,
          archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0, 1))
        )''');
          await db.execute('''CREATE TABLE schedule_versions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          habit_id INTEGER NOT NULL REFERENCES habits(id) ON DELETE CASCADE,
          start_date TEXT NOT NULL,
          end_date TEXT,
          weekdays_mask INTEGER NOT NULL CHECK(weekdays_mask BETWEEN 1 AND 127),
          CHECK(end_date IS NULL OR end_date >= start_date),
          UNIQUE(habit_id, start_date)
        )''');
          await db.execute('''CREATE TABLE occurrences (
          habit_id INTEGER NOT NULL REFERENCES habits(id) ON DELETE CASCADE,
          local_date TEXT NOT NULL,
          schedule_version_id INTEGER NOT NULL REFERENCES schedule_versions(id),
          status TEXT NOT NULL CHECK(status IN ('complete', 'partial', 'skipped', 'paused')),
          updated_utc TEXT NOT NULL,
          timezone_id TEXT NOT NULL,
          PRIMARY KEY(habit_id, local_date)
        )''');
        },
      ),
    );
    return HabitDatabase._(db);
  }

  Future<int> createHabit({
    required String name,
    required String localDate,
    required int weekdaysMask,
  }) async {
    final parsedDate = DateTime.tryParse(localDate);
    if (parsedDate == null || HabitDate.key(parsedDate) != localDate) {
      throw ArgumentError('Invalid local date');
    }
    final clean = name.trim();
    if (clean.isEmpty ||
        clean.length > 120 ||
        weekdaysMask < 1 ||
        weekdaysMask > 127) {
      throw ArgumentError('Invalid habit');
    }
    return db.transaction((txn) async {
      final id = await txn.insert('habits', {
        'name': clean,
        'created_utc': DateTime.now().toUtc().toIso8601String(),
      });
      await txn.insert('schedule_versions', {
        'habit_id': id,
        'start_date': localDate,
        'weekdays_mask': weekdaysMask,
      });
      return id;
    });
  }

  Future<List<Map<String, Object?>>> activeHabits() => db.query(
    'habits',
    where: 'archived = ?',
    whereArgs: [0],
    orderBy: 'id DESC',
  );
  Future<List<Map<String, Object?>>> todayHabits(DateTime localDay) async {
    final date = HabitDate.key(localDay);
    final weekdayBit = 1 << (localDay.weekday - 1);
    return db.rawQuery(
      """SELECT h.id, h.name, s.id AS schedule_id,
      CASE WHEN o.status = 'complete' THEN 1 ELSE 0 END AS completed
      FROM habits h JOIN schedule_versions s ON s.habit_id = h.id
      LEFT JOIN occurrences o ON o.habit_id = h.id AND o.local_date = ?
      WHERE h.archived = 0 AND s.start_date <= ?
      AND (s.end_date IS NULL OR s.end_date >= ?)
      AND (s.weekdays_mask & ?) != 0
      AND s.id = (SELECT s2.id FROM schedule_versions s2 WHERE s2.habit_id = h.id
        AND s2.start_date <= ? AND (s2.end_date IS NULL OR s2.end_date >= ?)
        ORDER BY s2.start_date DESC LIMIT 1)
      ORDER BY h.id DESC""",
      [date, date, date, weekdayBit, date, date],
    );
  }

  Future<void> setCompleted({
    required int habitId,
    required DateTime localDay,
    required String timezoneId,
    required bool completed,
  }) async {
    final date = HabitDate.key(localDay);
    final weekdayBit = 1 << (localDay.weekday - 1);
    await db.transaction((txn) async {
      final rows = await txn.rawQuery(
        """SELECT s.id FROM schedule_versions s
        JOIN habits h ON h.id = s.habit_id
        WHERE h.id = ? AND h.archived = 0 AND s.start_date <= ?
        AND (s.end_date IS NULL OR s.end_date >= ?) AND (s.weekdays_mask & ?) != 0
        AND s.id = (SELECT s2.id FROM schedule_versions s2 WHERE s2.habit_id = h.id
          AND s2.start_date <= ? AND (s2.end_date IS NULL OR s2.end_date >= ?)
          ORDER BY s2.start_date DESC LIMIT 1)
        ORDER BY s.start_date DESC LIMIT 1""",
        [habitId, date, date, weekdayBit, date, date],
      );
      if (rows.isEmpty) throw StateError('Habit is not scheduled on this date');
      if (!completed) {
        await txn.delete(
          'occurrences',
          where: 'habit_id = ? AND local_date = ?',
          whereArgs: [habitId, date],
        );
      } else {
        await txn.insert('occurrences', {
          'habit_id': habitId,
          'local_date': date,
          'schedule_version_id': rows.first['id'],
          'status': 'complete',
          'updated_utc': DateTime.now().toUtc().toIso8601String(),
          'timezone_id': timezoneId,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<void> renameHabit(int id, String name) async {
    final clean = name.trim();
    if (clean.isEmpty || clean.length > 120) {
      throw ArgumentError('Invalid habit name');
    }
    final changed = await db.update(
      'habits',
      {'name': clean},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed != 1) throw StateError('Habit does not exist');
  }

  Future<List<Map<String, Object?>>> archivedHabits() => db.query(
    'habits',
    where: 'archived = ?',
    whereArgs: [1],
    orderBy: 'id DESC',
  );

  Future<void> deleteHabit(int id) async {
    await db.delete('habits', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setArchived(int id, bool archived) async {
    await db.update(
      'habits',
      {'archived': archived ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> close() => db.close();
}
