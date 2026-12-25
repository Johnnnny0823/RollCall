"""Canteen and kitchen, library, laboratories and workshop."""
from __future__ import annotations

from place_kit import (AWN, DENIM, INK, INKR, LEAF, LED, ORG, PLASTER, RED, SKY, STEEL, STONE, TILE, TRACK, VIO, WHITE, WOOD, Cv, add, bar, books, box, leg,
                       lerp_c, mug, pit, plate, ring, rng, screen, shade, sheet, tube)

INOX = STEEL[3]                                            # kitchen steel
OAK = lerp_c(WOOD[2], TRACK[1], 0.25)                      # library furniture is redder and darker than the classrooms
BENCH = lerp_c(SKY[1], STEEL[0], 0.5)                      # chemical-proof bench tops


# --------------------------------------------------------------------------
# Canteen and kitchen
# --------------------------------------------------------------------------
def stool(s: Cv, x: int, y: int, c) -> None:
    """Round stool of a canteen set, y = foot row."""
    s.vl(x + 4, y - 8, 7, STEEL[2])
    s.vl(x + 5, y - 8, 7, STEEL[1])
    s.hl(x + 2, y - 1, 6, STEEL[1])
    s.hl(x + 1, y - 11, 8, shade(c, 0.35))
    s.rect(x, y - 10, 10, 2, c)
    s.hl(x + 1, y - 8, 8, shade(c, -0.35))


def tray(s: Cv, x: int, y: int, c) -> None:
    s.rect(x, y, 11, 6, c)
    s.hl(x, y, 11, shade(c, 0.35))
    s.hl(x, y + 5, 11, shade(c, -0.3))


def canteen_table() -> None:
    top = lerp_c(AWN[4], PLASTER[3], 0.45)
    s = Cv(54, 32)
    for x in (4, 22, 40):                                  # far stools
        stool(s, x, 11, TILE[3] if x != 22 else ORG[2])
    t = Cv(54, 32)
    leg(t, 10, 27, 9, STEEL[2], 3)
    leg(t, 41, 27, 9, STEEL[2], 3)
    t.rect(1, 6, 52, 12, top)
    t.hl(1, 6, 52, shade(top, 0.4))
    t.vl(1, 6, 12, shade(top, 0.3))
    t.rect(1, 18, 52, 3, ORG[2])                           # coloured edge band, chipped
    t.hl(1, 18, 52, ORG[3])
    t.hl(1, 20, 52, ORG[1])
    t.hl(33, 19, 3, WOOD[3])
    t.hl(8, 15, 9, shade(top, -0.1))
    s.lay(t)
    n = Cv(54, 32)
    stool(n, 3, 32, TILE[3])
    stool(n, 21, 32, TILE[3])
    stool(n, 39, 31, ORG[2])
    s.lay(n)
    tray(s, 7, 8, RED[2])                                  # somebody did not take the tray back
    s.disc(11, 10.5, 2.4, 1.8, WHITE)
    s.put(11, 10, ORG[2])
    s.rect(14, 9, 3, 3, TILE[4])
    s.line(8, 12, 16, 13, WOOD[4])
    mug(s, 36, 13, SKY[4], 3, 5)
    s.rect(43, 9, 4, 3, WHITE)                             # napkins
    s.hl(43, 11, 4, PLASTER[1])
    add("canteen_table", s)

    s = Cv(54, 31)                                         # tipped towards us: the top faces the viewer
    for x in (9, 42):
        s.line(x, 6, x + 2, 0, STEEL[2])
        s.line(x + 1, 6, x + 3, 0, STEEL[4])
        s.hl(x - 1, 0, 7, STEEL[3])
    s.rect(2, 6, 50, 3, ORG[1])
    s.rect(2, 8, 50, 17, top)
    s.hl(2, 7, 50, ORG[3])
    s.hl(2, 8, 50, shade(top, 0.35))
    s.vl(2, 8, 17, shade(top, 0.25))
    s.vl(51, 8, 17, shade(top, -0.25))
    s.rect(2, 24, 50, 2, ORG[1])
    s.line(22, 12, 30, 17, shade(top, -0.2))
    s.line(30, 17, 28, 21, shade(top, -0.2))
    s.rect(37, 12, 6, 4, shade(top, -0.12))
    a = Cv(54, 31)                                         # stools rolled away
    a.disc(8, 25, 4.6, 4.6, TILE[3])
    a.disc(8, 25, 3, 3, TILE[2])
    a.rect(12, 24, 8, 2, STEEL[2])
    a.hl(12, 24, 8, STEEL[4])
    a.vl(20, 22, 6, STEEL[1])
    s.lay(a)
    b = Cv(54, 31)
    stool(b, 39, 31, ORG[2])
    s.lay(b)
    tray(s, 25, 25, RED[2])
    s.disc(32, 29, 2, 1.4, WHITE)
    add("canteen_table_fallen", s)


def canteen_counter() -> None:
    s = Cv(64, 34)
    box(s, 0, 34, 64, 11, 13, INOX, lerp_c(ORG[2], WOOD[3], 0.35))
    s.rect(0, 21, 64, 2, STEEL[4])
    s.hl(0, 21, 64, STEEL[5])
    s.hl(0, 23, 64, shade(ORG[1], -0.3))
    for i in range(0, 64, 8):                              # tiles of the front
        s.vl(i, 24, 9, ORG[1])
    s.hl(0, 28, 64, ORG[1])
    s.rect(24, 26, 7, 2, ORG[3])
    s.hl(0, 33, 64, INKR[2])
    food = [(AWN[3], AWN[4]), (LEAF[3], LEAF[4]), (RED[2], ORG[2]), (WOOD[2], WOOD[3])]
    for i in range(4):                                     # four trays let into the top
        x = 2 + i * 13
        s.rect(x, 12, 11, 7, STEEL[1])
        s.rect(x + 1, 13, 9, 5, STEEL[2])
        c, d = food[i]
        if i != 2:
            s.rect(x + 1, 14, 9, 4, c)
            for k in range(3):
                s.put(x + 2 + k * 3, 14 + k % 2, d)
                s.put(x + 3 + k * 2, 16, d)
        else:
            s.rect(x + 2, 16, 4, 2, c)                     # nearly sold out
            s.put(x + 3, 16, d)
        s.line(x + 8, 15, x + 10, 9, STEEL[5])             # ladle
    s.rect(55, 11, 7, 8, WHITE)                            # bowls
    for j in range(4):
        s.hl(55, 12 + j * 2, 7, PLASTER[1])
    g = Cv(64, 34)                                         # sneeze guard, a rail of glass above it all
    for x in (0, 26, 52):
        g.vl(x, 1, 20, STEEL[4])
        g.vl(x + 1, 1, 20, STEEL[2])
    g.rect(0, 1, 54, 2, STEEL[4])
    g.hl(0, 1, 54, STEEL[5])
    g.hl(0, 3, 54, SKY[4])
    g.hl(0, 7, 54, SKY[4])
    for x in (6, 34):
        g.line(x, 7, x + 4, 3, SKY[5])
        g.line(x + 2, 7, x + 6, 3, SKY[5])
    s.lay(g)
    add("canteen_counter", s)


def stove() -> None:
    s = Cv(40, 38)
    s.rect(1, 1, 38, 13, STEEL[2])                         # splash wall, sooty over the burners
    s.hl(1, 1, 38, STEEL[4])
    s.rect(4, 5, 10, 8, STEEL[1])
    s.rect(7, 4, 5, 3, STEEL[1])
    s.rect(24, 7, 9, 6, STEEL[1])
    box(s, 0, 38, 40, 12, 13, STEEL[3], STEEL[2])
    s.rect(3, 27, 23, 9, STEEL[1])                         # oven
    s.frame(3, 27, 23, 9, STEEL[4])
    s.rect(6, 30, 17, 4, ORG[0])
    s.hl(6, 30, 17, INKR[1])
    s.hl(5, 28, 19, STEEL[5])
    for i in range(3):
        s.disc(30.5 + i * 3, 27.5, 1.3, 1.3, [RED[2], INKR[2], INKR[2]][i])
    s.rect(28, 30, 10, 6, STEEL[1])
    s.hl(30, 33, 6, STEEL[4])
    for cx in (10, 29):                                    # burners
        ring(s, cx, 19, 7, INKR[1], 0.62, 2)
        s.hl(cx - 7, 19, 14, INKR[1])
        s.vl(cx, 15, 8, INKR[1])
    w = Cv(40, 38)                                         # wok
    w.disc(10.5, 17, 9, 5.4, INKR[3])
    w.disc(10.5, 16, 8, 4.2, INKR[1])
    w.disc(9.5, 15.4, 5, 2.2, INKR[2])
    w.rect(-2, 15, 4, 2, WOOD[2])
    w.line(14, 14, 19, 7, STEEL[4])
    w.line(15, 14, 20, 7, STEEL[2])
    s.lay(w)
    p = Cv(40, 38)                                         # soup pot, lid askew
    tube(p, 22, 9, 15, 11, STEEL[1:5])
    p.disc(29.5, 20, 7.5, 1.6, STEEL[2])
    p.disc(29.5, 9, 7.5, 2.6, STEEL[4])
    p.disc(30.5, 8, 6.6, 1.9, STEEL[3])
    p.rect(29, 5, 3, 2, INKR[1])
    p.rect(20, 12, 2, 2, INKR[2])
    p.rect(37, 12, 2, 2, INKR[2])
    s.lay(p)
    add("stove", s)


def kitchen_sink() -> None:
    s = Cv(36, 36)
    for x in (1, 33):
        leg(s, x, 36, 12, STEEL[2])
    s.rect(3, 31, 30, 2, STEEL[1])                         # lower shelf with a bucket
    s.hl(3, 31, 30, STEEL[3])
    s.rect(6, 24, 9, 7, SKY[3])
    s.vl(6, 24, 7, SKY[4])
    s.hl(6, 24, 9, SKY[1])
    s.rect(20, 26, 5, 5, TILE[3])
    s.rect(21, 24, 2, 2, WHITE)
    s.rect(0, 9, 36, 12, INOX)
    s.hl(0, 9, 36, STEEL[5])
    s.vl(0, 9, 12, STEEL[4])
    s.rect(0, 21, 36, 3, STEEL[2])
    s.hl(0, 21, 36, STEEL[4])
    s.hl(0, 23, 36, STEEL[1])
    s.rect(0, 6, 36, 3, STEEL[4])
    s.hl(0, 6, 36, STEEL[5])
    for x in (2, 19):                                      # two basins
        s.rect(x, 11, 15, 8, STEEL[1])
        s.rect(x + 1, 12, 13, 7, STEEL[2])
        s.hl(x + 1, 12, 13, STEEL[0])
        s.hl(x, 19, 15, STEEL[5])
    s.rect(3, 14, 13, 5, SKY[4])                           # left one still full, foam
    s.rect(5, 14, 4, 2, WHITE)
    s.rect(10, 15, 3, 2, WHITE)
    s.put(27, 16, INKR[0])
    s.rect(17, 2, 2, 7, STEEL[4])                          # swan-neck tap
    s.vl(18, 2, 7, STEEL[2])
    s.hl(12, 1, 6, STEEL[4])
    s.vl(12, 2, 3, STEEL[3])
    s.put(12, 6, SKY[5])
    s.put(16, 7, RED[3])
    s.put(20, 7, SKY[3])
    d = Cv(36, 36)                                         # plates in the rack
    for i in range(4):
        d.disc(23.5 + i * 3, 8, 1.9, 4.2, WHITE if i % 2 == 0 else PLASTER[2])
    d.hl(21, 11, 14, STEEL[2])
    s.lay(d)
    s.poly([(2, 20), (8, 20), (7, 27), (3, 26)], AWN[3])   # cloth over the edge
    s.hl(2, 20, 6, AWN[4])
    s.hl(3, 23, 5, RED[3])
    add("kitchen_sink", s)


def tray_rack() -> None:
    s = Cv(26, 40)
    for x in (1, 23):
        s.rect(x, 38, 2, 2, INKR[1])
        s.put(x, 38, STEEL[3])
    s.rect(1, 2, 24, 35, INKR[1])
    for x in (0, 24):
        s.rect(x, 0, 2, 38, STEEL[3])
        s.vl(x, 0, 38, STEEL[5])
    s.rect(0, 0, 26, 3, STEEL[4])
    s.hl(0, 0, 26, STEEL[5])
    s.hl(0, 36, 26, STEEL[2])
    fill = ("RR.ORO", "RRRO")
    tones = {"R": RED[2], "O": ORG[2], "T": TILE[3]}
    y = 5
    for k in "RRTR.RT.RR":                                 # trays pushed in, some not all the way
        if k == ".":
            s.hl(2, y + 1, 22, STEEL[1])
        else:
            c = tones[k]
            off = 1 if y % 9 == 5 else 0
            s.rect(3 - off, y, 20 + off, 2, c)
            s.hl(3 - off, y, 20 + off, shade(c, 0.35))
        y += 3
    s.rect(7, 13, 5, 2, WHITE)                             # bowl left on one of them
    s.rect(15, 28, 3, 3, SKY[4])
    s.rect(8, 33, 9, 3, AWN[4])
    s.hl(9, 34, 7, AWN[1])
    add("tray_rack", s)


# --------------------------------------------------------------------------
# Library
# --------------------------------------------------------------------------
def stack() -> None:
    s = Cv(64, 47)
    box(s, 0, 47, 64, 8, 39, shade(OAK, 0.28), OAK)
    for i in range(2):
        x = 2 + i * 31
        for j in range(4):
            y = 10 + j * 9
            s.rect(x, y, 29, 8, INKR[1])
            books(s, x, y + 8, 29, 7, f"stack{i}{j}", 0.10)
            s.hl(x - 1, y + 8, 31, shade(OAK, 0.32))
        s.vl(x - 2, 8, 39, shade(OAK, 0.2))
        s.vl(x + 29, 8, 39, shade(OAK, -0.35))
    s.rect(24, 12, 5, 6, INKR[1])                          # one book lies across the gap
    s.rect(23, 16, 7, 2, AWN[3])
    s.hl(23, 16, 7, AWN[4])
    s.rect(0, 45, 64, 2, shade(OAK, -0.4))
    s.rect(6, 1, 11, 4, WHITE)                             # shelf mark card
    s.hl(8, 3, 6, RED[2])
    t = Cv(64, 47)
    t.rect(42, 3, 11, 3, SKY[2])                           # books put back in the wrong place
    t.hl(42, 3, 11, SKY[4])
    t.rect(43, 0, 9, 3, RED[2])
    t.hl(43, 0, 9, RED[4])
    s.lay(t)
    add("stack", s)


def stack_end() -> None:
    s = Cv(32, 47)
    box(s, 0, 47, 32, 8, 39, shade(OAK, 0.28), OAK)
    s.frame(2, 10, 28, 35, shade(OAK, -0.3))               # panelled side of a row
    s.rect(3, 11, 26, 33, shade(OAK, 0.08))
    s.hl(3, 28, 26, shade(OAK, -0.3))
    s.hl(3, 29, 26, shade(OAK, 0.25))
    s.rect(9, 13, 14, 9, TILE[1])                          # card holder, green like the library carpet
    s.frame(9, 13, 14, 9, AWN[2])
    s.hl(12, 16, 8, WHITE)
    s.hl(12, 18, 6, WHITE)
    s.rect(6, 31, 9, 9, AWN[4])                            # notices, one hanging by a corner
    s.hl(7, 33, 6, INKR[3])
    s.hl(7, 35, 5, INKR[3])
    s.put(10, 31, RED[2])
    s.poly([(18, 32), (26, 34), (24, 42), (17, 40)], WHITE)
    s.line(19, 35, 23, 36, SKY[3])
    s.line(19, 37, 22, 38, SKY[3])
    s.put(18, 32, SKY[2])
    s.rect(0, 45, 32, 2, shade(OAK, -0.4))
    add("stack_end", s)


def stack_fallen() -> None:
    s = Cv(64, 35)
    s.poly([(4, 6), (60, 1), (63, 20), (2, 26)], shade(OAK, 0.05))         # lies on its back, a little skewed
    s.line(4, 6, 60, 1, shade(OAK, 0.45))
    s.line(4, 7, 60, 2, shade(OAK, 0.3))
    s.poly([(7, 9), (30, 7), (30, 22), (5, 24)], INKR[1])
    s.poly([(33, 7), (57, 4), (60, 18), (33, 21)], INKR[1])
    s.poly([(2, 26), (63, 20), (63, 25), (2, 31)], shade(OAK, -0.25))
    s.line(2, 26, 63, 20, shade(OAK, 0.2))
    cols = [RED[2], SKY[3], TILE[2], AWN[2], VIO[2], PLASTER[3]]
    row = lambda x, j: round(9 - (x - 7) * 0.09) + j * 5   # upper edge of shelf j at column x: everything is skewed alike
    for x in range(7, 58):
        if x in (30, 31, 32):
            continue
        for j in (1, 2):
            s.put(x, row(x, j) - 1, shade(OAK, 0.15))
            s.put(x, row(x, j), shade(OAK, -0.2))
    for x, j, w, k in ((8, 0, 2, 0), (10, 0, 3, 1), (13, 0, 2, 5), (24, 0, 3, 3), (27, 0, 2, 2), (9, 1, 3, 4), (20, 1, 2, 0), (22, 1, 2, 3), (24, 1, 3, 1), (7, 2, 3, 2), (10, 2, 2, 5),
                       (17, 2, 3, 0), (34, 0, 3, 2), (37, 0, 2, 3), (47, 0, 2, 1), (49, 0, 3, 0), (52, 0, 2, 5), (40, 1, 2, 5), (42, 1, 3, 4), (45, 1, 2, 1), (55, 1, 2, 3),
                       (35, 2, 3, 1), (38, 2, 2, 0), (50, 2, 3, 4), (53, 2, 2, 2)):         # what stayed in it
        h = 3 if (x + j) % 3 else 2
        y = row(x, j) + (4 if j < 2 else 5) - h
        s.rect(x, y, w, h, cols[k])
        s.hl(x, y, w, shade(cols[k], 0.4))
    for x, y, k, open_ in ((0, 28, 1, 0), (8, 29, 0, 0), (16, 28, 5, 1), (28, 29, 3, 0), (35, 26, 2, 0), (42, 28, 0, 1), (54, 27, 1, 0), (57, 23, 4, 0)):   # spilled
        t = Cv(64, 35)
        if open_:
            t.poly([(x, y), (x + 4, y + 1), (x + 4, y + 5), (x, y + 4)], WHITE)
            t.poly([(x + 5, y + 1), (x + 9, y), (x + 9, y + 4), (x + 5, y + 5)], PLASTER[3])
            t.line(x + 1, y + 2, x + 3, y + 2, INKR[4])
            t.line(x + 6, y + 2, x + 8, y + 2, INKR[4])
        else:
            c = cols[k]
            t.rect(x, y, 7, 4, c)
            t.hl(x, y, 7, shade(c, 0.4))
            t.hl(x + 1, y + 3, 6, WHITE)
        s.lay(t)
    add("stack_fallen", s)


def study_table() -> None:
    s = Cv(56, 32)
    for x in (3, 50):
        s.rect(x, 22, 3, 10, WOOD[1])
        s.vl(x, 22, 10, WOOD[3])
    s.rect(6, 26, 44, 2, WOOD[1])
    s.rect(0, 5, 56, 14, WOOD[3])
    s.hl(0, 5, 56, WOOD[5])
    s.vl(0, 5, 14, WOOD[4])
    s.rect(3, 13, 50, 1, shade(WOOD[3], -0.12))
    s.rect(0, 19, 56, 4, WOOD[2])
    s.hl(0, 19, 56, WOOD[4])
    s.hl(0, 22, 56, WOOD[1])
    s.rect(0, 9, 56, 1, WOOD[2])                           # middle rail
    for x, lit in ((12, 0), (39, 1)):                      # green banker's lamps
        t = Cv(56, 32)
        t.vl(x + 4, 3, 7, AWN[2])
        t.hl(x + 2, 10, 5, AWN[1])
        t.poly([(x + 1, 0), (x + 8, 0), (x + 10, 4), (x - 1, 4)], TILE[2])
        t.hl(x + 1, 0, 7, TILE[4])
        t.hl(x, 1, 3, TILE[4])
        t.hl(x - 1, 4, 11, AWN[2])
        t.put(x + 6, 6, AWN[3])
        s.lay(t)
    t = Cv(56, 32)
    t.poly([(4, 13), (9, 14), (9, 18), (3, 17)], WHITE)    # open book, notes, a sleeping place made of a jumper
    t.poly([(10, 14), (15, 13), (16, 17), (10, 18)], PLASTER[3])
    t.hl(5, 15, 3, INKR[4])
    t.hl(11, 15, 3, INKR[4])
    s.lay(t)
    t = Cv(56, 32)
    t.rect(25, 12, 9, 3, RED[2])
    t.hl(25, 12, 9, RED[4])
    t.rect(26, 9, 8, 3, SKY[2])
    t.hl(26, 9, 8, SKY[4])
    s.lay(t)
    t = Cv(56, 32)
    t.poly([(43, 13), (50, 12), (53, 15), (51, 18), (42, 18), (40, 15)], VIO[3])
    t.line(43, 13, 50, 12, VIO[4])
    t.line(44, 16, 50, 15, VIO[2])
    t.line(42, 17, 47, 17, VIO[2])
    s.lay(t)
    mug(s, 21, 16, AWN[3], 3, 4)
    add("study_table", s)


def book_cart() -> None:
    s = Cv(26, 30)
    for x in (2, 20):
        s.disc(x + 1.5, 28.4, 1.8, 1.8, INKR[1])
        s.put(x + 1, 28, STEEL[3])
    s.rect(0, 2, 2, 25, STEEL[2])
    s.vl(0, 2, 25, STEEL[4])
    s.rect(22, 2, 2, 25, STEEL[2])
    s.vl(22, 2, 25, STEEL[4])
    s.hl(22, 1, 4, STEEL[4])                               # push bar
    s.hl(22, 2, 4, STEEL[2])
    s.rect(2, 3, 20, 9, INKR[2])
    s.rect(2, 15, 20, 9, INKR[2])
    books(s, 2, 12, 19, 8, "cart1", 0.05)
    books(s, 6, 24, 15, 7, "cart2", 0.2)
    for y in (12, 24):
        s.rect(1, y, 22, 3, TILE[3])
        s.hl(1, y, 22, TILE[5])
        s.hl(1, y + 2, 22, TILE[1])
    s.rect(8, 0, 9, 2, AWN[3])                             # returned, lying on top
    s.hl(8, 0, 9, AWN[4])
    add("book_cart", s, 12)


def card_gate() -> None:
    s = Cv(30, 23)
    for x in (0, 21):
        box(s, x, 23, 9, 7, 12, STEEL[4], STEEL[2])
        s.rect(x + 2, 13, 5, 7, STEEL[1])
        s.hl(x + 1, 21, 7, INKR[1])
    s.rect(2, 5, 5, 3, INKR[1])                            # reader with a red lamp
    s.hl(3, 6, 3, RED[3])
    s.rect(23, 5, 5, 3, INKR[1])
    s.hl(24, 6, 3, STEEL[2])
    s.rect(11, 11, 1, 1, INK)
    w = Cv(30, 23)                                         # the two wings, one torn off its hinge
    w.poly([(9, 9), (14, 10), (14, 18), (9, 18)], SKY[4])
    w.line(10, 15, 13, 11, SKY[5])
    w.vl(9, 9, 10, STEEL[4])
    s.lay(w)
    w = Cv(30, 23)
    w.poly([(17, 13), (21, 10), (21, 17), (18, 20)], SKY[4])
    w.line(18, 17, 20, 12, SKY[5])
    s.lay(w)
    s.rect(3, 15, 3, 3, AWN[3])                            # arrow
    s.put(4, 16, INKR[1])
    add("card_gate", s)


# --------------------------------------------------------------------------
# Laboratories
# --------------------------------------------------------------------------
def scope(s: Cv, x: int, y: int, on: bool = False, w: int = 15) -> None:
    """Oscilloscope, y = row below it."""
    s.rect(x, y - 11, w, 11, STEEL[4])
    s.hl(x, y - 11, w, STEEL[5])
    s.vl(x + w - 1, y - 11, 11, STEEL[2])
    s.hl(x, y - 1, w, STEEL[2])
    s.rect(x + 1, y - 9, 8, 6, TILE[0] if on else INKR[1])
    if on:
        for i, d in enumerate((3, 1, 0, 1, 3, 4, 5, 3)):
            s.put(x + 1 + i, y - 9 + min(5, d), LED)
    else:
        s.line(x + 2, y - 5, x + 5, y - 8, STEEL[1])
    for j in range(3):
        s.put(x + 11, y - 9 + j * 2, INKR[2])
        s.put(x + 13, y - 9 + j * 2, [RED[2], AWN[2], SKY[2]][j])
    s.put(x + 2, y - 2, LED if on else INKR[3])
    s.hl(x + 4, y - 2, 5, STEEL[1])


def lab_bench() -> None:
    s = Cv(60, 36)
    s.rect(2, 1, 56, 2, STEEL[3])                          # shelf over the bench
    s.hl(2, 1, 56, STEEL[5])
    for x in (2, 29, 56):
        s.vl(x, 2, 12, STEEL[2])
        s.vl(x + 1, 2, 12, STEEL[1])
    for i, c in enumerate((RED[2], SKY[3], AWN[2], INKR[3])):              # coils of test leads on hooks
        ring(s, 35.5 + i * 5, 6.5, 2.6, c, 1.2, 1.2)
    box(s, 0, 36, 60, 12, 12, BENCH, STEEL[3])
    s.rect(0, 24, 60, 2, shade(BENCH, 0.2))
    s.hl(0, 26, 60, STEEL[1])
    for i in range(4):
        x = 1 + i * 15
        if i == 2:
            s.rect(x, 27, 14, 8, INKR[1])
            t = Cv(60, 36)                                 # stool pushed under
            t.rect(x + 2, 27, 10, 2, ORG[2])
            t.vl(x + 4, 29, 7, STEEL[3])
            t.vl(x + 9, 29, 7, STEEL[3])
            s.lay(t)
        else:
            plate(s, x, 27, 14, 8, STEEL[4], 0.2, -0.3)
            s.hl(x + 5, 29, 4, STEEL[1])
    t = Cv(60, 36)
    scope(t, 3, 19)
    s.lay(t)
    t = Cv(60, 36)                                         # power supply
    t.rect(20, 11, 10, 8, SKY[2])
    t.hl(20, 11, 10, SKY[4])
    t.rect(21, 13, 5, 2, INKR[0])
    t.put(22, 13, RED[3])
    t.put(24, 13, RED[3])
    for k, c in enumerate((RED[3], INKR[1], TILE[4])):
        t.put(22 + k * 2, 17, c)
    s.lay(t)
    s.line(22, 18, 34, 21, RED[2])                         # leads to a breadboard
    s.line(24, 18, 34, 20, INKR[0])
    s.rect(34, 18, 11, 5, WHITE)
    s.hl(34, 20, 11, PLASTER[1])
    for i in range(4):
        s.put(36 + i * 2, 19, [RED[2], TILE[2], AWN[2], SKY[2]][i])
    s.put(37, 21, INKR[1])
    s.put(38, 21, INKR[1])
    sheet(s, 47, 16, 8, 6, WHITE, SKY[2], "lab")
    mug(s, 55, 15, ORG[2], 3, 4)
    add("lab_bench", s)


def solder_bench() -> None:
    s = Cv(48, 36)
    s.vl(41, 2, 16, STEEL[1])                              # arm lamp with a ring lens
    s.vl(42, 2, 16, STEEL[3])
    s.line(41, 2, 31, 4, STEEL[3])
    s.line(41, 3, 31, 5, STEEL[1])
    box(s, 0, 36, 48, 12, 12, TILE[2], WOOD[3])            # green mat on wood
    s.rect(0, 24, 48, 2, WOOD[4])
    s.frame(2, 14, 44, 8, TILE[3])
    for i in range(6, 44, 6):
        s.vl(i, 15, 6, shade(TILE[2], -0.1))
    s.rect(3, 26, 42, 8, WOOD[1])
    s.rect(4, 28, 13, 6, RED[2])                           # tool box underneath
    s.hl(4, 28, 13, RED[4])
    s.hl(8, 30, 5, STEEL[4])
    s.rect(24, 27, 16, 7, WOOD[2])
    s.hl(24, 27, 16, WOOD[3])
    s.hl(30, 30, 4, STEEL[4])
    t = Cv(48, 36)
    t.rect(3, 11, 11, 8, INKR[3])                          # station with its iron
    t.hl(3, 11, 11, INKR[4])
    t.rect(5, 13, 5, 2, ORG[2])
    t.put(12, 16, RED[3])
    s.lay(t)
    s.line(16, 19, 18, 13, STEEL[3])                       # iron in a coil holder
    s.line(17, 19, 19, 13, STEEL[5])
    s.line(18, 12, 20, 8, SKY[3])
    s.line(19, 12, 21, 8, SKY[2])
    ring(s, 17.5, 17, 2.6, STEEL[2], 1, 1)
    t = Cv(48, 36)                                         # tube radio opened up, half mended
    t.rect(23, 13, 14, 8, TILE[1])
    t.rect(24, 14, 4, 2, INKR[0])
    t.rect(30, 14, 3, 3, INKR[0])
    t.put(35, 15, AWN[3])
    t.hl(24, 18, 9, AWN[2])
    for i in range(4):
        t.put(25 + i * 3, 19, [STEEL[5], RED[3], STEEL[5], ORG[3]][i])
    s.lay(t)
    r = Cv(48, 36)
    r.disc(29.5, 6, 4.6, 3.6, INKR[2])
    r.disc(29.5, 6, 3.2, 2.3, SKY[5])
    s.lay(r)
    s.disc(41, 18, 2.6, 2, STEEL[4])                       # solder reel
    s.put(40, 17, INKR[1])
    s.line(38, 19, 35, 21, STEEL[5])
    add("solder_bench", s)


def cable_reel() -> None:
    s = Cv(22, 20)
    s.disc(16.5, 10.5, 5, 9.4, WOOD[2])                    # far flange
    s.disc(16, 10.2, 3.6, 7.6, WOOD[1])
    for i in range(5):                                     # turns of cable between the two
        s.vl(8 + i * 2, 4 + i % 2, 13 - i % 2, RED[2])
        s.vl(9 + i * 2, 4, 13, RED[1])
    s.hl(9, 4, 8, RED[3])
    n = Cv(22, 20)
    n.disc(6, 10.5, 5.6, 9.8, WOOD[5])
    n.disc(6.4, 10.8, 5, 9, WOOD[4])
    n.vl(4, 3, 15, WOOD[3])
    n.vl(8, 3, 15, WOOD[3])
    n.disc(6.2, 10.5, 2, 3, WOOD[2])
    n.rect(5, 9, 2, 3, INKR[1])
    for x, y in ((6, 4), (6, 16)):
        n.put(x, y, STEEL[2])
    s.lay(n)
    s.line(16, 17, 21, 19, RED[2])                         # loose end
    add("cable_reel", s)


def transformer() -> None:
    c = lerp_c(TILE[2], STEEL[2], 0.45)
    s = Cv(34, 42)
    box(s, 2, 41, 30, 9, 20, shade(c, 0.18), c)
    s.rect(0, 41, 34, 1, INKR[1])
    s.rect(1, 39, 32, 2, STEEL[1])
    for i in range(7):                                     # cooling ribs
        x = 3 + i * 4
        s.rect(x, 23, 3, 15, shade(c, -0.08))
        s.vl(x, 23, 15, shade(c, 0.28))
        s.vl(x + 3, 23, 15, shade(c, -0.45))
    s.rect(2, 21, 30, 2, shade(c, 0.1))
    for i in range(3):                                     # porcelain, one cracked
        x = 6 + i * 9
        for j in range(4):
            k = 6 if j % 2 == 0 else 4
            s.rect(x + 3 - k // 2, 5 + j * 3, k, 3, ORG[0] if i != 1 else WOOD[2])
            s.hl(x + 3 - k // 2, 5 + j * 3, k, ORG[2] if i != 1 else WOOD[4])
        s.rect(x + 2, 1, 2, 4, STEEL[4])
        s.vl(x + 3, 1, 4, STEEL[2])
    s.line(8, 1, 1, 9, INKR[2])                            # one lead has come off
    p = Cv(34, 42)
    p.poly([(16, 24), (26, 24), (21, 34)], INKR[1])        # warning triangle
    p.poly([(11, 33), (23, 33), (17, 23)], AWN[3])
    q = Cv(34, 42)
    q.poly([(10, 34), (24, 34), (17, 23)], AWN[3])
    q.rect(17, 26, 1, 4, INKR[1])
    q.put(16, 29, INKR[1])
    q.put(18, 28, INKR[1])
    q.put(17, 31, INKR[1])
    q.put(16, 31, INKR[1])
    s.lay(q)
    s.vl(27, 36, 3, INKR[2])                               # oil
    s.vl(28, 37, 2, INKR[2])
    add("transformer", s)


def osc_cart() -> None:
    for name in ("osc_cart", "osc_cart_on"):
        on = name.endswith("_on")
        s = Cv(24, 36)
        for x in (2, 18):
            s.disc(x + 2, 34.3, 1.9, 1.9, INKR[1])
            s.put(x + 1, 34, STEEL[4])
        for x in (2, 20):
            s.rect(x, 14, 2, 19, STEEL[2])
            s.vl(x, 14, 19, STEEL[4])
        for y in (14, 28):
            s.rect(1, y, 22, 4, STEEL[3])
            s.hl(1, y, 22, STEEL[5])
            s.hl(1, y + 3, 22, STEEL[1])
        b = Cv(24, 36)                                     # signal source and a crate of leads below
        b.rect(5, 22, 13, 6, ORG[1])
        b.hl(5, 22, 13, ORG[3])
        b.rect(6, 24, 5, 2, AWN[3] if on else INKR[1])
        b.put(13, 25, INKR[1])
        b.put(15, 25, WHITE)
        s.lay(b)
        t = Cv(24, 36)
        t.rect(2, 1, 20, 14, STEEL[4])
        t.hl(2, 1, 20, STEEL[5])
        t.vl(21, 1, 14, STEEL[2])
        t.hl(2, 14, 20, STEEL[2])
        t.rect(3, 3, 12, 9, INKR[1])
        t.rect(4, 4, 10, 7, TILE[0] if on else INKR[2])
        if on:
            for i in range(4):
                t.put(4 + i * 3, 7, TILE[1])
            for i, d in enumerate((3, 1, 0, 0, 1, 3, 5, 6, 6, 5)):
                t.put(4 + i, 4 + d, LED)
                if d in (1, 5):
                    t.put(4 + i, 4 + d + (1 if d == 1 else -1), TILE[3])
        else:
            t.line(5, 9, 9, 5, INKR[3])
        for j in range(4):
            t.put(17, 4 + j * 2, INKR[2])
            t.put(19, 4 + j * 2, [RED[2], AWN[2], SKY[2], INKR[2]][j])
        t.put(5, 13, LED if on else INKR[3])
        t.rect(9, 0, 8, 1, STEEL[2])
        s.lay(t)
        s.line(21, 12, 23, 20, RED[2])                     # probe dangling
        s.line(23, 20, 22, 25, RED[2])
        s.vl(22, 25, 3, INKR[1])
        s.rect(6, 15, 9, 2, AWN[4])
        s.hl(7, 16, 6, AWN[1])
        add(name, s)


# --------------------------------------------------------------------------
# Extra: workshop and communication laboratory
# --------------------------------------------------------------------------
def workbench() -> None:
    s = Cv(60, 36)
    for x in (1, 55):
        s.rect(x, 24, 4, 12, WOOD[1])
        s.vl(x, 24, 12, WOOD[3])
    s.rect(5, 31, 50, 2, WOOD[2])                          # shelf with offcuts
    s.hl(5, 31, 50, WOOD[3])
    for i, (x, w, c) in enumerate(((8, 14, 3), (12, 9, 4), (28, 17, 3), (31, 8, 4))):
        s.rect(x, 29 - (i % 2) * 2, w, 2, WOOD[c])
        s.hl(x, 29 - (i % 2) * 2, w, WOOD[c + 1])
    s.rect(46, 26, 6, 5, SKY[2])
    s.hl(46, 26, 6, SKY[4])
    s.rect(0, 8, 60, 13, WOOD[3])                          # beaten top
    s.hl(0, 8, 60, WOOD[5])
    s.vl(0, 8, 13, WOOD[4])
    s.hl(0, 14, 60, shade(WOOD[3], -0.15))
    s.line(20, 17, 27, 16, WOOD[1])
    s.line(31, 11, 34, 12, WOOD[1])
    s.rect(0, 21, 60, 4, WOOD[2])
    s.hl(0, 21, 60, WOOD[4])
    s.hl(0, 24, 60, WOOD[0])
    v = Cv(60, 36)                                         # vice
    v.rect(4, 10, 12, 5, SKY[2])
    v.hl(4, 10, 12, SKY[4])
    v.rect(5, 15, 10, 8, SKY[1])
    v.hl(5, 15, 10, SKY[3])
    v.rect(9, 20, 3, 5, STEEL[2])
    v.hl(5, 25, 11, STEEL[4])
    s.lay(v)
    s.rect(20, 11, 16, 3, WOOD[4])                         # plank half sawn through, saw left in it
    s.hl(20, 11, 16, WOOD[5])
    t = Cv(60, 36)
    t.poly([(27, 14), (41, 6), (42, 9), (29, 15)], STEEL[4])
    t.line(27, 14, 41, 6, STEEL[5])
    t.poly([(40, 5), (46, 2), (47, 7), (42, 9)], RED[2])
    t.put(44, 5, INKR[1])
    s.lay(t)
    s.rect(46, 13, 9, 2, WOOD[2])                          # hammer
    t = Cv(60, 36)
    t.rect(53, 11, 3, 6, STEEL[3])
    t.vl(53, 11, 6, STEEL[5])
    s.lay(t)
    for x in (38, 40, 43, 49):
        s.put(x, 18, STEEL[5])                             # screws
    add("workbench", s)


def drill_press() -> None:
    s = Cv(18, 42)
    s.rect(1, 37, 16, 5, STEEL[1])
    s.hl(1, 37, 16, STEEL[3])
    s.hl(1, 41, 16, INKR[1])
    s.rect(11, 8, 3, 30, STEEL[3])
    s.vl(11, 8, 30, STEEL[5])
    s.vl(13, 8, 30, STEEL[1])
    s.rect(1, 27, 12, 3, STEEL[3])                         # table
    s.hl(1, 27, 12, STEEL[5])
    s.hl(1, 29, 12, STEEL[1])
    c = TILE[2]
    s.rect(1, 3, 15, 12, c)
    s.hl(2, 2, 13, shade(c, 0.4))
    s.vl(1, 3, 12, shade(c, 0.2))
    s.vl(15, 3, 12, shade(c, -0.3))
    s.hl(1, 14, 15, shade(c, -0.35))
    s.rect(10, 0, 6, 3, STEEL[1])
    s.rect(3, 5, 6, 4, AWN[3])
    s.hl(4, 7, 4, INKR[1])
    s.put(12, 6, RED[3])
    s.put(12, 9, LED)
    s.rect(4, 15, 4, 4, STEEL[2])
    s.vl(5, 19, 6, STEEL[4])
    s.vl(6, 19, 5, STEEL[2])
    s.line(15, 11, 17, 17, STEEL[3])                       # lever
    s.rect(16, 17, 2, 2, RED[2])
    s.rect(3, 25, 7, 2, WOOD[4])
    s.put(5, 34, AWN[4])                                   # shavings
    s.put(8, 36, AWN[4])
    s.put(3, 36, STEEL[5])
    add("drill_press", s)


def motor_rig() -> None:
    s = Cv(36, 28)
    for x in (2, 31):
        leg(s, x, 28, 8, AWN[1], 3)
    s.rect(0, 18, 36, 4, AWN[2])
    s.hl(0, 18, 36, AWN[4])
    s.hl(0, 21, 36, AWN[1])
    for i in range(0, 36, 8):
        s.poly([(i, 21), (i + 3, 18), (i + 5, 18), (i + 2, 21)], INKR[2])
    c = SKY[2]
    m = Cv(36, 28)
    m.rect(5, 6, 17, 12, c)                                # motor
    for j in range(5):
        m.hl(5, 6 + j * 2 + 1, 17, shade(c, -0.25))
        m.hl(5, 6 + j * 2, 17, shade(c, 0.12))
    m.hl(6, 5, 15, shade(c, 0.4))
    m.rect(3, 7, 3, 10, shade(c, -0.2))
    m.rect(9, 2, 8, 4, INKR[3])
    m.hl(9, 2, 8, INKR[4])
    m.rect(22, 11, 6, 3, STEEL[4])
    m.hl(22, 11, 6, STEEL[5])
    m.hl(22, 13, 6, STEEL[1])
    s.lay(m)
    d = Cv(36, 28)                                         # coupling disc
    d.disc(30, 12, 3.4, 6.4, STEEL[2])
    d.disc(29, 12, 2.6, 5.6, STEEL[4])
    d.disc(29, 12, 1.2, 1.8, INKR[1])
    s.lay(d)
    s.rect(11, 9, 6, 4, WHITE)
    s.hl(12, 10, 4, INKR[3])
    s.line(11, 3, 2, 8, RED[2])
    s.line(2, 8, 1, 17, RED[2])
    add("motor_rig", s)


def antenna_dish() -> None:
    s = Cv(32, 42)
    s.line(15, 26, 6, 41, STEEL[2])                        # tripod
    s.line(16, 26, 26, 41, STEEL[2])
    s.line(15, 26, 5, 41, STEEL[4])
    s.vl(16, 26, 13, STEEL[1])
    s.hl(9, 36, 14, STEEL[1])
    s.rect(13, 21, 6, 6, INKR[3])
    d = Cv(32, 42)
    d.disc(14, 13, 13.5, 12.6, STEEL[4])
    d.disc(15, 14, 12, 11, PLASTER[3])
    d.disc(16.5, 15.5, 9.4, 8.6, PLASTER[2])
    d.disc(18, 17, 6, 5.4, PLASTER[1])
    ring(d, 14, 13, 13, STEEL[5], 0.94, 1)
    d.line(5, 20, 22, 8, STEEL[2])                         # feed arm
    d.line(24, 21, 22, 8, STEEL[2])
    s.lay(d)
    f = Cv(32, 42)
    f.rect(20, 5, 5, 5, RED[2])
    f.hl(20, 5, 5, RED[4])
    s.lay(f)
    s.rect(6, 17, 5, 3, SKY[3])                            # sticker of the radio club
    s.put(7, 18, WHITE)
    s.line(18, 27, 22, 34, INKR[2])
    s.line(22, 34, 17, 39, INKR[2])
    add("antenna_dish", s)


def switch_panel() -> None:
    c = STEEL[3]
    s = Cv(24, 27)
    for x in (6, 15):                                      # conduits up to the wall top
        s.rect(x, 0, 2, 3, STEEL[2])
        s.vl(x, 0, 3, STEEL[4])
    plate(s, 0, 3, 24, 24, c, 0.35, -0.35)
    s.frame(2, 5, 20, 20, shade(c, -0.3))
    s.rect(4, 7, 16, 8, INKR[1])
    for i in range(5):                                     # breakers, one down
        s.rect(5 + i * 3, 8, 2, 6, INKR[3])
        s.rect(5 + i * 3, 8 if i != 3 else 12, 2, 2, RED[3] if i == 3 else WHITE)
    q = Cv(24, 27)
    q.poly([(4, 24), (12, 24), (8, 17)], AWN[3])
    q.vl(8, 19, 3, INKR[1])
    q.put(8, 23, INKR[1])
    s.lay(q)
    s.rect(17, 17, 3, 4, INKR[2])
    s.rect(18, 16, 1, 3, STEEL[5])
    s.rect(14, 22, 6, 2, WHITE)
    s.hl(15, 22, 4, SKY[2])
    add("switch_panel", s, kind="wall", up=4)


def draw() -> None:
    for f in (canteen_table, canteen_counter, stove, kitchen_sink, tray_rack, stack, stack_end, stack_fallen, study_table, book_cart, card_gate,
              lab_bench, solder_bench, cable_reel, transformer, osc_cart, workbench, drill_press, motor_rig, antenna_dish, switch_panel):
        f()
