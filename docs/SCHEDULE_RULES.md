# Weekday scheduling — initial implementation

A schedule version stores a start date, optional end date and ISO weekday bitmask (Monday bit 0 through Sunday bit 6). The latest version active on a local date determines whether a habit is scheduled, even if an earlier version overlaps. Civil-date comparisons use normalized UTC calendar fields, not UTC instants, avoiding arithmetic across local DST gaps. New habits currently create one schedule version; editing schedules and other frequencies are not implemented.

A completion record uses the local occurrence date, a UTC event timestamp, the Android timezone identifier and the schedule-version ID. The unique habit/date key makes repeating a completion idempotent. Historical timezone and travel policy needs further design and tests; no universal cross-timezone behavior is claimed.
