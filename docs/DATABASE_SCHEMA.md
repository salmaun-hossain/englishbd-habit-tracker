# Local schema, version 1

SQLite tables: `habits`, `schedule_versions`, `occurrences`. Habit creation inserts the habit and its initial schedule atomically. Foreign keys are enabled; the occurrence primary key prevents duplicate records for a habit and local date. Each occurrence records its schedule version, status, event timestamp and timezone identifier. Archive preserves records; deletion cascades to the habit's schedules and occurrences.

Android automatic backup is currently disabled. User-controlled export, encryption, backup/restore, migrations and corruption recovery are not implemented or validated. Real personal habit records are never included in Git or tests.
