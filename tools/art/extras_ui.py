"""Interface pieces: small icons as hand-written rows, stationery and boards as integer geometry.

Drawn at world pixel scale, so the interface shows them at 2x or 3x like everything else.
"""
from __future__ import annotations

import math

from extras_bits import art
from px import INK, Img, lerp_c, ramp, rng, shade, text

PLASTER, TILE, AWN = ramp("plaster"), ramp("tile"), ramp("awning")
TRACK, LEAF, SKY, WOOD = ramp("track"), ramp("leaf"), ramp("sky"), ramp("wood")
STEEL, RED, ORG, INKR = ramp("steel"), ramp("red"), ramp("orange"), ramp("ink")
SKIN = ramp("skin")
PAPER = PLASTER[4]

KEY = {
    "W": PLASTER[4], "w": PLASTER[2], "v": PLASTER[1], "Y": AWN[3], "y": AWN[2], "u": AWN[1], "V": AWN[4],
    "O": ORG[2], "o": ORG[1], "P": ORG[3], "R": RED[3], "r": RED[2], "q": RED[1], "G": TILE[3], "g": TILE[2], "h": TILE[1],
    "S": STEEL[4], "T": STEEL[5], "s": STEEL[3], "d": STEEL[2], "D": STEEL[1], "e": STEEL[0], "K": INKR[1], "k": INKR[2], "j": INKR[3],
    "n": WOOD[5], "l": WOOD[4], "m": WOOD[2], "M": WOOD[1],
    "B": SKY[4], "b": SKY[3], "c": SKY[2], "C": SKY[5], "F": SKIN[3], "f": SKIN[2], "E": SKIN[4], "x": SKIN[0],
}

ICONS: dict[str, list[str]] = {
    "ui_snd_step": [
        "........WW..",
        ".......WWWW.",
        ".......WWWw.",
        ".WW....WWWw.",
        "WWWW...wWw..",
        "WWWw....ww..",
        "WWWw...WW...",
        "wWw....WWw..",
        ".ww....ww...",
        "WW..........",
        "WWw.........",
        ".ww.........",
    ],
    "ui_snd_door": [
        "nnnnnnnn..Y.",
        "nllllllm...Y",
        "nlMMMmlm.Y.Y",
        "nlMmmmlm..YY",
        "nlMmmmlm..YY",
        "nllllllm..YY",
        "nllllVlm..YY",
        "nlMMMmlm..YY",
        "nlMmmmlm..YY",
        "nlMmmmlm.Y.Y",
        "nllllllm...Y",
        "mmmmmmmm..Y.",
    ],
    "ui_snd_bang": [
        ".....R......",
        ".R...RR...R.",
        "..RR.RYR.RR.",
        "..RYRRYRRYR.",
        "...RYYWYYR..",
        "RRRYYWWWYRR.",
        ".RYYWWWWYYRR",
        "..RYYWWYYR..",
        "..RYRYYRYRR.",
        ".RRR.RYR.RR.",
        ".R...RR...R.",
        "......R.....",
    ],
    "ui_snd_can": [
        "Y...........",
        ".Y..sSTS....",
        "...sSTTSS...",
        "Y..dsSSSs...",
        "...RddddsS..",
        "....RRRRRS..",
        "....RVRRRR..",
        "....rRVRRR..",
        ".....rRRRRS.",
        ".....ddrrSS.",
        "......dssS..",
        "........d...",
    ],
    "ui_snd_song": [
        "....YYYYYYYY",
        "....YYYYYYYY",
        "....Y......Y",
        "....Y......Y",
        "....Y......Y",
        "....Y......Y",
        "....y......y",
        ".VYYy...VYYy",
        "VYYYy..VYYYy",
        "YYYYu..YYYYu",
        ".uuu....uuu.",
    ],
    "ui_snd_voice": [
        "..WWWWWWWW..",
        ".WWWWWWWWWW.",
        "WWWWWWWWWWWw",
        "WWkkWkkWkkWw",
        "WWkkWkkWkkWw",
        "WWWWWWWWWWWw",
        ".WWWWWWWWWw.",
        "..WWWWwwww..",
        "..WWw.......",
        "..Ww........",
        "..w.........",
    ],
    "ui_snd_cart": [
        "..........RR",
        "..........sR",
        "..........s.",
        "..........s.",
        "CCCCCCCC..s.",
        "BBBBBBBB..s.",
        "BBBBBBBB..s.",
        "bbbbbbbbbbs.",
        "dddddddddds.",
        ".kk.....kk..",
        "ksSk...ksSk.",
        ".kk.....kk..",
    ],
    "ui_snd_horn": [
        ".........Ss.",
        ".......STsS.",
        ".....SSTTsS.",
        "DDdSSTTTTsS.",
        "DDdSTTTTTsSY",
        "DDdSTTTSSsS.",
        "DDdSSSSSssSY",
        "..edddsssss.",
        "..e...dddsd.",
        "..e......dd.",
        ".eee........",
    ],
    "ui_ear": [
        "...EEEE..",
        "..EFFFFF.",
        ".EFxxxxFf",
        ".FFxFFFxFf",
        ".FF.FxFxFf",
        "....FFxxFf",
        "...FFxFFf.",
        "..FFFFxFf.",
        "..FFxFFf..",
        "..FFFFf...",
        "..fFFf....",
        "...ff.....",
    ],
    "ui_eye": [
        "....WWWW....",
        "..WWWWWWWW..",
        ".WWWbbbbWWW.",
        "WWWbBKKKbWWw",
        "WWWbKKKKbWWw",
        "WWWbKKKKbWWw",
        ".WWwbbbbwWw.",
        "..wwwwwwww..",
        "....wwww....",
    ],
    "ui_arrow": [
        "....V......",
        "....VV.....",
        "....VYV....",
        "VVVVVYYV...",
        "VYYYYYYYV..",
        "YYYYYYYYYV.",
        "yYYYYYYYy..",
        "yyyyyYYy...",
        "....yYy....",
        "....yy.....",
        "....y......",
    ],
    "ui_radio": [
        "..s.......",
        "..s.......",
        "..s.......",
        "..s...dd..",
        ".dddddddd.",
        ".dDDDDDDe.",
        ".dDGGGGDe.",
        ".dDGggGDe.",
        ".dDDDDDDe.",
        ".dDRDDVDe.",
        ".dDDDDDDe.",
        ".dDkkkkDe.",
        ".dDDDDDDe.",
        ".dDkkkkDe.",
        ".eeeeeeee.",
    ],
    "ui_bandage": [
        "........EEF.",
        ".......EFFFF",
        "......EFxFFF",
        ".....WWFFFxF",
        "....WWWWFFFf",
        "...WWrWWWFf.",
        "..EWWWrWWW..",
        ".EFFWWWWw...",
        "EFxFFWWw....",
        "FFFFxFf.....",
        "FFxFFf......",
        ".FFff.......",
    ],
    "ui_tick": [
        "............r",
        "..........rRr",
        ".........rRr.",
        "........rRr..",
        ".......rrr...",
        "rr....rRr....",
        "rRr..rrr.....",
        ".rRrrRr......",
        "..rrrr.......",
        "..rrr........",
        "...r.........",
    ],
    "ui_cross": [
        "rr........rr",
        "rRr.....rRr.",
        ".rRr...rRr..",
        "..rRrrrRr...",
        "...rrRrr....",
        "....rRr.....",
        "...rRrRr....",
        "..rRr.rRr...",
        ".rRr...rRr..",
        "rRr.....rRr.",
        "rr.......rrr",
    ],
}


def icons() -> dict[str, Img]:
    out = {}
    for name, rows in ICONS.items():
        out[name] = art(rows, KEY, outline=name not in ("ui_tick", "ui_cross"))
    return out


# --------------------------------------------------------------------------
# Keys, mouse, battery
# --------------------------------------------------------------------------
def key_cap() -> Img:
    """9-slice, 5 px corners: a light cap with its front edge showing.

    Fifteen rows, eleven of them face, so one line of 12 px lettering sits on the face alone.
    """
    im = Img(15, 15)
    o = lerp_c(INK, INKR[1], 0.5)
    face, hi = PLASTER[4], shade(PLASTER[4], 0.45)
    im.rect(0, 1, 15, 13, o)
    im.hl(1, 0, 13, o)
    im.hl(1, 14, 13, o)
    im.rect(1, 1, 13, 11, face)
    im.hl(1, 1, 13, hi)
    im.vl(1, 1, 11, hi)
    im.vl(13, 2, 10, PLASTER[3])
    im.put(1, 1, PLASTER[3])
    im.put(13, 1, PLASTER[3])
    im.hl(1, 12, 13, PLASTER[2])
    im.hl(1, 13, 13, PLASTER[1])
    return im


def mouse(mode: str) -> Img:
    """mode l, r or w: the part to use is orange."""
    im, w = Img(20 if mode == "w" else 13, 16), 11
    insets = [3, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 3]
    for j, inset in enumerate(insets):
        for i in range(inset, w - inset):
            c = PLASTER[4]
            if j == 0:
                c = shade(PLASTER[4], 0.45)
            elif i == w - inset - 1 or j == 13:
                c = PLASTER[2]
            if j < 6 and (i < 5 and mode == "l" or i > 5 and mode == "r"):
                c = ORG[3] if i == inset or j == 0 else ORG[1] if i == w - inset - 1 else ORG[2]
            if j == 6 or (i == 5 and j < 6):
                c = PLASTER[1]
            im.put(1 + i, 1 + j, c)
    im.rect(5, 2, 3, 5, INKR[1])
    im.vl(6, 2, 5, ORG[2] if mode == "w" else STEEL[2])
    im.put(6, 2, ORG[4] if mode == "w" else STEEL[4])
    if mode == "w":
        im.rect(4, 1, 5, 7, INKR[1])
        im.rect(5, 2, 3, 5, ORG[2])
        im.hl(5, 2, 3, ORG[4])
        im.hl(5, 4, 3, ORG[1])
        im.hl(5, 6, 3, ORG[1])
        for j in range(3):                                # turn it either way
            im.hl(16 - j, 2 + j, 1 + 2 * j, ORG[3])
            im.hl(16 - j, 13 - j, 1 + 2 * j, ORG[2])
    im.outline()
    return im


def battery(level: int) -> Img:
    """Four cells; the case itself turns red when nothing is left."""
    im = Img(20, 12)
    c4, c3, c2, c1 = (RED[4], RED[3], RED[2], RED[1]) if level == 0 else (STEEL[4], STEEL[3], STEEL[2], STEEL[1])
    im.rect(1, 1, 16, 10, c2)
    im.hl(1, 1, 16, c4)
    im.vl(1, 1, 10, c3)
    im.hl(1, 10, 16, c1)
    im.rect(17, 4, 2, 4, c3)
    im.hl(17, 4, 2, c4)
    im.rect(2, 2, 14, 8, INKR[1])
    lit = ORG[2] if level == 1 else TILE[3]
    for k in range(4):
        x = 3 + k * 3
        c = lit if k < level else lerp_c(TILE[0], INKR[1], 0.45)
        im.rect(x, 3, 2, 6, c)
        if k < level:
            im.hl(x, 3, 2, shade(c, 0.45))
            im.hl(x, 8, 2, shade(c, -0.25))
    im.outline()
    return im


# --------------------------------------------------------------------------
# Stationery
# --------------------------------------------------------------------------
LINE_BLUE = lerp_c(PAPER, SKY[4], 0.55)
LINE_RED = lerp_c(PAPER, RED[3], 0.55)


def paper() -> Img:
    """9-slice, 10 px corners.  Tile the middle, do not stretch it: one ruled line every 12 px."""
    im = Img(44, 44, PAPER)
    for y in (18, 30):
        im.hl(0, y, 44, LINE_BLUE)
    im.vl(7, 0, 44, LINE_RED)
    im.hl(0, 0, 44, shade(PAPER, 0.5))
    im.vl(0, 0, 44, shade(PAPER, 0.5))
    im.vl(43, 0, 44, PLASTER[2])
    im.hl(0, 43, 44, PLASTER[1])
    im.hl(0, 42, 44, PLASTER[3])
    # soft corners, one dog-ear
    for x, y in ((0, 0), (0, 43), (43, 43), (1, 43), (0, 42)):
        im.a[y, x] = 0
    for j in range(8):
        for i in range(8 - j):
            im.a[j, 43 - i + 0] = 0
    for j in range(8):
        im.hl(36, j, j + 1, PLASTER[2] if j else PLASTER[2])
        im.put(36 + j, j, PLASTER[1])
    im.hl(36, 8, 8, PLASTER[1])
    for x, y in ((3, 3), (3, 39)):                         # punched holes
        im.rect(x - 1, y, 3, 2, PLASTER[1])
        im.hl(x - 1, y, 3, PLASTER[0])
    return im


def tape(k: int) -> Img:
    base, stripe = [(lerp_c(AWN[4], PLASTER[3], 0.5), None), (TILE[4], TILE[5]), (RED[4], PLASTER[4])][k]
    w = [28, 24, 26][k]
    im = Img(w, 11)
    left = [2, 1, 2, 1, 3, 2, 1, 2, 1][: 9]
    right = [1, 2, 1, 3, 2, 1, 2, 1, 2]
    for j in range(9):
        a, b = left[j], w - 1 - right[j]
        im.hl(a, 1 + j, b - a, base)
        if stripe:
            for i in range(a, b):
                if (i + j) % 6 < 2:
                    im.put(i, 1 + j, stripe)
        im.put(a, 1 + j, shade(base, 0.4))
        im.put(b - 1, 1 + j, shade(base, -0.16))
    for i in range(w):
        for y, f in ((1, 0.35), (9, -0.2)):
            if im.a[y, i, 3]:
                im.put(i, y, shade(base, f))
    return im


MAGNET = [
    "..aaaaa..",
    ".aWWaaaa.",
    "aWWaaaaab",
    "aWaaaaaab",
    "aaaaaaaab",
    "aaaaaaabb",
    "aaaaaaabb",
    ".aaaabbb.",
    "..bbbbb..",
]


def magnet(k: int) -> Img:
    c = [RED[2], SKY[3], AWN[2]][k]
    return art(MAGNET, {"a": c, "b": shade(c, -0.38), "W": shade(c, 0.62)})


def pen_circle() -> Img:
    """A name ringed in red pen: one stroke that overshoots its own start."""
    im, n = Img(48, 26), 220
    pts = []
    for i in range(n):
        t = i / (n - 1)
        a = -2.2 + t * (math.tau + 0.75)
        r = 1.0 + 0.09 * (0.5 - t) * 2                     # spirals inward, so the ends cross
        pts.append((23.5 + math.cos(a) * 20.2 * r, 12.6 + math.sin(a) * 9.3 * r + math.sin(a * 2 + 0.4) * 0.5))
    for i, (x, y) in enumerate(pts):
        t = i / (n - 1)
        im.put(round(x), round(y), RED[2])
        if 0.10 < t < 0.93:
            im.put(round(x), round(y) + 1, RED[2])
    for x, y in ((22, 23), (23, 23), (24, 23), (25, 23), (26, 23), (27, 23)):
        if im.a[y, x, 3]:
            im.put(x, y, RED[3])
    return im


# --------------------------------------------------------------------------
# Roll book
# --------------------------------------------------------------------------
BOOK_L, BOOK_R, BOOK_LINES = (28, 38, 110, 132), (176, 26, 110, 144), 12     # room for writing x, y, w, h; line pitch


def rounded(im: Img, x: int, y: int, w: int, h: int, c, cut=(3, 1, 1)) -> None:
    for j in range(h):
        k = min(j, h - 1 - j)
        i = cut[k] if k < len(cut) else 0
        im.hl(x + i, y + j, w - 2 * i, c)


def page(im: Img, x: int, y: int, w: int, h: int, left: bool) -> None:
    im.rect(x, y, w, h, PAPER)
    g = [0.20, 0.15, 0.11, 0.11, 0.075, 0.075, 0.075, 0.04, 0.04, 0.04, 0.04]     # falls into the gutter
    for k, f in enumerate(g):
        im.vl(x + w - 1 - k if left else x + k, y, h, shade(PAPER, -f))
    top = 26 if left else 14
    for yy in range(y + top, y + h - 4, BOOK_LINES):
        for i in range(x + 2, x + w - 2):
            im.put(i, yy, lerp_c(tuple(im.a[yy, i, :3]), SKY[4], 0.42))
    mx = x + 16
    for yy in range(y, y + h):
        im.put(mx, yy, lerp_c(tuple(im.a[yy, mx, :3]), RED[3], 0.42))
    im.hl(x, y, w, shade(PAPER, 0.5))


def book() -> Img:
    """Open roll book.  Pages are empty; ruled every 12 px."""
    W, H = 302, 182
    im = Img(W, H)
    cov, cov_l, cov_d = TRACK[1], TRACK[2], TRACK[0]
    rounded(im, 2, 6, 298, 173, cov)
    im.hl(5, 6, 292, cov_l)
    im.vl(2, 9, 167, cov_l)
    im.hl(5, 178, 292, cov_d)
    im.vl(299, 9, 167, cov_d)
    r = rng("book")
    for _ in range(150):                                  # cloth weave, only where the cover shows
        x, y = int(r.integers(3, 299)), int(r.integers(7, 178))
        im.put(x, y, lerp_c(cov, cov_d, 0.45))
    # cardboard shows at worn corners and along the edge
    for x0, y0, sx, sy in ((2, 6, 1, 1), (299, 6, -1, 1), (2, 178, 1, -1), (299, 178, -1, -1)):
        for j in range(7):
            for i in range(7 - j - (j == 0)):
                x, y = x0 + sx * i, y0 + sy * j
                if im.a[y, x, 3]:
                    im.put(x, y, WOOD[4] if i + j < 5 else WOOD[3])
    for x, n in ((60, 9), (71, 3), (204, 6), (240, 12)):
        im.hl(x, 178, n, WOOD[3])
    # page blocks: edges first, then the open leaf
    for k in range(4, 0, -1):
        c = PLASTER[2] if k % 2 else PLASTER[3]
        im.rect(8 - (k + 1) // 2, 12 + k, 137, 161, c)
        im.rect(157 + (k + 1) // 2, 12 + k, 137, 161, c)
        im.hl(8 - (k + 1) // 2, 172 + k, 137, PLASTER[1] if k % 2 else PLASTER[2])
        im.hl(157 + (k + 1) // 2, 172 + k, 137, PLASTER[1] if k % 2 else PLASTER[2])
    im.rect(145, 8, 12, 169, INKR[1])
    im.rect(148, 8, 6, 169, cov_d)
    page(im, 8, 12, 137, 161, True)
    page(im, 157, 12, 137, 161, False)
    # soft page corners; the last leaf curls
    for x, y in ((8, 12), (8, 172), (293, 12), (9, 12), (8, 13), (292, 12), (293, 13)):
        im.put(x, y, PLASTER[2])
    for j in range(11):
        im.hl(283 + j, 172 - j, 11 - j, PLASTER[2] if j < 9 else PLASTER[1])
    for j in range(11):
        im.put(283 + j, 172 - j, PLASTER[1])
        im.hl(283 + 0, 172 - j, j, shade(PAPER, 0.35))
        im.put(282, 172 - j, PLASTER[2]) if j < 10 else None
    im.hl(283, 161, 11, PLASTER[1])
    # wire binding
    for y in range(17, 170, 9):
        for x in (139, 160):
            im.rect(x, y, 3, 3, PLASTER[0])
            im.hl(x, y, 3, INKR[3])
        im.rect(141, y - 1, 20, 3, INKR[0])
        im.hl(141, y - 1, 20, STEEL[5])
        im.hl(141, y, 20, STEEL[3])
        im.hl(141, y + 1, 20, STEEL[1])
        im.hl(146, y - 2, 10, STEEL[4])
        im.put(140, y, STEEL[4])
        im.put(161, y, STEEL[2])
    # name label glued to the first page
    im.rect(30, 16, 62, 20, PLASTER[2])
    im.rect(29, 15, 62, 20, shade(PAPER, 0.55))
    im.frame(29, 15, 62, 20, RED[2])
    im.frame(31, 17, 58, 16, RED[4])
    text(im, "點名簿", 42, 19, INKR[2])
    # a cup stood here once
    for yy in range(130, 162):
        for xx in range(246, 278):
            d, t = math.hypot(xx - 262, yy - 146), math.atan2(yy - 146, xx - 262)
            if 10.2 <= d < 12.4 and not -0.7 < t < 0.35 and not (d > 11.4 and 1.6 < t < 2.4):
                im.put(xx, yy, lerp_c(tuple(im.a[yy, xx, :3]), WOOD[4], 0.34 if d < 11.4 else 0.22))
    im.outline()
    return im


# --------------------------------------------------------------------------
# Boards
# --------------------------------------------------------------------------
BOARD_GREEN = shade(TILE[1], -0.35)


def frame_wood(im: Img, x: int, y: int, w: int, h: int, t: int) -> None:
    im.rect(x, y, w, h, WOOD[2])
    im.hl(x, y, w, WOOD[4])
    im.vl(x, y, h, WOOD[3])
    im.hl(x, y + h - 1, w, WOOD[0])
    im.vl(x + w - 1, y, h, WOOD[1])
    im.frame(x + t - 1, y + t - 1, w - 2 * t + 2, h - 2 * t + 2, WOOD[0])
    im.hl(x + t, y + h - t, w - 2 * t, WOOD[3])
    r = rng(f"grain{w}")
    for _ in range(w // 5):                               # grain follows each rail
        gx, n = int(r.integers(x + 3, x + w - 16)), int(r.integers(5, 14))
        gy = int(r.integers(1, t - 2))
        im.hl(gx, y + gy if r.random() < 0.5 else y + h - 1 - gy, n, WOOD[1])
    for cx, cy in ((x + t // 2, y + t // 2), (x + w - 1 - t // 2, y + t // 2), (x + t // 2, y + h - 1 - t // 2), (x + w - 1 - t // 2, y + h - 1 - t // 2)):
        im.put(cx, cy, STEEL[4])
        im.put(cx + 1, cy + 1, WOOD[0])


def wipe(im: Img, x: int, y: int, w: int, h: int, tag: str, base, slope: float = 0.0) -> None:
    """One pass of a dusty eraser: a slab of slightly lighter board with streaked ends."""
    r = rng(tag)
    a, b = shade(base, 0.055), shade(base, 0.10)
    for j in range(h):
        s, e = int(r.integers(0, 14)), int(r.integers(0, 22))
        streak = r.random() < 0.35
        for i in range(s, w - e):
            px_, py_ = x + i, y + j + round(i * slope)
            if 0 <= py_ < im.h and 0 <= px_ < im.w and tuple(im.a[py_, px_, :3]) in (base, a):
                im.put(px_, py_, b if streak or tuple(im.a[py_, px_, :3]) == a else a)


def duty_board() -> Img:
    """The board beside the stage, close up.  Empty below the heading."""
    im = Img(222, 134)
    x, y, w, h, t = 1, 1, 220, 130, 7
    base = BOARD_GREEN
    frame_wood(im, x, y, w, h, t)
    im.rect(x + t, y + t, w - 2 * t, h - 2 * t, base)
    wipe(im, 20, 40, 120, 16, "duty1", base, 0.02)
    wipe(im, 84, 78, 112, 18, "duty2", base, -0.03)
    im.hl(x + t, y + t, w - 2 * t, shade(base, -0.45))
    im.vl(x + t, y + t, h - 2 * t, shade(base, -0.3))
    chalk = lerp_c(PAPER, base, 0.08)
    text(im, "值班表", 14, 10, chalk, 12, 2)
    for i in range(14, 208):
        if (i * 7) % 23 not in (3, 4, 11):
            im.put(i, 25, lerp_c(chalk, base, 0.35))
    # ledge with chalk
    im.rect(10, 126, 202, 3, WOOD[3])
    im.hl(10, 126, 202, WOOD[5])
    im.rect(166, 124, 9, 2, PAPER)
    im.hl(166, 125, 9, PLASTER[2])
    im.rect(180, 124, 6, 2, RED[4])
    im.hl(180, 125, 6, RED[3])
    im.outline()
    return im


def blackboard() -> Img:
    """Home classroom blackboard: wiped badly, date column on the right, tray below."""
    im = Img(302, 174)
    base = lerp_c(TILE[0], TILE[1], 0.32)
    frame_wood(im, 1, 1, 300, 160, 7)
    im.rect(8, 8, 286, 146, base)
    for k, (x, y, w, h, sl) in enumerate(((14, 18, 128, 20, 0.05), (60, 48, 150, 22, -0.04), (18, 84, 120, 24, 0.06), (116, 104, 134, 20, -0.05), (30, 124, 90, 14, 0.0), (180, 16, 60, 18, 0.05))):
        wipe(im, x, y, w, h, f"bb{k}", base, sl)
    im.hl(8, 8, 286, shade(base, -0.45))
    im.vl(8, 8, 146, shade(base, -0.3))
    # ghosts of an old lesson
    r = rng("ghost")
    ghost = shade(base, 0.17)
    for x, y, n in ((26, 28, 40), (26, 36, 28), (150, 60, 46), (150, 68, 30), (150, 76, 38), (44, 96, 34)):
        for i in range(n):
            if r.random() < 0.55:
                im.put(x + i, y + (i // 3) % 2, ghost)
    # date column
    chalk = lerp_c(PAPER, base, 0.22)
    for y in range(12, 151):
        if (y * 5) % 17 not in (2, 3):
            im.put(252, y, chalk)
    for k, ch in enumerate("值日生"):
        text(im, ch, 267, 14 + k * 14, chalk)
    # tray, chalk, eraser, dust
    im.rect(1, 161, 300, 8, WOOD[3])
    im.hl(1, 161, 300, WOOD[5])
    im.hl(1, 162, 300, WOOD[4])
    im.hl(1, 167, 300, WOOD[2])
    im.hl(1, 168, 300, WOOD[1])
    for x, n, c in ((36, 13, PAPER), (54, 8, PAPER), (68, 11, RED[4]), (84, 6, AWN[3]), (226, 9, PAPER)):
        im.rect(x, 158, n, 3, c)
        im.hl(x, 158, n, shade(c, 0.4))
        im.hl(x, 160, n, shade(c, -0.22))
        im.hl(x, 161, n, WOOD[2])
    im.rect(258, 152, 24, 4, WOOD[4])
    im.hl(258, 152, 24, WOOD[5])
    im.rect(258, 156, 24, 5, SKY[2])
    im.hl(258, 156, 24, SKY[3])
    im.hl(258, 160, 24, SKY[1])
    for x in range(262, 282, 5):
        im.vl(x, 157, 3, SKY[1])
    for _ in range(60):
        im.put(int(r.integers(20, 250)), 162 + int(r.integers(0, 2)), WOOD[5])
    im.outline()
    return im


# --------------------------------------------------------------------------
# Breakfast, or what there is instead
# --------------------------------------------------------------------------
STEAM = [
    "..a..",
    "...a.",
    "...aa",
    "...aa",
    "..aa.",
    ".aa..",
    ".aa..",
    ".aa..",
    "..aa.",
    "...a.",
    "...a.",
    "..a..",
]


def bag() -> Img:
    """The same paper bag that stands on the desk.  Right third is left free for a note."""
    im = Img(64, 64)
    K = [WOOD[5], lerp_c(WOOD[4], WOOD[5], 0.35), WOOD[4], WOOD[3], WOOD[2]]
    x0, y0, w, h = 3, 24, 38, 38
    # fried dough sticks and half a sandwich
    for x, y, n in ((8, 17, 14), (15, 13, 18)):
        im.rect(x + 1, y, 4, n, AWN[1])
        im.rect(x, y + 1, 6, n - 1, AWN[1])
        im.vl(x, y + 1, n, AWN[2])
        im.vl(x + 1, y + 1, n, AWN[3])
        im.vl(x + 3, y + 1, n, WOOD[2])
        im.vl(x + 5, y + 2, n, AWN[0])
        for k in range(y + 3, y + n, 5):
            im.put(x + 1, k, AWN[1])
            im.put(x + 4, k + 2, AWN[2])
        im.hl(x + 1, y, 3, AWN[3])
    for j in range(12):
        a, n = 32 - j * 3 // 4, j * 3 // 4 + 5
        im.hl(a, 15 + j, n, PAPER)
        im.put(a, 15 + j, WOOD[3])
        im.put(a + 1, 15 + j, WOOD[5])
        im.put(37, 15 + j, WOOD[4])
        if j > 4:
            for k, c in ((4, LEAF[4]), (5, AWN[3]), (6, RED[4])):
                im.put(a + k, 15 + j, c)
    # bag
    for j in range(h):
        y = y0 + j
        lx = x0 + (1 if j > 30 else 0)
        im.hl(lx, y, w - (1 if j > 30 else 0), K[2])
        im.hl(lx, y, 2, K[0])
        im.put(lx + 2, y, K[1])
        im.hl(x0 + 31, y, 7, K[3])
        im.put(x0 + 30, y, K[1])
        im.put(x0 + 37, y, K[4])
    for i in range(w):                                    # pinked edge
        d = (0, 1, 2, 1)[i % 4]
        for j in range(d):
            im.a[y0 + j, x0 + i] = 0
        im.put(x0 + i, y0 + d, K[0] if i < 31 else K[2])
    for (ax, ay, bx, by) in ((x0 + 34, y0 + 4, x0 + 34, y0 + 30), (x0 + 34, y0 + 30, x0 + 31, y0 + 36)):
        im.line(ax, ay, bx, by, K[4])
    for (ax, ay, bx, by) in ((6, 31, 12, 28), (24, 29, 31, 33), (5, 53, 9, 57), (28, 52, 32, 47), (14, 59, 26, 59)):   # creases
        im.line(ax, ay, bx, by, K[3])
        im.line(ax, ay + 1, bx, by + 1, K[1])
    for cx, cy, r in ((29, 37, 2.2), (27, 40, 1.3)):       # a little grease
        for yy in range(im.h):
            for xx in range(im.w):
                if (xx + 0.5 - cx) ** 2 + (yy + 0.5 - cy) ** 2 < r * r:
                    im.put(xx, yy, lerp_c(K[2], K[3], 0.6))
    im.hl(x0 + 1, y0 + h - 1, w - 2, K[4])
    # breakfast shop stamp
    im.disc(17.5, 45.5, 9.5, 9.5, RED[2])
    im.disc(17.5, 45.5, 8.2, 8.2, RED[3])
    im.disc(17.5, 45.5, 7.6, 7.6, RED[2])
    text(im, "早", 12, 39, PLASTER[4])
    im.outline()
    im.ascii(STEAM, {"a": PLASTER[4]}, 7, 3)
    im.ascii([r[::-1] for r in STEAM[1:]], {"a": PLASTER[4]}, 21, 1)
    im.ascii(STEAM[2:], {"a": PLASTER[4]}, 33, 3)
    return im


def ration() -> Img:
    """Cold tin and dry biscuits: enough, and nobody stood in a queue for it."""
    im = Img(60, 42)
    S = STEEL
    # biscuit packet, foil torn open
    x, y, w, h = 27, 14, 30, 24
    im.rect(x, y, w, h, S[3])
    im.vl(x, y, h, S[5])
    im.vl(x + 1, y, h, S[4])
    im.rect(x + w - 3, y, 3, h, S[2])
    im.rect(x + 2, y + 5, w - 5, 14, PLASTER[4])
    im.hl(x + 2, y + 5, w - 5, RED[2])
    im.hl(x + 2, y + 18, w - 5, RED[2])
    text(im, "口糧", x + 3, y + 6, INKR[2])
    for i in range(w):                                    # crimped ends
        im.vl(x + i, y + h - 3, 3, S[2] if i % 3 == 2 else S[4])
        d = (0, 0, 1, 2, 2, 1, 1, 3, 4, 3, 2, 3)[i % 12] if i < 22 else 0
        for j in range(d):
            im.a[y + j, x + i] = 0
        im.put(x + i, y + d, S[5])
    for bx, by in ((32, 8), (39, 6)):                      # biscuits
        im.rect(bx, by, 9, 9 if bx == 32 else 10, WOOD[5])
        im.hl(bx, by, 9, shade(WOOD[5], 0.4))
        im.vl(bx + 8, by, 9, WOOD[4])
        for q in (2, 4, 6):
            im.put(bx + q, by + 2, WOOD[3])
            im.put(bx + q, by + 5, WOOD[3])
    # tin, lid folded back
    im.disc(13.0, 11.0, 9.5, 5.2, S[2])
    im.disc(12.6, 10.5, 9.0, 4.6, S[4])
    im.disc(12.6, 10.8, 6.6, 3.0, S[3])
    im.hl(8, 9, 5, S[5])
    im.rect(4, 19, 20, 17, SKY[2])
    im.disc(14.0, 36.0, 10.0, 4.0, S[1])
    im.rect(4, 32, 20, 4, S[3])
    im.hl(6, 36, 16, S[2])
    im.disc(14.0, 19.0, 10.0, 4.2, S[4])
    im.disc(14.0, 19.2, 8.4, 3.2, S[1])
    im.disc(14.0, 19.8, 7.6, 2.4, ORG[1])
    im.hl(9, 19, 6, ORG[3])
    im.hl(12, 20, 5, ORG[2])
    im.rect(4, 23, 20, 9, SKY[2])
    im.rect(4, 26, 20, 4, AWN[3])
    im.hl(4, 30, 20, AWN[1])
    im.vl(5, 22, 13, S[5])
    im.vl(6, 23, 12, SKY[3])
    im.vl(22, 23, 12, SKY[1])
    im.vl(23, 21, 14, S[1])
    im.put(5, 27, AWN[4])
    im.outline()
    return im


def phone(f: int) -> Img:
    """Left buzzing on the desk.  Two frames, a nudge apart."""
    im = Img(52, 58)
    ox = 7 + f * 2
    im.rect(ox, 4, 34, 50, INKR[2])
    for x, y in ((0, 0), (33, 0), (0, 49), (33, 49)):
        im.a[4 + y, ox + x] = 0
    im.vl(ox, 5, 48, INKR[4])
    im.hl(ox + 1, 4, 32, INKR[4])
    im.vl(ox + 33, 5, 48, INKR[1])
    im.hl(ox + 1, 53, 32, INKR[1])
    sx, sy, sw, sh = ox + 1, 8, 32, 38
    im.rect(sx, sy, sw, sh, SKY[2])
    im.rect(sx, sy, sw, 12, SKY[1])
    im.hl(sx, sy + 12, sw, SKY[3])
    im.rect(ox + 13, 6, 8, 1, INKR[0])
    im.rect(ox + 14, 49, 6, 2, INKR[3])
    text(im, "06:40", sx, sy, PLASTER[4])
    # one message, not read
    im.rect(sx + 2, sy + 16, 28, 13, PLASTER[4])
    for x, y in ((0, 0), (27, 0), (0, 12), (27, 12)):
        im.put(sx + 2 + x, sy + 16 + y, SKY[2])
    im.disc(sx + 7.5, sy + 22.5, 3.4, 3.4, ORG[2])
    im.hl(sx + 13, sy + 19, 9, INKR[3])
    im.hl(sx + 13, sy + 22, 10, PLASTER[1])
    im.hl(sx + 13, sy + 25, 6, PLASTER[1])
    im.rect(sx + 26, sy + 13, 5, 7, RED[2])
    im.rect(sx + 25, sy + 14, 7, 5, RED[2])
    im.vl(sx + 28, sy + 14, 5, PLASTER[4])
    im.put(sx + 27, sy + 15, PLASTER[4])
    im.hl(sx + 8, sy + 33, 16, SKY[4])
    # cracked from the lower left corner
    c1, c2 = SKY[5], shade(SKY[1], -0.4)
    hub = (sx + 5, sy + 31)
    for pts in ([hub, (sx + 9, sy + 24), (sx + 17, sy + 13)], [hub, (sx + 14, sy + 29), (sx + 30, sy + 24)],
                [hub, (sx + 1, sy + 18)], [hub, (sx + 9, sy + 37)], [hub, (sx, sy + 34)], [(sx + 9, sy + 24), (sx + 14, sy + 29)]):
        for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
            im.line(xa + 1, ya, xb + 1, yb, c2)
        for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
            im.line(xa, ya, xb, yb, c1)
    im.rect(hub[0] - 1, hub[1] - 1, 3, 2, PLASTER[4])
    im.outline()
    for side in ((0,) if f else (1,)):
        x = 3 if side == 0 else 45
        for y, n in ((16, 7), (34, 7)):
            im.vl(x, y, n, AWN[3])
            im.put(x + (1 if side == 0 else -1), y - 1, AWN[3])
            im.put(x + (1 if side == 0 else -1), y + n, AWN[3])
        x2 = 1 if side == 0 else 48
        im.vl(x2, 18, 3, AWN[2])
        im.vl(x2, 36, 3, AWN[2])
    return im


def framed(im: Img) -> Img:
    """One clear pixel all round, so filtering or packing can never clip an outline."""
    out = Img(im.w + 2, im.h + 2)
    out.blit(im, 1, 1)
    return out


def pieces() -> dict[str, tuple[Img, bool]]:
    """name -> (sprite, fills its record)"""
    out = {k: (v, False) for k, v in icons().items()}
    out["ui_key"] = (key_cap(), True)
    out["ui_paper"] = (paper(), True)
    for name, m in (("ui_mouse_l", "l"), ("ui_mouse_r", "r"), ("ui_wheel", "w")):
        out[name] = (framed(mouse(m)), False)
    for i in range(5):
        out[f"ui_battery{i}"] = (framed(battery(i)), False)
    for i in range(3):
        out[f"ui_tape{i}"] = (tape(i), False)
        out[f"ui_magnet{i}"] = (magnet(i), False)
    for name, f in (("ui_circle", pen_circle), ("ui_book", book), ("ui_bag", bag), ("ui_ration", ration)):
        out[name] = (f(), False)
    out["ui_board"] = (framed(duty_board()), False)
    out["ui_blackboard"] = (framed(blackboard()), False)
    for i in range(2):
        out[f"ui_phone{i}"] = (phone(i), False)
    return out
