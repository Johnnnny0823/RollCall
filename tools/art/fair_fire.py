"""Fire and what it leaves on the ground. Flames have no outline: the view adds them as light, so they run from a pale core to a dark red rim."""
from __future__ import annotations

import math

from place_kit import AWN, INKR, ORG, RED, STONE, WHITE, Cv, add, np, rng

BANDS = ((0.0, RED[1]), (0.10, RED[2]), (0.22, ORG[1]), (0.36, ORG[2]), (0.52, ORG[3]), (0.68, AWN[3]), (0.82, AWN[4]), (0.93, WHITE))
# middle of the foot, half width, height (parts of the picture), where in the turn it stands highest, how far the tip swings (px)
TALL = ((0.50, 0.25, 0.96, 0.00, 2.6), (0.27, 0.19, 0.66, 0.38, 2.2), (0.74, 0.19, 0.72, 0.70, 2.4), (0.14, 0.12, 0.36, 0.86, 1.2), (0.87, 0.11, 0.34, 0.22, 1.2))
LOW = ((0.42, 0.20, 0.94, 0.00, 1.8), (0.68, 0.18, 0.76, 0.50, 1.6), (0.20, 0.15, 0.58, 0.72, 1.2), (0.86, 0.12, 0.44, 0.25, 1.0))


def flame(w: int, h: int, t: float, tongues) -> Cv:
    """One picture of a loop, t = 0..1. Everything in it is a sine of whole turns, so the last picture leads into the first."""
    s, turn = Cv(w, h), 2 * math.pi
    yy, xx = np.mgrid[0:s.h, 0:s.w].astype(np.float32)
    xx, yy = xx + 0.5 - s.p, yy + 0.5 - s.p
    f = np.full(xx.shape, -1.0, np.float32)
    for foot, half, tall, ph, swing in tongues:
        top = h * tall * (0.84 + 0.16 * math.cos(turn * (t - ph)))
        v = np.clip((h - yy) / top, 0, 1.2)                # 0 at the foot, 1 at the tip
        mid = foot * w + swing * v ** 1.4 * np.sin(turn * (t - ph - v * 0.75))
        k = half * w * np.clip(1 - v, 0, 1) ** 0.75 * (0.80 + 0.55 * np.sin(math.pi * np.clip(v * 1.5 + 0.12, 0, 1)))
        k = k * (1 + 0.16 * np.sin(turn * (v * 1.6 - t + ph)))        # a bulge that runs up the lick
        d = np.abs(xx - mid) / np.maximum(k, 0.01)
        f = np.where((d < 1) & (v < 1), np.maximum(f, (1 - d ** 1.5) * (1.06 - v * 0.95)), f)
    f[yy > h - 2.6 * ((xx - w / 2) / (w / 2)) ** 2] = -1      # the foot is round, it burns on a spot and not on a shelf
    for lim, c in BANDS:
        m = f > lim
        s.a[m, :3], s.a[m, 3] = c, 255
    for i, (x0, y0) in enumerate(((0.34, 0.42), (0.66, 0.36), (0.50, 0.30))):              # scraps of flame that came loose
        at = (t + i / 3) % 1.0
        x, y = round(x0 * w + 2 * math.sin(turn * (at + i / 3))), round(h * y0 * (1 - at))
        if at < 0.75 and not s.at(x, y)[3]:
            s.put(x, y, ORG[2] if at < 0.4 else RED[2])
            if at < 0.4 and h > 20:
                s.put(x, y + 1, ORG[1])
    return s


def scorch(name: str, blobs, tag: str) -> None:
    s, r = Cv(40, 20), rng(tag)
    yy, xx = np.mgrid[0:s.h, 0:s.w].astype(np.float32)
    d = np.full(xx.shape, 9.0, np.float32)
    for cx, cy, rx, ry in blobs:
        d = np.minimum(d, ((xx + 0.5 - cx - s.p) / rx) ** 2 + ((yy + 0.5 - cy - s.p) / ry) ** 2)
    d += r.random(xx.shape) * 0.42                         # the rim breaks up into soot
    for lim, c in ((1.12, INKR[2]), (0.86, INKR[1]), (0.52, INKR[0])):
        m = d < lim
        s.a[m, :3], s.a[m, 3] = c, 255
    for _ in range(16):                                    # ash, and bits that are not quite burnt
        x, y = int(r.integers(5, 35)), int(r.integers(4, 16))
        if s.at(x, y)[3]:
            s.hl(x, y, int(r.integers(1, 3)), [STONE[1], STONE[2], INKR[4]][int(r.integers(0, 3))])
    add(name, s, kind="flat", ink=False)


def draw() -> None:
    for i in range(6):
        add("fire_" + "abcdef"[i], flame(24, 32, i / 6, TALL), ink=False)
    for i in range(4):
        add("fire_low_" + "abcd"[i], flame(24, 16, i / 4, LOW), ink=False)
    scorch("scorch_a", [(19, 10, 17, 9), (31, 12, 8, 6), (8, 8, 7, 5)], "sa")
    scorch("scorch_b", [(14, 11, 13, 8), (28, 9, 11, 8), (36, 14, 4, 3), (4, 14, 3, 2)], "sb")
