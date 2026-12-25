"""What all place_*.py painters share: colours, a canvas whose corner is the corner of the object, oblique boxes,
round things, rows of books, the register the atlas is packed from.

Coordinates run from the top left corner of the object; y = height is the first row below its foot.
"""
from __future__ import annotations

import numpy as np

from px import INK, Img, dither, fbm, lerp_c, ramp, rgb, rng, shade, text, text_width  # noqa: F401  used by the painters

STONE, PLASTER, TILE, AWN = ramp("stone"), ramp("plaster"), ramp("tile"), ramp("awning")
TRACK, LEAF, SKY, WOOD, SKIN = ramp("track"), ramp("leaf"), ramp("sky"), ramp("wood"), ramp("skin")
STEEL, RED, ORG, INKR, VIO = ramp("steel"), ramp("red"), ramp("orange"), ramp("ink"), ramp("violet")
DENIM, SICK = ramp("denim"), ramp("sick")
LED = rgb("#8ff0b0")                                       # the small green lamps of the old quad
WHITE = PLASTER[4]
PAD = 6

PIECES: dict[str, tuple[Img, int, int, str]] = {}          # name -> canvas, pivot on that canvas, kind


class Cv(Img):
    """Canvas with room for the outline around it; (0, 0) is the corner of the object itself."""

    def __init__(self, w: int, h: int, pad: int = PAD):
        super().__init__(w + 2 * pad, h + 2 * pad)
        self.p, self.ow, self.oh = pad, w, h
        self.ink = np.zeros((self.h, self.w, 4), np.uint8)  # outline pixels drawn so far, with their colour

    def put(self, x, y, c, a=255):
        super().put(int(x) + self.p, int(y) + self.p, c, a)

    def at(self, x, y):
        return tuple(int(v) for v in self.a[y + self.p, x + self.p])

    def rect(self, x, y, w, h, c, a=255):
        super().rect(int(x) + self.p, int(y) + self.p, int(w), int(h), c, a)

    def blend(self, x, y, w, h, c, alpha):
        super().blend(x + self.p, y + self.p, w, h, c, alpha)

    def disc(self, cx, cy, rx, ry, c, a=255):
        super().disc(cx + self.p, cy + self.p, rx, ry, c, a)

    def poly(self, pts, c, a=255):
        super().poly([(x + self.p, y + self.p) for x, y in pts], c, a)

    def clear(self, x, y, w, h):
        self.a[y + self.p:y + self.p + h, x + self.p:x + self.p + w] = 0

    def lay(self, src: Img, x: int = 0, y: int = 0, ink: bool = True) -> None:
        """Put another canvas on top, with its own outline so that it stands off from what is behind it."""
        assert (src.w, src.h, src.p, x, y) == (self.w, self.h, self.p, 0, 0), "layers have the size of the canvas"
        if ink:
            src.outline()
        super().blit(src, 0, 0)
        m = src.a[:, :, 3] > 0
        self.ink[m] = src.ink[m]

    def outline(self, *args, **kw) -> None:
        """One pixel around everything, but not a second one around layers that brought theirs along."""
        old = (self.ink[:, :, 3] > 0) & (self.ink == self.a).all(axis=2)
        t = Img(self.w, self.h)
        t.a = self.a.copy()
        t.a[old] = 0
        fill = self.a[:, :, 3] > 0
        Img.outline(t, *args, **kw)
        m = (t.a[:, :, 3] > 0) & ~fill
        self.a[m] = t.a[m]
        self.ink[m] = t.a[m]

    def twin(self) -> "Cv":
        out = Cv(self.ow, self.oh, self.p)
        out.a, out.ink = self.a.copy(), self.ink.copy()
        return out


def add(name: str, s: Cv, px: int | None = None, foot: int | None = None, kind: str = "stand", up: int = 0, ink: bool = True) -> None:
    """kind: stand = pivot under the foot; flat = lies on the floor, pivot in the middle row; wall = hangs, the pivot is on
    the floor below, `up` pixels lower than the sprite; top = drawn over people, pivot on the same ground point as its trunk."""
    assert name not in PIECES, name
    if ink:
        s.outline()
    if foot is None:
        foot = s.oh // 2 if kind == "flat" else s.oh + up
    PIECES[name] = (s, s.p + (s.ow // 2 if px is None else px), s.p + foot, kind)


# --------------------------------------------------------------------------
# Solid things
# --------------------------------------------------------------------------
def box(s: Img, x: int, y: int, w: int, d: int, h: int, top, front) -> None:
    """Same oblique box as in props.py: front-bottom-left corner (x, y), y = first row below it, d = depth seen from above."""
    s.rect(x, y - h - d, w, d, top)
    s.hl(x, y - h - d, w, shade(top, 0.25))
    s.vl(x, y - h - d, d, shade(top, 0.18))
    s.rect(x, y - h, w, h, front)
    s.vl(x + w - 1, y - h, h, shade(front, -0.22))
    s.vl(x, y - h, h, shade(front, 0.12))
    s.hl(x, y - h, w, shade(front, 0.3))
    s.hl(x, y - 1, w, shade(front, -0.28))


def plate(s: Img, x, y, w, h, c, lit=0.25, dark=-0.25) -> None:
    """Raised flat panel: light on the upper and left edge, shade on the other two."""
    s.rect(x, y, w, h, c)
    s.hl(x, y + h - 1, w, shade(c, dark))
    s.vl(x + w - 1, y, h, shade(c, dark))
    s.hl(x, y, w, shade(c, lit))
    s.vl(x, y, h - 1, shade(c, lit * 0.6))


def pit(s: Img, x, y, w, h, c) -> None:
    """Recess: the shade falls in from the upper left."""
    s.rect(x, y, w, h, c)
    s.hl(x, y, w, shade(c, -0.4))
    s.vl(x, y, h, shade(c, -0.3))
    s.hl(x, y + h - 1, w, shade(c, 0.12))


def tube(s: Img, x, y, w, h, tones) -> None:
    """Upright round thing. tones run dark -> light, at least three of them."""
    n = len(tones)
    for i in range(w):
        t = (i + 0.5) / w
        k = n - 2 if t < 0.16 else n - 1 if t < 0.42 else n - 2 if t < 0.62 else max(0, n - 3) if t < 0.84 else max(0, n - 4)
        s.vl(x + i, y, h, tones[k])


def bar(s: Img, x, y, w, c) -> None:
    """Lying tube two pixels thick."""
    s.hl(x, y, w, shade(c, 0.3))
    s.hl(x, y + 1, w, shade(c, -0.18))


def leg(s: Img, x, y, h, c=None, w: int = 2) -> None:
    """Furniture leg, y = first row below it."""
    c = c or STEEL[2]
    s.rect(x, y - h, w, h, c)
    s.vl(x, y - h, h, shade(c, 0.35))
    s.hl(x, y - 1, w, INKR[1])


def ring(s: Img, cx: float, cy: float, r: float, c, squash: float = 1.0, thick: float = 1.0) -> None:
    yy, xx = np.mgrid[0:s.h, 0:s.w]
    k = getattr(s, "p", 0)
    d = np.hypot(xx + 0.5 - cx - k, (yy + 0.5 - cy - k) / squash)
    m = (d <= r) & (d > r - thick)
    s.a[m] = (c[0], c[1], c[2], 255)


# --------------------------------------------------------------------------
# Small things people leave lying about
# --------------------------------------------------------------------------
SPINES = [RED[2], SKY[3], TILE[2], AWN[2], VIO[2], PLASTER[3], ORG[1], SKY[2], TILE[1], WOOD[3]]


def books(s: Img, x: int, y: int, w: int, h: int, tag: str, gap: float = 0.12, tones=None) -> None:
    """A shelf board's worth of books standing on row y - 1, at most h high; some lean, some are missing."""
    r = rng(tag)
    tones = tones or SPINES
    end, last = x + w, None
    while x < end:
        if r.random() < gap and x > end - w + 2:
            x += int(r.integers(2, 6))
            continue
        k = min(int(r.choice([2, 2, 3, 3, 4])), end - x)
        t = int(r.integers(max(2, h - 3), h + 1))
        c = tones[int(r.integers(0, len(tones)))]
        if c == last:
            c = shade(c, -0.2)
        last = c
        s.rect(x, y - t, k, t, c)
        s.vl(x, y - t, t, shade(c, 0.28))
        if k > 2 and t > 5:
            s.rect(x + 1, y - t + 2, k - 1, 1, shade(c, 0.55))
        x += k


def sheet(s: Img, x, y, w, h, c=None, lines=None, tag: str = "p") -> None:
    """A page with some writing on it."""
    c = c or WHITE
    s.rect(x, y, w, h, c)
    s.hl(x, y + h - 1, w, shade(c, -0.18))
    r = rng(tag)
    for j in range(1, h - 1, 2):
        s.hl(x + 1, y + j, max(1, int(r.integers(w // 2, max(w // 2 + 1, w - 1)))), lines or SKY[3])


def mug(s: Img, x, y, c, w: int = 3, h: int = 4) -> None:
    """y = row below it."""
    s.rect(x, y - h, w, h, c)
    s.hl(x, y - h, w, WOOD[0])
    s.vl(x, y - h + 1, h - 1, shade(c, 0.4))
    s.put(x + w, y - h + 1, shade(c, -0.2))
    s.put(x + w, y - h + 2, shade(c, -0.2))


def screen(s: Img, x, y, w, h, on=None, frame=None) -> None:
    frame = frame or INKR[2]
    s.rect(x, y, w, h, frame)
    s.hl(x, y, w, shade(frame, 0.25))
    g = on or STEEL[0]
    s.rect(x + 1, y + 1, w - 2, h - 3, g)
    if on is None:
        s.line(x + 2, y + h - 4, x + min(w - 3, h - 2), y + 1, STEEL[1])


def leaves(s: Cv, cx, cy, rx, ry, tag: str, tones=None, flower=None, amount: float = 0.0) -> None:
    """Small bush: lumps lit from the upper left, one tone per leaf cluster."""
    tones = tones or LEAF[:5]
    h, w = s.h, s.w
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    n = fbm(w, h, 6, tag, 2)
    u, v = (xx + 0.5 - cx - s.p) / rx, (yy + 0.5 - cy - s.p) / ry
    d = u * u + v * v
    m = d < 0.72 + (n - 0.5) * 1.1 + 0.18
    lum = 0.52 - u * 0.24 - v * 0.34 + (n - 0.5) * 0.9
    k = np.clip((lum * len(tones)).astype(int), 0, len(tones) - 1)
    for i, c in enumerate(tones):
        q = m & (k == i)
        s.a[q, :3], s.a[q, 3] = c, 255
    if flower:
        spots = rng(tag + "f").random((h, w))
        q = m & (spots < amount) & (k >= 1)
        for yy_, xx_ in zip(*np.nonzero(q)):
            c = flower[(int(xx_) + int(yy_)) % len(flower)]
            s.a[yy_, xx_, :3] = c
