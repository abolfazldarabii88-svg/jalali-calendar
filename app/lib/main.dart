import 'package:flutter/material.dart';
import 'package:jalali_core/calendar.dart';

void main() => runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2F6F8F)),
      darkTheme: ThemeData(colorSchemeSeed: const Color(0xFF2F6F8F), brightness: Brightness.dark),
      home: const Directionality(textDirection: TextDirection.rtl, child: Home()),
    ));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  DateTime today = dateOnly(DateTime.now());
  late CalDate selected = gregorianToJalali(today);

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
    if (s == AppLifecycleState.resumed) setState(() => today = dateOnly(DateTime.now()));
  }

  void move(int months) => setState(() => selected = addJalaliMonths(selected, months));

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final g = jalaliToGregorian(selected);
    final h = gregorianToHijri(g);
    final first = weekdayIndex(jalaliToGregorian(CalDate(selected.year, selected.month, 1)));
    final length = jalaliMonthLength(selected.year, selected.month);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topRight, end: Alignment.bottomLeft,
            colors: [c.primaryContainer, c.surface])),
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text(weekdays[weekdayIndex(g)], style: const TextStyle(fontSize: 18)),
            Text(faDigits('${selected.day} ${jalaliMonths[selected.month - 1]} ${selected.year}'),
                style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800)),
            Text('${g.year}-${g.month}-${g.day} میلادی'),
            Text(faDigits('${h.day} ${hijriMonths[h.month - 1]} ${h.year} قمری (محاسباتی)')),
            const SizedBox(height: 16),
            Row(children: [
              IconButton(tooltip: 'سال قبل', onPressed: () => move(-12), icon: const Icon(Icons.keyboard_double_arrow_right)),
              IconButton(tooltip: 'ماه قبل', onPressed: () => move(-1), icon: const Icon(Icons.chevron_right)),
              Expanded(child: TextButton(
                  onPressed: () => setState(() => selected = gregorianToJalali(today)),
                  child: const Text('امروز'))),
              IconButton(tooltip: 'ماه بعد', onPressed: () => move(1), icon: const Icon(Icons.chevron_left)),
              IconButton(tooltip: 'سال بعد', onPressed: () => move(12), icon: const Icon(Icons.keyboard_double_arrow_left)),
            ]),
            Card(
              color: c.surface.withValues(alpha: 0.7),
              child: GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(8),
                children: [
                  for (final w in weekdays) Center(child: Text(w.substring(0, 1))),
                  for (var i = 0; i < first; i++) const SizedBox(),
                  for (var d = 1; d <= length; d++) day(c, d),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget day(ColorScheme c, int d) {
    final date = CalDate(selected.year, selected.month, d);
    final g = jalaliToGregorian(date);
    final isSelected = d == selected.day;
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => setState(() => selected = date),
      child: Container(
        margin: const EdgeInsets.all(3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected ? c.primary : null,
          border: g == today ? Border.all(color: c.primary, width: 2) : null,
        ),
        child: Text(faDigits(d), style: TextStyle(
            color: isSelected ? c.onPrimary : weekdayIndex(g) == 6 ? c.error : c.onSurface)),
      ),
    );
  }
}
