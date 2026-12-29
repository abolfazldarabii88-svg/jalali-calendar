# Jalali Calendar — Android Preview

**Version:** v0.1.0-preview.1  
**Status:** Early technical preview. Not production-ready.

## Included in this preview
- Persian-first Jalali calendar month interface.
- Platform-independent Jalali/Gregorian calendar engine.
- Generated date table used by the native Android compact date widget.
- Compact Android home-screen widget implementation with per-widget light/dark styling.
- Calendar-engine and widget date tests passed in GitHub Actions.
- A debug APK was successfully built by GitHub Actions.

## Important limitations
- The APK and widget have not yet been manually tested on a physical Android device or launcher.
- Official Iranian holidays and event datasets for 1405/1406 are not yet integrated.
- Hijri dates use a tabular arithmetic method and may differ from the official Iranian calendar.
- Weekly, monthly, and event widgets are not implemented.
- Personal events, reminders, complete widget customization, and full settings are not implemented.
- Full device-level QA has not been completed.

This preview is provided for installation and testing only. Do not treat it as a finished calendar product.

## Project structure
- `lib/calendar.dart`: platform-independent calendar engine, intended to be reusable for a future Windows version.
- `app/`: Flutter Android application.
- `app/android/`: native Android widget implementation.
- `data/official_anchors.json`: currently available official reference anchors.

## Tests
The GitHub Actions workflow runs the calendar-engine checks, generates the widget date table, builds the Android APK, and runs the Kotlin widget date tests.
