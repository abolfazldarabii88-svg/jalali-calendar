# Jalali Calendar
## Build
Upload everything (including `.github`) to GitHub; the `apk` workflow tests and builds a debug APK.
Locally (Flutter 3.50.4, JDK 17): `cd app && flutter build apk --debug`

## Status
Jalali/Gregorian month views, ten themes, saved settings, events (title and date),
event search, Jalali date converter, and eight widgets (date, month, week, compact,
dual calendar, clock, agenda, countdown to the next event).
Not done: daily/weekly/yearly app views, event details/recurrence/reminders,
holidays, backup, widget gallery and previews, fonts. Hijri is tabular, not official.
`release.yml` was removed because it republished an APK from an old run.

## تغییرات نسخهٔ نهایی
تبدیل دوطرفهٔ تاریخ، توضیحات رویداد، انتخاب هدف شمارش معکوس (مشترک بین ویجت‌ها)، پشتیبان و بازیابی رویدادها از طریق کلیپ‌بورد.
این تغییرها در محیط توسعه کامپایل نشده‌اند.

## Repository layout
The project files and `.github/workflows/apk.yml` are stored at the repository root. The APK workflow builds from `app/` on each push.
