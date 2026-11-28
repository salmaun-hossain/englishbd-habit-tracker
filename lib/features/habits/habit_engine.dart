/// Calendar-only utilities. Dates are normalized to UTC midnight as civil-date
/// values, never as instants, so arithmetic is independent of DST transitions.
class HabitDate {
  HabitDate._();
  static DateTime civil(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);
  static String key(DateTime value) {
    final d = civil(value);
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }
}

/// One version of a weekday schedule. Historical changes must create a new
/// version, not overwrite an existing range.
class WeekdaySchedule {
  WeekdaySchedule({
    required DateTime start,
    required Set<int> weekdays,
    DateTime? end,
  }) : weekdays = Set.unmodifiable(weekdays),
       start = HabitDate.civil(start),
       end = end == null ? null : HabitDate.civil(end) {
    if (weekdays.isEmpty ||
        weekdays.any((d) => d < DateTime.monday || d > DateTime.sunday)) {
      throw ArgumentError('Weekdays must be a nonempty set of ISO weekdays');
    }
    if (this.end != null && this.end!.isBefore(this.start)) {
      throw ArgumentError('End precedes start');
    }
  }
  final DateTime start;
  final DateTime? end;
  final Set<int> weekdays;
  bool occursOn(DateTime date) {
    final d = HabitDate.civil(date);
    return !d.isBefore(start) &&
        (end == null || !d.isAfter(end!)) &&
        weekdays.contains(d.weekday);
  }
}

enum OccurrenceStatus {
  complete,
  partial,
  skipped,
  paused,
  missed,
  unscheduled,
}

/// Counts scheduled completed occurrences. Unscheduled and paused days do not
/// break a streak; skips and past missed days do. An incomplete current day is
/// left pending and does not break yesterday's streak.
class Streaks {
  const Streaks({required this.current, required this.best});
  final int current;
  final int best;
  static Streaks calculate({
    required DateTime start,
    required DateTime today,
    required bool Function(DateTime) scheduled,
    required Map<String, OccurrenceStatus> records,
  }) {
    final first = HabitDate.civil(start), last = HabitDate.civil(today);
    if (first.isAfter(last)) return const Streaks(current: 0, best: 0);
    var run = 0, best = 0;
    for (
      var date = first;
      !date.isAfter(last);
      date = date.add(const Duration(days: 1))
    ) {
      if (!scheduled(date)) continue;
      final status = records[HabitDate.key(date)];
      if (status == OccurrenceStatus.paused) continue;
      if (status == OccurrenceStatus.complete) {
        run++;
        if (run > best) best = run;
      } else if (!(date == last &&
          (status == null || status == OccurrenceStatus.partial))) {
        run = 0;
      }
    }
    return Streaks(current: run, best: best);
  }
}
