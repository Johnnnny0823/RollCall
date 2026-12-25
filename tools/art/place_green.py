"""Trees, hedges, flowers, water lilies.

A tree is two sprites with one ground point: the trunk, sorted among the people, and the crown (`*_top`), drawn over them
and faded by the view while somebody walks under it. The trunk goes on up behind the crown so that it is not cut off then.
"""
from __future__ import annotations

import math

import numpy as np

from place_kit import AWN, INKR, LEAF, ORG, PLASTER, RED, SKY, STONE, TILE, VIO, WHITE, WOOD, Cv, add, lerp_c, rng, shade
from px import fbm
from props import canopy                                    # the same leaves as the banyan of the old quad


def bark(s: Cv, x: float, y: int, half: float, tones, tag: int, ribs: bool = True) -> None:
    """One row of a round trunk: lit left, dark right, fissures that wander slowly."""
    a, b = int(round(x - half)), int(round(x + half))
    for i in range(a, b + 1):
        t = (i - a + 0.5) / (b - a + 1)
        k = 3 if t < 0.22 else 2 if t < 0.55 else 1 if t < 0.84 else 0
        if ribs and (i * 5 + tag + (y // 6) * 3) % 7 == 0:
            k = max(0, k - 1)
        s.put(i, y, tones[k])


# --------------------------------------------------------------------------
# Royal palm: the avenue
# --------------------------------------------------------------------------
def frond(s: Cv, x0: float, y0: float, ang: float, ln: int, drop: float, tones, full: float = 7.0) -> None:
    """A feather that rises, bends over and hangs. tones = rib, lit leaflet, leaflet, shaded tips."""
    px, py, vx, vy = x0, y0, math.cos(ang), math.sin(ang)
    side = 1 if vx >= 0 else -1
    for i in range(ln):
        t = i / ln
        vy += drop
        n = math.hypot(vx, vy)
        px, py = px + vx / n, py + vy / n
        k = full * math.sin(math.pi * min(1.0, 0.16 + t * 0.86)) ** 0.8
        steep = abs(vy) / n                                # a hanging part shows its leaflets sideways
        for q in range(1, int(k) + 1):
            if q > k * 0.62 and i % 3 == 0:
                continue                                   # gaps between the tips
            c = tones[1] if q <= k * 0.45 else tones[2]
            if q >= k - 1.2 or (i + q) % 5 == 0:
                c = tones[3]
            s.put(round(px - side * q * 0.35 * (1 - steep)), round(py + q * (1 - steep * 0.55)), c)
            if steep > 0.6 and q <= k * 0.7:
                s.put(round(px - side * q), round(py + q * 0.5), c)
        if t < 0.8:
            s.put(round(px), round(py) - 1, tones[1])
        s.put(round(px), round(py), tones[0])


def royal_palm() -> None:
    w, h, cx, top = 58, 152, 29, 40
    s = Cv(w, h)
    grey = [STONE[2], lerp_c(STONE[3], PLASTER[2], 0.4), PLASTER[3], PLASTER[4]]
    for y in range(top + 12, h):                           # belly in the middle, foot like a bottle
        t = (y - top - 12) / (h - top - 12)
        half = 3.0 + 1.5 * math.sin(math.pi * min(1, t * 1.15)) ** 2 + (2.2 * ((t - 0.9) / 0.1) if t > 0.9 else 0)
        bark(s, cx, y, half, grey, 0, ribs=False)
        if y % 11 == 5:                                    # leaf scars
            for i in range(-int(half), int(half) + 1):
                s.put(cx + i, y, STONE[3] if i < 1 else STONE[2])
    for y, x in ((78, 1), (79, 2), (104, -2), (105, -2), (106, -1), (128, 2), (129, 1)):   # lichen
        s.put(cx + x, y, TILE[3])
    s.rect(cx - 3, 132, 6, 5, WHITE)                       # number plate of the tree
    s.hl(cx - 2, 134, 4, SKY[2])
    for y in range(top - 2, top + 13):                     # green crown shaft
        half = 2.4 + 1.6 * math.sin(math.pi * (y - top + 4) / 20)
        bark(s, cx, y, half, [LEAF[2], LEAF[3], LEAF[4], LEAF[5]], 0, ribs=False)
    s.hl(cx - 4, top + 12, 9, LEAF[1])
    add("royal_palm", s, cx, h)

    s = Cv(w, h)
    back, mid, front = (LEAF[1], LEAF[2], LEAF[1], LEAF[0]), (LEAF[3], LEAF[3], LEAF[2], LEAF[1]), (LEAF[5], LEAF[4], LEAF[3], LEAF[2])
    x0, y0 = cx + 0.5, top - 1.0
    for ang, ln, drop, tones, full in (
            (-2.10, 40, 0.044, back, 8), (-1.02, 40, 0.044, back, 8), (-2.75, 32, 0.056, back, 7), (-0.40, 32, 0.056, back, 7),
            (-1.80, 36, 0.052, mid, 7), (-1.32, 36, 0.052, mid, 7), (-2.42, 40, 0.046, mid, 8), (-0.72, 40, 0.046, mid, 8),
            (2.75, 25, 0.060, mid, 6), (0.40, 25, 0.060, mid, 6),
            (-2.60, 36, 0.060, front, 8), (-0.55, 36, 0.060, front, 8), (-3.05, 25, 0.072, front, 7), (-0.10, 25, 0.072, front, 7)):
        t = Cv(w, h)
        frond(t, x0, y0, ang, round(ln * 0.77), drop * 1.1, tones, full * 0.9)
        if tones is not back:                               # only the nearest fronds get an edge of their own
            edge = t.twin()
            edge.outline()
            m = (edge.a[:, :, 3] > 0) & (t.a[:, :, 3] == 0) & (s.a[:, :, 3] > 0)
            s.a[m] = (*LEAF[0], 255)
        s.blit(t, 0, 0)
    s.line(cx, top - 4, cx + 1, top - 23, LEAF[4])         # the new spear
    s.line(cx + 1, top - 4, cx + 2, top - 20, LEAF[2])
    add("royal_palm_top", s, cx, h, kind="top")


# --------------------------------------------------------------------------
# Camphor: broad, light, last year's leaves turn red
# --------------------------------------------------------------------------
def camphor() -> None:
    w, h, cx = 96, 104, 48
    tones = [WOOD[0], lerp_c(WOOD[1], STONE[1], 0.35), lerp_c(WOOD[2], STONE[2], 0.4), lerp_c(WOOD[3], STONE[3], 0.4)]
    s = Cv(w, h)
    for y in range(46, h):
        t = (y - 46) / (h - 46)
        half = 4.2 + (5.5 * ((t - 0.8) / 0.2) ** 1.6 if t > 0.8 else 0)
        bark(s, cx + math.sin(y / 13) * 0.8, y, half, tones, y // 9)
    for x1, y1, x0, y0, k in ((26, 34, 45, 68, 2), (72, 32, 51, 64, 2), (50, 24, 48, 56, 3)):       # limbs reaching into the crown
        for i in range(-k, k + 1):
            s.line(x0 + i, y0, x1 + round(i * 0.6), y1, tones[3 if i < -k // 2 else 1 if i > 0 else 2])
    for x, y in ((38, 103), (57, 103), (36, 102), (60, 102)):
        s.rect(x, y, 3, 1, tones[1])
    s.rect(cx - 4, 80, 9, 2, SKY[3])                       # a leash of the arborists, a hollow
    s.disc(cx + 1, 89.5, 2, 2.8, WOOD[0])
    add("camphor", s, cx, h)

    blobs = [(48, 26, 25), (25, 34, 19), (72, 33, 20), (14, 49, 13), (83, 48, 12), (34, 52, 17), (62, 53, 18), (48, 14, 14), (30, 20, 13), (67, 18, 13)]
    c = canopy(w, 76, blobs, [LEAF[1], LEAF[2], LEAF[3], LEAF[3], LEAF[4], LEAF[5]], "camphor")
    r = rng("old leaves")
    for _ in range(170):
        x, y = int(r.integers(2, w - 2)), int(r.integers(2, 74))
        if c.a[y, x, 3] and c.a[y, x + 1, 3]:
            k = ORG[2] if r.random() < 0.6 else RED[3]
            c.put(x, y, k)
            if r.random() < 0.5:
                c.put(x + 1, y, shade(k, -0.25))
    s = Cv(w, h)
    c.outline()
    s.blit(c, s.p, s.p)
    add("camphor_top", s, cx, h, kind="top", ink=False)


# --------------------------------------------------------------------------
# Norfolk pine: storeys of branches
# --------------------------------------------------------------------------
def pine() -> None:
    w, h, cx = 46, 88, 23
    tones = [WOOD[0], WOOD[1], WOOD[2], lerp_c(WOOD[3], STONE[3], 0.3)]
    s = Cv(w, h)
    for y in range(8, h):
        bark(s, cx, y, 1.0 + (y - 8) / 45 + (1.4 if y > h - 4 else 0), tones, y // 5, ribs=y > 60)
    for y in range(14, h - 10, 9):
        s.hl(cx - 2, y, 5, WOOD[1])
    s.hl(cx - 3, h - 9, 7, PLASTER[4])                     # lime wash against beetles
    s.rect(cx - 2, h - 8, 5, 5, PLASTER[3])
    s.vl(cx + 2, h - 8, 5, PLASTER[1])
    add("pine", s, cx, h)

    g = [lerp_c(LEAF[0], TILE[0], 0.5), lerp_c(LEAF[1], TILE[1], 0.4), lerp_c(LEAF[2], TILE[2], 0.4), lerp_c(LEAF[3], TILE[3], 0.35), LEAF[4]]
    s = Cv(w, h)
    tiers = 8
    for k in range(tiers):                                 # from the top down, each one hides the shade of the one above
        y = 7 + k * 8 + k * k * 0.12
        half = 3.5 + k * 2.55 if k < tiers - 1 else 19
        for i in range(-int(half), int(half) + 1):
            u = i / half
            arch = y + 4.5 * u * u - 1.5 * abs(math.sin(u * 5.2))          # tips hang a little, fingers of the branch
            thick = 4.6 * (1 - u * u) ** 0.6 + 1.6
            for j in range(int(thick) + 1):
                q = j / thick
                c = g[4] if q < 0.16 and u < 0.5 else g[3] if q < 0.36 else g[2] if q < 0.7 else g[1]
                if (i * 2 + j * 3 + k) % 7 == 0:
                    c = g[max(0, g.index(c) - 1)]
                if u > 0.45:
                    c = g[max(0, g.index(c) - 1)]
                if j >= int(thick) and i % 3 == 0:
                    continue
                s.put(cx + i, round(arch + j), c)
            if k and abs(u) < 0.7 and not s.at(cx + i, round(arch) - 1)[3]:
                s.put(cx + i, round(arch) - 1, g[0])
    s.vl(cx, 0, 8, g[2])
    s.vl(cx - 1, 3, 4, g[3])
    s.put(cx + 1, 4, g[1])
    for x, y in ((14, 44), (31, 53), (19, 62)):            # cones
        s.rect(x, y, 2, 2, WOOD[2])
        s.put(x, y, WOOD[3])
    add("pine_top", s, cx, h, kind="top")


# --------------------------------------------------------------------------
# Low greenery
# --------------------------------------------------------------------------
def clusters(s: Cv, x: int, y: int, w: int, h: int, tones, count: int, tag: str, wrap: bool) -> None:
    """Leaf tufts of three to five pixels, each lit on its upper left."""
    r = rng(tag)
    for _ in range(count):
        i, j, k = int(r.integers(0, w)), int(r.integers(0, h)), int(r.integers(0, len(tones) - 1))
        for dx, dy, up in ((0, 0, 1), (1, 0, 0), (0, 1, 0), (-1, 1, 0), (1, 1, -1)):
            q = i + dx
            if wrap:
                q %= w
            if 0 <= q < w and 0 <= j + dy < h:
                s.put(x + q, y + j + dy, tones[max(0, min(len(tones) - 1, k + up))])


def hedge_block() -> None:
    """Clipped ixora, joins left and right every 32 px."""
    s = Cv(32, 25)
    s.rect(0, 0, 32, 11, LEAF[3])
    clusters(s, 0, 0, 32, 11, [LEAF[2], LEAF[3], LEAF[4]], 60, "hedge top", True)
    s.rect(0, 11, 32, 13, LEAF[1])
    clusters(s, 0, 11, 32, 12, [LEAF[0], LEAF[1], LEAF[2]], 70, "hedge front", True)
    s.hl(0, 0, 32, LEAF[4])
    for x in range(0, 32):
        if (x * 7) % 5 < 3:
            s.put(x, 11, LEAF[2])
        s.put(x, 23, LEAF[0] if (x * 3) % 4 else WOOD[1])
        s.put(x, 24, WOOD[0] if (x * 5) % 3 else LEAF[0])
    for x, y in ((5, 4), (13, 7), (22, 3), (28, 8), (9, 15), (25, 17)):     # flower balls
        s.rect(x, y, 3, 2, RED[3])
        s.hl(x, y, 2, ORG[3])
        s.put(x + 1, y + 2, RED[2])
    s.rect(17, 14, 3, 2, WHITE)                            # a cup stuck in it
    s.put(17, 16, PLASTER[2])
    s.outline()
    s.clear(-s.p, -s.p, s.p, s.h)
    s.clear(32, -s.p, s.p, s.h)
    add("hedge_block", s, ink=False)


def flower_bed() -> None:
    s = Cv(40, 18)
    brick = lerp_c(ORG[0], WOOD[2], 0.4)
    s.rect(0, 5, 40, 13, brick)
    s.rect(0, 5, 40, 3, shade(brick, 0.3))
    s.rect(2, 7, 36, 5, WOOD[0])                           # soil
    s.hl(2, 7, 36, INKR[1])
    for x in range(0, 40, 8):                              # edging stones, one broken out
        s.vl(x + 7, 12, 6, shade(brick, -0.4))
    s.hl(0, 12, 40, shade(brick, 0.35))
    s.hl(0, 17, 40, shade(brick, -0.4))
    s.rect(24, 13, 7, 4, shade(brick, -0.45))
    b = Cv(40, 18)
    r = rng("bed")
    heads = [RED[3], AWN[3], WHITE, VIO[4], ORG[3]]
    for i in range(18):
        x, y = 3 + i * 2, 4 + int(r.integers(0, 4)) + (i % 2) * 2
        b.vl(x, y, 11 - y, LEAF[3 if i % 3 else 2])
        b.put(x - 1, min(10, y + 3), LEAF[4])
        b.put(x + 1, min(10, y + 2), LEAF[2])
    for i in range(12):
        x, y = 3 + i * 3 + int(r.integers(0, 2)), 1 + int(r.integers(0, 5))
        if i == 5:
            continue                                       # trodden down
        c = heads[int(r.integers(0, len(heads)))]
        b.rect(x, y, 2, 2, c)
        b.put(x, y, shade(c, 0.4))
        b.put(x + 2, y + 1, shade(c, -0.25))
    s.lay(b)
    s.line(19, 9, 23, 11, LEAF[2])
    s.put(24, 11, RED[3])
    add("flower_bed", s)


def lotus() -> None:
    """Flat on the water, no outline: the pads touch the surface."""
    def pad(s: Cv, cx: float, cy: float, rx: float, ry: float, c, cut: float) -> None:
        for y in range(s.oh):
            for x in range(s.ow):
                u, v = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
                d = u * u + v * v
                if d > 1 or (abs(math.atan2(v, u) - cut) < 0.26 and d > 0.05):
                    continue
                k = shade(c, 0.28) if v < -0.45 and u < 0.4 else c
                if d > 0.74 and v > 0:
                    k = shade(c, -0.35)
                s.put(x, y, k)
        s.put(int(cx), int(cy), shade(c, 0.45))

    s = Cv(20, 12)
    pad(s, 6.5, 7, 6.4, 3.6, LEAF[2], 0.4)
    pad(s, 14.5, 9, 5, 2.8, LEAF[3], 2.6)
    f = Cv(20, 12)
    p, q = lerp_c(RED[4], VIO[4], 0.35), lerp_c(RED[4], WHITE, 0.55)
    f.poly([(9, 5), (12, 0), (15, 5), (12, 7)], q)         # flower
    f.poly([(7, 3), (10, 7), (12, 7), (10, 3)], p)
    f.poly([(17, 3), (14, 7), (12, 7), (14, 3)], p)
    f.rect(11, 5, 3, 2, q)
    f.put(12, 5, AWN[3])
    s.lay(f)
    add("lotus_a", s, kind="flat", ink=False)

    s = Cv(20, 12)
    pad(s, 5, 4, 4.8, 2.8, LEAF[3], 1.2)
    pad(s, 13, 6.5, 6.4, 3.8, LEAF[2], -2.4)
    pad(s, 5.5, 9.4, 3.6, 2, lerp_c(LEAF[3], AWN[2], 0.5), 0.2)            # an old one, yellow
    s.rect(15, 5, 2, 1, SKY[5])                            # a drop
    s.put(9, 7, TILE[4])                                   # frog
    s.put(10, 6, TILE[3])
    s.put(10, 7, TILE[3])
    add("lotus_b", s, kind="flat", ink=False)


def draw() -> None:
    for f in (royal_palm, camphor, pine, hedge_block, flower_bed, lotus):
        f()
