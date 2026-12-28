"""The open ground of the new campus: the lake with its bridges, the basin of the swimming hall, the square round the bell,
the slanting road and the fields. campuspaint.py calls ground() after its own floors and over() after the walls."""
from __future__ import annotations

import math

import numpy as np

import campusdef as C
import campusfloors as F
import eastdef as E
from campusfloors import Pad, noise
from px import ramp, rgb, rng, shade

T = C.T
STEEL = ramp("steel")


def _cells(x0, y0, w, h, letters) -> np.ndarray:
    m = np.array([[C.floor[y][x] in letters for x in range(x0, x0 + w)] for y in range(y0, y0 + h)])
    return np.repeat(np.repeat(m, T, 0), T, 1)


def _depth(p, e) -> np.ndarray:
    return np.sqrt(((p.X + 0.5 - e[0] * T) / (e[2] * T)) ** 2 + ((p.Y + 0.5 - e[1] * T) / (e[3] * T)) ** 2)


def lake(im) -> None:
    p = Pad(327 * T, 2 * T, 117 * T, 46 * T)
    q = im.a[p.cut]
    wet = _cells(327, 2, 117, 46, "zq")
    q[wet, :3] = F.lawn(p, 0)[wet].astype(np.uint8)
    wob = (noise(p.w, p.h, 22, "shore", 2) - 0.5) * 0.10
    wtr, mud = F.water(p), F.earth(p)
    shallow = wtr * 0.45 + np.array(rgb("#7fa394"), np.float32) * 0.40 + mud * 0.15
    d = np.minimum.reduce([_depth(p, e) + wob * (1.0 if i == 0 else 2.6) for i, e in enumerate([E.LAKE] + E.SMALL)])
    isle = _depth(p, E.ISLE) + wob * 1.6
    m = wet & (d < 1.0)
    deep = np.zeros(d.shape, np.float32)
    for i, (e, rim) in enumerate([(E.LAKE, 2.6)] + [(s, 1.6) for s in E.SMALL]):
        deep = np.maximum(deep, np.clip((1.0 - rim / min(e[2], e[3]) * 0.92 - _depth(p, e) - wob) * 9, 0, 1))
    deep *= np.clip((isle - 1.24) * 5, 0, 1)
    c = shallow * (1 - deep[..., None]) + wtr * deep[..., None]
    m |= wet & (isle < 1.4)
    q[m, :3] = np.clip(c[m], 0, 255).astype(np.uint8)
    for k, col, a in ((3, "#2c4a50", 0.45), (6, "#2c4a50", 0.20)):                 # the bank throws a shadow on the near water
        e = m & ~np.roll(m, k, 0)
        q[e, :3] = (q[e, :3] * (1 - a) + np.array(rgb(col)) * a).astype(np.uint8)
    foam = m & ~np.roll(m, -2, 0)
    q[foam, :3] = (q[foam, :3] * 0.55 + np.array(rgb("#cfe0d2")) * 0.45).astype(np.uint8)
    r, S, L = rng("lake bank"), ramp("stone"), ramp("leaf")
    rim = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1))
    ys, xs = np.nonzero(rim)
    for i in r.permutation(len(ys))[:len(ys) // 9]:
        X, Y = int(xs[i]) + p.x0, int(ys[i]) + p.y0
        if r.random() < 0.45:                       # a stone
            w, h = int(r.integers(5, 11)), int(r.integers(4, 7))
            c0 = S[int(r.integers(2, 5))]
            for j in range(h):
                ins = 1 if j in (0, h - 1) else 0
                im.hl(X - w // 2 + ins, Y - h // 2 + j, w - 2 * ins, shade(c0, 0.2 if j < 2 else (-0.28 if j > h - 3 else 0.0)))
        else:                                       # reeds
            for _ in range(4):
                n = int(r.integers(4, 11))
                x = X + int(r.integers(-4, 5))
                im.vl(x, Y - n, n, L[int(r.integers(1, 5))])
                if n > 8:
                    im.rect(x, Y - n - 2, 1, 3, rgb("#7a5236"))
    pads = rng("lake pads")
    for cx, cy, n, s in ((352, 28, 60, 40), (404, 33, 70, 46), (338, 13, 34, 26), (432, 37, 40, 28), (366, 17, 40, 34)):
        for _ in range(n):
            x, y = int(pads.normal(cx * T, s)), int(pads.normal(cy * T, s * 0.6))
            j, i = y - p.y0, x - p.x0
            if not (8 < i < p.w - 8 and 8 < j < p.h - 8) or deep[j, i] < 0.4:
                continue
            g = [rgb("#4a8045"), rgb("#5a9149"), rgb("#3c7448")][int(pads.integers(0, 3))]
            w = int(pads.integers(3, 6))
            for k in range(-w // 2, w // 2 + 1):
                im.hl(x - w + abs(k), y + k, 2 * (w - abs(k)), g)
            im.hl(x - w + 1, y, 3, shade(g, 0.3))
            im.vl(x, y, 2, rgb("#28526b"))
            im.hl(x - w + 1, y + w // 2 + 1, 2 * w - 2, rgb("#1d3c52"))


def planks(im, x, y, w, h, along) -> None:
    """A wooden bridge: boards across the way, beams and posts on both sides."""
    X, Y, WW, HH = x * T, y * T, w * T, h * T
    r = rng(f"bridge{x},{y}")
    base = rgb("#8f7355")
    if along == "h":
        for i in range(0, WW, 6):
            im.rect(X + i, Y, 6, HH, shade(base, float(r.uniform(-0.10, 0.14))))
            im.vl(X + i, Y, HH, shade(base, -0.34))
        for yy in (Y, Y + HH - 4):
            im.rect(X, yy, WW, 4, rgb("#6b4c38"))
            im.hl(X, yy, WW, rgb("#a98462"))
        im.blend(X, Y + HH, WW, 5, rgb("#1d2b38"), 0.45)
        for i in range(0, WW, 48):
            for yy in (Y - 6, Y + HH - 8):
                im.rect(X + i, yy, 5, 11, rgb("#6b4c38"))
                im.hl(X + i, yy, 5, rgb("#b98f68"))
    else:
        for i in range(0, HH, 6):
            im.rect(X, Y + i, WW, 6, shade(base, float(r.uniform(-0.10, 0.14))))
            im.hl(X, Y + i, WW, shade(base, -0.34))
        for xx in (X, X + WW - 4):
            im.rect(xx, Y, 4, HH, rgb("#6b4c38"))
            im.vl(xx, Y, HH, rgb("#a98462"))
        im.blend(X + WW, Y, 4, HH, rgb("#1d2b38"), 0.40)
        for i in range(0, HH, 48):
            for xx in (X - 1, X + WW - 4):
                im.rect(xx, Y + i - 6, 5, 11, rgb("#6b4c38"))
                im.hl(xx, Y + i - 6, 5, rgb("#b98f68"))


def basin(im) -> None:
    x, y, w, h = E.POOL
    p = Pad(x * T, y * T, w * T, h * T)
    k = np.clip((p.X - x * T) / (w * T), 0, 1)[..., None]
    a, b = np.array(rgb("#7fd0d8"), np.float32), np.array(rgb("#3f9fbe"), np.float32)
    c = a * (1 - k) + b * k
    grid = ((p.X % 16 == 0) | (p.Y % 16 == 0))
    c[grid] *= 0.93
    n = noise(p.w, p.h, 14, "caustic", 2)
    c += (np.abs(n - 0.5) < 0.035)[..., None] * np.array([26, 24, 18])
    im.a[p.cut][..., :3] = np.clip(c, 0, 255).astype(np.uint8)
    for i in range(1, 6):                           # five ropes, six lanes, a dark line on the ground of each
        Y = y * T + i * h * T // 6
        for X in range(x * T, (x + w) * T, 8):
            far = X < (x + 4) * T or X > (x + w - 4) * T
            im.rect(X, Y - 1, 5, 3, rgb("#d9573f") if far or (X // 8) % 2 else rgb("#f1ece0"))
            im.hl(X, Y + 2, 5, rgb("#2f7f9c"))
    for i in range(6):
        Y = y * T + (2 * i + 1) * h * T // 12
        im.blend((x + 2) * T, Y - 2, (w - 4) * T, 4, rgb("#2a6b8a"), 0.40)
    X, Y, W, H_ = x * T, y * T, w * T, h * T
    im.rect(X - 6, Y - 6, W + 12, 6, rgb("#e8efec")), im.rect(X - 6, Y + H_, W + 12, 6, rgb("#e8efec"))
    im.rect(X - 6, Y - 6, 6, H_ + 12, rgb("#e8efec")), im.rect(X + W, Y - 6, 6, H_ + 12, rgb("#e8efec"))
    for xx in range(X - 6, X + W + 6, 12):
        im.vl(xx, Y - 6, 6, rgb("#9fb8bc")), im.vl(xx, Y + H_, 6, rgb("#9fb8bc"))
    im.rect(X, Y, W, 5, rgb("#2f7f9c")), im.blend(X, Y + 5, W, 5, rgb("#2f7f9c"), 0.45)
    im.hl(X, Y + H_ - 1, W, rgb("#cfeef0"))


def square(im) -> None:
    """Rings of dark stone round the bell: the nearer one stands, the louder it is."""
    p = Pad(392 * T, 84 * T, 17 * T, 13 * T)
    d = np.hypot(p.X + 0.5 - E.BELL[0] * T, (p.Y + 0.5 - (E.BELL[1] - 0.4) * T) * 1.05)
    q = im.a[p.cut]
    for r0, r1, c, k in ((22, 26, "#7d7078", 0.75), (44, 47, "#a5664f", 0.75), (66, 70, "#7d7078", 0.7), (88, 90, "#a5664f", 0.65), (99, 104, "#7d7078", 0.7)):
        m = (d >= r0) & (d < r1)
        q[m, :3] = (q[m, :3] * (1 - k) + np.array(rgb(c)) * k).astype(np.uint8)


def farm(im) -> None:
    r, L = rng("fields"), ramp("leaf")
    for n, (x, y, w, h) in enumerate(E.FIELDS):
        for row in range(y, y + h):
            for col in range(x, x + w):
                if not C.floor[row][col] in "mY":
                    continue
                X, Y = col * T, row * T
                for j in (2, 10):                   # two ridges a tile
                    im.blend(X, Y + j, T, 4, rgb("#3d2a26"), 0.34)
                    im.blend(X, Y + j - 2, T, 2, rgb("#c49a72"), 0.26)
                if n not in E.CORN and r.random() < 0.86:
                    c = [L[2], L[3], L[4], rgb("#8fae52")][int(r.integers(0, 4))] if n else [L[1], L[2], rgb("#6f8a4c")][int(r.integers(0, 3))]
                    for i in (2, 9):
                        a, b = X + i + int(r.integers(0, 3)), Y + 4 + int(r.integers(0, 3))
                        im.rect(a, b, 5, 3, c), im.hl(a + 1, b - 1, 3, shade(c, 0.25)), im.hl(a, b + 3, 5, rgb("#2a2426"))


def slope(im) -> None:
    """The slanting road is drawn as a band with straight rims over the steps of its cells."""
    x0, y0, x1, y1 = E.SLOPE
    p = Pad(405 * T, 86 * T, 104 * T, 36 * T)
    k = (y1 - y0) / (x1 - x0)
    mid = (y0 + k * ((p.X + 0.5) / T - x0)) * T
    d = (p.Y + 0.5 - mid) / math.hypot(1, k)
    free = _cells(405, 86, 104, 36, "agmY")
    road = _cells(405, 86, 104, 36, "a")
    q = im.a[p.cut]
    near = free & (np.abs(d) < 3.6 * T)
    q[near & road & (np.abs(d) >= 2.1 * T), :3] = F.lawn(p, 40, "y")[near & road & (np.abs(d) >= 2.1 * T)].astype(np.uint8)
    m = free & (np.abs(d) < 2.1 * T)
    q[m, :3] = np.clip(F.asphalt(p)[m], 0, 255).astype(np.uint8)
    for a, b, c in ((2.1, 2.34, "#b9ada0"), (2.02, 2.1, "#454252")):
        e = free & (np.abs(d) >= a * T) & (np.abs(d) < b * T)
        q[e, :3] = rgb(c)
    dash = m & (np.abs(d) < 1.5) & ((p.X + p.Y) % 40 < 18)
    q[dash, :3] = (q[dash, :3] * 0.35 + np.array(rgb("#d8a83f")) * 0.65).astype(np.uint8)


def boards(im) -> None:
    """The loose ones: a dark gap round them, and one end stands up. Whoever looks where they step can go round them."""
    dark = rgb("#1d1519")
    for y in range(107, 116):
        for x in range(331, 390):
            if C.floor[y][x] != "W":
                continue
            X, Y, up = x * T, y * T + 4, (x + y) % 2 == 0
            q = im.a[Y:Y + 7, X:X + T, :3].astype(np.float32)
            q = q * 0.86 + np.array(rgb("#a37a55"), np.float32) * 0.14
            im.a[Y:Y + 7, X:X + T, :3] = np.clip(q, 0, 255).astype(np.uint8)
            im.hl(X, Y - 1, T, dark), im.hl(X, Y + 7, T, dark)
            im.vl(X - 1 if up else X + T, Y - 1, 9, dark), im.vl(X if up else X + T - 1, Y, 7, dark)
            e = X + 1 if up else X + T - 4                        # the end that has come up catches the light
            im.blend(e, Y, 3, 7, rgb("#e2bd8c"), 0.42), im.hl(e, Y + 7, 3, rgb("#0f0b10")), im.hl(e, Y + 8, 3, dark)
            im.put(X + 5, Y + 2, STEEL[3]), im.put(X + 11, Y + 5, STEEL[3])


def ground(im) -> None:
    lake(im)
    boards(im)
    planks(im, 381, 27, 3, 18, "v")
    planks(im, 387, 24, 31, 3, "h")
    basin(im)
    square(im)
    slope(im)
    farm(im)
