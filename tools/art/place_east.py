"""Things of the new campus: the bell, the ward, the swimming hall, the laboratory, the lake and the fields.

Registered like the ones of place_dorm.py (same @piece); importing this file before the atlas is built is all it takes.
"""
from __future__ import annotations

from place_dorm import CARD, CREAM, GLOW, piece, pillow
from place_kit import (AWN, DENIM, INKR, LEAF, LED, ORG, PLASTER, RED, SKIN, SKY, STEEL, STONE, TILE, TRACK, VIO, WHITE, WOOD, Cv, box, leg, lerp_c,
                       plate, rgb, ring, rng, screen, shade, text)

GREEN = rgb("#1f7a5c")
BRONZE = rgb("#a9743a")
MINT = rgb("#a9d3c4")


# --------------------------------------------------------------------------
# Road signs: which way the new campus lies, and which way back
# --------------------------------------------------------------------------
def road_sign(s, words, right) -> None:
    for x in (12, 53):
        s.rect(x, 14, 3, 32, STEEL[3]), s.vl(x, 14, 32, STEEL[5]), s.vl(x + 2, 14, 32, STEEL[1]), s.rect(x - 1, 44, 5, 2, STONE[2])
    b = Cv(68, 46)
    b.rect(0, 0, 68, 21, GREEN), b.frame(1, 1, 66, 19, WHITE), b.hl(0, 0, 68, shade(GREEN, 0.3)), b.hl(0, 20, 68, shade(GREEN, -0.35))
    text(b, words, 5 if right else 25, 4, WHITE)
    x = 48 if right else 6                                  # an arrow of its own: the letters have none that is bold enough
    b.rect(x, 9, 13, 3, WHITE)
    for i in range(6):
        b.vl(x + 12 - i if right else x + i, 10 - i, 2 * i + 1, WHITE)
    s.lay(b)


piece("road_sign_e", 68, 46, (48, 5, 0))(lambda s: road_sign(s, "新校區", True))
piece("road_sign_w", 68, 46, (48, 5, 0))(lambda s: road_sign(s, "舊校區", False))


# --------------------------------------------------------------------------
# 點名鐘
# --------------------------------------------------------------------------
@piece("roll_bell", 58, 112, (50, 16, 1))
def roll_bell(s) -> None:
    box(s, 0, 112, 58, 12, 5, STONE[4], STONE[3])
    for x in range(8, 58, 9):
        s.vl(x, 107, 5, STONE[2])
    box(s, 5, 107, 48, 8, 4, STONE[5], STONE[4])
    for x in (7, 41):                                       # two pillars of brick with stone corners
        p = Cv(58, 112)
        p.rect(x, 22, 10, 80, RED[2])
        for j in range(22, 102, 4):
            p.hl(x, j, 10, shade(RED[2], -0.28))
            for i in range((j // 4) % 2 * 3, 10, 6):
                p.vl(x + i, j, 4, shade(RED[2], -0.28))
        p.vl(x, 22, 80, shade(RED[2], 0.30))
        p.vl(x + 9, 22, 80, shade(RED[2], -0.42))
        for j in (22, 58, 94):
            plate(p, x - 1, j, 12, 7, STONE[4])
        s.lay(p)
    b = Cv(58, 112)                                         # the beam and a small roof
    b.rect(4, 14, 50, 9, STONE[4])
    b.hl(4, 14, 50, STONE[5])
    b.hl(4, 22, 50, STONE[2])
    b.poly([(12, 3), (45, 3), (57, 13), (57, 15), (0, 15), (0, 13)], TRACK[2])
    for i in range(1, 12):
        x0, x1 = 12 + i * 33 / 12, i * 57 / 12
        for y in range(4, 14):
            t = (y - 3) / 11
            b.put(round(x0 + (x1 - x0) * t), y, TRACK[1])
            b.put(round(x0 + (x1 - x0) * t) - 1, y, TRACK[3])
    b.rect(11, 1, 35, 3, TRACK[1])
    b.hl(11, 1, 35, TRACK[4])
    b.hl(0, 14, 58, TRACK[4])
    s.lay(b)
    k = Cv(58, 112)                                         # the bell itself
    k.rect(27, 23, 4, 7, INKR[2])
    k.poly([(23, 30), (35, 30), (38, 35), (39, 52), (43, 59), (15, 59), (19, 52), (20, 35)], BRONZE)
    for x, c in ((21, 0.55), (22, 0.40), (23, 0.22), (36, -0.25), (37, -0.38)):
        k.vl(x, 34, 20, shade(BRONZE, c))
    for y in (36, 38, 51):
        k.hl(20, y, 19, shade(BRONZE, -0.32))
    k.hl(16, 57, 27, shade(BRONZE, 0.35))
    k.hl(15, 58, 28, shade(BRONZE, -0.48))
    for x, y in ((33, 41), (34, 44), (26, 53), (31, 47)):
        k.rect(x, y, 2, 2, TILE[3])
    k.rect(27, 59, 4, 4, INKR[1])
    s.lay(k)
    for y in range(63, 92):                                 # the rope, worn grey where hands have pulled it
        s.put(28 + (y // 3) % 2, y, AWN[3] if y < 78 else STEEL[4])
        s.put(29 + (y // 3) % 2, y, WOOD[2] if y < 78 else STEEL[2])
    s.rect(27, 90, 4, 4, RED[2])
    s.hl(27, 90, 4, RED[4])


# --------------------------------------------------------------------------
# 健康中心
# --------------------------------------------------------------------------
def ward(s, slept: bool) -> None:
    for x in (1, 19):
        leg(s, x, 38, 6)
    s.rect(0, 8, 22, 26, STEEL[3])
    s.rect(1, 9, 20, 24, CREAM)
    s.vl(21, 8, 26, STEEL[1])
    s.hl(0, 33, 22, STEEL[1])
    s.rect(0, 2, 22, 8, STEEL[4])                           # head of the bed
    for x in range(2, 21, 4):
        s.vl(x, 3, 6, STEEL[2])
    s.hl(0, 2, 22, WHITE)
    pillow(s, 5, 10, 12, 6)
    if slept:
        s.poly([(2, 20), (20, 17), (20, 33), (6, 33)], MINT)
        s.line(4, 22, 18, 30, shade(MINT, -0.3))
        s.line(8, 20, 19, 25, shade(MINT, 0.25))
        s.rect(8, 12, 4, 2, RED[2])
    else:
        s.rect(1, 18, 20, 15, MINT)
        s.hl(1, 18, 20, WHITE)
        s.hl(1, 19, 20, WHITE)
        s.vl(20, 20, 13, shade(MINT, -0.25))
        for y in (24, 29):
            s.hl(2, y, 18, shade(MINT, -0.10))
    s.rect(0, 33, 22, 3, STEEL[4])
    s.hl(0, 35, 22, STEEL[1])


piece("ward_bed", 22, 38, (22, 26, 0))(lambda s: ward(s, False))
piece("ward_bed_b", 22, 38, (22, 26, 0))(lambda s: ward(s, True))


@piece("med_shelf", 38, 46, (36, 10, 1))
def med_shelf(s) -> None:
    box(s, 0, 46, 38, 5, 41, WHITE, PLASTER[3])
    r = rng("med shelf")
    for j, y in enumerate((5, 15, 25)):
        s.rect(2, y, 34, 9, lerp_c(SKY[1], INKR[1], 0.4))
        x = 3
        while x < 33:
            w, h = int(r.integers(2, 6)), int(r.integers(3, 8))
            c = [WHITE, MINT, ORG[2], SKY[4], RED[3], AWN[3], GLOW][int(r.integers(0, 7))]
            if x + w > 35:
                break
            s.rect(x, y + 9 - h, w, h, c)
            s.vl(x, y + 9 - h, h, shade(c, 0.3))
            if w > 3:
                s.hl(x + 1, y + 11 - h, w - 2, shade(c, -0.4))
            x += w + int(r.integers(0, 2))
        s.hl(2, y + 9, 34, STEEL[4])
    plate(s, 2, 36, 16, 8, PLASTER[3]), plate(s, 20, 36, 16, 8, PLASTER[3])
    s.rect(9, 39, 3, 1, STEEL[2]), s.rect(27, 39, 3, 1, STEEL[2])
    s.rect(16, 0, 6, 5, RED[2]), s.hl(17, 2, 4, WHITE), s.vl(18, 1, 3, WHITE), s.vl(19, 1, 3, WHITE)


@piece("iv_stand", 12, 40, (8, 5, 0))
def iv_stand(s) -> None:
    s.vl(6, 2, 35, STEEL[4]), s.vl(7, 2, 35, STEEL[2])
    s.hl(2, 2, 9, STEEL[4])
    s.rect(1, 4, 5, 8, lerp_c(SKY[4], WHITE, 0.6)), s.hl(2, 8, 3, SKY[3]), s.vl(3, 12, 9, SKY[4])
    s.hl(1, 37, 11, STEEL[2]), s.rect(1, 38, 2, 2, INKR[1]), s.rect(9, 38, 2, 2, INKR[1])


@piece("wheelchair", 28, 28, (22, 8, 0))
def wheelchair(s) -> None:
    s.rect(6, 1, 3, 15, DENIM[2]), s.vl(6, 1, 15, DENIM[3]), s.hl(1, 2, 6, STEEL[4]), s.rect(0, 1, 3, 3, INKR[1])
    s.rect(7, 13, 14, 4, DENIM[2]), s.hl(7, 13, 14, DENIM[3]), s.hl(9, 9, 11, STEEL[4]), s.vl(19, 9, 5, STEEL[3])
    s.line(20, 16, 24, 23, STEEL[4]), s.line(21, 16, 25, 23, STEEL[2]), s.hl(22, 24, 6, INKR[2])
    ring(s, 10, 19, 8.6, INKR[1], 1.0, 1.6), ring(s, 10, 19, 6.4, STEEL[4])
    s.line(10, 13, 10, 25, STEEL[2]), s.line(4, 19, 16, 19, STEEL[2]), s.rect(9, 18, 3, 3, STEEL[4])
    s.disc(21, 25, 2.6, 2.6, INKR[1]), s.rect(20, 24, 2, 2, STEEL[3])


@piece("stretcher", 48, 24, (46, 12, 0))
def stretcher(s) -> None:
    for x in (6, 38):
        leg(s, x, 22, 8), s.rect(x - 1, 21, 4, 3, INKR[1])
    s.rect(1, 6, 46, 9, STEEL[3]), s.hl(1, 14, 46, STEEL[1])
    s.rect(2, 4, 44, 9, ORG[1]), s.hl(2, 4, 44, ORG[3]), s.hl(2, 12, 44, shade(ORG[1], -0.3))
    pillow(s, 4, 5, 9, 6)
    for x in (19, 33):
        s.vl(x, 4, 9, INKR[2]), s.vl(x + 1, 4, 9, INKR[1])


@piece("eye_chart", 16, 26, kind="wall", up=8)
def eye_chart(s) -> None:
    s.rect(0, 0, 16, 26, WHITE), s.frame(0, 0, 16, 26, STEEL[2])
    for j, (y, k, n) in enumerate(((3, 5, 1), (10, 3, 2), (15, 2, 3), (19, 2, 4), (22, 1, 5))):
        for i in range(n):
            x = 8 - (n * (k + 1) - 1) // 2 + i * (k + 1)
            s.vl(x, y, k, INKR[1]), s.hl(x, y, k, INKR[1])
            if (i + j) % 2:
                s.hl(x, y + k - 1, k, INKR[1])


def number(s, on: bool) -> None:
    s.rect(0, 0, 36, 14, INKR[1]), s.frame(0, 0, 36, 14, STEEL[2])
    c = RED[4] if on else INKR[3]
    for x in (6, 15, 24):
        s.hl(x, 3, 5, c), s.hl(x, 7, 5, c), s.hl(x, 10, 5, c), s.vl(x + 4, 3, 8, c)
        if x != 15:
            s.vl(x, 3, 5, c)


piece("queue_board", 36, 14, kind="wall", up=16)(lambda s: number(s, False))
piece("queue_board_on", 36, 14, kind="wall", up=16)(lambda s: number(s, True))


# --------------------------------------------------------------------------
# 游泳館
# --------------------------------------------------------------------------
@piece("start_block", 14, 18, (12, 8, 0))
def start_block(s) -> None:
    box(s, 0, 18, 14, 6, 11, lerp_c(SKY[3], WHITE, 0.2), PLASTER[3])
    s.rect(1, 2, 12, 4, SKY[2])
    s.rect(5, 9, 4, 6, SKY[1]), s.hl(5, 9, 4, SKY[3])


@piece("guard_chair", 24, 50, (18, 10, 1))
def guard_chair(s) -> None:
    for x in (2, 19):
        s.rect(x, 12, 3, 38, WHITE), s.vl(x + 2, 12, 38, STEEL[3])
    for y in (26, 33, 40, 46):
        s.hl(4, y, 15, STEEL[4]), s.hl(4, y + 1, 15, STEEL[2])
    s.rect(2, 16, 20, 5, RED[2]), s.hl(2, 16, 20, RED[4])
    s.rect(3, 4, 18, 12, RED[2]), s.hl(3, 4, 18, RED[4]), s.vl(20, 4, 12, RED[1])
    s.rect(0, 0, 24, 4, AWN[3]), s.hl(0, 0, 24, AWN[4])
    for x in range(0, 24, 6):
        s.rect(x, 0, 3, 5, WHITE)


@piece("ring_hook", 18, 20, kind="wall", up=8)
def ring_hook(s) -> None:
    ring(s, 9, 10, 9, ORG[2], 1.0, 4.4), ring(s, 9, 10, 9, ORG[1], 1.0, 1.0), ring(s, 9, 10, 5, ORG[1], 1.0, 1.0)
    for x, y in ((8, 1), (8, 15), (1, 8), (15, 8)):
        s.rect(x, y, 3, 4, WHITE)


@piece("swim_pole", 60, 8, kind="wall", up=14)
def swim_pole(s) -> None:
    s.hl(0, 3, 54, STEEL[5] if len(STEEL) > 5 else STEEL[4]), s.hl(0, 4, 54, STEEL[2])
    ring(s, 56, 4, 4, STEEL[4], 1.0, 1.4)
    for x in (10, 40):
        s.rect(x, 1, 3, 6, WOOD[2])


@piece("board_rack", 34, 26, (32, 9, 0))
def board_rack(s) -> None:
    box(s, 0, 26, 34, 4, 9, WOOD[4], WOOD[2])
    for i, c in enumerate((SKY[3], ORG[2], TILE[3], RED[3], AWN[3], SKY[3], VIO[2], ORG[2])):
        x = 2 + i * 4
        s.rect(x, 5 + i % 2, 4, 13, c), s.hl(x, 5 + i % 2, 4, shade(c, 0.4)), s.vl(x, 5 + i % 2, 13, shade(c, 0.25)), s.vl(x + 3, 6, 12, shade(c, -0.3))


# --------------------------------------------------------------------------
# 生命科學館
# --------------------------------------------------------------------------
@piece("bio_bench", 60, 34, (58, 13, 0))
def bio_bench(s) -> None:
    box(s, 0, 34, 60, 13, 12, lerp_c(INKR[3], STEEL[2], 0.5), PLASTER[3])
    for x in (3, 22, 41):
        plate(s, x, 24, 16, 8, PLASTER[3]), s.hl(x + 6, 27, 4, STEEL[2])
    for x in (6, 36):                                       # microscopes
        s.rect(x, 17, 9, 2, INKR[1]), s.rect(x + 6, 7, 2, 10, INKR[2]), s.rect(x + 1, 13, 6, 2, INKR[2])
        s.line(x, 5, x + 5, 11, STEEL[4]), s.line(x + 1, 5, x + 6, 11, STEEL[2]), s.rect(x - 1, 4, 3, 2, INKR[1])
    for x, c in ((20, TILE[3]), (24, ORG[2]), (28, SKY[4])):  # tubes in a rack
        s.vl(x, 10, 7, WHITE), s.vl(x + 1, 10, 7, WHITE), s.vl(x, 13, 4, c), s.vl(x + 1, 13, 4, c)
    s.rect(18, 16, 14, 2, WOOD[3])
    s.poly([(50, 9), (53, 9), (56, 17), (47, 17)], lerp_c(SKY[4], WHITE, 0.5)), s.hl(48, 15, 8, TILE[3])


@piece("jar_shelf", 40, 44, (38, 9, 1))
def jar_shelf(s) -> None:
    box(s, 0, 44, 40, 5, 39, WOOD[3], WOOD[1])
    r = rng("jars")
    for y in (6, 18, 30):
        s.rect(2, y, 36, 11, shade(WOOD[0], -0.2))
        for x in range(4, 35, 7):
            c = [lerp_c(AWN[3], TILE[3], 0.5), lerp_c(ORG[2], AWN[3], 0.6), lerp_c(TILE[4], WHITE, 0.3)][int(r.integers(0, 3))]
            s.rect(x, y + 3, 5, 8, c), s.vl(x, y + 3, 8, shade(c, 0.45)), s.vl(x + 4, y + 3, 8, shade(c, -0.3))
            s.rect(x, y + 1, 5, 2, INKR[2])
            k = int(r.integers(0, 4))
            if k < 3:
                s.rect(x + 1, y + 5 + k % 2, 3, 3, shade([SKIN[3], PLASTER[3], LEAF[1]][k], -0.15)), s.put(x + 2, y + 9, shade(SKIN[2], -0.2))
        s.hl(2, y + 11, 36, WOOD[4])


@piece("skeleton", 16, 44, (12, 7, 0))
def skeleton(s) -> None:
    b, d = PLASTER[4], PLASTER[2]
    s.vl(13, 0, 40, STEEL[3]), s.hl(8, 0, 6, STEEL[3])
    s.disc(8, 5, 4, 4, b), s.rect(6, 8, 5, 3, b), s.rect(6, 5, 2, 2, INKR[1]), s.rect(9, 5, 2, 2, INKR[1]), s.hl(6, 9, 5, d)
    s.vl(8, 11, 14, b)
    for y in (13, 15, 17, 19):
        s.hl(4, y, 9, b), s.hl(5, y + 1, 7, d)
    s.vl(3, 12, 9, b), s.vl(13, 12, 9, b), s.vl(2, 21, 7, d), s.vl(14, 21, 7, d)
    s.rect(5, 24, 7, 3, b), s.vl(6, 27, 14, b), s.vl(10, 27, 14, b), s.hl(5, 41, 3, d), s.hl(10, 41, 3, d)
    s.hl(3, 43, 12, INKR[2])


def cold(s, open_: bool) -> None:
    box(s, 0, 46, 34, 5, 41, STEEL[4], STEEL[3])
    if open_:
        s.rect(3, 7, 28, 35, lerp_c(SKY[4], WHITE, 0.55))
        for j, y in enumerate((14, 22, 30, 38)):
            s.hl(3, y, 28, STEEL[2])
            for i in range(5):
                if (j, i) == (1, 2):
                    continue                                # one box is missing
                c = [WHITE, SKY[3], MINT][(i + j) % 3]
                s.rect(4 + i * 5, y - 5, 5, 5, c), s.vl(8 + i * 5, y - 5, 5, shade(c, -0.3)), s.hl(4 + i * 5, y - 5, 4, shade(c, 0.4))
    else:
        for x in (2, 18):
            plate(s, x, 7, 14, 36, STEEL[3])
        s.vl(15, 18, 12, WHITE), s.vl(19, 18, 12, WHITE)
        s.rect(4, 10, 8, 5, INKR[1]), s.rect(5, 11, 2, 2, LED), s.hl(8, 12, 3, SKY[4])
        s.rect(21, 10, 8, 6, AWN[3]), s.hl(22, 12, 6, INKR[1]), s.hl(22, 14, 4, INKR[1])


piece("cold_box", 34, 46, (32, 11, 1))(lambda s: cold(s, False))
piece("cold_box_open", 34, 46, (32, 11, 1))(lambda s: cold(s, True))


@piece("duty_board", 40, 24, kind="wall", up=8)
def duty_board(s) -> None:
    s.rect(0, 0, 40, 24, WOOD[3]), s.rect(2, 2, 36, 20, WHITE)
    s.rect(2, 2, 36, 4, TILE[2])
    for x in (9, 16, 23, 30):
        s.vl(x, 2, 20, STEEL[4])
    for y in (10, 14, 18):
        s.hl(2, y, 36, STEEL[4])
    r = rng("duty")
    for y in (7, 11, 15, 19):
        for x in (3, 10, 17, 24):
            s.hl(x, y + 1, int(r.integers(2, 6)), SKY[2])
    s.poly([(31, 2), (38, 2), (38, 22), (33, 22), (31, 18), (33, 14), (30, 10), (32, 6)], WOOD[4])       # the last column was torn off
    s.hl(33, 21, 4, WHITE), s.put(31, 3, WHITE)


@piece("sheet_log", 14, 20, kind="wall", up=12)
def sheet_log(s) -> None:
    s.rect(0, 0, 14, 20, WOOD[3]), s.rect(1, 2, 12, 17, WHITE), s.rect(4, 0, 6, 3, STEEL[3])
    for y in range(5, 18, 2):
        s.hl(2, y, 8 if y != 11 else 10, SKY[2] if y != 11 else RED[3])


# A curtain on a rail: two tiles wide, shut and drawn. The game shows it as a door.
def curtain(s, shut: bool) -> None:
    c = lerp_c(TILE[4], WHITE, 0.35)
    s.hl(0, 0, 32, STEEL[4]), s.hl(0, 1, 32, STEEL[1])
    x0, w = (0, 32) if shut else (0, 7)
    s.rect(x0, 2, w, 36, c)
    for i in range(0, w, 4):
        s.vl(x0 + i, 2, 36, shade(c, 0.35))
        if i + 2 < w:
            s.vl(x0 + i + 2, 2, 36, shade(c, -0.20))
    s.hl(x0, 2, w, shade(c, -0.25)), s.hl(x0, 37, w, shade(c, -0.35))


piece("bay_drape", 32, 38)(lambda s: curtain(s, True))
piece("bay_drape_open", 32, 38)(lambda s: curtain(s, False))


@piece("incubator", 28, 34, (26, 10, 0))
def incubator(s) -> None:
    box(s, 0, 34, 28, 6, 26, WHITE, PLASTER[3])
    s.rect(3, 11, 16, 18, lerp_c(ORG[1], AWN[3], 0.5)), s.frame(3, 11, 16, 18, STEEL[2])
    for y in (16, 22):
        s.hl(4, y, 14, STEEL[3])
        for x in (5, 9, 13):
            s.rect(x, y - 2, 3, 2, WHITE)
    s.rect(21, 11, 5, 6, INKR[1]), s.hl(22, 13, 3, RED[4]), s.rect(22, 20, 3, 3, STEEL[2])


# --------------------------------------------------------------------------
# Lecture hall and broadcasting club
# --------------------------------------------------------------------------
@piece("projector", 20, 30, (18, 8, 0))
def projector(s) -> None:
    for x in (3, 15):
        leg(s, x, 30, 16)
    s.rect(0, 13, 20, 3, WOOD[2]), s.hl(0, 13, 20, WOOD[4])
    box(s, 1, 13, 18, 4, 7, STEEL[3], STEEL[2])
    s.disc(6, 10, 3, 3, INKR[1]), s.disc(6, 10, 1.6, 1.6, SKY[4]), s.hl(11, 8, 6, STEEL[0]), s.hl(11, 10, 6, STEEL[0]), s.put(17, 12, LED)


@piece("mixer_desk", 48, 32, (46, 14, 0))
def mixer_desk(s) -> None:
    box(s, 0, 32, 48, 13, 11, WOOD[3], WOOD[2])
    s.rect(4, 9, 28, 11, INKR[2]), s.hl(4, 9, 28, INKR[3])
    for x in range(6, 31, 3):
        s.vl(x, 11, 7, STEEL[1]), s.rect(x - 1, 11 + (x * 5) % 6, 2, 2, [WHITE, RED[3], AWN[3]][(x // 3) % 3])
    screen(s, 34, 3, 12, 11, on=lerp_c(SKY[2], TILE[3], 0.4))
    s.line(20, 8, 26, 1, STEEL[4]), s.rect(25, 0, 4, 4, INKR[1])
    s.rect(38, 16, 6, 3, WHITE)


# --------------------------------------------------------------------------
# Lake
# --------------------------------------------------------------------------
@piece("lake_pavilion", 104, 92)
def lake_pavilion(s) -> None:
    """The roof on its front posts; the two rear posts stand behind it. Nobody bumps into it, the posts have boxes of their own."""
    for x in (3, 97):
        p = Cv(104, 92)
        p.rect(x, 34, 5, 58, RED[2]), p.vl(x, 34, 58, RED[4]), p.vl(x + 4, 34, 58, RED[0])
        p.rect(x - 1, 87, 7, 5, STONE[3]), p.hl(x - 1, 87, 7, STONE[5])
        s.lay(p)
    r = Cv(104, 92)
    r.poly([(34, 6), (70, 6), (82, 18), (103, 31), (103, 36), (0, 36), (0, 31), (22, 18)], TILE[2])
    for i in range(1, 22):
        x0, x1 = 34 + i * 36 / 22, i * 104 / 22
        for y in range(7, 34):
            t = ((y - 6) / 28) ** 1.12
            r.put(round(x0 + (x1 - x0) * t), y, TILE[1]), r.put(round(x0 + (x1 - x0) * t) - 1, y, TILE[3])
    r.rect(31, 2, 42, 5, TILE[1]), r.hl(31, 2, 42, TILE[4])
    r.rect(27, 0, 6, 5, TILE[2]), r.rect(71, 0, 6, 5, TILE[2]), r.hl(27, 0, 6, TILE[4]), r.hl(71, 0, 6, TILE[4])
    r.rect(0, 34, 104, 3, TILE[0]), r.hl(0, 34, 104, TILE[4])
    r.rect(-1, 28, 4, 5, TILE[3]), r.rect(101, 28, 4, 5, TILE[2])
    s.lay(r)
    s.rect(40, 37, 24, 9, WOOD[1]), s.frame(40, 37, 24, 9, AWN[2])


@piece("lake_post", 7, 12, (6, 5, 0))
def lake_post(s) -> None:
    s.rect(1, 0, 5, 8, RED[2]), s.vl(1, 0, 8, RED[4]), s.rect(0, 8, 7, 4, STONE[3]), s.hl(0, 8, 7, STONE[5])


def duck(s, c, h) -> None:
    s.disc(7, 7, 6, 3, c), s.disc(6, 6, 4, 2, shade(c, 0.3)), s.rect(0, 5, 3, 2, shade(c, -0.2))
    s.disc(12, 3.5, 2.6, 2.6, h), s.rect(14, 3, 3, 2, ORG[2]), s.put(12, 3, INKR[1])
    s.hl(2, 10, 12, lerp_c(SKY[2], WHITE, 0.3))


piece("duck_a", 18, 12, kind="flat")(lambda s: duck(s, PLASTER[4], PLASTER[4]))
piece("duck_b", 18, 12, kind="flat")(lambda s: duck(s, WOOD[2], TILE[2]))


@piece("rowboat", 46, 20, kind="flat")
def rowboat(s) -> None:
    s.poly([(0, 4), (38, 2), (45, 9), (38, 17), (0, 15), (3, 10)], WOOD[2])
    s.poly([(4, 6), (36, 4), (41, 9), (36, 14), (4, 13)], WOOD[0])
    for x in (12, 26):
        s.rect(x, 4, 4, 10, WOOD[4])
    s.line(6, 16, 40, 1, WOOD[5] if len(WOOD) > 5 else WOOD[4])


# --------------------------------------------------------------------------
# Greenhouses and fields
# --------------------------------------------------------------------------
@piece("seed_table", 60, 28, (58, 14, 0))
def seed_table(s) -> None:
    for x in (2, 55):
        leg(s, x, 28, 9, WOOD[1])
    s.rect(0, 8, 60, 12, WOOD[3]), s.hl(0, 19, 60, WOOD[1])
    r = rng("seedlings")
    for x in range(2, 57, 11):
        s.rect(x, 9, 10, 9, INKR[2]), s.rect(x + 1, 10, 8, 7, shade(WOOD[0], -0.1))
        for i in range(3):
            for j in range(2):
                c = LEAF[int(r.integers(2, 6))]
                s.rect(x + 1 + i * 3, 8 + j * 4 - int(r.integers(0, 3)), 2, 3, c)


def corn(s, tag) -> None:
    r = rng(tag)
    for x in (3, 9, 15, 21, 27):
        h = int(r.integers(30, 39))
        x += int(r.integers(-1, 2))
        s.vl(x, 40 - h, h, LEAF[2]), s.vl(x + 1, 40 - h, h, LEAF[1])
        for y in range(40 - h + 4, 38, 6):
            k = 1 if (y // 6 + x) % 2 else -1
            for i in range(1, 7):
                s.put(x + k * i, y - (i if i < 4 else 6 - i) + 1, LEAF[4 if i < 4 else 3]), s.put(x + k * i, y - (i if i < 4 else 6 - i) + 2, LEAF[2])
        s.rect(x, 40 - h - 2, 2, 4, AWN[3]), s.put(x - 1, 40 - h, AWN[2])
        if r.random() < 0.6:
            s.rect(x + 2, 24, 3, 6, AWN[3]), s.vl(x + 2, 24, 6, LEAF[4])


piece("corn_a", 32, 40)(lambda s: corn(s, "corn a"))
piece("corn_b", 32, 40)(lambda s: corn(s, "corn b"))


@piece("scarecrow", 30, 46, (8, 6, 0))
def scarecrow(s) -> None:
    s.vl(14, 14, 32, WOOD[2]), s.vl(15, 14, 32, WOOD[1]), s.hl(1, 18, 28, WOOD[3]), s.hl(1, 19, 28, WOOD[1])
    s.rect(7, 16, 16, 15, DENIM[2]), s.rect(2, 16, 6, 6, DENIM[2]), s.rect(22, 16, 6, 6, DENIM[2]), s.hl(2, 16, 26, DENIM[3])
    s.rect(11, 20, 5, 4, RED[2]), s.hl(7, 30, 16, DENIM[0])
    s.disc(15, 10, 5, 5, CARD), s.rect(12, 9, 2, 2, INKR[1]), s.rect(17, 9, 2, 2, INKR[1]), s.hl(13, 13, 5, INKR[1])
    s.poly([(4, 6), (26, 6), (19, 0), (11, 0)], AWN[3]), s.hl(4, 6, 23, AWN[2]), s.hl(10, 4, 11, RED[2])
    for x in (2, 27):
        s.vl(x, 22, 4, AWN[3]), s.vl(x + 1, 22, 3, AWN[2])


@piece("tool_rack", 34, 38, (32, 8, 1))
def tool_rack(s) -> None:
    s.rect(0, 12, 34, 3, WOOD[3]), s.rect(0, 28, 34, 3, WOOD[2]), leg(s, 1, 38, 28, WOOD[2]), leg(s, 31, 38, 28, WOOD[2])
    for x, c in ((6, STEEL[3]), (13, RED[2]), (20, STEEL[3]), (27, STEEL[4])):
        s.vl(x, 6, 30, WOOD[4]), s.vl(x + 1, 6, 30, WOOD[2])
    s.rect(4, 0, 6, 8, STEEL[3]), s.hl(4, 0, 6, STEEL[4])
    s.hl(10, 3, 8, STEEL[3]), s.vl(10, 3, 5, STEEL[2]), s.vl(17, 3, 5, STEEL[2]), s.vl(13, 3, 5, STEEL[2])
    s.poly([(18, 7), (18, 2), (24, 2)], STEEL[4]), s.rect(25, 1, 5, 7, STEEL[2]), s.hl(25, 1, 5, STEEL[4])
