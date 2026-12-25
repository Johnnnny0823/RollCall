"""Title lettering and the program icon.

The six characters are drawn stroke by stroke on an integer grid, in chalk on a cut-out of
blackboard. The sun half of the first one is yellow chalk and the moon half blue, because the
game is one day and one night; the last one is ticked off in red pen.
"""
from __future__ import annotations

import numpy as np

from px import INK, Img, lerp_c, ramp, rng, shade

PLASTER, SKY, AWN, RED, TILE = ramp("plaster"), ramp("sky"), ramp("awning"), ramp("red"), ramp("tile")
CHALK, SUN, MOON = PLASTER[4], AWN[3], SKY[5]
BOARD = shade(TILE[0], -0.42)


TALL = 1.24                           # the glyphs are designed on 32 x 37 and drawn 46 high


class Pen:
    """Strokes on an integer grid. A level stroke rises one pixel somewhere past the middle, as a hand would."""

    def __init__(self, im: Img, ox: int, oy: int, tall: float = TALL):
        self.im, self.ox, self.oy, self.tall, self.c = im, ox, oy, tall, CHALK

    def y(self, y: float) -> int:
        return self.oy + round(y * self.tall)

    def h(self, x0: int, x1: int, y: int, w: int = 3) -> None:
        cut = x0 + (x1 - x0) * (5 + (y * 5) % 4) // 10
        self.im.rect(self.ox + x0, self.y(y), cut - x0 + 1, w, self.c)
        self.im.rect(self.ox + cut + 1, self.y(y) - (1 if x1 - x0 > 14 else 0), x1 - cut, w, self.c)

    def v(self, x: int, y0: int, y1: int, w: int = 4) -> None:
        self.im.rect(self.ox + x, self.y(y0), w, self.y(y1) - self.y(y0) + 1, self.c)

    def sweep(self, pts, w0: float, w1: float) -> None:
        """Slanted stroke through pts, its thickness going from w0 to w1."""
        pts = [(self.ox + x, self.y(y)) for x, y in pts]
        length = [max(abs(q[1] - p[1]), abs(q[0] - p[0])) for p, q in zip(pts, pts[1:])]
        total, run = sum(length) or 1, 0.0
        for (xa, ya), (xb, yb), seg in zip(pts, pts[1:], length):
            for s in range(seg * 2 + 1):
                t = s / (seg * 2 or 1)
                k = max(1, round(w0 + (w1 - w0) * (run + seg * t) / total))
                self.im.rect(round(xa + (xb - xa) * t - k / 2), round(ya + (yb - ya) * t - k / 2), k, k, self.c)
            run += seg


def ming(p: Pen) -> None:                                 # sun beside moon
    p.c = SUN
    p.v(0, 6, 28)
    p.v(9, 6, 28)
    p.h(0, 12, 6)
    p.h(0, 12, 15)
    p.h(0, 12, 26)
    p.c = MOON
    p.v(16, 1, 24)
    p.sweep([(17, 24), (16, 29), (12, 35)], 4, 2)
    p.v(28, 1, 35)
    p.h(16, 31, 1)
    p.h(16, 31, 11)
    p.h(16, 31, 21)
    p.h(23, 30, 33)
    p.c = CHALK


def tian(p: Pen) -> None:                                 # sky, day
    p.h(3, 28, 4, 4)
    p.h(0, 31, 15, 4)
    p.v(14, 4, 17)
    p.sweep([(15, 17), (13, 23), (8, 30), (1, 35)], 5, 2)
    p.sweep([(17, 18), (20, 25), (25, 31), (31, 35)], 3, 4)


def huan(p: Pen) -> None:                                 # still
    p.sweep([(3, 2), (6, 6)], 3, 4)
    p.h(0, 7, 11)
    p.v(5, 11, 25, 3)
    p.sweep([(5, 26), (1, 33)], 3, 3)
    p.sweep([(6, 27), (10, 32), (14, 34)], 3, 3)
    p.h(13, 32, 33, 3)
    p.h(10, 31, 0, 2)
    p.h(10, 31, 6, 2)
    p.v(10, 0, 7, 2)
    p.v(30, 0, 7, 2)
    p.v(16, 0, 7, 2)
    p.v(23, 0, 7, 2)
    p.h(9, 32, 10, 2)
    p.h(13, 28, 14, 2)
    p.h(13, 28, 20, 2)
    p.v(13, 14, 21, 3)
    p.v(26, 14, 21, 3)
    p.sweep([(19, 22), (15, 26), (10, 28)], 3, 2)
    p.v(15, 25, 30, 2)
    p.sweep([(16, 30), (20, 28)], 2, 2)
    p.sweep([(28, 22), (24, 25)], 3, 2)
    p.sweep([(20, 22), (24, 27), (31, 30)], 2, 3)


def yao(p: Pen) -> None:                                  # must
    p.h(1, 30, 1)
    p.h(3, 28, 7, 2)
    p.h(3, 28, 14, 2)
    p.v(3, 7, 15, 3)
    p.v(26, 7, 15, 3)
    p.v(11, 2, 14, 2)
    p.v(19, 2, 14, 2)
    p.h(0, 31, 21)
    p.sweep([(13, 17), (10, 22), (6, 28)], 3, 3)
    p.sweep([(6, 28), (14, 31), (26, 36)], 3, 4)
    p.sweep([(25, 22), (22, 28), (14, 34), (2, 37)], 3, 2)


def dian(p: Pen) -> None:                                 # check, point, a dot
    p.h(1, 16, 1, 2)
    p.v(1, 1, 12, 2)
    p.v(15, 1, 12, 2)
    p.h(1, 16, 11, 2)
    p.v(8, 1, 24, 2)
    p.sweep([(4, 4), (5, 8)], 2, 2)
    p.sweep([(13, 4), (12, 8)], 2, 2)
    p.h(1, 16, 16, 2)
    p.h(0, 17, 22, 3)
    p.sweep([(2, 28), (1, 33)], 3, 3)
    p.sweep([(6, 28), (7, 32)], 2, 3)
    p.sweep([(11, 28), (12, 32)], 2, 3)
    p.sweep([(15, 28), (17, 33)], 3, 3)
    p.v(23, 1, 17, 3)
    p.h(23, 31, 8)
    p.h(20, 31, 17)
    p.h(20, 31, 31)
    p.v(20, 17, 33, 3)
    p.v(29, 17, 33, 3)


def name(p: Pen) -> None:                                 # a name
    p.sweep([(13, 1), (9, 8), (3, 14)], 4, 3)
    p.h(11, 27, 5)
    p.sweep([(26, 7), (22, 15), (14, 23), (2, 29)], 4, 2)
    p.sweep([(12, 12), (16, 15)], 2, 3)
    p.v(12, 22, 36)
    p.v(27, 22, 36)
    p.h(12, 30, 22)
    p.h(12, 30, 34)


GLYPHS = (ming, tian, huan, yao, dian, name)


# The small set is drawn again rather than scaled: two-pixel strokes, one where a character is crowded.
def ming_s(p: Pen) -> None:
    p.c = SUN
    p.v(0, 4, 19, 2)
    p.v(5, 4, 19, 2)
    p.h(0, 6, 4, 2)
    p.h(0, 6, 11, 2)
    p.h(0, 6, 18, 2)
    p.c = MOON
    p.v(9, 1, 16, 2)
    p.sweep([(10, 17), (9, 20), (7, 24)], 2, 1)
    p.v(15, 1, 24, 2)
    p.h(9, 16, 1, 2)
    p.h(9, 16, 8, 2)
    p.h(9, 16, 14, 2)
    p.h(12, 16, 23, 2)
    p.c = CHALK


def tian_s(p: Pen) -> None:
    p.h(1, 15, 2, 2)
    p.h(0, 16, 9, 2)
    p.v(7, 2, 11, 3)
    p.sweep([(8, 11), (7, 16), (4, 21), (1, 24)], 3, 2)
    p.sweep([(9, 12), (11, 18), (16, 24)], 2, 2)


def huan_s(p: Pen) -> None:
    p.sweep([(2, 1), (4, 4)], 2, 2)
    p.h(0, 4, 8, 2)
    p.v(3, 8, 18, 2)
    p.sweep([(4, 19), (1, 24)], 2, 2)
    p.sweep([(4, 19), (8, 23)], 2, 2)
    p.h(7, 16, 23, 2)
    for x in (6, 9, 13, 16):
        p.v(x, 0, 4, 1)
    p.h(6, 16, 0, 1)
    p.h(6, 16, 4, 1)
    p.h(5, 17, 7, 1)
    p.h(8, 14, 9, 1)
    p.h(8, 14, 13, 1)
    p.v(8, 9, 13, 1)
    p.v(14, 9, 13, 1)
    p.sweep([(11, 14), (7, 18)], 1, 1)
    p.v(8, 17, 20, 1)
    p.sweep([(9, 21), (11, 19)], 1, 1)
    p.sweep([(15, 15), (13, 17)], 1, 1)
    p.sweep([(11, 14), (13, 17), (16, 20)], 1, 2)


def yao_s(p: Pen) -> None:
    p.h(0, 16, 1, 2)
    p.h(2, 14, 5, 1)
    p.h(2, 14, 10, 1)
    p.v(2, 5, 10, 2)
    p.v(13, 5, 10, 2)
    p.v(6, 2, 10, 1)
    p.v(10, 2, 10, 1)
    p.h(0, 16, 14, 2)
    p.sweep([(7, 11), (4, 18)], 2, 2)
    p.sweep([(4, 18), (9, 21), (14, 24)], 2, 2)
    p.sweep([(13, 15), (11, 20), (7, 23), (1, 25)], 2, 1)


def dian_s(p: Pen) -> None:
    p.h(0, 8, 1, 1)
    p.h(0, 8, 8, 1)
    p.v(0, 1, 8, 1)
    p.v(8, 1, 8, 1)
    p.v(4, 1, 15, 1)
    p.v(2, 3, 5, 1)
    p.v(6, 3, 5, 1)
    p.h(0, 8, 11, 1)
    p.h(0, 8, 15, 2)
    p.sweep([(1, 19), (0, 23)], 1, 1)
    p.v(3, 19, 22, 1)
    p.v(6, 19, 22, 1)
    p.sweep([(8, 19), (9, 23)], 1, 1)
    p.v(12, 1, 12, 2)
    p.h(13, 16, 5, 2)
    p.h(11, 16, 12, 2)
    p.h(11, 16, 23, 2)
    p.v(11, 12, 24, 2)
    p.v(15, 12, 24, 2)


def name_s(p: Pen) -> None:
    p.sweep([(7, 1), (5, 5), (2, 10)], 2, 2)
    p.h(6, 14, 4, 2)
    p.sweep([(14, 6), (12, 11), (7, 16), (1, 20)], 2, 1)
    p.sweep([(6, 8), (8, 10)], 1, 2)
    p.v(6, 15, 25, 2)
    p.v(14, 15, 25, 2)
    p.h(6, 15, 15, 2)
    p.h(6, 15, 24, 2)


SMALL = (ming_s, tian_s, huan_s, yao_s, dian_s, name_s)


def chalked(letters: Img, tag: str, soft: bool = True) -> Img:
    """Round the stroke ends and rub the surface a little."""
    r = rng(tag)
    im = letters.copy()
    m = np.pad(letters.a[:, :, 3] > 0, 1)
    up, dn, lf, rt = m[:-2, 1:-1], m[2:, 1:-1], m[1:-1, :-2], m[1:-1, 2:]
    core = m[1:-1, 1:-1]
    corner = core & ((~up & ~lf & rt & dn) | (~up & ~rt & lf & dn) | (~dn & ~lf & rt & up) | (~dn & ~rt & lf & up))
    corner &= soft
    im.a[corner] = 0
    inner = core & ~corner
    lower = inner & ~dn
    for y, x in zip(*np.nonzero(inner)):
        c = tuple(int(v) for v in im.a[y, x, :3])
        if lower[y, x]:
            im.put(x, y, shade(c, -0.20))
    for y in range(im.h):                                 # the stick skips along the grain of the board
        x = int(r.integers(0, 23))
        while x < im.w:
            n = int(r.integers(2, 5))
            for i in range(x, min(im.w, x + n)):
                if inner[y, i]:
                    im.put(i, y, shade(tuple(int(v) for v in letters.a[y, i, :3]), -0.13))
            x += n + int(r.integers(9, 30))
    return im


def red_tick(im: Img, pts, w: int) -> None:
    for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
        n = max(abs(xb - xa), abs(yb - ya)) * 2
        for s in range(n + 1):
            t = s / n
            im.rect(round(xa + (xb - xa) * t) - w // 2, round(ya + (yb - ya) * t) - w // 2, w, w, RED[2])
    m = im.a[:, :, 3] > 0
    for y, x in zip(*np.nonzero(m)):
        if y == 0 or not m[y - 1, x]:
            im.put(x, y, RED[3])


def grown(m: np.ndarray, rounds: int) -> np.ndarray:
    for k in range(rounds):
        p = np.pad(m, 1)
        m = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
        if k % 2:
            m = m | p[:-2, :-2] | p[:-2, 2:] | p[2:, :-2] | p[2:, 2:]
    return m


def plaque(shape: Img, rim: int) -> Img:
    """One piece of blackboard behind the letters: grow, close the gaps between strokes, trim back."""
    pad = 12
    m = np.pad(shape.a[:, :, 3] > 0, pad)
    m = ~grown(~grown(m, rim + 6), 6)
    m = m[pad:-pad, pad:-pad]
    out = Img(shape.w, shape.h)
    out.a[m] = (*BOARD, 255)
    p = np.pad(m, 1)
    edge = m & ~(p[:-2, 1:-1] & p[1:-1, :-2])
    out.a[edge] = (*shade(TILE[1], -0.12), 255)            # light catches the upper left rim
    return out


def assemble(letters: Img, tick: Img, rim: int, drop: int) -> Img:
    whole = letters.copy()
    whole.blit(tick, 0, 0)
    base = plaque(whole, rim)
    under = base.copy()
    under.a[under.a[:, :, 3] > 0, :3] = INK
    im = Img(letters.w, letters.h)
    im.blit(under, 0, drop)
    im.blit(base, 0, 0)
    im.outline(.30)
    im.blit(letters, 0, 0)
    red = tick.copy()
    red.outline(.30)
    im.blit(red, 0, 0)
    return im


def trimmed(im: Img, margin: int = 1) -> Img:
    ys, xs = np.nonzero(im.a[:, :, 3])
    x, y = int(xs.min()) - margin, int(ys.min()) - margin
    return im.crop(x, y, int(xs.max()) + margin + 1 - x, int(ys.max()) + margin + 1 - y)


def logo() -> Img:
    letters, tick = Img(240, 72), Img(240, 72)
    for i, g in enumerate(GLYPHS):
        g(Pen(letters, 6 + i * 34, 10 + (0, -2, 1, -1, 1, -1)[i]))
    red_tick(tick, [(203, 46), (209, 54), (223, 29)], 4)
    return trimmed(assemble(chalked(letters, "logo"), tick, 3, 2))


def logo_small() -> Img:
    letters, tick = Img(134, 44), Img(134, 44)
    for i, g in enumerate(SMALL):
        g(Pen(letters, 6 + i * 18, 8 + (0, -1, 1, 0, 1, -1)[i], 1.0))
    red_tick(tick, [(111, 26), (114, 30), (121, 17)], 3)
    return trimmed(assemble(chalked(letters, "logo_small", False), tick, 2, 1))


# --------------------------------------------------------------------------
# Icon: somebody looks over the roll book
# --------------------------------------------------------------------------
SICK, INKR = ramp("sick"), ramp("ink")
ICON_KEY = {
    "N": SKY[0], "n": SKY[1],
    "H": INKR[1], "h": INKR[3], "k": INKR[0],
    "s": lerp_c(SICK[1], SKY[1], 0.25), "u": lerp_c(SICK[0], SKY[0], 0.35),
    "g": lerp_c(SICK[2], TILE[4], 0.5), "E": TILE[5], "W": shade(TILE[5], 0.6),
    "F": SICK[3], "f": SICK[2], "d": SICK[1],
    "P": PLASTER[4], "q": PLASTER[2], "w": shade(PLASTER[4], 0.5), "l": lerp_c(PLASTER[4], SKY[4], 0.55),
    "m": lerp_c(PLASTER[4], RED[3], 0.5), "R": RED[2], "r": RED[3],
}
ICON32 = [
    "...NNNNNNNNNNNNNNNNNNNNNNNNNN...",
    ".NNNNNNNNNNnnnnnnnnnnNNNNNNNNNN.",
    ".NNNNNNNnnnHHHHHHHHHHnnnNNNNNNN.",
    "NNNNNNnnHHHHhhhHHHHHHHHHnnNNNNNN",
    "NNNNNnnHHHhhhHHHHHHHHHHHHnnNNNNN",
    "NNNNnnHHHhhHHHHHHHHHHHHHHHnnNNNN",
    "NNNNnnHHHHHHHHkHHHHkHHHHHHnnNNNN",
    "NNNNnHHHHHkHHkssHHkssHHkHHHnNNNN",
    "NNNNnHHkssskkssssksssskssHHnNNNN",
    "NNNNnHHkssssssssssssssssuHHnNNNN",
    "NNNNnHHsggEEggssssggEEgguHHnNNNN",
    "NNNNnHHsgWEEEgssssgWEEEguHHnNNNN",
    "NNNNnHHsgEEEEgssssgEEEEguHHnNNNN",
    "NNFFkFFkFFgggsssssssggFFkFFkFFNN",
    "kkFFkFFkFFkkkkkkkkkkkkFFkFFkFFkk",
    "kwFFdFFdFFdwwwwwwwwwwwFFdFFdFFdk",
    "kwffdffdffdPPPPPPPPPPPffdffdffdk",
    "kwPmPPPPPPPPPPPPPPPPPPPPPrRRPPqk",
    "kwPmPPPPPPPPPPPPPPPPPPPPrRRRPPqk",
    "kwlmlllllllllllllllllllrRRRlllqk",
    "kwPmPPPPPPPPPPPPPPPPPPrRRRPPPPqk",
    "kwPmPPPPPPPPPPPPPPPPPrRRRPPPPPqk",
    "kwPmPPPrrPPPPPPPPPPPrRRRPPPPPPqk",
    "kwlmllrRRRlllllllllrRRRlllllllqk",
    "kwPmPPPRRRRPPPPPPPrRRRPPPPPPPPqk",
    "kwPmPPPPRRRRPPPPPrRRRPPPPPPPPPqk",
    "kwPmPPPPPRRRRPPPrRRRPPPPPPPPPPqk",
    "kwlmllllllRRRRlrRRRlllllllllllqk",
    "kwPmPPPPPPPRRRRRRRPPPPPPPPPPPPqk",
    ".kPmPPPPPPPPRRRRRPPPPPPPPPPPPqk.",
    ".kqqqqqqqqqqqRRRqqqqqqqqqqqqqqk.",
    "...kkkkkkkkkkkkkkkkkkkkkkkkkk...",
]
ICON24 = [
    "..NNNNNNNNNNNNNNNNNNNN..",
    ".NNNNNNNnnnnnnnnNNNNNNN.",
    "NNNNNNnnHHHHHHHHnnNNNNNN",
    "NNNNNnHHHhhHHHHHHHnNNNNN",
    "NNNNnHHHhhHHHHHHHHHnNNNN",
    "NNNNnHHHHHHHkHHkHHHnNNNN",
    "NNNNnHkssHkssHkssHHnNNNN",
    "NNNNnHssssssssssssHnNNNN",
    "NNNNnHsgEEgssgEEguHnNNNN",
    "NNNNnHsgWEgssgWEguHnNNNN",
    "NNFFkFFkgssssssgkFFkFFNN",
    "kkFFkFFkkkkkkkkkkFFkFFkk",
    "kwffdffdwwwwwwwwdffdffqk",
    "kwPmPPPPPPPPPPPPPPPrRRqk",
    "kwlmllllllllllllllrRRlqk",
    "kwPmPPPPPPPPPPPPPrRRPPqk",
    "kwPmPrrPPPPPPPPPrRRPPPqk",
    "kwlmlRRRlllllllrRRllllqk",
    "kwPmPPRRRPPPPPrRRPPPPPqk",
    "kwPmPPPRRRPPPrRRPPPPPPqk",
    "kwlmllllRRRlrRRlllllllqk",
    ".kPmPPPPPRRRRRPPPPPPPqk.",
    ".kqqqqqqqqRRRqqqqqqqqqk.",
    "..kkkkkkkkkkkkkkkkkkkk..",
]
ICON16 = [
    ".NNNNNNNNNNNNNN.",
    "NNNnHHHHHHHHnNNN",
    "NNnHHhHHHHHHHnNN",
    "NNHHsHHssHHsHHNN",
    "NNHssssssssssHNN",
    "NNHsEEssssEEsHNN",
    "NNHsEEssssEEsHNN",
    "kFFkFFkkkkFFkFFk",
    "kwwwwwwwwwwwRRwk",
    "kPPPPPPPPPPRRPqk",
    "kPPPPPPPPPRRPPqk",
    "kPRRPPPPPRRPPPqk",
    "kPPRRPPPRRPPPPqk",
    "kPPPRRPRRPPPPPqk",
    "kqqqqRRRqqqqqqqk",
    ".kkkkkkkkkkkkkk.",
]


def icon_art(rows) -> Img:
    assert {len(r) for r in rows} == {len(rows)}
    im = Img(len(rows), len(rows))
    im.ascii(rows, ICON_KEY)
    return im


def icon_sizes() -> dict[int, Img]:
    """Every size is a whole multiple of a drawing made for it."""
    out = {}
    for size, rows in ((16, ICON16), (32, ICON32), (48, ICON24), (64, ICON32), (128, ICON32), (256, ICON32)):
        im, k = icon_art(rows), size // len(rows)
        big = Img(size, size)
        big.a = im.a.repeat(k, 0).repeat(k, 1)
        out[size] = big
    return out
