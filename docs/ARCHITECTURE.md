# APP-004 early architecture

The Android app is isolated under `com.englishbd.habittracker`. The current default entry point is an early offline Flutter UI. A separate prototype remains behind the `HABIT_PREVIEW` build flag and uses fictional records only.

`HabitDatabase` uses SQLite with atomic habit/schedule insertion, versioned weekday schedule rows, uniquely keyed occurrence rows and foreign keys. `HabitDate` treats dates as civil values, and `Streaks` calculates against a supplied schedule independently of widgets. Android supplies a timezone ID via a platform channel. Automatic Android backup is disabled pending the product's backup implementation.

This is not the full architecture. Riverpod/GoRouter integration, migration and recovery procedures, all non-weekday schedule types, reminders, launcher widgets, premium, ads, export and full security and release verification remain outstanding. APP-002 and APP-003 provide patterns but their app IDs, ad IDs, keys and user data were not copied.
