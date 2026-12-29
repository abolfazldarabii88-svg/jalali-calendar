import 'dart:convert';
import 'dart:io';
import '../lib/calendar.dart';
void main() {
  for (final a in jsonDecode(File('data/official_anchors.json').readAsStringSync())['anchors']) {
    final g = DateTime.parse('${a['gregorian']}T00:00:00Z');
    print('official ${a['jalali']} / ${a['hijri']}  engine ${gregorianToJalali(g)} / ${gregorianToHijri(g)}');
  }
}
