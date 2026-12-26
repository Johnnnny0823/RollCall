"""Small things of the fair and of what comes after it: balloons, bunting, ropes, signs, the pram, a sheet over somebody, what people dropped."""
from __future__ import annotations

import math

from place_kit import (AWN, DENIM, INKR, LEAF, ORG, PLASTER, RED, SKIN, SKY, STEEL, STONE, TILE, VIO, WHITE, WOOD, Cv, add, box, leg, lerp_c, np, plate, ring, rng,
                       shade)

FLAGS = (RED[3], AWN[3], TILE[4], SKY[4], ORG[3], VIO[4])


# --------------------------------------------------------------------------
# Hanging and floating
# --------------------------------------------------------------------------
def balloon(name: str, tones, bend: int) -> None:
    s = Cv(10, 27)
    for y in range(13, 27):                                # string
        s.put(5 + round(bend * math.sin((y - 13) / 13 * math.pi)), y, PLASTER[1])
    b = Cv(10, 27)
    b.disc(5, 5.5, 5, 5.8, tones[1])
    b.disc(4.4, 4.8, 3.8, 4.4, tones[2])
    b.rect(2, 2, 2, 3, WHITE)
    b.put(3, 1, tones[3])
    b.vl(8, 6, 3, tones[0])
    b.rect(4, 11, 2, 2, tones[0])                          # knot
    s.lay(b)
    add(name, s)


def bunting(name: str, w: int, h: int) -> None:
    """A string of little flags. The ends are cut so that pieces join; the long one hangs across the picture, the tall one runs away from us."""
    s = Cv(w, h)
    if w > h:
        for x in range(w):
            y = round(5.0 * math.sin(math.pi * (x + 0.5) / w))
            s.put(x, y, PLASTER[3])
        for i in range(w // 9):
            x = 1 + (w % 9) // 2 + i * 9 - (w == 64)
            y = 1 + round(5.0 * math.sin(math.pi * (x + 4) / w))
            c = FLAGS[i % 6]
            s.poly([(x, y), (x + 7, y), (x + 3.5, y + 8)], c)
            s.hl(x, y, 7, shade(c, 0.35))
    else:
        for y in range(h):
            s.put(6 + round(1.2 * math.sin(math.pi * y / h)), y, PLASTER[3])
        for i in range(8):
            y, side = 1 + i * 8, i % 2
            c = FLAGS[(i + 2) % 6]
            pts = [(7, y), (7, y + 6), (14, y + 5)] if side else [(6, y), (6, y + 6), (-1, y + 5)]
            s.poly(pts, c)
            s.vl(7 if side else 5, y, 5, shade(c, 0.35))
    s.outline()
    for q in ((-s.p, -s.p, s.p, s.h), (w, -s.p, s.p, s.h)) if w > h else ((-s.p, -s.p, s.w, s.p), (-s.p, h, s.w, s.p)):
        s.clear(*q)
    add(name, s, kind="wall", up=42 if w > h else 60, ink=False)


def flag_stand() -> None:
    s = Cv(20, 60)
    s.rect(1, 57, 9, 3, STONE[2])
    s.hl(1, 57, 9, STONE[4])
    s.rect(4, 0, 2, 57, STEEL[3])
    s.vl(4, 0, 57, STEEL[5])
    s.rect(3, -2, 4, 2, AWN[3])
    f = Cv(20, 60)                                         # a tall narrow flag, as clubs carry them
    for y in range(3, 42):
        k = round(1.4 * math.sin(y / 5.2))
        c = RED[2] if y < 30 else AWN[3]
        f.rect(6, y, 12 + k, 1, c)
        f.put(6 + 11 + k, y, shade(c, -0.25))
        f.put(6, y, shade(c, 0.3))
        if math.sin(y / 5.2) > 0.6:
            f.hl(8, y, 8, shade(c, 0.10))
    f.disc(11.5, 14, 4, 4, WHITE)                          # emblem: sun over a cape
    f.disc(11.5, 13, 2, 2, ORG[2])
    f.hl(8, 16, 7, TILE[2])
    for y in (33, 36, 39):
        f.hl(8, y, 8, RED[2])
    s.lay(f)
    add("flag_stand", s)


def queue_rope() -> None:
    s = Cv(32, 19)
    for x in (0, 28):
        s.rect(x, 17, 6 if x else 5, 2, STEEL[1])
        s.rect(x + 1, 3, 2, 14, AWN[2])
        s.vl(x + 1, 3, 14, AWN[4])
        s.rect(x, 1, 4, 3, AWN[3])
        s.put(x, 1, WHITE)
    for x in range(4, 28):
        y = 4 + round(6 * math.sin((x - 4) / 23 * math.pi))
        s.rect(x, y, 1, 3, RED[2])
        s.put(x, y, RED[3] if x % 4 else RED[4])
        s.put(x, y + 2, RED[1])
    add("queue_rope", s)


def fair_signs() -> None:
    s = Cv(24, 31)                                         # a folding board with chalk: a bowl, its steam and a price
    s.poly([(4, 0), (20, 0), (23, 31), (1, 31)], WOOD[3])
    s.line(4, 0, 1, 30, WOOD[5])
    s.poly([(6, 3), (18, 3), (20, 26), (4, 26)], TILE[0])
    s.poly([(8, 14), (16, 14), (14, 19), (10, 19)], AWN[4])
    s.hl(7, 13, 10, WHITE)
    for x in (9, 12, 15):
        s.put(x, 10, PLASTER[3])
        s.put(x + 1, 9, PLASTER[3])
        s.put(x, 8, PLASTER[3])
    s.hl(7, 22, 4, RED[4])
    s.hl(13, 22, 5, WHITE)
    s.hl(8, 24, 8, SKY[4])
    s.rect(1, 29, 3, 2, WOOD[1])
    s.rect(20, 29, 3, 2, WOOD[1])
    add("fair_sign_a", s)
    s = Cv(24, 31)                                         # an arrow somebody cut from cardboard
    s.rect(10, 12, 4, 19, WOOD[3])
    s.vl(10, 12, 19, WOOD[5])
    s.rect(6, 29, 12, 2, WOOD[1])
    a = Cv(24, 31)
    a.poly([(0, 5), (13, 5), (13, 0), (24, 9), (13, 18), (13, 13), (0, 13)], AWN[3])
    a.line(0, 5, 12, 5, AWN[4])
    a.poly([(3, 7), (15, 7), (15, 5), (20, 9), (15, 13), (15, 11), (3, 11)], ORG[2])
    a.put(2, 12, STEEL[4])
    s.lay(a)
    b = Cv(24, 31)
    b.rect(3, 19, 16, 7, WHITE)
    b.hl(5, 21, 10, RED[2])
    b.hl(5, 23, 7, INKR[3])
    s.lay(b)
    add("fair_sign_b", s)


def gas_bottle() -> None:
    s = Cv(12, 21)
    c = lerp_c(SKY[3], STEEL[4], 0.45)
    s.rect(1, 7, 10, 13, c)
    s.hl(2, 5, 8, shade(c, 0.35))
    s.hl(1, 6, 10, shade(c, 0.2))
    s.vl(2, 7, 12, shade(c, 0.45))
    s.vl(3, 7, 12, shade(c, 0.25))
    s.rect(8, 7, 3, 13, shade(c, -0.25))
    s.rect(1, 12, 10, 2, RED[2])
    s.hl(2, 20, 8, STEEL[0])
    s.frame(3, 0, 6, 4, STEEL[3])                          # collar
    s.rect(5, 1, 3, 4, AWN[2])
    s.line(8, 2, 11, 4, ORG[1])                            # hose
    s.vl(11, 4, 4, ORG[1])
    add("gas_bottle", s)


def stage_drum() -> None:
    s = Cv(24, 25)
    for x0, x1 in ((5, 2), (18, 21)):
        s.line(x0, 18, x1, 24, STEEL[3])
        s.line(x0 + 1, 18, x1 + 1, 24, STEEL[1])
    s.rect(1, 6, 22, 13, RED[2])
    for i, k in ((1, RED[3]), (2, RED[3]), (3, RED[4]), (4, RED[3]), (20, RED[1]), (21, RED[1]), (22, RED[1])):
        s.vl(i, 6, 13, k)
    for x in (6, 12, 18):
        s.line(x, 7, x - 3, 17, AWN[3])
        s.line(x - 3, 7, x, 17, AWN[2])
    s.hl(1, 18, 22, AWN[2])
    s.disc(12, 6, 11, 3.6, AWN[2])
    s.disc(12, 5.4, 10, 3, WHITE)
    s.disc(13, 6, 7, 1.8, PLASTER[3])
    s.line(8, 5, 18, 1, WOOD[4])                           # sticks laid across it
    s.line(12, 6, 21, 4, WOOD[4])
    add("stage_drum", s)


# --------------------------------------------------------------------------
# The pram
# --------------------------------------------------------------------------
def pram() -> None:
    for name in ("pram", "pram_empty"):
        s = Cv(24, 27)
        s.line(19, 11, 23, 4, STEEL[4])                    # handle
        s.rect(21, 3, 3, 2, INKR[2])
        for x in (5, 18):
            s.line(12, 16, x, 22, STEEL[3])
        c = SKY[3]
        s.poly([(2, 10), (21, 10), (19, 17), (5, 17)], c)  # carry cot
        s.hl(2, 10, 19, SKY[5])
        s.hl(5, 16, 14, SKY[2])
        h = Cv(24, 27)                                     # hood on the left
        h.poly([(1, 11), (1, 6), (4, 2), (9, 1), (13, 11)], c)
        h.line(1, 6, 4, 2, SKY[5])
        h.line(4, 2, 8, 1, SKY[5])
        h.line(5, 3, 9, 10, SKY[2])
        h.line(8, 2, 11, 10, SKY[2])
        s.lay(h)
        if name == "pram":
            s.poly([(12, 10), (20, 10), (19, 7), (14, 7)], AWN[4])
            s.hl(14, 7, 5, WHITE)
            s.put(16, 9, ORG[3])
        else:                                              # the blanket hangs out, nothing else
            s.rect(12, 9, 8, 1, INKR[1])
            b = Cv(24, 27)
            b.poly([(13, 9), (18, 9), (19, 15), (17, 22), (13, 20), (14, 14)], AWN[4])
            b.line(14, 10, 15, 20, AWN[3])
            b.line(17, 10, 17, 21, WHITE)
            b.put(16, 15, ORG[3])
            s.lay(b)
        w = Cv(24, 27)
        for x in (5, 18):
            w.disc(x + 0.5, 23.5, 3.5, 3.5, INKR[1])
            w.disc(x + 0.5, 23.5, 1.8, 1.8, STEEL[4])
        s.lay(w)
        add(name, s)


def swaddle(s: Cv, x: int, y: int, w: int, h: int) -> None:
    """A bundle, head to the left: hardly more than a cheek and a tuft."""
    s.disc(x + w / 2, y + h / 2, w / 2, h / 2, AWN[4])
    s.disc(x + w * 0.62, y + h * 0.36, w * 0.28, h * 0.22, WHITE)
    s.line(x + w // 2 - 1, y + h - 2, x + w - 3, y + h // 2, AWN[3])
    s.hl(x + w // 3, y + h - 1, w // 2, AWN[2])
    k = max(2, h // 3)
    s.disc(x + w * 0.27, y + h * 0.46, k * 0.9, k * 0.85, SKIN[3])
    s.put(int(x + w * 0.27), int(y + h * 0.46 - k * 0.7), WOOD[1])
    s.put(int(x + w * 0.27) + 1, int(y + h * 0.46 - k * 0.7), WOOD[1])


def baby() -> None:
    s = Cv(12, 10)
    swaddle(s, 0, 0, 12, 10)
    s.put(3, 5, SKIN[1])
    add("baby_held", s)
    s = Cv(24, 24)
    swaddle(s, 2, 4, 20, 16)
    for x in (5, 8):                                       # asleep
        s.hl(x, 11, 2, SKIN[1])
    s.put(7, 13, SKIN[2])
    s.put(5, 13, RED[4])
    for x, y in ((14, 9), (17, 13), (13, 16)):
        s.rect(x, y, 2, 2, ORG[4])
    add("item_baby", s, 12, 24, "icon")


# --------------------------------------------------------------------------
# On the ground
# --------------------------------------------------------------------------
def body_cover() -> None:
    s = Cv(36, 17)
    s.poly([(1, 9), (4, 4), (11, 2), (20, 3), (30, 4), (35, 8), (34, 13), (26, 15), (12, 16), (3, 14)], PLASTER[3])
    s.poly([(4, 8), (7, 4), (12, 4), (14, 8), (10, 11), (5, 11)], WHITE)     # over the head
    s.poly([(13, 6), (28, 6), (32, 9), (28, 10), (15, 9)], WHITE)
    for a in ((12, 4, 14, 12), (20, 5, 18, 14), (27, 6, 28, 13), (32, 9, 31, 13)):
        s.line(*a, PLASTER[2])
    s.line(4, 13, 12, 15, PLASTER[1])
    s.line(12, 15, 26, 14, PLASTER[1])
    s.line(26, 14, 33, 12, PLASTER[1])
    for x, y in ((1, 13), (33, 5)):                        # stones, so that the wind leaves it alone
        s.rect(x, y, 3, 2, STONE[2])
        s.hl(x, y, 3, STONE[4])
    add("body_cover", s, kind="flat")


def lost() -> None:
    s = Cv(14, 10)                                         # straw hat
    s.disc(7, 5.5, 7, 4.2, AWN[2])
    s.disc(6.6, 5, 6, 3.2, AWN[3])
    s.disc(7, 4.2, 3.6, 2.6, AWN[4])
    s.hl(4, 6, 7, RED[2])
    add("lost_hat", s, kind="flat")
    s = Cv(24, 10)                                         # walking stick
    s.line(4, 7, 22, 2, WOOD[3])
    s.line(4, 8, 22, 3, WOOD[2])
    s.line(4, 7, 1, 5, WOOD[4])
    s.line(1, 5, 2, 2, WOOD[4])
    s.put(3, 1, WOOD[4])
    s.rect(21, 2, 2, 2, INKR[2])
    add("lost_cane", s, kind="flat")
    s = Cv(18, 10)                                         # a balloon that has lost its air, still on its string
    s.disc(5, 5, 4.6, 3.4, RED[2])
    s.disc(4.2, 4.2, 2.8, 1.8, RED[3])
    s.put(3, 3, WHITE)
    s.rect(9, 5, 2, 2, RED[1])
    for x in range(11, 18):
        s.put(x, 6 + round(1.6 * math.sin(x * 1.1)), PLASTER[2])
    add("lost_balloon", s, kind="flat")
    s = Cv(26, 10)                                         # sash of an old student
    for x in range(26):
        y = 3 + round(2.0 * math.sin(x / 3.6))
        s.rect(x, y, 1, 4, RED[2] if x % 9 else RED[3])
        s.put(x, y, AWN[3])
        s.put(x, y + 3, AWN[2])
    for x in (8, 12, 16):
        s.rect(x, 4 + round(2.0 * math.sin(x / 3.6)), 2, 2, AWN[4])
    add("lost_sash", s, kind="flat")
    s = Cv(13, 9)                                          # what is left of one that burst
    for pts, c in (([(1, 4), (5, 2), (6, 5), (3, 7)], VIO[3]), ([(7, 1), (10, 2), (8, 4)], VIO[3]), ([(8, 6), (11, 5), (10, 8)], VIO[2])):
        s.poly(pts, c)
    s.put(3, 4, VIO[4])
    s.line(6, 5, 12, 8, PLASTER[2])
    add("balloon_pop", s, kind="flat")


def skid() -> None:
    """Two tyres that locked, going from right to left where the car stopped. Lies on asphalt, no outline."""
    s, r = Cv(96, 24), rng("skid")
    for off, start in ((0, 4), (13, 0)):
        for x in range(start, 95):
            k = (x - start) / (95 - start)
            y = off + 2 + 7.0 * k ** 2.2
            if r.random() < 0.98 - 0.72 * k ** 1.4:        # thin where he began to brake
                s.rect(x, round(y), 1, 3, INKR[1] if r.random() < 0.8 - 0.5 * k else INKR[2])
                if r.random() < 0.5:
                    s.put(x, round(y) + (0 if r.random() < 0.5 else 2), INKR[2])
    s.a[s.oh + s.p:] = 0
    add("skid", s, kind="flat", ink=False)


def draw() -> None:
    balloon("balloon_a", RED[1:5], 1)
    balloon("balloon_b", (AWN[1], AWN[2], AWN[3], AWN[4]), -1)
    balloon("balloon_c", (SKY[2], SKY[3], SKY[4], SKY[5]), 1)
    bunting("bunting_h", 64, 14)
    bunting("bunting_w", 96, 14)
    bunting("bunting_v", 14, 64)
    for f in (flag_stand, queue_rope, fair_signs, gas_bottle, stage_drum, pram, baby, body_cover, lost, skid):
        f()
