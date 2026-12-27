"""What can be found, worn, made and swung: on the floor, in the bag, in the hand, over a door.

Long things are laid along a line with `stick`, small ones are hand-written rows. One idea runs
through all of it: tape is always the same grey on a brown card core, rags are always washed blue,
planks always the same pale wood, so a made thing shows what it was made of.
"""
from __future__ import annotations

import math

from extras_bits import art
from extras_doors import ALU, pane
from px import Img, ramp

PLASTER, TILE, AWN = ramp("plaster"), ramp("tile"), ramp("awning")
SKY, WOOD, DENIM, SKIN = ramp("sky"), ramp("wood"), ramp("denim"), ramp("skin")
STEEL, RED, ORG, INKR = ramp("steel"), ramp("red"), ramp("orange"), ramp("ink")

# lit edge, middle, shaded edge
GRIP = (INKR[4], INKR[3], INKR[2])
POLE = (WOOD[5], WOOD[4], WOOD[2])                     # broom sticks and planks
ALLOY = (STEEL[5], STEEL[4], STEEL[2])
ASH = (WOOD[4], WOOD[3], WOOD[2])                      # the heavier wood of a bat
TAPE = (STEEL[4], STEEL[3], STEEL[1])
BLADE = (STEEL[5], STEEL[4], STEEL[3])
REDS = (RED[4], RED[2], RED[1])                        # bands on the pole
SOIL = WOOD[1]
COLLAR = (SKY[4], SKY[3], SKY[2])                      # plastic socket of a mop

KEY = {
    "W": PLASTER[4], "w": PLASTER[3], "v": PLASTER[2], "u": PLASTER[1], "U": PLASTER[0],
    "T": STEEL[5], "S": STEEL[4], "s": STEEL[3], "d": STEEL[2], "D": STEEL[1], "e": STEEL[0],
    "i": INKR[0], "K": INKR[1], "k": INKR[2], "j": INKR[3], "t": INKR[4],
    "n": WOOD[5], "l": WOOD[4], "o": WOOD[3], "m": WOOD[2], "M": WOOD[1],
    "C": SKY[5], "B": SKY[4], "b": SKY[3], "c": SKY[2],
    "P": RED[4], "R": RED[3], "r": RED[2], "q": RED[1],
    "O": ORG[3], "a": ORG[2], "A": ORG[1], "z": ORG[0],
    "G": TILE[4], "g": TILE[3], "h": TILE[2], "H": TILE[1],
    "V": AWN[4], "Y": AWN[3], "y": AWN[2], "x": AWN[1],
    "L": DENIM[4], "F": DENIM[3], "f": DENIM[2], "N": DENIM[1], "X": DENIM[0],
    "E": SKIN[4], "I": SKIN[3], "J": SKIN[2], "Q": SKIN[1],
}


def stick(im: Img, x0: float, y0: float, x1: float, y1: float, parts) -> None:
    """A long thing along a line. parts = [(from, to, half width there, half width at the end, tones)],
    from and to in pixels along the line; tones run from the lit upper edge to the shaded lower one."""
    n = math.hypot(x1 - x0, y1 - y0)
    dx, dy = (x1 - x0) / n, (y1 - y0) / n
    nx, ny = (dy, -dx) if dx > 0 else (-dy, dx)           # the lit side is the upper one
    for y in range(im.h):
        for x in range(im.w):
            ax, ay = x + 0.5 - x0, y + 0.5 - y0
            u, v = ax * dx + ay * dy, ax * nx + ay * ny
            for a, b, ha, hb, tones in parts:
                h = ha + (hb - ha) * (u - a) / (b - a)
                if a <= u < b and -h < v <= h:
                    im.put(x, y, tones[0] if v > h * 0.28 else tones[1] if v > -h * 0.42 else tones[2])


def strands(im: Img, x0: float, y0: float, x1: float, y1: float, h0: float, h1: float, ends) -> None:
    """Mop cotton: one strand for every entry of ends, which says how far it reaches along the line."""
    n = math.hypot(x1 - x0, y1 - y0)
    dx, dy = (x1 - x0) / n, (y1 - y0) / n
    for y in range(im.h):
        for x in range(im.w):
            ax, ay = x + 0.5 - x0, y + 0.5 - y0
            u, v = (ax * dx + ay * dy) / n, ax * dy - ay * dx
            h = h0 + (h1 - h0) * max(0.0, min(1.0, u)) ** 0.6
            q = (v / h + 1) / 2 * len(ends)
            if u >= 0 and 0 <= q < len(ends) and u <= ends[int(q)]:
                f = q - int(q)
                im.put(x, y, PLASTER[1 if u > 0.55 else 2] if f < 0.30 else PLASTER[4] if u < 0.82 else PLASTER[3])


def trimmed(im: Img) -> Img:
    """Cut to what is drawn, outline included, and one clear pixel all round."""
    ys, xs = im.a[:, :, 3].any(axis=1).nonzero()[0], im.a[:, :, 3].any(axis=0).nonzero()[0]
    return im.crop(int(xs[0]) - 1, int(ys[0]) - 1, int(xs[-1] - xs[0]) + 3, int(ys[-1] - ys[0]) + 3)


def inked(im: Img) -> Img:
    im.outline()
    return im


# --------------------------------------------------------------------------
# On the floor
# --------------------------------------------------------------------------
def thing_mop() -> Img:
    im = Img(32, 24)
    stick(im, 7, 15, 21, 8, [(0, 14, 1.1, 1.1, POLE), (11, 14.5, 1.7, 2.3, COLLAR)])
    strands(im, 19.5, 8.8, 27, 5.2, 2.0, 4.6, (0.80, 1.0, 0.92, 1.05, 0.90, 0.78))
    return trimmed(inked(im))


def thing_bat() -> Img:
    im = Img(32, 24)
    stick(im, 5, 16, 27, 6.5, [(0, 1.8, 2.0, 2.0, GRIP), (1.8, 7.5, 1.2, 1.2, GRIP), (7.5, 14, 1.2, 2.3, ALLOY), (14, 22, 2.4, 2.4, ALLOY)])
    return trimmed(inked(im))


def thing_spike() -> Img:
    im = Img(32, 24)
    stick(im, 5, 17, 27, 7.5, [(0, 1.8, 2.0, 2.0, ASH), (1.8, 7.5, 1.2, 1.2, GRIP), (7.5, 14, 1.2, 2.3, ASH), (14, 22, 2.4, 2.4, ASH)])
    for x, y, step in ((17, 8, -1), (21, 6, -1), (19, 14, 1), (23, 12, 1)):
        im.put(x, y, STEEL[5])
        im.put(x, y + step, STEEL[4])
    return trimmed(inked(im))


def rings(at: float, half: float, count: int) -> list:
    """Turns of tape, each with its dark seam."""
    out = []
    for k in range(count):
        out += [(at + 2 * k, at + 2 * k + 1, half, half, (STEEL[1],) * 3), (at + 2 * k + 1, at + 2 * k + 2, half, half, TAPE)]
    return out


def thing_spear() -> Img:
    im = Img(32, 24)
    stick(im, 5, 16, 27, 5, [(0, 15, 1.1, 1.1, POLE), (15.5, 23, 2.4, 0.5, BLADE)] + rings(12, 1.8, 2))
    return trimmed(inked(im))


def thing_pole() -> Img:
    """The life guards' pole: aluminium, a yellow hook that is round and soft."""
    im = Img(44, 24)
    stick(im, 3, 17, 34, 7, [(0, 33, 1.0, 1.0, ALLOY)] + [(u, u + 2.4, 1.2, 1.2, REDS) for u in (5, 12, 19)])
    for x, y in ((34, 6), (35, 5), (36, 4), (37, 4), (38, 4), (39, 5), (40, 6), (40, 7), (39, 8), (38, 9)):
        im.rect(x, y, 2, 2, AWN[3] if y < 7 else AWN[2])
    return trimmed(inked(im))


def thing_yam() -> Img:
    im = Img(20, 16)
    for x, y, a, b in ((7.2, 9.0, 5.2, 3.2), (12.4, 7.0, 4.6, 2.8)):
        im.disc(x + 0.5, y + 0.5, a, b, RED[0])
        im.disc(x, y, a - 0.4, b - 0.3, RED[1])
        im.disc(x - 0.8, y - 0.9, a - 2.0, b - 1.6, SKIN[2])
    im.put(2, 9, SOIL), im.put(16, 6, SOIL), im.put(9, 10, SOIL), im.put(13, 8, SOIL)
    return trimmed(inked(im))


def thing_alcohol() -> Img:
    im = Img(14, 18)
    im.rect(3, 6, 8, 10, SKY[4])
    im.vl(3, 6, 10, SKY[5]), im.vl(10, 6, 10, SKY[2]), im.vl(9, 7, 9, SKY[3])
    im.rect(4, 4, 6, 2, SKY[3])
    im.rect(5, 1, 4, 3, DENIM[3])
    im.vl(5, 1, 3, DENIM[4])
    im.rect(4, 9, 6, 4, PLASTER[4])
    im.rect(6, 9, 2, 4, RED[2]), im.rect(5, 10, 4, 2, RED[2])
    return trimmed(inked(im))


def thing_tape() -> Img:
    im = Img(24, 24)
    im.disc(11.7, 11.0, 5.6, 5.6, STEEL[1])
    im.disc(10.6, 10.5, 5.6, 5.6, STEEL[3])
    im.disc(10.3, 10.2, 4.9, 4.9, STEEL[4])
    im.disc(10.5, 10.5, 3.6, 3.6, STEEL[3])
    im.disc(10.5, 10.5, 2.9, 2.9, WOOD[4])
    im.disc(11.0, 11.0, 2.2, 2.2, WOOD[2])
    im.disc(10.5, 10.5, 1.6, 1.6, INKR[1])
    im.hl(12, 15, 7, STEEL[4])
    im.hl(12, 16, 6, STEEL[2])
    return trimmed(inked(im))


THINGS: dict[str, list[str]] = {
    "thing_sleeve": [
        "...........LLK...",
        ".LLSSLLSS.LFF....",
        "LFFTSFFTSLFFLLLLK",
        "LFFFTSFTSFFFFFFFK",
        "LFFFFSsFsFFFXXXX.",
        "LFFFFSsFsFFFFFFFK",
        "NffffSsfsfffXXXX.",
        "NfffsdfsdfffffffK",
        ".NNNddNddNNNNNNN.",
    ],
    "thing_pad": [
        "..LF.......LF..",
        ".LffN.....LffN.",
        ".FffNN...NFffN.",
        ".FfffFFFFFfffN.",
        "LFfffffffffffNN",
        "XNNNNNNXNNNNNNX",
        "LFFFFFFXLFFFFfN",
        "FfWWfffXFfffffN",
        "XNNNNNNXNNNNNNX",
        "LFFFFFFXLFFFFfN",
        "FffffffXFfffffN",
        "XNNNNNNXNNNNNNX",
        ".FffffNXFffffN.",
        "..NNNN...NNNN..",
    ],
    "thing_pack": [
        "..GGGGGGGGGG..",
        ".GgggggggggHg.",
        ".ghhhhhhhhhhH.",
        ".hkHHHHHHHHkH.",
        "..kOOOOOOOOk..",
        ".OkOOOOOOOOka.",
        ".OkaaaaaaaakA.",
        ".aSAAAAAAAASA.",
        "hOkaaaaaaaakAH",
        "gOaGGGGGGGaAgH",
        "gOaGgggggghAgH",
        "gOagWWgggghAgH",
        "hOaggggggghAhH",
        "HOahhhhhhhHAHH",
        ".AAAAAAAAAAAz.",
        "..zzzzzzzzzz..",
    ],
    "thing_cloth": [
        "..CCWCCCWCCC..",
        ".CCCWCCCWCCCb.",
        "CBBWBBBWBBBBbb",
        "BBBwBBBwBBBbbb",
        "ccccccccccccbb",
        "CCCwCCCwCCCCcb",
        "cccccccccccccb",
        ".BBwBBBwBBBBc.",
        "..........bbb.",
    ],
    "thing_scrap": [
        "TSs.....YY....",
        "TKs....YVYy...",
        "TSs.....yyx...",
        "TKs......xYx..",
        "TSSSSSSs..xYx.",
        "TSKSSKSd...xy.",
        "sddddddd.SS...",
        "........TKSd..",
        ".........dd...",
    ],
    "thing_bandage": [
        "..WWWWWW....",
        ".WuuuuuuW...",
        "WWuWWWWuWw..",
        "WWWuuuuWWw..",
        "WWWWrWWWWv..",
        "WWWrrrWWwv..",
        "WWWWrWWWwv..",
        "wWWWWWWwvvWW",
        ".wwwwwwvvwWw",
    ],
    "thing_ring": [
        "...STTTSs..",
        "...SssssSd.",
        "...RPRRRRr.",
        "...RPRRRRr.",
        ".YY.k.YYRr.",
        "YVYykYVYyr.",
        ".jWWWWWj.r.",
        "jWWWkWWWjS.",
        "jWWWkWWWjSs",
        "jWWWkkkWjs.",
        "jwWWWWWwj..",
        ".jwwwwwj...",
        "..jjjjj....",
        ".j.....j...",
    ],
    "thing_boom": [
        "....tttttttt....",
        "...jt......tj...",
        ".jjjjjjjjjjjjjj.",
        "jkkkkkkkkkkkkkkj",
        "jkkRkVkVkVkGkkKj",
        "jkjjjkkkkkkjjjKj",
        "jjTSsjjjjjjTSsjj",
        "jjSkdjaOOajSkdjj",
        "jjsddjAaaAjsddjj",
        "jkjjjkkkkkkjjjKj",
        "jKKKKKKKKKKKKKKj",
        ".jjjjjjjjjjjjjj.",
    ],
    "thing_mega": [
        "..........WW..",
        ".......RRRWWw.",
        "...TSRRRRRWWw.",
        "kkkSSRRRRRWWw.",
        "kkkssrrrrrWwv.",
        "...sdqrrrrwwv.",
        "....k..qqqwwv.",
        "....kk....vv..",
        "....jk........",
    ],
    "thing_notes": [
        ".PPPPPPPPPP..",
        "PRRRRRRRRRRY.",
        "PRWWWWWWRRrYY",
        "PRWKKKKWRRr..",
        "PRWWWWWWRRrG.",
        "PRRRRRRRRRrGG",
        "PRRRRRRRRRr..",
        "WwWwWwWwWwv..",
        ".qqqqqqqqqq..",
    ],
    "thing_flash": [
        "..WWWWWWWW..",
        ".WWwwwwwwWV.",
        "WWWWWWWWWVY.",
        "WwwwYYwwwVy.",
        "WWWYVVYWWVY.",
        "WwwwYYwwwyy.",
        "WWWWWWWWWy..",
        ".vvvvvvvv...",
    ],
    "thing_bread": [
        ".CCCCCCCCCCCCC.",
        "BTCCCyYYyCCCCTB",
        ".TCyYVYxYYyCCT.",
        "BTCYVxYxYxYCCTB",
        ".TyYxYxYxYxyCT.",
        "BTyxYxYxYxYyCTB",
        ".TyYxYxYxYxoCT.",
        "BTCyyYxYxYoWCTB",
        ".TCommyyymoCWT.",
        "BTCCCmmmmCCCCTB",
        ".BBBBBBBBBBBBB.",
    ],
}


def plank(im: Img, x0: float, y0: float, x1: float, y1: float, half: float, ends: bool = True) -> None:
    """Pale board with a little grain and two nails at each end."""
    n = math.hypot(x1 - x0, y1 - y0)
    stick(im, x0, y0, x1, y1, [(0, n, half, half, POLE)])
    dx, dy = (x1 - x0) / n, (y1 - y0) / n

    def at(u: float, v: float) -> tuple[int, int]:
        return int(x0 + dx * u + dy * v * half), int(y0 + dy * u - dx * v * half)

    for u, v, k in ((0.18, 0.1, 4), (0.40, -0.35, 6), (0.62, 0.2, 5), (0.80, -0.2, 3)):    # grain
        for q in range(k):
            im.put(*at(u * n + q, v), WOOD[3])
    if ends:
        for u in (2.5, n - 2.5):
            for v in (0.5, -0.45):
                im.put(*at(u, v), STEEL[0])


def crossed(w: int, h: int, boards) -> Img:
    """Boards on top of each other, each with its own outline."""
    im = Img(w, h)
    for q in boards:
        b = Img(w, h)
        plank(b, *q)
        b.outline()
        im.blit(b, 0, 0)
    return im


def thing_wood() -> Img:
    return trimmed(crossed(28, 22, [(5, 8, 21.5, 15, 2.0), (6, 15.5, 22.5, 8, 2.0)]))


# --------------------------------------------------------------------------
# In the bag: 24 x 24, 20 x 20 of it to draw in
# --------------------------------------------------------------------------
def icon() -> Img:
    return Img(24, 24)


def item_mop() -> Img:
    im = icon()
    stick(im, 8.5, 14.5, 22, 1, [(0, 16, 1.5, 1.5, POLE), (0, 4.6, 3.0, 2.3, COLLAR)])
    strands(im, 9, 12.5, 9, 22, 2.8, 7.0, (0.74, 0.96, 0.86, 1.0, 0.88, 0.97, 0.76))
    return inked(im)


def bat(im: Img, tones) -> None:
    stick(im, 3.5, 20.5, 20.5, 3.5, [(0, 1.8, 2.1, 2.1, GRIP), (1.8, 9, 1.5, 1.5, GRIP), (9, 16, 1.5, 2.9, tones), (16, 22.8, 3.0, 3.0, tones), (22.8, 24, 2.1, 2.1, tones)])
    for k in range(3):                                    # wrapped grip
        im.put(5 + k * 2, 18 - k * 2, INKR[1])
        im.put(6 + k * 2, 19 - k * 2, INKR[1])


def item_bat() -> Img:
    im = icon()
    bat(im, ALLOY)
    stick(im, 3.5, 20.5, 20.5, 3.5, [(16, 18, 3.0, 3.0, COLLAR)])
    return inked(im)


def item_spike() -> Img:
    im = icon()
    bat(im, ASH)
    for x, y in ((14, 10), (17, 7), (15, 7), (18, 4)):
        im.put(x, y, STEEL[4])
        im.put(x, y + 1, WOOD[1])
    for x, y in ((11, 5), (14, 2)):                       # points, up and out
        im.vl(x, y, 3, STEEL[4])
    for x, y in ((16, 12), (19, 9)):
        im.hl(x, y, 3, STEEL[3])
    return inked(im)


def item_spear() -> Img:
    im = icon()
    stick(im, 3.2, 20.8, 22, 2, [(0, 15, 1.5, 1.5, POLE), (15, 26, 3.0, 0.4, BLADE)] + rings(10, 2.3, 3))
    return inked(im)


def item_pole() -> Img:
    im = icon()
    stick(im, 2.4, 21.6, 16, 7.4, [(0, 21, 1.4, 1.4, ALLOY)] + [(u, u + 2.6, 1.7, 1.7, REDS) for u in (3, 9)])
    for x, y in ((14, 6), (14, 5), (14, 4), (15, 3), (16, 2), (17, 2), (18, 2), (19, 3), (20, 4), (20, 5), (20, 6), (19, 7), (18, 8)):
        im.rect(x, y, 2, 2, AWN[4] if y < 4 else AWN[3] if y < 6 else AWN[2])
    return inked(im)


def item_yam() -> Img:
    """Two of them, still with earth on."""
    im = icon()
    for x, y, a, b in ((14.4, 8.4, 6.8, 4.4), (9.4, 15.2, 6.8, 4.8)):
        im.disc(x + 0.6, y + 0.7, a, b, RED[0])
        im.disc(x, y, a - 0.5, b - 0.4, RED[1])
        im.disc(x - 1.0, y - 1.2, a - 2.6, b - 2.2, SKIN[1])
        im.disc(x - 2.0, y - 1.9, a - 4.6, 0.9, SKIN[2])
    for x, y in ((3, 16), (3, 14), (20, 7), (20, 8), (12, 17), (6, 18), (17, 10), (13, 6), (5, 13)):
        im.put(x, y, SOIL)
    return inked(im)


def item_alcohol() -> Img:
    im = icon()
    im.rect(6, 9, 12, 13, SKY[4])
    im.vl(6, 9, 13, SKY[5]), im.vl(7, 10, 11, SKY[5]), im.vl(17, 9, 13, SKY[2]), im.vl(16, 10, 12, SKY[3])
    im.hl(6, 21, 12, SKY[2])
    im.rect(7, 7, 10, 2, SKY[3])
    im.rect(9, 2, 6, 5, DENIM[3])
    im.vl(9, 2, 5, DENIM[4]), im.vl(14, 2, 5, DENIM[1]), im.hl(9, 2, 6, DENIM[4])
    im.rect(8, 11, 8, 8, PLASTER[4])
    im.vl(15, 11, 8, PLASTER[2])
    im.rect(11, 12, 2, 6, RED[2]), im.rect(9, 14, 6, 2, RED[2])
    return inked(im)


def item_tape() -> Img:
    im = icon()
    im.disc(12.5, 12.0, 9.0, 9.0, STEEL[1])
    im.disc(11.0, 11.0, 9.0, 9.0, STEEL[3])
    im.disc(10.6, 10.6, 8.2, 8.2, STEEL[4])
    im.disc(11.0, 11.0, 6.9, 6.9, STEEL[3])
    im.disc(11.0, 11.0, 6.0, 6.0, STEEL[4])
    im.disc(11.0, 11.0, 4.6, 4.6, WOOD[4])
    im.disc(11.5, 11.5, 4.0, 4.0, WOOD[2])
    im.disc(11.0, 11.0, 3.2, 3.2, WOOD[2], 0)
    im.rect(12, 18, 10, 4, STEEL[3])
    im.hl(12, 18, 9, STEEL[4])
    for x, y in ((21, 18), (21, 20)):
        im.a[y, x] = 0
    return inked(im)


def item_wood() -> Img:
    return crossed(24, 24, [(3.5, 7, 20.5, 16, 2.8), (3.5, 17.5, 20.5, 7.5, 2.8)])


def item_mend() -> Img:
    im = icon()
    stick(im, 4, 20.6, 12.5, 8.3, [(0, 14, 1.9, 1.9, POLE)])
    stick(im, 10, 14, 22, 5, [(0, 13.4, 1.9, 1.9, POLE)])
    stick(im, 6, 17, 17, 7, [(1.5, 13.5, 3.5, 3.5, TAPE)] + [(a, a + 1, 3.5, 3.5, (STEEL[1],) * 3) for a in (4.5, 8, 11.5)])
    return inked(im)


def item_board() -> Img:
    im = icon()
    im.rect(4, 2, 16, 20, ALU[3])
    for x in (4, 12):
        im.vl(x, 2, 20, ALU[4])
        im.vl(x + 7, 2, 20, ALU[1])
        pane(im, x + 2, 4, 4, 7)
        im.rect(x + 2, 14, 4, 6, ALU[2])
    im.outline()
    im.blit(crossed(24, 24, [(2, 9, 22, 6, 1.6), (2, 15, 22, 18, 1.6)]), 0, 0)
    return im


def item_bread() -> Img:
    """Pineapple bun in a clear bag: lattice crust, a crimped edge left and right, two streaks of shine."""
    im = icon()
    im.rect(2, 4, 20, 16, SKY[4])
    im.rect(5, 5, 14, 14, SKY[5])
    for y in range(4, 20):
        for x in (2, 3, 4, 19, 20, 21):
            im.put(x, y, STEEL[5] if y % 2 else SKY[4])
    for y in range(5, 20, 2):                             # pinked
        im.a[y, 2] = im.a[y, 21] = 0
    im.disc(12, 13.0, 6.8, 5.8, WOOD[2])
    im.disc(12, 12.0, 6.8, 6.0, AWN[2])
    im.disc(11.6, 11.0, 5.4, 4.6, AWN[3])
    for y in range(24):
        for x in range(24):
            if ((x + 0.5 - 12) / 6.4) ** 2 + ((y + 0.5 - 12) / 5.4) ** 2 <= 1 and ((x + y) % 4 == 0 or (x - y) % 4 == 0):
                im.put(x, y, AWN[1])
    for x, y in ((7, 8), (8, 7), (9, 6), (6, 9), (17, 15), (16, 16), (15, 17)):
        im.put(x, y, PLASTER[4])
    return inked(im)


ITEMS: dict[str, list[str]] = {
    "item_sleeve": [
        "....LKLKLKLK....",
        "....LFLFLFLFN...",
        "....LFXFXFXfN...",
        ".LK.LFXFXFXfN...",
        "LKK.LFFFFFFfN...",
        "LFFLLFFFFFFfN...",
        ".LFFFFFFFFFfN...",
        "..LFFFFFFFffN...",
        "...LFFFFFffN....",
        "...TSSSSSSsd....",
        "...sSSSSSssd....",
        "...LFFFFFFfN....",
        "..LFFFFFFFffN...",
        "..TTSSFFFFffN...",
        "..sSSSSSSFffN...",
        ".LFFsSSSSSSSsd..",
        ".LFFFFFsSSSSsd..",
        ".LFFFFFFFFssdd..",
        ".LFFFFFFFFFffN..",
        "..LNFLNFLNFNN...",
    ],
    "item_pad": [
        "...LFF......LFF...",
        "..LfffN....LfffN..",
        "..FfffN....FfffN..",
        "..FffffN..NffffN..",
        ".LFfffffFFffffffN.",
        ".FffffffffffffffN.",
        "XNNNNNNNNNNNNNNNNX",
        "LLFFFFFFXLLFFFFFfN",
        "LFffffffXFfffffffN",
        "FfWWWWffXFfffffffN",
        "FfWrrWffXFfffffffN",
        "XNNNNNNNXNNNNNNNNX",
        "LLFFFFFFXLLFFFFFfN",
        "LFffffffXFfffffffN",
        "FfffffffXFfffffffN",
        "XNNNNNNNXNNNNNNNNX",
        ".LFFFFFFXFFFFFFfN.",
        ".FffffffXfffffffN.",
        "..NffffNXNfffffN..",
        "....NNN....NNN....",
    ],
    "item_pack": [
        "...GGGGGGGGGGGG...",
        "..GgHgggggggggGg..",
        "..gHgHggggggggghH.",
        "..ghHhhhhhhhhhhhH.",
        "...hhkHHHHHHHkHH..",
        "...OOkOOOOOOOkOa..",
        "..OOOkOOOOOOOkOaA.",
        "..OaakaaaaaaakaaA.",
        "..OaaSaaaaaaaSaaA.",
        "..aAAkAAAAAAAkAAz.",
        "...zzkzzzzzzzkzz..",
        ".gOaakaaaaaaakaAhH",
        "gGOaGGGGGGGGGGgAgh",
        "gGOaGggggggggghAgh",
        "gGOagSSSSSSSSShAgh",
        "gGOagggggWWggghAgh",
        "ghOagggggWWggghAhH",
        "hHOahhhhhhhhhhHAhH",
        ".HAAAAAAAAAAAAAzH.",
        "..zzzzzzzzzzzzzz..",
    ],
    "item_cloth": [
        "....CCWWCCCCWWCC....",
        "...CCCWWCCCCWWCCb...",
        "..CCCWWCCCCWWCCCbb..",
        "..CCCWWCCCCWWCCCBb..",
        ".CCCWWCCCCWWCCCCBbb.",
        ".BBBWWBBBBWWBBBBBbb.",
        "BBBBwwBBBBwwBBBBbbbb",
        "ccccccccccccccccbbbc",
        "CCCCwwCCCCwwCCCCcbbc",
        "BBBBwwBBBBwwBBBBcbb.",
        "cccccccccccccccccbc.",
        "CCCCwwCCCCwwCCCCCcb.",
        "BBBBwwBBBBwwBBBBBBc.",
        ".bbbvvbbbbvvbbbbbbb.",
        "...........cbBBBBBb.",
        ".............bbbbc..",
    ],
    "item_scrap": [
        "TTTTTTTTTTTTTTTs....",
        "TSSSSSSSSSSSSSSd....",
        "TSSKKSSSSSSKKSSd....",
        "TSSKKSSSSSSKKSSd....",
        "TSSSSSSSSSSSSSSd....",
        "TSSSSdddddddddd.....",
        "TSSSd...............",
        "TSSSd..yYYYYy.......",
        "TKKSd.yVYYYYYx......",
        "TKKSd.xxxxxxxx......",
        "TSSSd...VYx...TTTs..",
        "TSSSd..xxxxx.TSSSSd.",
        "TSSSd...VYx.TSSKKSSd",
        "TKKSd..xxxxxSSKiiKSd",
        "TKKSd...VYx.sSKiiKsd",
        "TSSSd..xxxxxsSSKKssd",
        "TSSSd...VYx..ssssdd.",
        ".dddd...xYx...dddd..",
        ".........x..........",
    ],
    "item_bandage": [
        "...WWWWWWWW.........",
        ".WWwwwwwwwwWW.......",
        "WwwWWWWWWWWwwW......",
        "WwWWuuuuuuWWwW......",
        "WwWuuWWWWuuWwW......",
        "WwwWWuuuuWWwwW......",
        "WWwwwwwwwwwwWWv.....",
        "WWWWWWWWWWWWWwv.....",
        "WWWWWrrrWWWWWwv.....",
        "WWWWWrrrWWWWWwv.....",
        "WWWrrrrrrrWWWwv.....",
        "WWWrrrrrrrWWWwv.....",
        "WWWrrrrrrrWWWwv.....",
        "WWWWWrrrWWWWwwv.....",
        "WWWWWrrrWWWWwvWWWWW.",
        "wWWWWWWWWWWwwvWWWWWw",
        ".wwWWWWWWwwwvWWwWWw.",
        "...wwwwwwwwvwWWWWWWw",
        "...........wwwwwwww.",
    ],
    "item_ring": [
        "......STTTTTTs....",
        ".....STssssssSd...",
        ".....SSSSSSSSsd...",
        ".....RPPRRRRRrq...",
        "..YYYRPPRRYYYrq...",
        ".YVVYyPkkYVVYyq...",
        ".YVYYykSkYVYYyq...",
        "YyyyyjjkjjyyyyY...",
        "...jjWWWWWjjRrq...",
        "..jWWWWkWWWWjrq...",
        ".jWWWWWkWWWWWjSss.",
        ".jWWWWWkWWWWWjSss.",
        "jWkWWWWkWWWWkWjss.",
        ".jWWWWWWkkWWWjsd..",
        ".jWWWWWWWWkWWjsd..",
        ".jwWWWWWWWWWwjd...",
        "..jwwWWWWWwwj.....",
        "...jjwwwwwjj......",
        "..jj.jjjjj.jj.....",
        ".jj.........jj....",
    ],
    "item_boom": [
        "......tttttttt......",
        ".....tt......tt.....",
        ".....t........t.....",
        ".jjjjjjjjjjjjjjjjjj.",
        "jkkkkkkkkkkkkkkkkkkj",
        "jkRRkVkVkVkVkGkGkkKj",
        "jkkkkkkkkkkkkkkkkkKj",
        "jkkjjjjkkkkkkjjjjkKj",
        "jkjTTSsjkkkkjTTSsjKj",
        "jjTSSssdjaajTSSssdjj",
        "jjSSkkssjOOjSSkkssjj",
        "jjSskKsdjOOjSskKsdjj",
        "jjssssddjaajssssddjj",
        "jkjsdddjkAAkjsdddjKj",
        "jkkjjjjkkkkkkjjjjkKj",
        "jKKKKKKKKKKKKKKKKKKj",
        ".jjjjjjjjjjjjjjjjjj.",
        "..jj............jj..",
    ],
    "item_mega": [
        "...............WW...",
        "............PRRWWw..",
        ".........PPRRRRWWWw.",
        "......TSPRRRRRRWWWw.",
        "....kTSSRRRRRRRWWWw.",
        ".kkkkSSSRRRRRRRWWWw.",
        "kjjkkSSsRRRRRRrWWww.",
        "kjkkkSSsRRRRRrrWWww.",
        ".kkkkSssrrrrrrrWwwv.",
        "....kssdqrrrrrrwwwv.",
        "......sdqqqrrrrwwwv.",
        "......kk.qqqqrrwwvv.",
        "......kkk...qqqwwv..",
        "......jkk......vv...",
        "......jkk...........",
        "......jjk...........",
    ],
    "item_flash": [
        "....WWWWWWWWWWWW....",
        "...WWwwwwwwwwwwWV...",
        "..WWWWWWWWWWWWWVYV..",
        ".WWwwwwwwwwwwwWVYy..",
        "WWWWWWWWWWWWWWVYyy..",
        "WwwwwwwYwwwwwwVYyy..",
        "WWWYWWWVWWWYWWVYyy..",
        "WwwwYwVVVwYwwwVYyy..",
        "WWWWWVVVVVWWWWVYyy..",
        "WwwYVVVVVVVYwwVYyy..",
        "WWWWWVVVVVWWWWVYyy..",
        "WwwwYwVVVwYwwwVYy...",
        "WWWYWWWVWWWYWWVy....",
        "WwwwwwwYwwwwwwy.....",
        "WWWWWWWWWWWWWW......",
        ".vvvvvvvvvvvv.......",
    ],
    "item_can": [
        "..STTTTTTs..",
        ".STssssssSd.",
        ".TsdKKddsSd.",
        "STSssssssSsd",
        "TTSSSSSSSssd",
        "RPPRRRRRRRrq",
        "RPPRRRRRRRrq",
        "RPPRRRRWWWrq",
        "RPPRRWWWWWrq",
        "RPPWWWWWRRrq",
        "WWWWWWRRRRrq",
        "WWWWRRRRRRrq",
        "RPPRRRRRRRrq",
        "RPPRRRRRRRrq",
        "RPPRRRRRRRrq",
        "TTSSSSSSSssd",
        ".TSSSSSSssd.",
        "..sssssddd..",
    ],
    "item_kit": [
        ".......kkkkkk.......",
        "......kj....jk......",
        "......kj....jk......",
        ".PPPPPPPPPPPPPPPPPP.",
        "PRRRRRRRRRRRRRRRRRRr",
        "PRRRRRRRRRRRRRRRRRRr",
        "PRRRRRRRRRRRRRRRRRRr",
        "qqqqSqqqqqqqqqqSqqqq",
        "RrrrsrrrWWWWrrrsrrrq",
        "RrrrrrrrWWWWrrrrrrrq",
        "RrrrrrrrWWWWrrrrrrrq",
        "RrrrrWWWWWWWWWWrrrrq",
        "RrrrrWWWWWWWWWWrrrrq",
        "RrrrrWWWWWWWWWWrrrrq",
        "RrrrrrrrWWWWrrrrrrrq",
        "RrrrrrrrWWWWrrrrrrrq",
        "RrrrrrrrWWWWrrrrrrrq",
        ".qqqqqqqqqqqqqqqqqq.",
    ],
    "item_battery": [
        "......kkkkkkkk......",
        ".....kj......jk.....",
        "..PRr.........TSs...",
        "..RRr.........SSs...",
        ".ssssssssssssssssss.",
        ".Sddddddddddddddddd.",
        ".sdddddddddddddddDD.",
        ".DDDDDDDDDDDDDDDDDD.",
        ".GggggggggggggggggH.",
        ".ghhhhhhhhhhhhhhhhH.",
        ".ghVYYYYYYYYYYYYhhH.",
        ".ghYYYYYkkkYYYYyhhH.",
        ".ghYYYYkkkYYYYYyhhH.",
        ".ghYYYkkkkkkYYYyhhH.",
        ".ghYYYYYkkkYYYYyhhH.",
        ".ghYYYYkkYYYYYYyhhH.",
        ".ghyyyyyyyyyyyyyhhH.",
        ".ghhhhhhhhhhhhhhhhH.",
        ".HHHHHHHHHHHHHHHHHH.",
    ],
    "item_crate": [
        "...nnn.....nnn......",
        "..nllln..VnllonYYy..",
        ".nlWllloVYYllloYYYy.",
        ".nllllloYYYyllooYYy.",
        "CBllllloYYYylloOYYyB",
        "CBBBBBBBBBBBBBBBBBBb",
        "CBBBBBBBBBBBBBBBBBBb",
        "bbbbbbbbbbbbbbbbbbbb",
        "Bbbbbbbbbbbbbbbbbbbc",
        "Bbbcccbbcccbbcccbbbc",
        "Bbbcccbbcccbbcccbbbc",
        "cccccccccccccccccccc",
        "Bbbbbbbbbbbbbbbbbbbc",
        "Bbbcccbbcccbbcccbbbc",
        "Bbbcccbbcccbbcccbbbc",
        "Bbbbbbbbbbbbbbbbbbbc",
        "cccccccccccccccccccc",
    ],
}


def centred(rows) -> Img:
    im = icon()
    im.ascii(rows, KEY, 2 + (20 - max(len(r) for r in rows)) // 2, 2 + (20 - len(rows)) // 2)
    return inked(im)


# --------------------------------------------------------------------------
# In the hand: pointing right, the fist closes over the first pixels
# --------------------------------------------------------------------------
HELD: dict[str, list[str]] = {
    "held_mop": [
        ".....................wWWWWw...",
        "...................BBWvvvwWWW.",
        "nnnnlnnnnnnnlnnnnnnBBWWWWWvvWW",
        "ommoooooomooooomooobbvvwWWWWWw",
        "...................bbWWWWvvwWW",
        ".....................wwWWWWv..",
    ],
    "held_bat": [
        "j..........STTTTTTTTTTS.",
        "jjtjjtjjSSTTTTTTTTTTTTSS",
        "jjjtjjtjSSSSSSBBSSSSSSSs",
        "kkkkkkkksssssdbbssssssss",
        "k..........ddddddddddds.",
    ],
    "held_spike": [
        ".............T...T..T....",
        "o.........lllSlllSllSlll.",
        "ojjtjjtlllllllllllllllllo",
        "ojtjjtjoooooTooooTooToooo",
        "mkkkkkkmmoooooomoooooooom",
        "m.........mmSmmmSmmSmmmm.",
        "............T...T..T.....",
    ],
    "held_pole": [
        "......................................YYY..",
        ".....................................Yy..yY",
        "TTPPTTTTTTPPTTTTTTTPPTTTTTTTTPPTTTTTTY....y",
        "SSrrSSSSSSrrSSSSSSSrrSSSSSSSSrrSSSSSS.....y",
        "..........................................y",
    ],
    "held_spear": [
        "....................SsSs............",
        "nnnnlnnnnnnnlnnnnnnnTsTsTTTTTTTTTT..",
        "ommoooooomoooooomooosdsdSSSSSSSSSSTT",
        "....................sdsdssssssss....",
    ],
}


# --------------------------------------------------------------------------
# Nailed over a door that is shut
# --------------------------------------------------------------------------
def planks() -> dict[str, Img]:
    return {
        "plank_h": crossed(48, 32, [(1, 9, 47, 5.5, 2.3), (1, 15.5, 47, 19, 2.3), (1, 28, 47, 25.5, 2.3)]),
        "plank_v": crossed(16, 48, [(1, 8, 15, 5, 1.9), (1, 17, 15, 20, 1.9), (1, 31, 15, 28, 1.9), (1, 41, 15, 43, 1.9)]),
    }


# --------------------------------------------------------------------------
# Small marks of the interface, and the one that hangs over a cupboard
# --------------------------------------------------------------------------
UI: dict[str, list[str]] = {
    "ui_shield": [
        "SSSSSSSSSSs",
        "SBBBBBbbbbs",
        "SBCCBBbbbcs",
        "SBCBBBbbbcs",
        "SBCBBBbbbcs",
        "SBBBBBbbbcs",
        "SBBBBBbbbcs",
        ".SBBBBbbcs.",
        ".SBBBBbbcs.",
        "..SBBBbcs..",
        "...SBBcs...",
        "....Sss....",
    ],
    "ui_fist": [
        ".EEJEEJEEJ..",
        "EIIJIIJIIJEJ",
        "EIIJIIJIIJIJ",
        "EIIJIIJIIJIJ",
        "IIJQIJQIJQIJ",
        "QQQQQQQQQQIJ",
        "EEEEEEIIIIIJ",
        "JIIIIIIIIIJJ",
        ".JJJIIIIIIJ.",
        "..IIIIIIIJ..",
        "..JJJJJJJJ..",
    ],
    "ui_star": [
        ".....V.....",
        ".....V.....",
        "....VVY....",
        "....VYY....",
        "VVVVVYYYYYy",
        ".VVYYYYYYy.",
        "..VYYYYyy..",
        "..YYYYYyy..",
        "..YYYyyyy..",
        ".YYyy.yyyx.",
        ".yy.....xx.",
    ],
    "ui_down": [
        ".kkk.............",
        "kkkIE.WWWW.......",
        "kkIIIWWWWWwfff...",
        "kkIIJWWwWWwffffkk",
        ".kJJ.wwIIwvNNNNkk",
        ".......JII.......",
    ],
    "ui_food": [                                          # held over the bowl: upright in the rice is for the dead
        "............ll",
        ".........lll..",
        "......lll...oo",
        "...WWW...ooo..",
        "..WWWWWooo....",
        ".WWwWWWWwWW...",
        "PPRRRRRRRRRr..",
        "PRRRRRRRRRrr..",
        ".RWWRRWWRrr...",
        ".RRRRRRRRrr...",
        "..RRRRRRrr....",
        "....qqqq......",
    ],
}
SEARCH = [
    "..WWWC....",
    ".WCSSCB...",
    "WCTTSSCB..",
    "WCTSSSCB..",
    "WCSSSsCB..",
    ".CCSsCB...",
    "..CBBBCB..",
    "......BCC.",
    ".......BCC",
    "........BB",
]


def pieces() -> dict[str, tuple[Img, int | None, int, bool]]:
    """name -> (sprite, pivot x or None for the middle, pivot y, fills its record)"""
    out = {}
    for f in (thing_mop, thing_bat, thing_spike, thing_spear, thing_wood, thing_tape, thing_pole, thing_yam, thing_alcohol):
        im = f()
        out[f.__name__] = (im, None, im.h - 2, False)
    for name, rows in THINGS.items():
        im = art(rows, KEY)
        out[name] = (im, None, im.h - 2, False)
    for f in (item_mop, item_bat, item_spike, item_spear, item_tape, item_wood, item_mend, item_board, item_bread, item_pole, item_yam, item_alcohol):
        out[f.__name__] = (f(), None, 24, False)
    for name, rows in ITEMS.items():
        out[name] = (centred(rows), None, 24, False)
    for name, rows in HELD.items():
        im = art(rows, KEY)
        out[name] = (im, 5, im.h // 2, False)
    for name, im in planks().items():
        out[name] = (im, None, im.h, True)
    for name, rows in UI.items():
        im = art(rows, KEY)
        out[name] = (im, None, im.h, False)
    im = art(SEARCH, {**KEY, "W": PLASTER[4], "C": AWN[3], "B": AWN[1]})
    out["mark_search"] = (im, None, im.h - 1, False)
    return out
