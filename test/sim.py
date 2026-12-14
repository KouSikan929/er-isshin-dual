"""Plays button presses in real Lua (engine stubbed as in er-left-skill\\test\\sim.py) and checks which behavior event is fired.
Base = the 5143 version (old\\5143), plus jump R1 / R2, tap L1 and L2."""
import re
from lupa import lua51
H = r'D:\game_demo\er-isshin-dual'
src0 = open(r'D:\game_demo\er-left-skill\test\sim.py', encoding='utf-8').read(); STUB = re.search(r'STUB = r"""(.*?)"""', src0, re.S).group(1)
def load(path):
    lua = lua51.LuaRuntime(); lua.execute(STUB); lua.execute(open(path, encoding='utf-8-sig').read())
    lua.execute("""setmetatable(_G, {__index = function(t, k)
  if type(k)=='string' and k:match('^[A-Z][A-Z0-9_]+$') then return k end
  if type(k)=='string' and k:match('^Event_') then return {'W_'..k:sub(7)} end
  return dummy end})
 local e0=env; sim.sp={} sim.vars={} sim.com=0 sim.ride=0 sim.press={} sim.hold={} sim.fp=TRUE sim.mp=100 sim.stamina=100 sim.acts={} sim.special=FALSE
 function env(id,a,b)
   if id==GetStamina then return sim.stamina end if id==IsCOMPlayer then return sim.com end if id==IsOnMount then return sim.ride end
   if id==GetSpEffectID then return sim.sp[a] and TRUE or FALSE end
   if id==ActionRequest then return sim.press[a] and TRUE or FALSE end
   if id==ActionDuration then return sim.hold[a] and 300 or 0 end
   if id==HasEnoughArtsPoints then return sim.fp end if id==GetFP then return sim.mp end if id==IsSpecialTransitionPossible then return sim.special end
   if id==GetEquipWeaponSpecialCategoryNumber then return 25 end
   if id==GetGuardMotionCategory then return 2 end
   return e0(id,a,b) end
 hkbSetVariable=function(n,v) sim.vars[n]=v end
 local a0=act; function act(id,n,v) if id==SetHavokVariable then sim.vars[n]=v end sim.acts[#sim.acts+1]=tostring(id)..':'..tostring(n)..':'..tostring(v) if id==ClearSpEffect then sim.sp[n]=nil end end
 local no=function() return FALSE end
 for _,f in ipairs{'ExecPassiveAction','ExecWeaponChange','ExecEvasion','ExecItem','ExecMagic','ExecQuickTurnOnCancelTiming','ExecQuickTurn','ExecJump','ExecHandChange','ExecGuardOnCancelTiming','MoveStartonCancelTiming','ExecGesture','IsEnableSpecialAttack','LadderStart'} do _G[f]=no end
 BTN={R1=ACTION_ARM_R1,R2=ACTION_ARM_R2,L1=ACTION_ARM_L1,L2=ACTION_ARM_L2,E=ACTION_ARM_ACTION}
 function buttons(p,h) sim.press={} sim.hold={} for k in (p or ''):gmatch('%w+') do sim.press[BTN[k]]=true sim.hold[BTN[k]]=true end for k in (h or ''):gmatch('%w+') do sim.hold[BTN[k]]=true end end
 function marks(list) sim.sp={} for k in (list or ''):gmatch('%d+') do sim.sp[tonumber(k)]=true end end
 function wear(r,l,style,com) sim.cat[1]=_G['WEAPON_CATEGORY_'..r] sim.cat[0]=_G['WEAPON_CATEGORY_'..l] sim.com=com or 0 c_Style=style or 1 c_IsEnableSwordArts=TRUE c_SwordArtsHand=1 c_SwordArtsID=100 c_HasActionRequest=TRUE g_LeftArts_Phase=0 end
 function fire(ev) sim.events={} ExecEventAllBody(ev) return sim.events[1] end
 function go(f) sim.events={} sim.acts={} f() return table.concat(sim.events,' ') end
 function attack(r1,r2,guard) return go(function() ExecAttack(r1 or 'W_AttackRightLight1',r2 or 'W_AttackRightHeavy1Start','W_AttackLeftLight1','W_AttackLeftHeavy1','W_AttackBothLight1','W_AttackBothHeavy1Start',guard or FALSE,0,FALSE,FALSE,FALSE) end) end
 function state(n) return go(function() _G['AttackIsshin'..n..'_onUpdate']() end) end
 function guardstate() sim.vars.MoveSpeedLevelReal=0 return go(function() GuardCommonFunction(FALSE,ALLBODY,FALSE) end) end
 function trace() return table.concat(sim.events,' ')..'|'..table.concat(sim.acts,' ') end
 function tick(n) for i=1,n do IsshinDual_Update() end return sim.vars.IsshinStance or 0 end""")
    return lua, lua.globals()
lua, g = load(H + r'\build\action\script\c0000.hks'); bad = n = 0
def ok(name, got, want):
    global bad, n
    n += 1
    if got != want: bad += 1; print('BAD ', name, '->', got, 'wanted', want)
A = 'W_AttackIsshin'
def press(name, keys, want, marks='', r1=None, r2=None, hold='', guard=None):
    g.buttons(keys, hold); g.marks(marks); ok(name, g.attack(r1, r2, lua.eval('TRUE') if guard else None), want and A + want or '')
def follow(state, keys, want, marks='', hold=''):
    g.buttons(keys, hold); g.marks(marks); ok(f'{state} [{marks}] + {keys} hold {hold}', g.state(state), A + want if want else '')

M = dict(lua.eval('g_IsshinDual_Map').items())
for r in ('STRAIGHT_SWORD', 'CURVEDSWORD', 'KATANA', 'RAPIER', 'LARGE_RAPIER', 'SHORT_SWORD'):
    for l in ('SPEAR', 'LARGE_SPEAR', 'HALBERD', 'LARGE_SCYTHE'):
        g.wear(r, l); g.g_ComboReset = 0; g.marks('')
        for ev in M: ok(f'{r}+{l} {ev}', g.fire(ev), M[ev])
        g.buttons('R1'); ev = g.attack(); chain = [ev]
        for _ in range(5): ev = g.state(ev[len(A):]); chain.append(ev)
        ok(r + ' combo', ' '.join(c.replace(A, '') for c in chain), 'Light1 Light2 Light3 Light4 Light5 Light1')
        press('L2', 'L2', 'Sweep'); press('L2 in guard', 'L2', 'Sweep', hold='L1', guard=1); press('E+L2', 'L2', '', hold='E'); press('R2', 'R2', 'Heavy1Start'); press('guard R2', 'R2', 'Heavy1Start', hold='L1', guard=1); press('after block', 'R2', 'HeavyCounter', marks='174', guard=1)
g.wear('KATANA', 'HALBERD')
for a, b, want in (('Heavy1Start', 'R2', 'Heavy2Start'), ('Heavy1End', 'R2', 'Heavy2Start'), ('Heavy2End', 'R2', 'Heavy1Start'), ('Heavy1End', 'R1', 'Light2'), ('Light3', 'R2', 'Heavy1Start'), ('LightDash', 'R1', 'Light2'), ('LightStep', 'R1', 'Light2'), ('Backstep', 'R1', 'Light2'), ('HeavyDash', 'R2', 'Heavy1Start'), ('HeavyCounter', 'R1', 'Light2'),
    ('Light1', 'L2', 'Sweep'), ('Heavy1End', 'L2', 'Sweep'), ('Sweep', 'L2', 'Sweep'), ('Sweep', 'R1', 'Light1'), ('Thrust', 'R1', 'Light1'), ('Thunder', 'R2', 'Heavy1Start'), ('DeflectR', 'R1', 'Light1'), ('DeflectL', 'R2', 'Heavy1Start')): follow(a, b, want)
# tap = the first move to its end, held = the other one
lua.execute("local e3=env function env(id,a,b) if id==ActionDuration and a==ACTION_ARM_R2 and sim.r2 then return sim.r2 end return e3(id,a,b) end")
for a, z in (('Heavy1Start', 'Heavy1End'), ('Heavy2Start', 'Heavy2End')):
    for ms, mark, want in ((0, '100280', ''), (200, '100280', ''), (310, '100280', z), (900, '', '')): lua.execute(f'sim.r2={ms}'); follow(a, '', want, mark)
lua.execute('sim.r2=nil')
# L2 pays a fixed number of FP whatever the weapon's own skill costs: rows that take 1, 2, 4, .. FP
def took(): return sorted(int(x.split(':')[1]) - 9005901 for x in lua.eval("table.concat(sim.acts,' ')").split() if x.startswith(str(lua.eval('AddSpEffect')) + ':90059'))
ok('free by default', lua.eval('ISSHINDUAL_ARTS_FP'), 0); lua.execute('sim.fp=FALSE sim.mp=0 sim.acts={}'); press('default: L2 without FP', 'L2', 'Sweep'); ok('default takes nothing', took(), [])
lua.execute('ISSHINDUAL_ARTS_FP=10 sim.mp=9 sim.acts={}'); press('9 FP L2', 'L2', ''); ok('nothing taken', took(), []); lua.execute('sim.mp=10'); press('10 FP L2', 'L2', 'Sweep'); ok('10 FP taken', took(), [1, 3])
lua.execute('ISSHINDUAL_ARTS_FP=0 sim.mp=0 sim.acts={}'); press('free L2', 'L2', 'Sweep'); ok('free takes nothing', took(), []); lua.execute('ISSHINDUAL_ARTS_FP=63 sim.mp=62'); press('63 FP, has 62', 'L2', '')
lua.execute('sim.mp=63 sim.acts={}'); press('63 FP', 'L2', 'Sweep'); ok('63 = all six rows', took(), [0, 1, 2, 3, 4, 5]); lua.execute('ISSHINDUAL_ARTS_FP=0 sim.mp=100 sim.acts={}')
press('R1 takes no FP', 'R1', 'Light1'); ok('no FP row', took(), []); ok('no reserve of the weapon skill', 'ReserveArtsPointsUse' in lua.eval("table.concat(sim.acts,' ')") or str(lua.eval('ReserveArtsPointsUse')) + ':' in lua.eval("table.concat(sim.acts,' ')"), False)
lua.execute('sim.fp=TRUE; sim.stamina=0'); press('no stamina L2', 'L2', ''); lua.execute('sim.stamina=100')
g.buttons('L2', ''); ok('weapon stance skill blocked', lua.eval('ExecArtsStance(ALLBODY)==FALSE'), True); lua.execute('ISSHINDUAL_ARTS=0'); ok('L2 switched off', A in g.attack(), False); lua.execute('ISSHINDUAL_ARTS=1')
# ---- deflect: frame by frame, 1/60 s, with the real guard function
lua.execute("""sim.dt=1000/60 local e2=env function env(id,a,b) if id==ObtainedDT then return sim.dt end if id==GetReceivedDamageType then return sim.dmg or 0 end if id==GetFallHeight then return sim.height or 0 end if id==IsFalling then return sim.falling or FALSE end return e2(id,a,b) end
 function hold_guard(frames) buttons('L1','') local out='' for i=1,frames do IsshinDual_Update() if i>1 then buttons('','L1') end out=out..guardstate() end buttons('','') for i=1,3 do IsshinDual_Update() local r=guardstate() if r~='' then return out..r end end return out end
 function idle(n) buttons('','') for i=1,n do IsshinDual_Update() end end""")
def tap(frames): g.marks(''); r = g.hold_guard(frames); g.idle(3); return r
ok('tap 1', tap(1), A + 'DeflectR'); ok('tap 5', tap(5), A + 'DeflectL'); ok('tap 15', tap(15), A + 'DeflectR'); r = tap(40); ok('long hold ends the guard', (A in r, r != ''), (False, True)); ok('tap after a hold', tap(4), A + 'DeflectL')
lua.execute("WeaponCategoryID={{WEAPON_CATEGORY_HALBERD,FALSE,TRUE}}"); lua.execute('ISSHINDUAL_GUARD=0'); ok('guard off', A in tap(3), False); lua.execute('ISSHINDUAL_GUARD=1')
g.buttons('', ''); lua.execute('IsshinDual_Update() sim.events={} guardstate()'); ok('request only, never seen held', lua.eval('sim.events[1]'), A + 'DeflectR')
def hurt(marks, kind): g.marks(marks); lua.execute(f'g_IsshinDual_Success=0 sim.dmg={kind} sim.acts={{}} IsshinDual_OnDamage()'); a = lua.eval("table.concat(sim.acts,' ')"); return ('9000051' in a, '10200' in a, g.g_IsshinDual_Success > 0)
ok('perfect', hurt('9000050 102001', 'DAMAGE_TYPE_GUARD'), (True, True, True)); press('R2 after a deflect', 'R2', 'HeavyCounter', marks='9000050'); press('only once', 'R2', 'Heavy1Start')
ok('late', hurt('9000050', 'DAMAGE_TYPE_GUARD'), (True, False, False)); ok('not guarded', hurt('9000050 102001', '0'), (False, False, False)); ok('plain guard', hurt('', 'DAMAGE_TYPE_GUARD'), (False, False, False)); hurt('9000050 102001', 'DAMAGE_TYPE_GUARD'); g.idle(90); press('too late', 'R2', 'Heavy1Start')
# ---- jump: the real JumpCommonFunction, button at a given frame
lua.execute("""function land() sim.falling=FALSE for i=1,90 do buttons('','') IsshinDual_Update() AttackIsshinThrust_onUpdate() end sim.events={} end
 Act_Jump=function() return FALSE end ExecJumpMagic=function() return FALSE end ExecEventSync=function(e) sim.events[#sim.events+1]='vanilla' end
 local gv=GetVariable GetVariable=function(n) if n=='JumpAttackForm' or n=='JumpAttack_Land' then return sim.vars[n] or 0 end return gv(n) end
 function jump(btn,at,n,form) sim.vars.JumpAttackForm=form or 0 sim.vars.JumpAttack_Land=0 sim.sp={[145]=true,[140]=true} for i=1,n do sim.events={} if i==at then buttons(btn,'') else buttons('','') end IsshinDual_Update() JumpCommonFunction(0) if sim.events[1] then return i..' '..sim.events[1] end end return '-' end""")
def jump(b, at, n=60, form=0): r = g.jump(b, at, n, form); g.idle(2); return r
early = jump('R1', 2); ok('jump R1 early waits', (early.split()[1], 11 <= int(early.split()[0]) <= 15), (A + 'Thrust', True)); g.land(); ok('jump R1', jump('R1', 30), '30 ' + A + 'Thrust'); ok('jump R2', jump('R2', 30), '30 ' + A + 'Thunder'); ok('jump L2', A in jump('L2', 30), False); ok('press in an earlier jump is forgotten', jump('', 99), '-')
lua.execute('ISSHINDUAL_AIR=0'); ok('air off', jump('R1', 30), '30 vanilla'); lua.execute('ISSHINDUAL_AIR=1'); g.wear('KATANA', 'SMALL_SHIELD'); ok('shield jump', jump('R1', 30), '30 vanilla'); g.wear('KATANA', 'HALBERD', 3); ok('two-handed jump', jump('R1', 30), '30 vanilla'); g.wear('KATANA', 'HALBERD')
# the thrust: once per jump, hovers 0.6 s, then falls on or finishes on the ground ; R2 may follow
lua.execute(''' function after(falling,n) sim.falling=falling sim.events={} hkbFireEvent=function(e) sim.events[#sim.events+1]=e end for i=1,n do buttons('','') IsshinDual_Update() AttackIsshinThrust_onUpdate() if sim.events[1] then return i..' '..sim.events[1] end end return '-' end
 function again(btn) sim.falling=TRUE sim.vars.JumpAttackForm=0 sim.sp={} sim.events={} Jump_Loop_onUpdate() buttons(btn,'') IsshinDual_Update() Jump_Loop_onUpdate() return sim.events[#sim.events] or '-' end''')
g.land(); jump('R1', 30); r1 = g.after(lua.eval('TRUE'), 80); ok('thrust then fall', (r1.split()[1], 33 <= int(r1.split()[0]) <= 37), ('W_Jump_Loop', True)); ok('no second thrust', g.again('R1'), '-'); ok('R2 after the thrust', g.again('R2'), A + 'Thunder')
g.land(); ok('thrust again after landing', jump('R1', 30), '30 ' + A + 'Thrust'); ok('thrust over ground finishes', g.after(lua.eval('FALSE'), 80), '-'); g.land(); ok('late press in the fall', g.again('R1'), A + 'Thrust'); g.land()
def fall(h): lua.execute(f'sim.falling=TRUE sim.height={h} sim.events={{}} ExecFallStart(FALL_TYPE_DEFAULT)'); return lua.eval("sim.events[1] or '-'")
jump('R2', 30); ok('fall ignored', fall(100), '-'); ok('deep fall', fall(600), 'W_FallStart'); ok('ignored only for the air move', fall(100), 'W_FallStart'); jump('R2', 30); g.idle(100); ok('ignored for a limited time', fall(100), 'W_FallStart'); lua.execute('sim.falling=FALSE')
def prevent(): lua.execute("sim.acts={}"); g.buttons('', ''); g.state('Thrust'); return 'FallPreventionAssist' in lua.eval("table.concat(sim.acts,' ')") or str(lua.eval('FallPreventionAssist')) + ':' in lua.eval("table.concat(sim.acts,' ')")
g.land(); g.jump('R1', 30, 60, 0); ok('no edge stop in the air', prevent(), False); g.land(); g.idle(100); ok('edge stop on the ground', prevent(), True)
import json
states = {m['state'] for m in json.load(open(H + r'\moves.json', encoding='utf-8'))['attacks']}
for m in states: ok(m + ' update', lua.eval(f"rawget(_G,'{m}_onUpdate')~=nil"), True)
ok('events = states', {x[2:] for x in re.findall(r'"(W_AttackIsshin\w+)"', open(H + r'\src\isshin_dual.lua', encoding='utf-8').read())}, states)
lua, g = load(H + r'\build\action\script\c0000.hks')
# ---- everything else exactly as without this mod: other weapons, two-handing, NPCs; same events and same engine calls
lua0, g0 = load(H + r'\base\script\c0000.hks'); ALL = 'STRAIGHT_SWORD CURVEDSWORD KATANA LARGE_KATANA LARGE_CURVEDSWORD LARGE_SWORD SHORT_SWORD AX HAMMER SPEAR LARGE_SPEAR HALBERD LARGE_SCYTHE SMALL_SHIELD STAFF TORCH FIST TWINBLADE RAPIER LARGE_RAPIER'.split()
R = {'STRAIGHT_SWORD', 'CURVEDSWORD', 'KATANA', 'RAPIER', 'LARGE_RAPIER', 'SHORT_SWORD'}; L = {'SPEAR', 'LARGE_SPEAR', 'HALBERD', 'LARGE_SCYTHE'}
for L0 in (lua, lua0):
    L0.execute('WeaponCategoryID={}')
    for c in ALL: L0.execute(f"WeaponCategoryID[#WeaponCategoryID+1]={{WEAPON_CATEGORY_{c}, {'TRUE' if c in ('SMALL_SHIELD','TORCH') else 'FALSE'}, TRUE}}")
def both(f):
    out = []
    for x in (g, g0):
        try: out.append(f(x))
        except Exception as e: out.append('error ' + re.sub(r'\[string.*?\]:\d+', '', str(e))[:80])
    return out
for r in ALL:
    for l in ALL:
        for style, com in ((1, 0), (1, 1), (2, 0), (3, 0)):
            if r in R and l in L and style == 1 and not com: continue
            for k, h, gd in (('R1', '', 0), ('R2', '', 0), ('L1', '', 0), ('L2', '', 0), ('R1', 'L1', 1), ('R2', 'L1', 1)):
                def f(x): x.wear(r, l, style, com); x.buttons(k, h); x.marks(''); x.attack(None, None, lua.eval('TRUE') if gd else None); return x.trace()
                a, b = both(f); ok(f'{r}+{l} style {style} com {com} {k} {h}', a, b)
# ---- stance
lua.execute('sim.vars={}'); g.wear('KATANA', 'SPEAR'); ok('stance on', (g.tick(3), g.tick(10)), (0, 1)); g.wear('KATANA', 'SPEAR', 3); ok('two-handing', g.tick(10), 0); g.wear('KATANA', 'SPEAR'); g.tick(10); g.wear('KATANA', 'SMALL_SHIELD'); ok('shield', (g.tick(3), g.tick(10)), (1, 0))
# ---- stopping: with the Isshin stance on, the game's braking clips are skipped ; with another weapon they are not
STOPS = ('W_RunStopFront', 'W_RunStopBack', 'W_RunStopLeft', 'W_RunStopRight', 'W_DashStop')
g.wear('KATANA', 'SPEAR'); g.tick(10)
for ev in STOPS: ok('stance: ' + ev, g.fire(ev), ev)          # the state runs as in the game ; its picture is the Isshin idle (graph)
lua.execute('ISSHINDUAL_SKIP_STOP=1')
for ev in STOPS: ok('stance, skipping: ' + ev, g.fire(ev), 'W_Idle')
ok('idle stays', g.fire('W_Idle'), 'W_Idle'); ok('stealth stop stays', g.fire('W_StealthRunStopFront'), 'W_StealthRunStopFront')
g.wear('KATANA', 'SMALL_SHIELD'); g.tick(10)
for ev in STOPS: ok('shield: ' + ev, g.fire(ev), ev)
lua.execute('ISSHINDUAL_STANCE=0'); g.wear('KATANA', 'SPEAR'); g.tick(10)
for ev in STOPS: ok('stance off: ' + ev, g.fire(ev), ev)
lua.execute('ISSHINDUAL_SKIP_STOP=0')
lua.execute('ISSHINDUAL_STANCE=1'); g.tick(10)
# ---- the fifth R1 ends before its clip turns around and jogs back: 1.5 s after it began, unless the next move came first
lua.execute("""function fifth(frames,btn) sim.events={} ExecEventAllBody('W_AttackRightLight5') local first=sim.events[1] for i=1,frames do buttons('','') if i==frames and btn then buttons(btn,'') end IsshinDual_Update() sim.events={} AttackIsshinLight5_onUpdate() if sim.events[1] then return first..' '..i..' '..sim.events[1] end end return first..' -' end""")
dt = lua.eval('GetDeltaTime()'); end = lua.eval('ISSHINDUAL_LIGHT5_END'); f = int(end / dt + 0.999)
ok('fifth R1 goes on before its end', g.fifth(f - 2), A + 'Light5 -'); got = g.fifth(f + 5); ok('fifth R1 ends', got.split()[2], 'W_Idle'); ok('at its time', abs(int(got.split()[1]) - f) <= 1, True)
ok('R1 before the end starts the chain again', g.fifth(f - 5, 'R1').split()[2], A + 'Light1')
lua.execute("sim.events={} ExecEventAllBody('W_AttackRightLight5') for i=1,200 do buttons('','') IsshinDual_Update() end sim.events={} ExecEventAllBody('W_AttackRightLight5') IsshinDual_Update() AttackIsshinLight5_onUpdate()")
ok('a new fifth R1 starts its time again', lua.eval('sim.events[2]'), None)
print(n, 'checks, bad', bad)
