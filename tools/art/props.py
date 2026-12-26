"""Scenery, furniture and interactive object sprites, packed into one atlas.

Each painter returns (Img, pivot_x, pivot_y); the pivot is the ground contact point.
Boxes use the same oblique view as the characters: footprint depth plus height.
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from px import INK, Img, dither, fbm, lerp_c, preview, ramp, rgb, rng, shade, text, text_width, write_json  # noqa: E402

SPRITES: dict[str, tuple[Img, int, int]] = {}
PAD = 3

STONE, PLASTER, TILE, AWN = ramp("stone"), ramp("plaster"), ramp("tile"), ramp("awning")
TRACK, LEAF, SKY, WOOD = ramp("track"), ramp("leaf"), ramp("sky"), ramp("wood")
STEEL, RED, ORG, INKR, VIO = ramp("steel"), ramp("red"), ramp("orange"), ramp("ink"), ramp("violet")


def add(name: str, img: Img, px: int, py: int, outline: bool = True) -> None:
    if outline:
        img.outline()
    SPRITES[name] = (img, px, py)


def canvas(w: int, h: int) -> Img:
    return Img(w + PAD * 2, h + PAD * 2)


def box(img: Img, x: int, y: int, w: int, d: int, h: int, top, front, side=None) -> None:
    """Oblique box whose front-bottom-left corner is (x, y); y is the first row below it."""
    img.rect(x, y - h - d, w, d, top)
    img.hl(x, y - h - d, w, shade(top, 0.25))
    img.vl(x, y - h - d, d, shade(top, 0.18))
    img.rect(x, y - h, w, h, front)
    img.vl(x + w - 1, y - h, h, shade(front, -0.22))
    img.vl(x, y - h, h, shade(front, 0.12))
    img.hl(x, y - h, w, shade(front, 0.3))
    img.hl(x, y - 1, w, shade(front, -0.28))


def simple(name, w, d, h, top, front, deco=None):
    im = canvas(w, d + h)
    x, y = PAD, PAD + d + h
    box(im, x, y, w, d, h, top, front)
    if deco:
        deco(im, x, y)
    add(name, im, PAD + w // 2, y)


# --------------------------------------------------------------------------
# Corridor and yard
# --------------------------------------------------------------------------
def pillar():
    im = canvas(12, 46)
    y = PAD + 46
    box(im, PAD, y, 12, 8, 38, PLASTER[3], PLASTER[2])
    im.rect(PAD, y - 14, 12, 13, TILE[3])
    for j in range(0, 13, 4):
        im.hl(PAD, y - 14 + j, 12, TILE[2])
        for i in range(0, 12, 4):
            im.put(PAD + i + (2 if (j // 4) % 2 else 0), y - 13 + j, TILE[4])
    im.hl(PAD, y - 15, 12, TILE[1])
    im.vl(PAD + 11, y - 38, 38, PLASTER[1])
    add("pillar", im, PAD + 6, y)


def water_cooler():
    def deco(im, x, y):
        im.rect(x + 2, y - 26, 12, 9, STEEL[4])
        im.rect(x + 3, y - 25, 3, 2, rgb("#e56a58"))
        im.rect(x + 7, y - 25, 3, 2, rgb("#5287ad"))
        im.hl(x + 3, y - 20, 10, STEEL[1])
        im.rect(x + 2, y - 15, 12, 5, STEEL[1])
        im.hl(x + 2, y - 15, 12, STEEL[0])
        im.put(x + 12, y - 24, rgb("#8ff0b0"))
    simple("water_cooler", 16, 7, 28, STEEL[5], STEEL[3], deco)


def bins():
    im = canvas(32, 24)
    y = PAD + 24
    for i, (c, l) in enumerate(((rgb("#4a8f79"), "R"), (rgb("#5287ad"), "P"), (rgb("#c4604d"), "T"))):
        x = PAD + i * 11
        box(im, x, y, 10, 5, 16, shade(c, 0.1), c)
        im.rect(x + 2, y - 19, 6, 3, INKR[1])
        im.rect(x + 3, y - 10, 4, 4, shade(c, 0.45))
    add("bins", im, PAD + 16, y)


def bench():
    im = canvas(34, 17)
    y = PAD + 17
    for i in (3, 28):
        im.rect(PAD + i, y - 7, 3, 7, STEEL[1])
    for j in range(3):
        im.rect(PAD, y - 15 + j * 3, 34, 2, WOOD[4 - (j == 2)])
        im.hl(PAD, y - 13 + j * 3, 34, WOOD[2])
    im.rect(PAD, y - 7, 34, 2, WOOD[2])
    add("bench", im, PAD + 17, y)


def extinguisher():
    im = canvas(8, 14)
    y = PAD + 14
    im.rect(PAD + 1, y - 10, 6, 10, RED[2])
    im.vl(PAD + 2, y - 9, 8, RED[4])
    im.vl(PAD + 6, y - 9, 9, RED[1])
    im.rect(PAD + 2, y - 13, 3, 3, INKR[2])
    im.rect(PAD + 5, y - 12, 2, 5, INKR[1])
    im.rect(PAD + 2, y - 6, 4, 3, PLASTER[4])
    add("extinguisher", im, PAD + 4, y + 14)


def info_board():
    im = canvas(44, 40)
    y = PAD + 40
    for i in (2, 39):
        im.rect(PAD + i, y - 36, 3, 36, STEEL[2])
        im.vl(PAD + i, y - 36, 36, STEEL[3])
    im.rect(PAD, y - 38, 44, 26, WOOD[2])
    im.rect(PAD + 2, y - 36, 40, 22, TILE[1])
    r = rng("info")
    cols = [PLASTER[4], AWN[3], rgb("#f7a38a"), SKY[4], TILE[5]]
    for (x, yy, w, h, c) in ((4, 3, 9, 11, 0), (15, 2, 11, 8, 1), (28, 4, 11, 13, 2), (15, 12, 7, 8, 3), (24, 13, 4, 6, 4), (5, 16, 8, 5, 1)):
        im.rect(PAD + x, y - 38 + yy, w, h, cols[c])
        for j in range(2, h - 1, 2):
            im.hl(PAD + x + 1, y - 38 + yy + j, int(r.integers(2, w - 1)), shade(cols[c], -0.35))
        im.put(PAD + x + w // 2, y - 38 + yy, RED[3])
    im.rect(PAD - 1, y - 41, 46, 4, WOOD[3])
    im.hl(PAD - 1, y - 41, 46, WOOD[4])
    add("info_board", im, PAD + 22, y)


def duty_board():
    """Physical roster: name tags hang under places and really move in game."""
    im = canvas(42, 38)
    y = PAD + 38
    for i in (3, 36):
        im.rect(PAD + i, y - 34, 3, 34, WOOD[2])
        im.vl(PAD + i, y - 34, 34, WOOD[3])
    im.rect(PAD, y - 37, 42, 27, WOOD[1])
    im.rect(PAD + 2, y - 35, 38, 23, rgb("#33504f"))
    im.hl(PAD + 2, y - 35, 38, rgb("#26403f"))
    text(im, "值班", PAD + 9, y - 36, rgb("#e8ddc7"))
    for i in range(4):
        im.hl(PAD + 4 + i * 9, y - 21, 7, rgb("#8fb0a2"))
    im.hl(PAD + 2, y - 13, 38, WOOD[3])
    im.rect(PAD + 30, y - 13, 5, 1, PLASTER[4])
    add("duty_board", im, PAD + 21, y)


def sinks():
    im = canvas(82, 22)
    y = PAD + 22
    box(im, PAD, y, 82, 11, 11, STONE[4], STONE[3])
    im.rect(PAD + 3, y - 20, 76, 7, STEEL[2])
    im.rect(PAD + 4, y - 19, 74, 5, STEEL[1])
    for i in range(6):
        x = PAD + 9 + i * 12
        im.rect(x, y - 24, 2, 5, STEEL[4])
        im.rect(x, y - 21, 3, 1, STEEL[5])
        im.put(x + 1, y - 18, SKY[4])
    for i in range(0, 82, 6):
        im.vl(PAD + i, y - 10, 9, STONE[2])
    im.hl(PAD, y - 6, 82, STONE[2])
    add("sinks", im, PAD + 41, y)


def bikes():
    im = canvas(46, 24)
    y = PAD + 24
    for i, c in enumerate((RED[2], SKY[3], TILE[2])):
        x = PAD + 2 + i * 14
        for wx in (x + 3, x + 12):
            for a in range(16):
                t = a / 16 * math.tau
                im.put(int(round(wx + 4 * math.cos(t))), int(round(y - 5 + 4 * math.sin(t))), INKR[2])
            im.put(wx, y - 5, STEEL[3])
        im.line(x + 3, y - 5, x + 7, y - 12, c)
        im.line(x + 7, y - 12, x + 12, y - 5, c)
        im.line(x + 5, y - 11, x + 11, y - 12, c)
        im.line(x + 11, y - 12, x + 12, y - 16, STEEL[2])
        im.hl(x + 10, y - 17, 5, INKR[1])
        im.hl(x + 3, y - 14, 5, INKR[1])
        im.rect(x + 13, y - 15, 4, 4, STEEL[3])
    add("bikes", im, PAD + 23, y)


def bins_big():
    im = canvas(40, 34)
    y = PAD + 34
    for i, c in enumerate((rgb("#3f7d5c"), rgb("#4a6791"))):
        x = PAD + i * 20
        box(im, x, y, 19, 9, 22, shade(c, 0.12), c)
        im.rect(x, y - 32, 19, 4, shade(c, 0.25))
        im.rect(x + 3, y - 15, 13, 8, shade(c, -0.2))
        im.rect(x + 7, y - 13, 5, 4, shade(c, 0.5))
        im.rect(x + 1, y - 2, 3, 2, INKR[1])
        im.rect(x + 15, y - 2, 3, 2, INKR[1])
    add("bins_big", im, PAD + 20, y)


def crate(im, x, y, w, d, h, c, label=None):
    box(im, x, y, w, d, h, shade(c, 0.2), c)
    for j in range(3, h - 1, 4):
        im.hl(x + 1, y - h + j, w - 2, shade(c, -0.25))
    im.vl(x + w // 2, y - h - d + 1, d - 1, shade(c, -0.12))
    if label:
        im.rect(x + 3, y - h + 3, w - 6, 5, PLASTER[4])
        im.hl(x + 4, y - h + 5, w - 9, label)


def crate_stack():
    im = canvas(42, 40)
    y = PAD + 40
    crate(im, PAD, y, 21, 12, 12, WOOD[3], RED[2])
    crate(im, PAD + 22, y, 20, 12, 14, rgb("#5287ad"), None)
    crate(im, PAD + 5, y - 12, 20, 10, 11, WOOD[4], TILE[2])
    im.rect(PAD + 26, y - 30, 12, 6, rgb("#c4604d"))
    im.hl(PAD + 26, y - 30, 12, rgb("#dd8566"))
    add("crate_stack", im, PAD + 21, y)


def gas_tanks():
    im = canvas(22, 28)
    y = PAD + 28
    for i, c in enumerate((STEEL[3], STEEL[2])):
        x = PAD + i * 11
        im.rect(x, y - 20, 10, 20, c)
        im.vl(x + 1, y - 19, 18, shade(c, 0.35))
        im.vl(x + 9, y - 19, 19, shade(c, -0.3))
        im.hl(x + 1, y - 21, 8, shade(c, 0.2))
        im.rect(x + 3, y - 26, 4, 5, STEEL[1])
        im.hl(x, y - 12, 10, RED[2])
    add("gas_tanks", im, PAD + 11, y)


# --------------------------------------------------------------------------
# Classroom and interiors
# --------------------------------------------------------------------------
def lectern():
    def deco(im, x, y):
        im.rect(x + 3, y - 24, 12, 6, PLASTER[4])
        im.hl(x + 4, y - 22, 8, SKY[2])
        im.hl(x + 4, y - 20, 6, SKY[2])
        im.vl(x + 9, y - 24, 6, PLASTER[1])
        im.rect(x + 15, y - 23, 2, 4, RED[2])
        im.rect(x + 5, y - 11, 10, 7, WOOD[2])
    simple("lectern", 20, 9, 16, WOOD[4], WOOD[3], deco)


def bookshelf():
    im = canvas(32, 42)
    y = PAD + 42
    box(im, PAD, y, 32, 7, 35, WOOD[3], WOOD[1])
    r = rng("books")
    cols = [RED[2], SKY[3], TILE[2], AWN[2], VIO[2], PLASTER[3], ORG[2], SKY[2]]
    for s in range(3):
        yy = y - 33 + s * 11
        im.rect(PAD + 2, yy, 28, 9, INKR[1])
        x = PAD + 2
        while x < PAD + 28:
            w = int(r.integers(2, 4))
            h = int(r.integers(6, 9))
            c = cols[int(r.integers(0, len(cols)))]
            im.rect(x, yy + 9 - h, min(w, PAD + 30 - x), h, c)
            im.vl(x, yy + 9 - h, h, shade(c, 0.3))
            x += w + (1 if r.random() < 0.15 else 0)
        im.hl(PAD + 1, yy + 9, 30, WOOD[3])
    add("bookshelf", im, PAD + 16, y)


def cabinet():
    def deco(im, x, y):
        for i in range(2):
            im.frame(x + 1 + i * 14, y - 30, 13, 28, STEEL[1])
            im.rect(x + (12 if i == 0 else 16), y - 17, 2, 4, STEEL[5])
            for k in range(3):
                im.hl(x + 4 + i * 14, y - 27 + k * 2, 7, STEEL[1])
        im.rect(x + 4, y - 40, 9, 5, WOOD[4])
        im.rect(x + 15, y - 41, 8, 6, SKY[3])
    im = canvas(28, 44)
    y = PAD + 44
    box(im, PAD, y, 28, 7, 32, STEEL[4], STEEL[3])
    deco(im, PAD, y)
    add("cabinet", im, PAD + 14, y)


def shelf_low():
    def deco(im, x, y):
        cols = [RED[2], SKY[3], AWN[3], TILE[3], VIO[3], ORG[3]]
        for i in range(6):
            im.rect(x + 2 + i * 6, y - 11, 5, 8, INKR[2])
            im.rect(x + 3 + i * 6, y - 9, 3, 6, cols[i])
        im.rect(x + 3, y - 22, 6, 5, TILE[2])
        im.rect(x + 4, y - 26, 4, 5, LEAF[3])
        im.rect(x + 24, y - 20, 9, 3, PLASTER[4])
    im = canvas(38, 28)
    y = PAD + 28
    box(im, PAD, y, 38, 8, 13, WOOD[4], WOOD[3])
    deco(im, PAD, y)
    add("shelf_low", im, PAD + 19, y)


def clinic_bed():
    im = canvas(24, 48)
    y = PAD + 48
    im.rect(PAD, y - 44, 24, 38, PLASTER[4])
    im.rect(PAD + 1, y - 6, 22, 5, STEEL[2])
    im.rect(PAD, y - 6, 3, 6, STEEL[3])
    im.rect(PAD + 21, y - 6, 3, 6, STEEL[3])
    im.rect(PAD + 3, y - 42, 18, 9, rgb("#ffffff"))
    im.hl(PAD + 3, y - 34, 18, STEEL[4])
    im.rect(PAD, y - 30, 24, 22, TILE[4])
    im.rect(PAD, y - 30, 24, 4, PLASTER[4])
    for j in range(4):
        im.hl(PAD + 2, y - 22 + j * 4, 20, TILE[3])
    im.vl(PAD + 23, y - 44, 38, shade(TILE[4], -0.25))
    im.rect(PAD - 1, y - 47, 26, 4, STEEL[3])
    im.hl(PAD - 1, y - 47, 26, STEEL[5])
    add("clinic_bed", im, PAD + 12, y)


def curtain():
    im = canvas(8, 62)
    y = PAD + 62
    im.rect(PAD, y - 60, 7, 58, TILE[4])
    for i in (1, 4):
        im.vl(PAD + i, y - 60, 58, TILE[5])
    im.vl(PAD + 6, y - 60, 58, TILE[3])
    im.rect(PAD - 1, y - 62, 9, 2, STEEL[3])
    for j in range(0, 58, 9):
        im.put(PAD + 3, y - 58 + j, TILE[3])
    add("curtain", im, PAD + 4, y)


def med_cabinet():
    im = canvas(40, 44)
    y = PAD + 44
    box(im, PAD, y, 40, 7, 34, PLASTER[4], PLASTER[3])
    for i in range(2):
        im.rect(PAD + 2 + i * 19, y - 32, 17, 19, SKY[2])
        for s in range(2):
            for k in range(4):
                c = [PLASTER[4], RED[3], TILE[3], AWN[3], ORG[3]][(k + s * 2 + i) % 5]
                im.rect(PAD + 3 + i * 19 + k * 4, y - 30 + s * 9 + (k % 2), 3, 6 - (k % 2), c)
            im.hl(PAD + 2 + i * 19, y - 24 + s * 9, 17, PLASTER[2])
        im.line(PAD + 4 + i * 19, y - 16, PAD + 10 + i * 19, y - 31, SKY[4])
    im.rect(PAD + 17, y - 11, 6, 6, RED[2])
    im.rect(PAD + 19, y - 10, 2, 4, PLASTER[4])
    im.rect(PAD + 18, y - 9, 4, 2, PLASTER[4])
    add("med_cabinet", im, PAD + 20, y)


def clinic_desk():
    im = canvas(38, 34)
    y = PAD + 34
    box(im, PAD, y, 38, 13, 13, WOOD[5], WOOD[4])
    im.rect(PAD + 4, y - 33, 13, 10, INKR[2])
    im.rect(PAD + 5, y - 32, 11, 7, SKY[2])
    im.rect(PAD + 9, y - 23, 3, 2, INKR[2])
    im.rect(PAD + 21, y - 23, 9, 7, PLASTER[4])
    im.hl(PAD + 22, y - 21, 6, SKY[3])
    im.hl(PAD + 22, y - 19, 5, SKY[3])
    im.rect(PAD + 32, y - 25, 4, 5, AWN[4])
    im.put(PAD + 33, y - 26, TILE[2])
    im.rect(PAD + 25, y - 10, 11, 4, WOOD[3])
    im.rect(PAD + 25, y - 5, 11, 4, WOOD[3])
    add("clinic_desk", im, PAD + 19, y)


def misc_clinic():
    im = canvas(14, 34)
    y = PAD + 34
    box(im, PAD, y, 13, 7, 4, STEEL[2], STEEL[1])
    im.rect(PAD + 5, y - 32, 3, 26, STEEL[4])
    im.rect(PAD + 2, y - 33, 9, 4, PLASTER[4])
    im.hl(PAD + 3, y - 32, 7, RED[2])
    add("scale", im, PAD + 7, y)
    im = canvas(26, 34)
    y = PAD + 34
    for i in range(3):
        x = PAD + i * 9 - (0 if i < 2 else 1)
        im.rect(x, y - 32 + (i % 2), 9, 28, TILE[5] if i % 2 == 0 else TILE[4])
        im.vl(x, y - 32 + (i % 2), 31, STEEL[3])
        for j in range(5, 26, 6):
            im.hl(x + 2, y - 32 + j, 5, TILE[3])
    im.vl(PAD + 25, y - 32, 31, STEEL[3])
    add("screen", im, PAD + 13, y)


def booth():
    im = canvas(74, 26)
    y = PAD + 26
    box(im, PAD, y, 74, 12, 11, STEEL[1], INKR[2])
    r = rng("console")
    for i in range(16):
        x = PAD + 4 + i * 3
        im.vl(x, y - 21, 7, INKR[1])
        im.rect(x - 1, y - 21 + int(r.integers(0, 6)), 2, 2, [PLASTER[4], ORG[3], TILE[4]][i % 3])
    for j in range(3):
        for i in range(6):
            im.put(PAD + 55 + i * 3, y - 21 + j * 3, [RED[3], AWN[3], TILE[3], STEEL[4]][(i + j) % 4])
    im.vl(PAD + 28, y - 27, 7, STEEL[3])
    im.rect(PAD + 26, y - 29, 5, 4, INKR[1])
    im.rect(PAD + 60, y - 9, 10, 6, RED[1])
    add("console", im, PAD + 37, y)
    im = canvas(24, 42)
    y = PAD + 42
    box(im, PAD, y, 24, 7, 34, INKR[3], INKR[2])
    for j in range(6):
        im.rect(PAD + 2, y - 32 + j * 5, 20, 4, INKR[1])
        im.hl(PAD + 3, y - 31 + j * 5, 6, STEEL[2])
        im.put(PAD + 18, y - 31 + j * 5, [RED[3], AWN[3], TILE[3]][j % 3])
        im.put(PAD + 20, y - 31 + j * 5, STEEL[4])
    add("rack", im, PAD + 12, y)


def coop():
    im = canvas(30, 44)
    y = PAD + 44
    box(im, PAD, y, 30, 7, 35, STEEL[5], STEEL[4])
    im.rect(PAD + 2, y - 33, 26, 27, SKY[1])
    r = rng("fridge")
    for s in range(3):
        for i in range(6):
            c = [RED[3], AWN[3], TILE[4], SKY[4], ORG[3]][int(r.integers(0, 5))]
            im.rect(PAD + 3 + i * 4, y - 31 + s * 9, 3, 6, c)
            im.put(PAD + 4 + i * 4, y - 32 + s * 9, PLASTER[4])
        im.hl(PAD + 2, y - 24 + s * 9, 26, STEEL[3])
    im.line(PAD + 5, y - 8, PAD + 15, y - 32, SKY[3])
    im.vl(PAD + 15, y - 33, 27, STEEL[3])
    add("fridge", im, PAD + 15, y)
    for name, w, seed in (("snack_shelf", 64, "s1"), ("shelf_mid", 38, "s2")):
        im = canvas(w, 38)
        y = PAD + 38
        box(im, PAD, y, w, 8, 29, WOOD[4], WOOD[2])
        r = rng(seed)
        for s in range(3):
            yy = y - 27 + s * 9
            im.rect(PAD + 2, yy, w - 4, 7, INKR[2])
            x = PAD + 3
            while x < PAD + w - 6:
                k = int(r.integers(3, 6))
                c = [RED[3], AWN[3], TILE[3], SKY[3], ORG[3], VIO[3], PLASTER[3]][int(r.integers(0, 7))]
                if r.random() < 0.85:
                    h = int(r.integers(4, 7))
                    im.rect(x, yy + 7 - h, k, h, c)
                    im.hl(x, yy + 7 - h, k, shade(c, 0.4))
                x += k + 1
            im.hl(PAD + 1, yy + 7, w - 2, WOOD[4])
        add(name, im, PAD + w // 2, y)
    im = canvas(66, 28)
    y = PAD + 28
    box(im, PAD, y, 66, 10, 14, PLASTER[4], SKY[3])
    for i in range(0, 66, 6):
        im.vl(PAD + i, y - 13, 12, SKY[2])
    im.rect(PAD + 8, y - 28, 12, 9, INKR[2])
    im.rect(PAD + 9, y - 27, 10, 5, TILE[4])
    im.rect(PAD + 30, y - 24, 9, 6, AWN[3])
    im.rect(PAD + 44, y - 25, 6, 7, SKY[4])
    im.rect(PAD + 52, y - 24, 8, 6, RED[3])
    add("counter", im, PAD + 33, y)


def store():
    im = canvas(32, 38)
    y = PAD + 38
    im.rect(PAD, y - 28, 32, 28, INKR[2])
    for (bx, by, c) in ((6, 24, ORG[2]), (14, 26, ORG[2]), (22, 24, PLASTER[4]), (9, 16, PLASTER[4]), (18, 17, ORG[3]), (26, 16, ORG[2]),
                        (6, 8, ORG[2]), (15, 8, PLASTER[3]), (24, 8, ORG[2])):
        im.disc(PAD + bx, y - by + 2, 4.2, 4.2, c)
        im.put(PAD + bx - 2, y - by, shade(c, 0.5))
        im.vl(PAD + bx, y - by, 5, shade(c, -0.4))
    for i in range(0, 33, 6):
        im.vl(PAD + min(i, 31), y - 34, 34, STEEL[3])
    for j in (34, 20, 8, 1):
        im.hl(PAD, y - j, 32, STEEL[4])
    add("ball_cage", im, PAD + 16, y)
    im = canvas(42, 24)
    y = PAD + 24
    for j, c in enumerate((SKY[2], TILE[2], SKY[2])):
        box(im, PAD + (j % 2), y - j * 4, 40, 12, 4, shade(c, 0.2), c)
    add("mats", im, PAD + 21, y)
    im = canvas(38, 42)
    y = PAD + 42
    box(im, PAD, y, 38, 8, 33, STEEL[3], STEEL[1])
    items = [(4, 0, 9, 8, RED[2]), (16, 0, 7, 7, AWN[2]), (26, 0, 8, 9, TILE[2]), (3, 1, 12, 6, SKY[2]), (18, 1, 6, 8, ORG[2]), (27, 1, 7, 6, PLASTER[3]),
             (5, 2, 10, 8, INKR[3]), (20, 2, 13, 7, WOOD[3])]
    for s in range(3):
        im.rect(PAD + 2, y - 31 + s * 10, 34, 9, INKR[1])
    for (x, s, w, h, c) in items:
        im.rect(PAD + x, y - 22 + s * 10 - h, w, h, c)
        im.hl(PAD + x, y - 22 + s * 10 - h, w, shade(c, 0.35))
    for s in range(3):
        im.hl(PAD, y - 22 + s * 10, 38, STEEL[4])
    add("shelf_tools", im, PAD + 19, y)
    im = canvas(34, 34)
    y = PAD + 34
    crate(im, PAD, y, 17, 12, 12, WOOD[3], SKY[2])
    crate(im, PAD + 17, y, 17, 12, 14, WOOD[4])
    crate(im, PAD + 7, y - 12, 18, 9, 10, WOOD[4], RED[2])
    add("crates", im, PAD + 17, y)


# --------------------------------------------------------------------------
# Foliage
# --------------------------------------------------------------------------
def canopy(w, h, blobs, cols, tag, flower=None, fl_amt=0.0):
    im = Img(w, h)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    n1 = fbm(w, h, 9, tag + "a", 3)
    n2 = rng(tag + "b").random((h, w)).astype(np.float32)
    best = np.full((h, w), -1.0, np.float32)
    lit = np.zeros((h, w), np.float32)
    for (bx, by, r) in blobs:
        d2 = ((xx - bx) / r) ** 2 + ((yy - by) / (r * 0.82)) ** 2
        rr = 1.0 + (n1 - 0.5) * 0.55
        z = np.where(d2 < rr, np.sqrt(np.clip(rr - d2, 0, 2)), -1)
        height = z * r - by * 0.12
        m = (z >= 0) & (height > best)
        best[m] = height[m]
        nx, ny = (xx - bx) / r, (yy - by) / (r * 0.82)
        lit[m] = (-(nx * 0.55) - ny * 0.75 + 0.15)[m]
    leaf = (np.sin(xx * 1.9 + n1 * 14) + np.sin(yy * 2.3 + n1 * 11 + xx * 0.6)) * 0.13
    v = lit * 0.62 + 0.42 + leaf + (n2 - 0.5) * 0.22
    lv = np.clip((v * len(cols)).astype(int), 0, len(cols) - 1)
    mask = best > -0.5
    for i, c in enumerate(cols):
        m = mask & (lv == i)
        im.a[m, :3] = c
        im.a[m, 3] = 255
    if flower:
        f = fbm(w, h, 11, tag + "f", 2)
        m = mask & (f + (n2 - 0.5) * 0.5 > 1 - fl_amt) & (lv >= 1)
        k = np.clip((v * len(flower)).astype(int), 0, len(flower) - 1)
        for i, c in enumerate(flower):
            im.a[m & (k == i), :3] = c
    return im


def trees():
    w, h = 132, 104
    blobs = [(66, 40, 34), (38, 48, 26), (94, 46, 28), (22, 62, 18), (110, 62, 18), (52, 66, 24), (80, 68, 24), (66, 24, 22), (44, 28, 18), (88, 26, 18)]
    im = canopy(w, h, blobs, [LEAF[0], LEAF[1], LEAF[2], LEAF[2], LEAF[3], LEAF[4]], "banyan")
    r = rng("roots")
    for i in range(16):
        x = int(r.integers(20, 112))
        ys = [y for y in range(h) if im.a[y, x, 3]]
        if ys:
            for k in range(int(r.integers(5, 15))):
                im.put(x, min(h - 1, max(ys) + k), WOOD[2] if k % 3 else WOOD[1])
    im.outline()
    SPRITES["banyan_top"] = (im, w // 2, h + 16)
    im = canvas(40, 44)
    y = PAD + 44
    cx = PAD + 20
    for j in range(40):
        spread = 7 + max(0, j - 28) * 0.8 + (3 if j < 6 else 0)
        for i in range(-int(spread), int(spread) + 1):
            t = (i + spread) / (2 * spread)
            c = WOOD[3] if t < 0.25 else WOOD[2] if t < 0.65 else WOOD[1]
            if (i * 3 + j // 3) % 7 == 0:
                c = shade(c, -0.25)
            im.put(cx + i, y - 40 + j, c)
    for k, off in ((-15, 6), (14, 5), (-10, 2), (17, 1)):
        im.line(cx + k // 2, y - 7, cx + k, y - 1 - off // 4, WOOD[2])
        im.line(cx + k // 2, y - 6, cx + k, y - off // 4, WOOD[1])
    add("banyan", im, cx, y)

    w, h = 92, 74
    blobs = [(46, 26, 24), (24, 34, 19), (68, 34, 19), (36, 46, 18), (58, 46, 18), (46, 16, 15)]
    im = canopy(w, h, blobs, [LEAF[1], LEAF[2], LEAF[2], LEAF[3], LEAF[4]], "flame", [RED[2], RED[3], ORG[2], ORG[3], AWN[3]], 0.56)
    im.outline()
    SPRITES["flame_tree_top"] = (im, w // 2, h + 20)
    im = canvas(24, 44)
    y = PAD + 44
    cx = PAD + 12
    for j in range(42):
        s = 3 + max(0, j - 34) * 0.7
        for i in range(-int(s), int(s) + 1):
            im.put(cx + i + (1 if j < 14 else 0), y - 42 + j, STONE[3] if i < -1 else STONE[2] if i < 2 else STONE[1])
    im.line(cx, y - 30, cx - 9, y - 41, STONE[2])
    im.line(cx + 2, y - 32, cx + 10, y - 43, STONE[1])
    add("flame_tree", im, cx, y)

    im = Img(92, 118)
    cx, top = 46, 34
    for j in range(80):
        s = 3 if j < 62 else 4 + (j - 62) // 6
        for i in range(-s, s + 1):
            c = STONE[4] if i < -1 else STONE[3] if i < 2 else STONE[2]
            if j % 7 == 0:
                c = shade(c, -0.22)
            im.put(cx + i, top + j, c)
    im.rect(cx - 3, top - 2, 7, 12, LEAF[3])
    im.vl(cx - 2, top - 2, 12, LEAF[4])
    for k, (ang, ln) in enumerate(((-2.9, 40), (-2.5, 40), (-2.05, 34), (-1.57, 30), (-1.1, 34), (-0.62, 40), (-0.22, 40), (0.2, 34), (2.95, 34))):
        px, py = float(cx), float(top - 2)
        vx, vy = math.cos(ang), math.sin(ang) * 0.9
        for s in range(ln):
            vy += 0.034
            px += vx
            py += vy
            c = LEAF[4] if s < ln * 0.3 else LEAF[3]
            im.put(int(px), int(py), c)
            leaf = int(7 * math.sin(math.pi * min(1, s / ln + 0.12)))
            for q in range(1, leaf):
                cc = LEAF[3] if q < leaf * 0.5 and k % 2 == 0 else LEAF[2]
                im.put(int(px + (0.3 if vx > 0 else -0.3) * q), int(py + q), cc if (s + q) % 3 else LEAF[1])
    im.outline()
    SPRITES["palm"] = (im, cx, top + 80)


# --------------------------------------------------------------------------
# Festival
# --------------------------------------------------------------------------
def awning(w=66, stripes=None, tag="a"):
    """Goose-yellow canvas roof, drawn above people and faded near the player."""
    c1, c2 = stripes or (AWN[3], AWN[4])
    h = 34
    im = Img(w + 6, h + 14)
    x0, y0 = 3, 3
    for j in range(h):
        for i in range(w):
            c = c1 if (i // 8) % 2 == 0 else c2
            t = j / h
            f = 0.10 if t < 0.12 else (0.0 if t < 0.55 else -0.12)
            if (i % 8) == 7:
                f -= 0.10
            sag = math.sin(i / w * math.pi) * 0.05
            im.put(x0 + i, y0 + j, shade(c, f + sag) if f + sag >= 0 else lerp_c(c, AWN[1], -(f + sag) * 1.6))
    for i in range(w):
        c = c1 if (i // 8) % 2 == 0 else c2
        k = i % 8
        drop = 6 + (2 if 2 <= k <= 5 else 1 if k in (1, 6) else 0)
        for j in range(drop):
            im.put(x0 + i, y0 + h + j, lerp_c(c, AWN[1], 0.42 if j < 2 else 0.24))
    im.hl(x0, y0, w, rgb("#fff8dc"))
    im.outline()
    return im


def stalls():
    names = ["飲料", "攝影社", "二手書", "套圈圈"]
    for k, nm in enumerate(names):
        w = 62
        im = canvas(w, 34)
        y = PAD + 34
        box(im, PAD, y, w, 11, 14, WOOD[4], PLASTER[4])
        cloth = [SKY[3], VIO[2], TILE[2], RED[2]][k]
        im.rect(PAD, y - 14, w, 13, cloth)
        im.hl(PAD, y - 14, w, shade(cloth, 0.35))
        for i in range(0, w, 7):
            im.vl(PAD + i, y - 13, 12, shade(cloth, -0.18))
        tw = text_width(nm)
        im.rect(PAD + (w - tw) // 2 - 3, y - 14, tw + 6, 13, PLASTER[4])
        text(im, nm, PAD + (w - tw) // 2, y - 14, INKR[2])
        ty = y - 25
        if k == 0:
            for i in range(9):
                c = [RED[3], AWN[3], TILE[3]][i % 3]
                im.rect(PAD + 4 + i * 6, ty + 1, 4, 7, c)
                im.hl(PAD + 4 + i * 6, ty, 4, PLASTER[4])
                im.put(PAD + 6 + i * 6, ty - 2, PLASTER[4])
        elif k == 1:
            for i in range(5):
                im.rect(PAD + 4 + i * 11, ty + 1, 9, 7, PLASTER[4])
                im.rect(PAD + 5 + i * 11, ty + 2, 7, 4, [SKY[3], ORG[3], TILE[3], VIO[3], SKY[4]][i])
        elif k == 2:
            r = rng("used")
            for i in range(16):
                c = [RED[2], SKY[3], TILE[2], AWN[2], VIO[2], PLASTER[2]][int(r.integers(0, 6))]
                im.rect(PAD + 3 + i * 3 + i // 4 * 2, ty + int(r.integers(0, 3)), 3, 8, c)
        else:
            for i in range(6):
                x = PAD + 7 + i * 9
                im.rect(x, ty + 1, 3, 7, [TILE[3], SKY[3], AWN[2]][i % 3])
                im.put(x + 1, ty - 1, INKR[2])
            im.disc(PAD + 30, ty + 4, 5, 2.5, RED[3])
            im.disc(PAD + 30, ty + 4, 3, 1.2, WOOD[4])
        for px_ in (PAD, PAD + w - 2):
            im.rect(px_, y - 34, 2, 21, STEEL[4])
        add("stall%d" % k, im, PAD + w // 2, y)
    im = awning(66)
    SPRITES["awning"] = (im, im.w // 2, im.h + 26)
    im = awning(66, (PLASTER[4], rgb("#f7c7a8")))
    SPRITES["awning_bake"] = (im, im.w // 2, im.h + 26)
    # posters fluttering under the fan: 3 frames
    for f in range(3):
        im = canvas(22, 28)
        y = PAD + 28
        bend = [0, 1, 2][f]
        for j in range(24):
            off = int(round(math.sin(j / 23 * 1.7) * bend * j / 23 * 2))
            for i in range(18):
                c = PLASTER[4]
                if 2 <= j <= 4:
                    c = RED[3]
                elif 7 <= j <= 14 and 4 <= i <= 13:
                    d = ((i - 8.5) / 4.6) ** 2 + ((j - 10.5) / 4) ** 2
                    c = ORG[3] if d < 1 else AWN[4]
                elif j in (17, 20) and 3 <= i <= 14:
                    c = SKY[2]
                if off and i > 15:
                    c = shade(c, -0.15)
                im.put(PAD + 2 + i + off, y - 27 + j, c)
        im.rect(PAD + 9, y - 28, 3, 2, RED[2])
        add("poster%d" % f, im, PAD + 11, y)
    for f in range(3):
        im = canvas(14, 26)
        y = PAD + 26
        im.rect(PAD + 3, y - 2, 8, 2, STEEL[1])
        im.rect(PAD + 6, y - 13, 2, 11, STEEL[2])
        im.disc(PAD + 7, y - 18, 6.4, 6.4, STEEL[4])
        im.disc(PAD + 7, y - 18, 5, 5, SKY[2])
        for b in range(3):
            a = b * math.tau / 3 + f * 0.7
            for q in range(1, 5):
                im.put(int(PAD + 7 + math.cos(a) * q), int(y - 18 + math.sin(a) * q), STEEL[5])
                im.put(int(PAD + 7 + math.cos(a + 0.35) * q), int(y - 18 + math.sin(a + 0.35) * q), STEEL[4])
        im.put(PAD + 7, y - 18, INKR[1])
        add("fan%d" % f, im, PAD + 7, y)


def power_post():
    for on in (0, 1):
        im = canvas(12, 24)
        y = PAD + 24
        box(im, PAD, y, 11, 6, 17, STEEL[3], ORG[2])
        im.rect(PAD + 2, y - 15, 7, 6, STEEL[4])
        im.put(PAD + 4, y - 13, INKR[0])
        im.put(PAD + 6, y - 13, INKR[0])
        im.rect(PAD + 3, y - 6, 5, 2, rgb("#8ff0b0") if on else INKR[2])
        im.hl(PAD, y - 8, 11, INKR[1])
        add("power_post" + ("_on" if on else ""), im, PAD + 5, y)


def stage_set():
    w, h = 232, 62
    im = canvas(w, h)
    y = PAD + h
    # trusses
    for x in (PAD, PAD + w - 6):
        im.rect(x, y - 60, 6, 60, STEEL[2])
        im.vl(x, y - 60, 60, STEEL[4])
        for j in range(0, 60, 6):
            im.line(x + 1, y - 60 + j, x + 4, y - 56 + j, STEEL[1])
    im.rect(PAD, y - 62, w, 6, STEEL[2])
    im.hl(PAD, y - 62, w, STEEL[4])
    for i in range(0, w, 8):
        im.line(PAD + i, y - 58, PAD + i + 4, y - 61, STEEL[1])
    # banner cloth
    b1, b2 = rgb("#2c5f7c"), rgb("#234a66")
    im.rect(PAD + 8, y - 54, w - 16, 48, b1)
    for i in range(0, w - 16, 13):
        im.vl(PAD + 8 + i, y - 54, 48, b2)
        im.vl(PAD + 9 + i, y - 54, 48, shade(b1, 0.07))
    im.rect(PAD + 8, y - 9, w - 16, 3, AWN[3])
    im.hl(PAD + 8, y - 6, w - 16, AWN[1])
    # sun over the cape, original festival mark
    im.disc(PAD + 40, y - 26, 13, 13, AWN[3])
    im.disc(PAD + 40, y - 26, 10, 10, ORG[3])
    for k in range(3):
        im.rect(PAD + 24, y - 24 + k * 5, 33, 2, b1)
    im.poly([(PAD + 24, y - 12), (PAD + 36, y - 24), (PAD + 44, y - 17), (PAD + 58, y - 12)], TILE[2])
    text(im, "校慶", PAD + 67, y - 50, PLASTER[4], 36, 2)
    text(im, "無比強洛克", PAD + 151, y - 48, AWN[4], 12, 1)
    text(im, "大學42屆", PAD + 151, y - 31, PLASTER[4], 12)
    for i, c in enumerate((RED[3], AWN[3], TILE[4], SKY[4], ORG[3], RED[3], AWN[3])):
        im.poly([(PAD + 156 - 5 + i * 9, y - 16), (PAD + 163 - 5 + i * 9, y - 16), (PAD + 159 - 5 + i * 9, y - 10)], c)
    # par cans
    for i in range(6):
        x = PAD + 28 + i * 35
        im.rect(x, y - 57, 6, 6, INKR[1])
        im.rect(x + 1, y - 52, 4, 2, [AWN[4], RED[3], SKY[4]][i % 3])
    add("backdrop", im, PAD + w // 2, y)

    im = canvas(10, 34)
    y = PAD + 34
    im.vl(PAD + 5, y - 28, 26, STEEL[3])
    im.hl(PAD + 2, y - 2, 7, STEEL[1])
    im.line(PAD + 5, y - 28, PAD + 2, y - 31, STEEL[3])
    im.rect(PAD, y - 34, 3, 4, INKR[2])
    im.put(PAD, y - 34, STEEL[4])
    add("mic_stand", im, PAD + 5, y)

    im = canvas(40, 34)
    y = PAD + 34
    im.disc(PAD + 20, y - 9, 10, 9.5, RED[1])
    im.disc(PAD + 20, y - 9, 8, 7.6, PLASTER[4])
    im.disc(PAD + 20, y - 9, 3, 2.6, STEEL[3])
    for x, yy, c in ((10, 20, RED[2]), (29, 20, RED[2]), (5, 9, RED[2]), (35, 9, RED[2])):
        im.rect(PAD + x - 5, y - yy, 10, 6, c)
        im.rect(PAD + x - 5, y - yy - 2, 10, 3, PLASTER[4])
        im.hl(PAD + x - 5, y - yy + 5, 10, RED[1])
    for x in (2, 38):
        im.vl(PAD + x, y - 28, 27, STEEL[3])
        im.rect(PAD + x - 5, y - 30, 11, 2, AWN[2])
        im.hl(PAD + x - 4, y - 30, 9, AWN[4])
    add("drum_kit", im, PAD + 20, y)

    im = canvas(24, 28)
    y = PAD + 28
    box(im, PAD, y, 23, 8, 19, INKR[3], INKR[2])
    im.rect(PAD + 2, y - 14, 19, 12, INKR[1])
    for j in range(0, 12, 2):
        for i in range(0, 19, 2):
            im.put(PAD + 2 + i + (j // 2) % 2, y - 14 + j, INKR[3])
    for i in range(5):
        im.put(PAD + 3 + i * 3, y - 17, AWN[3])
    im.put(PAD + 19, y - 17, RED[3])
    add("amp", im, PAD + 11, y)

    im = canvas(8, 60)
    y = PAD + 60
    im.rect(PAD + 1, y - 58, 6, 58, STEEL[2])
    im.vl(PAD + 1, y - 58, 58, STEEL[4])
    for j in range(0, 58, 6):
        im.line(PAD + 2, y - 58 + j, PAD + 5, y - 54 + j, STEEL[1])
    im.rect(PAD, y - 3, 8, 3, STEEL[1])
    add("truss_leg", im, PAD + 4, y)

    im = canvas(38, 30)
    y = PAD + 30
    box(im, PAD, y, 38, 13, 16, INKR[3], INKR[2])
    for x in (0, 18, 36):
        im.vl(PAD + min(x, 37), y - 16, 16, STEEL[3])
    im.hl(PAD, y - 16, 38, STEEL[4])
    im.rect(PAD + 8, y - 9, 5, 3, STEEL[4])
    im.rect(PAD + 25, y - 9, 5, 3, STEEL[4])
    text(im, "吉他", PAD + 7, y - 29, PLASTER[2])
    add("road_case", im, PAD + 19, y)

    im = canvas(28, 40)
    y = PAD + 40
    for k in range(6):
        im.rect(PAD + 2, y - 10 - k * 4, 23, 3, SKY[3] if k % 2 else SKY[2])
        im.hl(PAD + 2, y - 10 - k * 4, 23, SKY[4])
    for x in (3, 22):
        im.vl(PAD + x, y - 9, 9, STEEL[3])
    im.rect(PAD + 2, y - 37, 23, 6, SKY[3])
    im.hl(PAD + 2, y - 37, 23, SKY[5])
    add("chairs_stack", im, PAD + 13, y)


def outdoor():
    cols = [RED[2], PLASTER[3], SKY[2], INKR[3], TILE[2]]
    for i, c in enumerate(cols):
        im = canvas(18, 36)
        y = PAD + 36
        im.rect(PAD + 6, y - 6, 6, 6, INKR[1])          # rear wheel
        im.rect(PAD + 4, y - 17, 10, 12, c)
        im.vl(PAD + 4, y - 17, 12, shade(c, 0.3))
        im.vl(PAD + 13, y - 17, 12, shade(c, -0.3))
        im.rect(PAD + 5, y - 24, 8, 8, INKR[2])         # seat
        im.hl(PAD + 5, y - 24, 8, INKR[4])
        im.rect(PAD + 6, y - 14, 6, 4, RED[3])
        im.rect(PAD + 6, y - 9, 6, 3, PLASTER[4])
        im.rect(PAD + 1, y - 29, 16, 2, STEEL[1])       # handlebar
        im.rect(PAD + 6, y - 32, 6, 7, c)
        im.rect(PAD, y - 33, 3, 3, STEEL[4])
        im.rect(PAD + 15, y - 33, 3, 3, STEEL[4])
        add("scooter%d" % i, im, PAD + 9, y)
    im = canvas(26, 46)
    y = PAD + 46
    box(im, PAD, y, 26, 8, 36, RED[3], RED[2])
    im.rect(PAD + 2, y - 33, 17, 18, SKY[1])
    for s in range(3):
        for i in range(4):
            im.rect(PAD + 3 + i * 4, y - 32 + s * 6, 3, 5, [AWN[3], TILE[4], SKY[4], ORG[3], PLASTER[4]][(i + s) % 5])
    im.rect(PAD + 20, y - 30, 4, 7, STEEL[4])
    im.put(PAD + 21, y - 28, TILE[3])
    im.rect(PAD + 3, y - 10, 15, 5, INKR[1])
    add("vending", im, PAD + 13, y)
    im = canvas(38, 24)
    y = PAD + 24
    for (x, yy) in ((0, 0), (12, 0), (24, 0), (6, 7), (18, 7), (12, 14)):
        im.rect(PAD + x, y - 7 - yy, 13, 7, STONE[4])
        im.hl(PAD + x + 1, y - 7 - yy, 11, STONE[5])
        im.hl(PAD + x, y - 1 - yy, 13, STONE[2])
        im.vl(PAD + x + 12, y - 6 - yy, 5, STONE[3])
    add("sandbags", im, PAD + 19, y)
    im = canvas(62, 24)
    y = PAD + 24
    for i in range(4):
        x = PAD + 2 + i * 15
        im.vl(x + 1, y - 8, 8, STEEL[2])
        im.vl(x + 10, y - 8, 8, STEEL[2])
        im.rect(x, y - 12, 12, 5, SKY[3])
        im.hl(x, y - 12, 12, SKY[4])
        im.rect(x, y - 21, 12, 7, SKY[2])
        im.hl(x, y - 21, 12, SKY[4])
    add("audience_chairs", im, PAD + 31, y)
    im = canvas(66, 40)
    y = PAD + 40
    for j in range(0, 30, 4):
        for i in range(0, 60, 4):
            im.put(PAD + 3 + i + (j // 4 % 2) * 2, y - 32 + j, STEEL[3])
    im.rect(PAD, y - 36, 3, 36, PLASTER[4])
    im.rect(PAD + 62, y - 36, 3, 36, PLASTER[4])
    im.rect(PAD, y - 37, 65, 3, PLASTER[4])
    im.hl(PAD, y - 35, 65, PLASTER[1])
    add("goal", im, PAD + 33, y)
    im = canvas(48, 18)
    y = PAD + 18
    box(im, PAD, y, 48, 10, 7, AWN[3], AWN[2])
    for i in (8, 24, 40):
        im.rect(PAD + i, y - 17, 2, 17, RED[2])
    add("tent_folded", im, PAD + 24, y)


# --------------------------------------------------------------------------
# Interactive objects
# --------------------------------------------------------------------------
def obox(im: Img, cx: float, cy: float, ang: float, ln: float, wd: float, z0: float, z1: float, top, side, light=(-0.5, 0.86)):
    """Rotated box in the oblique view. (cx, cy) ground centre, heights z0..z1."""
    c, s = math.cos(ang), math.sin(ang)
    pts = [(cx + c * a - s * b, cy + s * a + c * b) for a, b in ((-ln, -wd), (ln, -wd), (ln, wd), (-ln, wd))]
    faces = []
    for i in range(4):
        p, q = pts[i], pts[(i + 1) % 4]
        nx, ny = q[1] - p[1], -(q[0] - p[0])
        l = math.hypot(nx, ny) or 1
        nx, ny = nx / l, ny / l
        if ny > 0.02:
            faces.append((max(p[1], q[1]), p, q, nx, ny))
    for _, p, q, nx, ny in sorted(faces):
        f = nx * light[0] + ny * 0.35
        im.poly([(p[0], p[1] - z0), (q[0], q[1] - z0), (q[0], q[1] - z1), (p[0], p[1] - z1)], shade(side, f * 0.45 - 0.05))
    im.poly([(p[0], p[1] - z1) for p in pts], top)


CART_N = 16


def carts():
    """Platform trolley, 16 headings. Heading 0 points right; the handle is at the back."""
    for i in range(CART_N):
        a = i / CART_N * math.tau
        im = Img(52, 58)
        cx, cy = 26, 36
        c, s = math.cos(a), math.sin(a)
        for u, v in ((-10, -5), (10, -5), (-10, 5), (10, 5)):
            wx, wy = cx + c * u - s * v, cy + s * u + c * v
            im.disc(wx + 0.5, wy - 1.0, 2.2, 2.2, INKR[1])
            im.put(int(wx), int(wy - 1), STEEL[3])
        handle_back = s > 0.05  # handle further away than the deck when heading down
        hx, hy = cx - c * 13, cy - s * 13

        def handle():
            for v in (-6, 6):
                bx, by = hx - s * v, hy + c * v
                for z in range(4, 24):
                    im.put(int(round(bx - c * z * 0.12)), int(round(by - s * z * 0.12 - z)), STEEL[4] if v < 0 else STEEL[3])
            p0 = (hx - s * -6 - c * 2.9, hy + c * -6 - s * 2.9 - 24)
            p1 = (hx - s * 6 - c * 2.9, hy + c * 6 - s * 2.9 - 24)
            for off, col in ((0, RED[3]), (1, RED[2])):
                im.line(int(round(p0[0])), int(round(p0[1])) + off, int(round(p1[0])), int(round(p1[1])) + off, col)
        if handle_back:
            handle()
        obox(im, cx, cy, a, 14, 8, 4, 7, rgb("#5a86a8"), rgb("#34536f"))
        for u in (-9, -3, 3, 9):
            x0, y0 = cx + c * u + s * 6, cy + s * u - c * 6 - 7
            x1, y1 = cx + c * u - s * 6, cy + s * u + c * 6 - 7
            im.line(int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1)), rgb("#6d9aba"))
        if not handle_back:
            handle()
        im.outline()
        SPRITES["cart%d" % i] = (im, cx, cy)


def speakers():
    """The one speaker that still works at night. d/u/r views, LEDs lit in engine."""
    im = canvas(22, 38)
    y = PAD + 38
    box(im, PAD, y - 2, 22, 9, 27, INKR[3], INKR[2])
    im.rect(PAD + 2, y - 27, 18, 24, INKR[1])
    im.disc(PAD + 11, y - 10, 7.4, 7.4, INKR[3])
    im.disc(PAD + 11, y - 10, 5.8, 5.8, INKR[0])
    im.disc(PAD + 11, y - 10, 2.4, 2.4, STEEL[2])
    im.put(PAD + 8, y - 13, STEEL[2])
    im.disc(PAD + 11, y - 22, 3.4, 3.4, INKR[3])
    im.disc(PAD + 11, y - 22, 2.0, 2.0, AWN[1])
    im.rect(PAD + 1, y - 2, 4, 3, INKR[0])
    im.rect(PAD + 17, y - 2, 4, 3, INKR[0])
    for x in (0, 21):
        im.vl(PAD + x, y - 28, 26, ORG[2])
    im.rect(PAD + 6, y - 38, 10, 2, STEEL[3])
    im.rect(PAD + 6, y - 38, 1, 4, STEEL[3])
    im.rect(PAD + 15, y - 38, 1, 4, STEEL[3])
    add("speaker_d", im, PAD + 11, y)
    im = canvas(22, 38)
    y = PAD + 38
    box(im, PAD, y - 2, 22, 9, 27, INKR[3], INKR[2])
    im.rect(PAD + 3, y - 26, 16, 13, STEEL[1])
    for i in range(5):
        im.rect(PAD + 5 + i * 3, y - 24, 2, 2, [AWN[3], STEEL[4], STEEL[4], TILE[3], RED[3]][i])
    im.rect(PAD + 5, y - 19, 12, 4, INKR[0])
    im.rect(PAD + 6, y - 11, 10, 7, ORG[1])
    im.hl(PAD + 6, y - 11, 10, ORG[3])
    for x in (0, 21):
        im.vl(PAD + x, y - 28, 26, ORG[2])
    im.rect(PAD + 6, y - 38, 10, 2, STEEL[3])
    im.rect(PAD + 1, y - 2, 4, 3, INKR[0])
    im.rect(PAD + 17, y - 2, 4, 3, INKR[0])
    add("speaker_u", im, PAD + 11, y)
    im = canvas(16, 40)
    y = PAD + 40
    box(im, PAD, y - 2, 15, 11, 27, INKR[3], INKR[2])
    im.rect(PAD + 13, y - 28, 2, 25, INKR[0])
    im.vl(PAD + 12, y - 28, 25, ORG[2])
    im.rect(PAD + 3, y - 24, 7, 3, INKR[0])
    im.vl(PAD + 1, y - 40, 14, STEEL[3])
    im.rect(PAD, y - 41, 3, 2, STEEL[4])
    im.rect(PAD + 1, y - 2, 4, 3, INKR[0])
    im.rect(PAD + 10, y - 2, 4, 3, INKR[0])
    add("speaker_r", im, PAD + 7, y)


def tables():
    top, edge, leg = PLASTER[3], WOOD[3], STEEL[2]
    im = canvas(31, 25)
    y = PAD + 25
    for x in (2, 27):
        im.rect(PAD + x, y - 10, 2, 10, leg)
        im.vl(PAD + x, y - 10, 10, STEEL[4])
    im.hl(PAD + 4, y - 4, 23, STEEL[1])
    im.rect(PAD, y - 24, 31, 13, top)
    im.hl(PAD, y - 24, 31, PLASTER[4])
    im.vl(PAD, y - 24, 13, PLASTER[4])
    im.rect(PAD, y - 11, 31, 3, edge)
    im.hl(PAD, y - 9, 31, WOOD[2])
    im.hl(PAD + 4, y - 18, 20, PLASTER[2])
    add("table_h", im, PAD + 15, y)
    im = canvas(15, 41)
    y = PAD + 41
    for x in (1, 12):
        im.rect(PAD + x, y - 9, 2, 9, leg)
    im.rect(PAD, y - 40, 15, 29, top)
    im.vl(PAD, y - 40, 29, PLASTER[4])
    im.hl(PAD, y - 40, 15, PLASTER[4])
    im.vl(PAD + 7, y - 36, 20, PLASTER[2])
    im.rect(PAD, y - 11, 15, 3, edge)
    im.hl(PAD, y - 9, 15, WOOD[2])
    add("table_v", im, PAD + 7, y)
    # goods on the bakery table
    im = canvas(28, 14)
    y = PAD + 14
    im.rect(PAD, y - 8, 28, 8, WOOD[4])
    im.hl(PAD, y - 8, 28, WOOD[5])
    for i in range(6):
        for j in range(2):
            im.rect(PAD + 2 + i * 4, y - 7 + j * 3, 3, 2, [ORG[3], AWN[2], WOOD[3]][(i + j) % 3])
            im.put(PAD + 2 + i * 4, y - 7 + j * 3, AWN[4])
    add("bread_tray", im, PAD + 14, y)


def items():
    im = canvas(12, 11)
    y = PAD + 11
    box(im, PAD, y, 12, 4, 7, STEEL[2], rgb("#3f8f6a"))
    im.rect(PAD + 2, y - 5, 5, 3, AWN[3])
    im.put(PAD + 2, y - 10, RED[3])
    im.put(PAD + 9, y - 10, STEEL[5])
    im.hl(PAD + 3, y - 12, 6, INKR[2])
    add("battery", im, PAD + 6, y)
    im = canvas(5, 7)
    y = PAD + 7
    im.rect(PAD, y - 7, 5, 7, STEEL[4])
    im.rect(PAD, y - 5, 5, 3, RED[3])
    im.vl(PAD + 1, y - 6, 5, STEEL[5])
    im.hl(PAD, y - 7, 5, STEEL[5])
    add("can", im, PAD + 2, y)
    im = canvas(13, 11)
    y = PAD + 11
    box(im, PAD, y, 13, 3, 7, RED[3], RED[2])
    im.rect(PAD + 5, y - 6, 3, 5, PLASTER[4])
    im.rect(PAD + 4, y - 5, 5, 3, PLASTER[4])
    im.hl(PAD + 4, y - 12, 5, INKR[2])
    add("kit", im, PAD + 6, y)
    im = canvas(9, 6)
    y = PAD + 6
    im.disc(PAD + 2.5, y - 3, 2.6, 2.6, AWN[2])
    im.put(PAD + 2, y - 3, WOOD[1])
    im.rect(PAD + 4, y - 4, 5, 2, AWN[2])
    im.put(PAD + 7, y - 2, AWN[2])
    im.put(PAD + 5, y - 2, AWN[2])
    add("key", im, PAD + 4, y)
    im = canvas(13, 14)
    y = PAD + 14
    im.rect(PAD, y - 11, 13, 11, WOOD[4])
    im.vl(PAD + 1, y - 10, 9, WOOD[5])
    im.vl(PAD + 11, y - 10, 10, WOOD[3])
    for i in range(0, 13, 2):
        im.put(PAD + i, y - 12, WOOD[5])
    im.rect(PAD + 4, y - 7, 5, 4, RED[3])
    im.rect(PAD + 5, y - 6, 3, 2, AWN[4])
    add("bread_bag", im, PAD + 6, y)
    im = canvas(26, 20)
    y = PAD + 20
    crate(im, PAD, y, 26, 10, 9, SKY[3])
    for i in range(4):
        im.rect(PAD + 2 + i * 6, y - 19, 5, 6, [WOOD[4], AWN[3], WOOD[5], ORG[3]][i])
        im.put(PAD + 3 + i * 6, y - 19, PLASTER[4])
    add("bread_crate", im, PAD + 13, y)
    im = canvas(10, 6)
    y = PAD + 6
    im.disc(PAD + 2.6, y - 3, 2.6, 2.6, INKR[3])
    im.disc(PAD + 7.0, y - 3, 2.6, 2.6, INKR[3])
    im.put(PAD + 2, y - 3, STONE[2])
    im.put(PAD + 7, y - 3, STONE[2])
    im.put(PAD + 4, y - 4, STEEL[4])
    add("coil", im, PAD + 5, y)
    im = canvas(9, 7)
    y = PAD + 7
    im.poly([(PAD, y - 4), (PAD + 4, y - 1), (PAD + 8, y - 6), (PAD + 4, y - 3)], PLASTER[4])
    im.line(PAD + 4, y - 3, PAD + 2, y - 7, PLASTER[3])
    add("crane", im, PAD + 4, y)
    im = canvas(9, 6)
    y = PAD + 6
    im.rect(PAD, y - 5, 9, 5, AWN[3])
    im.hl(PAD + 1, y - 3, 5, RED[2])
    im.vl(PAD + 7, y - 5, 5, AWN[1])
    add("ticket", im, PAD + 4, y)
    for on in (0, 1):
        im = canvas(8, 5)
        y = PAD + 5
        im.rect(PAD, y - 5, 8, 5, INKR[1])
        im.rect(PAD + 1, y - 4, 6, 3, SKY[5] if on else INKR[3])
        add("phone%d" % on, im, PAD + 4, y)


def seats():
    im = canvas(24, 26)
    y = PAD + 26
    for x in (2, 19):
        im.rect(PAD + x, y - 13, 2, 13, STEEL[2])
        im.vl(PAD + x, y - 13, 13, STEEL[3])
    im.rect(PAD, y - 25, 24, 11, WOOD[4])
    im.hl(PAD, y - 25, 24, WOOD[5])
    im.rect(PAD, y - 14, 24, 4, WOOD[3])
    im.hl(PAD, y - 11, 24, WOOD[2])
    im.rect(PAD + 2, y - 10, 20, 4, INKR[2])
    add("desk", im, PAD + 12, y)
    im = canvas(16, 26)
    y = PAD + 26
    im.rect(PAD + 1, y - 9, 2, 9, STEEL[2])
    im.rect(PAD + 13, y - 9, 2, 9, STEEL[2])
    im.rect(PAD, y - 14, 16, 6, WOOD[3])
    im.hl(PAD, y - 14, 16, WOOD[4])
    im.rect(PAD + 1, y - 25, 14, 8, WOOD[3])
    im.hl(PAD + 1, y - 25, 14, WOOD[5])
    im.vl(PAD + 2, y - 17, 4, STEEL[2])
    im.vl(PAD + 13, y - 17, 4, STEEL[2])
    add("chair_u", im, PAD + 8, y)   # back rest behind the sitter, sitter faces the camera
    im = canvas(16, 26)
    y = PAD + 26
    im.rect(PAD + 1, y - 8, 2, 8, STEEL[2])
    im.rect(PAD + 13, y - 8, 2, 8, STEEL[2])
    im.rect(PAD + 1, y - 20, 14, 10, WOOD[3])
    im.hl(PAD + 1, y - 20, 14, WOOD[5])
    im.hl(PAD + 1, y - 15, 14, WOOD[2])
    im.vl(PAD + 1, y - 10, 3, STEEL[3])
    im.vl(PAD + 14, y - 10, 3, STEEL[3])
    add("chair_d", im, PAD + 8, y)   # sitter faces the blackboard


def appliances():
    for on in (0, 1):
        im = canvas(16, 18)
        y = PAD + 18
        im.rect(PAD + 1, y - 11, 14, 11, RED[2])
        im.vl(PAD + 2, y - 10, 9, RED[3])
        im.vl(PAD + 14, y - 11, 11, RED[1])
        im.rect(PAD, y - 13, 16, 3, STEEL[4])
        im.hl(PAD, y - 13, 16, STEEL[5])
        im.rect(PAD + 5, y - 16, 6, 3, INKR[2])
        im.rect(PAD + 6, y - 5, 4, 3, INKR[1])
        im.put(PAD + 7, y - 4, ORG[4] if on else INKR[3])
        im.put(PAD - 1, y - 8, INKR[1])
        im.put(PAD + 16, y - 8, INKR[1])
        add("cooker%d" % on, im, PAD + 8, y)
        im = canvas(14, 24)
        y = PAD + 24
        im.rect(PAD + 3, y - 2, 8, 2, INKR[2])
        im.line(PAD + 7, y - 3, PAD + 5, y - 13, STEEL[3])
        im.line(PAD + 5, y - 13, PAD + 9, y - 18, STEEL[3])
        im.poly([(PAD + 5, y - 22), (PAD + 12, y - 19), (PAD + 12, y - 14), (PAD + 4, y - 17)], TILE[2])
        im.hl(PAD + 6, y - 15, 6, rgb("#fff0b4") if on else TILE[1])
        add("lamp%d" % on, im, PAD + 7, y)
    im = canvas(18, 5)
    y = PAD + 5
    im.rect(PAD, y - 5, 18, 5, PLASTER[4])
    for i in range(3):
        im.rect(PAD + 2 + i * 5, y - 4, 3, 3, PLASTER[1])
    im.put(PAD + 16, y - 3, RED[3])
    add("strip", im, PAD + 9, y)
    im = canvas(30, 14)
    y = PAD + 14
    im.rect(PAD, y - 12, 30, 12, SKY[2])
    im.rect(PAD, y - 12, 8, 12, PLASTER[4])
    im.hl(PAD, y - 1, 30, SKY[1])
    im.hl(PAD + 8, y - 12, 22, SKY[3])
    for i in range(3):
        im.vl(PAD + 13 + i * 6, y - 11, 10, SKY[3])
    add("bedroll", im, PAD + 15, y)
    im = canvas(16, 12)
    y = PAD + 12
    im.rect(PAD, y - 11, 16, 11, PLASTER[3])
    im.hl(PAD, y - 11, 16, PLASTER[4])
    for j in range(2):
        for i in range(3):
            im.rect(PAD + 2 + i * 5, y - 9 + j * 4, 3, 2, [RED[3], TILE[3], AWN[2]][i])
    add("intercom", im, PAD + 8, y)


def signs():
    """Hanging name plates; readable at native scale with the 12 px font."""
    for name, s, bg in (("sign_clinic", "保健室", rgb("#2f6a5f")), ("sign_booth", "廣播台", rgb("#345783")), ("sign_base", "教室A103", rgb("#5e3a39")),
                        ("sign_coop", "合作社", rgb("#a34340")), ("sign_store", "器材庫", rgb("#475468")), ("sign_exit", "出口", rgb("#1f7a5c")),
                        ("sign_queue", "請排隊", rgb("#c98236"))):
        w = text_width(s) + 7
        im = canvas(w, 16)
        y = PAD + 16
        im.rect(PAD, y - 15, w, 15, bg)
        im.frame(PAD, y - 15, w, 15, shade(bg, 0.3))
        im.hl(PAD, y - 1, w, shade(bg, -0.3))
        text(im, s, PAD + 4, y - 14, PLASTER[4])
        add(name, im, PAD + w // 2, y)


def fx():
    """Small effect frames: dust, splash, spark, steam, leaf, sound glyphs."""
    im = Img(16 * 6, 16)
    for f in range(6):
        cx, cy, r = f * 16 + 8, 9, 2 + f * 0.9
        for k in range(7):
            a = k / 7 * math.tau + 0.4
            x, y = cx + math.cos(a) * (1 + f * 0.9), cy + math.sin(a) * (0.6 + f * 0.45)
            s = max(0.6, 2.4 - f * 0.35)
            m = Img(im.w, im.h)
            m.disc(x, y - f * 0.5, s, s, PLASTER[3])
            im.blit(m, 0, 0)
    SPRITES["fx_dust"] = (im, 8, 9)
    im = Img(8 * 4, 8)
    for f in range(4):
        cx = f * 8 + 4
        if f == 0:
            im.put(cx, 4, SKY[5])
        else:
            for dx, dy in ((-f, 0), (f, 0), (-f + 1, -f + 1), (f - 1, -f + 1)):
                im.put(cx + dx, 5 + dy, SKY[5] if f < 3 else SKY[4])
    SPRITES["fx_splash"] = (im, 4, 5)
    im = Img(16 * 4, 16)
    for f in range(4):
        cx, cy = f * 16 + 8, 8
        for k in range(8):
            a = k * math.tau / 8 + (0.2 if k % 2 else 0)
            l0, l1 = 1 + f * 1.6, 4 + f * (1.4 if k % 2 else 0.9)
            if l1 > l0:
                im.line(int(cx + math.cos(a) * l0), int(cy + math.sin(a) * l0), int(cx + math.cos(a) * l1), int(cy + math.sin(a) * l1),
                        PLASTER[4] if f < 2 else AWN[4])
    SPRITES["fx_hit"] = (im, 8, 8)
    im = Img(12 * 6, 20)
    for f in range(6):
        for j in range(4 + f * 2):
            x = f * 12 + 6 + int(round(math.sin(j * 0.7 + f) * 1.6))
            if (j + f) % 5 != 4:
                im.put(x, 18 - j, PLASTER[4], 200 - j * 12)
                im.put(x + 1, 18 - j, PLASTER[4], 110 - j * 7 if j < 14 else 20)
    SPRITES["fx_steam"] = (im, 6, 18)


ORDER = [pillar, water_cooler, bins, bench, extinguisher, info_board, duty_board, sinks, bikes, bins_big, crate_stack, gas_tanks, lectern,
         bookshelf, cabinet, shelf_low, clinic_bed, curtain, med_cabinet, clinic_desk, misc_clinic, booth, coop, store, trees, stalls,
         power_post, stage_set, outdoor, carts, speakers, tables, items, seats, appliances, signs, fx]


def pack(width: int = 1024) -> tuple[Img, dict]:
    names = sorted(SPRITES, key=lambda n: -SPRITES[n][0].h)
    x = y = shelf = 0
    pos = {}
    for n in names:
        im = SPRITES[n][0]
        if x + im.w > width:
            x, y, shelf = 0, y + shelf + 1, 0
        pos[n] = (x, y)
        x += im.w + 1
        shelf = max(shelf, im.h)
    out = Img(width, y + shelf)
    meta = {}
    for n in names:
        im, px_, py_ = SPRITES[n]
        ox, oy = pos[n]
        out.a[oy:oy + im.h, ox:ox + im.w] = im.a
        meta[n] = [ox, oy, im.w, im.h, px_, py_]
    return out, meta


def build() -> None:
    for f in ORDER:
        f()
    sheet, meta = pack()
    sheet.save("props.png")
    write_json("props.json", meta)


if __name__ == "__main__":
    build()
    if len(sys.argv) > 1:
        sheet, _ = pack(640)
        preview(sheet, os.path.join(sys.argv[1], "props.png"), 2)
        print(sheet.w, sheet.h, len(SPRITES))
