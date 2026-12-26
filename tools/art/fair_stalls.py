"""Stalls of the fair, a food truck, games, the stand on the field, and what a fire leaves of a stall and of a tent.

The three stalls and the truck have an empty board: campusdress puts the words on it through data.signs. BOARD tells how many px
over the foot line its middle is (the view only finds the stall when that is less than 40).
"""
from __future__ import annotations

import math

from place_kit import (AWN, INKR, LEAF, ORG, PIECES, PLASTER, RED, SKY, STEEL, STONE, TILE, TRACK, VIO, WHITE, WOOD, Cv, add, box, leaves, leg, lerp_c, mug, np,
                       plate, ring, rng, shade)

BOARD = 34


def shell(w: int, h: int, cloth, c1, c2) -> Cv:
    """Posts, shaded inside, counter with a cloth, striped roof, empty board. The goods go between."""
    s = Cv(w, h)
    s.rect(3, 12, w - 6, 22, shade(cloth, -0.55))
    s.rect(3, 12, w - 6, 9, shade(cloth, -0.68))
    for x in (2, w - 4):
        s.rect(x, 10, 2, h - 10, STEEL[4])
        s.vl(x + 1, 10, h - 10, STEEL[2])
    return s


def front(s: Cv, cloth, top=WOOD[4], y: int = 33) -> None:
    t = Cv(s.ow, s.oh)
    box(t, 3, s.oh, s.ow - 6, 4, s.oh - y - 4, top, cloth)
    for x in range(8, s.ow - 6, 7):
        t.vl(x, y + 5, s.oh - y - 7, shade(cloth, -0.2))
        t.vl(x + 1, y + 5, s.oh - y - 7, shade(cloth, 0.10))
    s.lay(t)


def roof(s: Cv, c1, c2, trim, step: int = 7) -> None:
    r, w = Cv(s.ow, s.oh), s.ow
    for i in range(w):
        k = c1 if (i // step) % 2 == 0 else c2
        for y in range(0, 7):
            if y >= 2 or 2 <= i < w - 2:
                r.put(i, y, shade(k, 0.35) if y == 0 else k)
    m = s.oh - BOARD
    r.rect(1, m - 7, w - 2, 14, WHITE)                     # the board, 12 px letters fit on it
    r.hl(1, m - 7, w - 2, trim)
    r.hl(1, m + 6, w - 2, trim)
    r.vl(1, m - 7, 14, trim)
    r.vl(w - 2, m - 7, 14, trim)
    r.hl(2, m + 5, w - 4, PLASTER[2])
    s.lay(r)


def food_stall() -> None:
    s = shell(52, 48, RED[2], WHITE, RED[3])
    front(s, RED[2], STEEL[4])
    g = Cv(52, 48)
    g.disc(14, 32, 8, 2.6, INKR[1])                        # wok on a flame, noodles in it
    g.disc(14, 31, 7, 1.8, AWN[2])
    for x in (9, 12, 15, 18):
        g.put(x, 30, AWN[4])
    g.hl(9, 35, 10, ORG[3])
    g.line(22, 30, 26, 27, WOOD[3])
    for i in range(3):                                     # paper bowls, one inside the other
        g.poly([(29, 34 - i * 2), (36, 34 - i * 2), (37, 31 - i * 2), (28, 31 - i * 2)], WHITE if i % 2 else RED[3])
    for i, c in enumerate((AWN[3], ORG[2], TILE[3])):      # packets
        g.rect(39 + i * 3, 27 + i % 2, 3, 7 - i % 2, c)
        g.hl(39 + i * 3, 29, 3, WHITE)
    s.lay(g)
    for x, y in ((12, 25), (13, 23), (16, 24), (17, 22), (12, 22)):        # steam
        s.put(x, y, PLASTER[2])
    roof(s, WHITE, RED[3], RED[2])
    add("food_stall", s)


def drink_stall() -> None:
    s = shell(52, 48, TILE[2], WHITE, TILE[3])
    front(s, TILE[2])
    g = Cv(52, 48)
    for i, c in enumerate((ORG[3], RED[3], LEAF[4])):      # tubs with a tap
        x = 5 + i * 9
        g.rect(x, 24, 8, 10, SKY[5])
        g.rect(x, 26, 8, 7, c)
        g.hl(x + 1, 26, 6, shade(c, 0.4))
        g.rect(x + 1, 22, 6, 2, STEEL[3])
        g.put(x + 3, 33, STEEL[1])
    for k, row in enumerate((3, 2, 1)):                    # a pyramid of lemons
        for i in range(row):
            g.disc(34.5 + k * 2 + i * 4, 32.4 - k * 3, 2, 2, AWN[3])
            g.put(34 + k * 2 + i * 4, 31 - k * 3, AWN[4])
    for i in range(3):
        g.rect(45, 31 - i * 3, 4, 3, WHITE)
        g.hl(45, 33 - i * 3, 4, SKY[4])
    s.lay(g)
    c = Cv(52, 48)                                         # ice box in front
    box(c, 33, 48, 14, 3, 7, WHITE, SKY[3])
    c.hl(35, 44, 9, SKY[5])
    s.lay(c)
    roof(s, WHITE, TILE[3], TILE[1])
    add("drink_stall", s)


def craft_stall() -> None:
    """Clubs and handmade things: soap, bracelets, a clipboard to sign, a jar for coins."""
    s = shell(52, 48, SKY[2], WHITE, SKY[4])
    g = Cv(52, 48)
    for i, c in enumerate((AWN[4], RED[4], TILE[4], SKY[5], AWN[3])):       # cards pinned to a string
        g.rect(5 + i * 9, 22 + (i % 2), 7, 6, c)
        g.hl(6 + i * 9, 24 + (i % 2), 4, shade(c, -0.4))
    s.lay(g)
    front(s, SKY[2])
    g = Cv(52, 48)
    for i, c in enumerate((TILE[4], RED[4], AWN[3], VIO[4], TILE[4], RED[4])):
        g.rect(6 + i % 3 * 6, 34 - i // 3 * 3, 5, 3, c)
        g.hl(6 + i % 3 * 6, 34 - i // 3 * 3, 5, WHITE)
    g.rect(27, 31, 9, 6, WOOD[3])
    g.rect(28, 32, 7, 4, WHITE)
    g.hl(29, 33, 5, INKR[3])
    g.rect(40, 30, 6, 7, SKY[5])
    g.rect(41, 33, 4, 3, AWN[2])
    g.hl(40, 29, 6, STEEL[3])
    s.lay(g)
    roof(s, WHITE, SKY[4], SKY[2], 9)
    add("craft_stall", s)


def plush(s: Cv, x: int, y: int, c) -> None:
    s.disc(x + 2.5, y + 2, 2.6, 2.2, c)
    s.rect(x + 1, y + 4, 4, 4, c)
    s.put(x, y - 1, c)
    s.put(x + 4, y - 1, c)
    s.put(x + 1, y + 2, INKR[1])
    s.put(x + 3, y + 2, INKR[1])
    s.rect(x + 2, y + 5, 2, 2, shade(c, 0.45))


def game_stall() -> None:
    s = shell(52, 48, VIO[1], AWN[3], VIO[2])
    g = Cv(52, 48)
    for i, c in enumerate((RED[4], AWN[3], TILE[4], SKY[4], ORG[4], VIO[4], RED[3])):          # prizes hanging in a row
        plush(g, 5 + i * 6 + (i > 3), 22 + (i % 2), c)
    s.lay(g)
    front(s, VIO[1])
    g = Cv(52, 48)
    for x, c in ((12, RED[3]), (18, AWN[3]), (33, SKY[4])):                # rings on the counter
        ring(g, x, 34.5, 3.4, c, 0.5, 1.2)
    g.rect(40, 31, 3, 5, RED[2])
    g.rect(44, 32, 3, 4, SKY[3])
    s.lay(g)
    for x in (10, 24, 38):                                 # stars sewn on the cloth
        s.put(x, 41, AWN[3])
        s.hl(x - 1, 42, 3, AWN[3])
        s.put(x, 43, AWN[3])
    roof(s, AWN[3], VIO[2], VIO[1])
    add("game_stall", s)


def food_truck() -> None:
    """The blue-white van that sells everything on a stick. Its hatch is open on our side."""
    s = Cv(88, 54)
    c = PLASTER[3]
    s.poly([(2, 8), (62, 8), (62, 46), (2, 46)], c)
    s.poly([(62, 15), (74, 15), (82, 29), (86, 32), (86, 46), (62, 46)], c)
    s.poly([(3, 8), (5, 3), (60, 3), (62, 8)], WHITE)      # roof from above
    s.rect(24, 1, 10, 4, STEEL[3])
    s.hl(24, 1, 10, STEEL[5])
    s.poly([(65, 17), (73, 17), (79, 29), (65, 29)], SKY[1])
    s.line(67, 28, 71, 18, SKY[3])
    s.vl(63, 16, 29, PLASTER[1])
    s.hl(66, 33, 4, INKR[2])
    s.rect(2, 36, 84, 8, SKY[3])
    s.hl(2, 36, 84, SKY[4])
    s.hl(2, 43, 84, SKY[2])
    s.rect(83, 33, 3, 4, AWN[4])
    s.rect(2, 32, 2, 4, RED[2])
    s.rect(1, 44, 86, 3, INKR[2])
    s.rect(9, 23, 46, 12, INKR[1])                         # hatch
    s.rect(10, 24, 44, 5, shade(ORG[0], -0.2))
    for i in range(7):                                     # skewers, a row of bottles
        s.vl(14 + i * 3, 27, 6, WOOD[4])
        s.rect(13 + i * 3, 27, 2, 4, [ORG[1], RED[2], ORG[2]][i % 3])
    for i, k in enumerate((RED[3], AWN[3], TILE[3], RED[2])):
        s.rect(39 + i * 4, 28, 3, 6, k)
        s.hl(39 + i * 4, 27, 3, WHITE)
    a = Cv(88, 54)                                         # shelf, flap with a fringe
    a.rect(7, 34, 50, 3, STEEL[4])
    a.hl(7, 34, 50, STEEL[5])
    s.lay(a)
    a = Cv(88, 54)
    for i in range(52):
        k = WHITE if (i // 6) % 2 else RED[3]
        for y in range(20, 24 + (1 if 1 <= i % 6 <= 4 else 0)):
            a.put(6 + i, y, shade(k, -0.12) if y > 22 else k)
    s.lay(a)
    a = Cv(88, 54)
    m = 54 - 38
    a.rect(6, m - 7, 52, 14, WHITE)
    a.frame(6, m - 7, 52, 14, SKY[2])
    s.lay(a)
    for x in (16, 73):
        s.disc(x, 46, 7, 6, INKR[1])
        s.clear(x - 7, 47, 14, 7)
    w = Cv(88, 54)
    for x in (16, 73):
        w.disc(x, 48, 5.5, 5.5, INKR[1])
        w.disc(x, 48, 3, 3, STEEL[3])
        w.put(x - 1, 47, STEEL[5])
    s.lay(w)
    add("food_truck", s)


# --------------------------------------------------------------------------
# Games, rest, programme
# --------------------------------------------------------------------------
def ring_toss() -> None:
    """Bottles and dolls in rows on a board, some with a ring round the neck."""
    s = Cv(52, 27)
    box(s, 0, 27, 52, 17, 3, TILE[3], TILE[1])
    for x in range(0, 52, 13):
        s.vl(x, 7, 17, TILE[2])
    r = rng("rings")
    for j in range(3):
        g = Cv(52, 27)
        for i in range(6):
            x, y = 4 + i * 8 + (j % 2) * 3, 13 + j * 5
            c = [RED[3], AWN[3], SKY[3], ORG[3], VIO[3], LEAF[4]][int(r.integers(0, 6))]
            g.rect(x, y - 6, 3, 6, c)
            g.vl(x, y - 6, 6, shade(c, 0.35))
            g.put(x + 1, y - 8, c)
            g.put(x + 1, y - 7, WHITE)
            if r.random() < 0.3:
                g.hl(x - 1, y - 2, 5, WHITE)
        s.lay(g)
    add("ring_toss", s)


def dart_wall() -> None:
    s = Cv(46, 44)
    for x in (3, 40):
        s.rect(x, 4, 3, 40, WOOD[2])
        s.vl(x, 4, 40, WOOD[4])
    b = Cv(46, 44)
    b.rect(0, 2, 46, 30, WOOD[4])
    b.frame(0, 2, 46, 30, WOOD[2])
    b.hl(0, 2, 46, WOOD[5])
    r = rng("darts")
    for j in range(4):
        for i in range(7):
            x, y = 6 + i * 5.7, 8 + j * 6.2
            if r.random() < 0.16:                          # hit
                b.put(round(x), round(y), INKR[2])
                b.put(round(x) + 1, round(y) + 1, INKR[2])
                continue
            c = [RED[3], AWN[3], SKY[4], TILE[4], ORG[3], VIO[4]][int(r.integers(0, 6))]
            b.disc(x, y, 2.4, 2.7, c)
            b.put(int(x) - 1, int(y) - 2, WHITE)
            b.put(int(x), int(y) + 2, shade(c, -0.3))
    b.line(37, 26, 41, 23, STEEL[5])                       # a dart that stuck beside them
    b.put(42, 22, RED[2])
    s.lay(b)
    t = Cv(46, 44)
    box(t, 14, 44, 18, 4, 5, WOOD[4], ORG[1])
    t.hl(17, 37, 6, STEEL[4])
    t.hl(24, 36, 5, RED[3])
    s.lay(t)
    add("dart_wall", s)


def parasol_table(name: str, c1, c2) -> None:
    s = Cv(44, 46)
    s.rect(17, 43, 10, 3, STONE[2])
    s.hl(17, 43, 10, STONE[4])
    s.rect(21, 10, 2, 34, STEEL[4])
    for x in (7, 32):                                      # stools
        s.rect(x, 38, 6, 2, c1)
        s.hl(x, 38, 6, shade(c1, 0.3))
        s.vl(x + 1, 40, 5, STEEL[2])
        s.vl(x + 4, 40, 5, STEEL[2])
    t = Cv(44, 46)
    t.disc(22, 33, 12, 3.6, PLASTER[2])
    t.disc(22, 32, 12, 3.4, WHITE)
    mug(t, 15, 33, RED[3], 3, 5)
    mug(t, 26, 32, TILE[3], 3, 5)
    t.rect(19, 31, 5, 2, AWN[3])
    s.lay(t)
    p = Cv(44, 46)
    for i in range(44):
        u = (i + 0.5 - 22) / 22
        y0, y1 = 14 - 13 * math.sqrt(max(0.0, 1 - u * u)), 16 + round(1.5 * abs(math.sin(u * math.pi * 3)))
        k = c1 if int((math.asin(u) / math.pi + 0.5) * 7) % 2 else c2
        for y in range(round(y0), int(y1)):
            p.put(i, y, shade(k, 0.22 if u < -0.2 and y < 9 else -0.18 if y > 13 else 0))
    p.rect(21, -1, 2, 2, STEEL[4])
    s.lay(p)
    add(name, s)


def stand_deck() -> None:
    """The little stage on the field: boards, a skirt in the colours of the school, steps in the middle."""
    s = Cv(112, 56)
    for x in (3, 106):
        s.rect(x, 0, 3, 40, STEEL[3])
        s.vl(x, 0, 40, STEEL[5])
    b = Cv(112, 56)                                        # backdrop
    b.rect(4, 2, 104, 20, TILE[1])
    b.hl(4, 2, 104, TILE[3])
    b.hl(4, 21, 104, AWN[3])
    b.disc(18, 14, 6, 6, ORG[3])
    b.rect(10, 15, 17, 6, TILE[2])
    for i in range(9):
        x = 32 + i * 8
        b.poly([(x, 6), (x + 7, 6), (x + 3.5, 13)], [RED[3], AWN[3], SKY[4], ORG[3], TILE[4]][i % 5])
        b.hl(x, 5, 8, WHITE)
    s.lay(b)
    d = Cv(112, 56)
    box(d, 0, 56, 112, 24, 10, WOOD[3], SKY[2])
    for y in (27, 32, 37, 42):
        d.hl(0, y, 112, WOOD[2])
    for x in range(4, 112, 9):
        d.vl(x, 47, 8, SKY[1])
    for x in range(0, 112, 8):
        d.poly([(x, 46), (x + 8, 46), (x + 4, 51)], AWN[3] if (x // 8) % 2 else WHITE)
    s.lay(d)
    m = Cv(112, 56)                                        # microphone, two boxes, a pot of flowers
    m.vl(56, 26, 12, STEEL[4])
    m.hl(53, 38, 7, INKR[2])
    m.rect(55, 23, 3, 3, INKR[1])
    for x in (8, 94):
        box(m, x, 42, 10, 3, 12, INKR[3], INKR[1])
        ring(m, x + 5, 35, 3, INKR[4])
    s.lay(m)
    f = Cv(112, 56)
    box(f, 46, 56, 20, 5, 4, WOOD[4], WOOD[2])
    s.lay(f)
    add("stand_deck", s)


def fair_pole() -> None:
    s = Cv(10, 64)
    s.rect(1, 61, 8, 3, STONE[2])
    s.hl(1, 61, 8, STONE[4])
    s.rect(4, 0, 2, 61, AWN[1])
    s.vl(4, 0, 61, AWN[3])
    for y in range(7, 60, 9):
        s.hl(4, y, 2, WOOD[1])
    s.poly([(6, 1), (10, 3), (6, 6)], RED[3])
    add("fair_pole", s)


# --------------------------------------------------------------------------
# After the fire
# --------------------------------------------------------------------------
def charred(s: Cv, tag: str, amount: float) -> None:
    """Soot in clusters over whatever is there, a few edges still show what it was."""
    r = rng(tag).random((s.h // 2 + 1, s.w // 2 + 1))
    m = np.repeat(np.repeat(r, 2, 0), 2, 1)[:s.h, :s.w]
    on = s.a[:, :, 3] > 0
    for lim, c in ((amount, INKR[1]), (amount * 0.45, INKR[0]), (amount * 0.12, STONE[1])):
        q = on & (m < lim)
        s.a[q, :3] = c


def burnt() -> None:
    s = Cv(62, 34)                                         # a stall: the counter fell in on one side
    for a in ((3, 34, 2, 6), (58, 34, 61, 14), (2, 6, 20, 13)):
        for k in (0, 1):
            s.line(a[0] + k, a[1], a[2] + k, a[3], STEEL[2 - k])
    b = Cv(62, 34)
    b.poly([(2, 20), (26, 21), (38, 29), (60, 26), (60, 34), (2, 34)], INKR[2])
    b.poly([(2, 18), (26, 19), (38, 27), (60, 23), (60, 27), (38, 31), (26, 23), (2, 22)], WOOD[1])
    b.line(2, 18, 26, 19, INKR[4])
    b.line(39, 27, 59, 23, INKR[4])
    for x in range(6, 58, 7):
        b.vl(x, 26, 8, INKR[0])
    b.rect(8, 27, 6, 4, RED[1])                            # a corner of the cloth
    charred(b, "stall", 0.42)
    s.lay(b)
    p = Cv(62, 34)
    for x, y, w, h, c in ((13, 34, 14, 3, INKR[3]), (34, 34, 18, 3, INKR[2]), (22, 32, 8, 2, STONE[1])):
        p.rect(x, y - h, w, h, c)
        p.hl(x + 1, y - h, w - 3, STONE[2])
    s.lay(p)
    for x, y in ((18, 31), (41, 31), (47, 30), (29, 26)):  # it still glows somewhere
        s.put(x, y, ORG[1])
        s.put(x + 1, y, RED[2])
    add("stall_burnt", s)

    s = Cv(52, 46)                                         # a tent: bent poles, rags of the roof
    for a in ((4, 46, 5, 12), (47, 46, 43, 16), (5, 12, 24, 5), (24, 5, 43, 16)):
        for k in (0, 1):
            s.line(a[0] + k, a[1], a[2] + k, a[3], STEEL[1 + k])
    r = Cv(52, 46)
    r.poly([(5, 12), (22, 6), (20, 15), (15, 13), (14, 22), (9, 17), (6, 25)], INKR[2])
    r.poly([(34, 11), (43, 16), (42, 26), (38, 20), (35, 23)], INKR[2])
    r.poly([(16, 9), (22, 7), (20, 13)], RED[1])
    charred(r, "tent", 0.30)
    s.lay(r)
    b = Cv(52, 46)
    b.poly([(6, 34), (24, 35), (46, 38), (46, 46), (6, 46)], INKR[2])
    b.poly([(6, 32), (24, 33), (46, 36), (46, 40), (24, 37), (6, 36)], WOOD[1])
    b.line(6, 32, 24, 33, INKR[4])
    b.line(25, 33, 45, 36, INKR[4])
    b.rect(30, 39, 8, 5, RED[1])
    charred(b, "tent counter", 0.42)
    b.rect(12, 29, 10, 4, INKR[1])                         # the grill is what is left
    b.hl(12, 29, 10, STEEL[2])
    s.lay(b)
    for x, y in ((15, 41), (27, 43), (38, 41)):
        s.put(x, y, ORG[1])
        s.put(x + 1, y, RED[2])
    add("tent_burnt", s)


def draw() -> None:
    for f in (food_stall, drink_stall, game_stall, craft_stall, food_truck, ring_toss, dart_wall, stand_deck, fair_pole, burnt):
        f()
    parasol_table("parasol_a", RED[3], WHITE)
    parasol_table("parasol_b", SKY[3], AWN[4])
