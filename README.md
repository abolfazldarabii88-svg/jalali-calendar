# Jalali calendar, first milestone
- `lib/calendar.dart`: platform-independent engine (reusable for Windows).
- `app/`: Flutter month view. NOT compiled or run yet.
- Tests: `pip install persiantools hijridate convertdate`, then
  `python3 test/check.py` and `python3 test/check_hijri.py dart`.
- APK: push to GitHub; the `apk` workflow (untested) uploads a debug APK.

Added: compact date widget (app/android), not yet built or tried on Android.
Regenerate its date table with `dart run tool/gen.dart`.

Not done: other widgets, events/holidays, personal events, reminders,
settings, colour themes. Hijri is tabular, not the official Iranian calendar.
