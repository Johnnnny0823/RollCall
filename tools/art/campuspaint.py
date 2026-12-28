"""Paints the whole campus (212x176 tiles, 3392x2816 px, one texel per world pixel) and writes what the game reads:

  ground.png               floors, walls, windows, stairs and everything flat
  sun_day.png sun_dawn.png direct sunlight at 16:30 and at 06:40
  wet.png                  where rain collects
  map.json                 campusdef.export(), so that picture and collision come from one source

The old quad is painted by mappaint.py and pasted in; around it the plan of campusdef.py is coloured by campusfloors.py
(materials) and campuswalls.py (faces, windows, stairs, things on walls), furnished by campusdress.py.

  python tools/art/campuspaint.py                 about a minute; with RC_OUT=folder it writes there instead (fair_out.py)
  python tools/art/campuspaint.py --mock OUT.png X Y W H [SCALE]     crop in tiles, with the furniture standing in it
"""
from __future__ import annotations

import json
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fair_out  # noqa: E402  before anything that asks px.py where to write
import campusdef as C  # noqa: E402
import campusfloors as F  # noqa: E402
import campuswalls as WL  # noqa: E402
import eastpaint as EP  # noqa: E402
import mappaint as MP  # noqa: E402
from campusfloors import N1, N2, N3, PH, PW, Pad, noise  # noqa: E402
from px import ART, DATA, INK, Img, lerp_c, ramp, rgb, rng, shade, text, text_width, write_json  # noqa: E402

try:
    import campusdress as D  # noqa: E402
except ImportError:
    D = None

if D:                                       # every room of the dormitory in its own colours
    WL.INSIDE.update(D.dormdress.walls(WL.style))
    WL.INSIDE.update(D.eastdress.walls(WL.style))
    WL.OUTSIDE.update(D.eastdress.fronts(WL.style))
    WL.WINS.update({k: getattr(WL, v) for k, v in D.eastdress.WINDOW.items()})
    WL.PLATE.update({k: v for k, v in D.eastdress.PLATE.items()})

T, W, H, GROUND = C.T, C.W, C.H, C.GROUND
OW, OH = C.M.W, C.M.H                       # the old quad, tiles
CODE, FLOOR, ROOF = WL.CODE, WL.FLOOR, WL.ROOF
GAP = (18, 46, 6, 4)                        # the only tiles of the old block that may change: the south gate
DARK = rgb("#15121c")
OUT_EAST = ((50, 56), (122, 126))           # rows where a road runs on past the eastern edge
EDGE = 509                                  # and the first column of what lies beyond


def up(m: np.ndarray) -> np.ndarray:
    return np.repeat(np.repeat(m, T, 0), T, 1)


# --------------------------------------------------------------------------
# Which material lies where
# --------------------------------------------------------------------------
MAT = {
    "a": F.asphalt, "s": F.city, "r": F.tartan, "h": F.tartan, "q": F.water, "g": F.lawn, "i": F.bricks, "x": None,
    "c": lambda p: F.slabs(p, "#a39b95", "#bcb2a6", 24, 12),
    "square": lambda p: F.slabs(p, "#b5a791", "#cfc2a8", 32, 16, "#8c8072"),
    "forecourt": lambda p: F.bricks(p, ("#8c7f86", "#9a8d90", "#a89b9a", "#93868c"), "#6f6670"),
    "infield": lambda p: F.lawn(p, 48, "x"), "meadow": lambda p: F.lawn(p, 0), "z": F.water, "w": F.planks, "m": F.earth, "Y": F.earth, "W": F.planks, "green": lambda p: F.lawn(p, 24, "x"), "yard": lambda p: F.lawn(p, 40, "y"),
    "trees": F.trees, "d": lambda p: F.terrazzo(p, "#8f8478", "#9d9183"),
    # 教學大樓: warm terrazzo, honey tiles in the classrooms
    "teach.t": lambda p: F.terrazzo(p, "#b3a28a", "#c4b397"), "teach.k": lambda p: F.tiles(p, "#c6b28e", "#b9a482"),
    "t101": lambda p: F.tiles(p, "#c4b08c", "#b8a380"), "t103": lambda p: F.tiles(p, "#b9b392", "#aca583"),
    "t201": lambda p: F.tiles(p, "#b3b5a4", "#a5a897"), "t203": lambda p: F.tiles(p, "#c2ab92", "#b39b83"),
    "t302": lambda p: F.concrete(p, "#a59d92", "#b8afa0", 64), "t202": lambda p: F.carpet(p, "#5e6b82", "#7f94ae"),
    "t_office": lambda p: F.carpet(p, "#77705f", "#94886c"), "t301": lambda p: F.planks(p, "#9a6a48"),
    "t1wc": lambda p: F.tiles(p, "#c3dbd3", "#aecbc4", 8, "#8fb0a8", "random"),
    "terrace": lambda p: F.concrete(p, "#8f898c", "#a29a9a", 64),
    # 學生活動中心
    "canteen": lambda p: F.inlay(p, "#d8c9a6", "#e2d6b8", "#b5603f"), "kitchen": lambda p: F.tiles(p, "#c9cfc6", "#bcc4bd", 8, "#98a39f", "random"),
    "club": lambda p: F.carpet(p, "#6d7a56", "#94a06a"),
    # 商學院
    "biz.t": lambda p: F.marble(p), "b101": lambda p: F.carpet(p, "#6a3b45", "#8c5156", 32, "loom"),
    "b_lounge": lambda p: F.carpet(p, "#3f6a6a", "#6b9488"), "b201": lambda p: F.carpet(p, "#47506e", "#6f7a9c"),
    "b202": lambda p: F.carpet(p, "#4d5f52", "#74876c", 32, "loom"),
    # 電學大樓
    "ee.t": lambda p: F.terrazzo(p, "#98a1a3", "#abb3b2"), "e101": lambda p: F.vinyl(p, "#afbdb6"), "e201": lambda p: F.vinyl(p, "#a3b1ba"),
    "e202": lambda p: F.tiles(p, "#b9c0c4", "#aab2b8", 24, "#7c868e", "random"), "e102": lambda p: F.concrete(p, "#87807f", "#99918b", 48),
    # 總圖書館
    "lib.t": lambda p: F.inlay(p, "#cdbfa6", "#d8ccb4", "#6e4a40"), "lib_stacks": lambda p: F.carpet(p, "#74474a", "#9a6a5c", 32, "loom"),
    "lib_study": lambda p: F.carpet(p, "#74474a", "#9a6a5c", 32, "loom"), "lib_desk": lambda p: F.carpet(p, "#5d6656", "#7e8a6c"),
    "lib2_read": lambda p: F.carpet(p, "#47614f", "#728a66", 32, "loom"),
    # 洛克齋: speckled terrazzo everywhere, worn boards in the rooms, every room in its own colour (dormdef.TINTS)
    "dorm.t": lambda p: F.terrazzo(p, "#b9b3a2", "#c9c2ae"), "dorm.w": lambda p: F.planks(p, "#a67a52"), "dorm.u": lambda p: F.tiles(p, "#bfdcd6", "#abcdc7", 8, "#8db3ad", "random"),
    "dorm.o": lambda p: F.carpet(p, "#8a4f45", "#b0705a", 32, "loom"), "dorm.l": lambda p: F.carpet(p, "#4d6470", "#76909a"), "dorm.p": lambda p: F.tiles(p, "#d3c49c", "#c2b189"),
    "dorm.c": lambda p: F.concrete(p, "#918b8a", "#a39c98", 48), "dorm.e": lambda p: F.concrete(p, "#7c7678", "#8e8787", 48), "dorm.j": F.rubber, "dorm.f": lambda p: F.carpet(p, "#3f4a66", "#66759a"),
    # 體育中心
    "sport.t": lambda p: F.inlay(p, "#b9bdbd", "#c7cac8", "#4f7f9c"), "court": F.hardwood, "fitness": F.rubber,
    "lockers": lambda p: F.tiles(p, "#b9ccd4", "#a8bec8", 8, "#8aa3ae", "random"), "showers": lambda p: F.tiles(p, "#b6d3cb", "#a2c4bb", 8, "#83a89f", "random"),
}

if D:
    MAT.update(D.dormdress.floors(F))
    MAT.update(D.eastdress.floors(F))


def material(x: int, y: int) -> str:
    f = FLOOR[y, x]
    if x < OW and y < OH and not (GAP[0] <= x < GAP[0] + GAP[2] and GAP[1] <= y):
        return ""
    if f == "x":
        return "trees" if CODE[y, x] in (C.VOID, C.TALL, C.LOW) and (y < GROUND + 4 or 390 <= x < 406 and y < 141) else ""     # and behind the bridge
    if f == "d":
        return "d"
    b, storey = WL.home_of(x, y)
    if b:
        z = WL.zone_at(x, y)
        if z in MAT and f != "t":
            return z
        return z if z in MAT else (f"{b}.{f}" if f"{b}.{f}" in MAT else f)
    if f == "i":
        return "forecourt" if y < 50 else ("square" if 139 <= x and 58 <= y < 122 else "i")
    if f == "g":
        return "meadow" if y < 50 and x > 324 else "infield" if y < 44 and x > 146 else ("green" if 89 <= y <= 90 else "yard")
    return f


def floors(im: Img) -> None:
    keys = np.array([[material(x, y) for x in range(W)] for y in range(H)])
    step = 32
    for ty in range(0, H, step):
        for tx in range(0, W, step):
            part = keys[ty:ty + step, tx:tx + step]
            for k in np.unique(part):
                if not k or MAT[k] is None:
                    continue
                ys, xs = np.nonzero(part == k)
                x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
                p = Pad((tx + x0) * T, (ty + y0) * T, (x1 - x0) * T, (y1 - y0) * T)
                m = up(part[y0:y1, x0:x1] == k)
                im.a[p.cut][m, :3] = np.clip(MAT[k](p)[m], 0, 255).astype(np.uint8)


# --------------------------------------------------------------------------
# Brushes
# --------------------------------------------------------------------------
def wear(X: int, Y: int, w: int, h: int, thin: float = 0.30) -> np.ndarray:
    return N3[Y:Y + h, X:X + w] * 0.6 + N2[Y:Y + h, X:X + w] * 0.4 > thin


def mark(im: Img, X: int, Y: int, w: int, h: int, c, thin: float = 0.30, on: str = "", k: float = 0.88) -> None:
    """Road paint: worn, and only where the floor is one of the letters in `on`."""
    X0, Y0, X1, Y1 = max(0, X), max(0, Y), min(PW, X + w), min(PH, Y + h)
    if X1 <= X0 or Y1 <= Y0:
        return
    m = wear(X0, Y0, X1 - X0, Y1 - Y0, thin)
    if on:
        ty, tx = np.mgrid[Y0:Y1, X0:X1] // T
        m &= np.isin(FLOOR[ty, tx], list(on))
    q = im.a[Y0:Y1, X0:X1, :3]
    q[m] = (q[m] * (1 - k) + np.array(c) * k).astype(np.uint8)


def mark_mask(im: Img, X: int, Y: int, m: np.ndarray, c, thin: float = 0.28, k: float = 0.88) -> None:
    h, w = m.shape
    m = m & wear(X, Y, w, h, thin)
    q = im.a[Y:Y + h, X:X + w, :3]
    q[m] = (q[m] * (1 - k) + np.array(c) * k).astype(np.uint8)


def dabs(im: Img, X: int, Y: int, w: int, h: int, c, k: float) -> None:
    im.blend(X, Y, w, h, c, k)


def trodden(im: Img, pts, r: float = 9.0) -> None:
    """A path people have worn into a lawn: earth in the middle, thin grass at the rims. pts in tiles."""
    P = [(x * T, y * T) for x, y in pts]
    x0, x1 = int(min(p[0] for p in P) - r * 2), int(max(p[0] for p in P) + r * 2)
    y0, y1 = int(min(p[1] for p in P) - r * 2), int(max(p[1] for p in P) + r * 2)
    x0, y0, x1, y1 = max(0, x0), max(0, y0), min(PW, x1), min(PH, y1)
    p = Pad(x0, y0, x1 - x0, y1 - y0)
    d = np.full((p.h, p.w), 1e9, np.float32)
    for (ax, ay), (bx, by) in zip(P, P[1:]):
        L2 = max(1e-6, (bx - ax) ** 2 + (by - ay) ** 2)
        t = np.clip(((p.X - ax) * (bx - ax) + (p.Y - ay) * (by - ay)) / L2, 0, 1)
        d = np.minimum(d, np.hypot(p.X - ax - t * (bx - ax), p.Y - ay - t * (by - ay)))
    v = d / r + (p.n2 - 0.5) * 0.9 + (p.n3 - 0.5) * 0.55
    lawn = up(np.isin(FLOOR[y0 // T:y1 // T + 1, x0 // T:x1 // T + 1], ["g"]))[y0 % T:y0 % T + p.h, x0 % T:x0 % T + p.w]
    m = (v < 0.92) & lawn
    im.a[p.cut][m, :3] = F.earth(p)[m].astype(np.uint8)
    rim = (v >= 0.92) & (v < 1.25) & lawn & (p.n3 > 0.4)
    q = im.a[p.cut]
    q[rim, :3] = (q[rim, :3] * 0.6 + np.array(rgb("#8f8a55")) * 0.4).astype(np.uint8)


# --------------------------------------------------------------------------
# Streets
# --------------------------------------------------------------------------
KERB, KERB2, KERB3 = rgb("#c8bfae"), rgb("#8f8782"), rgb("#6b6470")
WHITE, YELLOW = rgb("#dcd6cb"), rgb("#dba53c")


def edges(im: Img) -> None:
    """Kerbs between road and pavement, a stone border along bricks, blades of grass over every rim of a lawn."""
    free = CODE == C.FREE
    r = rng("tufts")
    L = ramp("leaf")
    for y in range(OH - 2, GROUND):
        for x in range(1, W - 1):
            if not free[y, x] or (y < OH and x < OW and not 18 <= x <= 23):
                continue
            f = FLOOR[y, x]
            X, Y = x * T, y * T
            if f == "a" and x > 404 and 85 < y < 123:
                continue                                   # the slanting road has straight rims of its own (eastpaint.py)
            if f == "a":
                for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
                    xx, yy = x + dx, y + dy
                    if not free[yy, xx] or FLOOR[yy, xx] in "ad":
                        continue
                    j = (X if dy else Y)
                    if dy < 0:
                        im.hl(X, Y - 5, T, shade(KERB, 0.12))
                        im.rect(X, Y - 4, T, 2, KERB)
                        im.rect(X, Y - 2, T, 2, KERB2)
                        im.hl(X, Y, T, rgb("#3f3c4b"))
                        im.blend(X, Y + 1, T, 2, rgb("#2a2738"), 0.30)
                        if x % 2:
                            im.vl(X, Y - 5, 5, KERB3)
                    elif dy > 0:
                        im.hl(X, Y + T - 1, T, rgb("#454252"))
                        im.rect(X, Y + T, T, 3, KERB)
                        im.hl(X, Y + T, T, shade(KERB, 0.18))
                        im.hl(X, Y + T + 3, T, KERB2)
                        if x % 2:
                            im.vl(X, Y + T, 4, KERB3)
                    else:
                        q = X - 4 if dx < 0 else X + T
                        im.rect(q, Y, 4, T, KERB)
                        im.vl(q + (0 if dx < 0 else 3), Y, T, KERB2)
                        im.vl(q + (3 if dx < 0 else 0), Y, T, shade(KERB, 0.16))
                        im.vl(X if dx < 0 else X + T - 1, Y, T, rgb("#454252"))
                        if y % 2:
                            im.hl(q, Y, 4, KERB3)
            elif f in "ic":
                for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
                    xx, yy = x + dx, y + dy
                    if FLOOR[yy, xx] != "g" or not free[yy, xx]:
                        continue
                    for k in range(0, T, 8):
                        c = lerp_c(rgb("#a89d92"), rgb("#c2b7a6"), float(r.random()))
                        if dy:
                            q = Y if dy < 0 else Y + T - 4
                            im.rect(X + k, q, 7, 4, c)
                            im.vl(X + k + 7, q, 4, rgb("#766d6c"))
                            im.hl(X + k, q + (0 if dy > 0 else 3), 8, rgb("#766d6c"))
                        else:
                            q = X if dx < 0 else X + T - 4
                            im.rect(q, Y + k, 4, 7, c)
                            im.hl(q, Y + k + 7, 4, rgb("#766d6c"))
                            im.vl(q + (0 if dx > 0 else 3), Y + k, 8, rgb("#766d6c"))
            if f != "g":
                for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
                    xx, yy = x + dx, y + dy
                    if FLOOR[yy, xx] != "g" or not free[yy, xx]:
                        continue
                    for k in range(T):
                        n = int(r.integers(0, 4))
                        if n == 0:
                            continue
                        c = L[int(r.integers(2, 5))]
                        if dy < 0:
                            im.vl(X + k, Y - 1, n, c)
                        elif dy > 0:
                            im.vl(X + k, Y + T - n, n, c)
                        elif dx < 0:
                            im.hl(X, Y + k, n - 1, c)
                        else:
                            im.hl(X + T - n + 1, Y + k, n - 1, c)


def zebra(im: Img, x: float, y: float, w: float, h: float, axis: str) -> None:
    """Crossing for walkers; axis = the way they walk (v: up and down the picture)."""
    X, Y, w, h = int(x * T), int(y * T), int(w * T), int(h * T)
    if axis == "v":
        for i in range(3, w - 5, 12):
            mark(im, X + i, Y + 4, 7, h - 8, WHITE, 0.33, "a")
    else:
        for j in range(3, h - 5, 12):
            mark(im, X + 4, Y + j, w - 8, 7, WHITE, 0.33, "a")


def dashes(im: Img, x0: float, x1: float, y: int, c, on=18, off=22, w=3) -> None:
    for X in range(int(x0 * T), int(x1 * T) - on, on + off):
        mark(im, X, y, on, w, c, 0.20, "a")


def vdashes(im: Img, x: int, y0: float, y1: float, c, on=18, off=22, w=3) -> None:
    for Y in range(int(y0 * T), int(y1 * T) - on, on + off):
        mark(im, x, Y, w, on, c, 0.32, "a")


def road_word(im: Img, word: str, x: float, y: float, side: bool = True, size: int = 24) -> None:
    """Letters painted on the road, stretched the way they are for drivers."""
    w = text_width(word, size, 2)
    t = Img(w + 4, size + 4)
    text(t, word, 0, 0, (255, 255, 255), size, 2)
    m = t.a[:, :, 3] > 0
    if side:
        m = np.repeat(m, 2, 1)
    else:
        m = np.repeat(m, 2, 0)
    mark_mask(im, int(x * T), int(y * T), m, WHITE, 0.36)


def arrow(im: Img, x: float, y: float, way: str) -> None:
    m = np.zeros((15, 44), bool)
    m[6:9, 0:30] = True
    for i in range(14):
        k = 7 - i // 2
        m[7 - k:8 + k, 30 + i] = True
    if way == "l":
        m = m[:, ::-1]
    elif way == "u":
        m = np.rot90(m)
    elif way == "d":
        m = np.rot90(m, -1)
    mark_mask(im, int(x * T), int(y * T), m, WHITE, 0.34)


def manhole(im: Img, x: float, y: float) -> None:
    X, Y = int(x * T), int(y * T)
    im.disc_local(X, Y, 8, rgb("#33313f"), rgb("#4a4857"))
    for j in range(-5, 6, 3):
        im.hl(X - 5, Y + j, 11, rgb("#3a3847"))
    im.hl(X - 4, Y - 6, 8, rgb("#77748a"))


def drain(im: Img, X: int, Y: int, w: int = 18, h: int = 6) -> None:
    im.rect(X, Y, w, h, rgb("#3d4656"))
    im.frame(X, Y, w, h, rgb("#262c3a"))
    for i in range(2, w - 1, 3):
        im.vl(X + i, Y + 1, h - 2, rgb("#1a1624"))


def patches(im: Img) -> None:
    """Where the road was dug up and closed again."""
    r = rng("patches")
    for _ in range(90):
        x, y = int(r.integers(8, 204)), int(r.integers(50, 126))
        w, h = int(r.integers(20, 70)), int(r.integers(12, 34))
        X, Y = x * T + int(r.integers(0, 16)), y * T + int(r.integers(0, 16))
        if any(FLOOR[min(H - 1, (Y + j) // T), min(W - 1, (X + i) // T)] != "a" for i in (-2, w + 2) for j in (-2, h + 2)):
            continue
        im.blend(X, Y, w, h, rgb("#3c3a49") if r.random() < 0.7 else rgb("#83808c"), 0.36)
        for q in ((X, Y, w, 1), (X, Y + h - 1, w, 1), (X, Y, 1, h), (X + w - 1, Y, 1, h)):
            im.blend(*q, rgb("#2e2c3a"), 0.6)
    for _ in range(46):                    # oil spots
        x, y = int(r.integers(8 * T, 204 * T)), int(r.integers(50 * T, 126 * T))
        if FLOOR[y // T, x // T] == "a":
            for _k in range(5):
                im.blend(x + int(r.integers(-6, 6)), y + int(r.integers(-3, 3)), int(r.integers(3, 9)), int(r.integers(2, 5)), rgb("#2c2938"), 0.25)


def tracks(im: Img, x0, x1, y0, y1, axis) -> None:
    """Two darker bands where tyres have polished a lane."""
    X, Y, w, h = int(x0 * T), int(y0 * T), int((x1 - x0) * T), int((y1 - y0) * T)
    if axis == "h":
        for f in (0.30, 0.66):
            im.blend(X, Y + int(h * f), w, 7, rgb("#454252"), 0.22)
    else:
        for f in (0.30, 0.66):
            im.blend(X + int(w * f), Y, 7, h, rgb("#454252"), 0.22)


def streets(im: Img) -> None:
    for y0, y1 in ((50, 53), (53, 56), (85, 89), (91, 95), (122, 124), (124, 126)):
        tracks(im, 7, EDGE if y0 in (50, 53, 122, 124) else 144, y0, y1, "h")
    for x in (68, 134, 196):
        tracks(im, x, x + 2.5, 56, 122, "v")
        tracks(im, x + 2.5, x + 5, 56, 122, "v")
    patches(im)
    # centre lines, broken at the crossings
    for a, b in ((7, 20), (25, 67.5), (73.5, 117), (122, 133.5), (139.5, 172), (177, 195.5), (201.5, 205)):
        dashes(im, a, b, 53 * T - 1, YELLOW)
    for a, b in ((7, 40), (45, 67.5), (73.5, 99), (104, 133.5), (139.5, 183), (188, 195.5), (201.5, 205)):
        dashes(im, a, b, 124 * T - 1, YELLOW)
    for x in (68, 134, 196):
        for a, b in ((58.5, 81), (99, 119.5)) if x != 196 else ((58.5, 119.5),):
            vdashes(im, int((x + 2.5) * T) - 1, a, b, YELLOW)
    for y in (50 * T + 7, 56 * T - 9, 122 * T + 7, 126 * T - 9):              # edge lines of the two big roads
        for a, b in ((7, 20.6), (24.4, 67.5), (73.5, 117.6), (121.4, 133.5), (139.5, 171.4), (176.6, 195.5), (201.5, 205)):
            mark(im, int(a * T), y, int((b - a) * T), 2, WHITE, 0.36, "a")
    # crossings: the way out of the old quad, both forecourts, and both ends of every block
    zebra(im, 21, 50, 3.4, 6, "v")
    zebra(im, 118, 50, 3.4, 6, "v")
    zebra(im, 172, 50, 3.4, 6, "v")
    for y in (85, 91):
        for x in (42, 92, 64, 74, 130, 140):
            zebra(im, x, y, 3.2, 4, "v")
    for x in (68, 134):
        for y in (80.6, 97.0, 57.2, 118.6):
            zebra(im, x, y, 5, 2.4, "h")
    for y in (57.2, 118.6):
        zebra(im, 196, y, 5, 2.4, "h")
    for x in (41, 100, 184):
        zebra(im, x, 122, 3.2, 4, "v")
    # one-way lanes of the avenue: west on the north side
    for x in (24, 56, 82, 120):
        arrow(im, x, 86.5, "l")
        arrow(im, x + 4, 92.6, "r")
    for x, y in ((31, 86.0), (102, 86.0)):
        road_word(im, "慢行", x, y)
    for x, y in ((49, 92.0), (112, 92.0)):
        road_word(im, "慢行", x, y)
    road_word(im, "行人優先", 33, 51.1)
    road_word(im, "20", 150, 51.1)
    road_word(im, "20", 88, 122.4)
    # parking bays on the south side of the north road and along the south road
    for x0, n in ((29, 6), (78, 6), (143, 5)):
        for i in range(n + 1):
            mark(im, int((x0 + i * 4.4) * T), 54 * T + 2, 2, 28, WHITE, 0.34, "a")
    for x0, n in ((14, 5), (108, 5), (152, 6)):
        for i in range(n + 1):
            mark(im, int((x0 + i * 4.4) * T), 122 * T + 6, 2, 24, WHITE, 0.34, "a")
    for x, y in ((18, 52), (64, 52.4), (77, 54.4), (127, 51.6), (141, 53.8), (191, 52.2), (30, 87.6), (70.2, 87), (70.5, 64), (71.4, 104), (97, 92.6),
                 (136.2, 74), (137.2, 110), (197.6, 70), (199, 102), (52, 123.2), (92, 124.8), (147, 123), (178, 124.6)):
        manhole(im, x, y)
    for x in range(12, 204, 13):
        for y in (50 * T + 1, 122 * T + 1):
            if FLOOR[y // T, x] == "a" and CODE[y // T - 1, x] == C.FREE and FLOOR[y // T - 1, x] != "a":
                drain(im, x * T, y)
    for x in range(12, 142, 11):
        for y in (85, 91):
            if FLOOR[y, x] == "a" and FLOOR[y - 1, x] != "a":
                drain(im, x * T, y * T + 1)


# --------------------------------------------------------------------------
# Squares, lawns, water
# --------------------------------------------------------------------------
def library_square(im: Img) -> None:
    """Paving in front of the library: a compass of two stones, read from above."""
    p = Pad(144 * T, 85 * T, 8 * T, 12 * T)
    cx, cy = 147.6 * T, 91 * T
    dx, dy = p.X - cx, p.Y - cy
    d = np.hypot(dx, dy)
    ang = np.arctan2(dy, dx)
    q = im.a[p.cut]
    ink, red = np.array(rgb("#7d7078")), np.array(rgb("#a5664f"))
    for r0, r1, c, k in ((56, 60, ink, 0.75), (50, 52, red, 0.8), (18, 20, ink, 0.75)):
        m = (d >= r0) & (d < r1)
        q[m, :3] = (q[m, :3] * (1 - k) + c * k).astype(np.uint8)
    for n, ln, c in ((4, 48, red), (4, 34, ink)):
        a = np.mod(ang + (0 if ln == 48 else math.pi / 4) + math.pi / 4, math.pi / 2) - math.pi / 4
        w = (1 - d / ln) * 9
        m = (d < ln) & (np.abs(d * np.sin(a)) < w)
        half = m & (d * np.sin(a) > 0)
        q[m, :3] = (q[m, :3] * 0.25 + c * 0.75).astype(np.uint8)
        q[half, :3] = (q[half, :3] * 0.8).astype(np.uint8)


def forecourt(im: Img) -> None:
    """Bands of pale stone across the long paved strip, wider ones in front of the doors."""
    pale, line = rgb("#c9bda8"), rgb("#6f6670")
    for x in range(98, 205, 8):
        w = 10
        X = x * T
        im.blend(X, 44 * T, w, 6 * T - 5, pale, 0.80)
        im.vl(X, 44 * T, 6 * T - 5, line)
        im.vl(X + w, 44 * T, 6 * T - 5, line)
        for y in range(44 * T, 50 * T - 6, 16):
            im.hl(X, y, w, rgb("#94887c"))
    im.blend(94 * T, 47 * T - 5, 111 * T, 9, pale, 0.80)
    im.hl(94 * T, 47 * T - 5, 111 * T, line)
    im.hl(94 * T, 47 * T + 4, 111 * T, line)
    for x in range(94 * T, 205 * T, 24):
        im.vl(x, 47 * T - 5, 9, rgb("#94887c"))
    for x0, w, word in ((117.5, 4, "體育中心"), (171, 5, "操場入口")):
        X = int(x0 * T)
        im.blend(X, 44 * T, w * T, 2 * T + 8, rgb("#d6cab2"), 0.55)
        im.frame(X, 44 * T, w * T, 2 * T + 8, rgb("#8d8178"))


def stadium(im: Img) -> None:
    """Oval track of seven lanes round two small football pitches."""
    p = Pad(150 * T, 9 * T, 52 * T, 32 * T)
    r0, lane, n = 9 * T, 16, 7
    cy = 25 * T
    cx0, cx1 = 167 * T, 185 * T
    dx = np.where(p.X < cx0, cx0 - p.X, np.where(p.X >= cx1, p.X - cx1 + 1, 0)).astype(np.float32)
    d = np.hypot(dx, p.Y + 0.5 - cy) - r0
    q = im.a[p.cut]
    grass = F.lawn(p, 48, "x")
    out = (d < 0) | (d > n * lane + 1)
    t = F.tartan(p)
    lines = (np.mod(d, lane) < 1.6) & (d > -0.5) & (d < n * lane + 1)
    worn = p.n3 * 0.6 + p.n2 * 0.4
    t[lines & (worn > 0.27)] = rgb("#efe2cc")
    for x in (178, 178.55):                                     # finish line on the south straight, chequered
        X = int(x * T)
        m = (p.X >= X) & (p.X < X + 8) & (p.Y > cy) & ~out
        t[m] = np.where((((p.X - X) // 4 + p.Y // 4) % 2 == 0)[m][:, None], np.array(rgb("#efe2cc")), np.array(rgb("#3a3144")))
    q[..., :3] = np.where(out[..., None], grass, t).astype(np.uint8)
    kerb = (d < 0) & (d > -3)
    q[kerb, :3] = rgb("#d9cfbb")
    q[(d < -3) & (d > -4), :3] = rgb("#2f5a38")
    far = (d > n * lane + 1) & (d < n * lane + 3)
    q[far, :3] = rgb("#d9cfbb")
    for i in range(n):
        text(im, str(i + 1), 176 * T + 3, cy + r0 + i * lane + 2, rgb("#efe2cc"))
        for x in (167, 185):                                    # exchange marks
            for y in (cy - r0 - (i + 1) * lane + 5, cy + r0 + i * lane + 5):
                im.rect(x * T, y, 9, 3, rgb("#e0b23f"))
        mark(im, 160 * T + i * 14, cy - r0 - (i + 1) * lane, 2, lane, rgb("#efe2cc"), 0.25)       # staggered starts
    # two small pitches side by side, goals at their upper and lower ends
    wt = rgb("#e4ecd8")
    y0, y1 = 18 * T + 2, 33 * T
    for cx in (169 * T, 183 * T):
        x0, x1 = cx - 6 * T, cx + 6 * T
        for a in ((x0, y0, x1 - x0, 2), (x0, y1 - 2, x1 - x0, 2), (x0, y0, 2, y1 - y0), (x1 - 2, y0, 2, y1 - y0), (x0, cy - 1, x1 - x0, 2),
                  (cx - 58, y0 + 46, 116, 2), (cx - 58, y0, 2, 46), (cx + 56, y0, 2, 46),
                  (cx - 58, y1 - 48, 116, 2), (cx - 58, y1 - 46, 2, 46), (cx + 56, y1 - 46, 2, 46)):
            mark(im, *a, wt, 0.30, "", 0.75)
        mark_mask(im, p.x0, p.y0, np.abs(np.hypot(p.X - cx, p.Y - cy) - 30) < 1.1, wt, 0.28, 0.75)
        im.rect(cx - 2, cy - 2, 4, 4, wt)
        for by, r in ((y0 + 14, 17), (y1 - 14, 17), (cy, 11)):                                    # bare where most of the play happens
            trodden_spot(im, cx, by, r)


def trodden_spot(im: Img, cx: int, cy: int, r: int) -> None:
    p = Pad(cx - r * 2, cy - r * 2, r * 4, r * 4)
    v = np.hypot(p.X - cx, (p.Y - cy) * 1.3) / r + (p.n2 - 0.5) * 1.3 + (p.n3 - 0.5) * 0.9
    m = v < 0.75
    im.a[p.cut][m, :3] = F.earth(p)[m].astype(np.uint8)


def stands(im: Img) -> None:
    """Covered terraces along the north side of the stadium: five rows of seats and a commentator's box."""
    X, Y, w = 150 * T, 4 * T, 52 * T
    im.rect(X, Y, w, 48, rgb("#8f898c"))
    im.rect(X, Y, w, 4, rgb("#5d6b78"))
    im.hl(X, Y, w, rgb("#9fb2bd"))
    im.hl(X, Y + 4, w, rgb("#2c3444"))
    cols = [rgb("#345f8a"), rgb("#c9763a"), rgb("#dcd3bf")]
    r = rng("seats")
    for row in range(5):
        y = Y + 6 + row * 8
        im.rect(X, y + 5, w, 3, shade(rgb("#a39c9b"), -0.05 * row))
        im.hl(X, y + 7, w, rgb("#6b6470"))
        for i in range(0, w, 8):
            sec = i // 128
            if i % 128 >= 112:
                continue
            c = cols[(sec + (1 if (i // 8 + row) % 9 == 4 else 0)) % 3]
            if r.random() < 0.03:
                c = rgb("#51475a")
            im.rect(X + i + 1, y, 6, 5, c)
            im.hl(X + i + 1, y, 6, shade(c, 0.28))
            im.hl(X + i + 1, y + 4, 6, shade(c, -0.35))
    for i in range(112, w, 128):                                 # stairs between the blocks
        for j in range(5, 45, 4):
            im.hl(X + i, Y + j, 16, rgb("#c8bfae"))
            im.hl(X + i, Y + j + 1, 16, rgb("#a39c9b"))
            im.hl(X + i, Y + j + 3, 16, rgb("#6b6470"))
    cx = X + w // 2 - 48
    im.rect(cx, Y - 6, 96, 30, rgb("#d9d3c6"))
    im.rect(cx, Y - 6, 96, 5, rgb("#4f86a8"))
    im.hl(cx, Y - 6, 96, rgb("#8fc0d6"))
    im.frame(cx, Y - 6, 96, 30, rgb("#51475a"))
    for i in range(5):
        im.rect(cx + 5 + i * 18, Y + 3, 15, 10, WL.GL)
        im.line(cx + 8 + i * 18, Y + 11, cx + 14 + i * 18, Y + 4, WL.GL2)
    text(im, "司令台", cx + 30, Y + 12, rgb("#2f5f80"))
    im.rect(X, Y + 45, w, 3, rgb("#c8bfae"))
    im.hl(X, Y + 47, w, rgb("#51475a"))


def pond(im: Img) -> None:
    p = Pad(140 * T, 103 * T, 12 * T, 14 * T)
    cx, cy = 146 * T, 110 * T
    e = (np.abs(p.X + 0.5 - cx) / (5.0 * T - 1)) ** 2.6 + (np.abs(p.Y + 0.5 - cy) / (6.0 * T - 1)) ** 2.6
    e += 0.04 * np.sin(np.arctan2(p.Y - cy, p.X - cx) * 9)
    cells = up(np.isin(FLOOR[103:117, 140:152], ["q"]))
    q = im.a[p.cut]
    bank = F.lawn(p, 0)
    q[cells, :3] = bank[cells].astype(np.uint8)
    wtr = F.water(p)
    depth = np.clip((1 - e) * 1.6, 0, 1)
    shore = np.array(rgb("#6f9a93"), np.float32)
    wtr = wtr * depth[..., None] + (wtr * 0.62 + shore * 0.38) * (1 - depth[..., None])
    m = (e < 0.80) & cells
    q[m, :3] = np.clip(wtr[m], 0, 255).astype(np.uint8)
    # the bank throws its shadow on the near water, the far rim shows its wall
    edge_n = m & ~np.roll(m, 6, 0)
    q[edge_n, :3] = (q[edge_n, :3] * 0.62).astype(np.uint8)
    # rough stones all the way round
    r = rng("pond stones")
    S = ramp("stone")
    for i in range(74):
        a = i / 74 * 2 * math.pi
        k = 1.0
        for _ in range(24):
            x, y = cx + math.cos(a) * 5 * T * k, cy + math.sin(a) * 6 * T * k
            v = (abs(x - cx) / (5.0 * T)) ** 2.6 + (abs(y - cy) / (6.0 * T)) ** 2.6
            if v < 0.86:
                break
            k -= 0.02
        w, h = int(r.integers(9, 15)), int(r.integers(7, 11))
        X, Y = int(x) - w // 2, int(y) - h // 2
        c = S[int(r.integers(2, 5))]
        for j in range(h):
            ins = 2 if j in (0, h - 1) else (1 if j in (1, h - 2) else 0)
            im.hl(X + ins, Y + j, w - 2 * ins, shade(c, 0.22 if j < 3 else (-0.28 if j > h - 4 else 0.0)))
        im.hl(X + 2, Y + h, w - 3, rgb("#23303a"))
        im.vl(X, Y + 2, h - 4, S[1])
        im.vl(X + w - 1, Y + 2, h - 4, S[1])
    # pads, and carp under them
    pads = rng("pads")
    for _ in range(46):
        x, y = int(pads.normal(cx + 22, 26)), int(pads.normal(cy + 30, 24))
        if (abs(x - cx) / 72) ** 2.6 + (abs(y - cy) / 88) ** 2.6 > 0.8:
            continue
        g = [rgb("#4a8045"), rgb("#5a9149"), rgb("#3c7448")][int(pads.integers(0, 3))]
        w = int(pads.integers(3, 6))
        for j in range(-w // 2, w // 2 + 1):
            im.hl(x - w + abs(j), y + j, 2 * (w - abs(j)), g)
        im.hl(x - w + 1, y, 3, shade(g, 0.3))
        im.vl(x, y, 2, rgb("#28526b"))
        im.hl(x - w + 1, y + w // 2 + 1, 2 * w - 2, rgb("#1d3c52"))
    for x, y, c in ((143.6, 107.2, "#d9714a"), (144.8, 109.0, "#e8ddc7"), (142.9, 111.2, "#d9714a"), (146.0, 106.4, "#c9553c")):
        X, Y = int(x * T), int(y * T)
        im.blend(X, Y, 8, 3, rgb(c), 0.62)
        im.blend(X - 3, Y, 2, 3, rgb(c), 0.45)


def gate_out(im: Img) -> None:
    """The way through the south hedge of the old quad: paved, with the hedge cut clean on both sides and a steel gate frame."""
    X0, Y0 = 18 * T, 46 * T
    p = Pad(21 * T, 46 * T, 3 * T, 4 * T)
    im.a[p.cut][..., :3] = np.clip(F.slabs(p, "#a39b95", "#bcb2a6", 24, 12), 0, 255).astype(np.uint8)
    MP.hedge(im, 18, 46, 3, 1, "gate hedge")
    for X in (21 * T - 5, 24 * T - 5):         # steel posts on both sides; they stay inside the window, so nothing of the old picture changes
        im.rect(X, 46 * T, 5, 46, rgb("#8f9aa3"))
        im.vl(X + 1, 46 * T, 46, rgb("#dfe6e4"))
        im.vl(X + 4, 46 * T, 46, rgb("#4a4f60"))
        im.rect(X, 46 * T, 5, 3, rgb("#c0503f"))
        im.frame(X, 46 * T + 14, 5, 5, rgb("#4a4f60"))
        im.rect(X, 46 * T + 44, 5, 5, rgb("#cdc1b1"))
        im.hl(X, 46 * T + 49, 5, rgb("#3a3144"))
    for yy in range(47 * T, 50 * T):          # the thicket throws its shade on the paving
        k = 0.30 if yy < 49 * T else 0.16
        im.blend(21 * T + 1, yy, 5, 1, rgb("#1e1630"), k)
    for x in (21, 23):
        im.vl(x * T + (2 if x == 21 else 12), 48 * T, 26, rgb("#7f7878"))


def boundary(im: Img) -> None:
    """Hedges and fences: everything one cannot walk through but can look over."""
    for x, y, w, h in ((147, 4, 1, 40), (204, 4, 1, 40), (147, 43, 24, 1), (176, 43, 29, 1)):
        MP.hedge(im, x, y, w, h, f"stadium{x},{y}")
    for x in (170, 176):                      # posts of the stadium entrance
        im.rect(x * T + 3, 42 * T - 2, 11, 24, rgb("#cdc1b1"))
        im.frame(x * T + 3, 42 * T - 2, 11, 24, rgb("#4a4350"))
        im.rect(x * T + 5, 42 * T + 6, 7, 3, rgb("#4f86a8"))
    WL.low_wall(im, 6, 47, 86)
    WL.low_wall(im, 6, 91, 127)


# --------------------------------------------------------------------------
# The city around the campus
# --------------------------------------------------------------------------
def tin_roof(im: Img, X: int, Y: int, w: int, h: int, seed: str) -> None:
    r = rng(seed)
    c = rgb(["#7f8f8a", "#8a6a5a", "#6f8290", "#8f8a7a", "#7a5a52", "#5f7a6a"][int(r.integers(0, 6))])
    im.rect(X, Y, w, h, c)
    for i in range(0, w, 4):
        im.vl(X + i, Y, h, shade(c, 0.16))
        im.vl(X + i + 2, Y, h, shade(c, -0.18))
    im.hl(X, Y, w, shade(c, 0.4))
    im.rect(X, Y + h // 2 - 1, w, 2, shade(c, 0.28))
    im.hl(X, Y + h // 2 + 1, w, shade(c, -0.35))
    for _ in range(4):
        im.blend(X + int(r.integers(0, w - 8)), Y + int(r.integers(0, h - 6)), int(r.integers(4, 9)), int(r.integers(4, 12)), rgb("#8a4a34"), 0.4)


def flat_roof(im: Img, X: int, Y: int, w: int, h: int, seed: str) -> None:
    r = rng(seed)
    c = rgb(["#837c82", "#7b8480", "#8a7f78"][int(r.integers(0, 3))])
    im.rect(X, Y, w, h, c)
    for _ in range(w * h // 60):
        im.put(X + int(r.integers(0, w)), Y + int(r.integers(0, h)), shade(c, float(r.uniform(-0.2, 0.15))))
    im.frame(X, Y, w, h, rgb("#a89d9c"))
    im.frame(X + 1, Y + 1, w - 2, h - 2, rgb("#5d5662"))
    k = r.random()
    if w > 40 and h > 26:
        tx, ty = X + int(r.integers(6, w - 24)), Y + int(r.integers(5, h - 18))
        im.blend(tx + 4, ty + 8, 16, 9, rgb("#1e1630"), 0.4)
        if k < 0.6:                           # steel water tank
            im.rect(tx, ty, 15, 13, rgb("#aab7bc"))
            im.vl(tx + 3, ty, 13, rgb("#dbe4e2"))
            im.vl(tx + 12, ty, 13, rgb("#6d7d8d"))
            im.frame(tx, ty, 15, 13, rgb("#475468"))
        else:                                 # washing on a line
            for i, cc in enumerate(("#e56a58", "#f8f1de", "#86b7ce")):
                im.rect(tx + i * 7, ty + 2, 5, 7, rgb(cc))
            im.hl(tx - 2, ty + 1, 24, rgb("#372f40"))


def houses(im: Img, x0: int, y0: int, w: int, h: int, seed: str) -> None:
    """A row of city houses from above: roofs of all kinds, each with a strip of its south wall. Tiles."""
    X, Y, w, h = x0 * T, y0 * T, w * T, h * T
    im.rect(X, Y, w, h, rgb("#2b2836"))
    r = rng("houses" + seed)
    y = Y
    i = 0
    while y < Y + h - 30:
        hh = min(int(r.integers(44, 84)), Y + h - y)
        if Y + h - y - hh < 34:
            hh = Y + h - y
        x = X
        while x < X + w - 8:
            ww = int(r.integers(44, 80))
            if X + w - x - ww < 34:
                ww = X + w - x
            wall = int(r.integers(12, 20))
            rf = hh - wall - 3
            (tin_roof if r.random() < 0.55 else flat_roof)(im, x + 1, y + 1, ww - 2, rf, f"{seed}{i}")
            c = rgb(["#a89a8a", "#9a8f98", "#b0a08a", "#8d9a94"][int(r.integers(0, 4))])
            im.rect(x + 1, y + 1 + rf, ww - 2, wall, shade(c, -0.18))
            im.hl(x + 1, y + 1 + rf, ww - 2, rgb("#3b3344"))
            for k in range(5, ww - 14, 15):
                if r.random() < 0.8:
                    im.rect(x + k, y + rf + 5, 9, 7, rgb("#35405a") if r.random() < 0.75 else rgb("#8a7a50"))
                    im.frame(x + k - 1, y + rf + 4, 11, 9, shade(c, 0.1))
                    for q in range(0, 9, 2):
                        im.vl(x + k + q, y + rf + 5, 7, rgb("#5d6672"))
            im.hl(x + 1, y + hh - 2, ww - 2, rgb("#1e1a28"))
            x += ww
            i += 1
        y += hh
    im.blend(X, Y, w, h, rgb("#241f38"), 0.30)            # the city is background: keep it behind the campus


def surroundings(im: Img) -> None:
    # east of the old quad: the lane outside the school gate ends at the wall of the sports ground
    houses(im, 88, 28, 5, 19, "se")
    p = Pad(88 * T, 14 * T, 5 * T, 14 * T)
    im.a[p.cut][..., :3] = np.clip(F.city(p), 0, 255).astype(np.uint8)
    im.rect(88 * T, 14 * T, 5 * T, 5, rgb("#b8ae9e"))      # pavement and kerb
    im.hl(88 * T, 14 * T + 5, 5 * T, rgb("#6b6470"))
    im.rect(92 * T, 14 * T, 16, 14 * T, rgb("#aba196"))
    for y in range(14 * T, 28 * T, 12):
        im.hl(92 * T, y, 16, rgb("#847b7b"))
    im.vl(92 * T, 14 * T, 14 * T, rgb("#cdc3b2"))
    im.vl(92 * T - 1, 14 * T, 14 * T, rgb("#4a4656"))
    im.rect(88 * T, 28 * T - 4, 5 * T, 4, rgb("#1e1a28"))
    for y0, y1 in ((0, 44),):                              # wall between city and sports ground
        WL.lay(im, 93 * T, y0 * T, np.tile(np.array(rgb("#625969"), np.float32), ((y1 - y0) * T, T, 1)))
        im.vl(93 * T, y0 * T, (y1 - y0) * T, rgb("#8f848c"))
        im.rect(94 * T - 2, y0 * T, 2, (y1 - y0) * T, rgb("#3b3344"))
        WL.low_wall(im, 93, y0, y1)
    # wall along the north road, from the thicket of the quad to the forecourt
    for x in range(88, 94):
        im.rect(x * T, 47 * T, T, T, rgb("#625969"))
        im.hl(x * T, 47 * T, T, rgb("#8f848c"))
        im.rect(x * T, 48 * T - 3, T, 3, rgb("#3b3344"))
    WL.lay(im, 88 * T, 48 * T, WL.face_art(88 * T, 48 * T, 6 * T, WL.FENCE))
    im.rect(93 * T, 44 * T, T, 3 * T, rgb("#625969"))
    WL.low_wall(im, 93, 44, 48)
    # west: the street outside the main gate, closed off with hoardings above and below
    p = Pad(0, 50 * T, 6 * T, 76 * T)
    im.a[p.cut][..., :3] = np.clip(F.city(p), 0, 255).astype(np.uint8)
    im.rect(5 * T + 2, 50 * T, 14, 76 * T, rgb("#a79d92"))
    for y in range(50 * T, 126 * T, 12):
        im.hl(5 * T + 2, y, 14, rgb("#847b7b"))
    im.vl(5 * T + 2, 50 * T, 76 * T, rgb("#cdc3b2"))
    im.vl(5 * T + 1, 50 * T, 76 * T, rgb("#4a4656"))
    im.rect(0, 50 * T, 10, 76 * T, rgb("#a79d92"))
    im.vl(9, 50 * T, 76 * T, rgb("#cdc3b2"))
    im.vl(10, 50 * T, 76 * T, rgb("#4a4656"))
    for y in range(50 * T, 126 * T, 40):
        im.rect(2 * T + 13, y, 3, 20, rgb("#c9a24a"))
    for y in range(50 * T + 8, 126 * T, 2):
        if (y // 26) % 9:
            im.rect(12, y, 2, 1, rgb("#c43c40") if (y // 26) % 2 else rgb("#c43c40"))
    for i in range(5):                                      # crossing in front of the gate
        im.rect(14 + i * 13, 88 * T + 2, 7, 44, rgb("#cfc9c0"))
        im.blend(14 + i * 13, 88 * T + 2, 7, 44, rgb("#5d5a68"), 0.18)
    houses(im, 0, 101, 3, 25, "sw")
    houses(im, 0, 50, 3, 28, "nw")
    for y in (50, 101):                                     # their pavement
        n = 28 if y == 50 else 25
        im.rect(3 * T, y * T, 5, n * T, rgb("#8f8782"))
        im.vl(3 * T + 5, y * T, n * T, rgb("#4a4656"))
    for y in (79, 100):
        WL.lay(im, 0, y * T - 6, WL.face_art(0, y * T, 6 * T, WL.HOARD, 22))
        for x in range(4, 90, 24):
            im.rect(x, y * T - 8, 3, 24, rgb("#c9d3d3"))
        for i in range(0, 6 * T - 8, 16):
            im.rect(i, y * T + 2, 8, 4, rgb("#e0b23f"))
            im.rect(i + 8, y * T + 2, 8, 4, rgb("#3a3144"))
    # east and south: trees, with a few roofs among them
    houses(im, 207, 6, 5, 22, "e1")
    for y0, y1 in ((44, 50),):
        WL.lay(im, 205 * T, y0 * T, np.tile(np.array(rgb("#625969"), np.float32), ((y1 - y0) * T, T, 1)))
        im.vl(205 * T, y0 * T, (y1 - y0) * T, rgb("#8f848c"))
        im.rect(206 * T - 2, y0 * T, 2, (y1 - y0) * T, rgb("#3b3344"))
        WL.low_wall(im, 205, y0, y1)
    for x in range(6, EDGE):
        im.rect(x * T, 126 * T, T, T, rgb("#625969"))
        im.hl(x * T, 126 * T, T, rgb("#8f848c"))
    X0, X1 = 6 * T, EDGE * T
    im.rect(X0, 126 * T + 3, X1 - X0, 10, rgb("#8a5648"))
    im.hl(X0, 126 * T + 3, X1 - X0, rgb("#b98068"))
    im.hl(X0, 126 * T + 12, X1 - X0, rgb("#54303a"))
    for x in range(X0, X1, 6):
        im.vl(x, 126 * T + 4, 8, rgb("#6e4038"))


def ways_out(im: Img) -> None:
    """Two roads run past the dormitory and go on until they are lost in the shade of the trees."""
    X0, X1 = (EDGE - 4) * T, W * T
    for y0, y1 in OUT_EAST:
        Y0, Y1 = y0 * T, y1 * T
        p = Pad(X0, Y0, X1 - X0, Y1 - Y0)
        im.a[p.cut][..., :3] = np.clip(F.asphalt(p), 0, 255).astype(np.uint8)
        for y, kerb in ((Y0 - 7, Y0 - 1), (Y1, Y1)):       # a strip of pavement and the kerb on both sides
            im.rect(X0 + 14, y, X1 - X0 - 14, 7, rgb("#9c9189"))
            im.hl(X0 + 14, kerb, X1 - X0 - 14, rgb("#cdc3b2"))
        im.hl(X0 + 14, Y1 + 7, X1 - X0 - 14, rgb("#241d2d"))
        dashes(im, 205, EDGE, (Y0 + Y1) // 2 - 1, YELLOW)
        for Y in (Y0 - 20, Y1 - 4):                        # the wall ends in two posts
            im.rect(X0 - 3, Y, 22, 12, rgb("#a79c97"))
            im.hl(X0 - 3, Y, 22, rgb("#cdc1b1"))
            im.rect(X0 - 3, Y + 12, 22, 13, rgb("#8a5648"))
            im.hl(X0 - 3, Y + 12, 22, rgb("#b98068"))
            im.hl(X0 - 3, Y + 18, 22, rgb("#6e4038"))
            im.frame(X0 - 4, Y - 1, 24, 27, rgb("#3b3344"))
            im.blend(X0 - 3, Y + 26, 24, 5, rgb("#1e1630"), 0.30)
        for x in range(X0 + 20, X1):
            im.blend(x, Y0 - 8, 1, Y1 - Y0 + 17, rgb("#0d0b14"), min(0.86, 0.96 * ((x - X0 - 20) / (X1 - X0 - 24)) ** 1.3))


# --------------------------------------------------------------------------
# Indoors: what is painted on floors
# --------------------------------------------------------------------------
def court(im: Img) -> None:
    """Basketball court with the volleyball lines of the same floor."""
    p = Pad(120 * T, 6 * T, 24 * T, 24 * T)
    q = im.a[p.cut]
    cx, cy = 132 * T, 18 * T
    hw, hh = 170, 95
    X, Y = p.X + 0.5 - cx, p.Y + 0.5 - cy
    wt, yl, bl = rgb("#f1e8d2"), rgb("#e0b23f"), rgb("#3f5f86")
    rim = (np.abs(X) > hw + 1) | (np.abs(Y) > hh + 1)
    q[rim, :3] = (q[rim, :3] * 0.62 + np.array(rgb("#7a4a34")) * 0.38).astype(np.uint8)
    d = np.hypot(X, Y)
    key = (np.abs(X) > hw - 66) & (np.abs(X) < hw) & (np.abs(Y) < 31) | (d < 23)
    q[key, :3] = (q[key, :3] * 0.16 + np.array(bl) * 0.84).astype(np.uint8)

    def ln(m, c):
        q[m, :3] = (q[m, :3] * 0.14 + np.array(c) * 0.86).astype(np.uint8)
    vb = (np.abs(X) < 113) & (np.abs(Y) < 56)
    ln(vb & ((np.abs(X) > 111) | (np.abs(Y) > 54) | ((np.abs(np.abs(X) - 38) < 1))), yl)
    ln((np.abs(np.abs(X) - hw) < 1.1) & (np.abs(Y) < hh + 1) | (np.abs(np.abs(Y) - hh) < 1.1) & (np.abs(X) < hw + 1), wt)
    ln((np.abs(X) < 1) & (np.abs(Y) < hh), wt)
    ln(np.abs(d - 23) < 1.0, wt)
    kx = hw - np.abs(X)
    ln((kx > 0) & (kx < 66) & (np.abs(np.abs(Y) - 31) < 1.0) | (np.abs(kx - 66) < 1.0) & (np.abs(Y) < 31), wt)
    fr = np.hypot(kx - 66, Y)
    ln((np.abs(fr - 23) < 1.0) & (kx > 66), wt)
    ln((np.abs(fr - 23) < 1.0) & (kx < 66) & (np.mod(np.arctan2(Y, kx - 66) * 9, 2) < 1), wt)
    tr = np.hypot(kx - 18, Y)
    ln((np.abs(tr - 82) < 1.0) & (kx > 18) | (kx < 18) & (kx > 0) & (np.abs(np.abs(Y) - 82) < 1.0), wt)
    shine = (np.mod(p.X + p.Y * 0.6, 118) < 26) & ~rim
    q[shine, :3] = np.clip(q[shine, :3] * 1.035 + 3, 0, 255).astype(np.uint8)


def workshop(im: Img) -> None:
    yl = rgb("#d8a83f")
    for X, Y, w, h in ((109 * T, 108 * T - 4, 20 * T, 3), (109 * T, 106 * T + 6, 20 * T, 3)):
        mark(im, X, Y, w, h, yl, 0.30)
    im.frame(122 * T, 105 * T + 4, 78, 22, yl)
    for i in range(0, 78, 8):
        im.line(122 * T + i, 105 * T + 25, 122 * T + min(77, i + 6), 105 * T + 5, yl)


def walkway(im: Img, x: int, y: int, w: int, h: int, c="#d8a83f") -> None:
    """Tactile strip, along the longer side."""
    for X in range(x * T, (x + w) * T, 8):
        for Y in range(y * T, (y + h) * T, 8):
            im.rect(X, Y, 7, 7, rgb(c))
            if w > h:
                im.hl(X + 1, Y + 2, 5, shade(rgb(c), 0.4))
                im.hl(X + 1, Y + 5, 5, shade(rgb(c), 0.4))
            else:
                im.vl(X + 2, Y + 1, 5, shade(rgb(c), 0.4))
                im.vl(X + 5, Y + 1, 5, shade(rgb(c), 0.4))


def mats(im: Img) -> None:
    """Door mats: every way into a building starts with one."""
    for d in C.DOORS:
        if d["kind"] == "gate" or (d["x"] < OW and d["y"] < OH):
            continue
        x, y, n = d["x"], d["y"], d["size"]
        b, storey = WL.home_of(x, y)
        if d["axis"] == "h" and ROOF[y + 3, x] == 0:
            X, Y, w = x * T + 4, (y + 3) * T + 1, n * T - 8
            im.rect(X, Y, w, 12, rgb("#5a4a44"))
            im.frame(X, Y, w, 12, rgb("#372f40"))
            for i in range(2, w - 2, 3):
                im.vl(X + i, Y + 2, 8, rgb("#6e5a50"))
        elif d["axis"] == "v" and ROOF[y + 1, x - 1] == 0:
            X, Y, h = x * T - 13, y * T + 4, n * T - 8
            im.rect(X, Y, 12, h, rgb("#5a4a44"))
            im.frame(X, Y, 12, h, rgb("#372f40"))
            for i in range(2, h - 2, 3):
                im.hl(X + 2, Y + i, 8, rgb("#6e5a50"))


def roof_terrace(im: Img) -> None:
    """Open roof: tar joints, drains, a parapet with a rail instead of room walls, and the city far below."""
    x0, x1, y0, y1 = 104, 120, 134, 149
    for x in range(x0 * T, x1 * T, 64):
        im.vl(x, y0 * T, (y1 - y0) * T, rgb("#54505c"))
        im.vl(x + 1, y0 * T, (y1 - y0) * T, rgb("#6d6870"))
    for y in range(y0 * T, y1 * T, 64):
        im.hl(x0 * T, y, (x1 - x0) * T, rgb("#54505c"))
        im.hl(x0 * T, y + 1, (x1 - x0) * T, rgb("#6d6870"))
    r = rng("terrace")
    for _ in range(16):
        x, y = int(r.integers(x0 * T, x1 * T - 40)), int(r.integers(y0 * T, y1 * T - 14))
        im.blend(x, y, int(r.integers(14, 40)), int(r.integers(5, 13)), rgb("#6b6668"), 0.28)
    for x, y in ((105.2, 134.6), (118.0, 147.6), (111.5, 134.6)):
        drain(im, int(x * T), int(y * T), 14, 8)
    # beyond the north parapet: haze and the roofs of the town
    X, w = 103 * T, 17 * T
    far = [rgb("#8296a8"), rgb("#7387a0"), rgb("#667a96")]
    im.rect(X, 131 * T, w, 20, far[0])
    for i in range(0, w, 11):
        h = int(r.integers(4, 14))
        c = far[1] if i % 3 else far[2]
        im.rect(X + i, 131 * T + 20 - h, 11, h, c)
        if r.random() < 0.5:
            im.put(X + i + 4, 131 * T + 23 - h, rgb("#c8bfae"))
    par = dict(WL.INSIDE["terrace"], lh=9)
    WL.lay(im, X + T, 132 * T + 4, WL.face_art(X, 0, w - T, par, 28))
    im.rect(X + T, 132 * T + 2, w - T, 4, rgb("#cdc5bb"))
    im.hl(X + T, 132 * T + 2, w - T, rgb("#e8ddc7"))
    for i in range(6, w - T, 26):                            # rail on top
        im.vl(X + T + i, 131 * T + 10, 24, rgb("#9aa9b1"))
        im.vl(X + T + i + 1, 131 * T + 10, 24, rgb("#475468"))
    im.hl(X + T, 131 * T + 10, w - T, rgb("#c9d3d3"))
    im.hl(X + T, 131 * T + 11, w - T, rgb("#6d7d8d"))
    # east and south rims seen from above, with the same rail
    im.rect(120 * T, 131 * T, T, 21 * T, rgb("#a69d98"))
    im.vl(120 * T, 131 * T, 21 * T, rgb("#cdc5bb"))
    im.rect(120 * T + 12, 131 * T, 4, 21 * T, rgb("#54505c"))
    im.vl(120 * T + 5, 131 * T, 21 * T, rgb("#c9d3d3"))
    im.vl(120 * T + 6, 131 * T, 21 * T, rgb("#475468"))
    im.rect(104 * T, 149 * T, 16 * T, 10, rgb("#a69d98"))
    im.hl(104 * T, 149 * T, 16 * T, rgb("#cdc5bb"))
    im.hl(104 * T, 149 * T + 9, 16 * T, rgb("#54505c"))
    im.hl(104 * T, 149 * T + 3, 16 * T, rgb("#c9d3d3"))
    im.hl(104 * T, 149 * T + 4, 16 * T, rgb("#475468"))


def contact(im: Img) -> None:
    """Baked occlusion where floors meet walls (as in mappaint.contact), in slices to keep memory small."""
    walk = CODE == C.FREE
    wall = np.isin(CODE, [C.CAP, C.FACE, C.GLASS])
    low = np.isin(CODE, [C.LOW, C.TALL]) & (FLOOR != "q")
    deep = rgb("#2a2138")
    step = 44
    for y0 in range(0, H, step):
        a0, a1 = max(0, y0 - 1), min(H, y0 + step)
        W_, L_, F_ = up(wall[a0:a1]), up(low[a0:a1]), up(walk[a0:a1])
        d = np.zeros(W_.shape, np.float32)
        for k in range(1, 9):
            for m, lim, amt in ((W_, 8, 0.36), (L_, 5, 0.26)):
                if k <= lim:
                    s = np.zeros_like(m)
                    s[k:] = m[:-k]
                    d = np.maximum(d, s * np.float32(amt * (1 - (k - 1) / lim)))
            if k <= 4:
                s = np.zeros_like(W_)
                s[:, k:] = W_[:, :-k]
                d = np.maximum(d, s * np.float32(0.24 * (1 - (k - 1) / 4)))
                s = np.zeros_like(W_)
                s[:, :-k] = W_[:, k:]
                d = np.maximum(d, s * np.float32(0.14 * (1 - (k - 1) / 4)))
        cut = (y0 - a0) * T
        im.blend_mask(0, y0 * T, (d * F_)[cut:], deep)


# --------------------------------------------------------------------------
# Sun and water
# --------------------------------------------------------------------------
SPR = {}


def sprite_size(n: str, v=None):
    if not SPR:
        for f in ("props", "place", "extras"):
            q = fair_out.find(f + ".json")
            if os.path.exists(q):
                for k, r in json.load(open(q, encoding="utf-8")).items():
                    if isinstance(r, list) and len(r) >= 6:
                        SPR.setdefault(k, r)
    return SPR.get(n) or SPR.get(f"{n}{v or 0}")


CROWN = {"royal_palm": (27, 9, 104, 140), "camphor": (40, 26, 34, 74), "pine": (17, 12, 24, 68), "palm": (24, 10, 74, 92)}
TALLS = {"dorm": 62, "teach": 62, "union": 48, "biz": 54, "ee": 54, "lib": 58, "sport": 48}
if D:
    TALLS.update(D.eastdress.TALLS)


def sun_mask(dx: float, dy: float, day: bool) -> np.ndarray:
    hgt = np.zeros((PH, PW), np.uint8)
    b_h = np.zeros((H, W), np.uint8)
    solid = np.isin(CODE, [C.CAP, C.FACE, C.GLASS])
    b_h[solid] = 36
    for b in C.BUILDINGS:
        q = (slice(b["y"], b["y"] + b["h"]), slice(b["x"], b["x"] + b["w"]))
        b_h[q] = TALLS[b["style"]]                         # the storeys above are there, even if we look into the ground floor
    b_h[:50, 205:325] = np.maximum(b_h[:50, 205:325], 30)
    b_h[:2, 325:] = np.maximum(b_h[:2, 325:], 30)
    b_h[:, EDGE:] = np.maximum(b_h[:, EDGE:], 30)
    for y0, y1 in OUT_EAST:
        b_h[y0:y1, EDGE:] = 0
    b_h[:47, 88:94] = 34
    b_h[(CODE == C.LOW) & (FLOOR != "q")] = 13
    b_h[(CODE == C.TALL)] = 30
    b_h[131:149, 103:121][solid[131:149, 103:121]] = 16    # parapet of the roof
    b_h[:, 6] = np.where(solid[:, 6], 24, b_h[:, 6])
    b_h[126, :] = 20
    hgt[:] = up(b_h)
    crowns, trunks = [], []
    for p in C.PROPS:
        if p["x"] < OW * T and p["y"] < OH * T:
            continue
        if p["s"] in CROWN:
            crowns.append(p)
        if not p["bw"] or p["s"] == "clothes_line":
            continue
        r = sprite_size(p["s"], p.get("v"))
        h = min(72, max(8, (r[3] - 6 - p["bh"]) if r else 16))
        x0, y0 = p["x"] - p["bw"] // 2, p["y"] - p["bh"]
        if p["s"] in CROWN or p["s"] in ("street_lamp", "floodlight", "net_post", "hoop_l", "hoop_r", "goal_big"):
            trunks.append((p["x"], p["y"], {"royal_palm": 118, "camphor": 40, "pine": 30, "palm": 80, "street_lamp": 60, "floodlight": 104}.get(p["s"], 44),
                           {"royal_palm": 5, "camphor": 7, "floodlight": 6}.get(p["s"], 2)))
            continue
        q = hgt[max(0, y0):p["y"], max(0, x0):x0 + p["bw"]]
        np.maximum(q, np.uint8(h), out=q)
    sh = np.zeros((PH, PW), bool)
    for z in range(1, 73):
        m = hgt >= z
        ox, oy = int(round(dx * z)), int(round(dy * z))
        xs, xd = slice(max(0, -ox), PW - max(0, ox)), slice(max(0, ox), PW - max(0, -ox))
        sh[oy:PH, xd] |= m[:PH - oy, xs]
    for x, y, h, w in trunks:
        for z in range(0, h):
            X, Y = int(x + dx * z), int(y - 3 + dy * z)
            sh[max(0, Y - 1):Y + 2, max(0, X - w // 2):X - w // 2 + w + 1] = True
    lit = np.where(sh, 0.0, 1.0).astype(np.float32)
    del sh, hgt
    holes = noise(PW // 2, PH // 2, 6, "leaf holes", 2)
    for p in crowns:
        rx, ry, z0, z1 = CROWN[p["s"]]
        z = (z0 + z1) / 2
        cx, cy = p["x"] + dx * z, p["y"] - 4 + dy * z
        lx, ly = abs(dx) * (z1 - z0) / 2 + rx, dy * (z1 - z0) / 2 + ry
        x0, x1, y0, y1 = max(0, int(cx - lx - 6)), min(PW, int(cx + lx + 6)), max(0, int(cy - ly - 6)), min(PH, int(cy + ly + 6))
        if x1 <= x0 or y1 <= y0:
            continue
        yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        ddx, ddy = (xx - cx) / lx, (yy - cy) / ly
        if p["s"] in ("royal_palm", "palm"):             # fronds
            a, d = np.arctan2(ddy, ddx), np.hypot(ddx, ddy)
            m = d < 0.34 + 0.66 * np.abs(np.cos(a * 4.5 + p["x"] % 7)) ** 1.5
        else:
            m = ddx ** 2 + ddy ** 2 + (N2[y0:y1, x0:x1] - 0.5) * 0.8 < 1
            hole = np.repeat(np.repeat(holes[y0 // 2:y1 // 2 + 1, x0 // 2:x1 // 2 + 1], 2, 0), 2, 1)[y0 % 2:y0 % 2 + y1 - y0, x0 % 2:x0 % 2 + x1 - x0]
            m &= hole < 0.62
        lit[y0:y1, x0:x1][m] = 0
    roofed = up((ROOF == 1) | (FLOOR == "d"))
    lit[roofed] = 0
    lit[up(CODE == C.CAP)] = 0.75 if day else 0.6
    lit[up(np.isin(CODE, [C.FACE, C.GLASS]) & (ROOF == 0))] = 0.55
    s = 0.6 if day else -0.6
    for ax, wx, wy, n in C.WINDOWS:                        # window light on the floors behind the fronts
        for k in range(0, n * T - 6, 16):
            for j in range(46):
                if j % 24 == 23:
                    continue
                y = wy * T - 4 - j
                x0 = wx * T + 4 + k + int((j + 6) * s)
                q = lit[y, x0:x0 + 13]
                ok = CODE[y // T, x0 // T:(x0 + 12) // T + 1]
                if (ok == C.FREE).all():
                    q[:] = np.maximum(q, 0.9 if j < 38 else 0.45)
    # high windows of the sports hall, west in the afternoon and east in the morning
    for i in range(4):
        for j in range(84):
            y = (9 + i * 5) * T + j
            a = int(j * 0.55)
            x0 = (122 * T + 8 + a) if day else (136 * T + 8 - a)
            for q in range(4):
                if j % 21 != 20:
                    lit[y, x0 + q * 17:x0 + q * 17 + 14] = 0.62
    return lit


def wet_mask() -> np.ndarray:
    n = noise(PW, PH, 46, "campus puddle", 3)
    m = np.clip((n - 0.53) * 9, 0, 1)
    open_ = (CODE == C.FREE) & (ROOF == 0)
    ok = up(np.isin(FLOOR, list("ycbrsai")) & open_)
    shrink = ok.copy()
    for k in (2, 4):
        for ox, oy in ((k, 0), (-k, 0), (0, k), (0, -k)):
            shrink &= np.roll(ok, (oy, ox), (0, 1))
    film = ok * np.float32(0.22)
    out = np.maximum(m * shrink, film)
    # water runs along kerbs before it finds a drain
    a = up((FLOOR == "a") & open_)
    for k in range(2, 6):
        rim = a & ~np.roll(a, k, 0)
        out[rim] = np.maximum(out[rim], np.clip(n[rim] * 1.5 - 0.15 - k * 0.02, 0, 1))
    return out


# --------------------------------------------------------------------------
# All of it
# --------------------------------------------------------------------------
def floor_of(words: str) -> str:
    n = [c for c in words if c.isdigit()]
    return n[0] + "F" if n else ("B1" if "地下" in words else "1F")


def paint() -> Img:
    im = Img(PW, PH, DARK)
    floors(im)
    stadium(im)
    pond(im)
    streets(im)
    forecourt(im)
    library_square(im)
    EP.ground(im)
    if D:
        for pts, r in D.TRODDEN:
            trodden(im, pts, r)
    edges(im)
    court(im)
    workshop(im)
    mats(im)
    if D:
        for k, x, y, *a in D.FLOORART:
            FLOOR_ART[k](im, int(x * T), int(y * T), *(int(v) if isinstance(v, float) else v for v in a))
    contact(im)
    surroundings(im)
    stands(im)
    boundary(im)
    ways_out(im)
    for x0, x1, y, s, out in WL.runs():
        a = WL.face_art(x0 * T, y * T, (x1 - x0) * T, s)
        WL.lay(im, x0 * T, y * T, a)
        if out:
            b, _ = WL.home_of(x0, y)
            if b:
                WL.pilasters(im, x0, x1, y, s, b)
    for r in C.REGIONS[1:]:
        WL.upper_front(im, r)
    WL.fronts(im)
    for r in C.REGIONS[1:]:
        WL.drop(im, r)
    WL.caps(im)
    WL.low_wall(im, 6, 47, 86)
    WL.low_wall(im, 6, 91, 127)
    roof_terrace(im)
    if D:
        for k, x, y, *a in D.WALLART:
            getattr(WL, k)(im, int(x * T), int(y * T), *(int(v) if isinstance(v, float) else v for v in a))
    for s in C.STAIRS:
        t = {"teach": "#cbb48f", "biz": "#c4beb8", "ee": "#a9b3b5", "lib": "#a8785a"}.get(s["id"].split("_")[0], "#c9bda6")
        WL.stairs_up(im, s["a"][0], s["a"][1], t)
        WL.stairs_down(im, s["b"][0], s["b"][1], t)
    ends = [(*s[e], floor_of(s[k]), e == "a") for s in C.STAIRS for e, k in (("a", "up"), ("b", "down"))]
    for x, y, words, up in ends:
        near = [q for q in ends if q[1] == y and 0 < abs(q[0] - x) < 6 * T]                 # two flights side by side share the space between them
        WL.stair_plate(im, x, y, words, up, near[0][0] if near else None)
    for q in C.SIGNS:
        if q.get("painted", True):
            WL.letters(im, q)
    return im


def paste_old(im: Img, suns: dict, wet: np.ndarray) -> None:
    """The quad as it was, except for the tiles of GAP."""
    old, old_suns, old_wet = MP.paint()
    x0, y0, w, h = (v * T for v in GAP)
    keep = im.a[y0:y0 + h, x0:x0 + w].copy()
    im.a[:OH * T, :OW * T] = old.a
    im.a[y0:y0 + h, x0:x0 + w] = keep
    gate_out(im)
    for k, s in old_suns.items():
        part = suns[k][y0:y0 + h, x0:x0 + w].copy()
        suns[k][:OH * T, :OW * T] = s
        suns[k][y0:y0 + h, x0:x0 + w] = part
    part = wet[y0:y0 + h, x0:x0 + w].copy()
    wet[:OH * T, :OW * T] = old_wet
    wet[y0:y0 + h, x0:x0 + w] = part


def east_street(im: Img, wet: np.ndarray) -> None:
    """The street outside the east gate, up to the edge of the map, where it is lost in the dark. Goes over the old picture."""
    X0, X1, Y1 = 82 * T, 92 * T, 14 * T
    p = Pad(X0, 0, X1 - X0, Y1 + 8)
    im.a[p.cut][..., :3] = np.clip(F.city(p), 0, 255).astype(np.uint8)
    p = Pad(88 * T, Y1, 4 * T, 8)
    im.a[p.cut][..., :3] = np.clip(F.city(p), 0, 255).astype(np.uint8)
    im.rect(X0, 0, 13, Y1 + 20, rgb("#a79d92"))                    # pavement along the wall of the school
    for y in range(0, Y1 + 20, 12):
        im.hl(X0, y, 13, rgb("#847b7b"))
    im.vl(X0 + 12, 0, Y1 + 20, rgb("#cdc3b2"))
    im.vl(X0 + 13, 0, Y1 + 20, rgb("#4a4656"))
    im.rect(X1, 0, 16, Y1 + 6, rgb("#aba196"))                     # and along the houses that are no longer there
    for y in range(0, Y1 + 6, 12):
        im.hl(X1, y, 16, rgb("#847b7b"))
    im.vl(X1, 0, Y1 + 6, rgb("#cdc3b2"))
    im.vl(X1 - 1, 0, Y1 + 6, rgb("#4a4656"))
    for x in (85.1, 88.9):
        im.blend(int(x * T), 0, 7, 24 * T, rgb("#454252"), 0.22)
    for y in range(2, 23 * T, 26):
        im.rect(int(87.1 * T), y, 3, 14, rgb("#c9a24a"))
    for i in range(40):                                            # the town beyond, where nothing burns any more
        im.blend(X0, i, X1 - X0 + 16, 1, rgb("#0d0b14"), 0.92 * (1 - i / 40.0))
    wet[:Y1 + 8, X0:X1] = np.maximum(wet[:Y1 + 8, X0:X1], 0.55)


def save(name: str, a: np.ndarray, mode: str) -> None:
    Image.fromarray(a, mode).save(os.path.join(ART, name), compress_level=9)


def build() -> None:
    im = paint()
    suns = {"day": sun_mask(0.9, 0.5, True), "dawn": sun_mask(-1.25, 0.42, False)}
    wet = wet_mask()
    street = {k: s[:28 * T, 82 * T:93 * T].copy() for k, s in suns.items()}
    paste_old(im, suns, wet)
    east_street(im, wet)
    for k, s in street.items():
        suns[k][:28 * T, 82 * T:93 * T] = s
    save("ground.png", im.a[:, :, :3].copy(), "RGB")
    for k, s in suns.items():
        save(f"sun_{k}.png", (np.clip(s, 0, 1) * 255).astype(np.uint8), "L")
    save("wet.png", (np.clip(wet, 0, 1) * 255).astype(np.uint8), "L")
    write_json("map.json", {**C.export(), **(D.fair_keys() if D else {})})


# --------------------------------------------------------------------------
# Painted flat things that campusdress.py lays out. X, Y px
# --------------------------------------------------------------------------
def papers(im, X, Y, n=6, spread=20, tag=""):
    r = rng(f"papers{X},{Y}{tag}")
    for _ in range(n):
        x, y = X + int(r.normal(0, spread)), Y + int(r.normal(0, spread * 0.6))
        c = [rgb("#e8ddc7"), rgb("#f1e8d2"), rgb("#d9cdb4")][int(r.integers(0, 3))]
        w, h = (6, 4) if r.random() < 0.6 else (4, 5)
        if CODE[min(H - 1, (y + h) // T), min(W - 1, (x + w) // T)] != C.FREE or CODE[y // T, x // T] != C.FREE:
            continue
        im.rect(x, y, w, h, c)
        im.hl(x + 1, y + 1, w - 3, shade(c, -0.35))
        im.hl(x + 1, y + 3, w - 2, shade(c, -0.30))
        im.hl(x, y + h, w, shade(rgb("#51475a"), 0))


def confetti(im, X, Y, w, h, n=60):
    r = rng(f"confetti{X},{Y}")
    cols = [rgb(c) for c in ("#e56a58", "#fad676", "#86b7ce", "#f8f1de", "#a6d3ae")]
    for _ in range(n):
        x, y = X + int(r.integers(0, w)), Y + int(r.integers(0, h))
        if CODE[y // T, x // T] == C.FREE:
            im.put(x, y, cols[int(r.integers(0, 5))])
            if r.random() < 0.4:
                im.put(x + 1, y, cols[int(r.integers(0, 5))])


def leaves(im, X, Y, w, h, n=40):
    r = rng(f"leaves{X},{Y}")
    for _ in range(n):
        x, y = X + int(r.integers(0, w)), Y + int(r.integers(0, h))
        if CODE[min(H - 1, y // T), min(W - 1, x // T)] == C.FREE and ROOF[y // T, x // T] == 0:
            c = [rgb("#c98236"), rgb("#8fb955"), rgb("#a34340"), rgb("#b98a5c")][int(r.integers(0, 4))]
            im.put(x, y, c)
            im.put(x + 1, y, shade(c, -0.2))


def rug(im, X, Y, w, h, c="#7c3340", c2="#d6a870"):
    a, b = rgb(c), rgb(c2)
    im.rect(X, Y, w, h, a)
    im.frame(X + 2, Y + 2, w - 4, h - 4, b)
    im.frame(X + 5, Y + 5, w - 10, h - 10, shade(a, -0.3))
    for x in range(X + 10, X + w - 10, 12):
        for y in range(Y + 10, Y + h - 8, 10):
            im.put(x, y, b)
            im.put(x + 1, y, shade(b, -0.2))
            im.put(x, y + 1, shade(b, -0.2))
    for y in range(Y, Y + h, 2):
        im.put(X - 1, y, rgb("#e8ddc7"))
        im.put(X + w, y, rgb("#e8ddc7"))
    im.hl(X, Y + h, w, rgb("#2a2138"))


def border(im, X, Y, w, h, c="#c9a86a"):
    """Woven border of a fitted carpet."""
    a = rgb(c)
    for k, q in ((5, 0.55), (7, 0.35), (11, 0.5)):
        for r_ in ((X + k, Y + k, w - 2 * k, 1), (X + k, Y + h - k - 1, w - 2 * k, 1), (X + k, Y + k, 1, h - 2 * k), (X + w - k - 1, Y + k, 1, h - 2 * k)):
            im.blend(*r_, a, q)


def spill(im, X, Y, c="#7a4a34", r=8):
    p = Pad(X - r * 2, Y - r, r * 4, r * 2)
    v = np.hypot((p.X - X) / 1.6, p.Y - Y) / r + (p.n2 - 0.5) * 1.1
    m = v < 0.62
    q = im.a[p.cut]
    q[m, :3] = (q[m, :3] * 0.45 + np.array(rgb(c)) * 0.55).astype(np.uint8)


def splats(im, X, Y, w, h, n=40):
    """Paint dropped on the floor of the art room."""
    r = rng(f"splats{X},{Y}")
    cols = [rgb(c) for c in ("#c43c40", "#345783", "#ecb44a", "#5a9149", "#f8f1de", "#6b5494", "#372f40")]
    for _ in range(n):
        x, y, c = X + int(r.integers(0, w)), Y + int(r.integers(0, h)), cols[int(r.integers(0, 7))]
        k = int(r.integers(1, 4))
        im.rect(x, y, k, max(1, k - 1), c)
        if r.random() < 0.3:
            im.put(x + k + 1, y + 1, c)


def cable(im, X, Y, pts, c="#372f40"):
    x, y = X, Y
    for dx, dy in pts:
        x1, y1 = x + int(dx * T), y + int(dy * T)
        im.line(x, y + 1, x1, y1 + 1, rgb("#8f8478") if c != "#372f40" else rgb("#776d70"))
        im.line(x, y, x1, y1, rgb(c))
        x, y = x1, y1


def footprints(im, X, Y, dx, dy, n=9, c="#6b5f5a"):
    for i in range(n):
        x, y = X + int(dx * i), Y + int(dy * i)
        s = 3 if i % 2 else -3
        ox, oy = (0, s) if abs(dx) > abs(dy) else (s, 0)
        im.blend(x + ox, y + oy, 5 if ox == 0 else 3, 3 if ox == 0 else 5, rgb(c), 0.35)


def tape(im, X, Y, w, h, c="#e0b23f"):
    for x in range(X, X + w, 1):
        if ((x - X) // 4) % 2 == 0:
            im.put(x, Y, rgb(c)), im.put(x, Y + h, rgb(c))
    for y in range(Y, Y + h, 1):
        if ((y - Y) // 4) % 2 == 0:
            im.put(X, y, rgb(c)), im.put(X + w, y, rgb(c))


def floor_arrow(im, X, Y, d):
    MP.arrow(im, X / T, Y / T, d)


def slab_path(im, X, Y, pts):
    """Stepping stones over a lawn. pts: offsets in tiles."""
    r = rng(f"steps{X},{Y}")
    for i, (dx, dy) in enumerate(pts):
        x, y = X + int(dx * T), Y + int(dy * T)
        w, h = int(r.integers(13, 18)), int(r.integers(9, 12))
        c = lerp_c(rgb("#a39b95"), rgb("#bcb2a6"), float(r.random()))
        for j in range(h):
            ins = 2 if j in (0, h - 1) else (1 if j in (1, h - 2) else 0)
            im.hl(x - w // 2 + ins, y - h // 2 + j, w - 2 * ins, shade(c, 0.18 if j < 2 else (-0.22 if j > h - 3 else 0)))
        im.hl(x - w // 2 + 2, y + h - h // 2, w - 4, rgb("#2f5a38"))


def tactile(im, X, Y, w, h):
    walkway(im, X // T, Y // T, w, h)


def grating(im, X, Y, w, h=6):
    drain(im, X, Y, w, h)


def bays(im, X, Y, n, step, h):
    """Lines of a car park, n places side by side."""
    for i in range(n + 1):
        mark(im, X + i * step, Y, 2, h, WHITE, 0.30, "a")
    mark(im, X, Y, n * step + 2, 2, WHITE, 0.30, "a")


def chalk(im, X, Y, w, h):
    """A field for a game, strewn on the lawn or drawn on paving."""
    for x, y, a, b in ((X, Y, w, 2), (X, Y + h, w + 2, 2), (X, Y, 2, h), (X + w, Y, 2, h)):
        mark(im, x, y, a, b, WHITE, 0.24)


def flowers(im, X, Y, w, h, kind=0):
    """Low flowers in the grass."""
    r = rng(f"flowers{X},{Y}")
    cols = ([rgb("#f7a38a"), rgb("#e56a58"), rgb("#f8f1de")], [rgb("#fad676"), rgb("#f8f1de"), rgb("#ecb44a")], [rgb("#c9b4da"), rgb("#9a81bb"), rgb("#f8f1de")])[kind % 3]
    for _ in range(w * h // 34):
        x, y = X + int(r.integers(0, w)), Y + int(r.integers(0, h))
        im.put(x, y + 1, rgb("#2f5a38"))
        im.put(x, y, cols[int(r.integers(0, 3))])
        if r.random() < 0.5:
            im.put(x + 1, y, cols[int(r.integers(0, 3))])


def ball_court(im, X, Y, w, h):
    """Basketball in the open: lines drawn once with a brush, worn where they play."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    k, y, m = np.minimum(xx, w - 1 - xx), yy - (h - 1) / 2, np.abs(xx - (w - 1) / 2)
    r, f = np.hypot(k - 20, y), np.hypot(k - 78, y)
    mark_mask(im, X, Y, (k < 78) & (np.abs(y) < 30), rgb("#3f5f86"), 0.10, 0.62)
    line = (k < 2) | (np.abs(y) > (h - 1) / 2 - 2) | (m < 1) | (np.abs(np.hypot(m, y) - 28) < 1) | ((k < 79) & (np.abs(np.abs(y) - 30) < 1)) | ((np.abs(k - 78) < 1) & (np.abs(y) < 30))
    line |= ((np.abs(f - 26) < 1) & (k > 78)) | ((np.abs(r - 98) < 1) & (k > 20)) | ((k < 20) & (np.abs(np.abs(y) - 98) < 1))
    mark_mask(im, X, Y, line, WHITE, 0.22)


FLOOR_ART = dict(papers=papers, confetti=confetti, leaves=leaves, rug=rug, border=border, spill=spill, splats=splats, cable=cable, footprints=footprints,
                 tape=tape, floor_arrow=floor_arrow, slab_path=slab_path, tactile=tactile, grating=grating, flowers=flowers, bays=bays, chalk=chalk, ball_court=ball_court)


# --------------------------------------------------------------------------
# Looking at it
# --------------------------------------------------------------------------
def mock(out: str, x: float, y: float, w: float, h: float, scale: int = 1, light: str = "day") -> None:
    """Crop (tiles) of the written picture with furniture and leaves of doors, lit like the afternoon. For review only."""
    X, Y, w, h = int(x * T), int(y * T), int(w * T), int(h * T)
    g = Image.open(os.path.join(ART, "ground.png")).crop((X, Y, X + w, Y + h)).convert("RGBA")
    sheets = {}
    for f, png in (("props", "props"), ("place", "place"), ("extras", "extra")):
        q = os.path.join(DATA, f + ".json")
        if os.path.exists(q):
            sheet = Image.open(os.path.join(ART, png + ".png")).convert("RGBA")
            for k, r in json.load(open(q, encoding="utf-8")).items():
                if isinstance(r, list) and len(r) >= 6 and k not in sheets:
                    sheets[k] = (sheet, r)
    things = []
    for p in C.PROPS:
        n = p["s"] if p["s"] in sheets else p["s"] + str(p.get("v", 0))
        flat = p["s"].startswith(("blood_", "papers_", "lotus_")) or p["s"] in ("drag_mark", "glass_bits")
        things.append((-1 if flat else p["y"], n, p["x"], p["y"], p))
        if p["s"] + "_top" in sheets:
            things.append((p["y"] + 9000, p["s"] + "_top", p["x"], p["y"], p))
    for d in C.DOORS:
        r = d["rect"]
        n = f"door_{d['kind']}_{d['axis']}" + ("2" if d["axis"] == "h" and d["size"] == 2 else "")
        if d["kind"] == "curtain":
            things.append((r[1] + r[3], "bay_drape_open" if d["open"] else "bay_drape", r[0] + r[2] // 2, r[1] + r[3], None))
            continue
        if not d["open"] and n in sheets:
            things.append((r[1] + r[3], n, r[0] + r[2] // 2, r[1] + r[3], None))
        if d["axis"] == "h" and f"lintel_h{d['size']}" in sheets:
            things.append(((d["y"] + 3) * T, f"lintel_h{d['size']}", r[0] + r[2] // 2, (d["y"] + 3) * T - 32, None))
    for _, n, px_, py_, p in sorted(things, key=lambda q: (q[0], q[1], q[2])):
        if n in sheets:
            sheet, r = sheets[n]
            q = (px_ - r[4] - X, py_ - r[5] - Y)
            if q[0] < w and q[1] < h and q[0] + r[2] > 0 and q[1] + r[3] > 0:
                g.alpha_composite(sheet.crop((r[0], r[1], r[0] + r[2], r[1] + r[3])), (max(0, q[0]), max(0, q[1])), (max(0, -q[0]), max(0, -q[1])))
        elif p and p["bw"]:
            b = Image.new("RGBA", (p["bw"], p["bh"] + 14), (200, 60, 160, 160))
            if 0 <= px_ - p["bw"] // 2 - X < w and 0 <= py_ - p["bh"] - 14 - Y < h:
                g.alpha_composite(b, (px_ - p["bw"] // 2 - X, py_ - p["bh"] - 14 - Y))
    for q in C.SIGNS:                         # names cut into stones: the view writes them, here only for the picture
        if not q["painted"] and 0 < q["x"] - X < w and 0 < q["y"] - Y < h:
            t = Img(w, h)
            text(t, q["text"], q["x"] - X - text_width(q["text"], 12, 0) // 2, q["y"] - Y - 6, rgb("#332b30"), 12, 0)
            g.alpha_composite(Image.fromarray(t.a, "RGBA"))
    a = np.asarray(g.convert("RGB"), np.float32)
    sun = np.asarray(Image.open(os.path.join(ART, f"sun_{light}.png")).crop((X, Y, X + w, Y + h)), np.float32)[..., None] / 255
    roof = up(ROOF[Y // T:(Y + h) // T + 1, X // T:(X + w) // T + 1])[Y % T:Y % T + h, X % T:X % T + w][..., None]
    sky = np.where(roof == 1, np.array([0.80, 0.79, 0.82]), np.array([0.62, 0.62, 0.78]))         # rooms with their lamps on
    a = a * (sky + np.array([0.48, 0.42, 0.20]) * sun)
    o = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")
    if scale != 1:
        o = o.resize((w * scale, h * scale), Image.NEAREST)
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    o.save(out)


if __name__ == "__main__":
    if "--mock" in sys.argv:
        i = sys.argv.index("--mock")
        v = [float(q) for q in sys.argv[i + 2:i + 7]]
        mock(sys.argv[i + 1], *v[:4], int(v[4]) if len(v) > 4 else 1)
    else:
        build()
