/// Pure Dart, date-only calendar engine. All arithmetic is done in UTC so
/// that time zones and DST can never move a calendar day.
library;

class CalDate {
  final int year, month, day;
  const CalDate(this.year, this.month, this.day);
  @override
  bool operator ==(Object o) =>
      o is CalDate && o.year == year && o.month == month && o.day == day;
  @override
  int get hashCode => Object.hash(year, month, day);
  @override
  String toString() => '$year-$month-$day';
}

const jalaliMonths = ['فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
  'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'];
const weekdays = ['شنبه', 'یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه'];
const hijriMonths = ['محرم', 'صفر', 'ربیع‌الاول', 'ربیع‌الثانی', 'جمادی‌الاول',
  'جمادی‌الثانی', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذیقعده', 'ذیحجه'];

String faDigits(Object v) => v.toString().replaceAllMapped(
    RegExp('[0-9]'), (m) => String.fromCharCode(0x06F0 + int.parse(m[0]!)));

/// The calendar day the device shows for [now] (its local fields).
DateTime dateOnly(DateTime now) => DateTime.utc(now.year, now.month, now.day);

/// 0 = Saturday ... 6 = Friday.
int weekdayIndex(DateTime g) => (g.weekday + 1) % 7;

// Jalali leap cycle breakpoints (Birashk algorithm, as used by jalaali-js).
const _breaks = [-61, 9, 38, 199, 426, 686, 756, 818, 1111, 1181, 1210, 1635,
  2060, 2097, 2192, 2262, 2324, 2394, 2456, 3178];

({bool leap, DateTime nowruz}) _year(int jy) {
  if (jy < 1 || jy >= _breaks.last) throw RangeError('Jalali year $jy');
  var leapJ = -14, prev = _breaks.first, jump = 0;
  for (final b in _breaks.skip(1)) {
    jump = b - prev;
    if (jy < b) break;
    leapJ += jump ~/ 33 * 8 + jump.remainder(33) ~/ 4;
    prev = b;
  }
  var n = jy - prev;
  leapJ += n ~/ 33 * 8 + (n.remainder(33) + 3) ~/ 4;
  if (jump.remainder(33) == 4 && jump - n == 4) leapJ++;
  final gy = jy + 621;
  final leapG = gy ~/ 4 - (gy ~/ 100 + 1) * 3 ~/ 4 - 150;
  if (jump - n < 6) n = n - jump + (jump + 4) ~/ 33 * 33;
  var k = ((n + 1).remainder(33) - 1).remainder(4);
  if (k == -1) k = 4;
  return (leap: k == 0, nowruz: DateTime.utc(gy, 3, 20 + leapJ - leapG));
}

bool isJalaliLeap(int y) => _year(y).leap;

int jalaliMonthLength(int y, int m) {
  if (m < 1 || m > 12) throw RangeError('month $m');
  return m <= 6 ? 31 : (m < 12 || isJalaliLeap(y) ? 30 : 29);
}

DateTime jalaliToGregorian(CalDate j) {
  if (j.day < 1 || j.day > jalaliMonthLength(j.year, j.month)) {
    throw RangeError('invalid Jalali date $j');
  }
  final before = j.month <= 7 ? (j.month - 1) * 31 : (j.month - 1) * 30 + 6;
  return _year(j.year).nowruz.add(Duration(days: before + j.day - 1));
}

CalDate gregorianToJalali(DateTime date) {
  final g = dateOnly(date);
  var jy = g.year - 621;
  if (g.isBefore(_year(jy).nowruz)) jy--;
  final d = g.difference(_year(jy).nowruz).inDays;
  return d < 186
      ? CalDate(jy, d ~/ 31 + 1, d % 31 + 1)
      : CalDate(jy, (d - 186) ~/ 30 + 7, (d - 186) % 30 + 1);
}

/// Adds months, clamping the day (31 Shahrivar + 1 month = 30 Mehr).
CalDate addJalaliMonths(CalDate j, int count) {
  final t = j.year * 12 + j.month - 1 + count;
  final y = t ~/ 12, m = t % 12 + 1;
  final len = jalaliMonthLength(y, m);
  return CalDate(y, m, j.day < len ? j.day : len);
}

/// TABULAR (civil) Hijri. This is arithmetic, not Iran's sighting-based
/// official calendar, and can differ from it. [adjust] shifts by whole days.
CalDate gregorianToHijri(DateTime date, {int adjust = 0}) {
  final jdn = dateOnly(date).millisecondsSinceEpoch ~/ 86400000 + 2440588;
  final d = jdn - 1948440 + adjust;
  if (d < 0) throw RangeError('before 1 AH');
  final y = (30 * d + 10646) ~/ 10631;
  final doy = d - ((y - 1) * 354 + (3 + 11 * y) ~/ 30);
  var m = 2 * doy ~/ 59 + 1;
  if (m > 12) m = 12;
  return CalDate(y, m, doy - (59 * (m - 1) + 1) ~/ 2 + 1);
}

/// Parses a typed date such as 1405/10/09 (Persian digits allowed).
/// Parses yyyy/mm/dd (Persian or Latin digits) as a real Gregorian date, 1921-2121.
DateTime? parseGregorian(String text) {
  final latin = text.replaceAllMapped(RegExp('[۰-۹]'), (m) => '${m[0]!.codeUnitAt(0) - 0x06F0}');
  final m = RegExp(r'^\s*(\d{4})[/-](\d{1,2})[/-](\d{1,2})\s*$').firstMatch(latin);
  if (m == null) return null;
  final y = int.parse(m[1]!), mo = int.parse(m[2]!), day = int.parse(m[3]!);
  final d = DateTime.utc(y, mo, day);
  return y < 1921 || y > 2121 || d.month != mo || d.day != day ? null : d;
}

CalDate? parseJalali(String text) {
  final latin = text.replaceAllMapped(RegExp('[۰-۹]'), (m) => '${m[0]!.codeUnitAt(0) - 0x06F0}');
  final m = RegExp(r'^\s*(\d{4})[/-](\d{1,2})[/-](\d{1,2})\s*$').firstMatch(latin);
  if (m == null) return null;
  final d = CalDate(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  try {
    jalaliToGregorian(d);
  } on RangeError {
    return null;
  }
  return d;
}
