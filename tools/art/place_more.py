"""Sprites nobody ordered: they make rooms tell more. Names and foot boxes in scratch/RollCall/props/extra_names.md."""
from __future__ import annotations

import math

from place_bits import DRY, WET
from place_kit import (AWN, DENIM, INKR, LEAF, LED, ORG, PLASTER, RED, SKY, STEEL, STONE, TILE, TRACK, VIO, WHITE, WOOD, Cv, add, books, box, leaves, leg, lerp_c,
                       mug, plate, ring, rng, screen, shade, sheet, text, tube)
from place_out import bicycle
from place_rooms import GREEN, LAMI


def whiteboard() -> None:
    s = Cv(42, 42)
    for x in (3, 36):
        s.rect(x, 0, 3, 38, STEEL[3])
        s.vl(x, 0, 38, STEEL[5])
        s.vl(x + 2, 0, 38, STEEL[1])
        s.rect(x - 3, 37, 9, 2, STEEL[2])
        s.disc(x - 1.5, 40, 1.8, 1.8, INKR[1])
        s.disc(x + 4.5, 40, 1.8, 1.8, INKR[1])
    s.hl(6, 33, 30, STEEL[2])
    s.rect(0, 2, 42, 27, STEEL[4])
    s.hl(0, 2, 42, STEEL[5])
    s.rect(1, 3, 40, 24, WHITE)
    s.hl(1, 26, 40, PLASTER[2])
    s.rect(0, 27, 42, 3, STEEL[3])
    s.hl(0, 27, 42, STEEL[5])
    s.hl(0, 29, 42, STEEL[1])
    s.vl(5, 6, 14, INKR[3])                                # a plan nobody finished
    s.hl(5, 20, 16, INKR[3])
    for a, b in (((6, 18), (10, 15)), ((10, 15), (13, 16)), ((13, 16), (19, 8))):
        s.line(*a, *b, RED[2])
    s.rect(25, 6, 6, 4, SKY[4])
    s.rect(33, 12, 6, 4, AWN[3])
    s.line(29, 10, 34, 12, INKR[3])
    s.rect(24, 17, 6, 4, TILE[4])
    s.line(28, 10, 27, 17, INKR[3])
    for y in (18, 20, 22):
        s.hl(33, y, 5 - (y == 20), INKR[4])
    s.rect(8, 9, 7, 2, PLASTER[3])                         # badly wiped
    s.rect(9, 11, 5, 1, PLASTER[3])
    for x, c in ((10, RED[2]), (15, SKY[2]), (20, INKR[1])):
        s.rect(x, 26, 4, 1, c)
    s.rect(28, 25, 6, 2, DENIM[2])
    add("whiteboard", s)


def projector_screen() -> None:
    s = Cv(56, 31)
    s.rect(0, 0, 56, 4, STEEL[4])                          # case
    s.hl(0, 0, 56, STEEL[5])
    s.hl(0, 3, 56, STEEL[1])
    s.rect(2, 4, 52, 22, INKR[2])
    s.rect(4, 4, 48, 20, WHITE)
    s.vl(51, 4, 20, PLASTER[3])
    s.hl(4, 4, 48, PLASTER[3])
    s.poly([(14, 4), (24, 4), (17, 23), (7, 23)], shade(WHITE, 0.4))
    s.rect(2, 25, 52, 2, STEEL[3])
    s.hl(2, 25, 52, STEEL[5])
    s.vl(28, 27, 2, INKR[3])
    s.put(28, 29, RED[2])
    s.rect(38, 16, 4, 5, PLASTER[3])                       # damp patch
    s.rect(39, 15, 2, 7, PLASTER[3])
    add("projector_screen", s, kind="wall", up=1)


def stock_board() -> None:
    """Prices of the last day: red is up here, green is down."""
    s = Cv(60, 19)
    s.rect(0, 0, 60, 19, INKR[1])
    s.frame(0, 0, 60, 19, STEEL[2])
    s.hl(0, 0, 60, STEEL[4])
    r = rng("stocks")
    for j in range(4):
        y = 2 + j * 4
        for i in range(4):
            x = 3 + i * 14
            c = RED[3] if r.random() < 0.5 else TILE[4]
            if (i, j) == (2, 2):
                s.hl(x, y + 1, 9, INKR[3])                 # dead row
                continue
            s.hl(x, y + 1, 3, AWN[3])
            for k in range(3):
                s.vl(x + 5 + k * 2, y, 3 if r.random() < 0.6 else 2, c)
    for x in (16, 30, 44):
        s.vl(x, 1, 17, INKR[3])
    s.rect(47, 13, 8, 4, WHITE)
    s.hl(48, 14, 6, INKR[3])
    add("stock_board", s, kind="wall", up=9)


def meeting_table() -> None:
    top = lerp_c(WOOD[3], TRACK[2], 0.25)
    s = Cv(64, 36)
    s.poly([(20, 26), (44, 26), (47, 36), (17, 36)], INKR[2])
    s.hl(17, 35, 30, INKR[1])
    s.vl(22, 27, 8, INKR[4])
    t = Cv(64, 36)
    t.poly([(5, 4), (58, 4), (63, 9), (63, 21), (58, 26), (5, 26), (0, 21), (0, 9)], shade(top, -0.35))
    t.poly([(5, 2), (58, 2), (63, 7), (63, 18), (58, 23), (5, 23), (0, 18), (0, 7)], top)
    t.hl(5, 2, 54, shade(top, 0.45))
    t.line(0, 7, 5, 2, shade(top, 0.35))
    t.hl(5, 23, 54, shade(top, 0.2))
    t.poly([(16, 4), (30, 4), (22, 21), (8, 21)], shade(top, 0.1))
    t.rect(29, 11, 7, 4, INKR[2])                          # sockets, conference phone
    t.hl(29, 11, 7, INKR[4])
    s.lay(t)
    t = Cv(64, 36)
    t.poly([(8, 9), (19, 9), (20, 3), (9, 3)], INKR[3])    # laptop somebody never closed
    t.poly([(10, 8), (18, 8), (19, 4), (11, 4)], SKY[1])
    t.poly([(8, 10), (19, 10), (18, 13), (6, 13)], STEEL[3])
    t.hl(8, 11, 9, STEEL[1])
    s.lay(t)
    sheet(s, 40, 5, 9, 6, WHITE, INKR[4], "m1")
    sheet(s, 47, 14, 8, 6, WHITE, SKY[3], "m2")
    s.rect(38, 17, 6, 4, AWN[3])
    s.hl(39, 18, 4, AWN[1])
    mug(s, 26, 20, RED[2], 4, 5)
    mug(s, 53, 10, WHITE, 3, 5)
    add("meeting_table", s)


def office_chair() -> None:
    c = lerp_c(SKY[2], INKR[2], 0.35)
    s = Cv(16, 25)
    s.vl(7, 15, 6, STEEL[3])
    s.vl(8, 15, 6, STEEL[1])
    s.line(7, 20, 1, 23, STEEL[2])
    s.line(8, 20, 14, 23, STEEL[2])
    s.vl(7, 20, 4, STEEL[1])
    for x in (0, 6, 13):
        s.rect(x, 23, 3, 2, INKR[1])
    t = Cv(16, 25)
    t.rect(1, 12, 14, 4, shade(c, -0.1))
    t.hl(1, 12, 14, shade(c, 0.25))
    s.lay(t)
    t = Cv(16, 25)
    t.poly([(3, 0), (12, 0), (13, 2), (13, 11), (2, 11), (2, 2)], c)
    t.hl(3, 0, 9, shade(c, 0.4))
    t.vl(2, 2, 9, shade(c, 0.2))
    t.vl(13, 2, 9, shade(c, -0.3))
    t.hl(4, 7, 8, shade(c, -0.22))
    s.lay(t)
    for x in (0, 14):
        s.rect(x, 8, 2, 3, INKR[2])
        s.put(x, 11, STEEL[2])
    s.hl(5, 3, 6, shade(c, 0.12))                          # sat on for years: shiny back, foam at the seam, tape
    s.hl(4, 5, 8, shade(c, 0.12))
    s.rect(9, 9, 3, 2, STEEL[3])
    s.put(9, 9, STEEL[4])
    s.hl(3, 13, 2, AWN[3])
    add("office_chair", s)


def guitar_stand() -> None:
    s = Cv(16, 31)
    s.line(5, 22, 1, 30, STEEL[2])
    s.line(10, 22, 14, 30, STEEL[2])
    s.hl(3, 26, 10, STEEL[1])
    g = Cv(16, 31)
    g.rect(7, 2, 2, 14, WOOD[1])                           # neck
    g.vl(7, 2, 14, WOOD[2])
    g.rect(6, -1, 4, 4, WOOD[2])
    for y in (0, 2):
        g.put(5, y, STEEL[4])
        g.put(10, y, STEEL[4])
    g.disc(8, 16.5, 4.6, 4, ORG[2])
    g.disc(8, 22.5, 6.2, 5.2, ORG[2])
    g.rect(5, 17, 6, 5, ORG[2])
    g.disc(6.6, 21.4, 3.8, 3.4, ORG[3])
    g.disc(8, 18, 2, 2, INKR[1])
    g.vl(12, 20, 5, ORG[1])
    g.hl(5, 27, 6, ORG[0])
    g.rect(6, 24, 4, 1, WOOD[1])
    s.lay(g)
    s.vl(7, 3, 21, STEEL[5])
    s.vl(8, 16, 8, STEEL[4])
    s.put(12, 22, RED[2])                                  # sticker
    s.put(4, 14, WHITE)
    add("guitar_stand", s)


def canvas_stack() -> None:
    s = Cv(30, 29)
    for x, y, w, h, kind in ((9, 0, 20, 27, 0), (4, 4, 19, 24, 1), (0, 9, 16, 20, 2)):
        t = Cv(30, 29)
        if kind == 0:                                      # seen from its back: stretcher
            t.rect(x, y, w, h, PLASTER[2])
            t.frame(x, y, w, h, WOOD[3])
            t.frame(x + 1, y + 1, w - 2, h - 2, WOOD[4])
            t.hl(x, y + 13, w, WOOD[3])
        elif kind == 1:                                    # evening over the harbour
            t.rect(x, y, w, h, VIO[2])
            t.rect(x, y + 5, w, 6, RED[4])
            t.rect(x, y + 9, w, 3, ORG[4])
            t.rect(x, y + 12, w, h - 12, SKY[2])
            t.disc(x + 13, y + 10, 2.4, 2.4, AWN[4])
            t.frame(x, y, w, h, WHITE)
        else:                                              # a vase, mostly primer
            t.rect(x, y, w, h, WHITE)
            t.vl(x + w - 1, y, h, PLASTER[1])
            t.rect(x + 6, y + 9, 5, 7, TILE[3])
            t.vl(x + 6, y + 9, 7, TILE[4])
            t.disc(x + 6, y + 6, 2.4, 2.4, RED[3])
            t.disc(x + 11, y + 5, 2.4, 2.4, AWN[3])
            t.hl(x + 2, y + 16, 12, STONE[3])
        s.lay(t)
    s.rect(21, 25, 7, 4, STEEL[3])                         # tin with brushes
    s.hl(21, 25, 7, STEEL[5])
    for x, c in ((22, RED[2]), (24, SKY[3]), (26, AWN[2])):
        s.vl(x, 19 + (x % 3), 6, WOOD[4])
        s.put(x, 18 + (x % 3), c)
    s.outline()
    add("canvas_stack", s, 15, ink=False)


def magazine_rack() -> None:
    s = Cv(36, 36)
    s.rect(0, 0, 36, 36, WOOD[2])
    s.hl(0, 0, 36, WOOD[4])
    s.vl(0, 0, 36, WOOD[3])
    s.vl(35, 0, 36, WOOD[1])
    r = rng("mags")
    cols = [RED[3], SKY[3], AWN[3], TILE[3], VIO[3], ORG[2], WHITE, SKY[2]]
    for j in range(3):
        y = 2 + j * 11
        s.rect(2, y, 32, 9, WOOD[1])
        for i in range(4):
            if (i, j) == (2, 1):
                continue                                   # taken along
            x, c = 3 + i * 8, cols[int(r.integers(0, len(cols)))]
            k = 1 if (i + j) % 4 == 1 else 0
            s.rect(x + k, y + k, 6, 8, c)
            s.hl(x + k, y + k, 6, shade(c, 0.45))
            s.rect(x + k + 1, y + k + 2, 4, 1, WHITE if c != WHITE else INKR[3])
            s.rect(x + k + 1 + i % 2, y + k + 4, 3, 2, shade(c, -0.35))
        s.rect(1, y + 7, 34, 3, WOOD[3])
        s.hl(1, y + 7, 34, WOOD[5])
    s.rect(0, 34, 36, 2, WOOD[1])
    t = Cv(36, 36)
    t.rect(21, -2, 10, 3, SKY[3])
    t.hl(21, -2, 10, SKY[5])
    s.lay(t)
    add("magazine_rack", s)


def globe() -> None:
    s = Cv(18, 28)
    s.rect(7, 18, 4, 6, WOOD[2])
    s.vl(7, 18, 6, WOOD[4])
    s.rect(3, 24, 12, 3, WOOD[2])
    s.hl(3, 24, 12, WOOD[4])
    s.hl(3, 26, 12, WOOD[1])
    ring(s, 9, 9, 9, AWN[2], 1, 1.4)
    g = Cv(18, 28)
    g.disc(9, 9, 7.2, 7.2, SKY[3])
    g.disc(7.4, 7.4, 4.4, 4.4, SKY[4])
    for x, y, w, h in ((8, 3, 5, 3), (9, 6, 3, 2), (4, 6, 3, 3), (10, 10, 5, 3), (11, 13, 2, 2), (3, 10, 2, 2)):
        g.rect(x, y, w, h, TILE[3])
        g.hl(x, y, w - 1, TILE[4])
    g.vl(15, 7, 5, SKY[2])
    s.lay(g)
    s.put(12, 9, RED[2])                                   # here
    s.put(4, 2, AWN[4])
    add("globe", s)


def return_box() -> None:
    c = TILE[2]
    s = Cv(20, 32)
    box(s, 0, 31, 20, 7, 23, shade(c, 0.2), c)
    s.rect(1, 31, 3, 1, INKR[1])
    s.rect(16, 31, 3, 1, INKR[1])
    s.rect(3, 11, 14, 5, INKR[1])                          # slot, stuffed
    s.hl(3, 16, 14, shade(c, 0.4))
    t = Cv(20, 32)
    t.poly([(5, 9), (13, 8), (14, 13), (6, 14)], RED[2])
    t.line(5, 9, 13, 8, RED[4])
    t.line(6, 14, 14, 13, WHITE)
    s.lay(t)
    s.rect(4, 19, 12, 8, WHITE)                            # picture of a book and an arrow
    s.rect(6, 22, 4, 3, SKY[2])
    s.rect(10, 22, 4, 3, SKY[3])
    s.vl(10, 20, 2, RED[2])
    s.hl(9, 21, 3, RED[2])
    t = Cv(20, 32)
    t.rect(3, 1, 11, 3, AWN[2])                            # and the ones that did not fit
    t.hl(3, 1, 11, AWN[4])
    t.rect(5, -2, 10, 3, SKY[2])
    t.hl(5, -2, 10, SKY[4])
    s.lay(t)
    add("return_box", s)


def rice_pot() -> None:
    s = Cv(26, 28)
    box(s, 0, 28, 26, 8, 9, STEEL[4], STEEL[2])
    s.rect(3, 22, 20, 4, STEEL[1])
    t = Cv(26, 28)
    tube(t, 2, 6, 14, 14, [RED[0], RED[1], RED[2], RED[3]])
    t.disc(9, 20, 7, 1.6, RED[1])
    t.disc(9, 6, 7, 2.4, STEEL[4])
    t.disc(9, 5, 6, 1.8, STEEL[5])
    t.rect(8, 1, 3, 3, INKR[2])
    t.rect(7, 12, 4, 3, WHITE)
    t.put(8, 13, RED[2])
    s.lay(t)
    t = Cv(26, 28)                                         # soup pot without lid, ladle
    tube(t, 15, 10, 10, 10, STEEL[1:])
    t.disc(20, 10, 5, 1.8, STEEL[4])
    t.disc(20, 10.4, 4, 1.2, ORG[2])
    t.line(21, 10, 24, 2, STEEL[3])
    t.put(24, 1, STEEL[5])
    s.lay(t)
    s.rect(11, 22, 9, 4, AWN[4])                           # help yourself
    s.hl(12, 24, 7, AWN[1])
    add("rice_pot", s)


def menu_board() -> None:
    s = Cv(54, 19)
    s.rect(0, 0, 54, 19, WOOD[1])
    s.frame(0, 0, 54, 19, WOOD[3])
    s.hl(0, 0, 54, WOOD[4])
    r = rng("menu")
    for i, c in enumerate((AWN[4], WHITE, RED[4], WHITE)):
        x = 2 + i * 13
        s.rect(x, 2, 11, 14, c)
        s.rect(x + 1, 3, 9, 6, [ORG[2], LEAF[3], WOOD[3], TILE[3]][i])
        s.disc(x + 5.5, 6, 3.2, 2.2, WHITE)
        s.rect(x + 4, 5, 3, 2, [RED[2], AWN[3], ORG[1], RED[3]][i])
        s.hl(x + 1, 11, int(r.integers(5, 9)), INKR[2])
        s.hl(x + 5, 13, 5, RED[2])
    s.rect(28, 3, 11, 12, WOOD[2])                         # one is sold out and turned over
    s.line(30, 5, 36, 12, WOOD[1])
    add("menu_board", s, kind="wall", up=10)


def beanbag() -> None:
    c = VIO[2]
    s = Cv(22, 17)
    s.disc(11, 11, 11, 6, shade(c, -0.12))
    s.disc(9.5, 7, 7.6, 7, c)
    s.disc(8, 5, 4.6, 4, shade(c, 0.22))
    s.disc(13.5, 10, 6, 3.4, shade(c, 0.12))
    s.hl(9, 9, 8, shade(c, -0.3))
    s.line(3, 13, 8, 10, shade(c, -0.3))
    s.line(17, 5, 19, 10, shade(c, -0.3))
    s.rect(8, -1, 3, 2, shade(c, -0.3))
    t = Cv(22, 17)
    t.poly([(12, 7), (18, 8), (17, 12), (11, 11)], INKR[2])                # game console left in the hollow
    t.poly([(13, 8), (16, 9), (16, 11), (13, 10)], SKY[3])
    t.put(12, 9, RED[3])
    s.lay(t)
    add("beanbag", s)


def chair_fallen() -> None:
    s = Cv(20, 15)
    s.line(13, 4, 19, 2, GREEN)
    s.line(13, 5, 19, 3, shade(GREEN, 0.3))
    s.line(13, 11, 19, 12, GREEN)
    s.line(13, 10, 19, 11, shade(GREEN, 0.3))
    s.vl(18, 3, 9, GREEN)
    t = Cv(20, 15)
    t.poly([(10, 2), (13, 2), (14, 13), (10, 14)], WOOD[2])                # seat on edge
    t.vl(10, 2, 12, WOOD[5])
    t.vl(11, 3, 11, WOOD[4])
    s.lay(t)
    t = Cv(20, 15)
    t.poly([(0, 7), (10, 5), (10, 10), (1, 13)], WOOD[3])                  # back lying towards us
    t.line(0, 7, 10, 5, WOOD[5])
    t.line(1, 12, 10, 10, WOOD[2])
    s.lay(t)
    s.line(3, 9, 6, 8, WOOD[1])
    add("chair_fallen", s)


def bike_fallen() -> None:
    s = Cv(32, 15)
    for cx, c in ((6.5, 0), (24.5, 1)):                    # wheels lie flat, one buckled
        ring(s, cx, 9 + c, 6.4, INKR[1], 0.72, 1.5)
        ring(s, cx, 9 + c, 4.8, STEEL[3], 0.72, 0.8)
        s.put(int(cx), 9 + c, STEEL[5])
    s.line(20, 6, 28, 14, STEEL[2])
    f = Cv(32, 15)
    c = SKY[3]
    f.line(6, 9, 13, 4, c)
    f.line(13, 4, 21, 6, c)
    f.line(13, 5, 17, 11, shade(c, -0.25))
    f.line(17, 11, 21, 6, c)
    f.line(17, 11, 24, 10, shade(c, -0.25))
    f.line(21, 6, 24, 10, c)
    f.line(12, 4, 9, 0, STEEL[4])
    f.line(9, 0, 15, 0, STEEL[4])
    f.rect(8, 0, 2, 2, INKR[1])
    f.rect(21, 3, 6, 3, INKR[2])
    f.hl(21, 3, 5, INKR[4])
    f.line(17, 11, 17, 14, STEEL[3])
    f.rect(16, 14, 3, 1, INKR[1])
    s.lay(f)
    s.rect(1, 13, 4, 2, AWN[3])                            # reflector torn off
    add("bike_fallen", s)


def hand_print() -> None:
    """On a wall: a hand, and the way it slid down."""
    s = Cv(14, 20)
    s.ascii([
        "...d..w.d.....",
        ".d.w..w.w.....",
        ".w.w..w.w.....",
        ".w.ww.wwd..d..",
        ".wwwwwww..ww..",
        ".wwwwwww.ww...",
        "..wwwwwwww....",
        "..wwwwwww.....",
        "..dwwwww......",
        "...wwwwd......",
        "...w.ww.......",
        "...w.wd.......",
        "...d.w........",
        "...d.w.d......",
        ".....w.d......",
        ".....d........",
        ".....d........",
        "..............",
        "...d.d........",
        ".....d........",
    ], {"w": WET, "d": DRY})
    add("hand_print", s, kind="wall", up=8, ink=False)


def draw() -> None:
    for f in (whiteboard, projector_screen, stock_board, meeting_table, office_chair, guitar_stand, canvas_stack, magazine_rack, globe, return_box, rice_pot,
              menu_board, beanbag, chair_fallen, bike_fallen, hand_print):
        f()
