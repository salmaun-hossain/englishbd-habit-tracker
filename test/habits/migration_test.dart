import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/storage/habit_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);
  test('version 1 records survive migration to measurable habits', () async {
    final directory = await Directory.systemTemp.createTemp('ht-migration-');
    final file = '${directory.path}/habits.db';
    try {
      final old = await databaseFactoryFfi.openDatabase(
        file,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute(
              "CREATE TABLE habits (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, created_utc TEXT NOT NULL, archived INTEGER NOT NULL DEFAULT 0)",
            );
            await db.execute(
              "CREATE TABLE schedule_versions (id INTEGER PRIMARY KEY AUTOINCREMENT, habit_id INTEGER NOT NULL REFERENCES habits(id) ON DELETE CASCADE, start_date TEXT NOT NULL, end_date TEXT, weekdays_mask INTEGER NOT NULL)",
            );
            await db.execute(
              "CREATE TABLE occurrences (habit_id INTEGER NOT NULL REFERENCES habits(id) ON DELETE CASCADE, local_date TEXT NOT NULL, schedule_version_id INTEGER NOT NULL REFERENCES schedule_versions(id), status TEXT NOT NULL, updated_utc TEXT NOT NULL, timezone_id TEXT NOT NULL, PRIMARY KEY(habit_id, local_date))",
            );
            await db.insert('habits', {
              'id': 1,
              'name': 'Existing',
              'created_utc': '2026-11-02T00:00:00Z',
            });
            await db.insert('schedule_versions', {
              'id': 1,
              'habit_id': 1,
              'start_date': '2026-11-02',
              'weekdays_mask': 127,
            });
            await db.insert('occurrences', {
              'habit_id': 1,
              'local_date': '2026-11-02',
              'schedule_version_id': 1,
              'status': 'complete',
              'updated_utc': '2026-11-02T02:00:00Z',
              'timezone_id': 'Asia/Dhaka',
            });
          },
        ),
      );
      await old.close();
      final migrated = await HabitDatabase.open(
        factory: databaseFactoryFfi,
        filePath: file,
      );
      final row = (await migrated.todayHabits(DateTime(2026, 11, 2))).single;
      expect(row['name'], 'Existing');
      expect(row['kind'], 'simple');
      expect(row['completed'], 1);
      expect(row['amount'], 1.0);
      await migrated.close();
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
