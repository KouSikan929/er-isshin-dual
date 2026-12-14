"""The left weapon keeps its place in the hand in every clip of the build, and fixing it changed nothing else.   First: test\\dump_clips.ps1
Reads the spline data with the decoder of D:\\game_demo\\isshin-anim (not the code that made the change)."""
import sys, os, json, glob
H = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [r'D:\game_demo\isshin-anim', r'D:\game_demo\er-analysis-tools\python-libs']
import numpy as np, dec
dec.RAW = H + r'\work\clips'; CFG = json.load(open(H + r'\moves.json', encoding='utf-8'))['lock']; REST = np.array(CFG['at'])
NAMES = [b['name'] for b in json.load(open(r'D:\game_demo\isshin-anim\cache\skeleton.json'))]; assert NAMES[CFG['bone']] == 'L_Weapon'
bad = 0; fixed = 0; clips = sorted(os.path.basename(f)[:-4] for f in glob.glob(dec.RAW + r'\*.bin') if '.pre' not in f)


def check(name, good, text=''):
    global bad
    if not good: bad += 1; print('BAD ', name, text)


for s in clips:
    a = dec.load(s); t = a['bones'].index(CFG['bone']); T = a['T'][:, t]; span = np.linalg.norm(T.max(0) - T.min(0))
    check(s + ' left weapon stays', span < 1e-5, 'moves %.3f m' % span)
    for n in ('R_Weapon',):                                   # the sword never slid; say so if a clip does
        r = a['T'][:, a['bones'].index(NAMES.index(n))]; check(s + ' ' + n, np.linalg.norm(r.max(0) - r.min(0)) < 1e-5)
    if not os.path.exists(rf'{dec.RAW}\{s}.pre.bin'): continue
    fixed += 1; b = dec.load(s + '.pre'); was = b['T'][:, t]; x = open(rf'{dec.RAW}\{s}.bin', 'rb').read(); y = open(rf'{dec.RAW}\{s}.pre.bin', 'rb').read()
    check(s + ' at the rest place', np.abs(T - REST).max() < 1e-6, str(T[0])); check(s + ' did slide before', np.linalg.norm(was.max(0) - was.min(0)) > 0.3)
    keep = np.ones(a['T'].shape[1], bool); keep[t] = False
    check(s + ' other positions', np.array_equal(a['T'][:, keep], b['T'][:, keep])); check(s + ' all rotations', np.array_equal(a['R'], b['R'])); check(s + ' all scales', np.array_equal(a['S'], b['S']))
    check(s + ' same length', len(x) == len(y) and a['seconds'] == b['seconds'] and np.array_equal(a['ref'], b['ref']))
    # per block at most 20 bytes in a row: lowest and highest value of x and y, and the value of z
    diff = [i for i in range(len(x)) if x[i] != y[i]]; n = a['meta']['blocks']; check(s + ' only a few bytes', 0 < len(diff) <= 20 * n and (n > 1 or max(diff) - min(diff) < 20), str(diff))
    print('%s  slid %.2f m, now fixed ; %d bytes differ' % (s, np.linalg.norm(was.max(0) - was.min(0)), len(diff)))
print(len(clips), 'clips,', fixed, 'fixed, bad', bad)
