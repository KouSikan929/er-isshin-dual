"""Merges rows of the source mod into the game's params.  work\\params\\{mod,game} -> work\\params\\new   (see params.ps1)"""
import os, struct, json
H = os.path.dirname(os.path.abspath(__file__)); W = os.path.join(H, 'work', 'params'); CFG = json.load(open(os.path.join(H, 'moves.json'), encoding='utf-8'))
# move-data judge number in the source mod -> free number in the 7000 block. The 7000 block has no weapon variation (rows 700000xxx),
# so the same row works for every weapon; the game's own a034 attacks use 7360-7364 this way.
# 5143 keeps its numbers in the 8000 block (row 800000000 + judge - 8000)
JUDGE2 = {}                               # nothing of it any more: no pistol shots, and the game's own Vacuum Slice instead of its dragon flash waves
JUDGE = {310: 7601, 340: 7602, 170: 7603, 171: 7604, 3020: 7605, 3023: 7607, 3024: 7608, 3027: 7610, 3050: 7611, 3690: 7612}


class Param:
    def __init__(s, path):
        b = s.b = open(path, 'rb').read(); n = struct.unpack_from('<H', b, 0xA)[0]; s.heads = [struct.unpack_from('<iiqq', b, 0x40 + 24 * i) for i in range(n)]
        s.size = s.heads[1][2] - s.heads[0][2]; s.start = s.heads[0][2]; s.end = s.start + n * s.size
        s.rows = {h[0]: b[h[2]:h[2] + s.size] for h in s.heads}; s.name = {h[0]: h[3] for h in s.heads}

    def merged(s, new):
        assert all(h[2] == s.start + i * s.size for i, h in enumerate(s.heads)) and s.start == struct.unpack_from('<q', s.b, 0x30)[0] >= 0x40 + 24 * len(s.heads)
        assert not set(new) & set(s.rows) and all(len(r) == s.size for r in new.values()); rows = {**s.rows, **new}; ids = [h[0] for h in s.heads]
        assert ids == sorted(ids); ids = sorted(rows); up = (24 * len(new) + 15) // 16 * 16; tail = up + len(new) * s.size; keep = s.heads[0][3]
        gap = s.b[0x40 + 24 * len(s.heads):s.start]; head = bytearray(s.b[:0x40]); nm = lambda i: (s.name.get(i, keep) + tail) if s.name.get(i, keep) else 0
        struct.pack_into('<H', head, 0xA, len(ids)); struct.pack_into('<q', head, 0x30, s.start + up)
        struct.pack_into('<I', head, 0, struct.unpack_from('<I', head, 0)[0] + tail); struct.pack_into('<q', head, 0x10, struct.unpack_from('<q', head, 0x10)[0] + tail)
        body = b''.join(struct.pack('<iiqq', i, 0, s.start + up + k * s.size, nm(i)) for k, i in enumerate(ids)); pad = s.start + up - 0x40 - len(body); assert pad >= 0 and not any(gap)
        return bytes(head) + body + b'\0' * pad + b''.join(rows[i] for i in ids) + s.b[s.end:]


if __name__ == '__main__':
    P = {k: {n: Param(rf'{W}\{k}\{n}.param') for n in ('BehaviorParam_PC', 'Bullet', 'AtkParam_Pc', 'SpEffectParam', 'SpEffectVfxParam')} for k in ('mod', 'game')}
    M, G = P['mod'], P['game']; new = {n: {} for n in M}; i32 = lambda r, o: struct.unpack_from('<i', r, o)[0]
    M2 = {n: Param(rf'{W}\mod2\{n}.param') for n in ('BehaviorParam_PC', 'Bullet', 'AtkParam_Pc')}
    for n in M: assert M[n].size == G[n].size, n
    for n in M2: assert M2[n].size == G[n].size, n
    beh = new['BehaviorParam_PC']; todo = []
    for j, t in JUDGE.items():
        r = bytearray(M['BehaviorParam_PC'].rows[(300950000 + j - 3000) if j >= 3000 else 100950000 + j]); struct.pack_into('<ii', r, 0, 0, t - 7000)
        beh[700000000 + t - 7000] = bytes(r); todo.append((M, 'Bullet' if r[9] == 1 else 'AtkParam_Pc', i32(r, 12)))
    for j, t in JUDGE2.items():
        r = bytearray(M2['BehaviorParam_PC'].rows[800000000 + j - 8000]); struct.pack_into('<ii', r, 0, 0, t - 7000); assert r[9] == 1
        beh[700000000 + t - 7000] = bytes(r); todo.append((M2, 'Bullet', i32(r, 12)))
    # the L2 skill: the game's own skill hit (Vacuum Slice without FP: the blade of the weapon, 115 % of its attack power) that also heals the attacker
    sk = CFG['skill']; a = bytearray(G['AtkParam_Pc'].rows[sk['hit_like']]); assert i32(a, 24) == 6903 and i32(a, 28) == -1 and sk['atk'] not in G['AtkParam_Pc'].rows   # spEffectId0, spEffectId1
    b = G['AtkParam_Pc'].rows[300000310]; assert i32(b, 28) == 1830                                                    # Blood Tax keeps its heal in the same field
    struct.pack_into('<i', a, 28, sk['heal']); new['AtkParam_Pc'][sk['atk']] = bytes(a)
    r = bytearray(G['BehaviorParam_PC'].rows[sk['hit_like']]); assert r[9] == 0 and i32(r, 12) == sk['hit_like']
    struct.pack_into('<ii', r, 0, 0, sk['judge'] - 7000); struct.pack_into('<i', r, 12, sk['atk']); beh[700000000 + sk['judge'] - 7000] = bytes(r)
    beh[800000489] = M['BehaviorParam_PC'].rows[800000489]; todo.append((M, 'AtkParam_Pc', i32(beh[800000489], 12)))
    while todo:                                                  # bullets bring their attack row and follow-up bullets along
        src, n, i = todo.pop()
        if i in G[n].rows or i <= 1: continue
        if i in new[n]: assert new[n][i] == src[n].rows[i], (n, i); continue          # the two mods must not want the same number for different rows
        r = new[n][i] = src[n].rows[i]
        if n == 'Bullet': todo += [(src, 'AtkParam_Pc', i32(r, 0)), (src, 'Bullet', i32(r, 104)), (src, 'Bullet', i32(r, 172))]; print('bullet', i, 'of', '5143' if src is M2 else '5016', 'effect', i32(r, 4))
        else: print('atk', i)
    skip = set(range(9000000, 9000027)) | {9000054, 9000056, 9000057, 9000060, 9000061, 9000070, 9000071, 9000072, 9000079, 9000080}
    for i, r in M['SpEffectParam'].rows.items():
        if 9000000 <= i < 9006000 and i not in skip and i not in G['SpEffectParam'].rows: new['SpEffectParam'][i] = r
    for i, r in M['SpEffectVfxParam'].rows.items():
        if 9000070 <= i <= 9000075: new['SpEffectVfxParam'][i] = r
    for n in M:
        out = G[n].merged(new[n]); p = rf'{W}\new\{n}.param'; open(p, 'wb').write(out); q = Param(p)
        assert all(q.rows[i] == r for i, r in G[n].rows.items()) and all(q.rows[i] == r for i, r in new[n].items()) and len(q.rows) == len(G[n].rows) + len(new[n]), n
        print(n, len(G[n].rows), '->', len(q.rows), 'new', (sorted(new[n])[:14]), '...' if len(new[n]) > 14 else '')
