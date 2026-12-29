import subprocess, sys, datetime as dt
from convertdate import islamic
rows = subprocess.check_output([sys.argv[1], 'run', 'bin/dump.dart'], text=True).split('\n')
bad = 0
for r in filter(None, rows):
    g, _, h, _ = r.split()
    d = dt.date.fromisoformat(g)
    bad += h != '%d-%d-%d' % islamic.from_gregorian(d.year, d.month, d.day)
print('Tabular Hijri vs convertdate mismatches:', bad)
sys.exit(bool(bad))
