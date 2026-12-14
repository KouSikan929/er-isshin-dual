"""Walks the vanilla graph and the packed one side by side from the root; prints every difference."""
import sys
sys.path.insert(0, r'D:\game_demo\er-analysis-tools\scripts')
from hkxml import Graph, dump
a, b = Graph(sys.argv[1]), Graph(sys.argv[2])
print('objects', len(a.by_id), len(b.by_id), {k: len(b.by_kind[k]) - len(a.by_kind[k]) for k in b.by_kind if len(b.by_kind[k]) != len(a.by_kind[k])})
seen = {}; todo = []; diffs = []; used = set()
def skip(y):
    # a stance wrapper stands for its first branch, the vanilla one
    o = b.by_id.get(y); n = o is not None and o.find("record/field[@name='name']/string")
    if n is not None and n is not False and (n.get('value') or '').endswith('_IsshinStance'): wraps.append(n.get('value')); return b.children(o)[0].get('id')
    return y
wraps = []
def pair(x, y, where):
    y = skip(y)
    if (x in a.by_id) != (y in b.by_id): diffs.append((where, 'pointer', x, y)); return
    if x not in a.by_id: return
    if x in seen:
        if seen[x] != y: diffs.append((where, 'other target', x, y))
        return
    seen[x] = y; used.add(y); todo.append((x, y))
def cmp(p, q, where):
    if p.tag != q.tag: diffs.append((where, 'tag', p.tag, q.tag)); return
    if p.tag == 'pointer': pair(p.get('id'), q.get('id'), where); return
    ka = {k: v for k, v in p.attrib.items() if k not in ('id', 'typeid', 'elementtypeid', 'count')}; kb = {k: v for k, v in q.attrib.items() if k not in ('id', 'typeid', 'elementtypeid', 'count')}
    if ka != kb: diffs.append((where, 'value', ka, kb))
    if len(p) != len(q):
        diffs.append((where, 'length', len(p), len(q)))
    for i, (c, d) in enumerate(zip(p, q)): cmp(c, d, where + '/' + (c.get('name') or str(i)))
r = lambda g: g.by_kind['hkRootLevelContainer'][0].get('id')
pair(r(a), r(b), 'root')
while todo:
    x, y = todo.pop(); X, Y = a.by_id[x], b.by_id[y]
    n = X.find("record/field[@name='name']/string")
    if a.kind(X) != b.kind(Y): diffs.append((x, 'kind')); continue
    cmp(X, Y, a.kind(X) + ':' + (n.get('value') if n is not None and n.get('value') else x))
print('stance wrappers passed', len(wraps))
print('vanilla objects reached', len(seen), 'differences', len(diffs))
for d in diffs: print(d)
print('new objects:')
for o in b.by_id.values():
    if o.get('id') not in used and '-v' in sys.argv: print(dump(o)[:2600])
