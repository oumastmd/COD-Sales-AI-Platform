#!/usr/bin/env python3
"""Fills the journal of docs/10-validation/results.md.  Usage: results.py ID STATUS "note"   |   results.py --defect ID "defect" "cause" "fix" "retest" """
import re, sys, datetime
P = 'docs/10-validation/results.md'
s = open(P).read()
if sys.argv[1] == '--defect':
    _, _, id_, d, cause, fix, retest = sys.argv
    n = len(re.findall(r'^\| \d+ \|', s, re.M)) + 1
    row = f'| {n} | {id_} | {d} | {cause} | {fix} | {retest} |\n'
    s = s.rstrip('\n') + '\n' if s.endswith('\n') else s
    s = re.sub(r'(\| \| \| \| \| \| \|\n)?$', '', s) if False else s
    s = s.replace('| | | | | | |\n', '', 1)
    s = s.rstrip('\n') + '\n' + row
else:
    _, id_, status, note = sys.argv
    today = datetime.date.today().strftime('%d/%m/%Y')
    s, n = re.subn(rf'^\| {id_} \|[^\n]*\n', f'| {id_} | {status} | {today} | {note} |\n', s, flags=re.M)
    assert n == 1, id_
open(P, 'w').write(s)
