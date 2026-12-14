"""Every event, state and variable name of a graph must be in the game's three name tables.  registered.py <graph.xml>"""
import re, sys
sys.path.insert(0, r'D:\game_demo\er-analysis-tools\scripts')
from hkxml import Graph
g = Graph(sys.argv[1]); sd = g.by_kind['hkbBehaviorGraphStringData'][0]; v = lambda k: [x.get('value') for x in g.field(sd, k)]
for what, names, f in (('events', v('eventNames'), 'eventnameid'), ('states', [g.val(o, 'name') for o in g.by_kind['hkbStateMachine::StateInfo']], 'statenameid'), ('variables', v('variableNames'), 'variablenameid')):
    for where in ('base', 'build'):
        t = open(rf'D:\game_demo\er-isshin-dual\{where}\action\{f}.txt', 'rb').read(); reg = re.findall(rb'^(\d+)\s*=\s*"([^"]*)"', t, re.M); s = {n.decode() for _, n in reg}
        print(what, len(names), where, 'table', len(reg), re.search(rb'Num\s*=\s*(\d+)', t)[1].decode(), 'ids ok', [int(i) for i, _ in reg] == list(range(1, len(reg) + 1)) or sorted(int(i) for i, _ in reg) == list(range(1, len(reg) + 1)), 'missing', [n for n in names if n not in s][:25])
