"""Sports centre: fitness room, court, showers and washrooms; ping-pong table and stands."""
from __future__ import annotations

import math

from place_kit import (AWN, DENIM, INKR, LEAF, LED, ORG, PLASTER, RED, SKY, STEEL, STONE, TILE, TRACK, VIO, WHITE, WOOD, Cv, add, bar, box, leg, lerp_c, mug,
                       plate, ring, shade, text, tube)

IRON = INKR[2]
PAD_ = lerp_c(INKR[2], DENIM[1], 0.5)                      # vinyl of the machines
WARE = PLASTER[4]                                          # glazed white


# --------------------------------------------------------------------------
# Fitness room
# --------------------------------------------------------------------------
def treadmill() -> None:
    s = Cv(24, 37)
    s.poly([(4, 13), (19, 13), (21, 33), (2, 33)], STEEL[1])               # deck runs away from us
    s.poly([(5, 13), (18, 13), (19, 32), (4, 32)], INKR[1])
    for y in range(14, 32, 4):
        s.hl(5, y, 14, INKR[2])
    s.line(3, 13, 1, 33, STEEL[4])
    s.line(20, 13, 22, 33, STEEL[2])
    s.rect(1, 33, 22, 4, STEEL[2])
    s.hl(1, 33, 22, STEEL[4])
    s.hl(1, 36, 22, INKR[1])
    s.hl(6, 34, 5, RED[2])
    for x in (2, 19):                                      # uprights and hand rails
        s.rect(x, 5, 3, 17, STEEL[3])
        s.vl(x, 5, 17, STEEL[5])
        s.vl(x + 2, 5, 17, STEEL[1])
        s.rect(x, 16, 3, 4, INKR[1])
    t = Cv(24, 37)
    t.rect(1, 0, 22, 8, INKR[2])                           # console
    t.hl(1, 0, 22, INKR[4])
    t.rect(7, 1, 9, 4, SKY[1])
    t.line(9, 4, 11, 1, SKY[2])
    t.put(18, 2, RED[3])
    t.put(20, 2, STEEL[4])
    t.hl(6, 6, 11, STEEL[1])
    s.lay(t)
    t = Cv(24, 37)                                         # towel somebody meant to come back for
    t.poly([(17, 9), (22, 9), (22, 22), (17, 20)], WHITE)
    t.vl(21, 10, 11, PLASTER[2])
    t.hl(17, 17, 5, SKY[3])
    s.lay(t)
    add("treadmill", s)


def exercise_bike() -> None:
    s = Cv(24, 32)
    s.rect(1, 29, 6, 3, INKR[1])
    s.rect(16, 29, 7, 3, INKR[1])
    s.hl(1, 29, 6, STEEL[2])
    s.hl(16, 29, 7, STEEL[2])
    s.rect(3, 27, 17, 2, STEEL[3])
    s.hl(3, 27, 17, STEEL[5])
    s.line(6, 27, 8, 14, STEEL[2])                         # seat post
    s.line(7, 27, 9, 14, STEEL[4])
    s.line(9, 18, 17, 12, RED[2])                          # frame
    s.line(9, 19, 17, 13, RED[1])
    s.line(17, 24, 18, 6, STEEL[2])
    s.line(18, 24, 19, 6, STEEL[4])
    w = Cv(24, 32)
    w.disc(15.5, 21, 6.6, 6.6, INKR[2])                    # flywheel
    ring(w, 15.5, 21, 6.6, STEEL[3], 1, 1.3)
    w.disc(15.5, 21, 3.2, 3.2, RED[2])
    w.disc(15, 20.4, 1.5, 1.5, STEEL[5])
    s.lay(w)
    s.line(12, 21, 9, 24, STEEL[4])                        # crank, pedal
    s.rect(7, 24, 4, 2, INKR[0])
    t = Cv(24, 32)
    t.rect(3, 11, 10, 3, INKR[2])                          # saddle
    t.hl(3, 11, 9, INKR[4])
    t.rect(4, 14, 5, 1, INKR[1])
    t.rect(16, 2, 6, 5, INKR[2])                           # display
    t.rect(17, 3, 4, 2, TILE[1])
    t.line(17, 8, 12, 6, STEEL[4])                         # handle
    t.rect(10, 5, 4, 2, INKR[1])
    s.lay(t)
    s.rect(20, 14, 3, 6, SKY[4])                           # bottle in its holder
    s.hl(20, 13, 3, RED[3])
    s.vl(20, 14, 6, SKY[5])
    add("exercise_bike", s, 12)


def bench_press() -> None:
    s = Cv(38, 27)
    for x in (9, 26):                                      # uprights
        s.rect(x, 1, 3, 17, AWN[2])
        s.vl(x, 1, 17, AWN[4])
        s.vl(x + 2, 1, 17, AWN[1])
        s.rect(x - 1, 16, 5, 3, STEEL[1])
    t = Cv(38, 27)
    t.poly([(14, 8), (24, 8), (25, 22), (13, 22)], PAD_)   # pad, split at the head and taped
    t.rect(13, 22, 12, 2, shade(PAD_, -0.35))
    t.line(14, 8, 13, 21, shade(PAD_, 0.4))
    t.hl(14, 8, 10, shade(PAD_, 0.4))
    t.rect(17, 11, 5, 3, STEEL[3])
    t.hl(17, 11, 5, STEEL[4])
    t.hl(14, 17, 10, shade(PAD_, -0.2))
    s.lay(t)
    leg(s, 14, 27, 3, STEEL[2])
    leg(s, 22, 27, 3, STEEL[2])
    b = Cv(38, 27)                                         # bar, loaded unevenly
    b.hl(0, 4, 38, STEEL[5])
    b.hl(0, 5, 38, STEEL[2])
    for x, r, c in ((3, 6, RED[2]), (6, 4, INKR[3]), (32, 6, RED[2]), (29, 5, SKY[2])):
        b.rect(x, 5 - r, 3, 2 * r, c)
        b.vl(x, 5 - r, 2 * r, shade(c, 0.35))
        b.vl(x + 2, 5 - r, 2 * r, shade(c, -0.3))
    s.lay(b)
    s.put(4, 4, STEEL[5])
    s.put(33, 4, STEEL[5])
    add("bench_press", s)


def dumbbell(s: Cv, x: int, y: int, c, r: int = 3) -> None:
    """End-on pair, y = row below."""
    for k in (0, 5):
        s.rect(x + k, y - 2 * r + 1, 4, 2 * r - 1, c)
        s.hl(x + k + 1, y - 2 * r, 2, shade(c, 0.4))
        s.vl(x + k, y - 2 * r + 2, 2 * r - 3, shade(c, 0.25))
        s.hl(x + k, y - 1, 4, shade(c, -0.35))
    s.hl(x + 4, y - r, 1, STEEL[5])


def weight_rack() -> None:
    s = Cv(44, 36)
    for x in (0, 41):
        s.rect(x, 2, 3, 32, STEEL[1])
        s.vl(x, 2, 32, STEEL[3])
        s.rect(x - 1, 33, 5, 3, INKR[1])
    for y in (11, 21, 31):
        s.rect(2, y, 40, 3, STEEL[2])
        s.hl(2, y, 40, STEEL[4])
        s.hl(2, y + 2, 40, STEEL[0])
    rows = ((11, 2, (INKR[3], INKR[3], RED[2], RED[2])), (21, 3, (SKY[2], SKY[2], None, AWN[2])), (31, 3, (INKR[3], None, INKR[3], INKR[3])))
    for y, r, cols in rows:
        for i, c in enumerate(cols):
            if c is not None:
                dumbbell(s, 3 + i * 10, y, c, r + (y == 31))
    s.rect(23, 27, 7, 2, WHITE)                            # chalk block and its dust
    s.hl(23, 28, 7, PLASTER[1])
    s.rect(25, 18, 5, 3, STEEL[3])                         # collar clip in the empty place
    s.rect(26, 19, 3, 1, INKR[1])
    f = Cv(44, 36)                                         # one set down on the floor
    dumbbell(f, 9, 36, INKR[3], 3)
    s.lay(f)
    add("weight_rack", s)


def ball(s: Cv, cx: float, cy: float, r: float, kind: str) -> None:
    b = Cv(s.ow, s.oh)
    if kind == "b":                                        # basketball
        b.disc(cx, cy, r, r, ORG[2])
        b.disc(cx - 0.8, cy - 0.8, r - 1.4, r - 1.4, ORG[3])
        b.vl(int(cx), int(cy - r) + 1, int(2 * r) - 1, WOOD[1])
        b.hl(int(cx - r) + 1, int(cy), int(2 * r) - 1, WOOD[1])
    elif kind == "v":                                      # volleyball
        b.disc(cx, cy, r, r, WHITE)
        b.line(int(cx - r) + 1, int(cy), int(cx), int(cy + r) - 1, SKY[3])
        b.line(int(cx - 1), int(cy - r) + 1, int(cx + r) - 2, int(cy), SKY[3])
        b.put(int(cx + 1), int(cy + 1), AWN[2])
        b.put(int(cx + 2), int(cy + 1), AWN[2])
    else:                                                  # football
        b.disc(cx, cy, r, r, PLASTER[3])
        b.rect(int(cx) - 1, int(cy) - 1, 2, 2, INKR[2])
        b.put(int(cx + r) - 2, int(cy), INKR[2])
        b.put(int(cx - r) + 1, int(cy) + 1, INKR[2])
    s.lay(b)


def ball_rack() -> None:
    s = Cv(40, 32)
    for x in (1, 36):
        s.disc(x + 1.5, 30.4, 1.8, 1.8, INKR[1])
        s.rect(x, 1, 3, 28, STEEL[2])
        s.vl(x, 1, 28, STEEL[4])
        s.vl(x + 2, 1, 28, STEEL[1])
    for i, k in enumerate("bbvb"):
        ball(s, 8 + i * 8, 9, 4.2, k)
    for i, k in enumerate("vfb"):
        ball(s, 8 + i * 8, 22, 4.2, k)
    d = Cv(40, 32)                                         # flat one
    d.disc(32, 25, 4.4, 2.2, ORG[1])
    d.hl(29, 24, 5, ORG[2])
    s.lay(d)
    for y in (11, 24):
        bar(s, 1, y, 38, STEEL[4])
        s.hl(1, y + 2, 38, STEEL[1])
    s.rect(14, 26, 12, 3, AWN[4])
    s.hl(16, 27, 8, AWN[1])
    add("ball_rack", s)


def punch_bag() -> None:
    s = Cv(18, 48)
    s.disc(9, 44, 8.6, 3.6, INKR[1])
    s.rect(1, 40, 16, 4, INKR[2])
    s.disc(9, 40, 8, 2.8, INKR[3])
    s.rect(7, 35, 4, 5, STEEL[2])
    s.vl(7, 35, 5, STEEL[4])
    b = Cv(18, 48)
    tube(b, 2, 4, 14, 32, [RED[0], RED[1], RED[2], RED[3]])
    b.disc(9, 4.4, 7, 2.6, RED[2])
    b.disc(9, 4, 5, 1.4, RED[1])
    b.disc(9, 36, 7, 1.8, RED[1])
    b.rect(2, 10, 14, 1, RED[1])
    b.rect(2, 29, 14, 1, RED[1])
    b.rect(2, 16, 14, 6, STEEL[3])                         # wrapped where everybody hits it
    b.hl(2, 16, 14, STEEL[4])
    b.hl(2, 19, 14, STEEL[2])
    b.vl(15, 16, 6, STEEL[1])
    b.line(4, 21, 9, 17, STEEL[4])
    b.disc(9.5, 25.6, 1.8, 1.4, RED[1])                    # dent
    s.lay(b)
    add("punch_bag", s)


def yoga_mats() -> None:
    s = Cv(28, 21)
    rolls = ((4, 16, VIO[3]), (13.5, 16, TILE[3]), (23, 16, SKY[3]), (8.5, 8.5, RED[4]), (18.5, 8.5, TILE[4]))
    for cx, cy, c in rolls:
        t = Cv(28, 21)
        t.disc(cx + 0.5, cy - 2.6, 4.4, 4, shade(c, 0.3))
        t.disc(cx, cy, 4.6, 4.6, c)
        ring(t, cx, cy, 4.6, shade(c, 0.25), 1, 0.8)
        ring(t, cx, cy, 3, shade(c, -0.35), 1, 0.9)
        t.put(int(cx), int(cy), shade(c, -0.4))
        s.lay(t)
    t = Cv(28, 21)                                         # strap hanging down
    t.vl(20, 3, 8, INKR[2])
    s.lay(t, ink=False)
    s.put(20, 10, STEEL[5])
    add("yoga_mats", s)


# --------------------------------------------------------------------------
# Court
# --------------------------------------------------------------------------
def hoops() -> None:
    for side in ("hoop_l", "hoop_r"):
        s = Cv(28, 62)
        left = side == "hoop_l"
        fx = (lambda x: x) if left else (lambda x: 27 - x)

        def slab(c, x0, y0, w, h, col, t=None):
            x = x0 if left else 28 - x0 - w
            (t or s).rect(x, y0, w, h, col)

        slab(s, 0, 54, 15, 8, SKY[2])                      # weighted base with padding
        slab(s, 0, 51, 15, 3, SKY[3])
        slab(s, 0, 51, 15, 1, SKY[4])
        slab(s, 0, 61, 15, 1, SKY[0])
        s.vl(0 if left else 13, 54, 7, SKY[3])
        slab(s, 3, 56, 5, 2, WHITE)
        s.rect(5 if left else 20, 26, 3, 25, STEEL[3])     # post
        s.vl(5 if left else 20, 26, 25, STEEL[5])
        s.vl(7 if left else 22, 26, 25, STEEL[1])
        slab(s, 4, 38, 5, 12, RED[2])                      # padding on the post
        s.vl(4 if left else 19, 38, 12, RED[3])
        s.vl(8 if left else 23, 38, 12, RED[1])
        for d in range(3):                                 # arm
            s.line(fx(5), 28 + d, fx(15), 13 + d, (STEEL[5], STEEL[3], STEEL[1])[d])
        s.line(fx(7), 34, fx(15), 22, STEEL[2])
        b = Cv(28, 62)                                     # board, seen almost from its edge
        b.poly([(fx(15), 3), (fx(18), 0), (fx(18), 19), (fx(15), 23)], WHITE)
        b.line(fx(18), 1, fx(18), 19, PLASTER[2])
        b.line(fx(15), 4, fx(15), 22, STEEL[3])
        b.vl(fx(17), 9, 6, RED[2])
        s.lay(b)
        r = Cv(28, 62)
        r.hl(min(fx(19), fx(27)), 16, 9, RED[3])
        r.hl(min(fx(19), fx(27)), 17, 9, RED[2])
        s.lay(r)
        for i in range(4):                                 # net, two knots torn
            s.line(fx(19 + i * 2), 18, fx(21 + i), 25, WHITE)
            if i:
                s.line(fx(20 + i * 2), 18, fx(20 + i), 25, PLASTER[2])
        s.put(fx(25), 26, WHITE)
        s.put(fx(25), 27, PLASTER[2])
        add(side, s, 7 if left else 20)


def net_post() -> None:
    s = Cv(12, 36)
    s.disc(5.5, 33, 5.4, 2.8, INKR[2])
    s.hl(1, 34, 9, INKR[1])
    s.rect(4, 0, 3, 32, STEEL[3])
    s.vl(4, 0, 32, STEEL[5])
    s.vl(6, 0, 32, STEEL[1])
    s.rect(3, 12, 5, 18, AWN[2])                           # pad
    s.vl(3, 12, 18, AWN[4])
    s.vl(7, 12, 18, AWN[1])
    s.hl(3, 20, 5, AWN[1])
    s.rect(7, 6, 3, 3, STEEL[2])                           # crank
    s.line(9, 8, 10, 12, STEEL[4])
    s.put(10, 12, RED[2])
    s.hl(2, 2, 3, STEEL[2])
    s.line(2, 3, 1, 9, PLASTER[3])                         # rope end
    s.put(1, 10, PLASTER[1])
    add("net_post", s, 5)


def gym_bench() -> None:
    s = Cv(44, 15)
    for x in (4, 37):
        s.rect(x, 8, 3, 7, STEEL[1])
        s.vl(x, 8, 7, STEEL[3])
        s.hl(x - 1, 14, 5, INKR[1])
    s.hl(7, 11, 30, STEEL[1])
    s.rect(0, 2, 44, 5, WOOD[4])
    s.hl(0, 2, 44, WOOD[5])
    s.hl(0, 4, 44, WOOD[2])
    s.rect(0, 7, 44, 2, WOOD[2])
    s.hl(0, 8, 44, WOOD[1])
    t = Cv(44, 15)                                         # towel and bottle
    t.poly([(8, 1), (16, 1), (16, 11), (8, 10)], TILE[4])
    t.hl(8, 1, 8, TILE[5])
    t.hl(8, 8, 8, WHITE)
    t.vl(15, 2, 9, TILE[3])
    s.lay(t)
    t = Cv(44, 15)
    t.rect(31, 0, 7, 3, SKY[4])                            # rolled over
    t.hl(31, 0, 7, SKY[5])
    t.vl(38, 0, 3, RED[2])
    s.lay(t)
    add("gym_bench", s)


def scoreboard() -> None:
    s = Cv(48, 30)
    s.rect(0, 0, 48, 30, TILE[0])
    s.frame(0, 0, 48, 30, WOOD[3])
    s.hl(0, 0, 48, WOOD[4])
    s.hl(0, 29, 48, WOOD[1])
    for ch, x in (("主", 7), ("客", 29)):
        put_text(s, ch, x, 1, PLASTER[3])
    for x, n in ((4, "4"), (13, "2"), (26, "3"), (35, "8")):               # flip numbers, no power needed
        s.rect(x, 14, 8, 13, WHITE)
        s.hl(x, 26, 8, PLASTER[1])
        s.hl(x, 20, 8, PLASTER[2])
        put_text(s, n, x + 1, 14, RED[2] if x < 24 else SKY[2])
        s.put(x + 2, 13, STEEL[4])
        s.put(x + 5, 13, STEEL[4])
    s.rect(23, 17, 2, 2, AWN[3])
    s.rect(23, 22, 2, 2, AWN[3])
    add("scoreboard", s, kind="wall", up=2)


def put_text(s: Cv, t: str, x: int, y: int, c, size: int = 12) -> None:
    """Cubic 11 on a Cv: text() draws through put(), which already shifts by the margin."""
    text(s, t, x, y, c, size)


# --------------------------------------------------------------------------
# Showers and washrooms
# --------------------------------------------------------------------------
def shower_stall() -> None:
    side = lerp_c(TILE[4], PLASTER[4], 0.55)
    for name in ("shower_stall", "shower_stall_open"):
        s = Cv(28, 46)
        s.rect(2, 6, 24, 38, TILE[3])                      # tiled inside
        s.rect(2, 6, 24, 8, TILE[2])
        for y in range(8, 38, 5):
            s.hl(3, y, 22, TILE[4])
        for x in range(6, 25, 5):
            s.vl(x, 8, 30, TILE[4])
        s.vl(2, 6, 36, TILE[1])
        s.vl(3, 6, 36, TILE[2])
        s.rect(3, 37, 22, 7, STONE[4])                     # tray
        s.hl(3, 37, 22, STONE[1])
        s.hl(3, 43, 22, STONE[3])
        if name.endswith("open"):
            s.vl(17, 11, 9, STEEL[4])                      # pipe, head, tap, soap
            s.vl(18, 11, 9, STEEL[1])
            s.hl(12, 10, 7, STEEL[4])
            s.rect(10, 11, 5, 2, STEEL[3])
            s.hl(10, 13, 5, STEEL[1])
            s.rect(15, 20, 6, 3, STEEL[4])
            s.put(15, 21, RED[2])
            s.put(20, 21, SKY[2])
            s.rect(9, 26, 6, 2, WHITE)
            s.rect(10, 24, 3, 2, RED[4])
            s.rect(13, 40, 4, 2, STEEL[1])
            s.put(12, 17, SKY[5])
            s.put(12, 31, SKY[5])
            c = Cv(28, 46)                                 # curtain pushed to the left
            c.rect(2, 10, 6, 29, WHITE)
            for x in (3, 6):
                c.vl(x, 10, 29, PLASTER[2])
            c.hl(2, 38, 6, PLASTER[1])
            for y in range(13, 37, 6):
                c.put(4, y, SKY[3])
                c.put(5, y + 3, SKY[3])
            s.lay(c)
        else:
            c = Cv(28, 46)
            c.rect(2, 10, 24, 29, WHITE)
            for x in (5, 9, 14, 18, 23):                   # folds
                c.vl(x, 11, 28, PLASTER[2])
                c.vl(x + 1, 11, 28, PLASTER[3])
            c.hl(2, 38, 24, PLASTER[1])
            for y in range(13, 37, 6):
                for x in (3, 11, 20):
                    c.put(x, y, SKY[3])
                    c.put(x + 4, y + 3, SKY[3])
            c.rect(16, 33, 7, 5, PLASTER[2])               # mould at the hem
            c.put(17, 36, TILE[2])
            c.put(20, 35, TILE[2])
            c.put(21, 37, TILE[2])
            s.lay(c)
        for x in range(4, 25, 4):                          # rings on the rail
            s.put(x, 9, INKR[2])
        s.rect(1, 7, 26, 2, STEEL[4])
        s.hl(1, 8, 26, STEEL[2])
        for x in (0, 25):                                  # partitions
            s.rect(x, 0, 3, 8, shade(side, 0.25))
            s.rect(x, 8, 3, 36, side)
            s.vl(x, 8, 36, shade(side, 0.4))
            s.vl(x + 2, 8, 36, shade(side, -0.25))
            s.rect(x, 43, 3, 3, STEEL[2])
        add(name, s)


def basin_row() -> None:
    s = Cv(44, 32)
    s.rect(1, 0, 42, 12, STEEL[2])                         # mirror
    s.rect(2, 1, 40, 10, SKY[4])
    s.poly([(4, 10), (11, 1), (17, 1), (10, 10)], SKY[5])
    s.poly([(27, 10), (34, 1), (36, 1), (29, 10)], SKY[5])
    s.hl(2, 10, 40, SKY[3])
    s.line(36, 1, 33, 5, STEEL[1])                         # crack
    s.line(33, 5, 37, 7, STEEL[1])
    s.line(33, 5, 30, 6, STEEL[1])
    s.line(37, 7, 36, 10, STEEL[1])
    s.rect(0, 14, 44, 9, WARE)
    s.hl(0, 14, 44, shade(WARE, 0.5))
    s.rect(0, 23, 44, 4, PLASTER[2])
    s.hl(0, 23, 44, PLASTER[3])
    s.hl(0, 26, 44, PLASTER[0])
    for i in range(3):
        x = 7 + i * 15
        s.disc(x, 19, 5.6, 2.8, PLASTER[2])
        s.disc(x, 19.4, 4.6, 2, PLASTER[1])
        s.put(x, 20, INKR[2])
        s.rect(x - 1, 13, 2, 4, STEEL[3])
        s.vl(x - 1, 13, 4, STEEL[5])
        s.vl(x, 27, 3, STEEL[2])                           # drain pipe
        s.hl(x, 29, 3, STEEL[2])
        s.vl(x + 1, 27, 2, STEEL[4])
    s.rect(1, 27, 2, 5, STEEL[1])
    s.rect(41, 27, 2, 5, STEEL[1])
    s.rect(14, 12, 3, 4, TILE[3])                          # soap
    s.put(15, 11, WHITE)
    s.put(22, 18, SKY[4])                                  # it drips
    add("basin_row", s)


def toilet_stall() -> None:
    c = lerp_c(SKY[3], PLASTER[3], 0.3)
    for name in ("toilet_stall", "toilet_stall_open"):
        s = Cv(22, 46)
        s.rect(2, 6, 18, 38, PLASTER[2])
        s.rect(2, 6, 18, 6, PLASTER[1])
        for y in range(14, 38, 6):
            s.hl(3, y, 16, PLASTER[3])
        s.rect(2, 39, 18, 5, STONE[3])
        s.hl(2, 39, 18, STONE[1])
        if name.endswith("open"):
            t = Cv(22, 46)                                 # bowl with the seat up, cistern
            t.rect(9, 19, 10, 7, WARE)
            t.hl(9, 19, 10, shade(WARE, 0.5))
            t.vl(18, 20, 6, PLASTER[2])
            t.put(11, 20, STEEL[2])
            t.disc(14, 31, 5, 3.6, WARE)
            t.disc(14, 30.6, 3.4, 2.2, PLASTER[1])
            t.disc(14, 31, 2.4, 1.4, SKY[3])
            t.rect(11, 34, 6, 6, PLASTER[3])
            t.vl(16, 34, 6, PLASTER[1])
            s.lay(t)
            s.rect(16, 14, 3, 3, WHITE)                    # paper, unrolled to the floor
            s.vl(17, 17, 2, WHITE)
            s.poly([(2, 11), (7, 9), (7, 44), (2, 42)], shade(c, -0.18))   # door swung in
            s.vl(7, 9, 35, shade(c, 0.3))
            s.vl(2, 11, 31, shade(c, -0.4))
            s.rect(5, 25, 2, 3, STEEL[4])
            s.line(3, 18, 5, 17, WHITE)                    # scribbles
            s.line(3, 21, 5, 20, RED[4])
        else:
            plate(s, 3, 10, 16, 31, c, 0.3, -0.3)
            s.rect(4, 38, 14, 2, shade(c, -0.12))
            s.rect(14, 24, 4, 3, STEEL[4])
            s.hl(14, 26, 4, STEEL[1])
            s.put(15, 25, RED[2])                          # taken
            s.rect(6, 15, 6, 5, WHITE)                     # leaflet
            s.hl(7, 16, 4, TILE[2])
            s.hl(7, 18, 3, INKR[4])
            s.line(6, 33, 9, 29, shade(c, -0.3))
        for x in (0, 19):
            s.rect(x, 0, 3, 8, shade(c, 0.45))
            s.rect(x, 8, 3, 36, shade(c, 0.12))
            s.vl(x, 8, 36, shade(c, 0.35))
            s.vl(x + 2, 8, 36, shade(c, -0.3))
            s.rect(x, 43, 3, 3, STEEL[2])
        s.rect(0, 7, 22, 2, shade(c, 0.3))
        s.hl(0, 8, 22, shade(c, -0.25))
        add(name, s)


# --------------------------------------------------------------------------
# Extra
# --------------------------------------------------------------------------
def pingpong() -> None:
    c = SKY[2]
    s = Cv(56, 32)
    for x in (5, 48):
        leg(s, x, 32, 10, STEEL[2])
        leg(s, x + 1, 27, 4, STEEL[1], 1)
    s.hl(7, 28, 42, STEEL[1])
    s.rect(0, 4, 56, 16, c)
    s.frame(0, 4, 56, 16, WHITE)
    s.hl(1, 11, 54, WHITE)
    s.rect(0, 20, 56, 2, shade(c, -0.4))
    s.rect(4, 6, 14, 3, shade(c, 0.08))
    s.rect(33, 14, 17, 3, shade(c, 0.08))
    n = Cv(56, 32)                                         # net
    n.rect(27, 0, 2, 20, PLASTER[3])
    n.vl(27, 0, 20, WHITE)
    for y in range(2, 20, 2):
        n.put(28, y, STEEL[2])
    n.rect(26, 19, 4, 3, INKR[2])
    s.lay(n)
    b = Cv(56, 32)
    b.disc(11, 14, 3.2, 2.8, RED[2])
    b.hl(9, 12, 3, RED[4])
    b.rect(14, 14, 4, 2, WOOD[4])
    s.lay(b)
    s.rect(42, 8, 2, 2, ORG[3])
    s.put(42, 8, WHITE)
    add("pingpong", s)


def bleacher() -> None:
    """Three steps; both ends are cut straight so that pieces join."""
    s = Cv(64, 36)
    for j, y in enumerate((0, 12, 24)):
        s.rect(0, y, 64, 6, STONE[4])
        s.hl(0, y, 64, STONE[5])
        s.rect(0, y + 6, 64, 6, STONE[2])
        s.hl(0, y + 6, 64, STONE[1])
        s.hl(0, y + 11, 64, STONE[1])
        for i in range(4):                                 # seat shells, two bleached by the sun
            x = i * 16 + 2
            c = SKY[2] if (i * 3 + j) % 7 != 2 else SKY[3]
            if (i, j) == (2, 1):
                s.rect(x + 1, y + 2, 2, 2, STEEL[2])       # one torn out, bolts left
                s.rect(x + 9, y + 2, 2, 2, STEEL[2])
                continue
            s.rect(x - 1, y + 1, 14, 8, INKR[1])
            s.rect(x, y + 1, 12, 4, c)
            s.hl(x, y + 1, 12, shade(c, 0.4))
            s.rect(x, y + 5, 12, 3, shade(c, 0.16))
            s.hl(x, y + 5, 12, shade(c, -0.4))
            s.hl(x, y + 7, 12, shade(c, -0.25))
    s.rect(37, 14, 5, 3, WHITE)                            # programme, cup
    s.hl(38, 15, 3, RED[2])
    s.rect(46, 32, 3, 3, AWN[3])
    s.line(20, 30, 24, 33, STONE[1])
    s.outline()
    s.clear(-s.p, -s.p, s.p, s.h)
    s.clear(64, -s.p, s.p, s.h)
    add("bleacher", s, ink=False)


def mop_bucket() -> None:
    s = Cv(18, 28)
    s.line(12, 0, 8, 18, WOOD[3])
    s.line(13, 0, 9, 18, WOOD[5])
    b = Cv(18, 28)
    b.poly([(1, 14), (16, 14), (14, 26), (3, 26)], AWN[2])
    b.vl(3, 16, 9, AWN[4])
    b.vl(13, 16, 9, AWN[1])
    b.rect(1, 13, 15, 2, AWN[3])
    b.rect(2, 14, 13, 2, SKY[1])
    b.rect(9, 11, 7, 4, STEEL[3])                          # wringer
    b.hl(9, 11, 7, STEEL[5])
    b.hl(4, 21, 9, AWN[1])
    for x in (4, 12):
        b.disc(x + 0.5, 26.6, 1.5, 1.5, INKR[1])
    s.lay(b)
    s.rect(7, 13, 4, 4, PLASTER[2])
    s.put(6, 16, PLASTER[3])
    s.put(8, 17, PLASTER[3])
    s.put(10, 17, PLASTER[1])
    add("mop_bucket", s)


def wet_sign() -> None:
    s = Cv(12, 17)
    s.poly([(4, 1), (8, 1), (10, 15), (8, 15)], AWN[1])
    s.poly([(3, 0), (7, 0), (9, 16), (0, 16)], AWN[3])
    s.line(3, 0, 0, 15, AWN[4])
    s.hl(4, 1, 3, INKR[2])
    s.poly([(4, 4), (6, 4), (8, 9), (2, 9)], INKR[1])
    s.put(4, 7, AWN[3])
    s.hl(3, 11, 4, INKR[2])
    s.hl(2, 13, 5, INKR[2])
    add("wet_sign", s, 5)


def draw() -> None:
    for f in (treadmill, exercise_bike, bench_press, weight_rack, ball_rack, punch_bag, yoga_mats, hoops, net_post, gym_bench, scoreboard, shower_stall,
              basin_row, toilet_stall, pingpong, bleacher, mop_bucket, wet_sign):
        f()
