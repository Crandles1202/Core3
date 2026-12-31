#!/usr/bin/env python3
"""Draws the HUD shapes sheet ui_fb_hud.png (512x512, greyscale + alpha) to the table in tre-src/README.md.
Standard library only. Usage: tools/hudart_gen.py OUT.png (the sheet is tre-src/ui-art/ui_fb_hud.png; the table is SPRITES in tools/uipatch)"""
import math, zlib, struct, sys
N = 512; SS = 4
G = [[0.0] * N for _ in range(N)]; A = [[0.0] * N for _ in range(N)]
SPR = [("slot", 2, 2, 56, 56, "image", 0), ("combat1", 62, 2, 56, 56, "image", 0), ("combat2", 122, 2, 56, 56, "image", 0),
       ("combat3", 182, 2, 56, 56, "image", 0), ("social", 242, 2, 56, 56, "image", 0), ("ui", 302, 2, 56, 56, "image", 0),
       ("hover", 362, 2, 56, 56, "image", 0), ("pressed", 422, 2, 56, 56, "image", 0), ("panel", 2, 62, 35, 35, "nine", 16),
       ("box", 42, 62, 23, 23, "nine", 10), ("thin", 70, 62, 15, 15, "nine", 6), ("bar_fill", 90, 62, 11, 6, "bar", 4),
       ("bar_trough", 106, 62, 11, 6, "bar", 4), ("bar_past", 122, 62, 11, 6, "bar", 4), ("bar_frame", 138, 62, 15, 15, "nine", 6),
       ("tag_frame", 158, 62, 24, 24, "image", 0), ("ring", 2, 254, 256, 256, "ring", 0), ("corner", 262, 254, 35, 35, "nine", 16)]
BY = {s[0]: s for s in SPR}


def plate(W, H, cnw, cse, layers, fill):
    """A plate with cut top-left / bottom-right corners; layers = [(depth, grey, alpha)] from the edge in."""
    g = [[0.0] * W for _ in range(H)]; a = [[0.0] * W for _ in range(H)]; r2 = math.sqrt(2)
    for j in range(H):
        for i in range(W):
            sa = sg = 0.0
            for sj in range(SS):
                y = j + (sj + .5) / SS
                for si in range(SS):
                    x = i + (si + .5) / SS
                    d = min(x, y, W - x, H - y)
                    if cnw: d = min(d, (x + y - cnw) / r2)
                    if cse: d = min(d, ((W - x) + (H - y) - cse) / r2)
                    if d < 0: continue
                    gr, al = fill
                    for depth, lg, la in layers:
                        if d < depth:
                            gr, al = lg, la; break
                    sa += al; sg += gr * al
            g[j][i] = sg / sa if sa > 0 else 0.0; a[j][i] = sa / (SS * SS)
    return g, a


def put(name, g, a):
    _, x, y, w, h, kind, c = BY[name]
    for j in range(h):
        G[y + j][x:x + w] = g[j][:w]; A[y + j][x:x + w] = a[j][:w]


def nine(name, g, a):
    c = BY[name][6]
    for arr in (g, a):
        for row in arr: row[c] = row[c + 1]; row[c + 2] = row[c + 1]
        arr[c] = list(arr[c + 1]); arr[c + 2] = list(arr[c + 1])
    put(name, g, a)


def key(kind):
    lay = [(2, 255, 255), (3, 58, 255)]; fill = (24, 236)
    if kind == 'slot': lay = [(1, 200, 255), (2, 120, 255), (3, 40, 255)]; fill = (14, 205)
    if kind == 'hover': lay = [(3, 255, 255), (4, 150, 255)]; fill = (56, 240)
    if kind == 'pressed': lay = [(4, 255, 255), (5, 30, 255)]; fill = (96, 244)
    g, a = plate(56, 56, 8, 8, lay, fill)
    if kind not in ('slot', 'hover', 'pressed'):
        for i in range(9, 47): g[3][i] = max(g[3][i], 118)
        segs = {'combat1': [(22, 34)], 'combat2': [(14, 26), (30, 42)], 'combat3': [(8, 20), (22, 34), (36, 48)],
                'social': [(25, 31)], 'ui': [(10, 46)]}[kind]
        for x0, x1 in segs:
            for j in (49, 50, 51):
                for i in range(x0, x1): g[j][i] = 215; a[j][i] = 255
    return g, a


for k in ('slot', 'combat1', 'combat2', 'combat3', 'social', 'ui', 'hover', 'pressed'): put(k, *key(k))
nine('panel', *plate(35, 35, 9, 9, [(2, 255, 255), (3, 92, 255)], (30, 224)))
nine('box', *plate(23, 23, 5, 5, [(1, 255, 255), (2, 104, 255)], (30, 218)))
nine('thin', *plate(15, 15, 3, 0, [(1, 215, 255)], (26, 196)))
nine('bar_frame', *plate(15, 15, 3, 3, [(1, 255, 255), (2, 70, 210)], (70, 0)))
g, a = plate(24, 24, 5, 0, [(1, 200, 255)], (24, 228)); gp = [list(r) for r in g]; ap = [list(r) for r in a]
for j in range(1, 23):
    for i in range(1, 4): g[j][i] = 255; a[j][i] = 255
for j in range(24):
    for i in range(24):
        if ap[j][i] < 1: g[j][i] = gp[j][i]; a[j][i] = ap[j][i]
put('tag_frame', g, a)


def bar(rows, alpha): return [[float(v)] * 11 for v in rows], [[float(alpha)] * 11 for _ in rows]


put('bar_fill', *bar([255, 244, 226, 208, 190, 150], 255))
put('bar_trough', *bar([5, 12, 14, 14, 16, 40], 228))
put('bar_past', *bar([150, 255, 255, 255, 255, 200], 215))
pg, pa = plate(35, 35, 7, 0, [(2, 255, 255)], (0, 0))
g = [[0.0] * 35 for _ in range(35)]; a = [[0.0] * 35 for _ in range(35)]
for j in range(35):
    for i in range(35):
        if j < 2 or i < 2 or (j < 9 and i < 9): g[j][i] = pg[j][i]; a[j][i] = pa[j][i]
for j in range(5, 9):
    for i in range(5, 9): g[j][i] = 200; a[j][i] = 255
for i in range(16):
    f = max(0.0, 1 - i / 11.0)
    for k in (0, 1): a[k][19 + i] *= f; a[19 + i][k] *= f
for j in range(35):
    for i in range(35):
        if (j >= 2 and i >= 19) or (j >= 19 and i >= 2): a[j][i] = 0
        if a[j][i] == 0: g[j][i] = 0
nine('corner', g, a)
# the radar ring: lit rim, groove, dark dial with ticks, inner lip, north block; clear inside radius 100
W = 256; g = [[0.0] * W for _ in range(W)]; a = [[0.0] * W for _ in range(W)]
for j in range(W):
    for i in range(W):
        if math.hypot(i + .5 - 128, j + .5 - 128) < 100: continue
        if math.hypot(i + .5 - 128, j + .5 - 128) > 129: continue
        sa = sg = 0.0
        for sj in range(SS):
            y = j + (sj + .5) / SS - 128
            for si in range(SS):
                x = i + (si + .5) / SS - 128
                r = math.hypot(x, y); gr = al = 0.0
                if 101.5 <= r < 104: gr, al = 232, 255
                elif 104 <= r < 117:
                    gr, al = 34, 220
                    th = math.degrees(math.atan2(x, -y)) % 360
                    if 107.5 <= r < 113.5 and abs(((th + 2.5) % 5) - 2.5) * math.pi / 180 * r < 0.8: gr, al = 205, 255
                    if 105.5 <= r < 115.5 and abs(((th + 15) % 30) - 15) * math.pi / 180 * r < 1.5: gr, al = 240, 255
                elif 117 <= r < 118.5: gr, al = 78, 255
                elif 118.5 <= r < 127.4: gr, al = 190 + 65 * (r - 118.5) / 8.9, 255
                if abs(x) < 5 and y < 0:
                    if 104 <= r < 117: gr, al = 255, 255
                    elif 118.5 <= r < 127.4: gr, al = 46, 255
                sa += al; sg += gr * al
        g[j][i] = sg / sa if sa > 0 else 0.0; a[j][i] = sa / (SS * SS)
put('ring', g, a)
q = lambda v: max(0, min(255, int(round(v))))
g8 = [[q(v) for v in row] for row in G]; a8 = [[q(v) for v in row] for row in A]
for j in range(N):
    for i in range(N):
        if not a8[j][i]: g8[j][i] = 0
for name, x, y, w, h, kind, c in SPR:           # a transparent pixel beside a drawn one carries that pixel's grey
    src = [g8[y + j][x:x + w] for j in range(h)]
    for j in range(h):
        for i in range(w):
            if a8[y + j][x + i]: continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ii, jj = i + dx, j + dy
                if 0 <= ii < w and 0 <= jj < h and a8[y + jj][x + ii]:
                    g8[y + j][x + i] = src[jj][ii]; break
    if kind in ('nine', 'bar'):
        for j in range(h):
            g8[y + j][x + c] = g8[y + j][x + c + 1]; g8[y + j][x + c + 2] = g8[y + j][x + c + 1]
        if kind == 'nine':
            g8[y + c][x:x + w] = g8[y + c + 1][x:x + w]; g8[y + c + 2][x:x + w] = g8[y + c + 1][x:x + w]
raw = bytearray()
for j in range(N):
    raw.append(0)
    for i in range(N):
        v = g8[j][i]; raw += bytes((v, v, v, a8[j][i]))
chunk = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
png = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', N, N, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(bytes(raw), 9)) + chunk(b'IEND', b'')
open(sys.argv[1], 'wb').write(png)
print('wrote', sys.argv[1], len(png), 'bytes')
