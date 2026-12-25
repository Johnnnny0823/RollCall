"""Streets, vehicles, festival tents, stadium, roof terrace."""
from __future__ import annotations

import math

from place_kit import (AWN, DENIM, INKR, LEAF, LED, ORG, PLASTER, RED, SKY, STEEL, STONE, TILE, TRACK, VIO, WHITE, WOOD, Cv, add, bar, box, leaves, leg,
                       lerp_c, mug, plate, ring, rng, shade, sheet, text, tube)

GLASS = SKY[1]
BRONZE = lerp_c(AWN[1], TILE[1], 0.35)


def wheel(s: Cv, cx: float, cy: float, r: float, hub=None) -> None:
    s.disc(cx, cy, r, r, INKR[1])
    ring(s, cx, cy, r, INKR[2], 1, 1)
    s.disc(cx, cy, r * 0.55, r * 0.55, hub or STEEL[3])
    s.disc(cx - 0.4, cy - 0.4, r * 0.3, r * 0.3, STEEL[4])
    s.put(int(cx), int(cy), INKR[2])


# --------------------------------------------------------------------------
# Street furniture
# --------------------------------------------------------------------------
def street_lamp() -> None:
    for name in ("street_lamp", "street_lamp_on"):
        on = name.endswith("_on")
        s = Cv(14, 66)
        c = lerp_c(TILE[1], INKR[2], 0.5)
        s.rect(3, 62, 8, 4, c)
        s.hl(3, 62, 8, shade(c, 0.35))
        s.rect(4, 56, 6, 6, c)
        s.vl(4, 56, 6, shade(c, 0.35))
        s.rect(6, 17, 3, 40, c)
        s.vl(6, 17, 40, shade(c, 0.45))
        s.vl(8, 17, 40, shade(c, -0.3))
        s.hl(5, 30, 5, shade(c, 0.2))
        s.rect(4, 14, 7, 3, c)
        s.hl(4, 14, 7, shade(c, 0.4))
        g = Cv(14, 66)                                     # opal globe under a hat
        t = (AWN[4], AWN[3], WHITE) if on else (PLASTER[2], PLASTER[1], PLASTER[3])
        g.disc(7, 8.5, 6, 6, t[0])
        g.disc(8.2, 9.6, 4.2, 4.2, t[1] if not on else AWN[4])
        g.disc(5.4, 6.8, 2.6, 2.6, t[2])
        if on:
            ring(g, 7, 8.5, 6, AWN[3], 1, 1)
        s.lay(g)
        h = Cv(14, 66)
        h.rect(3, 1, 8, 2, c)
        h.hl(3, 1, 8, shade(c, 0.4))
        h.rect(6, -1, 2, 2, c)
        s.lay(h)
        s.rect(4, 40, 6, 7, AWN[4])                        # "lost cat"
        s.rect(5, 41, 4, 3, WOOD[3])
        s.hl(5, 45, 4, INKR[3])
        add(name, s)


def floodlight() -> None:
    s = Cv(24, 112)
    box(s, 5, 112, 14, 4, 6, STONE[4], STONE[3])
    s.poly([(10, 20), (13, 20), (15, 106), (8, 106)], STEEL[3])
    s.line(10, 20, 8, 105, STEEL[5])
    s.line(13, 20, 15, 105, STEEL[1])
    for y in range(30, 104, 12):
        s.hl(9, y, 6, STEEL[2])
    for y in range(26, 104, 6):                            # rungs
        s.hl(15, y, 3, STEEL[2])
    s.vl(17, 26, 78, STEEL[2])
    s.rect(8, 88, 7, 9, STEEL[4])                          # switch box
    s.hl(8, 88, 7, STEEL[5])
    s.rect(11, 91, 2, 3, RED[2])
    h = Cv(24, 112)
    h.rect(0, 1, 24, 20, STEEL[1])
    h.frame(0, 1, 24, 20, STEEL[3])
    for j in range(3):
        for i in range(4):
            x, y = 1 + i * 6, 2 + j * 6
            h.disc(x + 2.5, y + 2.9, 2.6, 2.6, PLASTER[2] if (i, j) != (2, 1) else INKR[1])
            if (i, j) != (2, 1):                           # one lamp is broken
                h.rect(x + 1, y + 1, 2, 2, WHITE)
                h.put(x + 4, y + 4, PLASTER[1])
    s.lay(h)
    add("floodlight", s)


def bollard() -> None:
    s = Cv(8, 15)
    s.rect(0, 13, 8, 2, STONE[1])
    s.rect(1, 2, 6, 12, STONE[4])
    s.vl(1, 2, 12, STONE[5])
    s.vl(5, 2, 12, STONE[3])
    s.vl(6, 2, 12, STONE[2])
    s.hl(2, 1, 4, STONE[5])
    s.rect(1, 5, 6, 3, AWN[3])
    s.hl(1, 7, 6, AWN[2])
    s.put(5, 11, STONE[1])
    s.put(6, 12, STONE[1])
    add("bollard", s)


def info_map() -> None:
    s = Cv(40, 38)
    for x in (3, 34):
        s.rect(x, 0, 3, 38, WOOD[2])
        s.vl(x, 0, 38, WOOD[4])
        s.vl(x + 2, 0, 38, WOOD[1])
        s.rect(x - 1, 36, 5, 2, STONE[2])
    s.rect(0, 3, 40, 26, WOOD[2])
    s.hl(0, 3, 40, WOOD[4])
    s.rect(2, 5, 36, 22, LEAF[4])
    s.rect(2, 15, 36, 3, PLASTER[4])                       # roads
    s.rect(13, 5, 3, 22, PLASTER[4])
    s.rect(27, 5, 2, 22, PLASTER[4])
    for x, y, w, h, c in ((4, 7, 8, 6, ORG[3]), (17, 7, 9, 6, RED[3]), (4, 20, 8, 5, SKY[2]), (17, 20, 9, 5, VIO[3]), (30, 7, 7, 6, TRACK[3])):
        s.rect(x, y, w, h, c)
        s.hl(x, y + h - 1, w, shade(c, -0.3))
    s.rect(32, 9, 3, 2, LEAF[3])
    s.disc(33, 22, 3, 2.4, SKY[4])
    s.rect(19, 15, 2, 2, RED[2])                           # you are here, rubbed off by fingers
    s.put(20, 14, RED[2])
    s.put(20, 13, RED[2])
    s.put(22, 17, PLASTER[2])
    t = Cv(40, 38)
    t.poly([(-1, 3), (41, 3), (38, 0), (2, 0)], TILE[2])
    t.hl(2, 0, 36, TILE[4])
    s.lay(t)
    s.rect(9, 30, 22, 4, WOOD[3])
    s.hl(9, 30, 22, WOOD[4])
    s.hl(12, 32, 15, WOOD[1])
    add("info_map", s)


def stone_sign() -> None:
    s = Cv(60, 36)
    s.poly([(0, 36), (1, 29), (58, 28), (60, 36)], STONE[1])               # plinth of rough blocks
    s.line(1, 29, 58, 28, STONE[3])
    for x in (13, 29, 44):
        s.vl(x, 30, 6, STONE[0])
    b = Cv(60, 36)
    b.poly([(4, 30), (2, 14), (6, 5), (17, 1), (39, 0), (51, 3), (57, 11), (56, 29)], STONE[3])
    b.poly([(6, 28), (5, 14), (9, 7), (18, 4), (39, 3), (50, 6), (53, 12), (53, 28)], STONE[4])
    b.line(6, 6, 17, 2, STONE[5])
    b.line(17, 2, 39, 1, STONE[5])
    b.line(39, 1, 50, 4, STONE[5])
    b.vl(3, 14, 12, STONE[4])
    b.line(55, 11, 55, 28, STONE[2])
    b.line(52, 27, 7, 28, STONE[3])
    r = rng("rock")
    for _ in range(12):
        x, y = int(r.integers(7, 52)), int(r.integers(5, 27))
        if b.at(x, y)[3]:
            b.hl(x, y, int(r.integers(1, 4)), shade(STONE[4], -0.09))
    b.line(47, 6, 51, 13, STONE[2])                        # a crack, moss under it
    b.line(51, 13, 50, 17, STONE[2])
    s.lay(b)
    for x, h in ((3, 3), (5, 5), (8, 3), (50, 4), (53, 6), (56, 3)):
        s.vl(x, 36 - h, h, LEAF[3])
        s.put(x, 35 - h, LEAF[4])
    s.rect(9, 26, 6, 2, LEAF[2])
    s.rect(11, 25, 3, 1, LEAF[3])
    add("stone_sign", s)


def rail_h() -> None:
    """Granite posts and two steel rails; both ends are cut so that pieces join every 32 px."""
    s = Cv(32, 19)
    for y in (6, 12):
        s.rect(0, y, 32, 2, STEEL[3])
        s.hl(0, y, 32, STEEL[5])
        s.hl(0, y + 2, 32, STEEL[1])
    s.rect(12, 1, 8, 18, STONE[3])
    s.vl(12, 1, 18, STONE[5])
    s.vl(19, 1, 18, STONE[1])
    s.rect(11, 0, 10, 3, STONE[4])
    s.hl(11, 0, 10, STONE[5])
    s.hl(11, 2, 10, STONE[2])
    s.rect(14, 14, 3, 4, LEAF[2])
    s.outline()
    s.clear(-s.p, -s.p, s.p, s.h)
    s.clear(32, -s.p, s.p, s.h)
    add("rail_h", s, ink=False)


def bicycle(s: Cv, x: int, y: int, c, basket: bool = False) -> None:
    """Side view facing left, 26 px long, y = row below the wheels."""
    for wx in (x + 5, x + 20):
        ring(s, wx + 0.5, y - 5.5, 5.5, INKR[1], 1, 1.3)
        ring(s, wx + 0.5, y - 5.5, 4.2, STEEL[3], 1, 0.7)
        s.put(wx, y - 6, STEEL[5])
    lo, hi = shade(c, -0.25), c
    s.line(x + 5, y - 6, x + 8, y - 15, hi)                # fork
    s.line(x + 8, y - 12, x + 16, y - 13, hi)              # frame
    s.line(x + 8, y - 11, x + 12, y - 5, lo)
    s.line(x + 12, y - 5, x + 16, y - 13, hi)
    s.line(x + 12, y - 5, x + 20, y - 6, lo)
    s.line(x + 16, y - 12, x + 20, y - 6, hi)
    s.rect(x + 14, y - 16, 6, 2, INKR[2])                  # saddle
    s.hl(x + 14, y - 16, 5, INKR[4])
    s.put(x + 16, y - 14, STEEL[3])
    s.hl(x + 7, y - 17, 5, STEEL[4])                       # handle bar
    s.rect(x + 11, y - 17, 2, 2, INKR[1])
    s.put(x + 12, y - 4, STEEL[4])
    s.hl(x + 11, y - 3, 3, INKR[1])
    if basket:
        s.rect(x, y - 17, 7, 6, STEEL[2])
        for i in range(0, 7, 2):
            s.vl(x + i, y - 17, 6, STEEL[4])
        s.hl(x, y - 17, 7, STEEL[5])


def bike_row() -> None:
    s = Cv(56, 28)
    for x in range(3, 54, 12):                             # hoops of the rack behind them
        s.vl(x, 13, 11, STEEL[2])
        s.vl(x + 5, 13, 11, STEEL[1])
        s.hl(x, 12, 6, STEEL[4])
    s.hl(1, 24, 54, STEEL[2])
    for x, y, c, basket in ((29, 24, TILE[3], True), (15, 26, AWN[2], False), (1, 28, RED[2], True)):
        b = Cv(56, 28)
        bicycle(b, x, y, c, basket)
        if x == 15:
            b.rect(x + 13, y - 18, 8, 5, WHITE)            # a plastic bag keeps the saddle dry
            b.hl(x + 14, y - 14, 6, PLASTER[2])
        s.lay(b)
    s.vl(21, 23, 3, AWN[3])                                # lock
    s.put(22, 25, AWN[3])
    add("bike_row", s)


# --------------------------------------------------------------------------
# Vehicles
# --------------------------------------------------------------------------
def bus() -> None:
    c, d = PLASTER[4], TILE[2]
    s = Cv(110, 66)
    s.poly([(1, 9), (108, 9), (105, 2), (102, 0), (8, 0), (4, 2)], PLASTER[3])             # roof seen from above
    s.hl(8, 0, 95, WHITE)
    s.rect(24, 1, 22, 6, PLASTER[2])                       # air conditioner
    s.hl(24, 1, 22, WHITE)
    s.hl(24, 6, 22, PLASTER[0])
    s.rect(68, 2, 13, 4, PLASTER[2])
    s.hl(68, 5, 13, PLASTER[0])
    s.rect(1, 9, 108, 49, c)
    s.hl(2, 9, 106, WHITE)
    s.vl(1, 10, 48, PLASTER[2])
    s.vl(108, 10, 48, PLASTER[1])
    s.rect(1, 34, 108, 5, d)                               # stripes
    s.rect(1, 39, 108, 2, AWN[3])
    s.hl(1, 34, 108, TILE[3])
    s.rect(1, 53, 108, 5, PLASTER[1])                      # road dirt
    s.hl(1, 52, 108, PLASTER[2])
    s.rect(4, 13, 99, 19, INKR[2])                         # window band
    for i, x in enumerate((5, 21, 37, 53)):
        s.rect(x, 14, 15, 17, GLASS)
        s.hl(x, 18, 15, SKY[0])
        s.rect(x + 3, 24, 7, 7, INKR[3])                   # seat backs
        s.hl(x + 3, 24, 7, VIO[2])
        s.line(x + 2, 29, x + 11, 15, SKY[2])
        s.line(x + 3, 29, x + 12, 15, SKY[2])
    s.rect(6, 19, 8, 9, WHITE)                             # notice taped inside
    s.hl(7, 21, 6, RED[2])
    s.hl(7, 23, 5, INKR[3])
    s.hl(7, 25, 6, INKR[3])
    s.rect(70, 13, 17, 44, INKR[2])                        # doors, not quite closed
    s.rect(71, 14, 7, 42, GLASS)
    s.rect(80, 14, 6, 42, GLASS)
    s.rect(78, 14, 2, 43, INKR[0])
    for x in (71, 80):
        s.line(x + 1, 28, x + 5, 18, SKY[2])
        s.hl(x, 40, 6, INKR[2])
        s.vl(x + 5, 30, 8, AWN[3])
    s.rect(89, 14, 14, 19, GLASS)                          # driver's window
    s.line(91, 30, 99, 15, SKY[2])
    s.line(92, 30, 100, 15, SKY[2])
    s.rect(104, 13, 5, 23, SKY[2])                         # wind screen from the side
    s.vl(104, 13, 23, INKR[2])
    s.vl(108, 14, 21, SKY[4])
    s.rect(105, 44, 4, 4, AWN[4])                          # head light
    s.vl(108, 44, 4, WHITE)
    s.rect(1, 42, 3, 6, RED[2])                            # tail light
    s.hl(1, 42, 3, RED[4])
    text(s, "環校", 40, 40, TILE[1], 12, 1)                 # the line that goes round the campus
    s.disc(35, 46.5, 3.6, 3.6, AWN[3])
    s.rect(31, 47, 8, 1, c)
    s.rect(31, 49, 8, 2, c)
    s.rect(2, 56, 107, 3, INKR[2])
    for x in (22, 95):
        s.disc(x, 57, 9, 9, INKR[1])
        s.rect(x - 9, 59, 18, 7, INKR[1])
        s.clear(x - 9, 59, 18, 7)
    w = Cv(110, 66)
    for x in (22, 95):
        wheel(w, x, 58.5, 7.4)
    s.lay(w)
    m = Cv(110, 66)                                        # mirror
    m.rect(109, 15, 3, 7, INKR[2])
    m.vl(109, 15, 7, INKR[4])
    s.lay(m)
    for x, y, k in ((7, 44, 6), (5, 46, 7), (8, 48, 3)):                 # scraped along a wall once
        s.hl(x, y, k, PLASTER[1])
    add("bus", s)


def bus_stop() -> None:
    s = Cv(56, 52)
    for x in (4, 46):
        s.rect(x, 8, 3, 44, STEEL[2])
        s.vl(x, 8, 44, STEEL[4])
        s.hl(x - 1, 51, 5, STEEL[1])
    s.rect(7, 13, 39, 25, SKY[4])                          # glass back
    s.poly([(12, 37), (22, 13), (28, 13), (18, 37)], SKY[5])
    s.poly([(31, 37), (41, 13), (43, 13), (33, 37)], SKY[5])
    s.hl(7, 37, 39, STEEL[2])
    s.vl(26, 13, 25, STEEL[3])
    s.rect(9, 16, 11, 15, WHITE)                           # timetable
    s.rect(9, 16, 11, 3, TILE[2])
    for y in (21, 23, 25, 27):
        s.hl(11, y, 7 - (y % 4), INKR[4])
    s.rect(30, 18, 9, 12, AWN[3])                          # poster of the festival, a corner loose
    s.disc(34.5, 23, 3, 3, ORG[2])
    s.hl(31, 28, 6, WHITE)
    s.poly([(36, 17), (40, 17), (40, 21)], SKY[4])
    b = Cv(56, 52)
    b.rect(9, 39, 34, 3, WOOD[4])                          # bench
    b.hl(9, 39, 34, WOOD[5])
    b.rect(9, 42, 34, 2, WOOD[2])
    for x in (12, 37):
        b.rect(x, 44, 3, 7, STEEL[1])
    s.lay(b)
    mug(s, 33, 40, RED[3], 3, 5)
    r = Cv(56, 52)
    r.poly([(2, 0), (48, 0), (51, 8), (-1, 8)], TILE[3])
    r.hl(2, 0, 46, TILE[5])
    r.rect(-1, 8, 52, 4, TILE[1])
    r.hl(-1, 8, 52, TILE[4])
    for x in (12, 25, 38):
        r.line(x, 1, x - 1, 7, TILE[2])
    for x, y in ((18, 4), (31, 2), (43, 5)):               # leaves on the roof
        r.rect(x, y, 2, 1, LEAF[4])
    s.lay(r)
    p = Cv(56, 52)                                         # the sign
    p.rect(51, 10, 2, 42, STEEL[3])
    p.vl(51, 10, 42, STEEL[5])
    p.hl(50, 51, 4, STEEL[1])
    p.disc(51.5, 7.5, 7.5, 7.5, RED[2])
    p.disc(51.5, 7.5, 6.2, 6.2, WHITE)
    s.lay(p)
    s.rect(48, 6, 8, 5, SKY[2])                            # a bus on it
    s.rect(49, 7, 2, 2, WHITE)
    s.rect(52, 7, 2, 2, WHITE)
    s.put(49, 11, INKR[1])
    s.put(54, 11, INKR[1])
    add("bus_stop", s, 28)


def car_a() -> None:
    """Small hatchback of a lecturer, side view, nose to the right."""
    c = lerp_c(TILE[3], PLASTER[3], 0.35)
    s = Cv(58, 38)
    s.poly([(5, 17), (10, 5), (14, 2), (35, 2), (44, 14), (54, 17), (57, 21), (57, 31), (2, 31), (2, 20)], c)
    s.poly([(13, 4), (15, 0), (34, 0), (36, 4)], shade(c, 0.35))            # roof from above
    s.hl(15, 0, 19, WHITE)
    s.poly([(9, 15), (13, 6), (22, 6), (22, 15)], GLASS)
    s.poly([(25, 6), (34, 6), (41, 15), (25, 15)], GLASS)
    s.line(11, 14, 15, 7, SKY[3])
    s.line(27, 14, 31, 7, SKY[3])
    s.line(28, 14, 32, 7, SKY[3])
    s.poly([(34, 7), (40, 14), (36, 14)], STEEL[4])        # sun shade behind the wind screen
    s.hl(3, 17, 52, shade(c, 0.45))
    s.hl(3, 24, 53, shade(c, -0.18))
    s.rect(2, 28, 55, 3, shade(c, -0.35))
    s.vl(23, 5, 24, shade(c, -0.35))                       # door
    s.vl(42, 16, 12, shade(c, -0.3))
    s.hl(25, 19, 4, INKR[2])
    s.rect(54, 20, 3, 4, AWN[4])
    s.rect(2, 19, 3, 5, RED[2])
    s.put(2, 19, RED[4])
    s.rect(0, 27, 5, 3, INKR[2])
    s.rect(54, 27, 4, 3, INKR[2])
    s.line(30, 22, 37, 21, shade(c, 0.5))                  # scratch
    s.line(30, 23, 36, 22, shade(c, -0.4))
    for x in (13, 46):
        s.disc(x, 31, 7, 6.6, INKR[1])
        s.clear(x - 7, 32, 14, 6)
    w = Cv(58, 38)
    for x in (13, 46):
        wheel(w, x, 32, 5.4)
    s.lay(w)
    m = Cv(58, 38)
    m.rect(39, 13, 4, 3, shade(c, 0.2))
    s.lay(m)
    add("car_a", s)


def car_b() -> None:
    """The little blue lorry everybody's uncle drives, loaded with crates."""
    c = SKY[2]
    s = Cv(60, 40)
    g = Cv(60, 40)                                         # load
    for x, y, w, h, k in ((3, 9, 13, 10, WOOD[3]), (17, 6, 14, 13, RED[2]), (6, 2, 10, 7, WOOD[4])):
        box(g, x, y + h, w, 3, h - 3, shade(k, 0.2), k)
        g.hl(x + 1, y + h - 4, w - 2, shade(k, -0.3))
    g.line(2, 16, 17, 4, AWN[3])                           # rope
    g.line(17, 4, 32, 16, AWN[3])
    s.lay(g)
    s.rect(0, 18, 36, 11, c)                               # flat bed
    s.hl(0, 18, 36, SKY[4])
    s.hl(0, 23, 36, SKY[1])
    for x in (8, 17, 26):
        s.vl(x, 19, 10, SKY[1])
        s.vl(x + 1, 19, 10, SKY[3])
    s.poly([(36, 6), (39, 3), (52, 3), (57, 16), (59, 20), (59, 31), (36, 31)], c)          # cab
    s.poly([(38, 5), (40, 1), (51, 1), (53, 5)], SKY[4])
    s.hl(40, 1, 11, SKY[5])
    s.poly([(40, 7), (50, 7), (54, 16), (40, 16)], GLASS)
    s.line(42, 15, 46, 8, SKY[3])
    s.vl(37, 6, 24, SKY[3])
    s.hl(37, 18, 21, SKY[4])
    s.vl(39, 17, 12, SKY[1])
    s.hl(41, 20, 4, INKR[2])
    s.rect(56, 21, 3, 4, AWN[4])
    s.rect(43, 23, 9, 5, WHITE)                            # telephone number painted on the door
    s.hl(44, 25, 7, RED[2])
    s.rect(0, 29, 59, 4, INKR[2])
    s.rect(0, 25, 3, 3, RED[2])
    s.hl(24, 26, 5, ORG[0])                                # rust
    s.hl(26, 27, 4, ORG[0])
    s.rect(57, 29, 3, 3, STEEL[3])
    s.clear(3, 33, 10, 7)
    w = Cv(60, 40)
    for x in (11, 48):
        wheel(w, x, 34, 5.4, WHITE)
    s.lay(w)
    m = Cv(60, 40)
    m.rect(53, 9, 3, 6, INKR[2])
    s.lay(m)
    add("car_b", s)


def car_v() -> None:
    """White saloon from behind, parked nose away from us."""
    c = PLASTER[3]
    s = Cv(34, 58)
    w = Cv(34, 58)
    w.rect(2, 50, 6, 8, INKR[1])
    w.rect(26, 50, 6, 8, INKR[1])
    s.lay(w)
    s.poly([(5, 2), (8, 0), (25, 0), (28, 2), (30, 14), (31, 36), (3, 36), (4, 14)], c)     # bonnet, roof, boot from above
    s.hl(8, 0, 18, WHITE)
    s.line(4, 14, 3, 35, WHITE)
    s.poly([(6, 14), (27, 14), (25, 9), (8, 9)], GLASS)
    s.line(12, 13, 15, 10, SKY[3])
    s.poly([(6, 14), (27, 14), (28, 29), (5, 29)], shade(c, 0.35))
    s.hl(6, 14, 22, WHITE)
    s.poly([(5, 29), (28, 29), (30, 37), (3, 37)], GLASS)  # rear window
    s.line(9, 35, 14, 30, SKY[3])
    s.line(10, 35, 15, 30, SKY[3])
    s.rect(20, 33, 5, 3, AWN[3])                           # toy on the shelf
    s.put(21, 32, AWN[3])
    s.put(23, 32, AWN[3])
    s.rect(1, 37, 32, 4, shade(c, 0.15))
    s.hl(1, 37, 32, WHITE)
    s.rect(1, 41, 32, 10, shade(c, -0.1))
    s.hl(1, 41, 32, PLASTER[1])
    s.vl(32, 38, 13, PLASTER[1])
    s.rect(1, 42, 7, 5, RED[2])
    s.hl(1, 42, 7, RED[4])
    s.rect(26, 42, 7, 5, RED[2])
    s.hl(26, 42, 7, RED[4])
    s.rect(5, 45, 3, 2, AWN[3])
    s.rect(26, 45, 3, 2, AWN[3])
    s.rect(12, 43, 10, 5, WHITE)                           # plate
    s.frame(12, 43, 10, 5, STEEL[2])
    s.hl(14, 45, 6, INKR[2])
    s.rect(1, 50, 32, 4, INKR[2])
    s.hl(1, 50, 32, INKR[4])
    s.rect(7, 54, 4, 1, STEEL[3])
    s.rect(22, 38, 8, 2, SKY[3])                           # sticker of the parents' association
    for x in (-1, 31):
        m = Cv(34, 58)
        m.rect(x, 15, 4, 3, c)
        m.hl(x, 15, 4, WHITE)
        s.lay(m)
    for x, y in ((9, 5), (18, 3), (22, 21), (12, 25)):     # fallen leaves
        s.rect(x, y, 2, 1, LEAF[4] if x % 2 else ORG[2])
    add("car_v", s)


# --------------------------------------------------------------------------
# Buildings without walls
# --------------------------------------------------------------------------
def bell_pavilion() -> None:
    s = Cv(62, 76)
    box(s, 2, 76, 58, 10, 6, STONE[4], STONE[3])           # platform and a step
    for x in range(8, 58, 10):
        s.vl(x, 71, 4, STONE[2])
    box(s, 20, 76, 22, 3, 3, STONE[5], STONE[4])
    for x in (9, 48):                                      # rear posts
        s.rect(x, 24, 4, 38, RED[1])
    s.rect(9, 32, 43, 3, WOOD[1])
    k = Cv(62, 76)                                         # bell
    k.rect(29, 28, 4, 6, INKR[2])
    k.poly([(26, 34), (36, 34), (38, 38), (39, 50), (42, 54), (20, 54), (23, 50), (24, 38)], BRONZE)
    k.line(25, 38, 23, 50, shade(BRONZE, 0.45))
    k.vl(27, 36, 15, shade(BRONZE, 0.55))
    k.vl(28, 36, 15, shade(BRONZE, 0.3))
    k.vl(37, 38, 12, shade(BRONZE, -0.35))
    k.hl(24, 41, 15, shade(BRONZE, -0.3))
    k.hl(24, 47, 15, shade(BRONZE, -0.3))
    k.hl(20, 53, 22, shade(BRONZE, -0.45))
    k.rect(35, 43, 3, 3, TILE[3])                          # verdigris
    k.put(36, 49, TILE[3])
    k.rect(30, 54, 3, 3, INKR[1])
    k.vl(31, 57, 6, AWN[2])                                # rope
    k.vl(31, 63, 3, RED[2])
    s.lay(k)
    for x in (4, 53):                                      # front posts
        p = Cv(62, 76)
        p.rect(x, 22, 5, 44, RED[2])
        p.vl(x, 22, 44, RED[3])
        p.vl(x + 4, 22, 44, RED[1])
        p.rect(x - 1, 64, 7, 4, STONE[3])
        p.hl(x - 1, 64, 7, STONE[5])
        s.lay(p)
    s.hl(5, 50, 3, RED[4])                                 # paint coming off
    s.vl(6, 51, 3, WOOD[3])
    r = Cv(62, 76)                                         # roof
    r.poly([(20, 4), (41, 4), (48, 13), (61, 22), (62, 26), (0, 26), (1, 22), (14, 13)], TRACK[2])
    for i in range(1, 15):
        x0, x1 = 20 + i * 21 / 15, i * 62 / 15
        for y in range(5, 25):
            t = (y - 4) / 22
            x = x0 + (x1 - x0) * t ** 1.15
            r.put(round(x), y, TRACK[1])
            r.put(round(x) - 1, y, TRACK[3])
    r.rect(18, 1, 26, 4, TRACK[1])
    r.hl(18, 1, 26, TRACK[4])
    r.rect(15, 0, 4, 3, TRACK[2])
    r.rect(43, 0, 4, 3, TRACK[2])
    r.hl(15, 0, 3, TRACK[4])
    r.hl(44, 0, 3, TRACK[4])
    r.rect(0, 25, 62, 2, TRACK[1])
    r.hl(0, 25, 62, TRACK[4])
    r.rect(-1, 21, 3, 4, TRACK[3])                         # turned-up eaves
    r.rect(60, 21, 3, 4, TRACK[2])
    r.rect(37, 14, 4, 3, INKR[2])                          # a tile is missing
    r.rect(24, 9, 3, 2, LEAF[3])
    r.put(25, 8, LEAF[4])
    s.lay(r)
    s.rect(24, 28, 14, 4, WOOD[2])                         # board without a name
    s.hl(24, 28, 14, WOOD[4])
    add("bell_pavilion", s)


def picnic_table() -> None:
    s = Cv(46, 28)
    s.rect(3, 1, 40, 3, WOOD[3])                           # far bench
    s.hl(3, 1, 40, WOOD[4])
    for x in (9, 34):
        s.line(x, 14, x - 5, 26, WOOD[2])
        s.line(x + 1, 14, x - 4, 26, WOOD[3])
        s.line(x + 1, 14, x + 6, 26, WOOD[1])
        s.line(x + 2, 14, x + 7, 26, WOOD[2])
    t = Cv(46, 28)
    for j in range(3):
        c = WOOD[4] if j != 1 else shade(WOOD[4], -0.08)
        t.rect(0, 6 + j * 3, 46, 3, c)
        t.hl(0, 6 + j * 3, 46, WOOD[5] if j == 0 else shade(c, 0.2))
        t.hl(0, 8 + j * 3, 46, WOOD[2])
    t.rect(0, 15, 46, 2, WOOD[2])
    s.lay(t)
    b = Cv(46, 28)
    b.rect(1, 22, 44, 2, WOOD[4])
    b.hl(1, 22, 44, WOOD[5])
    b.hl(1, 24, 44, WOOD[2])
    for x in (6, 37):
        b.rect(x, 25, 3, 4, WOOD[1])
    s.lay(b)
    s.line(27, 9, 31, 11, WOOD[1])                         # somebody carved a heart
    s.line(31, 11, 34, 8, WOOD[1])
    s.rect(9, 6, 8, 5, WHITE)                              # lunch box, chopsticks, drink
    s.hl(9, 10, 8, PLASTER[1])
    s.rect(10, 7, 3, 2, LEAF[3])
    s.rect(14, 7, 2, 2, ORG[2])
    s.line(8, 12, 18, 12, WOOD[1])
    mug(s, 21, 10, TILE[4], 3, 6)
    s.vl(23, 1, 4, RED[2])
    add("picnic_table", s)


def booth_tents() -> None:
    for name, c1, c2, cloth, word, top in (("booth_tent_a", WHITE, RED[3], RED[2], "香腸", 0), ("booth_tent_b", SKY[4], SKY[3], SKY[2], "冰品", 1)):
        s = Cv(54, 52)
        s.rect(3, 20, 48, 16, shade(cloth, -0.5))          # shade inside
        s.rect(3, 20, 48, 3, shade(cloth, -0.62))
        for x in (3, 49):
            s.rect(x, 16, 2, 36, STEEL[4])
            s.vl(x + 1, 16, 36, STEEL[2])
        t = Cv(54, 52)
        box(t, 5, 52, 44, 7, 11, WOOD[4], cloth)           # counter with a cloth
        for x in range(9, 48, 7):
            t.vl(x, 42, 9, shade(cloth, -0.2))
        t.rect(14, 38, 28, 13, PLASTER[4])
        text(t, word, 15, 38, INKR[2], 12, 1)
        s.lay(t)
        g = Cv(54, 52)
        if top == 0:                                       # grill with sausages, bottles, one skewer dropped
            g.rect(9, 30, 18, 6, INKR[2])
            g.hl(9, 30, 18, INKR[4])
            for i in range(4):
                g.rect(10 + i * 4, 28, 3, 4, [RED[2], ORG[1], RED[2], ORG[1]][i])
                g.put(10 + i * 4, 28, RED[4])
            g.rect(32, 27, 3, 8, RED[2])
            g.rect(36, 28, 3, 7, AWN[2])
            g.hl(32, 26, 3, WHITE)
            g.hl(36, 27, 3, WHITE)
            g.rect(41, 32, 6, 4, WHITE)
        else:                                              # ice shaver, cups, syrup
            g.rect(10, 24, 9, 12, RED[2])
            g.hl(10, 24, 9, RED[4])
            g.rect(11, 29, 7, 5, SKY[5])
            g.line(18, 25, 22, 21, STEEL[4])
            for i, k in enumerate((RED[3], AWN[3], LEAF[4])):
                g.rect(24 + i * 5, 30, 3, 6, k)
                g.hl(24 + i * 5, 29, 3, WHITE)
            g.poly([(41, 30), (48, 30), (46, 36), (43, 36)], WHITE)
            g.disc(44.5, 29, 3, 2, SKY[5])
        s.lay(g)
        r = Cv(54, 52)
        if top == 0:                                       # gable canvas in stripes
            for i in range(54):
                k = c1 if (i // 9) % 2 == 0 else c2
                y0 = 3 + (abs(i - 26.5) / 27) ** 1.3 * 5
                for y in range(round(y0), 18):
                    r.put(i, y, k if y > y0 + 1 else shade(k, 0.4))
                    if y > 13:
                        r.put(i, y, shade(k, -0.10))
                for y in range(18, 22 + (1 if 2 <= i % 9 <= 6 else 0)):
                    r.put(i, y, shade(k, -0.2))
            r.rect(25, 0, 4, 4, STEEL[4])
        else:                                              # pagoda tent with a point
            for y in range(0, 19):
                half = 2 + (y / 18) ** 1.9 * 25
                for i in range(round(27 - half), round(27 + half)):
                    t_ = (i - 27) / max(1, half)
                    k = c1 if t_ < -0.33 else SKY[5] if t_ < 0.25 else c2
                    r.put(i, y, k)
            r.hl(0, 18, 54, SKY[5])
            r.rect(0, 19, 54, 4, c2)
            for i in range(0, 54, 6):
                r.rect(i, 19, 3, 5, WHITE)
            r.rect(26, -3, 2, 4, STEEL[4])
            r.poly([(28, -4), (34, -2), (28, 0)], RED[3])
        s.lay(r)
        add(name, s)


def banner_a() -> None:
    s = Cv(42, 52)
    for x in (1, 38):                                      # bamboo
        s.rect(x, 0, 3, 52, AWN[1])
        s.vl(x, 0, 52, AWN[3])
        for y in range(6, 52, 9):
            s.hl(x, y, 3, WOOD[1])
        s.rect(x - 1, 49, 5, 3, STONE[2])
        s.hl(x - 1, 49, 5, STONE[4])
    b = Cv(42, 52)
    c = RED[2]
    for x in range(4, 38):
        sag = round(2.4 * math.sin((x - 4) / 33 * math.pi))
        k = c if (x // 6) % 2 else shade(c, 0.07)
        b.rect(x, 4 + sag, 1, 22, k)
        b.put(x, 4 + sag, AWN[3])
        b.put(x, 25 + sag, AWN[2])
        b.put(x, 24 + sag, shade(c, -0.25))
    b.clear(4, 22, 2, 8)                                   # torn corner
    text(b, "歡迎", 8, 9, WHITE, 12, 2)
    s.lay(b)
    s.line(4, 24, 3, 30, AWN[3])
    s.hl(3, 4, 3, WHITE)
    s.hl(36, 4, 3, WHITE)
    for i, k in enumerate((AWN[3], TILE[4], SKY[4], ORG[3], RED[4])):       # bunting underneath
        s.poly([(7 + i * 6, 31 + (i in (1, 2, 3))), (11 + i * 6, 31 + (i in (1, 2, 3))), (9 + i * 6, 35 + (i in (1, 2, 3)))], k)
    s.line(4, 29, 9, 31, INKR[3])
    s.line(33, 31, 37, 29, INKR[3])
    s.hl(9, 31, 25, INKR[3])
    add("banner_a", s)


def goal_big() -> None:
    s = Cv(56, 36)
    s.line(3, 4, 9, 0, STEEL[3])
    s.line(52, 4, 46, 0, STEEL[3])
    s.hl(9, 0, 38, STEEL[3])
    for x in (0, 53):
        s.rect(x, 2, 3, 34, WHITE)
        s.vl(x + 2, 2, 34, PLASTER[1])
        s.hl(x, 35, 3, PLASTER[0])
    s.rect(0, 2, 56, 3, WHITE)
    s.hl(0, 4, 56, PLASTER[1])
    b = Cv(56, 36)
    b.rect(20, 32, 10, 3, STEEL[2])                        # sandbags on the net
    b.hl(20, 32, 10, STEEL[4])
    b.vl(25, 32, 3, STEEL[1])
    s.lay(b)
    s.outline()
    for y in range(6, 34):                                 # net without outline, so that the lawn shows through
        for x in range(4, 52):
            u, v = (x + y) % 6, (x - y) % 6
            if (u == 0 or v == 0) and not (33 <= x <= 39 and 15 <= y <= 22) and not s.at(x, y)[3]:
                s.put(x, y, STEEL[4] if u else STEEL[3])
    for x, y in ((34, 23), (37, 22), (36, 24)):            # ends of the hole
        s.put(x, y, STEEL[5])
    add("goal_big", s, ink=False)


def hurdle() -> None:
    s = Cv(20, 17)
    for x in (2, 16):
        s.rect(x, 4, 2, 12, STEEL[3])
        s.vl(x, 4, 12, STEEL[5])
        s.rect(x - 1, 15, 4, 2, STEEL[1])
    s.hl(4, 11, 12, STEEL[2])
    s.rect(0, 0, 20, 5, WHITE)
    s.hl(0, 4, 20, PLASTER[1])
    for x in (0, 8, 16):
        s.rect(x, 0, 4, 5, INKR[2] if x != 8 else RED[2])
    s.put(13, 2, PLASTER[1])
    add("hurdle", s)


def ticket_booth() -> None:
    c = lerp_c(AWN[3], PLASTER[3], 0.45)
    s = Cv(36, 48)
    s.rect(2, 12, 32, 36, c)
    s.vl(2, 12, 36, shade(c, 0.4))
    s.vl(33, 12, 36, shade(c, -0.3))
    s.rect(2, 44, 32, 4, TRACK[2])
    s.hl(2, 44, 32, TRACK[4])
    s.rect(5, 20, 26, 14, INKR[2])                         # window, shutter half down
    s.rect(6, 21, 24, 12, GLASS)
    s.rect(6, 21, 24, 4, STEEL[3])
    for y in (21, 23):
        s.hl(6, y, 24, STEEL[4])
    s.vl(18, 25, 8, INKR[2])
    s.line(8, 32, 14, 25, SKY[3])
    s.line(22, 32, 27, 26, SKY[3])
    s.rect(11, 29, 5, 4, WOOD[3])                          # thermos, radio
    s.rect(24, 28, 3, 5, RED[2])
    box(s, 4, 38, 28, 2, 2, WOOD[5], WOOD[3])
    s.rect(6, 39, 7, 4, WHITE)
    s.hl(7, 40, 5, RED[2])
    s.hl(7, 41, 3, INKR[4])
    s.line(26, 40, 29, 43, shade(c, -0.3))
    r = Cv(36, 48)
    r.poly([(2, 0), (33, 0), (36, 9), (-1, 9)], TILE[2])
    r.hl(2, 0, 31, TILE[4])
    for x in (9, 18, 27):
        r.vl(x, 1, 8, TILE[1])
    r.rect(-1, 9, 38, 2, TILE[1])
    r.hl(-1, 9, 38, TILE[4])
    s.lay(r)
    b = Cv(36, 48)
    b.rect(3, 3, 30, 16, WHITE)
    b.frame(3, 3, 30, 16, RED[2])
    text(b, "售票", 6, 4, RED[2], 12)
    s.lay(b)
    add("ticket_booth", s)


# --------------------------------------------------------------------------
# Roof terrace
# --------------------------------------------------------------------------
def water_tank() -> None:
    s = Cv(44, 54)
    for x in (4, 20, 37):
        s.rect(x, 40, 3, 14, STEEL[1])
        s.vl(x, 40, 14, STEEL[3])
        s.hl(x - 1, 53, 5, STONE[2])
    s.line(6, 43, 21, 52, STEEL[1])
    s.line(22, 43, 38, 52, STEEL[1])
    s.rect(2, 39, 40, 3, STEEL[2])
    s.hl(2, 39, 40, STEEL[4])
    t = Cv(44, 54)
    tube(t, 3, 9, 38, 30, [STEEL[1], STEEL[2], STEEL[3], STEEL[4], STEEL[5]])
    for y in (15, 23, 31):                                 # pressed rings
        t.hl(3, y, 38, STEEL[2])
        for i in range(38):
            if t.at(3 + i, y - 1)[0] > 180:
                t.put(3 + i, y - 1, STEEL[5])
    t.disc(22, 39, 19, 2.4, STEEL[2])
    t.disc(22, 9, 19, 6, STEEL[4])
    t.disc(20.5, 8, 14, 4, STEEL[5])
    t.disc(21, 7.5, 6, 2.4, STEEL[2])                      # hatch with its shade
    t.disc(21, 6, 6, 2.4, STEEL[4])
    t.hl(17, 4, 7, STEEL[5])
    t.rect(20, 5, 3, 1, STEEL[1])
    s.lay(t)
    for x in (31, 37):                                     # ladder
        s.vl(x, 7, 47, STEEL[1])
        s.vl(x + 1, 7, 32, STEEL[2])
    for y in range(10, 54, 5):
        s.hl(31, y, 7, STEEL[1])
        if y < 38:
            s.hl(32, y + 1, 5, STEEL[2])
    s.rect(8, 18, 9, 7, WHITE)                             # last cleaned ...
    s.hl(9, 20, 7, SKY[2])
    s.hl(9, 22, 5, SKY[2])
    s.hl(9, 32, 4, ORG[1])                                 # rust runs down from the seam
    s.vl(10, 32, 5, ORG[0])
    s.vl(12, 32, 3, ORG[0])
    s.vl(26, 24, 3, ORG[1])
    s.rect(0, 34, 4, 2, SKY[3])                            # outlet pipe
    s.rect(0, 34, 2, 20, SKY[3])
    s.vl(0, 34, 20, SKY[4])
    add("water_tank", s)


def ac_unit() -> None:
    s = Cv(34, 28)
    for x in (3, 27):
        s.rect(x, 26, 5, 2, STONE[1])
    box(s, 0, 26, 34, 8, 18, PLASTER[4], PLASTER[3])
    s.disc(13, 17.5, 8.2, 7.8, PLASTER[1])
    s.disc(13, 17.5, 7, 6.6, INKR[2])
    for a in range(4):
        t = a * math.pi / 2 + 0.5
        s.line(13, 17, round(13 + 5 * math.cos(t)), round(17 + 5 * math.sin(t)), STEEL[3])
        s.line(13, 18, round(13 + 5 * math.cos(t + 0.4)), round(17 + 5 * math.sin(t + 0.4)), STEEL[2])
    ring(s, 13, 17.5, 5, PLASTER[1], 1, 0.8)
    s.rect(12, 17, 2, 2, PLASTER[3])
    s.vl(23, 9, 16, PLASTER[1])
    for y in range(11, 20, 2):
        s.hl(25, y, 7, PLASTER[1])
    s.rect(26, 21, 5, 3, SKY[3])
    s.hl(27, 22, 3, WHITE)
    s.vl(5, 24, 2, ORG[0])
    s.vl(20, 23, 3, ORG[0])
    brick = Cv(34, 28)                                     # a brick keeps the lid down, bird traces
    brick.rect(9, 2, 8, 3, TRACK[2])
    brick.hl(9, 2, 8, TRACK[3])
    s.lay(brick)
    s.rect(24, 2, 2, 2, WHITE)
    s.put(27, 4, WHITE)
    s.line(33, 20, 36, 22, INKR[2])
    s.vl(36, 22, 5, INKR[2])
    add("ac_unit", s)


def vent() -> None:
    s = Cv(16, 22)
    s.rect(4, 12, 8, 10, STEEL[3])
    s.vl(4, 12, 10, STEEL[5])
    s.vl(11, 12, 10, STEEL[1])
    s.rect(2, 20, 12, 2, STEEL[2])
    s.hl(2, 20, 12, STEEL[4])
    t = Cv(16, 22)                                         # turbine cowl
    t.disc(8, 6.5, 7.8, 6.2, STEEL[3])
    for x, y0, k, c in ((3, 3, 8, STEEL[4]), (5, 2, 10, STEEL[4]), (7, 1, 11, STEEL[4]), (9, 1, 11, STEEL[2]), (11, 2, 10, STEEL[2]), (13, 3, 8, STEEL[1])):
        t.vl(x, y0, k, c)                                  # vanes
    for x, y0, k, c in ((2, 4, 6, STEEL[5]), (4, 2, 9, STEEL[5]), (6, 1, 10, STEEL[5]), (12, 3, 8, STEEL[2]), (14, 4, 5, STEEL[2])):
        t.vl(x, y0, k, c)
    t.hl(4, 11, 8, STEEL[2])
    t.hl(1, 7, 14, STEEL[2])                               # hoop that holds them
    t.hl(2, 6, 5, STEEL[5])
    t.rect(6, 0, 4, 1, STEEL[4])
    s.lay(t)
    s.vl(9, 15, 4, ORG[0])
    add("vent", s)


def clothes_line() -> None:
    s = Cv(54, 36)
    for x in (2, 50):
        s.rect(x, 2, 2, 34, STEEL[3])
        s.vl(x, 2, 34, STEEL[5])
        s.hl(x - 2, 2, 6, STEEL[4])
        s.hl(x - 2, 3, 6, STEEL[1])
        s.rect(x - 2, 34, 6, 2, STONE[2])
    for x in range(3, 51):
        s.put(x, 4 + round(2.2 * math.sin((x - 3) / 47 * math.pi)), WHITE)
    w = Cv(54, 36)                                         # jersey, sheet, one sock
    w.poly([(7, 6), (19, 7), (21, 12), (18, 13), (18, 23), (8, 23), (8, 12), (5, 12)], TRACK[2])
    w.vl(8, 8, 15, TRACK[3])
    w.rect(11, 6, 4, 2, TRACK[1])
    w.rect(12, 12, 1, 6, WHITE)
    w.rect(14, 12, 2, 1, WHITE)
    w.vl(15, 13, 5, WHITE)
    s.lay(w)
    w = Cv(54, 36)
    w.poly([(23, 7), (38, 7), (39, 26), (23, 26)], WHITE)
    w.vl(27, 8, 18, PLASTER[2])
    w.vl(33, 8, 17, PLASTER[2])
    w.hl(24, 21, 14, SKY[4])
    w.hl(24, 23, 14, SKY[4])
    w.hl(24, 26, 6, WHITE)                                 # the wind lifts one corner
    w.hl(23, 27, 5, PLASTER[3])
    w.vl(38, 9, 17, PLASTER[3])
    s.lay(w)
    w = Cv(54, 36)
    w.rect(43, 5, 3, 7, SKY[3])
    w.rect(43, 11, 5, 3, SKY[3])
    w.hl(43, 6, 3, WHITE)
    s.lay(w)
    for x in (9, 17, 25, 36, 44):
        s.rect(x, 4 + (1 if 9 < x < 40 else 0), 1, 3, AWN[3])
    add("clothes_line", s)


def draw() -> None:
    for f in (street_lamp, floodlight, bollard, info_map, stone_sign, rail_h, bike_row, bus, bus_stop, car_a, car_b, car_v, bell_pavilion, picnic_table,
              booth_tents, banner_a, goal_big, hurdle, ticket_booth, water_tank, ac_unit, vent, clothes_line):
        f()
