import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:jalali_core/calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// name, accent, background top, background bottom, dark, card opacity, radius
typedef Skin = (String, int, int, int, bool, double, double);
const skins = <Skin>[
  ('نیمه‌شب', 0xFF7AA2FF, 0xFF1B2238, 0xFF0C0F1A, true, .8, 24),
  ('مشکی', 0xFFB8C4D6, 0xFF000000, 0xFF000000, true, 1, 16),
  ('یخی', 0xFF2F7FA8, 0xFFE4F4FC, 0xFFFAFDFF, false, .85, 24),
  ('شیشه نرم', 0xFF6C7BD0, 0xFFDCE3FF, 0xFFF8E9F3, false, .55, 30),
  ('هایپرگلس', 0xFFE070C8, 0xFF3A1C71, 0xFF0F5E7A, true, .3, 36),
  ('اقیانوس', 0xFF4FD1E0, 0xFF0A3D62, 0xFF04182B, true, .65, 22),
  ('اسطوخودوس', 0xFF8D6CC4, 0xFFECE2FA, 0xFFFAF7FF, false, .8, 26),
  ('زمردی', 0xFF43C59E, 0xFF0D3B2E, 0xFF061B15, true, .7, 18),
  ('گرم', 0xFF9A6B4F, 0xFFF3E9DF, 0xFFFBF7F2, false, .9, 14),
  ('گرافیت', 0xFF9E9E9E, 0xFF2B2D30, 0xFF17181A, true, .9, 10),
];
const gregorianMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(App(await SharedPreferences.getInstance()));
}

class App extends StatefulWidget {
  const App(this.prefs, {super.key});
  final SharedPreferences prefs;
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  SharedPreferences get p => widget.prefs;
  DateTime today = dateOnly(DateTime.now());
  late DateTime selected = today; // one date for both calendars
  int get skinIndex => (p.getInt('skin') ?? 0).clamp(0, skins.length - 1);
  late bool western = p.getBool('defaultWestern') ?? false;
  late int view = p.getInt('view') ?? 2; // day, week, month, year
  bool get latin => p.getBool('latin') ?? false;
  bool get secondary => p.getBool('secondary') ?? true;
  bool get motion => p.getBool('motion') ?? true;
  int get mode => p.getInt('mode') ?? 0; // theme, system, light, dark
  double get scale => p.getDouble('scale') ?? 1;
  double get density => p.getDouble('density') ?? 1;
  int get accent => p.getInt('accent') ?? skins[skinIndex].$2;
  Duration get speed => Duration(milliseconds: motion ? 250 : 0);
  String digits(Object v) => latin ? '$v' : faDigits('$v');
  bool get showHijri => p.getBool('hijri') ?? true;
  int get weekStart => p.getInt('weekStart') ?? 0; // 0 Saturday

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed)
      setState(() => today = dateOnly(DateTime.now()));
  }

  void select(DateTime d) {
    if (d.year >= 1921 && d.year <= 2121) setState(() => selected = d);
  }

  void move(int n) {
    if (view < 2) {
      select(selected.add(Duration(days: view == 0 ? n : 7 * n)));
      return;
    }
    if (view == 3) n *= 12;
    if (western) {
      final last = DateTime.utc(selected.year, selected.month + n + 1, 0);
      select(
        DateTime.utc(
          last.year,
          last.month,
          selected.day < last.day ? selected.day : last.day,
        ),
      );
    } else {
      select(
        jalaliToGregorian(addJalaliMonths(gregorianToJalali(selected), n)),
      );
    }
  }

  List<Map<String, dynamic>> get events => [
    for (final e in jsonDecode(p.getString('events') ?? '[]') as List)
      Map<String, dynamic>.from(e as Map),
  ];
  int dayKey(DateTime d) => d.millisecondsSinceEpoch ~/ 86400000;

  /// Creates, edits or (with an empty title) deletes an event.
  Future<void> edit(BuildContext context, [int? index]) async {
    final all = events;
    var title = index == null ? '' : all[index]['t'] as String;
    var note = index == null ? '' : all[index]['n'] as String? ?? '';
    var pin = index != null && all[index]['p'] == true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(index == null ? 'رویداد تازه' : 'ویرایش رویداد'),
          content: StatefulBuilder(
            builder: (_, refresh) => SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: title,
                    autofocus: true,
                    decoration: const InputDecoration(labelText: 'عنوان'),
                    onChanged: (v) => title = v,
                  ),
                  TextFormField(
                    initialValue: note,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'توضیحات'),
                    onChanged: (v) => note = v,
                  ),
                  CheckboxListTile(
                    title: const Text('هدف ویجت شمارش معکوس'),
                    value: pin,
                    onChanged: (v) => refresh(() => pin = v ?? false),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(d, true),
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final empty = title.trim().isEmpty;
    if (index == null && empty) return;
    if (pin && !empty) {
      for (final e in all) {
        e.remove('p'); // only one countdown target
      }
    }
    if (empty) {
      all.removeAt(index!);
    } else {
      final e = {
        'd': index == null ? dayKey(selected) : all[index]['d'],
        't': title.trim(),
        'n': note.trim(),
        if (pin) 'p': true,
      };
      index == null ? all.add(e) : all[index] = e;
    }
    redraw(p.setString('events', jsonEncode(all)));
  }

  void remove(int index) =>
      redraw(p.setString('events', jsonEncode(events..removeAt(index))));

  int tab = 0;
  String query = '', typed = '';
  bool fromGregorian = false;

  void show(DateTime d) {
    tab = 0;
    select(d);
  }

  String jalaliText(DateTime d) {
    final j = gregorianToJalali(d);
    return digits(
      '${weekdays[weekdayIndex(d)]} ${j.day} ${jalaliMonths[j.month - 1]} ${j.year}',
    );
  }

  Widget agenda(BuildContext context) {
    final all = events;
    final order = [
      for (var i = 0; i < all.length; i++)
        if (query.isEmpty
            ? all[i]['d'] >= dayKey(today)
            : (all[i]['t'] as String).contains(query))
          i,
    ]..sort((a, b) => (all[a]['d'] as int).compareTo(all[b]['d'] as int));
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextFormField(
          initialValue: query,
          decoration: const InputDecoration(
            labelText: 'جستجوی رویداد',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => query = v.trim()),
        ),
        if (order.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('رویدادی پیدا نشد')),
          ),
        for (final i in order)
          ListTile(
            title: Text(all[i]['t'] as String),
            subtitle: Text(
              jalaliText(
                DateTime.fromMillisecondsSinceEpoch(
                  (all[i]['d'] as int) * 86400000,
                  isUtc: true,
                ),
              ),
            ),
            onTap: () => show(
              DateTime.fromMillisecondsSinceEpoch(
                (all[i]['d'] as int) * 86400000,
                isUtc: true,
              ),
            ),
          ),
      ],
    );
  }

  Widget converter() {
    final j = fromGregorian ? null : parseJalali(typed);
    final g = fromGregorian
        ? parseGregorian(typed)
        : j == null
        ? null
        : jalaliToGregorian(j);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('شمسی به میلادی')),
            ButtonSegment(value: true, label: Text('میلادی به شمسی')),
          ],
          selected: {fromGregorian},
          onSelectionChanged: (v) => setState(() => fromGregorian = v.first),
        ),
        TextFormField(
          key: ValueKey(fromGregorian),
          initialValue: typed,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(hintText: fromGregorian ? '2026/12/30' : '1405/10/09'),
          onChanged: (v) => setState(() => typed = v),
        ),
        const SizedBox(height: 16),
        if (g == null)
          const Text('تاریخ را به شکل سال/ماه/روز بنویسید')
        else ...[
          Text(jalaliText(g)),
          Text('${g.day} ${gregorianMonths[g.month - 1]} ${g.year}'),
          if (g.year >= 1921 && g.year <= 2121)
            FilledButton(
              onPressed: () => show(g),
              child: const Text('نمایش در تقویم'),
            ),
        ],
      ],
    );
  }

  Future<void> backup(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: p.getString('events') ?? '[]'));
    if (context.mounted) notify(context, 'پشتیبان در کلیپ‌بورد کپی شد');
  }

  /// Merges a pasted backup; existing events are never removed or replaced.
  Future<void> restore(BuildContext context) async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    var message = 'متن کلیپ‌بورد پشتیبان معتبری نیست';
    try {
      final all = events;
      final seen = {for (final e in all) '${e['d']}|${e['t']}'};
      var added = 0;
      for (final raw in jsonDecode(text) as List) {
        final e = raw as Map;
        final d = e['d'], t = e['t'], n = e['n'] ?? '';
        if (d is! int || d < -20000 || d > 60000 || t is! String || n is! String) {
          throw const FormatException();
        }
        if (t.trim().isNotEmpty && seen.add('$d|$t')) {
          all.add({'d': d, 't': t, 'n': n});
          added++;
        }
      }
      await p.setString('events', jsonEncode(all));
      if (mounted) setState(() {});
      message = faDigits('$added رویداد اضافه شد');
    } on FormatException {
      // keep the default message
    } on TypeError {
      // not a list of objects
    }
    if (context.mounted) notify(context, message);
  }

  void notify(BuildContext context, String message) => showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(content: Text(message, textDirection: TextDirection.rtl)),
  );

  void redraw(Future<bool> write) => setState(() {});

  bool get dark => switch (mode) {
    1 => WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark,
    2 => false,
    3 => true,
    _ => skins[skinIndex].$5,
  };

  @override
  void didChangePlatformBrightness() => setState(() {});

  ThemeData theme(ColorScheme c) => ThemeData(
    colorScheme: c,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface.withValues(alpha: .85),
    ),
    bottomSheetTheme: const BottomSheetThemeData(showDragHandle: true),
  );

  /// Theme gradient, or scheme surfaces when light/dark overrides the theme.
  List<Color> backdrop(Skin s, ColorScheme c) => dark == s.$5
      ? [Color(s.$3), Color(s.$4)]
      : [c.primaryContainer, c.surface];

  Widget glass(ColorScheme c, Widget child) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: c.surface.withValues(alpha: skins[skinIndex].$6),
      borderRadius: BorderRadius.circular(skins[skinIndex].$7),
      border: Border.all(color: c.onSurface.withValues(alpha: .1)),
      boxShadow: [
        BoxShadow(
          color: c.shadow.withValues(alpha: .12),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );

  DateTime? monthStart(int y, int m) {
    try {
      return western ? DateTime.utc(y, m) : jalaliToGregorian(CalDate(y, m, 1));
    } on RangeError {
      return null;
    }
  }

  Widget month(ColorScheme c, int y, int m, {bool mini = false}) {
    final first = monthStart(y, m);
    if (first == null) return const SizedBox();
    final length = western
        ? DateTime.utc(y, m + 1, 0).day
        : jalaliMonthLength(y, m);
    return Directionality(
      textDirection: western ? TextDirection.ltr : TextDirection.rtl,
      child: GridView.count(
        crossAxisCount: 7,
        childAspectRatio: mini ? 1 : density,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          if (!mini)
            for (var i = 0; i < 7; i++)
              Center(child: Text(weekdays[(weekStart + i) % 7].substring(0, 1))),
          for (var i = 0; i < (weekdayIndex(first) - weekStart) % 7; i++)
            const SizedBox(),
          for (var i = 0; i < length; i++)
            mini
                ? FittedBox(
                    child: Text(
                      western ? '${i + 1}' : digits(i + 1),
                      style: TextStyle(
                        color: first.add(Duration(days: i)) == today
                            ? c.primary
                            : null,
                      ),
                    ),
                  )
                : cell(c, first.add(Duration(days: i)), i + 1),
        ],
      ),
    );
  }

  Widget year(ColorScheme c, int y) => LayoutBuilder(
    builder: (_, box) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var m = 1; m <= 12; m++)
          SizedBox(
            width: (box.maxWidth - 8) / 2,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                final d = monthStart(y, m);
                if (d == null) return;
                view = 2;
                select(d);
              },
              child: glass(
                c,
                Column(
                  children: [
                    Text(western ? gregorianMonths[m - 1] : jalaliMonths[m - 1]),
                    month(c, y, m, mini: true),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget week(ColorScheme c) {
    final start = selected.subtract(
      Duration(days: (weekdayIndex(selected) - weekStart) % 7),
    );
    return glass(
      c,
      Column(
        children: [
          for (var i = 0; i < 7; i++)
            Builder(
              builder: (_) {
                final d = start.add(Duration(days: i));
                final titles = [
                  for (final e in events)
                    if (e['d'] == dayKey(d)) e['t'] as String,
                ];
                return ListTile(
                  selected: d == selected,
                  leading: d == today ? const Icon(Icons.today) : null,
                  title: Text(
                    western
                        ? '${weekdays[weekdayIndex(d)]} ${d.day} ${gregorianMonths[d.month - 1]}'
                        : jalaliText(d),
                  ),
                  subtitle: titles.isEmpty ? null : Text(titles.join('، ')),
                  onTap: () => select(d),
                );
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = skins[skinIndex];
    final base = ColorScheme.fromSeed(
      seedColor: Color(accent),
      brightness: dark ? Brightness.dark : Brightness.light,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme(base),
      themeAnimationDuration: speed,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(
            MediaQuery.textScalerOf(context).scale(1) * scale,
          ),
          disableAnimations: !motion || MediaQuery.disableAnimationsOf(context),
        ),
        child: Directionality(textDirection: TextDirection.rtl, child: child!),
      ),
      home: Builder(builder: home),
    );
  }

  Widget home(BuildContext context) {
    final s = skins[skinIndex];
    final c = Theme.of(context).colorScheme;
    final j = gregorianToJalali(selected), h = gregorianToHijri(selected);
    final jText = digits('${j.day} ${jalaliMonths[j.month - 1]} ${j.year}');
    final gText =
        '${selected.day} ${gregorianMonths[selected.month - 1]} ${selected.year}';
    final dir = western ? TextDirection.ltr : TextDirection.rtl;
    final list = events;
    return Scaffold(
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'تقویم',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note),
            label: 'رویدادها',
          ),
          NavigationDestination(icon: Icon(Icons.swap_horiz), label: 'تبدیل'),
        ],
      ),
      floatingActionButton: tab != 0
          ? null
          : FloatingActionButton(
              tooltip: 'رویداد تازه',
              onPressed: () => edit(context),
              child: const Icon(Icons.add),
            ),
      body: AnimatedContainer(
        duration: speed,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: backdrop(s, c),
          ),
        ),
        child: SafeArea(
          child: tab == 1
              ? agenda(context)
              : tab == 2
              ? converter()
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            weekdays[weekdayIndex(selected)],
                            style: TextStyle(fontSize: 18, color: c.primary),
                          ),
                        ),
                        IconButton(
                          tooltip: 'رفتن به تاریخ',
                          icon: const Icon(Icons.event),
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: context,
                              initialDate: selected,
                              firstDate: DateTime(1921),
                              lastDate: DateTime(2121, 12, 31),
                            );
                            if (d != null) select(dateOnly(d));
                          },
                        ),
                        IconButton(
                          tooltip: 'تنظیمات',
                          icon: const Icon(Icons.tune),
                          onPressed: () => settings(context),
                        ),
                      ],
                    ),
                    Text(
                      western ? gText : jText,
                      textDirection: dir,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (secondary)
                    Text(
                      western ? jText : gText,
                      textDirection: western
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      textAlign: TextAlign.right,
                    ),
                    if (showHijri)
                      Text(
                        digits(
                          '${h.day} ${hijriMonths[h.month - 1]} ${h.year} قمری (محاسباتی)',
                        ),
                      ),
                    const SizedBox(height: 16),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('شمسی')),
                        ButtonSegment(value: true, label: Text('میلادی')),
                      ],
                      selected: {western},
                      onSelectionChanged: (v) =>
                          setState(() => western = v.first),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 0, label: Text('روز')),
                        ButtonSegment(value: 1, label: Text('هفته')),
                        ButtonSegment(value: 2, label: Text('ماه')),
                        ButtonSegment(value: 3, label: Text('سال')),
                      ],
                      selected: {view},
                      onSelectionChanged: (v) => setState(() => view = v.first),
                    ),
                    const SizedBox(height: 12),
                    Directionality(
                      textDirection: dir,
                      // chevrons mirror themselves in right-to-left layouts
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'قبلی',
                            onPressed: () => move(-1),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Expanded(
                            child: TextButton(
                              onPressed: () => select(today),
                              child: const Text('امروز'),
                            ),
                          ),
                          IconButton(
                            tooltip: 'بعدی',
                            onPressed: () => move(1),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: speed,
                      child: KeyedSubtree(
                        key: ValueKey((
                          view,
                          western,
                          western ? selected.year : j.year,
                          western ? selected.month : j.month,
                        )),
                        child: switch (view) {
                          1 => week(c),
                          2 => glass(
                            c,
                            month(
                              c,
                              western ? selected.year : j.year,
                              western ? selected.month : j.month,
                            ),
                          ),
                          3 => year(c, western ? selected.year : j.year),
                          _ => list.any((e) => e['d'] == dayKey(selected))
                              ? const SizedBox()
                              : glass(c, const Text('رویدادی برای این روز نیست')),
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < list.length; i++)
                      if (list[i]['d'] == dayKey(selected))
                        ListTile(
                          leading: Icon(
                            Icons.circle,
                            size: 10,
                            color: c.primary,
                          ),
                          title: Text(list[i]['t'] as String),
                          subtitle: (list[i]['n'] as String? ?? '').isEmpty
                              ? null
                              : Text(list[i]['n'] as String),
                          onTap: () => edit(context, i),
                          trailing: IconButton(
                            tooltip: 'حذف',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => remove(i),
                          ),
                        ),
                    const SizedBox(height: 72),
                  ],
                ),
        ),
      ),
    );
  }

  Widget cell(ColorScheme c, DateTime date, int number) {
    final on = date == selected;
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => select(date),
      child: AnimatedContainer(
        duration: speed,
        margin: const EdgeInsets.all(3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? c.primary : c.primary.withValues(alpha: 0),
          border: date == today ? Border.all(color: c.primary, width: 2) : null,
        ),
        child: Text(
          (western ? '$number' : digits(number)) +
              (events.any((e) => e['d'] == dayKey(date)) ? '\n•' : ''),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: on ? FontWeight.bold : null,
            color: on
                ? c.onPrimary
                : weekdayIndex(date) == 6
                ? c.error
                : c.onSurface,
          ),
        ),
      ),
    );
  }

  void settings(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => StatefulBuilder(
      builder: (context, refresh) {
        void save(Future<bool> write) {
          redraw(write);
          refresh(() {});
        }

        return Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    leading: const Icon(Icons.palette),
                    title: const Text('گالری پوسته‌ها'),
                    onTap: () => themes(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.widgets),
                    title: const Text('ویجت‌ها'),
                    subtitle: const Text(
                      'تاریخ، ماه، دو تقویم، ساعت، رویدادها، شمارش معکوس، هفته، فشرده. برای افزودن، صفحهٔ اصلی گوشی را نگه دارید و «ویجت‌ها» را بزنید.',
                    ),
                  ),
                  for (final (key, label, value) in [
                    ('defaultWestern', 'تقویم پیش‌فرض میلادی', p.getBool('defaultWestern') ?? false),
                    ('latin', 'اعداد لاتین', latin),
                    ('secondary', 'نمایش تقویم دوم', secondary),
                    ('motion', 'پویانمایی', motion),
                  ])
                    SwitchListTile(
                      title: Text(label),
                      value: value,
                      onChanged: (v) => save(p.setBool(key, v)),
                    ),
                  for (final (key, label, names, values, current) in [
                    ('view', 'نمای پیش‌فرض', ['روز', 'هفته', 'ماه', 'سال'], [0, 1, 2, 3], p.getInt('view') ?? 2),
                    ('mode', 'حالت ظاهر', ['پوسته', 'سیستم', 'روشن', 'تیره'], [0, 1, 2, 3], mode),
                    ('scale', 'اندازهٔ متن', ['کوچک', 'معمولی', 'بزرگ'], [.9, 1.0, 1.15], scale),
                    ('density', 'تراکم تقویم', ['باز', 'معمولی', 'فشرده'], [.85, 1.0, 1.25], density),
                  ]) ...[
                    Text(label),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (var i = 0; i < names.length; i++)
                          ChoiceChip(
                            label: Text(names[i]),
                            selected: current == values[i],
                            onSelected: (_) => save(
                              values[i] is int
                                  ? p.setInt(key, values[i] as int)
                                  : p.setDouble(key, values[i] as double),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const Text('رنگ تأکیدی'),
                  Wrap(
                    spacing: 12,
                    children: [
                      for (final a in [0xFF7AA2FF, 0xFF43C59E, 0xFFE070C8, 0xFFE09B45, 0xFFD95763])
                        IconButton(
                          icon: Icon(accent == a ? Icons.check_circle : Icons.circle, color: Color(a)),
                          onPressed: () => save(p.setInt('accent', a)),
                        ),
                    ],
                  ),
                  SwitchListTile(
                    title: const Text('نمایش تاریخ قمری'),
                    value: showHijri,
                    onChanged: (v) => save(p.setBool('hijri', v)),
                  ),
                  ListTile(
                    leading: const Icon(Icons.upload),
                    title: const Text('کپی پشتیبان رویدادها'),
                    onTap: () => backup(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.download),
                    title: const Text('بازیابی از کلیپ‌بورد'),
                    onTap: () => restore(context),
                  ),
                  const Text('آغاز هفته'),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (var i = 0; i < 3; i++)
                        ChoiceChip(
                          label: Text(weekdays[i]),
                          selected: weekStart == i,
                          onSelected: (_) => save(p.setInt('weekStart', i)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  void themes(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => StatefulBuilder(
        builder: (context, refresh) => Scaffold(
          appBar: AppBar(title: const Text('گالری پوسته‌ها')),
          body: GridView.count(
            crossAxisCount: 2,
            padding: const EdgeInsets.all(16),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: [
              for (var i = 0; i < skins.length; i++)
                InkWell(
                  onTap: () {
                    p.remove('accent');
                    p.setInt('mode', 0);
                    redraw(p.setInt('skin', i));
                    refresh(() {});
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(skins[i].$7),
                      gradient: LinearGradient(
                        colors: [Color(skins[i].$3), Color(skins[i].$4)],
                      ),
                      border: Border.all(
                        color: Color(skins[i].$2),
                        width: i == skinIndex ? 4 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          backgroundColor: Color(skins[i].$2),
                          child: i == skinIndex ? const Icon(Icons.check) : null,
                        ),
                        Text(
                          skins[i].$1,
                          style: TextStyle(
                            color: skins[i].$5 ? Colors.white : Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
