import subprocess, sys, datetime as dt
from persiantools.jdatetime import JalaliDate
from hijridate import Gregorian
dart = sys.argv[1] if len(sys.argv) > 1 else 'dart'
rows = subprocess.check_output([dart, 'run', 'bin/dump.dart'], text=True).split('\n')
n = bad = hn = hsame = hfar = 0
for r in filter(None, rows):
    g, j, h, w = r.split()
    d = dt.date.fromisoformat(g); p = JalaliDate(d); n += 1
    bad += j != f'{p.year}-{p.month}-{p.day}' or int(w) != (d.weekday() + 2) % 7
    if 1938 <= d.year <= 2076:
        u = Gregorian(d.year, d.month, d.day).to_hijri()
        hn += 1; same = h == f'{u.year}-{u.month}-{u.day}'; hsame += same
print(f'Jalali/weekday: {n} days, {bad} mismatches')
print(f'Tabular Hijri equals Umm al-Qura on {hsame}/{hn} days ({100*hsame/hn:.1f}%)')
for x in ('2026-12-20', '2026-12-29'):
    print(next(r for r in rows if r.startswith(x)))
sys.exit(bool(bad))
