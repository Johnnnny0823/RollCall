"""The parts the portraits of 0.5 are put together from: heads, hair cut out of polygons, eyes, brows, mouths, hands.

Light comes from the upper left as everywhere. Hair is a mask with a sheen on it, so nineteen people can have nineteen
haircuts and still look painted by the same hand; what makes a face somebody is placed by hand in portraits_cast.py.
"""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw

from portraits_kit import PLASTER, RED, SIZE, SKY, art, mirror, new, spans
from px import Img, lerp_c, shade

FINE = 8


# --------------------------------------------------------------------------
# Masks
# --------------------------------------------------------------------------
def area(*shapes) -> np.ndarray:
    """Shapes in pixel coordinates: ("e", x0, y0, x1, y1) an ellipse, ("p", x, y, x, y, ...) a polygon."""
    im = Image.new("L", (SIZE * FINE, SIZE * FINE), 0)
    d = ImageDraw.Draw(im)
    for s in shapes:
        v = [round(c * FINE) for c in s[1:]]
        if s[0] == "e":
            d.ellipse((v[0], v[1], v[2] - 1, v[3] - 1), fill=255)
        else:
            d.polygon(list(zip(v[::2], v[1::2])), fill=255)
    a = np.asarray(im, dtype=np.float64).reshape(SIZE, FINE, SIZE, FINE).mean(axis=(1, 3))
    return a >= 127.5


def flip(*shapes) -> list:
    """The same shapes on the other side."""
    out = []
    for s in shapes:
        if s[0] == "e":
            out.append(("e", 48 - s[3], s[2], 48 - s[1], s[4]))
        else:
            out.append(("p", *[48 - c if i % 2 == 0 else c for i, c in enumerate(s[1:])]))
    return out


def paint(im: Img, mask: np.ndarray, c) -> None:
    for y, x in zip(*np.nonzero(mask)):
        im.put(int(x), int(y), c)


def off(m: np.ndarray, dx: int, dy: int) -> np.ndarray:
    """The mask moved by (dx, dy)."""
    out = np.zeros_like(m)
    h, w = m.shape
    out[max(0, dy):min(h, h + dy), max(0, dx):min(w, w + dx)] = m[max(0, -dy):min(h, h - dy), max(0, -dx):min(w, w - dx)]
    return out


# --------------------------------------------------------------------------
# Head
# --------------------------------------------------------------------------
# half the width of the face from row 13 down
JAWS = {
    "soft": [11] * 12 + [11, 10, 10, 9, 8, 7, 6, 4],
    "narrow": [10] * 11 + [10, 10, 9, 9, 8, 7, 6, 5, 4, 3],
    "long": [10] * 13 + [10, 10, 9, 9, 8, 7, 6, 5, 3],
    "round": [12] * 13 + [12, 11, 11, 10, 9, 8, 6],
    "square": [11] * 15 + [11, 10, 10, 9, 8, 6],
    "wide": [12] * 14 + [12, 12, 11, 10, 9, 7],
}


def skull(k: dict, jaw: str = "soft", ears: int = 2, ear_y: int = 20) -> tuple[Img, np.ndarray]:
    """Bald: face, chin in shadow on the right, ears (0 none, 1 only the left one, 2 both)."""
    im, half = new(), JAWS[jaw]
    m = np.zeros((SIZE, SIZE), bool)
    for i, h in enumerate(half):
        m[13 + i, 24 - h:24 + h] = True
    e = half[8]
    for n in range(ears):
        rows = ["..SS", ".SSS", "SSts", "Ssts", "SSss", ".SSs", "..ss"]
        art(im, rows if n == 0 else [r.replace("S", "u") for r in mirror(rows)], k, 24 - e - 3 if n == 0 else 24 + e - 1, ear_y)
    paint(im, m, k["S"])
    paint(im, m & ~off(m, -2, -1), k["u"])
    paint(im, m & ~off(m, -1, -1), k["s"])
    top = 13 + len(half) - 7
    for i in range(5):                                    # light along the left cheek
        im.put(24 - half[top - 13 - 3 + i] + 1 + i // 3, top - 5 + i, k["T"])
    return im, m


def throat(im: Img, k: dict, a: int = 19, b: int = 28, top: int = 29) -> None:
    for y in range(top, 40):
        im.hl(a, y, b - a + 1, k["u"])
        x = a + max(0, y - top - 4) * 2
        if x <= b:
            im.hl(x, y, b - x + 1, k["s"])


# --------------------------------------------------------------------------
# Hair
# --------------------------------------------------------------------------
def hair(im: Img, k: dict, mask: np.ndarray, skin: np.ndarray | None = None, strands=(), glow=(24, 17, 15, 14), gloss: float = 1.0) -> None:
    """strands: polylines in the dark line colour. glow: ellipse (middle, radii) along which the sheen runs; gloss 0: none.
    Skin below a lock lies in its shadow."""
    cx, cy, rx, ry = glow
    right = mask & ~off(mask, -2, 0)
    low = mask & ~off(mask, 0, -2)
    for y, x in zip(*np.nonzero(mask)):
        x, y = int(x), int(y)
        c = "H"
        u, v = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
        r, deg = math.hypot(u, v), math.degrees(math.atan2(v, u)) % 360
        if (right[y, x] and x > cx) or (low[y, x] and x > cx - 8) or (u > 0.62 and v > -0.45):
            c = "h"
        if gloss and 186 < deg < 292:
            t = abs(r - 0.70)
            if t < 0.055 * gloss and 200 < deg < 268:
                c = "L"
            elif t < 0.12 * gloss:
                c = "N"
            if t < 0.03 * gloss and 214 < deg < 232:
                c = "M"
        im.put(x, y, k[c])
    for line in strands:
        for (xa, ya), (xb, yb) in zip(line, line[1:]):
            n = max(abs(xb - xa), abs(yb - ya), 1)
            for i in range(n + 1):
                x, y = round(xa + (xb - xa) * i / n), round(ya + (yb - ya) * i / n)
                if mask[y, x]:
                    im.put(x, y, k["k"])
    if skin is not None:
        bare = skin & ~mask
        paint(im, bare & (off(mask, 0, 1) | off(mask, 1, 0)), k["u"])
        paint(im, mask & (off(bare, 0, -1)) & ~off(mask, 0, -1), k["h"])


CURL = ["HHNLNHHhHHHH", "HNLHHhHHHNNH", "HNHHhkHHNLHh", "hHHhkHHHNHhk", "HhkHHHhHHhkH", "HHHHNNHhhkHH", "HHhNLNHHHHHH", "hHkHNHHhHNNH", "HHHhHHhkNLHh", "NHHkhhkHNHhk"]


def curls(im: Img, k: dict, mask: np.ndarray, skin=None, tight: bool = False) -> None:
    """Curly hair: a small pattern of rings, darker to the right and below."""
    for y, x in zip(*np.nonzero(mask)):
        x, y = int(x), int(y)
        c = CURL[y % 10][(x + (y // 10) * 5) % 12]
        far = (x - 24) + (y - 14) * 0.9
        if tight:
            c = {"L": "N", "N": "H"}.get(c, c) if far > -8 else c
        if far > 13:
            c = {"L": "N", "N": "H", "H": "h", "h": "k"}.get(c, c)
        im.put(x, y, k[c])
    if skin is not None:
        paint(im, (skin & ~mask) & (off(mask, 0, 1) | off(mask, 1, 0)), k["u"])


# --------------------------------------------------------------------------
# What a face does. Left eyes; the right one is the mirror image unless it says otherwise
# --------------------------------------------------------------------------
EYES = {
    "open": ["..KKKK.", ".KKKKKK", "KWKWKKW", ".WKKKIW", ".wKIIw.", "..uuu.."],
    "soft": ["..KKKKK", ".KKKKKK", "KWKKIKW", ".wKIIw.", "..uuu.."],
    "wide": [".KKKKK.", "KWWWWWK", "KWKKKWW", ".WKKKWW", ".wWIWw.", "..uuu.."],
    "calm": ["KKKKKKK", ".WKWKKW", ".wKKIw.", "..uuu.."],
    "narrow": ["ttttttt", "KKKKKKK", ".WKKIKK", "..wIw..", ".ssss.."],
    "sharp": ["KK.....", "KKKKKK.", ".WWKKKK", ".wWKIK.", "...uu.."],
    "tired": ["tttttt.", "KKKKKKK", ".WKKIW.", "zzwiwz.", ".zzzzz."],
    "lash": ["K.KKKK.", ".KKKKKK", "KWKWKKW", ".WKKKIW", ".wKIIw.", "..uuu.."],
    "blank": ["K.KKKK.", ".KKKKKK", "KWWKKKW", ".WWKKKW", ".wwKKw.", "..sss.."],
    "smile": ["..KKK..", ".KKKKK.", "KKu.uKK", "K.....K"],
    "gentle": [".......", "K.....K", "KKKKKKK", ".KKKKK."],
    "aside": ["..KKKK.", ".KKKKKK", "KWWWKWK", ".WWWKKK", ".wwwKIK", "..uuu.."],
}
ASIDE_R = [".KKKK..", "KKKKKK.", "WWWKWKK", "WWWKKK.", ".wwKIK.", "..uuu.."]
BROWS = {
    "soft": [".HHHHH", "HHh..h"], "flat": ["HHHHHh", "h....."], "worry": ["....HH", "..HHHh", "HHh..."], "frown": ["HH....", "hHHHH.", "...hHH"],
    "up": ["..HHHH", ".HHh..", "Hh...."], "thick": ["HHHHHHh", "HHHHHHH"], "low": [".......", "HHHHHHH", ".hhHHHH"], "knit": ["HHH....", "HHHHHH.", "..hHHHH"],
    "heavy": ["...HHHH", ".HHHHHh", "HHHh..."], "thin": [".hhhh.", "h....."], "none": ["."],
}
MOUTHS = {
    "calm": ["m......m", ".mmmmmm.", "..uuuu.."], "line": ["mmmmmm", ".uuuu."], "small": ["mmmm", ".uu."], "firm": ["nmmmmmmn", "..uuuu.."],
    "grit": [".nnnnnn.", "nWvWvWvn", ".nnnnnn."], "wave": ["..nn....", "nn..nn.n", "..uu..n."], "o": [".nn.", "nRRn", "nRRn", ".nn."],
    "down": ["..nnnn..", ".n....n.", "...uu..."], "talk": [".nnnn.", "nWWWWn", ".nRRn.", "..nn.."],
    "grin": ["nnnnnnnn", "nWWWWWWn", ".nRRRRn.", "..nnnn.."], "big": ["nnnnnnnnnn", "nWWWWWWWWn", "nWRRRRRRWn", ".nRRPPRRn.", "..nnnnnn.."],
    "smirk": ["......nn", "nnnnnn..", ".uuuu..."], "smile": ["n......n", ".nWWWWn.", "..nnnn.."], "curve": ["n......n", ".n....n.", "..nnnn..", "...uu..."],
    "cat": ["n..nn..n", ".nn..nn.", "..uuuu.."], "none": ["."],
}
NOSES = {"small": ["u.", "us"], "wide": [".uu.", "sTSs"], "long": [".u", ".u", ".s", "us"], "round": [".Tu.", "uSSs", ".ss."], "none": ["."]}


def features(im: Img, k: dict, eyes: str = "open", brows: str = "soft", mouth: str = "calm", nose: str = "small", *, dx: int = 0, ey: int = 20, by: int = 16,
             my: int = 28, blush: int = 0, one: str = "", gap: int = 0) -> None:
    """dx: the whole face looks aside by so many columns. blush: rows of it. one: another brow on the right. gap: eyes further apart."""
    k = {**k, "R": RED[2], "P": RED[4]}
    e = EYES[eyes]
    art(im, e, k, 14 - gap + dx, ey + (6 - len(e)) // 2)
    r = ASIDE_R if eyes == "aside" else mirror(e)
    art(im, r, k, 27 + gap + dx, ey + (6 - len(e)) // 2)
    b, c = BROWS[brows], mirror(BROWS[one or brows])
    art(im, b, k, 14 - gap + dx + (len(b[0]) < 7), by)
    art(im, c, k, 34 + gap + dx - len(c[0]) - (len(c[0]) < 7), by)
    n, m = NOSES[nose], MOUTHS[mouth]
    art(im, n, k, 24 - len(n[0]) // 2 + dx, ey + 6 - (len(n) > 2))
    art(im, m, k, 24 - len(m[0]) // 2 + dx, my)
    if blush:
        for rows, x0 in ((["bbbb", ".bbb"], 13), (["bbbb", "bbb."], 31)):
            for j, r in enumerate(rows[:blush]):
                for i, ch in enumerate(r):                # on the cheek, not beside it
                    if ch == "b" and im.get(x0 + dx + i, ey + 6 + j)[:3] in (k["S"][:3], k["u"][:3]):
                        im.put(x0 + dx + i, ey + 6 + j, k["b"])


# --------------------------------------------------------------------------
# Shoulders and hands
# --------------------------------------------------------------------------
BUILD = {"slim": [(16, 31), (12, 35), (9, 38), (7, 40), (6, 41), (5, 42), (5, 42), (4, 43), (4, 43)],
         "plain": [(14, 33), (10, 37), (7, 40), (5, 42), (4, 43), (3, 44), (3, 44), (2, 45), (2, 45)],
         "broad": [(12, 35), (7, 40), (4, 43), (3, 44), (2, 45), (2, 45), (1, 46), (1, 46), (1, 46)]}


def trunk(im: Img, c, build: str = "plain", top: int = 37) -> np.ndarray:
    """Shoulders in three tones of c."""
    m = np.zeros((SIZE, SIZE), bool)
    for i, (a, b) in enumerate(BUILD[build]):
        if top + i < SIZE - 1:
            m[top + i, a:b + 1] = True
    m[46] = m[45]
    paint(im, m, c)
    paint(im, m & ~off(m, -4, 0) & (np.arange(SIZE)[None, :] > 30), shade(c, -0.26))
    paint(im, m & ~off(m, 0, 1) & (np.arange(SIZE)[None, :] < 20), shade(c, 0.26))
    paint(im, m & ~off(m, 1, 0) & (np.arange(SIZE)[None, :] < 20), shade(c, 0.26))
    return m


FIST = [".SSSSS.", "TSSSSSu", "TSuuuus", "SSSSSSu", "SSuuuus", "uSSSSuu", ".uuuuu."]
PALM = ["....S..S...", "....S..S..S", ".S..S..S..S", ".S..Su.Su.S", ".Su.Su.Su.S", ".TSuSSuSSuS", ".TSSSSSSSSu", "S.TSSSSSSSu", "SSuSSSSuSSu", ".TSSSSuSSSu", "..uSSSSSSu.", "...SSSSSu.."]
THUMB = ["..SS...", "..SS...", ".TSSSS.", "TSSSSSu", "SSSuuuu", "SSSSSSu", "SSSuuuu", ".uSSSu.", ".uSSSu."]
VEE = ["SS...SS.", "TSu.TSu.", ".TSuTSu.", ".TSuSSu.", "..SSSSS.", ".TSSSSSu", "TSSSuuuu", "SSuSSSSu", ".SSSuuuu", ".uSSSSu.", "..SSSSu."]
POINT = ["..SS...", "..SS...", "..Su...", "..SS...", ".TSSSS.", "TSSSuSu", "SSuSSSu", "SSSSuSu", "uSuSSSu", ".uSSSu."]


def hand(k: dict, rows, x: int, y: int, sleeve=None, rest: int = 0) -> Img:
    """A hand with `rest` rows of forearm or sleeve below it."""
    im = new()
    if rest:
        w = len(rows[0])
        c = sleeve or k["S"]
        for i in range(rest):
            q = y + len(rows) + i
            if q < 47:
                im.hl(x + 1 - (i > 3), q, w - 2 + (i > 2), c)
                im.hl(x + w - 3 + (i > 2), q, 2, shade(c, -0.26) if sleeve else k["u"])
                im.put(x + 1 - (i > 3), q, shade(c, 0.22) if sleeve else k["T"])
    art(im, rows, k, x, y)
    return im


def cloth(c) -> tuple:
    return c, shade(c, -0.28), shade(c, 0.24)


PAPER, PAPER_D = PLASTER[4], lerp_c(PLASTER[2], SKY[4], 0.35)
__all__ = ["area", "flip", "paint", "off", "skull", "throat", "hair", "curls", "features", "trunk", "hand", "cloth", "spans"]
