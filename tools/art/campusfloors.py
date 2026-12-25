"""Floors of the big campus: every material is a function of a window of the world (Pad), so rooms and lawns can be painted
piece by piece without holding several full pictures in memory, and still line up across the seams.

The floors of the old quad come straight from mappaint.py (Pad.old() lends it our window), new ones follow the same recipe:
three to five close tones of one ramp picked by soft noise, a few darker and lighter specks, and joints drawn as real lines.
"""
from __future__ import annotations

import os
import sys
from contextlib import contextmanager

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import campusdef as C  # noqa: E402
import mappaint as MP  # noqa: E402
from px import lerp_c, rgb, rng, shade  # noqa: E402

T, W, H = C.T, C.W, C.H
PW, PH = W * T, H * T
hsh, pick = MP.hsh, MP.pick


def noise(w: int, h: int, cell: int, tag: str, octaves: int = 3) -> np.ndarray:
    """px.fbm for large pictures: the same kind of value noise, one axis at a time."""
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        c = max(2, cell >> o)
        g = rng(f"{tag}/{o}").random((h // c + 3, w // c + 3)).astype(np.float32)
        x, y = np.arange(w, dtype=np.float32) / c, np.arange(h, dtype=np.float32) / c
        ix, iy = x.astype(int), y.astype(int)
        tx, ty = x - ix, y - iy
        tx, ty = tx * tx * (3 - 2 * tx), (ty * ty * (3 - 2 * ty))[:, None]
        rows = g[:, ix] * (1 - tx) + g[:, ix + 1] * tx
        out += (rows[iy] * (1 - ty) + rows[iy + 1] * ty) * amp
        tot += amp
        amp *= 0.5
    return out / tot


N1, N2 = noise(PW, PH, 40, "campus big"), noise(PW, PH, 14, "campus mid")
N3 = rng("campus fine").random((PH, PW), np.float32)


class Pad:
    """A window of the world, in px. X and Y are world coordinates, so patterns do not restart in every room."""

    def __init__(self, x0: int, y0: int, w: int, h: int):
        self.x0, self.y0, self.w, self.h = x0, y0, w, h
        self.Y, self.X = np.mgrid[y0:y0 + h, x0:x0 + w].astype(np.int32)
        cut = (slice(y0, y0 + h), slice(x0, x0 + w))
        self.n1, self.n2, self.n3 = N1[cut], N2[cut], N3[cut]
        self.cut = cut

    @contextmanager
    def old(self):
        """Lets the painters of mappaint.py work on this window."""
        keep = {k: getattr(MP, k) for k in ("XX", "YY", "PW", "PH", "N1", "N2", "N3")}
        MP.XX, MP.YY, MP.PW, MP.PH, MP.N1, MP.N2, MP.N3 = self.X, self.Y, self.w, self.h, self.n1, self.n2, self.n3
        try:
            yield
        finally:
            for k, v in keep.items():
                setattr(MP, k, v)

    def mix(self, a: float = 0.7, b: float = 0.3, c: float = 0.0) -> np.ndarray:
        return np.clip(self.n1 * a + self.n2 * b + self.n3 * c, 0, 0.999)


def tone(t: np.ndarray, m: np.ndarray, c, k: float) -> None:
    """Mix colour c into t where m is set."""
    t[m] = t[m] * (1 - k) + np.array(c, np.float32) * k


def tones(*hexes: str) -> list:
    return [rgb(h) for h in hexes]


# --------------------------------------------------------------------------
# Out of doors
# --------------------------------------------------------------------------
def asphalt(p: Pad) -> np.ndarray:
    t = pick(np.clip(p.n1 * 0.55 + p.n2 * 0.30 + p.n3 * 0.15, 0, 0.999), tones("#4f4d5c", "#575565", "#5f5d6d", "#676474"))
    t[p.n3 < 0.045] = rgb("#454353")
    t[p.n3 > 0.962] = rgb("#7b7886")
    t[(p.n3 > 0.50) & (p.n3 < 0.506)] = rgb("#8e8a94")
    # old tar in the cracks: contour lines of soft noise, only where the road is tired
    n = noise(PW // 2, PH // 2, 34, "crack", 3)
    c = np.repeat(np.repeat(n, 2, 0), 2, 1)[p.cut]
    crack = (np.abs(c - 0.5) < 0.0042) & (p.n1 > 0.55)
    t[crack] = rgb("#3a3847")
    return t


def bricks(p: Pad, cols=("#97685a", "#a4735f", "#ae7d66", "#9c6e62"), joint="#7a5550", u: int = 6) -> np.ndarray:
    """Herringbone of 2:1 bricks, u px thick."""
    i, j = p.X // u, p.Y // u
    r = (i - j) % 4
    bi, bj = np.where(r == 1, i - 1, i), np.where(r == 2, j - 1, j)
    v = hsh(bi, bj, 31) * 0.72 + p.n1 * 0.28
    t = pick(np.clip(v, 0, 0.999), tones(*cols))
    fx, fy = p.X % u, p.Y % u
    lying = r < 2
    line = np.where(lying, (fy == u - 1) | ((r == 1) & (fx == u - 1)), (fx == u - 1) | ((r == 2) & (fy == u - 1)))
    t[line] = rgb(joint)
    lit = np.where(lying, fy == 0, (r == 3) & (fy == 0)) & ~line
    tone(t, lit, (255, 238, 208), 0.16)
    t[p.n3 < 0.012] = shade(rgb(joint), -0.10)
    moss = line & (p.n2 > 0.66) & (p.n3 > 0.35)
    t[moss] = rgb("#76825a")
    return t


def slabs(p: Pad, c1="#a79f97", c2="#c0b6a8", sw: int = 32, sh: int = 16, joint="#7f7878") -> np.ndarray:
    """Cut stone in running bond."""
    row = p.Y // sh
    off = np.where(row % 2 == 0, 0, sw // 2)
    v = hsh((p.X + off) // sw, row, 41) * 0.55 + p.n1 * 0.30 + p.n3 * 0.15
    a, b = rgb(c1), rgb(c2)
    t = pick(np.clip(v, 0, 0.999), [a, lerp_c(a, b, 0.35), lerp_c(a, b, 0.7), b])
    t[p.n3 < 0.03] = shade(a, -0.14)
    line = (p.Y % sh == sh - 1) | ((p.X + off) % sw == sw - 1)
    tone(t, (p.Y % sh == 0) & ~line, (255, 246, 220), 0.22)
    t[line] = rgb(joint)
    return t


def lawn(p: Pad, stripe: int = 0, axis: str = "x", seed: str = "lawn") -> np.ndarray:
    g = tones("#3f6e3d", "#4c7f42", "#588d47", "#659a4c", "#79aa54")
    v = p.n1 * 0.50 + p.n2 * 0.30 + (p.n3 - 0.5) * 0.24 + 0.09
    if stripe:
        k = ((p.X if axis == "x" else p.Y) // stripe) % 2
        v = v + (k - 0.5) * 0.17
    t = pick(np.clip(v, 0, 0.999), g)
    tone(t, hsh(p.X, p.Y // 3, 5) > 0.94, rgb("#a9cc6d"), 0.42)
    t[hsh(p.X, p.Y // 2, 9) < 0.045] = rgb("#36603a")
    f = hsh(p.X, p.Y, 21)
    t[f > 0.9990] = rgb("#f8f1de")
    t[(f > 0.9984) & (f < 0.9987)] = rgb("#fad676")
    return t


def earth(p: Pad) -> np.ndarray:
    return pick(np.clip(p.n2 * 0.4 + p.n3 * 0.6, 0, 0.999), tones("#8f7955", "#9b855d", "#a69067", "#b09a70"))


def tartan(p: Pad) -> np.ndarray:
    t = pick(np.clip(p.n2 * 0.45 + p.n3 * 0.55, 0, 0.999), tones("#9c3d3b", "#ab4640", "#b54e45", "#bd584b", "#ad4841"))
    t[p.n3 > 0.988] = rgb("#dd8566")
    return t


def water(p: Pad) -> np.ndarray:
    n = noise(PW // 4, PH // 4, 9, "ripple", 2)
    n = np.repeat(np.repeat(n, 4, 0), 4, 1)[p.cut]
    t = pick(np.clip(p.n1 * 0.55 + n * 0.45, 0, 0.999), tones("#22455f", "#28526b", "#306078", "#3a6f84"))
    wave = (np.sin(p.Y * 0.9 + n * 9.0) > 0.93) & (hsh(p.X // 9, p.Y, 61) > 0.62)
    t[wave] = rgb("#5f97a4")
    glint = (hsh(p.X // 5, p.Y // 2, 62) > 0.992) & (p.Y % 2 == 0)
    t[glint] = rgb("#a9d3d2")
    return t


def city(p: Pad) -> np.ndarray:
    with p.old():
        return MP.concrete("#5d5a68", "#6a6674", 0)


def trees(p: Pad) -> np.ndarray:
    """Dark crowns seen from above. Same leaves as the thicket round the old quad, gathered into rounded heads."""
    with p.old():
        t = MP.foliage()
    s = 46
    best = np.full((p.h, p.w), 9.0, np.float32)
    dx0 = np.zeros_like(best)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            cx, cy = p.X // s + ox, p.Y // s + oy
            px_ = (cx + 0.2 + 0.6 * hsh(cx, cy, 71)) * s
            py_ = (cy + 0.2 + 0.6 * hsh(cx, cy, 72)) * s
            r = 22 + 13 * hsh(cx, cy, 73)
            d = np.sqrt((p.X - px_) ** 2 + ((p.Y - py_) * 1.15) ** 2) / r
            m = d < best
            best = np.where(m, d, best)
            dx0 = np.where(m, ((p.X - px_) * 0.6 + (p.Y - py_)) / r, dx0)
    best = best + (p.n2 - 0.5) * 0.5
    t *= np.clip(1.06 - 0.34 * dx0, 0.62, 1.28)[..., None]
    gap = best > 1.02
    t[gap] = t[gap] * 0.42 + np.array(rgb("#0f1d24"), np.float32) * 0.58
    return t


# --------------------------------------------------------------------------
# Indoors
# --------------------------------------------------------------------------
def tiles(p: Pad, c1: str, c2: str, size: int = 16, joint: str | None = None, mode: str = "checker") -> np.ndarray:
    a, b = np.array(rgb(c1), np.float32), np.array(rgb(c2), np.float32)
    ix, iy = p.X // size, p.Y // size
    if mode == "checker":
        k = ((ix + iy) % 2 == 0).astype(np.float32)
    elif mode == "random":
        k = hsh(ix, iy, 81)
    else:
        k = np.full(ix.shape, 0.5, np.float32)
    t = a * k[..., None] + b * (1 - k[..., None])
    t = t * (0.95 + 0.09 * np.floor(p.n2 * 4)[..., None] / 3)
    fx, fy = p.X % size, p.Y % size
    ln = (fx == size - 1) | (fy == size - 1)
    tone(t, ((fy == 0) | (fx == 0)) & ~ln, (255, 250, 236), 0.16)
    t[ln] = rgb(joint) if joint else shade(tuple(b), -0.18)
    t[p.n3 < 0.010] = shade(tuple(b), -0.26)
    return t


def inlay(p: Pad, field: str, stone: str, dot: str, size: int = 32) -> np.ndarray:
    """Large light tiles with a small dark diamond where four of them meet."""
    f = rgb(field)
    v = hsh(p.X // size, p.Y // size, 83) * 0.5 + p.n1 * 0.35 + p.n3 * 0.15
    t = pick(np.clip(v, 0, 0.999), [shade(f, -0.05), f, shade(f, 0.10), rgb(stone)])
    fx, fy = (p.X + size // 2) % size - size // 2, (p.Y + size // 2) % size - size // 2
    ln = (fx == 0) | (fy == 0)
    t[ln] = shade(f, -0.22)
    d = np.abs(fx) + np.abs(fy)
    t[d < 6] = rgb(dot)
    t[d == 6] = shade(f, -0.30)
    t[(d < 6) & (fy == -3) & (np.abs(fx) < 2)] = shade(rgb(dot), 0.25)
    t[p.n3 < 0.012] = shade(f, -0.22)
    return t


def terrazzo(p: Pad, c1: str, c2: str) -> np.ndarray:
    with p.old():
        return MP.terrazzo(c1, c2)


def marble(p: Pad, c="#b9b2ad", vein="#8d8788", dot="#4a4658") -> np.ndarray:
    f = rgb(c)
    v = hsh(p.X // 32, p.Y // 32, 85) * 0.40 + p.n1 * 0.45 + p.n2 * 0.15
    t = pick(np.clip(v, 0, 0.999), [shade(f, -0.08), f, shade(f, 0.10), shade(f, 0.20)])
    w = np.abs(np.sin((p.X * 0.9 + p.Y * 0.6) * 0.035 + p.n1 * 9.0 + hsh(p.X // 32, p.Y // 32, 86) * 6.0))
    tone(t, w < 0.035, rgb(vein), 0.6)
    fx, fy = p.X % 32, p.Y % 32
    t[(fx == 31) | (fy == 31)] = shade(f, -0.26)
    sq = ((p.X % 64 + 3) % 64 < 6) & ((p.Y % 64 + 3) % 64 < 6)
    t[sq] = rgb(dot)
    return t


def carpet(p: Pad, c: str, accent: str | None = None, size: int = 32, mode: str = "tile") -> np.ndarray:
    f = rgb(c)
    k = (p.X // size + p.Y // size) % 2
    grain = np.where(k == 0, p.X % 2, p.Y % 2) if mode == "tile" else (p.X + p.Y) % 2
    v = p.n3 * 0.55 + p.n1 * 0.25 + grain * 0.20
    t = pick(np.clip(v, 0, 0.999), [shade(f, -0.13), shade(f, -0.05), f, shade(f, 0.08)])
    if mode == "tile":
        t = t * (1.0 + 0.045 * (k[..., None] - 0.5))
        tone(t, (p.X % size == 0) | (p.Y % size == 0), shade(f, -0.30), 0.55)
    if accent:
        a = rgb(accent)
        if mode == "tile":
            r = hsh(p.X // size, p.Y // size, 87)
            m = (r > 0.80) & (p.Y % 8 < 3) & (p.n3 > 0.12)
            tone(t, m, a, 0.55)
        else:
            fx, fy = np.abs(p.X % 24 - 12), np.abs(p.Y % 24 - 12)
            tone(t, (fx + fy == 6) | (fx + fy == 1), a, 0.55)
    return t


def vinyl(p: Pad, c="#aebdb8", seam: int = 80) -> np.ndarray:
    f = rgb(c)
    t = pick(np.clip(p.n1 * 0.5 + p.n3 * 0.5, 0, 0.999), [shade(f, -0.07), f, shade(f, 0.07), shade(f, 0.14)])
    t[p.n3 < 0.05] = shade(f, -0.16)
    t[(p.X % seam == 0)] = shade(f, -0.26)
    t[(p.X % seam == 1)] = shade(f, 0.22)
    scuff = (hsh(p.X // 13, p.Y, 89) > 0.992)
    tone(t, scuff, rgb("#6d7d8d"), 0.4)
    return t


def rubber(p: Pad, c="#474a58") -> np.ndarray:
    f = rgb(c)
    t = pick(np.clip(p.n1 * 0.4 + p.n3 * 0.6, 0, 0.999), [shade(f, -0.10), f, f, shade(f, 0.06)])
    s = p.n3
    t[(s > 0.962) & (s < 0.980)] = rgb("#6f8ab0")
    t[(s > 0.980) & (s < 0.988)] = rgb("#c9a24a")
    t[s > 0.992] = rgb("#a7a7b2")
    # puzzle edges
    fx, fy = p.X % 48, p.Y % 48
    notch_x = np.where((p.Y // 6) % 2 == 0, 0, 3)
    notch_y = np.where((p.X // 6) % 2 == 0, 0, 3)
    t[(fx == notch_x) | (fy == notch_y)] = shade(f, -0.30)
    return t


def hardwood(p: Pad, c="#c08a52") -> np.ndarray:
    """Narrow sprung boards of a sports floor, two coats of varnish."""
    f = rgb(c)
    row = p.Y // 5
    off = (hsh(row, row * 0, 91) * 70).astype(int)
    r = hsh((p.X + off) // 70, row, 92)
    t = pick(np.clip(r * 0.62 + p.n1 * 0.38, 0, 0.999), [shade(f, -0.09), f, shade(f, 0.07), shade(f, 0.15), shade(f, 0.03)])
    tone(t, p.Y % 5 == 4, shade(f, -0.34), 0.60)
    tone(t, (p.X + off) % 70 == 0, shade(f, -0.34), 0.60)
    tone(t, hsh(p.X // 11, p.Y, 93) > 0.93, shade(f, -0.16), 0.6)
    return t


def planks(p: Pad, c="#8f6448") -> np.ndarray:
    with p.old():
        return MP.planks(c)


def concrete(p: Pad, c1="#928a86", c2="#a29a92", slab: int = 40) -> np.ndarray:
    with p.old():
        return MP.concrete(c1, c2, slab)
