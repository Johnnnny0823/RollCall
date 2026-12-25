"""What the outbreak leaves behind, the fire box, barricades, and the new things in the bag."""
from __future__ import annotations

import math

from place_kit import (AWN, DENIM, INKR, LEAF, ORG, PLASTER, RED, SKY, STEEL, STONE, TILE, VIO, WHITE, WOOD, Cv, add, bar, box, leg, lerp_c, np, plate, ring,
                       rng, shade, sheet)
from place_rooms import GREEN, LAMI, desk_chair

DRY, WET, LIT = RED[0], RED[1], lerp_c(RED[1], RED[2], 0.55)


# --------------------------------------------------------------------------
# Flat on the floor: no outline, only the colours of the thing itself
# --------------------------------------------------------------------------
def pool(s: Cv, blobs, tag: str) -> None:
    """Dried rim, darker middle, a wet glint on the side of the light."""
    h, w = s.h, s.w
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.full((h, w), 9.0, np.float32)
    for cx, cy, rx, ry in blobs:
        d = np.minimum(d, ((xx + 0.5 - cx - s.p) / rx) ** 2 + ((yy + 0.5 - cy - s.p) / ry) ** 2)
    n = rng(tag).random((h, w)) * 0.22
    m = d + n < 1.05
    for q, c in ((m, DRY), (d + n < 0.72, WET)):
        s.a[q, :3], s.a[q, 3] = c, 255
    for cx, cy, rx, ry in blobs[:2]:
        if rx > 4:
            s.hl(round(cx - rx * 0.5), round(cy - ry * 0.45), max(2, round(rx * 0.5)), LIT)
            s.put(round(cx - rx * 0.62), round(cy - ry * 0.2), LIT)


def drops(s: Cv, pts) -> None:
    for x, y, k in pts:
        s.rect(x, y, k, max(1, k - 1), WET if k > 1 else DRY)
        if k > 2:
            s.put(x, y, DRY)
            s.put(x + k - 1, y + k - 2, DRY)


def blood() -> None:
    s = Cv(24, 16)                                         # a pool
    pool(s, [(11, 8, 9, 5), (16, 10, 6, 4), (5, 10, 4, 3)], "ba")
    drops(s, [(20, 3, 2), (1, 4, 1), (22, 6, 1), (3, 14, 2)])
    add("blood_a", s, kind="flat", ink=False)
    s = Cv(34, 18)                                         # thrown in an arc
    pool(s, [(7, 12, 5.5, 3.6), (14, 9, 3.4, 2.2), (20, 7, 2.4, 1.6)], "bb")
    drops(s, [(23, 5, 3), (27, 3, 2), (30, 2, 2), (33, 1, 1), (12, 14, 2), (17, 12, 2), (22, 10, 1), (25, 8, 1), (2, 6, 2), (9, 5, 1), (29, 6, 1)])
    add("blood_b", s, kind="flat", ink=False)
    s = Cv(40, 20)                                         # somebody lay here, got up and walked
    pool(s, [(14, 9, 11, 6), (22, 12, 7, 4), (6, 7, 4, 3)], "bc")
    for x, y in ((30, 13), (35, 9)):                       # shoe prints
        s.rect(x, y, 4, 2, WET)
        s.hl(x + 1, y + 2, 3, DRY)
        s.put(x - 1, y + 1, DRY)
        s.rect(x - 3 if x == 30 else x + 4, y, 1, 2, DRY)
    s.line(9, 6, 18, 5, DRY)
    s.line(12, 11, 20, 12, DRY)
    drops(s, [(2, 14, 2), (27, 5, 2), (38, 5, 1)])
    add("blood_c", s, kind="flat", ink=False)

    s = Cv(62, 14)
    r = rng("drag")
    for y, x0, x1, c in ((3, 4, 48, DRY), (4, 2, 55, WET), (5, 6, 58, WET), (6, 10, 40, DRY), (8, 3, 44, DRY), (9, 1, 52, WET), (10, 8, 60, DRY)):
        x = x0
        while x < x1:                                      # runs dry towards the right
            k = int(r.integers(4, 14)) if x < x0 + (x1 - x0) * 0.55 else int(r.integers(2, 6))
            s.hl(x, y, min(k, x1 - x), c)
            x += k + int(r.integers(0, 2 if x < x0 + (x1 - x0) * 0.5 else 5))
    pool(s, [(5, 7, 5, 4.6)], "dm")
    for i in range(4):                                     # fingers tried to hold on
        s.line(30 + i, 11 + (i % 2), 37 + i * 2, 11 + (i % 2), DRY)
    add("drag_mark", s, kind="flat", ink=False)


def page(s: Cv, x: float, y: float, ang: float, c, line, tag: str, w: int = 9, h: int = 6) -> None:
    """A sheet lying at an angle, with its thin shade on the lower right."""
    co, si = math.cos(ang), math.sin(ang)
    at = lambda u, v: (x + u * co - v * si, y + (u * si + v * co) * 0.8)
    pts = [at(-w / 2, -h / 2), at(w / 2, -h / 2), at(w / 2, h / 2), at(-w / 2, h / 2)]
    s.poly([(a + 1, b + 1) for a, b in pts], PLASTER[0])
    s.poly(pts, c)
    for j in range(-h // 2 + 2, h // 2, 2):
        a, b = at(-w / 2 + 1.5, j), at(w / 2 - 2.5, j)
        s.line(round(a[0]), round(a[1]), round(b[0]), round(b[1]), line)


def papers() -> None:
    s = Cv(28, 16)
    page(s, 7, 6, 0.3, WHITE, SKY[4], "a")
    page(s, 17, 9, -0.5, PLASTER[3], INKR[4], "b")
    page(s, 23, 4, 1.1, WHITE, RED[4], "c", 7, 5)
    s.disc(10.5, 13, 2, 1.7, PLASTER[3])                   # crumpled
    s.put(10, 12, WHITE)
    s.put(11, 14, PLASTER[1])
    add("papers_a", s, kind="flat", ink=False)
    s = Cv(36, 20)
    page(s, 7, 12, -0.35, WHITE, SKY[4], "d")
    page(s, 13, 6, 0.2, AWN[4], ORG[1], "e", 8, 6)         # festival leaflets
    page(s, 20, 13, 0.9, WHITE, SKY[4], "f")
    page(s, 28, 7, -0.15, PLASTER[3], INKR[4], "g", 10, 7)
    page(s, 31, 15, 0.5, AWN[4], ORG[1], "h", 8, 6)
    s.rect(24, 12, 3, 2, STONE[2])                         # footprint on one of them
    s.put(27, 13, STONE[2])
    s.rect(27, 6, 3, 1, STONE[3])
    add("papers_b", s, kind="flat", ink=False)


def glass_bits() -> None:
    s = Cv(30, 15)
    r = rng("glass floor")
    for x, y, k in ((6, 6, 4), (14, 9, 5), (21, 5, 3), (24, 11, 4), (10, 12, 3), (17, 3, 3)):
        a = r.random() * 6
        pts = [(x + k * math.cos(a + q), y + k * 0.7 * math.sin(a + q)) for q in (0, 1.9, 3.7)]
        s.poly([(u + 1, v + 1) for u, v in pts], SKY[2])
        s.poly(pts, SKY[4])
        s.line(round(pts[0][0]), round(pts[0][1]), round(pts[1][0]), round(pts[1][1]), STEEL[5])
    for _ in range(26):
        x, y = int(r.integers(0, 30)), int(r.integers(0, 15))
        if ((x - 15) / 15) ** 2 + ((y - 7) / 7.5) ** 2 < 1 and not s.at(x, y)[3]:
            s.put(x, y, [SKY[5], SKY[4], STEEL[5], SKY[3]][int(r.integers(0, 4))])
    add("glass_bits", s, kind="flat", ink=False)


# --------------------------------------------------------------------------
# Lost things
# --------------------------------------------------------------------------
def lost() -> None:
    s = Cv(20, 14)                                         # a school bag, spilled
    b = Cv(20, 14)
    b.poly([(1, 5), (4, 1), (11, 0), (14, 4), (14, 12), (2, 12)], DENIM[2])
    b.line(1, 5, 4, 1, DENIM[4])
    b.hl(4, 1, 7, DENIM[4])
    b.rect(4, 6, 8, 5, DENIM[1])
    b.hl(4, 6, 8, DENIM[3])
    b.hl(6, 7, 3, AWN[3])                                  # zip
    b.vl(13, 5, 7, DENIM[0])
    b.line(2, 2, 0, 9, INKR[2])
    b.rect(11, 3, 3, 3, INKR[1])
    s.lay(b)
    t = Cv(20, 14)
    t.poly([(12, 9), (18, 8), (19, 12), (13, 13)], WHITE)
    t.line(14, 10, 17, 10, SKY[3])
    s.lay(t)
    s.rect(15, 5, 2, 2, RED[3])                            # charm
    s.put(16, 7, AWN[3])
    add("bag_lost", s, 9)

    s = Cv(11, 7)                                          # canvas shoe on its side
    s.poly([(0, 1), (4, 0), (6, 2), (10, 3), (10, 5), (0, 5)], RED[2])
    s.hl(1, 1, 3, INKR[1])
    s.hl(1, 2, 4, RED[3])
    s.put(5, 3, WHITE)
    s.put(7, 3, WHITE)
    s.hl(0, 5, 11, WHITE)
    s.hl(0, 6, 10, PLASTER[1])
    s.put(9, 4, WHITE)
    s.line(4, 1, 6, 0, WHITE)                              # lace
    add("shoe_lost", s, 5)

    for name in ("phone_lost", "phone_lost_on"):
        on = name.endswith("_on")
        s = Cv(9, 6)
        s.ascii([".kkkkkkk", ".kggggSk", "kggggkk.", "kggggkk.", "jjjjjjj."], {"k": INKR[2], "j": INKR[4], "S": STEEL[3], "g": SKY[4] if on else INKR[1]}, 0, 0)
        if on:
            s.hl(2, 1, 3, SKY[5])
            s.rect(2, 2, 2, 1, WHITE)
            s.put(1, 3, TILE[3])                           # somebody is calling
            s.put(4, 3, RED[3])
        else:
            s.line(2, 3, 4, 1, STEEL[1])                   # cracked
            s.put(4, 2, STEEL[1])
        add(name, s, 4)


# --------------------------------------------------------------------------
# Barricades
# --------------------------------------------------------------------------
def desk_up(s: Cv, x: int, y: int) -> None:
    """School desk standing the right way, y = foot row."""
    leg(s, x, y, 9, GREEN)
    leg(s, x + 18, y, 9, GREEN)
    s.hl(x + 2, y - 4, 16, GREEN)
    s.rect(x, y - 17, 20, 6, WOOD[4])
    s.hl(x, y - 17, 20, WOOD[5])
    s.rect(x, y - 11, 20, 3, WOOD[2])
    s.hl(x, y - 9, 20, WOOD[1])


def desk_side(s: Cv, x: int, y: int) -> None:
    """Tipped forward: the top faces us, legs point away behind it."""
    for k in (3, 15):
        s.rect(x + k, y - 17, 2, 4, GREEN)
        s.vl(x + k, y - 17, 4, shade(GREEN, 0.35))
    s.rect(x, y - 13, 20, 13, WOOD[4])
    s.hl(x, y - 13, 20, WOOD[5])
    s.vl(x, y - 13, 13, WOOD[5])
    s.vl(x + 19, y - 13, 13, WOOD[2])
    s.hl(x, y - 1, 20, WOOD[2])
    s.hl(x + 3, y - 10, 14, shade(WOOD[4], -0.15))


def chair_down(s: Cv, x: int, y: int) -> None:
    """Upside down on top of something, legs in the air."""
    for k in (0, 9):
        s.rect(x + k, y - 13, 2, 8, GREEN)
        s.vl(x + k, y - 13, 8, shade(GREEN, 0.35))
    s.hl(x, y - 9, 11, GREEN)
    s.rect(x - 1, y - 5, 13, 4, WOOD[3])
    s.hl(x - 1, y - 5, 13, WOOD[5])
    s.hl(x - 1, y - 2, 13, WOOD[1])


def barricades() -> None:
    s = Cv(56, 38)
    for f, x, y in ((desk_up, 3, 30), (desk_up, 31, 29)):
        t = Cv(56, 38)
        f(t, x, y)
        s.lay(t)
    t = Cv(56, 38)
    chair_down(t, 9, 16)
    s.lay(t)
    t = Cv(56, 38)
    chair_down(t, 38, 14)
    s.lay(t)
    t = Cv(56, 38)                                         # broom pushed through
    t.line(20, 21, 46, 6, WOOD[4])
    t.line(20, 22, 46, 7, WOOD[2])
    s.lay(t)
    for f, x, y in ((desk_side, 0, 38), (desk_side, 33, 37)):
        t = Cv(56, 38)
        f(t, x, y)
        s.lay(t)
    t = Cv(56, 38)
    desk_chair(t, 20, 38)
    s.lay(t)
    s.rect(37, 28, 8, 5, WHITE)                            # "do not open"
    s.line(38, 29, 43, 31, RED[2])
    s.line(43, 29, 38, 31, RED[2])
    s.line(6, 29, 9, 33, WOOD[1])                          # scratches
    s.line(8, 28, 11, 33, WOOD[1])
    add("barricade_a", s)

    s = Cv(56, 38)
    t = Cv(56, 38)                                         # steel cabinet on its back, bent door
    c = STEEL[3]
    box(t, 1, 33, 40, 9, 14, STEEL[4], c)
    t.rect(4, 21, 16, 10, shade(c, -0.12))
    t.frame(4, 21, 16, 10, STEEL[1])
    t.frame(21, 21, 17, 10, STEEL[1])
    t.rect(17, 25, 2, 3, STEEL[5])
    t.rect(23, 25, 2, 3, STEEL[5])
    t.line(28, 23, 33, 28, STEEL[1])
    t.line(29, 23, 34, 28, STEEL[5])
    s.lay(t)
    t = Cv(56, 38)                                         # table top leaning
    t.poly([(33, 5), (52, 2), (55, 33), (39, 37)], LAMI)
    t.line(33, 5, 52, 2, shade(LAMI, 0.5))
    t.line(33, 5, 39, 36, shade(LAMI, 0.3))
    t.line(52, 2, 55, 33, WOOD[2])
    t.line(51, 3, 54, 33, WOOD[3])
    t.line(39, 36, 54, 32, WOOD[2])
    s.lay(t)
    t = Cv(56, 38)                                         # mattress from the clinic folded over the cabinet
    t.poly([(4, 3), (24, 2), (27, 9), (26, 16), (3, 17), (2, 9)], WHITE)
    t.line(4, 3, 24, 2, STEEL[5])
    t.line(3, 16, 26, 15, PLASTER[1])
    for k in range(7, 25, 6):
        t.line(k, 4, k + 1, 15, TILE[4])
    s.lay(t)
    t = Cv(56, 38)                                         # stack of books, chair thrown in front
    for j, k in enumerate((RED[2], SKY[3], AWN[2])):
        t.rect(29 + j % 2, 12 - j * 3, 9, 3, k)
        t.hl(29 + j % 2, 12 - j * 3, 9, shade(k, 0.35))
    s.lay(t)
    t = Cv(56, 38)
    t.disc(8, 32, 5, 5, ORG[2])                            # canteen stool wedged in front
    t.disc(8, 32, 3.4, 3.4, ORG[1])
    t.rect(13, 31, 12, 3, STEEL[2])
    t.hl(13, 31, 12, STEEL[4])
    t.rect(25, 27, 2, 10, STEEL[1])
    t.vl(25, 27, 10, STEEL[3])
    s.lay(t)
    s.line(44, 12, 47, 25, shade(LAMI, -0.3))              # hand marks
    s.line(46, 11, 49, 23, shade(LAMI, -0.3))
    s.line(42, 14, 45, 24, WET)
    add("barricade_b", s)


def trolley_fallen() -> None:
    s = Cv(32, 25)
    s.poly([(3, 9), (24, 5), (27, 18), (6, 22)], STEEL[2])                 # seen from below, wheels in the air
    s.poly([(5, 11), (22, 8), (24, 16), (8, 19)], STEEL[1])
    s.line(3, 9, 24, 5, STEEL[5])
    s.line(3, 9, 6, 22, STEEL[4])
    s.line(11, 8, 13, 20, STEEL[3])
    s.line(18, 7, 20, 19, STEEL[3])
    for x, y in ((3, 6), (22, 2), (8, 23), (27, 20)):
        w = Cv(32, 25)
        w.disc(x + 1.5, y, 2.6, 2.6, INKR[1])
        w.put(x + 1, y - 1, STEEL[4])
        s.lay(w)
    s.line(26, 8, 31, 14, STEEL[4])                        # push bar
    s.line(27, 17, 31, 14, STEEL[2])
    s.rect(29, 13, 3, 3, RED[2])
    for x, y, c in ((13, 22, WHITE), (18, 23, TILE[3]), (1, 18, AWN[3])):  # what was on it
        t = Cv(32, 25)
        t.rect(x, y - 1, 5, 3, c)
        t.hl(x, y - 1, 5, shade(c, 0.35))
        s.lay(t)
    add("trolley_fallen", s)


def cone() -> None:
    s = Cv(14, 18)
    s.rect(1, 14, 13, 4, ORG[1])
    s.hl(1, 14, 13, ORG[3])
    s.hl(1, 17, 13, ORG[0])
    s.poly([(6, 0), (8, 0), (12, 15), (2, 15)], ORG[2])
    s.line(6, 1, 3, 14, ORG[3])
    s.line(8, 1, 11, 14, ORG[1])
    s.poly([(5, 5), (9, 5), (10, 9), (4, 9)], WHITE)
    s.line(9, 5, 10, 9, PLASTER[1])
    s.hl(5, 0, 4, INKR[2])
    s.line(5, 11, 7, 12, INKR[2])                          # tyre mark
    add("cone", s)


def fire_box() -> None:
    for name in ("fire_box", "fire_box_on"):
        on = name.endswith("_on")
        s = Cv(16, 22)
        s.rect(6, 0, 4, 3, RED[4] if on else RED[1])       # lamp
        s.hl(6, 0, 4, AWN[4] if on else RED[2])
        if on:
            s.put(7, 1, WHITE)
            s.put(8, 1, WHITE)
        plate(s, 1, 3, 14, 18, RED[2], 0.3, -0.35)
        s.disc(8, 8.5, 3.6, 3.6, RED[1])                   # bell
        s.disc(8, 8.5, 2.8, 2.8, STEEL[3])
        s.disc(7.4, 7.9, 1.4, 1.4, STEEL[5])
        s.rect(4, 14, 8, 5, INKR[1])                       # glass with the button behind it
        s.rect(5, 15, 6, 3, SKY[4])
        s.rect(7, 15, 2, 2, RED[3])
        s.put(5, 17, SKY[5])
        s.put(2, 4, RED[0])
        s.put(13, 19, RED[0])
        s.line(12, 5, 13, 7, RED[4])
        if on:                                             # glass pushed in
            s.line(5, 15, 7, 17, INKR[1])
            s.line(10, 15, 9, 17, INKR[1])
            s.put(4, 19, SKY[5])
        add(name, s, kind="wall", up=8)


# --------------------------------------------------------------------------
# Things
# --------------------------------------------------------------------------
KEY = {"T": STEEL[5], "S": STEEL[4], "s": STEEL[3], "d": STEEL[2], "B": SKY[4], "b": SKY[3], "c": SKY[2], "O": ORG[3], "a": ORG[2], "A": ORG[1], "K": INKR[1],
       "V": AWN[4], "Y": AWN[3], "y": AWN[2]}
PICK_WRENCH = ["TSSs....", "Ss......", "Ss......", ".Ss.....", ".Ss.....", ".Ss.....", "..Ss....", "..Ss....", "..Ss....", "...Ss...", "...Ss...", "...Ss...", "....Ss..",
               "....Ss..", "....Ss..", ".....Ss.", ".....Ss.", ".....Kd."]
PICK_HOOK = [".TSs..", ".S.Ss.", "....s.", "...Ss.", "...S..", "...S..", "...S..", "...S..", "...S..", "..BBb.", "..Bbc.", "..Bbc.", "..Bbc.", "..Bbc.", "..Bbc.",
             "..Bbc.", "..BKc.", "..bcc."]
PICK_RAKE = [".....T..", "....SS..", "....Ss..", ".....Ss.", "....SS..", "....Ss..", "...SS...", "...Ss...", "...S....", "..OOa...", "..Oaa...", "..OaA...", ".OaA....",
             ".OaA....", ".OaA....", "OaA.....", "OKA.....", "aAA....."]


def sliver(s: Cv, x0, y0, x1, y1, tones) -> None:
    """Thin steel rod, lit above."""
    s.line(x0, y0, x1, y1, tones[0])
    s.line(x0, y0 + 1, x1, y1 + 1, tones[1])


def shell(s: Cv, x: int, y: int, k: int) -> None:
    """Hard shell of a shin guard: k = 2 for the bag icon, 1 for the floor."""
    if k == 2:
        s.poly([(x + 2, y + 1), (x + 5, y), (x + 13, y), (x + 16, y + 1), (x + 17, y + 6), (x + 14, y + 17), (x + 11, y + 19), (x + 7, y + 19), (x + 4, y + 17), (x + 1, y + 6)], SKY[3])
        s.poly([(x + 11, y), (x + 13, y), (x + 16, y + 1), (x + 17, y + 6), (x + 14, y + 17), (x + 11, y + 19)], SKY[2])
        s.poly([(x + 4, y + 2), (x + 6, y + 2), (x + 6, y + 15), (x + 5, y + 14), (x + 3, y + 6)], SKY[5])
        s.poly([(x + 7, y + 3), (x + 11, y + 3), (x + 10, y + 16), (x + 8, y + 16)], SKY[4])
        s.hl(x + 5, y, 8, SKY[5])
        for j in range(4):                                 # air slots
            s.hl(x + 7, y + 4 + j * 3, 4, SKY[1])
    else:
        s.poly([(x + 1, y), (x + 10, y), (x + 11, y + 3), (x + 9, y + 7), (x + 2, y + 7), (x, y + 3)], SKY[3])
        s.hl(x + 1, y, 9, SKY[5])
        s.rect(x + 2, y + 2, 2, 3, SKY[4])
        s.vl(x + 5, y + 2, 4, SKY[2])
        s.vl(x + 7, y + 2, 4, SKY[2])
        s.vl(x + 10, y + 2, 3, SKY[2])


def things() -> None:
    s = Cv(24, 24)                                         # a hook, a rake and a tension wrench on a ring of wire
    a = Cv(24, 24)
    a.ascii(PICK_WRENCH, KEY, 2, 2)
    s.lay(a)
    a = Cv(24, 24)
    a.ascii(PICK_HOOK, KEY, 7, 2)
    s.lay(a)
    a = Cv(24, 24)
    a.ascii(PICK_RAKE, KEY, 14, 2)
    s.lay(a)
    a = Cv(24, 24)
    ring(a, 12, 19, 3.4, STEEL[4], 0.8, 1.2)
    s.lay(a)
    add("item_pick", s, 12, 24, "icon")

    s = Cv(24, 24)
    a = Cv(24, 24)                                         # strap behind it
    a.rect(0, 10, 24, 4, INKR[3])
    a.hl(0, 10, 24, INKR[4])
    a.rect(1, 13, 3, 1, INKR[1])
    a.clear(-6, 0, 8, 24)
    a.clear(22, 0, 8, 24)
    s.lay(a)
    a = Cv(24, 24)
    shell(a, 3, 2, 2)
    s.lay(a)
    for x, y in ((6, 6), (17, 6), (8, 17), (15, 17)):
        s.put(x, y, INKR[1])
    s.line(15, 9, 17, 11, SKY[4])                          # stud marks
    add("item_plate", s, 12, 24, "icon")

    s = Cv(24, 24)                                         # the box at home
    lid, c = ORG[2], lerp_c(SKY[2], STEEL[1], 0.4)
    a = Cv(24, 24)
    a.rect(3, 2, 18, 7, lid)
    a.frame(3, 2, 18, 7, shade(lid, 0.3))
    a.frame(5, 4, 14, 3, shade(lid, -0.25))
    s.lay(a)
    a = Cv(24, 24)
    a.rect(2, 9, 20, 4, INKR[1])
    a.rect(4, 7, 5, 5, WOOD[4])
    a.vl(6, 7, 5, WOOD[2])
    a.rect(10, 8, 5, 4, SKY[4])
    a.hl(10, 8, 5, SKY[5])
    a.disc(17.5, 10, 2.6, 2.4, STEEL[4])
    a.put(17, 9, WOOD[1])
    a.rect(2, 12, 20, 9, c)
    a.hl(2, 12, 20, shade(c, 0.4))
    a.vl(2, 13, 8, shade(c, 0.2))
    a.vl(21, 13, 8, shade(c, -0.3))
    a.hl(2, 20, 20, shade(c, -0.35))
    a.rect(7, 15, 10, 4, AWN[4])
    a.hl(8, 17, 7, INKR[3])
    s.lay(a)
    for x in (4, 18):
        s.rect(x, 11, 2, 4, STEEL[4])
        s.hl(x, 14, 2, STEEL[1])
    add("item_stash", s, 12, 24, "icon")

    s = Cv(15, 9)
    a = Cv(15, 9)
    a.line(0, 7, 4, 5, SKY[3])
    a.line(0, 8, 4, 6, SKY[2])
    sliver(a, 5, 5, 12, 1, (STEEL[5], STEEL[2]))
    a.put(13, 2, STEEL[4])
    s.lay(a)
    a = Cv(15, 9)
    sliver(a, 2, 2, 8, 5, (STEEL[5], STEEL[2]))
    a.line(9, 6, 13, 8, ORG[3])
    a.line(9, 7, 12, 8, ORG[1])
    s.lay(a)
    add("thing_pick", s)

    s = Cv(14, 10)
    a = Cv(14, 10)
    a.rect(0, 5, 14, 2, INKR[3])
    s.lay(a)
    a = Cv(14, 10)
    shell(a, 1, 1, 1)
    s.lay(a)
    add("thing_plate", s)


def draw() -> None:
    for f in (blood, papers, glass_bits, lost, barricades, trolley_fallen, cone, fire_box, things):
        f()
