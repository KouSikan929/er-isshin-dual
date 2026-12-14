"""Registers the new behavior events, states and variable: the game only accepts names listed in action\\eventnameid.txt, statenameid.txt
and variablenameid.txt. Appended at the end, existing numbers unchanged; the NULs at the end are archive padding."""
import os, re, json
H = os.path.dirname(os.path.abspath(__file__)); S = [m['state'] for m in json.load(open(H + r'\moves.json', encoding='utf-8'))['attacks']]
for f, names in (('eventnameid', ['W_' + s for s in S]), ('statenameid', S), ('variablenameid', ['IsshinStance'])):
    b = open(rf'{H}\base\action\{f}.txt', 'rb').read().rstrip(b'\0 '); n = int(re.search(rb'^Num\s*=\s*(\d+)', b, re.M)[1]); b = b.rstrip(b'\n') + b'\n'
    for k, s in enumerate(names, 1):
        assert b'"' + s.encode() + b'"' not in b; b += b'%d = "%s"\n' % (n + k, s.encode())
    b = re.sub(rb'^(Num\s*=\s*)\d+', lambda m: m[1] + b'%d' % (n + len(names)), b, count=1, flags=re.M)
    open(rf'{H}\build\action\{f}.txt', 'wb').write(b); print(f, n, '->', n + len(names))
