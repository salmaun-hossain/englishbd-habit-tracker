# Streaks — initial implementation

A streak counts completed scheduled occurrences. Unscheduled days and paused occurrences preserve the count; skipped and past missed occurrences reset it. An incomplete or partial current day remains pending and does not reset a previous streak. The engine accepts a caller-provided schedule and occurrence map; it is not yet connected to the production UI. Weekly/monthly targets, historical correction, travel and broader timezone behavior remain unimplemented.
