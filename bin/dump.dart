import '../lib/calendar.dart';
void main() {
  for (var g = DateTime.utc(1921, 3, 21); g.year < 2122; g = g.add(const Duration(days: 1))) {
    final j = gregorianToJalali(g);
    if (jalaliToGregorian(j) != g) throw StateError('round trip $g');
    print('${g.toIso8601String().substring(0, 10)} $j ${gregorianToHijri(g)} ${weekdayIndex(g)}');
  }
}
