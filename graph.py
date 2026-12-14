"""Adds the Isshin states to the player behavior graph.  graph.py <vanilla.xml> <out.xml>   Moves: moves.json
Attacks: event W_<state> -> new state in AttackRight_SM -> selector with offsetType 0 (plays the named clip whatever the weapon is,
the game's own pattern, see SwordArtsStandDodge_CMSG -> a757_040010).
Stance: idle, walk and sprint selectors are wrapped in a selector on the new variable IsshinStance (0 = the untouched vanilla branch)."""
import sys, os, json, struct
sys.path.insert(0, r'D:\game_demo\er-analysis-tools\scripts')
from copy import deepcopy
from hkxml import Graph
CFG = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'moves.json'), encoding='utf-8'))
g = Graph(sys.argv[1])
def nm(o, k='name'):
    f = o.find(f"record/field[@name='{k}']"); return None if f is None else f[0].get('value')
one = lambda kind, name: next(o for o in g.by_kind[kind] if nm(o) == name)
sd = g.by_kind['hkbBehaviorGraphStringData'][0]; gd = g.by_kind['hkbBehaviorGraphData'][0]; vs = g.by_kind['hkbVariableValueSet'][0]
events, infos, anims, varnames = (g.field(*x) for x in ((sd, 'eventNames'), (gd, 'eventInfos'), (sd, 'animationNames'), (sd, 'variableNames')))
ANIM = {}


def add_string(arr, text):
    e = deepcopy(arr[-1]); e.set('value', text); g.append(arr, e); return len(arr) - 1


def clip_like(old, anim):
    name = f'a723_{anim:06d}'
    if name not in ANIM: ANIM[name] = add_string(anims, f'..\\..\\..\\..\\Model\\chr\\c0000\\hkx\\a723\\{name}.hkx')
    c = g.clone(old); g.set(c, 'name', name + '.hkx'); g.set(c, 'animationName', name); g.set(c, 'animationInternalId', ANIM[name]); return c


def selector_like(old, anim, name):
    """copy of a CMSG that plays only the Isshin clip"""
    clip = clip_like(g.children(old)[0], anim); s = g.clone(old); g.set(s, 'name', name); g.set(s, 'offsetType', 0); g.set(s, 'animId', anim)
    g.set(s, 'changeTypeOfSelectedIndexAfterActivate', 0); set_gens(s, [clip]); return s


def set_gens(o, items):
    a = g.field(o, 'generators'); p0 = deepcopy(a[0])
    for p in list(a): a.remove(p)
    for i in items: p = deepcopy(p0); p.set('id', i.get('id')); a.append(p)
    a.set('count', str(len(items)))


sm = one('hkbStateMachine', 'AttackRight_SM'); states = g.children(sm, 'states'); tr = g.field(g.by_id[g.ptr(sm, 'wildcardTransitions')], 'transitions')
f = lambda t, k: t.find(f"field[@name='{k}']")[0]; sid = max(int(nm(s, 'stateId')) for s in states)
for m in CFG['attacks']:
    old = next(s for s in states if nm(s) == m['like']); sel0 = g.by_id[g.ptr(old, 'generator')]; assert g.kind(sel0) == 'CustomManualSelectorGenerator'
    ev = add_string(events, 'W_' + m['state']); g.append(infos, deepcopy(infos[-1])); assert len(infos) == len(events); sid += 1
    sel = selector_like(sel0, m['id'], m['state'] + '_CMSG')
    if 'start' in m:
        v = struct.unpack('>f', struct.pack('>f', m['start']))[0]; r = g.field(g.children(sel)[0], 'startTime'); assert r.tag == 'real' and r.get('dec') == '0'
        r.set('dec', repr(m['start'])); r.set('hex', '#' + struct.pack('>d', v).hex())
    st = g.clone(old); g.set(st, 'name', m['state']); g.set(st, 'stateId', sid); g.field(st, 'generator').set('id', sel.get('id'))
    arr = g.field(sm, 'states'); p = deepcopy(arr[-1]); p.set('id', st.get('id')); g.append(arr, p)
    src = [t for t in tr if f(t, 'toStateId').get('value') == nm(old, 'stateId')]; assert len(src) == 1, (m['like'], len(src))
    t = deepcopy(src[0]); f(t, 'eventId').set('value', str(ev)); f(t, 'toStateId').set('value', str(sid)); g.append(tr, t)
    print(m['state'], 'event', ev, 'state', sid, m['id'])

# ---- stance variable, a copy of MoveWeightIndex's declaration
vi = [x.get('value') for x in varnames].index('MoveWeightIndex'); var = add_string(varnames, 'IsshinStance')
for arr in (g.field(gd, 'variableInfos'), g.field(gd, 'variableBounds'), g.field(vs, 'wordVariableValues')):
    assert len(arr) == var; g.append(arr, deepcopy(arr[vi]))
g.field(vs, 'wordVariableValues')[-1].find("field[@name='value']/integer").set('value', '0')
weight = one('hkbManualSelectorGenerator', 'WalkFrontWeight_Selector'); bind = g.clone(g.by_id[g.ptr(weight, 'variableBindingSet')])
bind.find(".//field[@name='variableIndex']/integer").set('value', str(var))


def wrap(target, isshin, holders):
    w = g.clone(weight); g.set(w, 'name', nm(target) + '_IsshinStance'); g.field(w, 'variableBindingSet').set('id', bind.get('id')); set_gens(w, [target, isshin])
    for p in holders: p.set('id', w.get('id'))


inc = g.incoming(); n = 0
def owner(p):
    while p.tag != 'object': p = p.getparent()
    return p
for c in list(g.by_kind['CustomManualSelectorGenerator']):
    a = int(nm(c, 'animId'))
    stop = str(a) in CFG['stop']
    if nm(c, 'offsetType') != '11' or (a not in CFG['stance'] and not stop): continue
    if stop:
        if nm(c).startswith('Stealth'): print('left alone:', nm(c)); continue
        target = c
    elif a == 0:
        if nm(c) != 'Idle_CMSG': continue
        target = c
    else:
        target = owner(inc[c.get('id')][0])
        if 'Weight' not in nm(target) or nm(target).startswith('Stealth'): print('left alone:', nm(c), 'in', nm(target)); continue
    holders = list(inc[target.get('id')]); wrap(target, selector_like(c, a, nm(c) + '_Isshin'), holders); n += 1
    print('stance', nm(target), '<-', [nm(owner(p)) for p in holders])
# ---- guard: every selector on the guard style; weapons use its third branch ("small")
G = {int(k): int(k) for k in CFG['guard']}; G.update({int(k): v for k, v in CFG['guard_same'].items()}); hold = g.incoming()
for s in list(g.by_kind['hkbManualSelectorGenerator']):
    b = g.ptr(s, 'variableBindingSet'); ch = g.children(s)
    if b not in g.by_id or len(ch) < 4 or g.kind(ch[2]) != 'CustomManualSelectorGenerator' or int(nm(ch[2], 'animId')) not in G: continue
    v = [varnames[int(x.get('value'))].get('value') for x in g.by_id[b].findall(".//field[@name='variableIndex']/integer")]
    if v not in (['IndexGuardStyle'], ['IndexGuard']) or 'Stealth' in nm(s) or 'Ride' in nm(s): print('left alone:', nm(s), v); continue
    a = G[int(nm(ch[2], 'animId'))]; wrap(s, selector_like(ch[2], a, nm(ch[2]) + '_Isshin'), hold[s.get('id')]); n += 1; print('guard', nm(s), a, 'used', len(hold[s.get('id')]))
print('wrapped', n); g.write(sys.argv[2])
