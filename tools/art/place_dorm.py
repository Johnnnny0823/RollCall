"""The belongings of 洛克齋: beds, wardrobes, desks, what people do in the evening, wash rooms, cellar.

@piece registers one drawing with its size; place.py takes SIZES, campusdress.py takes FOOT and LOOSE from here, so a new
thing needs one entry only. foot = (width, depth, hides a person) of the solid box, None = nobody bumps into it.
LIE: how many px above the foot line of a bed somebody lies on it (lower bunk, upper bunk).
"""
from __future__ import annotations

import numpy as np

from place_kit import (AWN, DENIM, INKR, LEAF, LED, ORG, PLASTER, RED, SKIN, SKY, STEEL, STONE, TILE, TRACK, VIO, WHITE, WOOD, Cv, add, books, box,
                       leaves, leg, lerp_c, mug, pit, plate, ring, rng, screen, shade, sheet, text, text_width, tube)

SIZES: dict[str, tuple[int, int]] = {}
FOOT: dict[str, tuple[int, int, int]] = {}
LOOSE: set[str] = set()
WALL: set[str] = set()
FLAT: set[str] = set()
LIE: dict[str, tuple[int, ...]] = {}
JOBS: list[tuple] = []
CARD, CARD_D = WOOD[4], WOOD[3]                             # cardboard
GLOW = lerp_c(AWN[4], WHITE, 0.3)
CREAM = PLASTER[3]
IVORY = lerp_c(PLASTER[3], WOOD[5], 0.35)
NIGHT = SKY[0]


def piece(name, w, h, foot=None, kind="stand", up=0, lie=None):
    SIZES[name] = (w, h)
    if foot:
        FOOT[name] = foot
    else:
        LOOSE.add(name)
    if kind == "wall":
        WALL.add(name)
    if kind == "flat":
        FLAT.add(name)
    if lie:
        LIE[name] = lie

    def deco(fn):
        JOBS.append((name, w, h, kind, up, fn))
        return fn
    return deco


def many(rows, fn):
    """rows: (piece arguments, arguments of fn)."""
    for a, b in rows:
        piece(*a[0], **a[1])(lambda s, b=b: fn(s, *b))


def draw() -> None:
    for name, w, h, kind, up, fn in JOBS:
        s = Cv(w, h)
        fn(s)
        s.outline()
        foot = None
        if kind == "stand":                                # what was drawn a little high still touches the floor
            foot = min(s.oh, int(np.nonzero(s.a[:, :, 3])[0].max()) + 1 - s.p)
        add(name, s, foot=foot, kind=kind, up=up, ink=False)


def layer(s: Cv) -> Cv:
    return Cv(s.ow, s.oh, s.p)


# --------------------------------------------------------------------------
# Cloth
# --------------------------------------------------------------------------
def cloth(s, x, y, w, h, c, how="plain", c2=None) -> None:
    """A blanket seen from above, light from the upper left."""
    c2 = c2 or shade(c, 0.35)
    s.rect(x, y, w, h, c)
    for j in range(h):
        for i in range(w):
            hit = {"check": (i // 3 + j // 3) % 2 == 0, "stripe": i % 6 < 2, "band": j % 4 == 1, "dots": i % 5 == 2 and j % 4 == 1 + (i // 5) % 2 * 2 - 1,
                   "flower": (i % 7 in (2, 3, 4) and j % 6 == 2) or (i % 7 == 3 and j % 6 in (1, 3)), "tartan": i % 8 == 3 or j % 6 == 2}.get(how, False)
            if hit:
                s.put(x + i, y + j, c2)
    s.hl(x, y, w, shade(c, 0.3))
    s.vl(x, y, h, shade(c, 0.18))
    s.hl(x, y + h - 1, w, shade(c, -0.22))
    s.vl(x + w - 1, y, h, shade(c, -0.25))


def pillow(s, x, y, w, h, c=None) -> None:
    c = c or WHITE
    s.rect(x, y, w, h, c)
    s.hl(x, y + h - 1, w, shade(c, -0.25))
    s.vl(x + w - 1, y, h, shade(c, -0.18))
    s.hl(x + 2, y + h // 2, w - 4, shade(c, -0.1))
    s.put(x, y, shade(c, -0.25))
    s.put(x + w - 1, y, shade(c, -0.3))


def fold(s, x, y, w, h, c, tag="f") -> None:
    """A heap of cloth: a lump with creases."""
    s.disc(x + w / 2, y + h * 0.62, w / 2, h * 0.42, shade(c, -0.12))
    s.disc(x + w * 0.44, y + h * 0.48, w * 0.38, h * 0.42, c)
    s.disc(x + w * 0.38, y + h * 0.36, w * 0.22, h * 0.24, shade(c, 0.24))
    s.line(int(x + w * 0.55), int(y + h * 0.3), int(x + w * 0.72), int(y + h * 0.7), shade(c, -0.32))
    s.line(int(x + w * 0.2), int(y + h * 0.75), int(x + w * 0.42), int(y + h * 0.6), shade(c, -0.28))


def shirt(s, x, y, c, w=9, h=10) -> None:
    """Hangs from a rail: y = row of the hanger."""
    s.put(x + w // 2, y - 1, STEEL[4])
    s.rect(x + 1, y, w - 2, h, c)
    s.rect(x, y + 1, w, 4, shade(c, -0.08))
    s.vl(x + 1, y + 1, h - 1, shade(c, 0.28))
    s.vl(x + w - 2, y + 1, h - 1, shade(c, -0.25))
    s.hl(x + w // 2 - 1, y, 3, shade(c, -0.45))


def trousers(s, x, y, c, h=13) -> None:
    s.rect(x, y, 7, h, c)
    s.vl(x + 3, y + 4, h - 4, shade(c, -0.45))
    s.vl(x, y, h, shade(c, 0.25))
    s.hl(x, y, 7, shade(c, -0.3))


def folds(s, x, y, w, h, c) -> None:
    """A drawn curtain."""
    s.rect(x, y, w, h, c)
    for i in range(0, w, 5):
        s.vl(x + i, y, h, shade(c, 0.22))
        if i + 2 < w:
            s.vl(x + i + 2, y, h, shade(c, -0.26))
        if i + 3 < w:
            s.vl(x + i + 3, y, h, shade(c, -0.12))
    s.hl(x, y, w, shade(c, -0.35))
    s.hl(x, y + h - 1, w, shade(c, -0.35))


def board(s, x, y, words, bg, fg) -> int:
    """Small sign, 12 px letters."""
    w = text_width(words) + 6
    s.rect(x, y, w, 14, bg)
    s.frame(x, y, w, 14, shade(bg, -0.35))
    s.hl(x, y, w, shade(bg, 0.3))
    text(s, words, x + 3, y + 1, fg)
    return w


# --------------------------------------------------------------------------
# Beds. Pillows on the left: whoever lies down has the head there
# --------------------------------------------------------------------------
STEELB, BLUEB, CREAMB = STEEL[3], DENIM[2], CREAM


def bunk(s, frame, up, low, below="bed", toy=None) -> None:
    """46 x 48, long side to the front. up, low = (blanket, pattern, second colour)."""
    d = shade(frame, -0.3)
    pit(s, 2, 14, 42, 30, INKR[0])                         # shade under the upper bed
    if below == "bed":
        s.rect(3, 15, 40, 8, lerp_c(INKR[1], frame, 0.18))
        s.rect(2, 23, 42, 9, shade(CREAM, -0.12))
        pillow(s, 3, 23, 9, 7, shade(WHITE, -0.12))
        cloth(s, 14, 22, 29, 10, shade(low[0], -0.12), low[1], low[2] if len(low) > 2 else None)
        s.rect(2, 32, 42, 5, frame)
        s.hl(2, 32, 42, shade(frame, 0.3))
        s.hl(2, 36, 42, d)
        s.rect(3, 37, 40, 9, INKR[0])
        box(s, 5, 46, 13, 2, 6, shade(CARD, -0.2), CARD_D)      # what fits under it
        s.rect(9, 41, 5, 2, CREAM)
        s.rect(21, 40, 11, 6, shade(low[0], -0.35))
        s.hl(21, 40, 11, shade(low[0], -0.1))
        s.hl(25, 42, 3, STEEL[4])
    elif below == "desk":
        s.rect(3, 15, 40, 20, lerp_c(WOOD[3], AWN[2], 0.35))    # the wall behind, lit by the lamp
        for i, k in enumerate((14, 9, 5)):
            s.disc(13, 22, k, k * 0.62, lerp_c(lerp_c(WOOD[3], AWN[2], 0.35), GLOW, 0.25 + i * 0.25))
        s.clear(-6, 10, 6, 30)
        s.rect(0, 14, 3, 30, d)
        s.rect(24, 24, 18, 1, WOOD[2])
        books(s, 24, 24, 17, 7, "loft" + str(up[0]))
        s.vl(13, 23, 9, INKR[2])                           # lamp
        s.rect(9, 19, 8, 4, RED[2])
        s.hl(9, 19, 8, RED[3])
        s.hl(10, 23, 6, GLOW)
        s.rect(2, 31, 42, 4, WOOD[4])
        s.hl(2, 31, 42, WOOD[5])
        s.rect(2, 35, 42, 2, WOOD[2])
        sheet(s, 18, 30, 8, 4, WHITE, None, "loft")
        mug(s, 30, 33, SKY[3])
        s.rect(33, 37, 10, 9, WOOD[3])                     # drawers
        for j in (37, 41):
            plate(s, 33, j, 10, 4, WOOD[3])
            s.hl(37, j + 2, 2, AWN[3])
        c = layer(s)                                       # chair pushed in
        c.rect(12, 37, 12, 3, low[0])
        c.hl(12, 37, 12, shade(low[0], 0.3))
        leg(c, 13, 47, 7, INKR[3])
        leg(c, 21, 47, 7, INKR[3])
        s.lay(c)
    elif below == "curtain":
        folds(s, 2, 15, 34, 26, low[0])
        s.rect(36, 15, 7, 17, lerp_c(INKR[1], AWN[2], 0.55))    # a lamp is on behind it
        s.rect(36, 24, 7, 8, lerp_c(CREAM, AWN[2], 0.4))
        s.hl(2, 14, 42, STEEL[4])
        for i in range(4, 36, 6):
            s.put(i, 14, INKR[2])
        s.rect(2, 40, 42, 4, frame)
        s.hl(2, 40, 42, shade(frame, 0.3))
    elif below == "clothes":
        s.hl(3, 18, 40, STEEL[4])
        for i, c in enumerate((RED[2], CREAM, DENIM[1], TILE[3], VIO[2])):
            shirt(s, 4 + i * 8, 20, c, 8, 13)
        s.rect(3, 36, 40, 10, frame)
        for i in range(2):
            plate(s, 3 + i * 20, 37, 20, 8, frame)
            s.hl(11 + i * 20, 40, 4, STEEL[4])
    # upper bed
    s.rect(1, 1, 44, 9, CREAM)
    pillow(s, 3, 1, 10, 8)
    cloth(s, 15, 0, 29, 10, up[0], up[1], up[2] if len(up) > 2 else None)
    s.rect(0, 10, 46, 5, frame)
    s.hl(0, 10, 46, shade(frame, 0.34))
    s.hl(0, 14, 46, d)
    for x in (0, 43):                                      # posts
        s.rect(x, 0, 3, 48, frame)
        s.vl(x, 0, 48, shade(frame, 0.3))
        s.vl(x + 2, 0, 48, d)
    t = layer(s)                                           # ladder
    if below != "clothes":
        for x in (34, 40):
            t.vl(x, 8, 38, shade(frame, 0.2))
            t.vl(x + 1, 8, 38, d)
        for y in range(12, 45, 6):
            t.hl(34, y, 8, shade(frame, 0.34))
    if toy == "bear":
        t.disc(27, 1, 4, 3.6, WOOD[3])
        t.disc(27, 6, 4.6, 4, WOOD[4])
        t.disc(24, -2, 1.6, 1.6, WOOD[3])
        t.disc(30, -2, 1.6, 1.6, WOOD[3])
        t.put(25, 0, INKR[0]), t.put(28, 0, INKR[0]), t.put(27, 2, INKR[0])
    elif toy == "whale":
        t.disc(26, 3, 9, 4.4, SKY[3])
        t.hl(20, 6, 11, SKY[5])
        t.poly([(34, 2), (39, -3), (38, 4)], SKY[3])
        t.put(20, 2, INKR[0])
        t.hl(22, 0, 6, SKY[4])
    elif toy == "towel":
        cloth(t, 18, 8, 10, 12, AWN[3], "band", RED[3])
    elif toy == "ball":
        t.disc(25, 2, 4.5, 4.5, ORG[2])
        t.vl(25, -2, 9, INKR[1])
        t.hl(21, 2, 9, INKR[1])
        t.put(23, 0, ORG[4])
    elif toy == "laptop":
        t.rect(20, -4, 12, 8, INKR[2])
        t.rect(21, -3, 10, 6, SKY[4])
        t.hl(22, -1, 6, WHITE)
        t.rect(20, 4, 12, 2, STEEL[3])
    s.lay(t)


_B = dict(foot=(44, 13, 1))
many([
    ((("bunk_a", 46, 48), dict(_B, lie=(16, 38))), (STEELB, (DENIM[2], "check"), (RED[2], "stripe", CREAM), "bed", None)),
    ((("bunk_b", 46, 48), dict(_B, lie=(0, 38))), (WOOD[3], (TILE[2], "tartan", AWN[3]), (RED[2],), "desk", None)),
    ((("bunk_c", 46, 48), dict(_B, lie=(0, 38))), (CREAM, (RED[4], "dots", WHITE), (VIO[2],), "curtain", "bear")),
    ((("bunk_d", 46, 48), dict(_B, lie=(16, 38))), (WOOD[2], (ORG[2], "band", AWN[4]), (LEAF[2], "check"), "bed", "towel")),
    ((("bunk_e", 46, 48), dict(_B, lie=(0, 38))), (SKY[4], (AWN[3], "flower", RED[3]), (SKY[3],), "clothes", "whale")),
    ((("bunk_f", 46, 48), dict(_B, lie=(16, 38))), (CREAM, (VIO[3], "stripe", WHITE), (TILE[4], "flower", WHITE), "bed", None)),
    ((("bunk_g", 46, 48), dict(_B, lie=(0, 38))), (STEEL[1], (INKR[3], "tartan", RED[3]), (DENIM[1],), "curtain", "laptop")),
    ((("bunk_h", 46, 48), dict(_B, lie=(16, 38))), (STEEL[2], (SKY[4], "band", WHITE), (AWN[2], "tartan", WOOD[1]), "bed", "ball")),
], bunk)


def bunk_end(s, frame, up, low) -> None:
    """24 x 56, foot end to the front, for the side walls."""
    d = shade(frame, -0.3)
    s.rect(1, 2, 22, 27, CREAM)
    pillow(s, 5, 3, 14, 8)
    cloth(s, 2, 13, 20, 17, *up)
    s.rect(2, 11, 20, 3, shade(CREAM, 0.2))
    s.rect(0, -2, 24, 5, frame)                            # head board
    s.hl(0, -2, 24, shade(frame, 0.35))
    s.hl(0, 2, 24, d)
    s.rect(2, 29, 20, 24, INKR[0])
    s.rect(2, 37, 20, 6, shade(low[0], -0.2))              # end of the lower bed
    cloth(s, 2, 35, 20, 8, shade(low[0], -0.15), *low[1:])
    for y in (29, 43):
        s.rect(0, y, 24, 5, frame)
        s.hl(0, y, 24, shade(frame, 0.35))
        s.hl(0, y + 4, 24, d)
    for x in (0, 21):
        s.rect(x, 0, 3, 56, frame)
        s.vl(x, 0, 56, shade(frame, 0.3))
        s.vl(x + 2, 0, 56, d)
    s.rect(5, 50, 8, 5, RED[2] if low[0] != RED[2] else SKY[3])     # slippers' box under it
    s.hl(5, 50, 8, WHITE)


_E = dict(foot=(22, 30, 1))
many([
    ((("bunkv_a", 24, 58), _E), (STEELB, (SKY[3], "check", SKY[5]), (LEAF[3], "stripe"))),
    ((("bunkv_b", 24, 58), _E), (WOOD[3], (RED[2], "tartan", AWN[3]), (SKY[2], "check"))),
    ((("bunkv_c", 24, 58), _E), (CREAM, (TILE[3], "dots", WHITE), (RED[4], "flower", WHITE))),
    ((("bunkv_d", 24, 58), _E), (STEEL[1], (VIO[2], "band", VIO[4]), (ORG[2], "stripe", AWN[3]))),
], bunk_end)


def bed(s, frame, quilt, extra=None) -> None:
    """Single bed, 44 x 27."""
    d = shade(frame, -0.3)
    s.rect(2, 4, 40, 12, CREAM)
    pillow(s, 4, 5, 9, 9)
    cloth(s, 15, 4, 26, 13, *quilt)
    s.rect(15, 4, 3, 13, shade(quilt[0], 0.5))
    s.rect(0, 17, 44, 5, frame)
    s.hl(0, 17, 44, shade(frame, 0.32))
    s.hl(0, 21, 44, d)
    s.rect(3, 22, 38, 4, INKR[0])
    for x, h0 in ((0, -3), (41, 2)):
        s.rect(x, h0, 3, 27 - h0, frame)
        s.vl(x, h0, 27 - h0, shade(frame, 0.32))
        s.hl(x, h0, 3, shade(frame, 0.45))
    if extra == "heap":                                    # got up in a hurry
        t = layer(s)
        fold(t, 20, 0, 18, 14, quilt[0])
        s.lay(t)
    if extra == "bear":
        t = layer(s)
        t.disc(9, 4, 4, 3.6, WOOD[3]), t.disc(9, 9, 4.4, 4, WOOD[4]), t.disc(6, 1, 1.6, 1.6, WOOD[3]), t.disc(12, 1, 1.6, 1.6, WOOD[3])
        t.put(7, 3, INKR[0]), t.put(10, 3, INKR[0])
        s.lay(t)


_S = dict(foot=(42, 13, 0), lie=(12,))
many([
    ((("bed_a", 44, 29), _S), (WOOD[3], (TILE[2], "check", TILE[4]))),
    ((("bed_b", 44, 29), _S), (STEEL[2], (SKY[2], "stripe", SKY[4]), "heap")),
    ((("bed_c", 44, 29), _S), (CREAM, (RED[4], "flower", WHITE), "bear")),
    ((("bed_d", 44, 29), _S), (WOOD[2], (AWN[2], "tartan", RED[2]))),
], bed)


def bed_end(s, frame, quilt) -> None:
    d = shade(frame, -0.3)
    s.rect(1, 2, 20, 30, CREAM)
    pillow(s, 4, 4, 14, 8)
    cloth(s, 1, 14, 20, 19, *quilt)
    s.rect(1, 14, 20, 3, shade(quilt[0], 0.5))
    s.rect(0, -4, 22, 7, frame)
    s.hl(0, -4, 22, shade(frame, 0.4))
    s.rect(0, 33, 22, 7, frame)
    s.hl(0, 33, 22, shade(frame, 0.35))
    s.hl(0, 39, 22, d)
    for x in (0, 19):
        s.rect(x, 40, 3, 3, d)


_V = dict(foot=(20, 30, 0))
many([
    ((("bedv_a", 22, 47), _V), (WOOD[3], (DENIM[3], "band", WHITE))),
    ((("bedv_b", 22, 47), _V), (CREAM, (VIO[3], "dots", WHITE))),
    ((("bedv_c", 22, 47), _V), (STEEL[2], (LEAF[2], "tartan", AWN[3]))),
], bed_end)


def mattress(s, c, how, c2, messy=False) -> None:
    s.rect(0, 1, 40, 12, CREAM)
    s.rect(0, 13, 40, 3, shade(CREAM, -0.25))
    s.hl(0, 1, 40, WHITE)
    pillow(s, 2, 2, 9, 9, SKY[5] if messy else WHITE)
    cloth(s, 14, 1, 26, 14, c, how, c2)
    if messy:
        s.poly([(14, 9), (24, 15), (14, 15)], CREAM)


many([
    ((("mattress_a", 40, 16), dict(foot=(38, 10, 0), lie=(3,))), (DENIM[2], "check", DENIM[3])),
    ((("mattress_b", 40, 16), dict(foot=(38, 10, 0), lie=(3,))), (RED[2], "tartan", AWN[3], True)),
    ((("mattress_c", 40, 16), dict(foot=(38, 10, 0), lie=(3,))), (LEAF[3], "band", LEAF[5])),
], mattress)


# --------------------------------------------------------------------------
# Wardrobes, shelves, bags
# --------------------------------------------------------------------------
def wardrobe(s, c, look="plain") -> None:
    """26 x 46."""
    box(s, 0, 46, 26, 7, 39, shade(c, 0.2), shade(c, -0.1))
    s.rect(1, 44, 24, 2, INKR[1])
    if look == "open":
        pit(s, 2, 9, 22, 34, INKR[1])
        s.hl(2, 13, 22, STEEL[4])
        for i, k in enumerate((DENIM[2], RED[2], CREAM)):
            shirt(s, 3 + i * 7, 15, k, 7, 14)
        fold(s, 3, 34, 11, 9, TILE[3])
        fold(s, 12, 35, 11, 8, AWN[2])
        s.poly([(24, 9), (30, 12), (30, 45), (24, 43)], shade(c, -0.2))
        s.vl(29, 13, 31, shade(c, 0.1))
        s.rect(26, 20, 2, 6, WHITE)
    else:
        for i in range(2):
            plate(s, 1 + i * 12, 9, 12, 34, c, 0.22, -0.3)
            if look == "louvre":
                for j in range(12, 24, 2):
                    s.hl(3 + i * 12, j, 8, shade(c, -0.35))
            else:
                s.frame(3 + i * 12, 12, 8, 27, shade(c, -0.18))
        s.rect(10, 25, 1, 5, STEEL[4])
        s.rect(15, 25, 1, 5, STEEL[4])
        if look == "mirror":
            s.rect(15, 12, 8, 26, SKY[4])
            for j in range(8):
                s.put(21 - j, 15 + j, WHITE)
                s.put(22 - j, 17 + j, SKY[5])
        if look == "stickers":
            s.rect(4, 14, 5, 5, RED[3]), s.put(6, 16, WHITE)
            s.disc(19, 18, 3, 3, AWN[3]), s.put(18, 17, INKR[1]), s.put(20, 17, INKR[1]), s.hl(18, 19, 3, INKR[1])
            s.rect(5, 32, 5, 3, SKY[4]), s.rect(17, 31, 4, 5, TILE[3])
    t = layer(s)                                           # on top: what is needed once a year
    if look in ("plain", "stickers"):
        box(t, 3, 5, 14, 3, 6, CARD, CARD_D)
        t.rect(8, 1, 5, 2, CREAM)
    elif look == "louvre":
        t.rect(4, -4, 17, 8, RED[1]), t.hl(4, -4, 17, RED[3]), t.hl(10, -5, 5, INKR[1]), t.vl(8, -4, 8, AWN[2]), t.vl(17, -4, 8, AWN[2])
    elif look == "mirror":
        t.disc(13, 0, 6, 4.4, CREAM), t.hl(7, 2, 13, RED[3])          # a hat
    s.lay(t)


many([((("wardrobe_" + k, 30 if k == "d" else 26, 50), dict(foot=(24, 10, 1))), v) for k, v in (
    ("a", (WOOD[3], "plain")), ("b", (CREAM, "mirror")), ("c", (lerp_c(TILE[3], CREAM, 0.35), "louvre")), ("d", (WOOD[4], "open")),
    ("e", (lerp_c(SKY[3], STEEL[3], 0.5), "stickers")))], wardrobe)


@piece("drawers", 26, 30, (24, 9, 0))
def drawers(s):
    box(s, 0, 30, 26, 7, 17, WOOD[4], WOOD[3])
    for j in range(3):
        plate(s, 1, 14 + j * 5, 24, 5, WOOD[3])
        s.rect(11, 16 + j * 5, 4, 1, AWN[3])
    s.rect(4, 23, 7, 3, RED[2])                            # a sleeve that did not fit in
    t = layer(s)
    t.rect(3, 0, 8, 9, WHITE), t.rect(4, 1, 6, 6, SKY[4]), t.rect(6, 3, 3, 4, SKIN[2])            # photograph
    t.disc(18, 7, 3, 3, TILE[2]), t.vl(17, 0, 5, LEAF[3]), t.vl(19, -1, 6, LEAF[4]), t.put(16, 1, LEAF[4]), t.put(20, 0, RED[3])
    s.lay(t)


@piece("shelf_mix", 34, 44, (32, 9, 1))
def shelf_mix(s):
    """Open shelf with the things of six people."""
    s.rect(0, 0, 34, 44, WOOD[2])
    s.hl(0, 0, 34, WOOD[4])
    for j, y in enumerate((3, 14, 25, 35)):
        pit(s, 2, y, 30, 9 if j else 10, INKR[1])
        s.hl(1, y + (9 if j else 10), 32, WOOD[4])
    books(s, 3, 13, 14, 8, "mixa")
    s.rect(20, 6, 9, 7, AWN[2]), s.rect(22, 8, 5, 3, INKR[1])          # radio
    s.rect(4, 17, 7, 6, RED[2]), s.hl(4, 17, 7, RED[4]), s.disc(17, 20, 3, 3, ORG[2]), books(s, 22, 23, 9, 7, "mixb")
    s.rect(3, 29, 12, 5, SKY[3]), s.hl(3, 29, 12, SKY[5]), mug(s, 19, 34, WHITE, 4, 5), s.rect(25, 28, 5, 6, TILE[3])
    fold(s, 3, 36, 12, 8, VIO[3]), s.rect(18, 37, 12, 6, CARD_D), s.hl(18, 37, 12, CARD)


@piece("manga_wall", 64, 46, (62, 9, 1))
def manga_wall(s):
    """Floor to ceiling, and the ceiling is not high enough."""
    s.rect(0, 2, 64, 44, WOOD[1])
    s.hl(0, 2, 64, WOOD[3])
    for k in range(2):
        for j in range(5):
            y = 4 + j * 8
            pit(s, 2 + k * 31, y, 29, 7, INKR[0])
            books(s, 3 + k * 31, y + 7, 28, 6, f"manga{k}{j}", 0.03, [AWN[3], RED[3], SKY[4], WHITE, ORG[2], VIO[3], LEAF[4], RED[2]])
            s.hl(2 + k * 31, y + 7, 29, WOOD[3])
    s.rect(1, 44, 62, 2, WOOD[0])
    t = layer(s)
    books(t, 6, 2, 20, 6, "mangatop", 0.0, [AWN[3], RED[3], SKY[4], WHITE, ORG[2]])
    for i in range(5):
        c = [RED[3], AWN[3], SKY[4], WHITE, VIO[3]][i]
        t.rect(38 + i % 2, 0 - i * 2, 11, 2, c), t.hl(38 + i % 2, 1 - i * 2, 11, shade(c, -0.3))
    s.lay(t)


@piece("shoe_rack", 34, 22, (32, 8, 0))
def shoe_rack(s):
    for y in (5, 13, 20):
        s.rect(0, y, 34, 2, WOOD[3]), s.hl(0, y, 34, WOOD[4])
    for x in (0, 32):
        s.rect(x, 3, 2, 19, WOOD[2])
    s.rect(2, 7, 30, 6, INKR[1]), s.rect(2, 15, 30, 5, INKR[1])
    for y, row in ((5, (RED[2], WHITE, INKR[3], SKY[3])), (13, (WHITE, ORG[2], TILE[2])), (20, (SKY[4], INKR[3], RED[3], WHITE))):
        for i, c in enumerate(row):
            x = 3 + i * 8 + (3 if len(row) == 3 else 0)
            for q in (0, 3):
                s.rect(x + q, y - 3, 2, 3, c), s.put(x + q, y - 3, shade(c, 0.35))
            s.hl(x, y - 1, 5, shade(WHITE, -0.1) if c != WHITE else STEEL[3])


@piece("suitcase", 32, 24, (28, 9, 0))
def suitcase(s):
    """Lies open; nothing has been put away yet."""
    s.rect(1, 0, 30, 11, shade(RED[2], -0.25)), s.rect(3, 1, 26, 9, INKR[2])
    s.line(5, 9, 15, 2, VIO[3]), s.line(27, 9, 16, 2, VIO[3])
    box(s, 0, 24, 32, 8, 6, INKR[1], RED[2])
    s.hl(0, 18, 32, RED[4])
    s.rect(14, 20, 4, 2, STEEL[4])
    t = layer(s)
    cloth(t, 2, 11, 10, 6, SKY[3], "stripe", WHITE), cloth(t, 13, 10, 9, 7, CREAM), cloth(t, 23, 11, 7, 6, TILE[2])
    t.rect(15, 8, 5, 3, AWN[2])
    s.lay(t)
    s.rect(26, 19, 4, 4, WHITE), s.rect(27, 20, 2, 1, SKY[3])      # luggage tag


@piece("suitcase_up", 18, 28, (16, 7, 0))
def suitcase_up(s):
    s.vl(6, 0, 7, STEEL[3]), s.vl(11, 0, 7, STEEL[3]), s.hl(6, 0, 6, STEEL[4])
    box(s, 0, 26, 18, 4, 16, TILE[3], TILE[2])
    for x in (4, 8, 12):
        s.vl(x, 11, 14, TILE[1])
    s.rect(2, 26, 3, 2, INKR[1]), s.rect(13, 26, 3, 2, INKR[1])
    s.rect(9, 14, 6, 5, AWN[3]), s.put(11, 16, RED[2])


@piece("backpack_open", 22, 24, (16, 7, 0))
def backpack_open(s):
    s.poly([(3, 9), (19, 9), (21, 23), (1, 23)], SKY[2]), s.vl(3, 11, 11, SKY[3]), s.rect(2, 21, 18, 3, SKY[1])
    s.rect(4, 6, 14, 4, INKR[1])                           # the mouth, and what sticks out of it
    s.rect(5, 1, 4, 8, RED[3]), s.vl(5, 1, 8, RED[4]), s.rect(10, 3, 3, 6, AWN[3]), s.rect(14, -1, 3, 10, SKY[5]), s.rect(14, -1, 3, 2, SKY[1])
    s.rect(3, 9, 16, 2, SKY[4]), s.rect(6, 14, 10, 7, SKY[3]), s.hl(6, 14, 10, SKY[4]), s.hl(6, 16, 10, SKY[1]), s.put(13, 17, AWN[3]), s.put(13, 18, AWN[3])
    s.vl(0, 12, 9, WOOD[2]), s.vl(21, 12, 9, WOOD[2])


@piece("parcel", 28, 26, (26, 10, 0))
def parcel(s):
    box(s, 0, 26, 18, 6, 11, CARD, CARD_D), s.rect(8, 9, 3, 6, WOOD[5]), s.rect(8, 15, 3, 5, WOOD[5]), s.rect(2, 19, 6, 4, WHITE), s.hl(3, 20, 4, INKR[2])
    t = layer(s)
    box(t, 14, 26, 13, 5, 6, shade(SKY[3], 0.2), SKY[3]), t.rect(20, 15, 2, 11, AWN[3]), box(t, 3, 11, 11, 4, 5, CARD, CARD_D), t.hl(3, 8, 11, RED[3])
    s.lay(t)


@piece("cardboard", 32, 28, (28, 8, 0))
def cardboard(s):
    """Flattened boxes against each other, a cutter on top."""
    s.poly([(3, 1), (26, 0), (29, 25), (6, 26)], CARD_D), s.line(3, 1, 26, 0, CARD), s.line(15, 1, 17, 25, WOOD[2])
    t = layer(s)
    t.poly([(0, 8), (20, 5), (24, 27), (2, 28)], CARD), t.line(0, 8, 20, 5, WOOD[5]), t.line(1, 17, 22, 15, CARD_D)
    t.poly([(12, 10), (17, 9), (18, 14), (13, 15)], INKR[1])           # a letter has been cut out
    t.rect(24, 23, 8, 2, AWN[2]), t.rect(22, 23, 3, 2, STEEL[5])
    s.lay(t)


@piece("cloth_pile", 32, 18, (26, 8, 0))
def cloth_pile(s):
    fold(s, 0, 3, 18, 15, VIO[2]), fold(s, 13, 2, 18, 16, RED[2]), fold(s, 6, 0, 16, 12, AWN[2])
    s.line(8, 12, 17, 16, WHITE), s.disc(25, 15, 2.4, 2.4, SKY[4]), s.put(25, 15, INKR[0])


@piece("laundry_basket", 22, 24, (18, 8, 0))
def laundry_basket(s):
    s.poly([(1, 9), (21, 9), (19, 24), (3, 24)], SKY[4])
    for x in range(4, 19, 4):
        s.vl(x, 13, 9, SKY[2])
    s.rect(0, 8, 22, 3, SKY[5]), s.hl(0, 10, 22, SKY[3]), s.hl(3, 23, 16, SKY[2])
    t = layer(s)
    fold(t, 2, 0, 12, 10, RED[3]), fold(t, 9, 1, 12, 9, CREAM), t.rect(15, 7, 4, 7, INKR[3])
    s.lay(t)


@piece("boxes_corr", 30, 30, (28, 10, 0))
def boxes_corr(s):
    box(s, 0, 30, 28, 7, 11, CARD, CARD_D), s.rect(12, 12, 4, 7, WOOD[5]), s.rect(12, 19, 4, 5, WOOD[5]), s.rect(3, 23, 7, 5, WHITE), s.hl(4, 25, 5, RED[2])
    t = layer(s)
    box(t, 4, 14, 18, 5, 8, shade(CARD, -0.1), shade(CARD_D, -0.1)), t.hl(4, 9, 18, AWN[4]), t.rect(8, -1, 4, 6, RED[2]), t.rect(13, -3, 3, 8, SKY[3]), t.rect(17, 0, 3, 4, AWN[3])
    s.lay(t)


@piece("umbrellas", 18, 28, (14, 7, 0))
def umbrellas(s):
    for x, c in ((4, RED[2]), (8, SKY[3]), (12, AWN[2])):
        s.vl(x, 0, 6, WOOD[4]), s.hl(x, 0, 2, WOOD[4]), s.rect(x - 1, 5, 3, 13, c), s.vl(x - 1, 5, 13, shade(c, 0.3))
    s.rect(1, 14, 16, 13, STEEL[2]), s.hl(1, 14, 16, STEEL[4]), s.hl(1, 20, 16, STEEL[1]), s.vl(1, 14, 13, STEEL[3]), s.hl(1, 26, 16, STEEL[0])


# --------------------------------------------------------------------------
# Desks
# --------------------------------------------------------------------------
def study_desk(s, wood, lampc, kind) -> None:
    """36 x 34: lamp on the left, pile of books on the right."""
    box(s, 0, 34, 36, 10, 11, shade(wood, 0.12), shade(wood, -0.12))
    s.rect(12, 26, 22, 8, INKR[1])
    for j in range(2):
        plate(s, 1, 24 + j * 5, 11, 5, shade(wood, -0.05)), s.hl(5, 26 + j * 5, 3, AWN[3])
    s.disc(9, 18, 8, 3.6, lerp_c(shade(wood, 0.12), GLOW, 0.75))       # the lamp is on
    t = layer(s)
    t.vl(6, 6, 11, INKR[3]), t.hl(4, 17, 6, INKR[3]), t.line(6, 6, 10, 3, INKR[3])
    t.poly([(8, 1), (16, 1), (18, 7), (7, 7)], lampc), t.hl(9, 1, 6, shade(lampc, 0.35)), t.hl(8, 7, 10, GLOW)
    if kind == "books":
        for i, c in enumerate((RED[2], SKY[3], AWN[2], TILE[2], WHITE, VIO[2])):
            t.rect(23 + (i * 3) % 4, 16 - i * 3, 11, 3, c), t.hl(23 + (i * 3) % 4, 16 - i * 3, 11, shade(c, 0.3)), t.rect(23 + (i * 3) % 4, 17 - i * 3, 1, 1, WHITE)
        sheet(t, 12, 16, 9, 6, WHITE, None, "sd1")
    elif kind == "laptop":
        t.rect(19, 6, 14, 10, INKR[2]), t.rect(20, 7, 12, 8, SKY[4]), t.hl(21, 9, 8, WHITE), t.hl(21, 11, 6, WHITE), t.rect(18, 16, 16, 3, STEEL[3]), t.hl(18, 16, 16, STEEL[5])
        mug(t, 14, 21, RED[3])
    elif kind == "plants":
        for x, k in ((22, LEAF[4]), (28, LEAF[3])):
            t.rect(x, 14, 5, 5, ORG[1]), t.disc(x + 2.5, 11, 3.5, 3.6, k), t.put(x + 1, 9, LEAF[5])
        sheet(t, 12, 16, 8, 5, WHITE, None, "sd3")
    elif kind == "letters":
        sheet(t, 14, 15, 10, 6, SKY[5], SKY[3], "sd4"), sheet(t, 25, 14, 9, 6, WHITE, RED[2], "sd5"), t.rect(27, 7, 6, 7, AWN[2]), t.rect(28, 8, 4, 5, SKIN[3])
    s.lay(t)
    c = layer(s)                                           # stool
    c.rect(18, 26, 11, 3, RED[2] if lampc != RED[2] else DENIM[2]), c.hl(18, 26, 11, RED[4] if lampc != RED[2] else DENIM[4])
    leg(c, 19, 36, 7, INKR[3]), leg(c, 26, 36, 7, INKR[3])
    s.lay(c)


many([((("lamp_desk", 36, 38), dict(foot=(34, 11, 0))), (WOOD[4], RED[2], "books")), ((("lamp_desk_b", 36, 38), dict(foot=(34, 11, 0))), (WOOD[3], TILE[2], "laptop")),
      ((("lamp_desk_c", 36, 38), dict(foot=(34, 11, 0))), (IVORY, AWN[2], "plants")), ((("lamp_desk_d", 36, 38), dict(foot=(34, 11, 0))), (WOOD[2], SKY[3], "letters"))], study_desk)


@piece("book_pile", 18, 20, (14, 7, 0))
def book_pile(s):
    for i, (c, w, x) in enumerate(((SKY[2], 17, 0), (RED[2], 15, 2), (AWN[2], 16, 0), (WHITE, 12, 3), (TILE[2], 13, 2))):
        y = 17 - i * 3
        s.rect(x, y, w, 3, c), s.hl(x, y, w, shade(c, 0.35)), s.rect(x + w - 2, y + 1, 2, 1, WHITE), s.hl(x, y + 2, w, shade(c, -0.3))
    t = layer(s)
    t.poly([(3, 3), (9, 1), (15, 3), (9, 5)], WHITE), t.line(9, 1, 9, 5, STEEL[3])
    s.lay(t)


def pc_game(s, glow, chair, wide, on) -> None:
    """Gaming desk, 40 x 42, the screens throw their colour over it."""
    if not on:
        glow = INKR[3]
    box(s, 0, 42, 40, 10, 11, INKR[3], INKR[2])
    s.rect(2, 34, 26, 8, INKR[0]), s.rect(30, 32, 8, 10, INKR[1]), s.frame(30, 32, 8, 10, INKR[4]), s.rect(32, 34, 4, 6, glow), s.disc(34, 37, 1.6, 1.6, WHITE)
    s.hl(1, 25, 38, lerp_c(INKR[3], glow, 0.6)), s.hl(4, 24, 30, lerp_c(INKR[3], glow, 0.35))
    t = layer(s)
    t.rect(17, 18, 5, 5, INKR[2]), t.hl(14, 22, 11, INKR[3])
    if not on:
        for q in ((2, 3, 36, 16),) if wide else ((1, 5, 18, 14), (20, 3, 18, 15)):
            screen(t, *q, None, INKR[1])
    elif wide:
        screen(t, 2, 3, 36, 16, SKY[1], INKR[1])
        t.rect(3, 13, 34, 4, LEAF[2]), t.rect(9, 9, 6, 5, STEEL[2]), t.rect(22, 7, 9, 7, WOOD[2]), t.disc(18, 11, 2.4, 2, AWN[3]), t.put(19, 10, WHITE), t.hl(4, 5, 7, RED[3]), t.hl(29, 5, 6, SKY[4])
    else:
        screen(t, 1, 5, 18, 14, SKY[2], INKR[1]), screen(t, 20, 3, 18, 15, VIO[1], INKR[1])
        t.rect(2, 13, 16, 4, WOOD[3]), t.rect(6, 10, 3, 4, RED[3]), t.rect(12, 9, 3, 5, WHITE), t.disc(29, 9, 4, 3, VIO[4]), t.disc(29, 9, 2, 1.6, AWN[4]), t.hl(22, 14, 9, LED), t.hl(4, 7, 5, AWN[3])
    s.lay(t)
    s.rect(8, 26, 15, 3, INKR[1])
    for i in range(7):
        s.put(9 + i * 2, 27, [RED[3], AWN[3], LED, SKY[4]][i % 4] if on else INKR[4])
    s.rect(26, 26, 2, 3, STEEL[4]), s.rect(33, 23, 3, 5, RED[3]), s.hl(33, 23, 3, STEEL[5])
    c = layer(s)
    c.rect(9, 29, 12, 9, chair), c.vl(9, 29, 9, shade(chair, 0.3)), c.rect(12, 29, 6, 9, INKR[2]), c.hl(9, 29, 12, shade(chair, 0.4))
    c.rect(14, 38, 2, 4, STEEL[2]), c.hl(10, 42, 10, INKR[1])
    s.lay(c)


many([(((n + e, 40, 43), dict(foot=(38, 12, 0))), (*v, bool(e))) for e in ("", "_on") for n, v in (
    ("pc_game", (SKY[4], RED[2], True)), ("pc_game_b", (VIO[3], SKY[2], False)), ("pc_game_c", (ORG[2], TILE[2], True)), ("pc_game_d", (LED, AWN[2], False)))], pc_game)


@piece("vanity", 32, 42, (30, 10, 0))
def vanity(s):
    s.rect(4, 0, 24, 21, CREAM), s.rect(7, 3, 18, 16, SKY[4]), s.rect(7, 12, 18, 7, SKY[3])
    for j in range(9):
        s.put(20 - j, 4 + j, WHITE), s.put(22 - j, 5 + j, SKY[5])
    for i in range(4):
        for x in (5, 26):
            s.put(x, 3 + i * 5, AWN[4]), s.put(x, 4 + i * 5, AWN[3])
        s.put(9 + i * 5, 1, AWN[4])
    box(s, 0, 42, 32, 9, 12, IVORY, CREAM)
    for x in (1, 21):
        plate(s, x, 31, 10, 5, CREAM), s.hl(x + 4, 33, 2, AWN[2])
    s.rect(12, 32, 8, 10, INKR[1]), s.rect(1, 37, 10, 5, INKR[1]), s.rect(21, 37, 10, 5, INKR[1]), s.rect(1, 36, 2, 6, CREAM), s.rect(29, 36, 2, 6, CREAM)
    t = layer(s)
    t.rect(3, 23, 3, 6, RED[3]), t.rect(7, 25, 2, 4, VIO[3]), t.rect(10, 24, 3, 5, WHITE), t.hl(10, 24, 3, AWN[2]), t.rect(24, 24, 5, 5, SKY[4]), t.hl(24, 24, 5, WHITE), t.vl(20, 22, 7, WOOD[3]), t.rect(19, 21, 3, 3, RED[4])
    s.lay(t)


# --------------------------------------------------------------------------
# What they are busy with
# --------------------------------------------------------------------------
def low_table(s, w, h, y, d, c) -> None:
    """Table board with legs: y = foot, h = height of the board, d = depth."""
    for x in (1, w - 3):
        leg(s, x, y, h, shade(c, -0.35))
    s.rect(0, y - h - d, w, d, c), s.hl(0, y - h - d, w, shade(c, 0.35)), s.vl(0, y - h - d, d, shade(c, 0.2))
    s.rect(0, y - h, w, 3, shade(c, -0.25)), s.hl(0, y - h + 2, w, shade(c, -0.45))


def cushion(s, x, y, c, w=13, h=7) -> None:
    s.disc(x + w / 2, y + h / 2, w / 2, h / 2, shade(c, -0.2)), s.disc(x + w / 2, y + h / 2 - 1, w / 2, h / 2 - 0.4, c), s.hl(x + 3, y + 1, w - 7, shade(c, 0.35)), s.put(x + w // 2, y + h // 2 - 1, shade(c, -0.4))


for _n, _c in (("cushion_a", RED[3]), ("cushion_b", SKY[3]), ("cushion_c", AWN[2]), ("cushion_d", TILE[3])):
    piece(_n, 14, 8, None, "flat")(lambda s, c=_c: cushion(s, 0, 0, c, 14, 8))


@piece("hotpot", 48, 32, (44, 16, 0))
def hotpot(s):
    low_table(s, 48, 9, 32, 18, WOOD[3])
    t = layer(s)
    t.rect(13, 14, 22, 5, INKR[2]), t.hl(13, 14, 22, INKR[4]), t.put(31, 17, RED[4]), t.put(33, 17, LED)           # the induction plate that is not allowed
    t.disc(24, 11, 11, 6.4, STEEL[2]), t.rect(13, 11, 22, 3, STEEL[2]), t.disc(24, 10, 11, 5.6, STEEL[4]), t.disc(24, 10, 9.4, 4.4, ORG[1]), t.disc(20, 9.5, 5, 3.2, ORG[2])
    for x, y, c in ((18, 9, WHITE), (22, 11, LEAF[4]), (26, 8, RED[4]), (29, 11, AWN[3]), (21, 7, LEAF[3]), (30, 8, WHITE)):
        t.rect(x, y, 2, 2, c)
    for x, y in ((3, 8), (39, 7), (5, 17), (38, 17)):
        t.disc(x + 3, y + 2, 3.4, 2.2, SKY[5]), t.disc(x + 3, y + 1.6, 2, 1.1, ORG[2])
    t.rect(9, 20, 9, 3, RED[4]), t.hl(9, 20, 9, WHITE), t.rect(20, 20, 8, 3, LEAF[4]), t.hl(20, 20, 8, LEAF[5]), t.rect(41, 11, 3, 5, TILE[2])
    s.lay(t)
    st = layer(s)
    for x, y, h in ((19, 0, 5), (24, -4, 7), (29, -1, 5)):
        for j in range(h):
            st.put(x + (j // 2) % 2, y + j, WHITE)
    _over(s, st)


def _over(s, t) -> None:
    m = t.a[:, :, 3] > 0
    s.a[m] = t.a[m]
    s.ink[m] = t.a[m]                                      # no outline around steam


@piece("card_table", 40, 28, (36, 14, 0))
def card_table(s):
    low_table(s, 40, 9, 28, 16, WOOD[2]), s.rect(2, 5, 36, 12, LEAF[2]), s.frame(2, 5, 36, 12, LEAF[1])
    for x, y, c in ((6, 7, RED[3]), (10, 8, INKR[1]), (17, 9, RED[3]), (21, 8, INKR[1]), (25, 9, RED[3])):
        s.rect(x, y, 4, 5, WHITE), s.put(x + 1, y + 1, c), s.put(x + 2, y + 3, c), s.hl(x, y + 4, 4, STEEL[3])
    s.rect(31, 7, 4, 5, SKY[3]), s.rect(31, 6, 4, 1, WHITE), s.disc(8, 15, 2, 1.2, AWN[3]), s.disc(12, 15, 2, 1.2, RED[3]), s.disc(33, 15, 2, 1.2, AWN[3])
    t = layer(s)
    t.rect(28, 2, 4, 5, TILE[2]), t.hl(28, 2, 4, STEEL[5])
    s.lay(t)


@piece("tarot_table", 40, 34, (36, 14, 0))
def tarot_table(s):
    c = VIO[1]
    s.rect(1, 7, 38, 14, VIO[2]), s.hl(1, 7, 38, VIO[3]), s.rect(1, 21, 38, 12, c)
    for i in range(1, 39, 6):
        s.vl(i + 2, 21, 12, shade(c, -0.35)), s.vl(i, 21, 12, shade(c, 0.2))
    s.hl(1, 21, 38, AWN[2]), s.hl(1, 32, 38, AWN[1])
    for x, y in ((9, 13), (15, 13), (21, 13), (15, 8), (27, 11)):
        s.rect(x, y, 4, 6, AWN[4] if x != 15 or y != 13 else WHITE), s.hl(x, y + 5, 4, AWN[1]), s.rect(x + 1, y + 1, 2, 3, SKY[2])
    s.rect(16, 14, 2, 3, RED[2]), s.put(17, 14, AWN[3])              # the tower
    t = layer(s)
    for x, y, h in ((4, 4, 9), (34, 5, 8), (31, 13, 5)):
        t.rect(x, y, 3, h, WHITE), t.vl(x + 2, y, h, PLASTER[2]), t.vl(x + 1, y - 3, 3, AWN[3]), t.put(x + 1, y - 3, ORG[2])
    t.disc(22, 3, 4.4, 4.4, SKY[4]), t.disc(20.6, 1.8, 1.8, 1.8, WHITE), t.rect(19, 7, 7, 2, AWN[2])
    s.lay(t)


def board_table(s, xq) -> None:
    low_table(s, 38, 8, 26, 16, WOOD[3])
    t = layer(s)
    t.rect(8, 1, 22, 15, AWN[2] if not xq else WOOD[4]), t.hl(8, 1, 22, AWN[3]), t.rect(8, 16, 22, 2, AWN[1])
    for i in range(6):
        t.vl(10 + i * 4 - (0 if i < 5 else 1), 2, 13, WOOD[2])
    for j in range(5):
        t.hl(9, 3 + j * 3, 20, WOOD[2])
    if xq:
        t.rect(9, 7, 20, 2, SKY[5])
        for x, y, c in ((10, 2, INKR[1]), (18, 2, INKR[1]), (26, 5, INKR[1]), (14, 5, INKR[1]), (10, 12, RED[2]), (18, 12, RED[2]), (22, 9, RED[2]), (26, 12, RED[2])):
            t.rect(x, y, 3, 3, WOOD[5]), t.put(x + 1, y + 1, c), t.hl(x, y + 3, 3, WOOD[1])
    else:
        for x, y, k in ((10, 3, 0), (14, 3, 1), (14, 6, 0), (18, 6, 1), (18, 9, 0), (22, 6, 1), (22, 9, 0), (26, 9, 1), (18, 12, 1), (22, 12, 0), (10, 9, 1)):
            t.rect(x - 1, y - 1, 3, 2, WHITE if k else INKR[1]), t.put(x, y - 2 if k else y - 1, WHITE if k else INKR[3])
    s.lay(t)
    for x, c in ((3, WHITE), (33, INKR[0])):
        s.disc(x + 0.5, 11, 3, 2.4, WOOD[1]), s.disc(x + 0.5, 10.4, 2, 1.3, c)


many([((("go_board", 38, 27), dict(foot=(34, 13, 0))), (False,)), ((("xiangqi_board", 38, 27), dict(foot=(34, 13, 0))), (True,))], board_table)


@piece("magic_box", 36, 40, (32, 11, 0))
def magic_box(s):
    """A locked trunk, a top hat on it, a cloth rabbit in the hat."""
    box(s, 0, 40, 36, 9, 14, VIO[2], VIO[1])
    for x in (4, 28):
        s.rect(x, 17, 4, 23, AWN[2]), s.vl(x, 17, 23, AWN[3])
    s.rect(15, 28, 6, 7, STEEL[3]), s.rect(17, 30, 2, 3, INKR[0]), s.hl(16, 27, 4, STEEL[5])
    for x, y in ((11, 30), (24, 33), (11, 37), (24, 28)):
        s.put(x, y, AWN[4]), s.put(x - 1, y, AWN[2]), s.put(x + 1, y, AWN[2]), s.put(x, y - 1, AWN[2]), s.put(x, y + 1, AWN[2])
    t = layer(s)
    t.rect(13, 0, 3, 8, WHITE), t.rect(19, -1, 3, 9, WHITE), t.vl(14, 1, 6, RED[4]), t.vl(20, 0, 7, RED[4]), t.disc(17.5, 10, 5, 4, WHITE), t.put(15, 9, INKR[0]), t.put(19, 9, INKR[0]), t.put(17, 11, RED[3])
    t.rect(11, 12, 13, 11, INKR[1]), t.vl(11, 12, 11, INKR[3]), t.rect(11, 18, 13, 3, RED[2]), t.rect(8, 22, 19, 2, INKR[2]), t.hl(8, 22, 19, INKR[4])
    t.line(26, 21, 34, 16, INKR[1]), t.rect(33, 15, 2, 2, WHITE)
    s.lay(t)


@piece("guitar", 26, 34, (22, 7, 0))
def guitar(s):
    """On its stand, the open case behind it."""
    s.poly([(10, 2), (22, 1), (25, 30), (12, 32)], INKR[1]), s.poly([(12, 5), (20, 4), (22, 28), (14, 29)], RED[2])
    t = layer(s)
    t.disc(8, 26, 7, 6.4, ORG[2]), t.disc(8, 18, 5.4, 5, ORG[2]), t.disc(6.6, 24, 4, 4, ORG[3]), t.disc(8, 21.5, 2.3, 2.3, INKR[0]), t.rect(7, -2, 3, 20, WOOD[1]), t.vl(8, 0, 26, STEEL[5])
    t.rect(6, -4, 5, 4, WOOD[2]), t.rect(5, 28, 7, 2, WOOD[1]), t.line(2, 33, 5, 29, INKR[3]), t.line(14, 33, 11, 29, INKR[3])
    s.lay(t)


@piece("speaker_small", 18, 22, (14, 7, 0))
def speaker_small(s):
    box(s, 0, 22, 18, 4, 16, INKR[3], INKR[2])
    s.disc(9, 16, 5, 5, INKR[0]), s.disc(9, 16, 3.6, 3.6, STEEL[1]), s.disc(9, 16, 1.4, 1.4, STEEL[4]), s.disc(9, 9, 2, 2, STEEL[2]), s.put(15, 8, LED), s.put(15, 10, SKY[4])
    s.hl(5, 1, 8, STEEL[3]), s.vl(4, 1, 3, STEEL[3]), s.vl(13, 1, 3, STEEL[3])


@piece("game_tv", 42, 38, (38, 9, 0))
def game_tv_off(s):
    game_tv(s, False)


@piece("game_tv_on", 42, 38, (38, 9, 0))
def game_tv(s, on=True):
    box(s, 2, 38, 38, 7, 10, WOOD[3], WOOD[2]), s.rect(5, 30, 14, 7, INKR[0]), s.rect(23, 30, 14, 7, INKR[0]), s.rect(7, 33, 9, 3, WHITE), s.put(14, 34, SKY[4]), books(s, 24, 37, 12, 5, "games", 0.0)
    t = layer(s)
    screen(t, 3, 0, 36, 24, SKY[2] if on else None, INKR[1]), t.hl(15, 24, 12, INKR[3])
    if not on:
        return s.lay(t)
    t.rect(4, 15, 34, 6, LEAF[3]), t.rect(4, 14, 34, 1, LEAF[4])
    t.rect(9, 9, 6, 6, RED[3]), t.rect(10, 7, 4, 3, SKIN[3]), t.rect(25, 8, 7, 7, VIO[3]), t.rect(27, 6, 3, 3, WHITE), t.hl(6, 3, 11, AWN[3]), t.hl(25, 3, 11, RED[3]), t.disc(20, 9, 2.4, 2.4, AWN[4])
    s.lay(t)


@piece("costume_rack", 48, 46, (44, 8, 1))
def costume_rack(s):
    for x in (1, 45):
        s.rect(x, 2, 2, 42, STEEL[3]), s.vl(x, 2, 42, STEEL[4])
    s.rect(0, 2, 48, 2, STEEL[4]), s.hl(0, 3, 48, STEEL[2]), s.rect(2, 40, 44, 2, STEEL[2])
    for x in (0, 42):
        s.rect(x, 43, 6, 2, INKR[2])
    s.poly([(4, 6), (12, 6), (15, 34), (2, 34)], RED[2]), s.vl(6, 8, 26, RED[3]), s.vl(11, 8, 26, RED[1]), s.hl(3, 30, 12, AWN[3])                       # a king's coat
    s.rect(16, 6, 8, 22, SKY[2]), s.vl(17, 7, 20, SKY[4]), s.vl(20, 8, 20, AWN[3]), s.rect(15, 7, 10, 3, AWN[2])
    s.poly([(27, 6), (33, 6), (38, 35), (24, 35)], WHITE), s.line(30, 10, 28, 34, PLASTER[2]), s.line(32, 10, 35, 34, PLASTER[2]), s.rect(27, 14, 7, 2, VIO[3])       # ghost or bride
    s.rect(38, 6, 7, 24, LEAF[2]), s.vl(39, 7, 22, LEAF[4]), s.rect(38, 17, 7, 2, WOOD[1])
    for x in (8, 20, 30, 41):
        s.vl(x, 3, 3, STEEL[5])
    t = layer(s)
    t.poly([(17, 3), (17, -3), (20, 0), (22, -4), (24, 0), (27, -3), (27, 3)], AWN[2]), t.hl(17, 2, 11, AWN[3]), t.put(22, 0, RED[3])         # crown
    s.lay(t)


@piece("sew_table", 38, 34, (34, 12, 0))
def sew_table(s):
    low_table(s, 38, 11, 34, 12, WOOD[4])
    t = layer(s)
    t.rect(7, 13, 21, 4, WHITE), t.rect(22, 4, 6, 10, WHITE), t.rect(8, 4, 16, 5, WHITE), t.hl(8, 4, 20, STEEL[5]), t.vl(27, 5, 11, PLASTER[1]), t.rect(8, 9, 3, 3, STEEL[3]), t.vl(9, 11, 3, STEEL[1]), t.disc(29.5, 8, 2, 2.6, STEEL[2]), t.rect(14, 1, 3, 3, RED[3])
    t.hl(10, 6, 9, SKY[3])
    s.lay(t)
    u = layer(s)
    u.poly([(1, 16), (15, 16), (14, 30), (4, 31), (0, 24)], VIO[2]), u.line(4, 17, 5, 30, VIO[3]), u.line(10, 17, 9, 30, VIO[1]), u.hl(3, 27, 11, AWN[2])
    s.lay(u)


@piece("cheer_board", 58, 46, (54, 8, 1))
def cheer_board(s):
    s.line(8, 6, 3, 44, WOOD[1]), s.line(49, 6, 54, 44, WOOD[1]), s.rect(1, 43, 5, 2, WOOD[0]), s.rect(52, 43, 5, 2, WOOD[0])
    s.rect(0, 2, 58, 34, CARD), s.frame(0, 2, 58, 34, WOOD[2]), s.rect(2, 4, 54, 30, AWN[4])
    for i in range(11):                                    # rays, the right third still to be painted
        if i < 7:
            s.poly([(29, 34), (2 + i * 6, 4), (5 + i * 6, 4)], AWN[3])
    s.rect(41, 5, 14, 28, CREAM), s.vl(41, 5, 28, AWN[3])
    _big(s, "加", 5, 7, RED[2]), _big(s, "油", 30, 7, SKY[2])
    t = layer(s)
    for x, c in ((14, RED[2]), (22, SKY[3]), (30, AWN[2])):
        t.rect(x, 38, 6, 7, STEEL[4]), t.rect(x, 38, 6, 2, c), t.put(x + 1, 41, c), t.put(x + 4, 40, c)
    t.line(37, 44, 46, 41, WOOD[4]), t.rect(45, 40, 4, 2, RED[2])
    s.lay(t)


def _big(s, ch, x, y, c) -> None:
    """24 px letters with a pale rim."""
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        text(s, ch, x + dx, y + dy, WHITE, 24)
    text(s, ch, x, y, c, 24)


@piece("pompoms", 32, 18, (26, 8, 0))
def pompoms(s):
    for cx, cy, a, b in ((8, 10, RED[3], WHITE), (23, 9, AWN[3], WHITE), (16, 13, SKY[4], WHITE)):
        t = layer(s)
        r = rng(f"pom{cx}")
        t.disc(cx, cy, 6, 5, a)
        for _ in range(34):
            x, y = int(r.normal(cx, 3.6)), int(r.normal(cy, 2.6))
            if abs(x - cx) < 8 and 0 <= y < 18:
                t.line(cx, cy, x, y, [a, b, shade(a, 0.3), shade(a, -0.25)][int(r.integers(0, 4))])
        s.lay(t)


@piece("sash_box", 28, 24, (26, 9, 0))
def sash_box(s):
    """Ribbons, paper flowers, a hot glue gun: everything the cheerleaders need."""
    box(s, 0, 24, 28, 8, 10, INKR[1], RED[3]), s.rect(8, 16, 12, 5, WHITE), s.hl(10, 18, 8, RED[2])
    t = layer(s)
    for x, y, c in ((4, 6, RED[4]), (10, 4, AWN[3]), (16, 6, SKY[4]), (22, 5, VIO[3])):
        t.disc(x + 1, y + 2, 3.6, 3.4, c), t.put(x + 1, y + 2, WHITE)
    t.line(25, 9, 27, 19, AWN[2]), t.line(2, 9, -1, 20, SKY[4])
    s.lay(t)


@piece("tuba", 30, 36, (24, 9, 0))
def tuba(s):
    b, l, d = AWN[2], AWN[4], AWN[1]
    s.disc(13, 24, 11, 10, d), s.disc(12, 23, 10, 9, b), s.disc(13, 24, 6, 5.4, INKR[1]), s.disc(12, 23, 8, 7.4, AWN[3]), s.disc(12.6, 23.6, 6, 5.4, WOOD[1])
    s.rect(10, 15, 5, 17, b), s.vl(11, 15, 16, l), s.vl(14, 15, 17, d)
    s.poly([(18, 8), (25, 8), (22, 28), (17, 28)], b), s.vl(19, 9, 18, l), s.disc(21.5, 6, 8.4, 5, d), s.disc(21.5, 5, 8.4, 4.6, l), s.disc(21.5, 5.4, 6, 3, WOOD[1])
    for x in (8, 11, 14):
        s.rect(x, 12, 2, 5, STEEL[5]), s.put(x, 11, WHITE)
    s.rect(3, 34, 21, 2, INKR[2])


@piece("drum_case", 32, 32, (28, 11, 0))
def drum_case(s):
    s.disc(16, 24, 15, 7.4, INKR[1]), s.rect(1, 10, 30, 14, RED[2]), s.vl(1, 10, 15, RED[4])
    for i in range(5):
        s.line(3 + i * 6, 11, 6 + i * 6, 25, WHITE), s.line(9 + i * 6, 11, 6 + i * 6, 25, WHITE)
    s.disc(16, 24.4, 15, 6.6, RED[1]), s.rect(1, 10, 30, 13, RED[2])
    for i in range(5):
        s.line(2 + i * 6, 11, 5 + i * 6, 24, WHITE), s.line(8 + i * 6, 11, 5 + i * 6, 24, WHITE)
    s.disc(16, 9, 15, 6.6, STEEL[4]), s.disc(16, 8.4, 13.4, 5.4, WHITE), s.disc(13, 7, 6, 2.4, shade(WHITE, 0.4))
    t = layer(s)
    t.line(8, 11, 24, 3, WOOD[4]), t.line(9, 4, 25, 10, WOOD[4]), t.rect(7, 11, 2, 2, WOOD[5]), t.rect(24, 10, 2, 2, WOOD[5])
    s.lay(t)


@piece("horn_wall", 48, 24, None, "wall", 8)
def horn_wall(s):
    """Uniform caps and two trumpets on pegs."""
    s.rect(0, 3, 48, 3, WOOD[3]), s.hl(0, 3, 48, WOOD[5])
    for x in (3, 35):
        s.disc(x + 5, 11, 5, 5, WHITE), s.rect(x, 12, 11, 3, RED[2]), s.hl(x - 1, 15, 13, INKR[1]), s.vl(x + 5, 2, 6, RED[3]), s.put(x + 5, 13, AWN[3])
    for x in (18, 27):
        s.vl(x + 2, 6, 12, AWN[2]), s.vl(x + 3, 6, 12, AWN[4]), s.poly([(x - 1, 22), (x + 6, 22), (x + 3, 16)], AWN[3]), s.rect(x + 4, 9, 2, 5, AWN[2])


@piece("plant_shelf", 48, 46, (46, 9, 1))
def plant_shelf(s):
    for x in (0, 46):
        s.rect(x, 4, 2, 42, WOOD[2]), s.vl(x, 4, 42, WOOD[4])
    for y in (15, 29, 43):
        s.rect(0, y, 48, 3, WOOD[3]), s.hl(0, y, 48, WOOD[5]), s.hl(0, y + 2, 48, WOOD[1])
    pots = [(3, 15, 0), (15, 15, 1), (27, 15, 2), (38, 15, 3), (4, 29, 2), (16, 29, 4), (29, 29, 0), (39, 29, 1), (3, 43, 4), (14, 43, 3), (26, 43, 2), (37, 43, 0)]
    for x, y, k in pots:
        t = layer(s)
        c = [ORG[1], CREAM, SKY[3], TILE[2], WOOD[4]][(x + k) % 5]
        t.rect(x, y - 5, 7, 5, c), t.hl(x - 1, y - 5, 9, shade(c, 0.35)), t.vl(x + 6, y - 4, 4, shade(c, -0.3))
        g = LEAF[3 + k % 2]
        if k == 0:
            t.disc(x + 3.5, y - 8, 4, 3.6, g), t.put(x + 2, y - 10, LEAF[5]), t.put(x + 5, y - 8, LEAF[2])
        elif k == 1:
            t.rect(x + 2, y - 12, 3, 7, LEAF[2]), t.vl(x + 2, y - 12, 7, LEAF[4]), t.put(x + 3, y - 13, RED[4])                         # cactus
        elif k == 2:
            for d in (-3, 0, 3):
                t.line(x + 3, y - 6, x + 3 + d, y - 12, g), t.line(x + 4, y - 6, x + 4 + d, y - 11, LEAF[2])
        elif k == 3:
            t.disc(x + 3.5, y - 8, 3.6, 3, LEAF[2]), t.put(x + 2, y - 9, RED[3]), t.put(x + 5, y - 10, RED[3]), t.put(x + 3, y - 7, AWN[3])
        else:
            t.disc(x + 3.5, y - 7, 4, 2.4, g), t.vl(x - 1, y - 7, 7, LEAF[3]), t.vl(x + 8, y - 6, 8, LEAF[4])                         # hangs down
        s.lay(t)


@piece("cat_bed", 28, 18, (22, 8, 0))
def cat_bed(s):
    s.disc(14, 11, 14, 7, RED[1]), s.disc(14, 10, 13, 6.2, RED[2]), s.disc(14, 10, 10, 4.4, CREAM)
    t = layer(s)
    o, l, d = ORG[2], ORG[3], ORG[1]
    t.disc(15, 8, 8, 4.6, o), t.disc(14, 6.6, 6, 3, l), t.disc(7.5, 8, 3.8, 3.4, o), t.put(4, 4, o), t.put(5, 4, o), t.put(4, 5, o), t.put(9, 4, o), t.put(10, 4, o), t.put(10, 5, o)
    for x in (13, 16, 19):
        t.line(x, 4, x + 1, 7, d)
    t.hl(6, 8, 2, INKR[0]), t.hl(9, 8, 1, INKR[0]), t.put(7, 9, RED[4]), t.line(22, 10, 12, 12, o), t.hl(11, 12, 3, WHITE)
    s.lay(t)


@piece("cat_bowl", 18, 8)
def cat_bowl(s):
    for x, c in ((0, ORG[1]), (9, SKY[4])):
        s.disc(x + 4, 5, 4.4, 3, SKY[3] if x else RED[3]), s.disc(x + 4, 3.6, 3.2, 1.6, c)


@piece("aquarium", 38, 38, (34, 9, 0))
def aquarium(s):
    box(s, 0, 38, 38, 8, 12, WOOD[3], WOOD[2]), s.rect(2, 28, 16, 9, shade(WOOD[2], -0.15)), s.rect(20, 28, 16, 9, shade(WOOD[2], -0.15)), s.put(16, 32, AWN[3]), s.put(21, 32, AWN[3])
    t = layer(s)
    t.rect(2, 2, 34, 21, SKY[3]), t.rect(2, 2, 34, 3, INKR[2]), t.hl(3, 5, 32, GLOW), t.rect(3, 6, 32, 7, SKY[4]), t.rect(3, 19, 32, 3, AWN[2]), t.vl(8, 11, 9, LEAF[3]), t.vl(10, 13, 7, LEAF[4]), t.vl(29, 10, 10, LEAF[3]), t.rect(20, 16, 6, 4, STEEL[2])
    for x, y, c in ((14, 10, ORG[2]), (22, 8, RED[3]), (18, 14, AWN[3]), (26, 13, ORG[3])):
        t.rect(x, y, 4, 2, c), t.put(x - 1, y - 1, c), t.put(x - 1, y + 2, c), t.put(x + 3, y, INKR[0])
    t.vl(3, 6, 15, SKY[5])
    s.lay(t)


@piece("cup_noodle", 18, 12)
def cup_noodle(s):
    for x, c, op in ((0, RED[2], True), (9, AWN[2], False)):
        s.poly([(x, 4), (x + 8, 4), (x + 7, 12), (x + 1, 12)], WHITE), s.rect(x + 1, 6, 6, 3, c), s.hl(x, 3, 8, CREAM), s.vl(x + 6, 5, 6, PLASTER[2])
        if op:
            s.disc(x + 4, 3.4, 3.4, 1.4, AWN[3]), s.line(x + 5, 3, x + 9, -2, WOOD[4]), s.poly([(x, 3), (x - 3, 0), (x + 2, 1)], STEEL[5])


@piece("noodle_shelf", 34, 44, (32, 9, 1))
def noodle_shelf(s):
    s.rect(0, 0, 34, 44, STEEL[3]), s.hl(0, 0, 34, STEEL[5])
    for j, y in enumerate((10, 20, 30, 40)):
        pit(s, 2, y - 8, 30, 8, INKR[1]), s.hl(1, y, 32, STEEL[5])
        for i in range(5):
            c = [RED[2], AWN[2], LEAF[3], SKY[3], ORG[2], VIO[2]][(i + j * 2) % 6]
            if (i + j * 3) % 7 != 5:
                s.rect(3 + i * 6, y - 6, 5, 6, WHITE if j % 2 == 0 else c), s.rect(3 + i * 6, y - 4, 5, 2, c if j % 2 == 0 else WHITE), s.vl(3 + i * 6, y - 6, 6, shade(c, 0.4))


@piece("protein_tub", 24, 20, (18, 7, 0))
def protein_tub(s):
    for x, y, c in ((0, 20, INKR[2]), (13, 20, RED[2])):
        s.rect(x, y - 13, 11, 13, c), s.vl(x + 1, y - 12, 11, shade(c, 0.3)), s.rect(x, y - 16, 11, 3, STEEL[4]), s.hl(x, y - 16, 11, WHITE), s.rect(x + 1, y - 10, 9, 6, AWN[3]), s.line(x + 3, y - 6, x + 5, y - 9, INKR[1]), s.line(x + 5, y - 9, x + 7, y - 6, INKR[1])
    t = layer(s)
    t.rect(9, 10, 5, 9, SKY[4]), t.hl(9, 10, 5, SKY[2]), t.rect(10, 14, 3, 4, WHITE)
    s.lay(t)


@piece("dumbbells", 32, 20, (28, 8, 0))
def dumbbells(s):
    for x, y, k in ((0, 8, 0), (15, 13, 1), (2, 16, 0)):
        t = layer(s)
        c = [STEEL[1], RED[2]][k]
        t.rect(x + 4, y, 7, 2, STEEL[4]), t.hl(x + 4, y + 1, 7, STEEL[2])
        for q in (0, 10):
            t.rect(x + q, y - 3, 4, 7, c), t.vl(x + q, y - 3, 7, shade(c, 0.35)), t.vl(x + q + 3, y - 2, 6, shade(c, -0.35))
        s.lay(t)
    t = layer(s)
    t.disc(24, 5, 6, 5.4, INKR[2]), t.disc(23, 4, 3, 2.4, INKR[4]), t.hl(20, -2, 8, STEEL[3]), t.vl(20, -2, 4, STEEL[3]), t.vl(27, -2, 4, STEEL[3])          # kettle bell
    s.lay(t)


@piece("yoga_mat", 40, 14, None, "flat")
def yoga_mat(s):
    cloth(s, 0, 0, 40, 14, SKY[3]), s.rect(37, 0, 3, 14, SKY[2]), s.vl(36, 0, 14, SKY[4]), s.rect(4, 3, 7, 7, WHITE), s.hl(4, 8, 7, STEEL[4])


@piece("mirror_tall", 20, 46, (16, 6, 0))
def mirror_tall(s):
    s.line(2, 45, 5, 4, WOOD[1]), s.line(17, 45, 14, 4, WOOD[1])
    s.rect(2, 0, 16, 42, WOOD[3]), s.vl(2, 0, 42, WOOD[5]), s.hl(2, 0, 16, WOOD[5]), s.rect(4, 2, 12, 37, SKY[4]), s.rect(4, 26, 12, 13, SKY[3])
    for j in range(11):
        s.put(14 - j, 5 + j, WHITE), s.put(15 - j, 6 + j, SKY[5]), s.put(15 - j, 12 + j, SKY[5])
    s.rect(1, 42, 18, 2, WOOD[2])


@piece("mirror_wall", 64, 30, None, "wall", 1)
def mirror_wall(s):
    """Practice mirror of the dancers, joins left and right."""
    s.rect(0, 0, 64, 30, STEEL[2])
    for i in range(2):
        x = 1 + i * 32
        s.rect(x, 1, 30, 27, SKY[4]), s.rect(x, 18, 30, 10, lerp_c(WOOD[3], SKY[3], 0.45)), s.hl(x, 18, 30, SKY[5])
        for j in range(13):
            for k in (0, 1, 2, 7, 8):
                s.put(x + 14 - j + k, 3 + j, WHITE if k < 3 else SKY[5])
    s.rect(0, 14, 64, 2, WOOD[4]), s.hl(0, 15, 64, WOOD[1])


@piece("phone_tripod", 16, 36, (10, 6, 0))
def phone_tripod(s):
    s.line(8, 16, 1, 35, INKR[3]), s.line(8, 16, 14, 35, INKR[3]), s.line(8, 16, 8, 33, INKR[4]), s.rect(7, 8, 2, 10, STEEL[2])
    s.rect(1, 0, 14, 9, INKR[1]), s.rect(3, 1, 10, 7, SKY[4]), s.rect(7, 3, 2, 5, SKIN[2]), s.put(13, 2, RED[3])


@piece("desk_fan", 18, 28, (12, 7, 0))
def desk_fan(s):
    s.rect(3, 25, 12, 3, STEEL[3]), s.hl(3, 25, 12, STEEL[5]), s.rect(8, 16, 2, 10, STEEL[2]), s.put(12, 26, RED[3])
    s.disc(9, 9, 9, 9, STEEL[2]), s.disc(9, 9, 8, 8, SKY[1])
    for a, b in ((4, 5), (13, 6), (9, 14)):
        s.disc(a, b, 3.6, 3, SKY[4])
    ring(s, 9, 9, 6, STEEL[4]), s.disc(9, 9, 1.8, 1.8, RED[3])


@piece("eye_mask", 14, 8)
def eye_mask(s):
    s.disc(3.6, 4, 3.6, 3.4, VIO[2]), s.disc(10.4, 4, 3.6, 3.4, VIO[2]), s.rect(3, 2, 8, 3, VIO[2]), s.hl(2, 2, 10, VIO[3]), s.hl(2, 5, 3, WHITE), s.hl(9, 5, 3, WHITE)


@piece("earplugs", 14, 8)
def earplugs(s):
    s.rect(0, 1, 8, 6, SKY[4]), s.hl(0, 1, 8, SKY[5]), s.rect(9, 1, 4, 3, ORG[3]), s.rect(8, 5, 5, 3, ORG[3]), s.put(9, 1, AWN[4]), s.put(8, 5, AWN[4])


@piece("kettle", 16, 18, None)
def kettle(s):
    s.poly([(2, 7), (13, 7), (14, 17), (1, 17)], STEEL[4]), s.vl(4, 8, 8, WHITE), s.vl(12, 8, 9, STEEL[2]), s.rect(1, 16, 14, 2, INKR[2]), s.hl(3, 6, 9, INKR[2]), s.put(7, 5, INKR[2]), s.line(13, 9, 15, 6, STEEL[4]), s.line(1, 8, 1, 14, INKR[2]), s.hl(1, 7, 2, INKR[2]), s.put(12, 15, RED[3])


@piece("tea_counter", 64, 40, (62, 11, 0))
def tea_counter(s):
    """Sink, microwave oven, kettle, forgotten cups. Under it six cupboards, two without a handle."""
    box(s, 0, 40, 64, 11, 14, STEEL[4], TILE[3])
    for i in range(4):
        plate(s, 1 + i * 16, 28, 15, 11, TILE[3]), s.hl(6 + i * 16, 30, 5, STEEL[5])
    pit(s, 4, 17, 17, 7, STEEL[2])
    t = layer(s)
    t.vl(12, 8, 8, STEEL[4]), t.hl(12, 8, 5, STEEL[5]), t.put(16, 9, STEEL[4]), box(t, 26, 22, 20, 3, 11, STEEL[3], WHITE), t.rect(28, 12, 12, 8, INKR[1]), t.rect(29, 14, 10, 5, AWN[2]), t.rect(42, 12, 2, 2, LED), t.rect(42, 15, 2, 4, STEEL[3])
    t.poly([(50, 13), (57, 13), (58, 22), (49, 22)], STEEL[4]), t.vl(51, 14, 7, WHITE), t.hl(50, 12, 7, INKR[2]), t.line(58, 14, 60, 11, STEEL[4])
    mug(t, 60, 24, RED[3]), mug(t, 22, 23, SKY[3])
    s.lay(t)


@piece("fruit_bowl", 18, 12)
def fruit_bowl(s):
    s.disc(5, 5, 3.4, 3.2, RED[3]), s.disc(10, 4, 3.6, 3.4, ORG[2]), s.disc(14, 6, 3, 2.8, LEAF[4]), s.poly([(0, 6), (18, 6), (14, 12), (4, 12)], SKY[5]), s.hl(1, 7, 16, SKY[3])


# --------------------------------------------------------------------------
# On walls and across rooms
# --------------------------------------------------------------------------
@piece("string_lights", 80, 14, None, "wall", 18)
def string_lights(s):
    for i in range(80):
        y = int(round(5 * (1 - abs((i % 40) - 20) / 20.0) ** 0.7))
        s.put(i, y, INKR[2])
        if i % 8 == 4:
            c = [AWN[3], RED[4], AWN[4], SKY[5]][(i // 8) % 4]
            s.rect(i, y + 1, 2, 3, c), s.put(i, y + 1, WHITE)


def photo(s, x, y, c, k) -> None:
    s.rect(x, y, 9, 10, WHITE), s.rect(x + 1, y + 1, 7, 6, c), s.hl(x + 1, y + 5, 7, shade(c, -0.3)), s.rect(x + 2 + k, y + 3, 2, 3, SKIN[3]), s.put(x + 2 + k, y + 2, INKR[1])
    if k:
        s.rect(x + 1, y + 3, 2, 3, SKIN[2])


@piece("photo_wall", 48, 26, None, "wall", 3)
def photo_wall(s):
    for i, (x, y) in enumerate(((0, 2), (11, 0), (22, 3), (33, 1), (3, 14), (14, 13), (25, 15), (37, 13))):
        t = layer(s)
        photo(t, x, y, [SKY[4], LEAF[4], ORG[3], VIO[3], RED[4]][i % 5], i % 3), t.put(x + 4, y, RED[2])
        s.lay(t)
    s.line(9, 4, 12, 3, RED[2]), s.line(20, 4, 23, 6, RED[2])


def poster_big(s, kind) -> None:
    """22 x 28, no real names on any of them."""
    bg = {"band": INKR[1], "sea": SKY[4], "body": AWN[3], "stars": SKY[1], "race": RED[2]}[kind]
    s.rect(0, 0, 22, 28, bg), s.vl(21, 0, 28, shade(bg, -0.3)), s.hl(0, 27, 22, shade(bg, -0.35))
    if kind == "band":
        s.disc(11, 11, 7, 7, VIO[2]), s.rect(8, 8, 6, 12, INKR[0]), s.rect(9, 5, 4, 4, SKIN[2]), s.line(4, 16, 17, 9, ORG[2]), s.rect(3, 22, 16, 3, RED[3])
    elif kind == "sea":
        s.disc(15, 7, 3.4, 3.4, AWN[4]), s.rect(0, 13, 22, 8, SKY[3]), s.poly([(3, 16), (11, 16), (9, 19), (5, 19)], WHITE), s.poly([(7, 5), (7, 15), (12, 15)], WHITE), s.rect(0, 21, 21, 6, AWN[4]), s.hl(4, 23, 12, SKY[2])
    elif kind == "body":
        s.rect(9, 3, 4, 4, SKIN[2]), s.rect(6, 8, 10, 8, SKIN[2]), s.rect(3, 7, 3, 7, SKIN[2]), s.rect(16, 7, 3, 7, SKIN[2]), s.rect(7, 16, 8, 5, RED[2]), s.hl(3, 23, 15, INKR[1]), s.hl(6, 25, 9, INKR[1])
    elif kind == "stars":
        r = rng("stars")
        for _ in range(26):
            s.put(int(r.integers(1, 20)), int(r.integers(1, 20)), [WHITE, AWN[3], SKY[4]][int(r.integers(0, 3))])
        s.disc(9, 11, 5, 5, VIO[3]), s.line(2, 13, 16, 9, AWN[3]), s.hl(3, 23, 14, WHITE)
    else:
        s.poly([(2, 17), (6, 12), (15, 12), (19, 17)], WHITE), s.rect(1, 17, 19, 4, WHITE), s.rect(3, 20, 4, 4, INKR[0]), s.rect(14, 20, 4, 4, INKR[0]), s.hl(3, 4, 14, AWN[3]), s.hl(3, 6, 9, AWN[3]), s.rect(7, 13, 7, 3, SKY[3])
    s.put(1, 1, WHITE), s.put(20, 1, WHITE)


many([((("poster_" + k, 22, 28), dict(kind="wall", up=2)), (k,)) for k in ("band", "sea", "body", "stars", "race")], poster_big)


@piece("mailboxes", 64, 44, (62, 8, 1))
def mailboxes(s):
    s.rect(0, 0, 64, 44, WOOD[2]), s.hl(0, 0, 64, WOOD[4]), s.rect(0, 41, 64, 3, WOOD[1])
    r = rng("mail")
    for j in range(5):
        for i in range(8):
            x, y = 1 + i * 8 - (i // 7), 2 + j * 8
            plate(s, x, y, 7, 7, lerp_c(TILE[2], STEEL[2], 0.3)), s.hl(x + 1, y + 2, 5, INKR[0]), s.put(x + 5, y + 5, AWN[3])
            if r.random() < 0.34:
                s.rect(x + 1, y, 5, 3, [WHITE, AWN[4], RED[4]][int(r.integers(0, 3))]), s.hl(x + 1, y + 2, 5, STEEL[3])
    s.rect(33, 26, 7, 7, INKR[0])                          # one hangs open, stuffed full
    s.rect(33, 27, 7, 6, WHITE), s.hl(33, 29, 7, STEEL[3]), s.hl(33, 31, 7, RED[3])


@piece("porter_desk", 64, 40, (62, 13, 0))
def porter_desk(s):
    box(s, 0, 40, 64, 12, 15, WOOD[4], WOOD[2])
    for i in range(4):
        plate(s, 2 + i * 15, 27, 15, 11, WOOD[2])
    t = layer(s)
    t.rect(5, 15, 20, 9, RED[1]), t.rect(6, 14, 9, 9, WHITE), t.rect(15, 14, 9, 9, WHITE), t.vl(15, 14, 9, STEEL[3])       # the register, seven lines are empty
    for j in range(4):
        t.hl(7, 16 + j * 2, 7, SKY[3])
        if j < 2:
            t.hl(17, 16 + j * 2, 6, SKY[3])
    t.line(24, 21, 28, 16, INKR[1])
    t.rect(37, 12, 13, 9, INKR[1]), t.hl(37, 12, 13, INKR[3]), t.disc(43.5, 17, 3.4, 3.2, STEEL[4]), t.disc(43.5, 17, 1.4, 1.4, INKR[1]), t.rect(35, 8, 17, 3, INKR[1]), t.rect(35, 10, 4, 3, INKR[1]), t.rect(48, 10, 4, 3, INKR[1]), t.hl(36, 8, 15, INKR[4])  # telephone with a dial
    t.vl(58, 10, 12, INKR[3]), t.poly([(53, 5), (62, 5), (63, 11), (52, 11)], TILE[2]), t.hl(53, 11, 10, GLOW), t.rect(30, 19, 4, 4, AWN[2])
    s.lay(t)


@piece("key_wall", 36, 24, None, "wall", 6)
def key_wall(s):
    s.rect(0, 0, 36, 24, WOOD[3]), s.frame(0, 0, 36, 24, WOOD[1]), s.hl(0, 0, 36, WOOD[5])
    for j in range(3):
        for i in range(7):
            x, y = 3 + i * 5, 3 + j * 7
            s.put(x, y, STEEL[4])
            if (i * 3 + j * 5) % 7 not in (2, 5):
                s.rect(x, y + 1, 2, 3, AWN[3]), s.put(x, y + 4, AWN[2])


def notice_board(s) -> None:
    s.rect(0, 0, 52, 26, WOOD[2]), s.hl(0, 0, 52, WOOD[4]), s.rect(2, 2, 48, 22, WOOD[4])
    board(s, 4, 3, "公告", RED[2], WHITE)
    sheet(s, 5, 18, 10, 5, WHITE, INKR[2], "n1"), sheet(s, 18, 18, 9, 5, AWN[4], INKR[2], "n2"), sheet(s, 36, 4, 11, 13, WHITE, SKY[2], "n3"), s.rect(38, 5, 7, 4, RED[3]), sheet(s, 30, 18, 14, 5, RED[4], RED[1], "n4")


piece("notice_board", 52, 26, None, "wall", 4)(notice_board)


def sign_small(s, words, bg, fg) -> None:
    board(s, 0, 0, words, bg, fg)


for _n, _w, _b, _f in (("sign_quiet", "安靜", SKY[2], WHITE), ("sign_nofire", "禁明火", RED[2], WHITE), ("sign_noblow", "不准吹", AWN[3], INKR[1]), ("sign_lights", "熄燈", INKR[1], AWN[3]),
                       ("sign_rules", "十守則", WHITE, RED[2]), ("sign_full", "已滿", RED[2], WHITE), ("sign_men", "男浴室", SKY[2], WHITE), ("sign_women", "女浴室", RED[2], WHITE), ("sign_fair", "校慶", RED[2], AWN[4])):
    piece(_n, 6 + 12 * len(_w), 14, None, "wall", 10)(lambda s, w=_w, b=_b, f=_f: sign_small(s, w, b, f))


def partition(s, c, how) -> None:
    """Curtain on a frame, 40 x 42: divides a room and hides who stands behind it."""
    folds(s, 3, 4, 34, 33, c)
    if how == "flower":
        for x in range(6, 34, 8):
            for y in range(9, 34, 8):
                q = x + (y // 8 % 2) * 4
                if q < 35:
                    s.put(q, y, WHITE), s.put(q - 1, y, shade(c, 0.5)), s.put(q + 1, y, shade(c, 0.5)), s.put(q, y - 1, shade(c, 0.5)), s.put(q, y + 1, shade(c, 0.5))
    elif how == "band":
        s.rect(3, 26, 34, 5, shade(c, 0.45))
    s.rect(0, 2, 40, 2, STEEL[4]), s.hl(0, 3, 40, STEEL[2])
    for x in (0, 38):
        s.rect(x, 0, 2, 41, STEEL[3]), s.vl(x, 0, 41, STEEL[5]), s.rect(x - 1, 40, 4, 2, INKR[2])


many([((("partition_a", 40, 42), dict(foot=(38, 4, 1))), (SKY[3], "band")), ((("partition_b", 40, 42), dict(foot=(38, 4, 1))), (RED[4], "flower")),
      ((("partition_c", 40, 42), dict(foot=(38, 4, 1))), (TILE[2], "band"))], partition)


# --------------------------------------------------------------------------
# Water and laundry
# --------------------------------------------------------------------------
def washer(s, c, state) -> None:
    box(s, 0, 36, 24, 9, 25, shade(c, 0.3), c)
    s.rect(1, 11, 22, 6, shade(c, -0.12)), s.rect(3, 12, 7, 3, INKR[2]), s.put(4, 13, LED if state != "off" else INKR[4]), s.put(6, 13, LED if state == "run" else INKR[4]), s.disc(18, 14, 2.4, 2.4, STEEL[4]), s.put(18, 13, INKR[1])
    s.disc(12, 26, 8.4, 8.4, STEEL[3]), s.disc(12, 26, 6.6, 6.6, INKR[0])
    if state == "run":
        s.disc(12, 26, 6, 6, SKY[2]), s.poly([(7, 27), (12, 21), (17, 25), (14, 31), (9, 31)], WOOD[2]), s.line(8, 28, 15, 24, WOOD[4]), s.rect(12, 26, 3, 2, RED[1]), s.put(9, 23, WHITE), s.put(16, 29, WHITE)
    elif state == "left":                                  # the jacket nobody has fetched, once the drum stands still
        s.disc(12, 28, 5.4, 4, WOOD[2]), s.line(8, 28, 15, 26, WOOD[4]), s.rect(13, 28, 3, 2, RED[1])
    elif state == "full":
        s.disc(12, 27, 5.6, 4.6, CREAM), s.disc(9, 27, 3, 2.6, RED[3]), s.disc(15, 28, 3, 2.4, SKY[3])
    s.line(8, 23, 11, 20, SKY[4]), s.line(9, 24, 12, 21, SKY[4])
    if state == "open":
        t = layer(s)
        t.disc(21, 27, 4, 7, STEEL[4]), t.disc(21, 27, 2.4, 5, SKY[3])
        s.lay(t)


many([((("washer_left", 26, 36), dict(foot=(24, 11, 0))), (WHITE, "left")), ((("washer_left_on", 26, 36), dict(foot=(24, 11, 0))), (WHITE, "run")), ((("washer", 26, 36), dict(foot=(24, 11, 0))), (WHITE, "off")), ((("washer_ajar", 26, 36), dict(foot=(24, 11, 0))), (CREAM, "open")),
      ((("dryer", 26, 36), dict(foot=(24, 11, 0))), (STEEL[3], "full"))], washer)


@piece("soap_shelf", 48, 20, None, "wall", 12)
def soap_shelf(s):
    s.rect(0, 15, 48, 3, WOOD[3]), s.hl(0, 15, 48, WOOD[5])
    for i, (c, w, h) in enumerate(((SKY[3], 6, 9), (ORG[2], 5, 11), (WHITE, 8, 7), (TILE[3], 5, 10), (RED[3], 6, 8), (VIO[3], 5, 11))):
        x = 2 + i * 8
        s.rect(x, 15 - h, w, h, c), s.vl(x, 15 - h, h, shade(c, 0.35)), s.rect(x + 1, 13 - h, 2, 2, WHITE), s.rect(x + 1, 11, w - 2, 2, WHITE if c != WHITE else SKY[3])


def drying_rack(s, items) -> None:
    for x in (1, 41):
        s.line(x, 6, x - 1 if x == 1 else x + 2, 39, STEEL[3]), s.line(x + 1, 6, x + 1 if x == 1 else x, 39, STEEL[2])
    s.rect(0, 5, 44, 2, STEEL[4]), s.hl(0, 6, 44, STEEL[2])
    for x, k, c in items:
        t = layer(s)
        (trousers if k == "t" else shirt)(t, x, 7, c, *(() if k == "t" else (10, 17)))
        if k == "t":
            t.rect(x, 7, 7, 5, c)
        s.lay(t)


many([((("drying_rack", 44, 40), dict(foot=(42, 6, 0))), (((2, "s", WHITE), (13, "t", DENIM[2]), (21, "s", RED[3]), (33, "s", TILE[3])),)),
      ((("drying_rack_b", 44, 40), dict(foot=(42, 6, 0))), (((3, "s", AWN[3]), (14, "s", SKY[4]), (26, "t", INKR[3]), (34, "t", LEAF[2])),))], drying_rack)


@piece("sheets_line", 64, 44, (60, 4, 1))
def sheets_line(s):
    """Two bed sheets on a line: whoever stands behind them is gone."""
    for x in (0, 62):
        s.rect(x, 0, 2, 44, STEEL[3]), s.vl(x, 0, 44, STEEL[5])
    s.hl(1, 3, 62, WHITE)
    for x, w, c, how in ((4, 27, WHITE, "stripe"), (34, 26, RED[4], "flower")):
        cloth(s, x, 4, w, 30, c, how, SKY[4] if c == WHITE else WHITE), s.vl(x + 8, 6, 28, shade(c, -0.14)), s.vl(x + 18, 5, 28, shade(c, -0.14))
        for q in (2, w - 4):
            s.rect(x + q, 2, 2, 4, WOOD[4])


def shower_cub(s, c, state) -> None:
    """32 x 46: tiled cubicle, curtain down to the calves. busy = feet and steam; swap for shower_cub when they are gone."""
    box(s, 0, 46, 32, 8, 38, TILE[4], WHITE)
    for x in range(0, 32, 5):
        s.vl(x, 8, 38, TILE[4])
    for y in range(10, 46, 5):
        s.hl(0, y, 32, TILE[4])
    s.rect(3, 9, 26, 36, INKR[1]), s.rect(4, 10, 24, 33, TILE[2]), s.rect(3, 41, 26, 4, TILE[3]), s.hl(3, 44, 26, STEEL[4])
    if state == "open":
        s.vl(15, 11, 6, STEEL[4]), s.rect(12, 16, 7, 2, STEEL[5])
        for x in (13, 15, 17):
            for y in range(19, 24, 2):
                s.put(x, y, SKY[5])
        s.rect(5, 29, 5, 2, WHITE), s.rect(6, 25, 2, 4, ORG[2]), folds(s, 21, 11, 8, 27, c)
    else:
        folds(s, 4, 11, 25, 27, c)
        if state == "busy":
            s.rect(9, 39, 3, 4, SKIN[2]), s.rect(16, 39, 3, 4, SKIN[2]), s.hl(8, 43, 5, SKIN[1]), s.hl(16, 43, 5, SKIN[1])
        s.rect(4, 32, 25, 2, shade(c, 0.35))
    s.rect(2, 9, 28, 2, STEEL[5]), s.hl(2, 10, 28, STEEL[2])
    if state == "busy":
        t = layer(s)
        for x, y, r in ((9, 0, 5), (17, -2, 5), (24, 1, 4)):
            t.disc(x, y, r, r * 0.6, WHITE), t.disc(x + 1, y + 1, r * 0.7, r * 0.35, SKY[5])
        _over(s, t)


many([((("shower_cub", 32, 50), dict(foot=(30, 12, 1))), (SKY[3], "shut")), ((("shower_cub_b", 32, 50), dict(foot=(30, 12, 1))), (AWN[2], "shut")), ((("shower_cub_c", 32, 48), dict(foot=(30, 12, 1))), (RED[3], "open")),
      ((("shower_busy", 32, 50), dict(foot=(30, 12, 1))), (SKY[3], "busy")), ((("shower_busy_b", 32, 50), dict(foot=(30, 12, 1))), (AWN[2], "busy"))], shower_cub)


@piece("wash_counter", 64, 46, (62, 10, 0))
def wash_counter(s):
    s.rect(1, 0, 62, 23, STEEL[2])
    for i in range(3):
        x = 2 + i * 20
        s.rect(x, 1, 19, 20, SKY[4]), s.rect(x, 14, 19, 7, SKY[3])
        for j in range(9):
            s.put(x + 12 - j, 3 + j, WHITE), s.put(x + 14 - j, 4 + j, SKY[5])
    s.disc(33, 8, 4, 3, SKY[5]), s.hl(28, 24, 6, GLOW)
    box(s, 0, 46, 64, 10, 12, WHITE, TILE[3])
    for i in range(3):
        x = 11 + i * 21
        s.disc(x, 29, 7, 3.4, STEEL[3]), s.disc(x, 29.4, 5.4, 2.4, STEEL[5]), s.put(x, 30, INKR[2]), s.rect(x - 1, 23, 2, 4, STEEL[3]), s.hl(x - 1, 23, 4, STEEL[5])
    s.rect(3, 38, 58, 8, shade(TILE[2], -0.2)), s.vl(11, 38, 6, STEEL[4]), s.vl(32, 38, 6, STEEL[4]), s.vl(53, 38, 6, STEEL[4])
    t = layer(s)
    t.rect(20, 21, 4, 5, RED[4]), t.vl(21, 17, 4, SKY[3]), t.vl(23, 18, 3, AWN[2]), t.rect(41, 22, 3, 5, TILE[2]), t.rect(45, 23, 3, 4, ORG[3])
    s.lay(t)


@piece("dryer_shelf", 48, 24, None, "wall", 6)
def dryer_shelf(s):
    """Two hair dryers on cords. There is always somebody waiting."""
    s.rect(0, 4, 48, 3, STEEL[3]), s.hl(0, 4, 48, STEEL[5])
    for x, c in ((6, RED[3]), (28, SKY[3])):
        s.disc(x + 5, 11, 4.4, 4, c), s.rect(x + 8, 9, 7, 5, c), s.vl(x + 14, 9, 5, INKR[1]), s.rect(x + 3, 14, 3, 7, shade(c, -0.25)), s.disc(x + 4, 10, 1.6, 1.4, shade(c, 0.4)), s.line(x + 4, 21, x - 3, 23, INKR[1]), s.line(x - 3, 23, x - 4, 7, INKR[1])


@piece("wash_basin", 22, 14, (18, 7, 0))
def wash_basin(s):
    s.disc(11, 8, 11, 6, SKY[2]), s.disc(11, 6.4, 11, 5, RED[3]), s.disc(11, 6.4, 9, 3.8, RED[1])
    t = layer(s)
    fold(t, 3, 0, 10, 8, WHITE), t.rect(13, 0, 3, 7, ORG[2]), t.rect(13, -1, 2, 1, WHITE), t.rect(16, 2, 3, 5, TILE[3])
    s.lay(t)


@piece("shower_bench", 44, 18, (42, 7, 0))
def shower_bench(s):
    low_table(s, 44, 9, 18, 6, WOOD[4])
    t = layer(s)
    fold(t, 3, -1, 13, 8, SKY[4]), fold(t, 18, 0, 11, 7, RED[3]), t.rect(34, 1, 6, 4, WHITE), t.hl(34, 3, 6, SKY[3])
    s.lay(t)


# --------------------------------------------------------------------------
# Cellar
# --------------------------------------------------------------------------
@piece("billiard_table", 72, 42, (68, 24, 0))
def billiard_table(s):
    for x in (4, 62):
        s.rect(x, 30, 6, 12, WOOD[1]), s.vl(x, 30, 12, WOOD[3])
    s.rect(0, 0, 72, 28, WOOD[2]), s.hl(0, 0, 72, WOOD[4]), s.vl(0, 0, 28, WOOD[3]), s.rect(0, 28, 72, 7, WOOD[1]), s.hl(0, 28, 72, WOOD[3]), s.hl(0, 34, 72, WOOD[0])
    s.rect(4, 4, 64, 20, TILE[2]), s.hl(4, 4, 64, TILE[1]), s.vl(4, 4, 20, TILE[1]), s.hl(4, 23, 64, TILE[3])
    for x in (4, 36, 68):
        for y in (4, 24):
            s.disc(x, y, 2.8, 2.4, INKR[0])
    for i in range(1, 8):
        s.put(i * 9, 1, AWN[4]), s.put(i * 9, 26, AWN[4])
    for x, y, c in ((46, 13, RED[3]), (50, 11, AWN[3]), (50, 15, SKY[3]), (54, 9, VIO[2]), (54, 13, INKR[0]), (54, 17, ORG[2]), (30, 18, RED[2]), (17, 14, WHITE)):
        s.disc(x + 1, y + 1, 1.8, 1.8, c), s.put(x, y, WHITE)
    t = layer(s)
    t.line(-3, 22, 14, 15, WOOD[5]), t.line(-3, 23, 6, 19, WOOD[3])
    s.lay(t)


@piece("cue_rack", 26, 30, None, "wall", 1)
def cue_rack(s):
    s.rect(0, 4, 26, 3, WOOD[2]), s.hl(0, 4, 26, WOOD[4]), s.rect(0, 25, 26, 4, WOOD[2]), s.hl(0, 25, 26, WOOD[4])
    for x in (3, 8, 18, 22):
        s.vl(x, 0, 15, WOOD[5]), s.vl(x + 1, 0, 15, WOOD[4]), s.rect(x, 15, 2, 11, INKR[2])


@piece("bike_stand", 44, 42, (36, 9, 0))
def bike_stand(s):
    """A bicycle hangs in the repair stand, its chain on the floor."""
    s.rect(20, 6, 3, 33, RED[2]), s.vl(20, 6, 33, RED[4]), s.rect(12, 38, 20, 3, INKR[2]), s.hl(12, 38, 20, INKR[4]), s.rect(17, 5, 9, 3, STEEL[3])
    t = layer(s)
    for cx in (9, 34):
        ring(t, cx, 22, 8.4, INKR[1], 1.0, 2), ring(t, cx, 22, 6.4, STEEL[4], 1.0, 1), t.disc(cx, 22, 1.4, 1.4, STEEL[4])
        t.line(cx - 5, 18, cx + 4, 26, STEEL[2]), t.line(cx + 4, 18, cx - 5, 26, STEEL[2])
    for a in ((9, 22, 15, 10), (15, 10, 29, 10), (29, 10, 34, 22), (15, 11, 21, 23), (21, 23, 29, 11), (9, 22, 21, 23)):
        t.line(*a, TILE[2]), t.line(a[0], a[1] + 1, a[2], a[3] + 1, TILE[3])
    t.rect(11, 7, 8, 2, INKR[1]), t.line(29, 10, 28, 5, STEEL[4]), t.hl(26, 4, 7, INKR[1]), t.disc(21, 23, 3, 3, STEEL[3])
    s.lay(t)
    u = layer(s)
    u.rect(33, 34, 11, 7, SKY[3]), u.hl(33, 34, 11, SKY[5]), u.hl(36, 33, 5, STEEL[4]), u.line(2, 41, 9, 39, STEEL[2]), u.line(3, 38, 8, 41, STEEL[3])
    s.lay(u)


@piece("basketball", 14, 14, (8, 6, 0))
def basketball(s):
    s.disc(7, 7, 6.6, 6.6, ORG[1]), s.disc(6.4, 6.4, 5.8, 5.8, ORG[2]), s.disc(5, 4.6, 2.6, 2.2, ORG[3]), s.vl(7, 0, 14, INKR[1]), s.hl(0, 7, 14, INKR[1])
    for x, y in ((2, 3), (3, 4), (3, 5), (3, 9), (3, 10), (2, 11), (11, 3), (10, 4), (10, 5), (10, 9), (10, 10), (11, 11)):
        s.put(x, y, INKR[1])


@piece("boiler", 40, 48, (36, 14, 1))
def boiler(s):
    tube(s, 4, 4, 26, 40, STEEL[1:5]), s.disc(17, 5, 13, 4, STEEL[4]), s.rect(4, 14, 26, 2, STEEL[1]), s.rect(4, 32, 26, 2, STEEL[1]), s.disc(17, 23, 5, 5, WHITE), s.line(17, 23, 20, 20, RED[2]), ring(s, 17, 23, 5, INKR[1])
    s.rect(30, 8, 4, 34, ORG[1]), s.vl(30, 8, 34, ORG[2]), s.rect(28, 6, 8, 3, ORG[1]), s.rect(5, 43, 5, 5, INKR[1]), s.rect(24, 43, 5, 5, INKR[1]), s.disc(32, 26, 4, 4, RED[2]), s.disc(32, 26, 2, 2, INKR[1]), s.rect(8, 36, 16, 6, AWN[3]), s.hl(9, 38, 12, INKR[1])


@piece("snack_counter", 64, 44, (62, 12, 0))
def snack_counter(s):
    box(s, 0, 44, 64, 11, 15, WOOD[5], ORG[1])
    for i in range(0, 64, 8):
        s.rect(i, 29, 4, 14, CREAM)
    s.hl(0, 43, 64, ORG[0]), s.hl(0, 29, 64, WOOD[3])
    t = layer(s)
    t.rect(3, 6, 25, 19, STEEL[5]), t.rect(4, 8, 23, 7, SKY[4]), t.rect(4, 17, 23, 7, SKY[4])
    for i in range(4):
        t.disc(7 + i * 6, 12.6, 2.4, 2, [ORG[3], WOOD[4], ORG[2], AWN[3]][i]), t.rect(5 + i * 6, 20, 4, 3, [WHITE, LEAF[4], WHITE, RED[4]][i])
    t.rect(33, 13, 14, 9, STEEL[2]), t.hl(33, 13, 14, STEEL[4]), t.rect(35, 8, 9, 5, TILE[4]), t.hl(36, 10, 6, INKR[1]), t.rect(34, 17, 9, 3, WHITE)
    for x, c in ((50, RED[2]), (55, AWN[2]), (60, LEAF[3])):
        t.rect(x, 14, 4, 10, SKY[5]), t.rect(x, 17, 4, 7, c), t.rect(x, 13, 4, 2, c)
    s.lay(t)


@piece("snack_sign", 48, 18, None, "wall", 10)
def snack_sign(s):
    s.rect(0, 0, 48, 18, RED[2]), s.frame(0, 0, 48, 18, AWN[3]), text(s, "小吃部", 6, 3, AWN[4])


@piece("tv_big", 50, 46, (46, 10, 1))
def tv_big_off(s):
    tv_big(s, False)


@piece("tv_big_on", 50, 46, (46, 10, 1))
def tv_big(s, on=True):
    """The evening news: two people, a red strip that keeps running."""
    box(s, 1, 46, 48, 7, 12, WOOD[3], WOOD[2]), s.rect(4, 36, 18, 8, INKR[1]), s.rect(28, 36, 18, 8, INKR[1]), s.rect(6, 40, 11, 3, INKR[3]), s.put(15, 41, LED), books(s, 29, 44, 14, 6, "tvb")
    t = layer(s)
    screen(t, 0, 0, 50, 32, SKY[3] if on else None, INKR[1])
    if not on:
        return s.lay(t)
    t.rect(1, 1, 48, 14, SKY[2]), t.rect(30, 4, 16, 11, ORG[1]), t.rect(32, 8, 5, 7, INKR[1]), t.rect(39, 6, 5, 9, INKR[1]), t.disc(43, 6, 2, 2, AWN[3])
    t.rect(8, 11, 12, 12, DENIM[1]), t.rect(11, 5, 6, 7, SKIN[3]), t.rect(10, 3, 8, 3, INKR[0]), t.rect(13, 13, 2, 6, RED[3]), t.rect(1, 22, 48, 7, RED[2]), t.hl(4, 25, 11, WHITE), t.hl(18, 25, 8, WHITE), t.hl(29, 25, 15, WHITE), t.rect(1, 20, 14, 3, WHITE), t.hl(3, 21, 9, RED[2])
    s.lay(t)


@piece("keyboard", 40, 28, (36, 8, 0))
def keyboard(s):
    s.line(8, 27, 30, 12, INKR[2]), s.line(30, 27, 8, 12, INKR[2]), s.line(9, 27, 31, 12, INKR[4])
    s.rect(0, 4, 40, 8, INKR[1]), s.hl(0, 4, 40, INKR[4]), s.rect(0, 12, 40, 2, INKR[0]), s.rect(3, 8, 34, 4, WHITE)
    for i in range(3, 37, 3):
        s.vl(i, 8, 4, STEEL[3])
        if i % 9 != 0:
            s.rect(i - 1, 8, 2, 2, INKR[0])
    s.rect(16, 5, 7, 2, LED), s.put(5, 5, RED[3])
    t = layer(s)
    sheet(t, 14, -5, 12, 9, WHITE, INKR[2], "keys")
    s.lay(t)


@piece("telescope", 26, 38, (18, 7, 0))
def telescope(s):
    s.line(13, 18, 4, 37, WOOD[2]), s.line(13, 18, 22, 37, WOOD[2]), s.line(13, 18, 13, 35, WOOD[3]), s.line(14, 18, 23, 37, WOOD[4])
    t = layer(s)
    t.poly([(0, 18), (3, 23), (26, 7), (22, 0)], CREAM), t.line(0, 18, 22, 0, WHITE), t.line(3, 22, 26, 7, PLASTER[1]), t.poly([(18, 3), (22, 0), (26, 7), (22, 10)], RED[2]), t.rect(-2, 19, 4, 4, INKR[1])
    s.lay(t)


@piece("skateboard", 28, 12)
def skateboard(s):
    s.rect(3, 4, 22, 3, RED[2]), s.hl(3, 4, 22, RED[4]), s.line(0, 2, 3, 4, RED[2]), s.line(27, 2, 25, 4, RED[2]), s.line(0, 3, 3, 5, RED[1]), s.line(27, 3, 25, 5, RED[1])
    for x in (6, 19):
        s.disc(x + 1, 9, 2.4, 2.4, CREAM), s.put(x + 1, 9, INKR[2])


@piece("fridge_small", 24, 34, (22, 10, 0))
def fridge_small(s):
    box(s, 0, 34, 24, 8, 24, STEEL[5], WHITE), s.hl(0, 18, 24, STEEL[3]), s.rect(3, 13, 1, 4, STEEL[2]), s.rect(3, 21, 1, 7, STEEL[2]), s.rect(12, 12, 5, 4, RED[3]), s.rect(9, 21, 8, 7, AWN[4]), s.hl(10, 23, 6, INKR[3]), s.hl(10, 25, 5, INKR[3]), s.rect(18, 20, 3, 3, LEAF[4])
    t = layer(s)
    t.rect(3, 1, 7, 7, ORG[2]), t.rect(3, 3, 7, 2, WHITE), t.rect(13, 2, 5, 6, SKY[3]), t.hl(13, 2, 5, WHITE)
    s.lay(t)


@piece("fever_basin", 26, 18, (18, 7, 0))
def fever_basin(s):
    """Beside the bed in 206: a bowl, a wet cloth, a thermometer, tablets nobody has taken."""
    s.disc(10, 12, 10, 6, STEEL[2]), s.disc(10, 10, 10, 5, STEEL[4]), s.disc(10, 10.4, 8, 3.6, RED[4])
    t = layer(s)
    t.poly([(12, 4), (20, 6), (19, 15), (14, 13)], WHITE), t.line(14, 6, 16, 13, PLASTER[2]), t.rect(21, 13, 5, 4, ORG[2]), t.hl(21, 13, 5, WHITE), t.line(1, 16, 7, 18, STEEL[5])
    s.lay(t)


SIZES.update(cup_noodle=(22, 16), cushion_a=(16, 10), cushion_b=(16, 10), cushion_c=(16, 10), cushion_d=(16, 10))   # as they came out
