import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/storage/habit_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late HabitDatabase store;
  setUpAll(sqfliteFfiInit);
  setUp(() async {
    store = await HabitDatabase.open(
      factory: databaseFactoryFfi,
      filePath: inMemoryDatabasePath,
    );
  });
  tearDown(() async {
    await store.close();
  });
  test(
    'create, complete, repeat, undo and archive without duplicate records',
    () async {
      final id = await store.createHabit(
        name: '  Read  ',
        localDate: '2026-11-02',
        weekdaysMask: 127,
      );
      final day = DateTime(2026, 11, 2);
      expect((await store.todayHabits(day)).single['name'], 'Read');
      await store.setCompleted(
        habitId: id,
        localDay: day,
        timezoneId: 'Asia/Dhaka',
        completed: true,
      );
      await store.setCompleted(
        habitId: id,
        localDay: day,
        timezoneId: 'Asia/Dhaka',
        completed: true,
      );
      expect((await store.db.query('occurrences')).length, 1);
      expect((await store.todayHabits(day)).single['completed'], 1);
      await store.setCompleted(
        habitId: id,
        localDay: day,
        timezoneId: 'Asia/Dhaka',
        completed: false,
      );
      expect((await store.todayHabits(day)).single['completed'], 0);
      await store.setArchived(id, true);
      expect(await store.todayHabits(day), isEmpty);
      await store.setArchived(id, false);
      expect((await store.todayHabits(day)).length, 1);
    },
  );
  test('rejects invalid date and preserves schedule boundaries', () async {
    expect(
      () => store.createHabit(
        name: 'Read',
        localDate: '2024-02-30',
        weekdaysMask: 127,
      ),
      throwsArgumentError,
    );
    final id = await store.createHabit(
      name: 'Walk',
      localDate: '2026-11-02',
      weekdaysMask: 1,
    );
    expect(await store.todayHabits(DateTime(2026, 11, 3)), isEmpty);
    expect(
      () => store.setCompleted(
        habitId: id,
        localDay: DateTime(2026, 11, 3),
        timezoneId: 'Asia/Dhaka',
        completed: true,
      ),
      throwsStateError,
    );
  });
  test(
    'a newer schedule supersedes the old schedule on an unscheduled day',
    () async {
      final id = await store.createHabit(
        name: 'Walk',
        localDate: '2026-11-02',
        weekdaysMask: 127,
      );
      await store.db.insert('schedule_versions', {
        'habit_id': id,
        'start_date': '2026-11-03',
        'weekdays_mask': 1,
      });
      expect(await store.todayHabits(DateTime(2026, 11, 3)), isEmpty);
      expect(
        () => store.setCompleted(
          habitId: id,
          localDay: DateTime(2026, 11, 3),
          timezoneId: 'Asia/Dhaka',
          completed: true,
        ),
        throwsStateError,
      );
    },
  );
  test(
    'renaming keeps history and deletion removes associated records',
    () async {
      final id = await store.createHabit(
        name: 'Walk',
        localDate: '2026-11-02',
        weekdaysMask: 127,
      );
      await store.setCompleted(
        habitId: id,
        localDay: DateTime(2026, 11, 2),
        timezoneId: 'Asia/Dhaka',
        completed: true,
      );
      await store.renameHabit(id, 'Walk outdoors');
      expect(
        (await store.todayHabits(DateTime(2026, 11, 2))).single['name'],
        'Walk outdoors',
      );
      expect((await store.db.query('occurrences')).length, 1);
      await store.deleteHabit(id);
      expect(await store.db.query('schedule_versions'), isEmpty);
      expect(await store.db.query('occurrences'), isEmpty);
    },
  );
  test(
    'count progress updates atomically and preserves partial vs complete',
    () async {
      final id = await store.createHabit(
        name: 'Water',
        localDate: '2026-11-02',
        weekdaysMask: 127,
        kind: 'count',
        target: 2,
        unit: 'glasses',
      );
      final day = DateTime(2026, 11, 2);
      await store.adjustProgress(
        habitId: id,
        localDay: day,
        timezoneId: 'Asia/Dhaka',
        delta: 1,
      );
      var rows = await store.todayHabits(day);
      expect(rows.single['amount'], 1.0);
      expect(rows.single['completed'], 0);
      await store.adjustProgress(
        habitId: id,
        localDay: day,
        timezoneId: 'Asia/Dhaka',
        delta: 1,
      );
      rows = await store.todayHabits(day);
      expect(rows.single['amount'], 2.0);
      expect(rows.single['completed'], 1);
      await store.adjustProgress(
        habitId: id,
        localDay: day,
        timezoneId: 'Asia/Dhaka',
        delta: -1,
      );
      rows = await store.todayHabits(day);
      expect(rows.single['amount'], 1.0);
      expect(rows.single['completed'], 0);
      await store.adjustProgress(
        habitId: id,
        localDay: day,
        timezoneId: 'Asia/Dhaka',
        delta: -10,
      );
      expect(await store.db.query('occurrences'), isEmpty);
    },
  );
}
