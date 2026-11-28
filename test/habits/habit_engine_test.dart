import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/features/habits/habit_engine.dart';

void main() {
  test('Monday Wednesday Friday schedule ignores unscheduled days', () {
    final schedule = WeekdaySchedule(
      start: DateTime(2026, 11, 2),
      weekdays: {1, 3, 5},
    );
    expect(schedule.occursOn(DateTime(2026, 11, 2)), isTrue);
    expect(schedule.occursOn(DateTime(2026, 11, 3)), isFalse);
    final result = Streaks.calculate(
      start: schedule.start,
      today: DateTime(2026, 11, 6),
      scheduled: schedule.occursOn,
      records: {
        '2026-11-02': OccurrenceStatus.complete,
        '2026-11-04': OccurrenceStatus.complete,
        '2026-11-06': OccurrenceStatus.complete,
      },
    );
    expect(result.current, 3);
    expect(result.best, 3);
  });
  test('missed and skipped scheduled days break, pauses do not', () {
    final schedule = WeekdaySchedule(
      start: DateTime(2026, 11, 2),
      weekdays: {1, 2, 3, 4, 5, 6, 7},
    );
    final result = Streaks.calculate(
      start: schedule.start,
      today: DateTime(2026, 11, 7),
      scheduled: schedule.occursOn,
      records: {
        '2026-11-02': OccurrenceStatus.complete,
        '2026-11-03': OccurrenceStatus.complete,
        '2026-11-04': OccurrenceStatus.skipped,
        '2026-11-05': OccurrenceStatus.complete,
        '2026-11-06': OccurrenceStatus.paused,
        '2026-11-07': OccurrenceStatus.complete,
      },
    );
    expect(result.current, 2);
    expect(result.best, 2);
  });
  test(
    'pending today preserves the current streak and missed yesterday breaks it',
    () {
      final schedule = WeekdaySchedule(
        start: DateTime(2026, 11, 2),
        weekdays: {1, 2, 3, 4, 5, 6, 7},
      );
      final entries = {'2026-11-02': OccurrenceStatus.complete};
      expect(
        Streaks.calculate(
          start: schedule.start,
          today: DateTime(2026, 11, 3),
          scheduled: schedule.occursOn,
          records: entries,
        ).current,
        1,
      );
      expect(
        Streaks.calculate(
          start: schedule.start,
          today: DateTime(2026, 11, 4),
          scheduled: schedule.occursOn,
          records: entries,
        ).current,
        0,
      );
    },
  );
  test('civil dates handle leap days and preserve local date fields', () {
    expect(HabitDate.key(DateTime(2024, 2, 29, 23, 59)), '2024-02-29');
    expect(
      HabitDate.civil(DateTime(2024, 2, 29)).add(const Duration(days: 1)),
      DateTime.utc(2024, 3, 1),
    );
  });
  test('invalid weekday sets and reversed ranges are rejected', () {
    expect(
      () => WeekdaySchedule(start: DateTime(2026), weekdays: {}),
      throwsArgumentError,
    );
    expect(
      () => WeekdaySchedule(
        start: DateTime(2026, 2),
        end: DateTime(2026),
        weekdays: {1},
      ),
      throwsArgumentError,
    );
  });
}
