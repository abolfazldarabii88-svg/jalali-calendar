import '../lib/calendar.dart';
void main() {
  void check(bool ok) => ok ? null : throw StateError('parse');
  check(parseJalali('۱۴۰۵/۱۰/۰۹') == const CalDate(1405, 10, 9));
  check(parseJalali('1403-12-30') != null);
  check(parseJalali('1404/12/30') == null);
  check(parseJalali('1405/13/1') == null);
  check(parseJalali('abc') == null);
  print('parseJalali: 5 checks passed');
}
