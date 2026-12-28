"""Doors, their damage and the lintels above them.

Pieces for horizontal walls cover the 32 px wall face of the opening, pieces for vertical
walls cover the 16 px wide opening itself, so every record can be laid straight on the tiles.
"""
from __future__ import annotations

from px import INK, Img, lerp_c, ramp, rgb, rng, shade, text, text_width

PLASTER, TILE, AWN = ramp("plaster"), ramp("tile"), ramp("awning")
TRACK, SKY, WOOD = ramp("track"), ramp("sky"), ramp("wood")
STEEL, RED, ORG, INKR = ramp("steel"), ramp("red"), ramp("orange"), ramp("ink")
# Green-grey aluminium of the classroom doors, and the glass used by the painted windows.
ALU = [lerp_c(TILE[i], STEEL[i], 0.5) for i in range(6)]
PAINT = [TRACK[0], lerp_c(TRACK[0], TRACK[1], 0.7), lerp_c(TRACK[1], TRACK[2], 0.45), TRACK[2], TRACK[3], TRACK[4]]
GLASS, GLINT = lerp_c(SKY[2], STEEL[1], 0.55), lerp_c(SKY[3], STEEL[1], 0.45)
BASE_LINE = shade(INK, 0.06)          # last row of every wall face
IRON = shade(STEEL[0], -0.45)


# --------------------------------------------------------------------------
# Closed doors in horizontal walls
# --------------------------------------------------------------------------
def pane(im: Img, x: int, y: int, w: int, h: int, glint: int = 2) -> None:
    im.rect(x, y, w, h, GLASS)
    for j in range(1, h):
        k = x + 1 + (h - 1 - j) // 2
        for i in range(glint):
            if x < k + i < x + w:
                im.put(k + i, y + j, GLINT)
    im.hl(x, y, w, shade(GLASS, -0.32))
    im.vl(x, y, h, shade(GLASS, -0.22))


def frame_h(im: Img, w: int, c) -> None:
    """Jambs, header in the shade of the lintel, and the wall's base line."""
    dk = shade(c[0], -0.35)
    im.hl(0, 0, w, dk)
    im.hl(0, 1, w, c[0])
    im.hl(0, 2, w, c[1])
    for x, a in ((0, dk), (1, c[3]), (w - 2, c[2]), (w - 1, dk)):
        im.vl(x, 1, 30, a)
    im.hl(0, 31, w, BASE_LINE)


def slide_leaf(im: Img, x: int, w: int, panes, left: bool) -> None:
    """One sliding leaf: rail, glazing, waist rail with a finger pull, kick panel."""
    A = ALU
    im.rect(x, 3, w, 28, A[3])
    im.hl(x, 3, w, A[4])
    im.vl(x, 3, 27, A[4])
    im.vl(x + w - 1, 4, 26, A[2])
    for px_, pw in panes:
        im.rect(px_ - 1, 5, pw + 2, 13, A[2])
        im.hl(px_ - 1, 17, pw + 2, A[4])
        pane(im, px_, 6, pw, 11)
    im.hl(x + 1, 19, w - 2, A[1])
    im.rect(x + 2, 20, w - 4, 8, lerp_c(A[2], A[3], 0.45))
    im.hl(x + 2, 20, w - 4, A[1])
    im.vl(x + 2, 20, 8, A[1])
    im.hl(x + 3, 27, w - 5, A[4])
    im.hl(x, 29, w, A[2])
    im.hl(x, 30, w, A[1])
    hx = x + w - 5 if left else x + 2
    im.rect(hx, 14, 3, 7, A[0])
    im.rect(hx + 1, 15, 1, 5, INKR[0])
    im.hl(hx, 21, 3, A[5])


def slide_h() -> Img:
    im = Img(48, 32)
    frame_h(im, 48, ALU)
    slide_leaf(im, 2, 22, [(5, 7), (14, 7)], True)
    slide_leaf(im, 24, 22, [(27, 7), (36, 7)], False)
    im.vl(23, 3, 28, ALU[0])
    im.vl(2, 3, 28, ALU[1])
    im.vl(45, 3, 28, ALU[1])
    # bare metal where shoes scrape and hands pull
    for x, y, n in ((4, 28, 4), (10, 28, 2), (16, 25, 3), (17, 26, 2), (30, 28, 5), (40, 28, 3), (26, 23, 2)):
        im.hl(x, y, n, ALU[5])
    im.hl(16, 27, 3, ALU[2])
    # timetable taped inside the first pane
    im.rect(6, 8, 5, 7, PLASTER[4])
    im.hl(7, 9, 3, RED[3])
    im.hl(7, 11, 3, STEEL[2])
    im.hl(7, 13, 2, STEEL[2])
    return im


def slide_h2() -> Img:
    im = Img(32, 32)
    frame_h(im, 32, ALU)
    slide_leaf(im, 2, 14, [(5, 7)], True)
    slide_leaf(im, 16, 14, [(20, 7)], False)
    im.vl(15, 3, 28, ALU[0])
    im.vl(2, 3, 28, ALU[1])
    im.vl(29, 3, 28, ALU[1])
    for x, y, n in ((4, 28, 3), (18, 28, 5), (6, 25, 2)):
        im.hl(x, y, n, ALU[5])
    # club sticker: a microphone on a yellow round
    im.rect(21, 8, 5, 5, AWN[2])
    im.hl(22, 7, 3, AWN[3])
    im.hl(22, 13, 3, AWN[1])
    im.vl(23, 8, 3, INKR[1])
    im.hl(22, 11, 3, INKR[2])
    return im


def metal_h() -> Img:
    """Two painted steel leaves with panic bars and wired glass."""
    P, im = PAINT, Img(48, 32)
    frame_h(im, 48, STEEL)
    for x in (2, 24):
        im.rect(x, 3, 22, 28, P[2])
        im.hl(x, 3, 22, P[4])
        im.vl(x, 3, 27, P[3])
        im.vl(x + 21, 4, 27, P[1])
        im.hl(x, 30, 22, P[0])
        im.rect(x + 7, 5, 8, 9, P[1])
        im.hl(x + 7, 14, 8, P[4])
        pane(im, x + 8, 6, 6, 7, 1)
        for k in range(0, 6, 3):
            im.vl(x + 9 + k, 7, 6, shade(GLASS, -0.35))
        im.hl(x + 8, 9, 6, shade(GLASS, -0.35))
        im.rect(x + 2, 24, 18, 5, STEEL[2])
        im.hl(x + 2, 24, 18, STEEL[4])
        im.hl(x + 2, 28, 18, STEEL[1])
        for k in (3, 18):
            im.put(x + k, 26, STEEL[0])
        im.rect(x + 2, 17, 3, 4, STEEL[1])
        im.rect(x + 17, 17, 3, 4, STEEL[1])
        im.hl(x + 3, 18, 16, STEEL[5])
        im.hl(x + 3, 19, 16, STEEL[3])
        im.hl(x + 3, 20, 16, STEEL[0])
    im.vl(23, 3, 28, P[0])
    im.vl(2, 3, 28, P[1])
    im.vl(45, 3, 28, P[0])
    for y in (6, 22):
        im.rect(1, y, 2, 3, STEEL[3])
        im.rect(45, y, 2, 3, STEEL[2])
    for x, y, n in ((5, 26, 5), (12, 27, 3), (30, 26, 3), (37, 27, 4)):
        im.hl(x, y, n, STEEL[4])
    return im


def shutter_h(shop="合作社") -> Img:
    """Roller shutter: slats in guides, a lifting handle, the shop name painted on years ago."""
    im = Img(48, 32)
    im.rect(0, 0, 48, 32, shade(STEEL[0], -0.25))
    im.rect(1, 1, 46, 3, STEEL[0])
    slats = (STEEL[4], STEEL[3], STEEL[2])
    for j in range(4, 28):
        im.hl(3, j, 42, slats[(j - 4) % 3])
    name = Img(48, 32)
    text(name, shop, (48 - text_width(shop)) // 2, 10, INK)
    r = rng("shutter paint")
    for j in range(32):
        for i in range(48):
            if name.a[j, i, 3] and r.random() > 0.05:
                im.put(i, j, lerp_c(slats[(j - 4) % 3], SKY[1], 0.72))
    im.vl(3, 4, 24, STEEL[1])
    for x in (1, 45):
        im.vl(x, 1, 30, STEEL[3 if x == 1 else 2])
        im.vl(x + 1, 1, 30, STEEL[1])
    im.rect(3, 28, 42, 3, STEEL[2])
    im.hl(3, 28, 42, STEEL[4])
    im.hl(3, 30, 42, STEEL[0])
    im.rect(19, 27, 10, 3, STEEL[0])
    im.hl(20, 28, 8, INKR[0])
    im.hl(20, 29, 8, STEEL[4])
    im.hl(0, 31, 48, BASE_LINE)
    return im


# --------------------------------------------------------------------------
# Closed doors in vertical walls, seen from above
# --------------------------------------------------------------------------
def slide_v() -> Img:
    A, im, x, y1 = ALU, Img(16, 48), 4, 37
    im.rect(x, 0, 8, y1, A[3])
    for i, c in ((0, A[0]), (1, A[5]), (2, A[4]), (6, A[2]), (7, A[0])):
        im.vl(x + i, 0, y1, c)
    for a, h in ((2, 6), (10, 6), (20, 6), (28, 6)):       # glazing seen edge on
        im.rect(x + 3, a, 2, h, GLASS)
        im.vl(x + 4, a + 1, h - 1, GLINT)
        im.hl(x + 3, a, 2, shade(GLASS, -0.32))
    im.hl(x + 1, 17, 6, A[0])                             # the two leaves meet
    im.hl(x + 1, 18, 6, A[5])
    im.rect(x, y1, 8, 11, A[2])
    im.hl(x, y1, 8, A[1])
    im.vl(x + 1, y1 + 1, 9, A[4])
    im.vl(x + 2, y1 + 1, 9, A[3])
    im.vl(x + 6, y1, 11, A[1])
    im.vl(x, y1, 11, A[0])
    im.vl(x + 7, y1, 11, A[0])
    im.rect(x + 3, y1 + 3, 2, 4, INKR[1])
    im.hl(x, 47, 8, BASE_LINE)
    return im


def gate_leaf(im: Img, y0: int, y1: int, first: int) -> None:
    """Three rails and close-set bars; with fewer of either it reads as a ladder."""
    S = STEEL
    for k in range(first, y1 - 2, 3):
        im.hl(5, k, 8, S[3])
        im.put(13, k, S[4])
        im.put(14, k, S[5])
        im.hl(5, k + 1, 9, IRON)
    n = y1 - y0
    for x, c in ((1, IRON), (2, S[3]), (3, S[1]), (4, IRON), (7, S[4]), (10, IRON), (11, S[4]), (12, S[2])):
        im.vl(x, y0, n, c)
    im.hl(1, y0, 12, S[3])
    im.hl(1, y1 - 2, 12, S[1])
    im.hl(1, y1 - 1, 12, IRON)


def gate_v() -> Img:
    """Barred iron gate leaning away toward the street: foot rail left, spear tips right."""
    im = Img(16, 48)
    gate_leaf(im, 0, 24, 2)
    gate_leaf(im, 24, 48, 26)
    S = STEEL
    im.rect(1, 42, 12, 6, S[1])                           # front end of the last post
    im.hl(1, 42, 12, IRON)
    im.vl(1, 42, 6, IRON)
    im.vl(12, 42, 6, IRON)
    im.vl(2, 43, 4, S[3])
    for i in (5, 8, 11):
        im.vl(i - 1, 43, 4, IRON)
        im.vl(i, 43, 4, S[3])
    im.hl(1, 47, 12, BASE_LINE)
    im.vl(3, 6, 3, WOOD[1])                               # rust
    im.vl(3, 34, 2, WOOD[1])
    chain(im)
    return im


CHAIN = [
    ".iiiiiiiiiiii.",
    "iWWiSSiWWiSSii",
    "iSSiWWiSSiWWSi",
    ".iiiiiiiiiiSWi",
    ".iSWWiSSiWWSi.",
    ".iWSSiWWiSSi..",
    "..iiiSiiii....",
    "..iSiiSi......",
    ".iYYYYYYi.....",
    ".iyYkkYyi.....",
    ".iyYkYYyi.....",
    ".iooooooi.....",
    "..iiiiii......",
]


def chain(im: Img) -> None:
    key = {"i": IRON, "W": STEEL[5], "S": STEEL[3], "Y": AWN[3], "y": AWN[2], "o": AWN[1], "k": INKR[0]}
    im.ascii(CHAIN, key, 0, 18)


# --------------------------------------------------------------------------
# Damage.  Overlays keep the door readable: crack1 = it is taking hits, crack2 = it will give way.
# Only these overlays use partial alpha, so one dent works on any paint.
# --------------------------------------------------------------------------
HOLE, SHARD, SHARD2 = INKR[0], SKY[5], SKY[4]


def ln(im: Img, pts, c, a: int = 255) -> None:
    tmp = Img(im.w, im.h)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        tmp.line(x0, y0, x1, y1, c)
    m = tmp.a[:, :, 3] > 0
    im.a[m] = (c[0], c[1], c[2], a)


def dent(im: Img, x: int, y: int, w: int, h: int, deep: int = 120) -> None:
    """Pushed-in metal: dark where it falls away from the light, bright on the far lip."""
    for j in range(h):
        for i in range(w):
            u, v = (i + 0.5) / w * 2 - 1, (j + 0.5) / h * 2 - 1
            d = u * u + v * v
            if d <= 1.0:
                t = u * 0.6 + v * 0.8
                if t < -0.15:
                    im.put(x + i, y + j, INKR[0], deep)
                elif t > 0.5 and d > 0.45:
                    im.put(x + i, y + j, PLASTER[4], 150)
                else:
                    im.put(x + i, y + j, INKR[0], deep // 3)


def star(im: Img, cx: int, cy: int, arms, hole: int = 1) -> None:
    """Glass struck once: arms run from the hole, every second one with a side branch."""
    for k, (dx, dy) in enumerate(arms):
        ln(im, [(cx, cy), (cx + dx, cy + dy)], SHARD, 235)
        if k % 2 == 0:
            im.put(cx + round(dx * 0.6), cy + round(dy * 0.6) + (1 if dy > 0 else -1), SHARD2, 200)
    im.rect(cx, cy, hole, hole, HOLE)
    im.put(cx - 1, cy, PLASTER[4])


def knocked_out(im: Img, x: int, y: int, w: int, h: int, teeth) -> None:
    """A pane that has gone: darkness with teeth of glass left in the putty.
    teeth: (side, offset, length) with side t, b, l or r."""
    im.rect(x, y, w, h, HOLE)
    im.hl(x, y, w, IRON)
    for side, o, n in teeth:
        for k in range(n):
            half = (n - k + 1) // 2
            for q in range(-half + 1, half):
                px_, py_ = {"t": (x + o + q, y + k), "b": (x + o + q, y + h - 1 - k),
                            "l": (x + k, y + o + q), "r": (x + w - 1 - k, y + o + q)}[side]
                if x <= px_ < x + w and y <= py_ < y + h:
                    im.put(px_, py_, SHARD if q <= 0 else SHARD2)


def slide_h_c1() -> Img:
    im = Img(48, 32)
    star(im, 30, 11, [(-3, -4), (3, -4), (3, 2), (-2, 5), (-3, 1), (2, 5)])
    dent(im, 29, 21, 8, 6)
    ln(im, [(24, 8), (24, 12)], HOLE, 150)
    return im


def slide_h_c2() -> Img:
    im = Img(48, 32)
    knocked_out(im, 27, 6, 7, 11, [("t", 1, 4), ("b", 5, 5), ("l", 8, 3), ("r", 2, 2)])
    knocked_out(im, 14, 6, 6, 11, [("b", 1, 6), ("t", 4, 3), ("l", 2, 2)])
    star(im, 39, 10, [(-3, -4), (3, -4), (3, 3), (-3, 4), (1, 6)])
    dent(im, 28, 21, 10, 7, 150)
    dent(im, 7, 21, 8, 6)
    # the leaves are being forced apart in the middle
    for y, x, n in ((3, 23, 1), (6, 22, 2), (10, 22, 3), (14, 22, 3), (18, 22, 3), (21, 21, 4), (24, 22, 3), (27, 22, 2), (29, 23, 1)):
        im.rect(x, y, n, 4 if y < 27 else 3, HOLE)
        im.vl(x + n, y, 3, ALU[5])
    return im


def slide_h2_c1() -> Img:
    im = Img(32, 32)
    star(im, 8, 11, [(-3, -4), (3, -4), (3, 2), (-2, 5), (2, 5)])
    dent(im, 20, 21, 7, 6)
    return im


def slide_h2_c2() -> Img:
    im = Img(32, 32)
    knocked_out(im, 5, 6, 6, 11, [("t", 1, 4), ("b", 4, 5), ("l", 8, 3), ("r", 3, 2)])
    star(im, 24, 14, [(-3, -7), (2, -6), (-4, 2), (2, 2)])
    dent(im, 19, 21, 8, 7, 150)
    dent(im, 5, 22, 6, 5)
    for y, x, n in ((4, 15, 1), (8, 14, 2), (12, 14, 3), (16, 14, 3), (20, 13, 4), (24, 14, 3), (27, 15, 1)):
        im.rect(x, y, n, 4 if y < 27 else 3, HOLE)
        im.vl(x + n, y, 3, ALU[5])
    return im


def metal_h_c1() -> Img:
    im = Img(48, 32)
    dent(im, 27, 9, 10, 8)
    dent(im, 6, 20, 7, 5)
    star(im, 13, 9, [(-3, -2), (2, -3), (2, 3), (-2, 3)])
    for x, y, n in ((28, 17, 3), (33, 15, 2), (9, 22, 2)):   # paint flaked to bare steel
        im.hl(x, y, n, STEEL[4])
    return im


def metal_h_c2() -> Img:
    im = Img(48, 32)
    dent(im, 26, 6, 13, 11, 150)
    dent(im, 6, 18, 11, 7, 150)
    knocked_out(im, 10, 6, 6, 7, [("t", 1, 3), ("b", 4, 4), ("l", 5, 2)])
    # right bar torn off one bracket, hanging across the kick plate
    im.rect(27, 18, 16, 3, PAINT[1])
    for k in range(16):
        y = 18 + k * 7 // 16
        im.put(27 + k, y, STEEL[5])
        im.put(27 + k, y + 1, STEEL[3])
        im.put(27 + k, y + 2, STEEL[0])
    for y, x, n in ((3, 23, 1), (7, 22, 2), (11, 22, 3), (15, 21, 4), (19, 21, 4), (23, 22, 3), (27, 23, 1)):
        im.rect(x, y, n, 4, HOLE)
        im.vl(x + n, y, 3, PAINT[4])
        im.put(x - 1, y + 1, STEEL[4])
    return im


def shutter_h_c1() -> Img:
    im = Img(48, 32)
    dent(im, 27, 8, 13, 10)
    dent(im, 8, 17, 9, 7)
    ln(im, [(28, 18), (33, 20), (39, 18)], STEEL[5], 220)
    ln(im, [(28, 19), (33, 21), (39, 19)], STEEL[0], 220)
    return im


def shutter_h_c2() -> Img:
    im = Img(48, 32)
    dent(im, 5, 6, 15, 12, 140)
    # slats torn open low on the right, edges curling out
    for y, x, n in ((12, 32, 4), (13, 30, 8), (14, 28, 11), (15, 27, 13), (16, 27, 14), (17, 26, 15), (18, 26, 14), (19, 25, 15),
                    (20, 26, 13), (21, 26, 12), (22, 27, 10), (23, 28, 7), (24, 30, 4)):
        im.hl(x, y, n, HOLE)
        im.put(x - 1, y, STEEL[5])
        im.put(x + n, y, STEEL[1])
    ln(im, [(31, 11), (36, 11)], STEEL[5])
    ln(im, [(27, 16), (31, 18), (33, 18)], STEEL[4])
    ln(im, [(27, 17), (31, 19), (33, 19)], STEEL[2])
    ln(im, [(41, 17), (37, 20), (36, 20)], STEEL[3])
    ln(im, [(41, 18), (37, 21), (36, 21)], STEEL[1])
    # bottom rail sprung out of its guide
    im.rect(33, 27, 12, 4, shade(STEEL[0], -0.25))
    for k in range(12):
        y = 28 - k // 4
        im.put(33 + k, y, STEEL[4])
        im.put(33 + k, y + 1, STEEL[2])
        im.put(33 + k, y + 2, STEEL[0])
    return im


def slide_v_c1() -> Img:
    im = Img(16, 48)
    ln(im, [(5, 20), (7, 22), (6, 24), (9, 25), (10, 28)], SHARD, 240)
    ln(im, [(8, 22), (10, 21)], SHARD, 220)
    im.put(8, 24, HOLE)
    for y, n in ((9, 1), (10, 2), (11, 2), (12, 1)):
        im.hl(4, y, n, HOLE)
    ln(im, [(4, 8), (6, 10), (6, 11), (5, 13)], ALU[1], 220)
    im.put(12, 24, SHARD)
    im.put(13, 25, SHARD2)
    im.put(2, 27, SHARD2)
    return im


def slide_v_c2() -> Img:
    im = Img(16, 48)
    # buckled and split where the leaves meet
    for y, x, n in ((13, 8, 3), (14, 6, 5), (15, 5, 6), (16, 5, 7), (17, 4, 7), (18, 4, 6), (19, 5, 5), (20, 6, 3), (21, 7, 2)):
        im.hl(x, y, n, HOLE)
    ln(im, [(4, 15), (6, 13), (8, 12)], ALU[5])
    ln(im, [(11, 17), (9, 20), (8, 22)], ALU[5])
    im.rect(7, 28, 2, 6, HOLE)
    im.put(7, 29, SHARD)
    im.put(8, 32, SHARD)
    im.rect(7, 2, 2, 5, HOLE)
    im.put(8, 3, SHARD)
    ln(im, [(5, 26), (7, 25), (10, 27)], SHARD, 235)
    ln(im, [(5, 40), (7, 42), (6, 45)], INKR[0], 180)
    for x, y, c in ((2, 14, SHARD), (13, 19, SHARD2), (14, 22, SHARD), (2, 22, SHARD2), (1, 31, SHARD), (13, 33, SHARD2)):
        im.put(x, y, c)
        im.put(x + (1 if x < 8 else -1), y + 1, SHARD2)
    return im


def bent_bars(im: Img, y: int, push: int) -> None:
    """The middle rail knocked aside over three bars, `push` px deep."""
    im.rect(5, y - 1, 5, 9, IRON)
    ln(im, [(7, y - 1), (7 - push, y + 3), (7, y + 7)], STEEL[4])
    for k in (y, y + 3, y + 6):
        ln(im, [(5, k), (7 - push, k + 1), (9, k)], STEEL[3])


def gate_v_c1() -> Img:
    im = Img(16, 48)
    bent_bars(im, 8, 1)
    dent(im, 1, 33, 4, 6, 150)
    im.put(6, 20, ORG[3])                                 # spark-bright scratch on the chain
    return im


def gate_v_c2() -> Img:
    im = Img(16, 48)
    bent_bars(im, 8, 2)
    bent_bars(im, 32, 2)
    # leaves forced apart, the chain is the only thing left holding
    for y, x, n in ((21, 1, 4), (22, 1, 11), (23, 1, 12), (24, 2, 11), (25, 5, 8)):
        im.hl(x, y, n, HOLE)
    ln(im, [(1, 20), (5, 21), (12, 20)], STEEL[5])
    ln(im, [(1, 26), (5, 26), (12, 25)], STEEL[4])
    for x, y in ((4, 21), (6, 23), (8, 22), (10, 24)):
        im.put(x, y, STEEL[5])
        im.put(x + 1, y, STEEL[3])
    im.ascii(CHAIN[7:], {"i": IRON, "W": STEEL[5], "S": STEEL[3], "Y": AWN[3], "y": AWN[2], "o": AWN[1], "k": INKR[0]}, 1, 25)
    dent(im, 1, 8, 4, 8, 160)
    return im


# --------------------------------------------------------------------------
# Broken: the way is open.  Frame stays, one leaf is torn, the other lies on the floor.
# --------------------------------------------------------------------------
def flat(tex: Img, den: int, lip) -> Img:
    """Lay a panel on the floor: rows slide sideways one pixel every `den` rows, plus its near edge."""
    ex = (tex.h - 1) // den
    out = Img(tex.w + ex + 2, tex.h + 3)
    for j in range(tex.h):
        o = 1 + ex - j // den
        for i in range(tex.w):
            if tex.a[j, i, 3]:
                out.a[j + 1, i + o] = tex.a[j, i]
    for i in range(tex.w):
        if tex.a[tex.h - 1, i, 3]:
            out.put(1 + i, tex.h + 1, lip)
    out.outline()
    return out


def shard(im: Img, x: int, y: int, flip: bool = False) -> None:
    im.hl(x, y, 3, SHARD)
    im.hl(x + (1 if flip else 0), y + 1, 2, SHARD2)
    im.put(x + (2 if flip else 0), y - 1, SHARD)
    im.hl(x, y + 2, 3, shade(GLASS, -0.4))


def opening(im: Img, w: int, c) -> None:
    """Header and jambs that are left once the leaves are gone."""
    dk = shade(c[0], -0.35)
    im.hl(0, 0, w, dk)
    im.hl(0, 1, w, c[0])
    im.hl(0, 2, w, c[1])
    im.hl(2, 3, w - 4, dk)
    for x, a in ((0, dk), (1, c[3]), (2, dk), (w - 3, dk), (w - 2, c[2]), (w - 1, dk)):
        im.vl(x, 1 if a != dk or x in (0, w - 1) else 3, 30 if x in (0, 1, w - 2, w - 1) else 28, a)
    im.hl(0, 31, 3, BASE_LINE)
    im.hl(w - 3, 31, 3, BASE_LINE)


def torn_slide(w: int, h: int, panes) -> Img:
    """A sliding leaf as a floor texture, its glazing gone."""
    A, t = ALU, Img(w, h)
    t.rect(0, 0, w, h, A[3])
    t.hl(0, 0, w, A[5])
    t.vl(0, 0, h, A[4])
    t.vl(w - 1, 1, h - 1, A[2])
    t.hl(1, h - 1, w - 1, A[2])
    for x, n in panes:
        t.hl(x - 1, 1, n + 2, A[2])
        t.rect(x, 2, n, 5, A[3])
        t.a[2:7, x:x + n] = 0
        t.hl(x - 1, 7, n + 2, A[4])
    t.rect(2, 9, w - 4, h - 11, lerp_c(A[2], A[3], 0.45))
    t.hl(2, 9, w - 4, A[1])
    return t


def hanging_slide(im: Img, x0: int, edge) -> None:
    """What still hangs in the track: rows from y=4, `edge` gives the ragged width per row."""
    A = ALU
    for j, n in enumerate(edge):
        y = 4 + j
        for i in range(n):
            c = A[4] if i == 0 or j == 0 else A[3]
            if 2 <= j <= 12 and 2 <= i <= 8:
                c = HOLE if i > 3 or j in (2, 3) else SHARD if (i + j) % 5 else SHARD2
            elif j in (15, 16):
                c = A[1]
            elif j > 16 and i > 1:
                c = lerp_c(A[2], A[3], 0.45)
            im.put(x0 + i, y, c)
        if n:
            im.put(x0 + n - 1, y, A[2] if n > 2 else A[4])
            im.put(x0 + n, y, A[0])


def slide_h_x() -> Img:
    im = Img(48, 32)
    opening(im, 48, ALU)
    hanging_slide(im, 3, [16, 16, 14, 11, 9, 7, 6, 6, 5, 4, 4, 5, 6, 8, 9, 8, 7, 6, 5, 5, 4, 4, 3, 3, 2, 2])
    im.blit(flat(torn_slide(24, 11, [(3, 7), (13, 7)]), 3, ALU[1]), 15, 17)
    # timetable came down with it
    im.rect(8, 27, 6, 4, PLASTER[4])
    im.hl(9, 28, 3, RED[3])
    im.hl(8, 30, 6, PLASTER[1])
    shard(im, 24, 14)
    shard(im, 38, 12, True)
    shard(im, 11, 22, True)
    im.put(33, 15, SHARD)
    im.put(20, 27, SHARD2)
    return im


def slide_h2_x() -> Img:
    im = Img(32, 32)
    opening(im, 32, ALU)
    hanging_slide(im, 3, [9, 9, 8, 6, 5, 5, 4, 4, 3, 3, 3, 4, 5, 6, 6, 5, 4, 4, 3, 3, 2, 2])
    im.blit(flat(torn_slide(16, 11, [(4, 8)]), 3, ALU[1]), 9, 17)
    shard(im, 21, 12, True)
    shard(im, 5, 27)
    im.put(16, 15, SHARD)
    return im


def metal_h_x() -> Img:
    P, im = PAINT, Img(48, 32)
    opening(im, 48, STEEL)
    # left leaf still on its lower hinge, folded back into the room
    for i in range(9):
        top, bot = 4 + i, 30 - i // 3
        c = P[4] if i == 0 else P[2] if i < 6 else P[1]
        im.vl(3 + i, top, bot - top, c)
        im.put(3 + i, top, P[4])
        im.put(3 + i, bot, P[0])
        if 1 <= i <= 7:
            im.vl(3 + i, 18 + i // 3, 2, STEEL[4 if i < 5 else 3])
            im.put(3 + i, 20 + i // 3, STEEL[0])
            im.vl(3 + i, 25 - i // 4, 3, STEEL[2])
    im.vl(12, 13, 15, P[0])
    im.rect(1, 22, 2, 3, STEEL[3])
    # right leaf flat on the floor
    t = Img(25, 12)
    t.rect(0, 0, 25, 12, P[2])
    t.hl(0, 0, 25, P[4])
    t.vl(0, 0, 12, P[3])
    t.vl(24, 1, 11, P[1])
    t.rect(4, 2, 7, 5, P[1])
    t.rect(5, 3, 5, 3, HOLE)
    t.put(5, 5, SHARD)
    t.put(6, 5, SHARD)
    t.put(9, 3, SHARD2)
    t.vl(14, 2, 8, STEEL[5])
    t.vl(15, 2, 8, STEEL[2])
    t.vl(16, 2, 8, P[1])
    t.rect(19, 1, 4, 10, STEEL[2])
    t.vl(19, 1, 10, STEEL[4])
    t.hl(20, 6, 2, STEEL[4])
    im.blit(flat(t, 3, P[0]), 15, 16)
    shard(im, 38, 12)
    im.rect(43, 6, 2, 3, STEEL[2])                        # empty hinge
    im.rect(20, 13, 3, 1, STEEL[4])
    im.put(26, 14, STEEL[3])
    return im


def shutter_h_x() -> Img:
    im = Img(48, 32)
    opening(im, 48, STEEL)
    slats = (STEEL[4], STEEL[3], STEEL[2])
    # curtain torn on a slant, still wound at the top right
    for i in range(42):
        n = [3, 3, 3, 3, 4, 4, 5, 5, 5, 4, 4, 5, 6, 6, 6, 7, 7, 8, 8, 8, 7, 8, 9, 9, 10, 10, 11, 11, 11, 12, 12, 13, 13, 14, 14, 14, 13, 14, 15, 15, 16, 16][i]
        for j in range(n):
            im.put(3 + i, 3 + j, slats[j % 3])
        im.put(3 + i, 3 + n, STEEL[0])
    im.vl(45, 1, 30, STEEL[2])
    # the rest lies in folds, bottom rail on top
    pile = Img(48, 32)
    for k, (x, y, n) in enumerate(((6, 26, 33), (9, 22, 29), (5, 18, 24))):
        for i in range(n):
            b = (0, 0, 1, 1, 2, 2, 2, 1, 1, 0, 0, 0)[(i + k * 5) % 12]
            for j in range(4):
                pile.put(x + i, y + b + j - (1 if k == 2 else 0), (STEEL[5], STEEL[4], STEEL[3], STEEL[1])[j])
    for i in range(26):
        y = 23 - i // 6
        pile.put(17 + i, y, STEEL[4])
        pile.put(17 + i, y + 1, STEEL[2])
        pile.put(17 + i, y + 2, STEEL[0])
    pile.outline()
    im.blit(pile, 0, 0)
    return im


def slide_v_x() -> Img:
    A, im, src = ALU, Img(16, 48), slide_v()
    keep = [8, 8, 8, 8, 8, 7, 7, 5, 6, 4, 3, 2]
    for y, n in enumerate(keep):                          # stub at the far end
        im.a[y, 4:4 + n] = src.a[y, 4:4 + n]
        im.put(4 + n - (1 if n < 8 else 0), y, A[0])
    for x in range(4, 12):                                # foot of the near leaf
        top = [43, 42, 42, 41, 42, 43, 44, 44][x - 4]
        im.a[top:48, x] = src.a[top:48, x]
        im.put(x, top, A[5])
        im.put(x, top - 1, A[0])
    bit = Img(16, 48)                                     # a length of rail thrown across the opening
    for k in range(13):
        x, y = 3 + k // 2, 18 + k
        bit.hl(x, y, 4, A[3])
        bit.put(x, y, A[5])
        bit.put(x + 3, y, A[1])
        if 3 <= k <= 8:
            bit.put(x + 1, y, GLINT)
    bit.outline()
    im.blit(bit, 0, 0)
    shard(im, 11, 19)
    shard(im, 2, 34, True)
    shard(im, 10, 36)
    for x, y in ((3, 14), (13, 27), (6, 38), (12, 13)):
        im.put(x, y, SHARD)
        im.put(x + 1, y, SHARD2)
    return im


def gate_v_x() -> Img:
    S, im = STEEL, Img(16, 48)
    src = gate_v()
    im.a[0:5] = src.a[0:5]                                # hinge posts stay in the wall
    im.hl(1, 5, 12, IRON)
    im.a[41:48] = src.a[41:48]
    im.hl(1, 40, 12, S[3])
    im.hl(1, 39, 12, IRON)
    bent = Img(16, 48)
    for pts in ([(2, 5), (3, 11), (6, 16), (5, 21)], [(11, 40), (12, 34), (10, 29), (12, 24)]):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            bent.line(x0, y0, x1, y1, S[3])
            bent.line(x0 + 1, y0, x1 + 1, y1, S[1])
    for x0, y0, x1, y1 in ((8, 10, 13, 13), (7, 17, 14, 18), (2, 27, 8, 25), (3, 35, 9, 37), (2, 31, 7, 33)):   # loose bars
        bent.line(x0, y0, x1, y1, S[4])
        bent.line(x0, y0 + 1, x1, y1 + 1, S[1])
    bent.outline()
    im.blit(bent, 0, 0)
    lock = Img(16, 48)
    lock.ascii([".SS.", "SYYY", "yYkY", "yooo"], {"S": S[4], "Y": AWN[3], "y": AWN[2], "o": AWN[1], "k": INKR[0]}, 9, 20)
    for x, y in ((7, 21), (5, 22), (4, 23), (13, 21), (14, 22)):
        lock.put(x, y, S[5])
        lock.put(x + 1, y, S[2])
    lock.outline()
    im.blit(lock, 0, 0)
    return im


# --------------------------------------------------------------------------
# Lintels.  Same colours as the painted wall caps (cap_cells in mappaint.py).
# --------------------------------------------------------------------------
CAP_TOP, CAP_HI, CAP_LO = rgb("#625969"), rgb("#8f848c"), rgb("#3b3344")


def lintel(w: int, h: int, vertical: bool) -> Img:
    """Pieces for horizontal walls reach 2 px past the opening on both sides, because the painted
    caps beside it end in a dark and a light line there; covered, the wall runs on unbroken."""
    im = Img(w, h, CAP_TOP)
    r = rng(f"lintel{w}x{h}")
    for _ in range(3 * w * h // 256):
        im.put(int(r.integers(2, w - 2)), int(r.integers(3, h - 6)), shade(CAP_TOP, 0.10))
    if vertical:
        im.vl(0, 0, h, CAP_HI)
        im.rect(w - 2, 0, 2, h, CAP_LO)
        im.rect(0, h - 3, w, 3, CAP_LO)
        y = h // 2 - 4                                   # bracket on the lit side
        im.rect(1, y, 3, 8, STEEL[1])
        im.vl(1, y, 7, STEEL[3])
        im.put(2, y + 1, STEEL[4])
        im.put(2, y + 5, STEEL[4])
        im.hl(1, y + 8, 3, CAP_LO)
    else:
        im.rect(0, 0, w, 2, CAP_HI)
        im.rect(0, h - 3, w, 3, CAP_LO)
        cx = w // 2                                      # flat bar, two hooks under it for the room sign
        im.rect(cx - 9, h - 5, 18, 2, STEEL[1])
        im.hl(cx - 9, h - 5, 18, STEEL[2])
        for x in (cx - 7, cx + 5):
            im.put(x, h - 5, STEEL[4])
            im.vl(x, h - 3, 3, STEEL[3])
            im.vl(x + 1, h - 3, 3, STEEL[1])
    return im


KINDS = {"door_slide_h": "slide_h", "door_slide_h2": "slide_h2", "door_metal_h": "metal_h", "door_shutter_h": "shutter_h",
         "door_gate_v": "gate_v", "door_slide_v": "slide_v"}


def all_doors() -> dict[str, Img]:
    out = {}
    g = globals()
    for name, f in KINDS.items():
        out[name] = g[f]()
        out[name + "_crack1"] = g[f + "_c1"]()
        out[name + "_crack2"] = g[f + "_c2"]()
        out[name + "_broken"] = g[f + "_x"]()
    out["door_roller_h"] = shutter_h("")               # the snack shops have theirs written on the wall beside it
    out["lintel_h3"] = lintel(52, 16, False)
    out["lintel_h2"] = lintel(36, 16, False)
    out["lintel_v3"] = lintel(16, 48, True)
    return out
