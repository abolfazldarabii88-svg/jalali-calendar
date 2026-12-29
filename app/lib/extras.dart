import 'package:flutter/material.dart';
import 'package:jalali_core/calendar.dart';

typedef Event = Map<String, dynamic>;
const repeats = ['بدون تکرار', 'روزانه', 'هفتگی', 'ماهانه', 'سالانه'];
const categories = ['شخصی', 'کاری', 'خانواده', 'تولد', 'سلامت'];
const eventColors = [0xFF4C8DF6, 0xFF2EAD7A, 0xFFE0564F, 0xFFE09B45, 0xFF9B6BD8];
const reminders = {0: 'هنگام رویداد', 10: '۱۰ دقیقه قبل', 60: 'یک ساعت قبل', 1440: 'یک روز قبل'};

/// Fixed solar-calendar dates only; lunar holidays are not included. (title, official holiday)
const occasions = <(int, int), (String, bool)>{
  (1, 1): ('نوروز', true), (1, 2): ('عید نوروز', true), (1, 3): ('عید نوروز', true),
  (1, 4): ('عید نوروز', true), (1, 12): ('روز جمهوری اسلامی', true), (1, 13): ('روز طبیعت', true),
  (2, 1): ('بزرگداشت سعدی', false), (2, 12): ('روز معلم', false), (2, 25): ('بزرگداشت فردوسی', false),
  (3, 14): ('رحلت امام خمینی', true), (3, 15): ('قیام ۱۵ خرداد', true), (7, 20): ('بزرگداشت حافظ', false),
  (9, 30): ('شب یلدا', false), (11, 22): ('پیروزی انقلاب اسلامی', true), (12, 29): ('ملی شدن صنعت نفت', true),
};

(String, bool)? occasionOn(DateTime d) {
  final j = gregorianToJalali(d);
  return occasions[(j.month, j.day)];
}

DateTime fromKey(int k) => DateTime.fromMillisecondsSinceEpoch(k * 86400000, isUtc: true);
int keyOf(DateTime d) => d.millisecondsSinceEpoch ~/ 86400000;

bool _startsOn(Event e, int day) {
  final start = e['d'] as int, r = e['r'] as int? ?? 0;
  if (day < start) return false;
  if (r == 0) return day == start;
  if (r == 1) return true;
  if (r == 2) return (day - start) % 7 == 0;
  final a = fromKey(start), b = fromKey(day);
  if (e['cal'] == 'g') {
    final last = DateTime.utc(b.year, b.month + 1, 0).day;
    return (r == 3 || a.month == b.month) && b.day == (a.day < last ? a.day : last);
  }
  final ja = gregorianToJalali(a), jb = gregorianToJalali(b);
  final last = jalaliMonthLength(jb.year, jb.month);
  return (r == 3 || ja.month == jb.month) && jb.day == (ja.day < last ? ja.day : last);
}

bool occursOn(Event e, DateTime d) {
  final day = keyOf(d), span = (e['e'] as int? ?? e['d'] as int) - (e['d'] as int);
  for (var i = 0; i <= span; i++) {
    if (_startsOn(e, day - i)) return true;
  }
  return false;
}

int? nextDay(Event e, DateTime from) {
  for (var i = 0; i < 400; i++) {
    final d = from.add(Duration(days: i));
    if (occursOn(e, d)) return keyOf(d);
  }
  final start = e['d'] as int;
  return start >= keyOf(from) ? start : null;
}

String clock(int? m) => m == null ? '' : '${m ~/ 60}:${'${m % 60}'.padLeft(2, '0')}';

String details(Event e) => [
  if (e['s'] != null) '${clock(e['s'] as int)}${e['f'] == null ? '' : ' تا ${clock(e['f'] as int)}'}',
  categories[e['k'] as int? ?? 0],
  if ((e['r'] as int? ?? 0) > 0) repeats[e['r'] as int],
  if ((e['n'] as String? ?? '').isNotEmpty) e['n'] as String,
].join(' • ');

/// Validates one backup entry; throws FormatException on bad data.
Event clean(Object? raw) {
  if (raw is! Map) throw const FormatException();
  bool whole(Object? v, int min, int max) => v == null || v is int && v >= min && v <= max;
  final d = raw['d'];
  if (d is! int || d < -20000 || d > 60000 || raw['t'] is! String || raw['n'] is! String? ||
      !whole(raw['e'], d, d + 366) || !whole(raw['s'], 0, 1439) || !whole(raw['f'], 0, 1439) ||
      !whole(raw['r'], 0, 4) || !whole(raw['k'], 0, categories.length - 1) ||
      !whole(raw['c'], 0, 0xFFFFFFFF) ||
      !(raw['m'] == null || raw['m'] is List && (raw['m'] as List).every((v) => v is int))) {
    throw const FormatException();
  }
  return Event.from(raw)..remove('p');
}

/// Returns the edited event, an empty map to delete it, or null on cancel.
Future<Event?> eventForm(BuildContext context, Event initial, bool isNew, bool western) {
  final e = Event.from(initial);
  final reminds = <int>{...(e['m'] as List? ?? []).cast<int>()};
  return showDialog<Event>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, refresh) {
        Widget time(String label, String key) => ListTile(
          title: Text('$label ${clock(e[key] as int?)}'),
          trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => refresh(() => e.remove(key))),
          onTap: () async {
            final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
            if (t != null) refresh(() => e[key] = t.hour * 60 + t.minute);
          },
        );
        Widget pick(String key, List<String> names) => DropdownButtonFormField<int>(
          value: e[key] as int? ?? 0,
          items: [for (var i = 0; i < names.length; i++) DropdownMenuItem(value: i, child: Text(names[i]))],
          onChanged: (v) => e[key] = v,
        );
        final end = fromKey(e['e'] as int? ?? e['d'] as int);
        final j = gregorianToJalali(end);
        return AlertDialog(
          title: Text(isNew ? 'رویداد تازه' : 'ویرایش رویداد'),
          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  TextFormField(initialValue: e['t'] as String?, decoration: const InputDecoration(labelText: 'عنوان'), onChanged: (v) => e['t'] = v),
                  TextFormField(initialValue: e['n'] as String?, decoration: const InputDecoration(labelText: 'توضیحات'), onChanged: (v) => e['n'] = v),
                  ListTile(
                    title: Text(western ? 'پایان: ${end.year}/${end.month}/${end.day}' : faDigits('پایان: ${j.year}/${j.month}/${j.day}')),
                    onTap: () async {
                      final start = fromKey(e['d'] as int);
                      final d = await showDatePicker(context: context, initialDate: end, firstDate: start, lastDate: start.add(const Duration(days: 366)));
                      if (d != null) refresh(() => e['e'] = keyOf(dateOnly(d)));
                    },
                  ),
                  time('ساعت شروع', 's'),
                  time('ساعت پایان', 'f'),
                  pick('r', repeats),
                  pick('k', categories),
                  Wrap(children: [
                    for (final c in eventColors)
                      IconButton(
                        icon: Icon(e['c'] == c ? Icons.check_circle : Icons.circle, color: Color(c)),
                        onPressed: () => refresh(() => e['c'] = c),
                      ),
                  ]),
                  Wrap(spacing: 4, children: [
                    for (final r in reminders.entries)
                      FilterChip(
                        label: Text(r.value),
                        selected: reminds.contains(r.key),
                        onSelected: (v) => refresh(() => v ? reminds.add(r.key) : reminds.remove(r.key)),
                      ),
                  ]),
                  CheckboxListTile(title: const Text('هدف شمارش معکوس'), value: e['p'] == true, onChanged: (v) => refresh(() => e['p'] = v)),
                ],
              ),
            ),
          ),
          actions: [
            if (!isNew) TextButton(onPressed: () => Navigator.pop(dialog, <String, dynamic>{}), child: const Text('حذف')),
            TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('انصراف')),
            FilledButton(
              onPressed: () {
                final title = (e['t'] as String? ?? '').trim();
                if (title.isEmpty) return;
                Navigator.pop(dialog, e..['t'] = title..['m'] = reminds.toList()..['cal'] = e['cal'] ?? (western ? 'g' : 'j'));
              },
              child: const Text('ذخیره'),
            ),
          ],
        );
      },
    ),
  );
}
