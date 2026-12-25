"""Paints the campus and exports the matching gameplay data.

Outputs (all 1408x800, one texel per world pixel):
  ground.png    albedo with walls, decals and contact shading
  sun_day.png   direct sunlight at 16:30, sun_dawn.png direct sunlight at 06:40
  wet.png       where rain collects
  map.json      cells, doors, props, tables, items, zones, anchors
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import mapdef as M  # noqa: E402
import props as PR  # noqa: E402
from px import ART, INK, Img, dither, fbm, lerp_c, preview, ramp, rgb, rng, shade, text, text_width, write_json  # noqa: E402

T, W, H = M.T, M.W, M.H
PW, PH = W * T, H * T
YY, XX = np.mgrid[0:PH, 0:PW]
CODE = np.array(M.grid)
FLOOR = np.array(M.floor)
ROOF = np.array(M.roof)


def up(m: np.ndarray) -> np.ndarray:
    return np.repeat(np.repeat(m, T, 0), T, 1)


def hsh(ix, iy, seed=0):
    v = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263 + seed * 974634777) & 0xFFFFFFFF
    v = ((v ^ (v >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((v ^ (v >> 16)) & 0xFFFF) / 65535.0


def pick(level, cols):
    """level 0..1 -> palette colour array."""
    c = np.array(cols, np.float32)
    return c[np.clip((level * len(cols)).astype(int), 0, len(cols) - 1)]


N1, N2, N3 = fbm(PW, PH, 40, "big", 3), fbm(PW, PH, 14, "mid", 3), rng("fine").random((PH, PW)).astype(np.float32)


# --------------------------------------------------------------------------
# Floor materials
# --------------------------------------------------------------------------
def terrazzo(c1="#b7a892", c2="#c6b79f"):
    a, b = rgb(c1), rgb(c2)
    t = pick(np.clip(N1 * 0.8 + N3 * 0.2, 0, 0.999), [a, lerp_c(a, b, 0.5), b, shade(b, 0.12)])
    s = N3
    t[s < 0.045] = rgb("#857a72")
    t[(s > 0.955)] = rgb("#ddd1b8")
    t[(s > 0.49) & (s < 0.505)] = rgb("#8b9d8a")
    t[(s > 0.52) & (s < 0.532)] = rgb("#a97663")
    line = (XX % 48 == 0) | ((YY + 8) % 40 == 0)
    t[line] = rgb("#968a79")
    t[(XX % 48 == 1) & ~line] = t[(XX % 48 == 1) & ~line] * 0.35 + np.array(rgb("#d9ccb1")) * 0.65
    return t


def courtyard():
    px, py = XX % 64, YY % 64
    band = (px < 8) | (py < 8)
    ix, iy = XX // 8, YY // 8
    g = [rgb("#4f9680"), rgb("#5fa78c"), rgb("#73b999"), rgb("#5a9e8a")]
    tile = pick(hsh(ix, iy, 3) * 0.999, g)
    lx, ly = XX % 8, YY % 8
    tile[(lx == 7) | (ly == 7)] = rgb("#3b7566")
    tile[((lx == 1) & (ly == 1)) | ((lx == 2) & (ly == 1)) | ((lx == 1) & (ly == 2))] = rgb("#b9e6c9")
    qx, qy = (px - 8) // 14, (py - 8) // 14
    r = hsh(XX // 64 * 5 + qx, YY // 64 * 5 + qy, 11)
    pav = pick(np.clip(r * 0.8 + N2 * 0.2, 0, 0.999), [rgb("#c3b496"), rgb("#cdbf9f"), rgb("#d6c9aa"), rgb("#c9b99d")])
    mx, my = (px - 8) % 14, (py - 8) % 14
    pav[(mx == 13) | (my == 13)] = rgb("#9f9278")
    pav[(my == 0) & (mx < 13)] = pav[(my == 0) & (mx < 13)] * 0.5 + np.array(rgb("#efe5c8")) * 0.5
    pav[N3 < 0.025] = rgb("#a89a80")
    out = np.where(band[..., None], tile, pav)
    moss = (N2 > 0.70) & (N3 > 0.55) & ((mx >= 12) | (my >= 12))
    out[moss & ~band] = rgb("#8a9a68")
    return out


def concrete(c1="#8e868a", c2="#a0979a", slab=48):
    a, b = rgb(c1), rgb(c2)
    t = pick(np.clip(N1 * 0.7 + N2 * 0.3, 0, 0.999), [shade(a, -0.07), a, lerp_c(a, b, 0.5), b])
    t[N3 < 0.05] = shade(a, -0.16)
    t[N3 > 0.965] = shade(b, 0.2)
    if slab:
        ln = (XX % slab == 0) | (YY % slab == 0)
        t[ln] = shade(a, -0.24)
        t[(XX % slab == 1) | (YY % slab == 1)] = np.array(shade(b, 0.10))
    return t


def track():
    base = pick(np.clip(N2 * 0.45 + N3 * 0.55, 0, 0.999), [rgb("#9c3d3b"), rgb("#ab4640"), rgb("#b54e45"), rgb("#bd584b"), rgb("#ad4841")])
    base[N3 > 0.985] = rgb("#dd8566")
    white = np.array(rgb("#efe2cc"), np.float32)
    worn = N3 * 0.6 + N2 * 0.4
    y0, x0l, x1r = 34 * T, 24 * T, 62 * T
    lane = np.zeros((PH, PW), bool)
    outer = np.zeros((PH, PW), bool)
    top = (XX >= x0l) & (XX < x1r)
    d = np.where(top, 39 * T - YY, 0).astype(np.float32)
    left, right = XX < x0l, XX >= x1r
    corner_y = YY < 39 * T
    d = np.where(left & ~corner_y, x0l - XX, d)
    d = np.where(right & ~corner_y, XX - x1r, d)
    rl = np.sqrt((x0l - XX) ** 2.0 + (39 * T - YY) ** 2.0)
    rr = np.sqrt((XX - x1r) ** 2.0 + (39 * T - YY) ** 2.0)
    d = np.where(left & corner_y, rl, d)
    d = np.where(right & corner_y, rr, d)
    m = np.mod(d, 16.0)
    lane = (m < 1.6) & (d > 0.5) & (d < 81)
    base[lane & (worn > 0.27)] = white
    outer = d > 81
    out = np.where(outer[..., None], concrete(), base)
    # finish line in front of the stage
    fx = 55 * T
    chk = (XX >= fx) & (XX < fx + 8) & (YY >= y0) & (YY < 39 * T)
    out[chk & (((XX - fx) // 4 + YY // 4) % 2 == 0) & (worn > 0.2)] = white
    out[chk & (((XX - fx) // 4 + YY // 4) % 2 == 1)] = rgb("#3a3144")
    return out


def grass():
    g = [rgb("#3f6e3d"), rgb("#4c7f42"), rgb("#5b9048"), rgb("#6c9f4e"), rgb("#83b057")]
    v = np.clip(N1 * 0.55 + N2 * 0.35 + (N3 - 0.5) * 0.22 + 0.05, 0, 0.999)
    t = pick(v, g)
    blade = (hsh(XX, YY // 3, 5) > 0.93)
    t[blade] = t[blade] * 0.55 + np.array(rgb("#a9cc6d")) * 0.45
    t[hsh(XX, YY // 2, 9) < 0.05] = rgb("#36603a")
    bare = N1 * 0.6 + fbm(PW, PH, 24, "bare", 2) * 0.4
    t[bare > 0.67] = pick(np.clip(N3, 0, 0.999), [rgb("#a08a5f"), rgb("#ad976a"), rgb("#96805a")])[bare > 0.67]
    f = hsh(XX, YY, 21)
    t[f > 0.9988] = rgb("#f8f1de")
    t[(f > 0.9980) & (f < 0.9983)] = rgb("#fad676")
    return t


def planks(c="#8f6448"):
    b = rgb(c)
    row = YY // 7
    off = (hsh(row, row * 0, 7) * 60).astype(int)
    seg = (XX + off) // 52
    r = hsh(seg, row, 13)
    t = pick(np.clip(r * 0.7 + N2 * 0.3, 0, 0.999), [shade(b, -0.12), b, shade(b, 0.09), shade(b, 0.03)])
    t[YY % 7 == 6] = shade(b, -0.38)
    t[(XX + off) % 52 == 0] = shade(b, -0.34)
    t[(YY % 7 == 0)] = t[(YY % 7 == 0)] * 0.7 + np.array(shade(b, 0.3)) * 0.3
    grain = hsh(XX // 9, YY, 17) > 0.90
    t[grain] = shade(b, -0.17)
    return t


def checker(c1, c2, size=16, line=None):
    a, b = rgb(c1), rgb(c2)
    k = ((XX // size + YY // size) % 2 == 0)
    t = np.where(k[..., None], np.array(a, np.float32), np.array(b, np.float32))
    t = t * (0.95 + 0.09 * np.floor(N2 * 4)[..., None] / 3)
    ln = (XX % size == size - 1) | (YY % size == size - 1)
    t[ln] = line if line is not None else shade(b, -0.16)
    t[N3 < 0.012] = shade(b, -0.26)
    return t


def foliage():
    t = pick(np.clip(N2 * 0.6 + N3 * 0.25 + 0.05, 0, 0.999), [rgb("#152a2e"), rgb("#1c3a36"), rgb("#264c3c"), rgb("#356b40")])
    lobes = np.sin(XX * 0.33 + N1 * 20) + np.sin(YY * 0.41 + N1 * 17)
    t[lobes > 1.15] = rgb("#4a8045")
    t[lobes < -1.2] = rgb("#10222a")
    return t


def compose_floor() -> np.ndarray:
    fl = up(FLOOR)
    out = np.tile(np.array(rgb("#15121c"), np.float32), (PH, PW, 1))
    table = {
        "t": terrazzo(), "y": courtyard(), "c": concrete(), "b": concrete("#9a9298", "#aca3a4", 32), "r": track(), "g": grass(),
        "w": planks(), "k": checker("#c4b08c", "#b8a380", 16), "n": checker("#cfe0d2", "#c0d5c8", 16), "p": checker("#dcd6c6", "#a9c0cc", 8),
        "e": concrete("#928a86", "#a29a92", 40), "s": concrete("#5d5a68", "#6a6674", 0), "d": terrazzo("#8f8478", "#9d9183"),
    }
    for k, tex in table.items():
        m = fl == k
        out[m] = tex[m]
    m = (fl == "x") & np.isin(up(CODE), [M.VOID])
    out[m] = foliage()[m]
    return out


# --------------------------------------------------------------------------
# Walls
# --------------------------------------------------------------------------
def style_at(x: int, y: int) -> str:
    if 2 <= x <= 17 and 21 <= y <= 29:
        return "coop_in"
    if 2 <= x <= 17 and 30 <= y <= 33:
        return "coop"
    if 68 <= x <= 81 and 25 <= y <= 38:
        return "metal"
    if y <= 2 and 61 <= x <= 81:
        return "clinic"
    if y <= 2 and x <= 21:
        return "class"
    if 14 <= y <= 17:
        return "ext"
    return "corr"


def face(im: Img, x: int, y: int, st: str) -> None:
    """One tile column of wall face, 32 px tall, at pixel (x, y)."""
    r = rng(f"face{x},{y}")
    P = ramp("plaster")
    if st == "metal":
        c = rgb("#7d95a0")
        im.rect(x, y, 16, 32, c)
        for i in range(0, 16, 4):
            im.vl(x + i, y, 32, shade(c, 0.22))
            im.vl(x + i + 2, y, 32, shade(c, -0.18))
        im.hl(x, y + 24, 16, shade(c, -0.3))
        for _ in range(3):
            im.vl(x + int(r.integers(0, 16)), y + int(r.integers(0, 14)), int(r.integers(4, 14)), rgb("#a97663"))
    else:
        top = {"corr": P[3], "class": rgb("#e6dfc4"), "clinic": rgb("#e9efe0"), "ext": rgb("#d9ccb2"), "coop": rgb("#e8d9ba"), "coop_in": rgb("#e4dfcf")}[st]
        low = {"corr": rgb("#5fa78c"), "class": rgb("#7db49a"), "clinic": rgb("#8fcbb5"), "ext": rgb("#4f8f7c"), "coop": rgb("#b9574a"), "coop_in": rgb("#8fb3c4")}[st]
        im.rect(x, y, 16, 32, top)
        im.hl(x, y, 16, shade(top, -0.30))
        im.hl(x, y + 1, 16, shade(top, -0.16))
        for _ in range(2):
            sx = x + int(r.integers(0, 16))
            im.vl(sx, y + 2, int(r.integers(3, 12)), shade(top, -0.10))
        im.rect(x, y + 18, 16, 14, low)
        im.hl(x, y + 17, 16, shade(low, -0.35))
        im.hl(x, y + 18, 16, shade(low, 0.35))
        for j in range(19, 31, 4):
            im.hl(x, y + j + 3, 16, shade(low, -0.24))
            for i in range(0, 16, 4):
                im.vl(x + (i + (2 if ((j - 19) // 4) % 2 else 0)) % 16, y + j, 3, shade(low, -0.20))
                if r.random() < 0.30:
                    im.put(x + (i + 1) % 16, y + j, shade(low, 0.45))
    im.hl(x, y + 31, 16, shade(INK, 0.06))


def window(im: Img, x: int, y: int, n: int, st: str) -> None:
    """Aluminium sash across n tiles, painted over a finished face."""
    fr, fr2, gl, gl2 = rgb("#aeb9bd"), rgb("#6d7d8d"), rgb("#35506b"), rgb("#4d7189")
    w = n * 16 - 6
    x0 = x + 3
    im.rect(x0, y + 4, w, 14, fr)
    im.hl(x0, y + 17, w, fr2)
    im.rect(x0 - 1, y + 18, w + 2, 2, rgb("#cdc1b1"))
    k = 0
    cx = x0 + 1
    while cx < x0 + w - 2:
        pw = min(14, x0 + w - 1 - cx)
        im.rect(cx, y + 5, pw, 12, gl)
        for i in range(0, 5):
            im.line(cx + 2 + i, y + 16, min(cx + pw - 1, cx + 7 + i), y + 6 + (0 if i < 3 else 1), gl2 if i < 4 else gl) if pw > 9 else None
        im.vl(cx, y + 5, 12, shade(gl, -0.25))
        cx += pw + 2
        k += 1


def cap_cells(im: Img) -> None:
    top, hi, lo = rgb("#625969"), rgb("#8f848c"), rgb("#3b3344")
    solid = np.isin(CODE, [M.CAP])
    glass_cap = (CODE == M.GLASS)
    for y in range(H):
        for x in range(W):
            is_cap = solid[y, x]
            gtop = glass_cap[y, x] and y + 1 < H and CODE[y + 1, x] == M.GLASS and (y == 0 or CODE[y - 1, x] != M.GLASS)
            vert = glass_cap[y, x] and CODE[y, x - 1] != M.GLASS and CODE[y, x + 1] != M.GLASS and x == 21
            if not (is_cap or gtop or vert):
                continue
            X, Y = x * T, y * T
            im.rect(X, Y, T, T, top)
            r = rng(f"cap{x},{y}")
            for _ in range(3):
                im.put(X + int(r.integers(0, 16)), Y + int(r.integers(0, 16)), shade(top, 0.10))

            def same(xx, yy):
                if not (0 <= xx < W and 0 <= yy < H):
                    return True
                if solid[yy, xx]:
                    return True
                return glass_cap[yy, xx] and (yy == y or xx == x) and not (yy > y and not vert)
            if not same(x, y - 1):
                im.rect(X, Y, T, 2, hi)
            if not same(x - 1, y):
                im.vl(X, Y, T, hi)
            if not same(x + 1, y):
                im.rect(X + 14, Y, 2, T, lo)
            if not same(x, y + 1):
                im.rect(X, Y + 13, T, 3, lo)
            if gtop:
                im.rect(X, Y + 5, T, 5, rgb("#4d7189"))
                im.hl(X, Y + 5, T, rgb("#86b7ce"))
            if vert:
                im.rect(X + 5, Y, 6, T, rgb("#4d7189"))
                im.vl(X + 5, Y, T, rgb("#86b7ce"))


def paint_walls(im: Img) -> None:
    for y in range(H - 1):
        for x in range(W):
            c = CODE[y, x]
            upper_face = c == M.FACE and CODE[y + 1, x] == M.FACE and (y == 0 or CODE[y - 1, x] != M.FACE)
            upper_glass = c == M.GLASS and y > 0 and CODE[y - 1, x] == M.GLASS and y + 1 < H and CODE[y + 1, x] == M.GLASS and x != 21
            if upper_face or upper_glass:
                face(im, x * T, y * T, style_at(x, y))
    cap_cells(im)
    for ax, wx, wy, n in M.WINDOWS:
        if ax == "h":
            window(im, wx * T, (wy + 1) * T, n, style_at(wx, wy + 1))


# --------------------------------------------------------------------------
# Low structures
# --------------------------------------------------------------------------
def parapet(im: Img, x0: int, x1: int, y: int) -> None:
    X, Y, w = x0 * T, y * T, (x1 - x0) * T
    P = ramp("plaster")
    im.rect(X, Y, w, 6, P[3])
    im.hl(X, Y, w, P[4])
    im.hl(X, Y + 5, w, P[1])
    low = rgb("#5fa78c")
    im.rect(X, Y + 6, w, 10, low)
    for j in range(6, 16, 4):
        im.hl(X, Y + j + 3, w, shade(low, -0.24))
        for i in range(0, w, 4):
            im.vl(X + i + (2 if j % 8 == 2 else 0), Y + j, 3, shade(low, -0.18))
            if (i * 7 + j * 3 + X) % 11 == 0:
                im.put(X + i + 1, Y + j, shade(low, 0.5))
    im.hl(X, Y + 15, w, shade(INK, 0.06))


def hedge(im: Img, x: int, y: int, w: int, h: int, tag: str) -> None:
    X, Y, pw, ph = x * T, y * T, w * T, h * T
    L = ramp("leaf")
    n = fbm(pw, ph, 7, tag, 2)
    r = rng(tag + "x").random((ph, pw))
    for j in range(ph):
        for i in range(pw):
            edge = min(i, pw - 1 - i, j)
            if edge < 1 and r[j, i] < 0.45:
                continue
            v = n[j, i] * 0.75 + r[j, i] * 0.22 + (0.18 if j < 5 else 0) - (0.34 if j > ph - 6 else 0)
            im.put(X + i, Y + j, L[int(np.clip(v * 5, 0, 4))])
    im.hl(X, Y + ph - 1, pw, L[0])


def planter(im: Img, x: int, y: int, w: int, h: int, tag: str, flowers=True) -> None:
    X, Y, pw, ph = x * T, y * T, w * T, h * T
    S = ramp("stone")
    im.rect(X, Y, pw, ph, S[4])
    im.hl(X, Y, pw, S[5])
    im.rect(X, Y + ph - 9, pw, 9, S[3])
    im.hl(X, Y + ph - 9, pw, S[5])
    im.hl(X, Y + ph - 1, pw, S[1])
    for i in range(0, pw, 8):
        im.vl(X + i, Y + ph - 8, 7, S[2])
    im.rect(X + 3, Y + 3, pw - 6, ph - 13, rgb("#5a4238"))
    r = rng(tag)
    L = ramp("leaf")
    for _ in range(int(pw * ph / 26)):
        i, j = int(r.integers(3, pw - 4)), int(r.integers(2, ph - 11))
        c = L[int(r.integers(2, 5))]
        im.put(X + i, Y + j, c)
        im.put(X + i + 1, Y + j, L[2])
        im.put(X + i, Y + j - 1, c)
    if flowers:
        for _ in range(int(pw * ph / 90)):
            i, j = int(r.integers(4, pw - 5)), int(r.integers(2, ph - 12))
            c = [rgb("#f7a38a"), rgb("#fad676"), rgb("#f8f1de")][int(r.integers(0, 3))]
            im.put(X + i, Y + j, c)
            im.put(X + i + 1, Y + j, shade(c, -0.15))


def low_structures(im: Img) -> None:
    parapet(im, 22, 38, 14)
    parapet(im, 44, 61, 14)
    hedge(im, 24, 15, 2, 2, "h1")
    hedge(im, 24, 21, 2, 5, "h2")
    hedge(im, 58, 15, 2, 2, "h3")
    hedge(im, 58, 21, 2, 5, "h4")
    hedge(im, 67, 24, 14, 1, "h5")
    hedge(im, 1, 39, 17, 1, "h6")
    hedge(im, 18, 39, 1, 8, "h7")
    hedge(im, 18, 46, 65, 1, "h8")
    hedge(im, 82, 38, 1, 9, "h9")
    planter(im, 22, 15, 2, 2, "p1")
    planter(im, 29, 17, 3, 2, "p2")
    planter(im, 50, 17, 4, 3, "p3", False)
    planter(im, 26, 23, 5, 1, "p4")
    planter(im, 51, 23, 7, 1, "p5")
    # stage skirt with bunting
    X, Y, w = 34 * T, 33 * T, 14 * T
    c = rgb("#2c3d5e")
    im.rect(X, Y, w, 16, c)
    im.hl(X, Y, w, rgb("#d6a870"))
    im.hl(X, Y + 1, w, rgb("#885843"))
    for i in range(0, w, 6):
        im.vl(X + i, Y + 2, 13, shade(c, -0.22))
        im.vl(X + i + 1, Y + 2, 13, shade(c, 0.10))
    cols = [rgb("#e56a58"), rgb("#fad676"), rgb("#a6d3ae"), rgb("#86b7ce"), rgb("#f8f1de")]
    for i in range(0, w - 8, 10):
        k = cols[(i // 10) % 5]
        for j in range(6):
            im.hl(X + i + 1 + j // 2 + (j % 2) * 0, Y + 3 + j, max(1, 8 - j - (j // 2)), k if j else shade(k, 0.3))
    im.hl(X, Y + 15, w, shade(INK, 0.04))
    for sx in (33, 48):  # steps
        for j in range(4):
            im.rect(sx * T, 30 * T + j * 8, T, 5, shade(rgb("#8f6448"), 0.16 - j * 0.03))
            im.rect(sx * T, 30 * T + j * 8 + 5, T, 3, rgb("#4e3530"))
    for yy in (28, 29, 32):
        for sx in (34, 47):
            im.rect(sx * T + (0 if sx == 34 else 11), yy * T, 5, 16, rgb("#5e3a39"))
            im.vl(sx * T + (1 if sx == 34 else 12), yy * T, 16, rgb("#b37f55"))


def stairs(im: Img) -> None:
    X, w = 47 * T, 4 * T
    for j in range(16):
        y = 9 * T - (j + 1) * 6
        k = 1 - j / 15
        im.rect(X, y, w, 4, lerp_c(rgb("#1a1624"), rgb("#b7a892"), k * 0.95))
        im.rect(X, y + 4, w, 2, lerp_c(rgb("#12101a"), rgb("#7d7168"), k * 0.9))
        im.hl(X, y + 3, w, lerp_c(rgb("#1a1624"), rgb("#c98236"), k * 0.8))
    im.vl(X, 3 * T, 6 * T, rgb("#2b2433"))
    im.vl(X + w - 1, 3 * T, 6 * T, rgb("#2b2433"))
    for j in range(6):
        im.rect(X + 3, 9 * T - 12 - j * 15, 2, 12, lerp_c(rgb("#1a1624"), rgb("#9aa9b1"), 1 - j / 6))


def locked_rooms(im: Img) -> None:
    d, _, _ = PR.SPRITES["desk"]
    for x0, n in ((22, 5), (52, 4)):
        for i in range(n):
            for j in range(2):
                im.blit(d, x0 * T + 8 + i * 32, 3 * T - 6 + j * 22)


# --------------------------------------------------------------------------
# Decals
# --------------------------------------------------------------------------
def stamp(im: Img, rows, x, y, key, worn=0.0, tag="s"):
    r = rng(tag + f"{x},{y}")
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch in key and r.random() >= worn:
                im.put(x + i, y + j, key[ch])


ARROW_UP = [
    "GGGGGGGGGGGGGGGGGGGG", "GGGGGGGGGWWGGGGGGGGG", "GGGGGGGGWWWWGGGGGGGG", "GGGGGGGWWWWWWGGGGGGG", "GGGGGGWWWWWWWWGGGGGG",
    "GGGGGWWWWWWWWWWGGGGG", "GGGGWWWWWWWWWWWWGGGG", "GGGGGGGGWWWWGGGGGGGG", "GGGGGGGGWWWWGGGGGGGG", "GGGGGGGGWWWWGGGGGGGG",
    "GGGGGGGGWWWWGGGGGGGG", "GGGGGGGGWWWWGGGGGGGG", "GGGGGGGGWWWWGGGGGGGG", "GGGGGGGGGGGGGGGGGGGG",
]


def arrow(im: Img, tx: float, ty: float, d: str) -> None:
    a = np.array([list(r) for r in ARROW_UP])
    if d == "r":
        a = np.rot90(a, -1)
    elif d == "l":
        a = np.rot90(a, 1)
    elif d == "d":
        a = a[::-1]
    h, w = a.shape
    stamp(im, ["".join(r) for r in a], int(tx * T) - w // 2, int(ty * T) - h // 2,
          {"G": rgb("#1f7a5c"), "W": rgb("#eef3ec")}, 0.05, "arrow")


def decals(im: Img) -> None:
    for x, y, d in ((31.4, 36.6, "u"), (31.4, 31.4, "u"), (33.4, 26.6, "r"), (50.6, 36.6, "u"), (50.6, 31.4, "u"), (48.6, 26.6, "l"),
                    (41, 25.4, "u"), (41, 21.2, "u"), (41, 15.9, "u")):
        arrow(im, x, y, d)
    yl = rgb("#f0c04c")
    for key, lab in (("socket_a", "A"), ("socket_b", "B")):
        cx, cy = M.ANCHORS[key]
        for i in range(-17, 18):
            for yy in (cy - 11, cy + 7):
                if (i // 4) % 2 == 0:
                    im.put(cx + i, yy, yl)
                    im.put(cx + i, yy + 1, shade(yl, -0.2))
        for j in range(-11, 8):
            for xx in (cx - 18, cx + 17):
                if (j // 4) % 2 == 0:
                    im.put(xx, cy + j, yl)
                    im.put(xx + 1, cy + j, yl)
        text(im, lab, cx + 21, cy - 7, yl)
    for i in range(5):
        text(im, str(i + 1), 27 * T, 34 * T + i * 16 + 2, rgb("#efe2cc"))
    r = rng("decals")
    # leaves, flyers and confetti after a festival day
    for _ in range(520):
        x, y = int(r.integers(19 * T, 80 * T)), int(r.integers(15 * T, 46 * T))
        cx, cy = x // T, y // T
        if CODE[cy, cx] != M.FREE or FLOOR[cy, cx] not in "ycbrg":
            continue
        k = r.random()
        near_stage = 25 <= cy <= 40 and 26 <= cx <= 57
        if k < 0.45 and near_stage:
            im.put(x, y, [rgb("#e56a58"), rgb("#fad676"), rgb("#86b7ce"), rgb("#f8f1de")][int(r.integers(0, 4))])
        elif k < 0.8:
            c = [rgb("#c98236"), rgb("#8fb955"), rgb("#a34340")][int(r.integers(0, 3))]
            im.put(x, y, c)
            im.put(x + 1, y, shade(c, -0.2))
        elif k < 0.86:
            im.rect(x, y, 5, 4, rgb("#e8ddc7"))
            im.hl(x + 1, y + 1, 3, rgb("#a89d9c"))
    # drains and manholes
    for x, y in ((20.6, 25), (62.6, 27), (62.6, 36.4), (12, 36)):
        X, Y = int(x * T), int(y * T)
        im.rect(X, Y, 18, 10, rgb("#475468"))
        im.frame(X, Y, 18, 10, rgb("#2c3444"))
        for i in range(2, 17, 3):
            im.vl(X + i, Y + 2, 6, rgb("#1a1624"))
    # road paint in the lanes
    for y in range(24 * T, 33 * T):
        if (y // 12) % 2 == 0:
            im.rect(63 * T + 6, y, 3, 1, lerp_c(rgb("#f0c04c"), tuple(im.a[y, 63 * T, :3]), 0.25))
    # tactile paving toward the canopy door
    for x in range(61 * T, 70 * T, 8):
        im.rect(x, 17 * T + 2, 7, 7, rgb("#d8a83f"))
        for i in (1, 4):
            im.vl(x + i, 17 * T + 3, 5, rgb("#f0cf74"))
    # storeroom floor markings
    im.frame(70 * T + 4, 32 * T + 10, 52, 30, rgb("#e0b23f"))
    # classroom: chalk dust, tape cross for the lectern, scuffs
    for _ in range(160):
        im.put(int(r.integers(6 * T, 17 * T)), 3 * T + int(abs(r.normal(0, 5))), rgb("#efe8d6"))


def boards(im: Img) -> None:
    """Fixtures painted onto wall faces."""
    # blackboard in the home classroom
    X, Y, w = 6 * T, T + 3, 11 * T
    im.rect(X, Y, w, 24, rgb("#885843"))
    im.hl(X, Y, w, rgb("#d6a870"))
    im.rect(X + 3, Y + 3, w - 6, 18, rgb("#2b5049"))
    r = rng("chalk")
    for _ in range(9):
        x, y0, l = int(r.integers(X + 6, X + w - 40)), int(r.integers(Y + 5, Y + 18)), int(r.integers(12, 34))
        im.blend(x, y0, l, 2, rgb("#6f978a"), 0.22)
    im.vl(X + w - 40, Y + 4, 16, rgb("#7fa99a"))
    im.rect(X, Y + 22, w, 3, rgb("#b37f55"))
    for i, c in enumerate((rgb("#f8f1de"), rgb("#e56a58"), rgb("#fad676"))):
        im.rect(X + 30 + i * 6, Y + 21, 4, 1, c)
    # posters and notices along the corridor
    cols = [rgb("#f8f1de"), rgb("#fad676"), rgb("#f7a38a"), rgb("#a6d3ae"), rgb("#86b7ce")]
    for k, x in enumerate((32, 45.3, 60)):
        im.rect(int(x * T), 7 * T + 5, 9, 12, cols[k % 5])
        im.hl(int(x * T) + 1, 7 * T + 8, 6, shade(cols[k % 5], -0.4))
        im.hl(int(x * T) + 1, 7 * T + 11, 5, shade(cols[k % 5], -0.4))
    # clinic wall: eye chart and health posters
    X, Y = 70 * T, T + 4
    im.rect(X, Y, 11, 18, rgb("#fbf8ee"))
    for j, l in enumerate((3, 5, 6, 7, 7)):
        im.hl(X + (11 - l) // 2, Y + 2 + j * 3, l, rgb("#372f40"))
    im.rect(76 * T + 8, T + 5, 18, 13, rgb("#a6d3ae"))
    im.rect(76 * T + 15, T + 7, 4, 9, rgb("#c43c40"))
    im.rect(76 * T + 12, T + 10, 10, 3, rgb("#c43c40"))
    # co-op front: shutter counter, menu, stripes
    X, Y = 11 * T, 31 * T
    im.rect(X - 2, Y + 1, 4 * T + 4, 6, rgb("#f8f1de"))
    for i in range(0, 4 * T + 4, 8):
        im.rect(X - 2 + i, Y + 1, 4, 6, rgb("#c43c40"))
    im.hl(X - 2, Y + 7, 4 * T + 4, rgb("#54182c"))
    # storeroom wall lettering
    text(im, "器材庫", 73 * T, 37 * T + 6, rgb("#dbe4e2"))


def contact(im: Img) -> None:
    """Baked occlusion where floors meet walls, so feet read as grounded."""
    walk = up((CODE == M.FREE) | (FLOOR == "k"))
    wall = up(np.isin(CODE, [M.CAP, M.FACE, M.GLASS]))
    low = up(CODE == M.LOW)
    dark = np.zeros((PH, PW), np.float32)
    for k in range(1, 9):
        s = np.zeros_like(wall)
        s[k:] = wall[:-k]
        dark = np.maximum(dark, s * (0.36 * (1 - (k - 1) / 8)))
        if k <= 5:
            s = np.zeros_like(low)
            s[k:] = low[:-k]
            dark = np.maximum(dark, s * (0.26 * (1 - (k - 1) / 5)))
        if k <= 4:
            s = np.zeros_like(wall)
            s[:, k:] = wall[:, :-k]
            dark = np.maximum(dark, s * (0.24 * (1 - (k - 1) / 4)))
            s = np.zeros_like(wall)
            s[:, :-k] = wall[:, k:]
            dark = np.maximum(dark, s * (0.14 * (1 - (k - 1) / 4)))
    im.blend_mask(0, 0, dark * walk, rgb("#2a2138"))


# --------------------------------------------------------------------------
# Sun and water masks
# --------------------------------------------------------------------------
def sun_mask(dx: float, dy: float, tag: str) -> np.ndarray:
    top = np.zeros((PH, PW), np.float32)
    bot = np.zeros((PH, PW), np.float32)
    wall = up(np.isin(CODE, [M.CAP, M.FACE, M.GLASS]))
    top[wall] = 36
    top[up((CODE == M.LOW))] = 13
    slabs = []
    for p in M.PROPS:
        if not p["bw"] or p["s"] in ("audience_chairs", "goal"):
            continue
        spr = PR.SPRITES.get(p["s"]) or PR.SPRITES.get(p["s"] + "0")
        h = max(8, (spr[0].h - PR.PAD * 2 - p["bh"]) if spr else 16)
        x0, y0 = p["x"] - p["bw"] // 2, p["y"] - p["bh"]
        top[max(0, y0):p["y"], max(0, x0):x0 + p["bw"]] = np.maximum(top[max(0, y0):p["y"], max(0, x0):x0 + p["bw"]], min(h, 58))
    for pid, rx, ry, z0, z1 in (("banyan", 58, 40, 30, 62), ("flame", 40, 28, 34, 58)):
        p = next(q for q in M.PROPS if q.get("id") == pid)
        e = ((XX - p["x"]) / rx) ** 2 + ((YY - p["y"] + 4) / ry) ** 2 + (N2 - 0.5) * 0.7
        slabs.append((e < 1, z0, z1))
    for sx in (33, 37, 41, 45, 49):
        slabs.append(((np.abs(XX - sx * T) < 33) & (YY > 21 * T) & (YY < 24 * T - 4), 28, 32))
    sh = np.zeros((PH, PW), bool)

    def shift(m, ox, oy):
        s = np.zeros_like(m)
        ys, yd = slice(max(0, -oy), PH - max(0, oy)), slice(max(0, oy), PH - max(0, -oy))
        xs, xd = slice(max(0, -ox), PW - max(0, ox)), slice(max(0, ox), PW - max(0, -ox))
        s[yd, xd] = m[ys, xs]
        return s
    for z in range(1, 63):
        ox, oy = int(round(dx * z)), int(round(dy * z))
        m = top >= z
        for sm, z0, z1 in slabs:
            if z0 <= z <= z1:
                m = m | sm
        if m.any():
            sh |= shift(m, ox, oy)
    lit = np.where(sh, 0.0, 1.0).astype(np.float32)
    # dappled light through the banyan
    hole = (fbm(PW, PH, 10, tag + "hole", 2) > 0.62)
    for sm, z0, z1 in slabs[:2]:
        s2 = shift(sm, int(dx * z0), int(dy * z0))
        lit[s2 & hole] = np.maximum(lit[s2 & hole], 0.8)
    indoor = up(ROOF == 1) | up(FLOOR == "d")
    lit[indoor] = 0
    # corridor: a slanted band of light between pillars
    for y in range(9 * T, 15 * T):
        for_x = np.arange(22 * T, 61 * T)
        depth = 15 * T - y
        reach = 44 if tag == "day" else 60
        if depth < reach:
            src = for_x + int(depth * (0.75 if dx > 0 else -0.75))
            open_ = np.ones(len(for_x), np.float32)
            for px_ in (25, 31, 37, 44, 50, 56):
                open_[np.abs(src - (px_ * T + 8)) < 7] = 0
            if depth < 18:
                gap = (for_x >= 38 * T) & (for_x < 44 * T)
                open_ = np.where(gap, open_, open_ * 0.25)
            lit[y, 22 * T:61 * T] = open_ * (0.95 if depth < reach - 8 else 0.5)
    # window light on classroom and clinic floors
    for ax, wx, wy, n in M.WINDOWS:
        if ax == "h" and wy == 14:
            for k in range(0, n * T - 6, 16):
                for j in range(46):
                    y = 14 * T - 4 - j
                    x0 = wx * T + 4 + k + int((j + 6) * (0.6 if dx > 0 else -0.6))
                    if (j // 1) % 24 == 23:
                        continue
                    lit[y, max(2 * T, x0):x0 + 13] = np.maximum(lit[y, max(2 * T, x0):x0 + 13], 0.9 if j < 38 else 0.45)
    lit[up((CODE == M.CAP))] = 0.75 if tag == "day" else 0.6
    facem = up(np.isin(CODE, [M.FACE, M.GLASS])) & ~up(CODE == M.CAP)
    lit[facem & ~up(ROOF == 1)] = 0.55
    return lit


def wet_mask() -> np.ndarray:
    n = fbm(PW, PH, 46, "puddle", 3)
    m = np.clip((n - 0.53) * 9, 0, 1)
    ok = up(np.isin(FLOOR, list("ycbrs")) & (CODE == M.FREE) & (ROOF == 0))
    shrink = ok.copy()
    for k in (2, 4):
        for ox, oy in ((k, 0), (-k, 0), (0, k), (0, -k)):
            shrink &= np.roll(ok, (oy, ox), (0, 1))
    film = up(np.isin(FLOOR, list("rcyb")) & (CODE == M.FREE) & (ROOF == 0)) * 0.22
    return np.maximum(m * shrink, film)


def export() -> None:
    cells = ["".join(r) for r in M.grid]
    for y in range(H):
        for x in range(W):
            assert len(M.grid[y][x]) == 1
    data = dict(
        w=W, h=H, tile=T, cells=cells, floor=["".join(r) for r in M.floor], roof=["".join(str(v) for v in r) for r in M.roof],
        doors=M.DOORS, props=M.PROPS, tables=M.TABLES, items=M.ITEMS, anchors=M.ANCHORS,
        zones=[dict(id=z[0], name=z[1], x=z[2], y=z[3], w=z[4], h=z[5]) for z in M.ZONES],
        sick=M.SICK_SPAWNS, crowd_paths=M.CROWD_PATHS, crowd_stand=M.CROWD_STAND, opening=M.OPENING,
        awnings=[[sx * T, 24 * T - 2, 1 if sx == 41 else 0] for sx in (33, 37, 41, 45, 49)],
    )
    write_json("map.json", data)


def build(review: str | None = None) -> None:
    for f in PR.ORDER:
        if not PR.SPRITES or f in (PR.seats, PR.stalls, PR.trees):
            f()
    base = compose_floor()
    im = Img(PW, PH)
    im.a[:, :, :3] = np.clip(base, 0, 255).astype(np.uint8)
    im.a[:, :, 3] = 255
    decals(im)
    stairs(im)
    contact(im)
    low_structures(im)
    paint_walls(im)
    boards(im)
    locked_rooms(im)
    # repaint contact under exterior faces only once walls exist
    im.a[:, :, 3] = 255
    Image.fromarray(im.a[:, :, :3], "RGB").save(os.path.join(ART, "ground.png"), optimize=True)
    for name, dx, dy in (("day", 0.9, 0.5), ("dawn", -1.25, 0.42)):
        s = sun_mask(dx, dy, name)
        Image.fromarray((np.clip(s, 0, 1) * 255).astype(np.uint8), "L").save(os.path.join(ART, f"sun_{name}.png"), optimize=True)
    Image.fromarray((np.clip(wet_mask(), 0, 1) * 255).astype(np.uint8), "L").save(os.path.join(ART, "wet.png"), optimize=True)
    export()
    if review:
        mock(im, review)


def mock(im: Img, out: str) -> None:
    """Offline composite to judge the art before the engine runs."""
    os.makedirs(out, exist_ok=True)
    for f in PR.ORDER:
        f()
    w = im.copy()
    things = []
    for p in M.PROPS:
        nm = p["s"] if p["s"] in PR.SPRITES else p["s"] + str(p.get("v", 0))
        if nm in PR.SPRITES:
            things.append((p["y"], nm, p["x"], p["y"]))
            if p["s"] in ("banyan", "flame_tree"):
                things.append((p["y"] + 900, p["s"] + "_top", p["x"], p["y"]))
    for t in M.TABLES:
        things.append((t["y"] + 7, "table_h", t["x"], t["y"] + 7))
    for sx in (33, 37, 41, 45, 49):
        things.append((9000, "awning_bake" if sx == 41 else "awning", sx * T, 24 * T - 2))
    things.append((M.ANCHORS["socket_a"][1] + 4, "speaker_d", M.ANCHORS["socket_a"][0], M.ANCHORS["socket_a"][1] + 4))
    for _, nm, x, y in sorted(things):
        s, px_, py_ = PR.SPRITES[nm]
        w.blit(s, x - px_, y - py_)
    sun = np.asarray(Image.open(os.path.join(ART, "sun_day.png")), np.float32)[..., None] / 255
    lit = w.a[:, :, :3].astype(np.float32) * (np.array([0.62, 0.62, 0.78]) + np.array([0.48, 0.42, 0.20]) * sun)
    Image.fromarray(np.clip(lit, 0, 255).astype(np.uint8), "RGB").save(os.path.join(out, "map_day.png"))


if __name__ == "__main__":
    build(sys.argv[1] if len(sys.argv) > 1 else None)
