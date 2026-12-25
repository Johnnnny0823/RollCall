"""Tiny pixel-art toolkit shared by every RollCall art script.

Everything the game shows is drawn by these scripts from hand-written pixel maps
and integer geometry. No external images, no filters, no anti-aliasing.
"""
from __future__ import annotations

import json
import os
import zlib

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ART = os.path.join(ROOT, "game", "assets", "art")
DATA = os.path.join(ROOT, "game", "data")
FONT_PATH = os.path.join(ROOT, "game", "assets", "fonts", "Cubic11.ttf")


def rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


# --------------------------------------------------------------------------
# Master palette. Ramps run dark -> light and shift hue (cool shadow, warm light).
# --------------------------------------------------------------------------
RAMPS: dict[str, list[str]] = {
    "ink": ["#17131f", "#241d2d", "#372f40", "#51475a", "#716676"],
    "stone": ["#4a4350", "#6d646d", "#91877f", "#b4a893", "#d2c6ac", "#ebe1c8"],
    "plaster": ["#7d7480", "#a89d9c", "#cdc1b1", "#e8ddc7", "#f8f1de"],
    "tile": ["#1f4746", "#2f6a5f", "#4a8f79", "#73b495", "#a6d3ae", "#d6efcb"],
    "awning": ["#8d5430", "#c98236", "#ecb44a", "#fad676", "#fff0b4"],
    "track": ["#4c1d2c", "#782c36", "#a34340", "#c4604d", "#dd8566", "#f0ad8a"],
    "leaf": ["#14302f", "#1f4a3a", "#356b40", "#5a9149", "#8fb955", "#cbd97a"],
    "sky": ["#141c36", "#22335a", "#345783", "#5287ad", "#86b7ce", "#c6e3e6"],
    "wood": ["#3b2430", "#5e3a39", "#885843", "#b37f55", "#d6a870", "#f0d09c"],
    "skin": ["#7c4439", "#b26e59", "#db9876", "#f2bf99", "#ffe1c4"],
    "orange": ["#8a2f28", "#c94c28", "#ef7a30", "#fba44c", "#ffd08a"],
    "red": ["#54182c", "#8c2536", "#c43c40", "#e56a58", "#f7a38a"],
    "steel": ["#2c3444", "#475468", "#6d7d8d", "#9aa9b1", "#c9d3d3", "#eef3ec"],
    "denim": ["#1f2a45", "#30446a", "#4a6791", "#7292b5", "#a5bfd2"],
    "sick": ["#39424c", "#57656a", "#7f8f88", "#a9b4a2", "#ccd1b9"],
    "violet": ["#2a1f43", "#46356a", "#6b5494", "#9a81bb", "#c9b4da"],
}


def ramp(name: str) -> list[tuple[int, int, int]]:
    return [rgb(h) for h in RAMPS[name]]


INK = rgb("#17131f")


class Img:
    """RGBA integer canvas."""

    def __init__(self, w: int, h: int, fill=None):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)
        if fill is not None:
            self.a[:, :, :3] = fill[:3]
            self.a[:, :, 3] = 255 if len(fill) < 4 else fill[3]

    # -- primitives --------------------------------------------------------
    def put(self, x: int, y: int, c, a: int = 255) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (c[0], c[1], c[2], a)

    def get(self, x: int, y: int):
        return tuple(int(v) for v in self.a[y, x])

    def rect(self, x: int, y: int, w: int, h: int, c, a: int = 255) -> None:
        x0, y0, x1, y1 = max(0, x), max(0, y), min(self.w, x + w), min(self.h, y + h)
        if x1 > x0 and y1 > y0:
            self.a[y0:y1, x0:x1] = (c[0], c[1], c[2], a)

    def hl(self, x: int, y: int, w: int, c) -> None:
        self.rect(x, y, w, 1, c)

    def vl(self, x: int, y: int, h: int, c) -> None:
        self.rect(x, y, 1, h, c)

    def frame(self, x: int, y: int, w: int, h: int, c) -> None:
        self.hl(x, y, w, c)
        self.hl(x, y + h - 1, w, c)
        self.vl(x, y, h, c)
        self.vl(x + w - 1, y, h, c)

    def blend(self, x: int, y: int, w: int, h: int, c, alpha: float) -> None:
        """Mix a colour over existing opaque pixels (baked shadow or glow)."""
        x0, y0, x1, y1 = max(0, x), max(0, y), min(self.w, x + w), min(self.h, y + h)
        if x1 <= x0 or y1 <= y0:
            return
        reg = self.a[y0:y1, x0:x1, :3].astype(np.float32)
        reg += (np.array(c[:3], np.float32) - reg) * alpha
        self.a[y0:y1, x0:x1, :3] = np.clip(reg + 0.5, 0, 255).astype(np.uint8)

    def blend_mask(self, x: int, y: int, mask: np.ndarray, c) -> None:
        """mask: float array 0..1, mixed toward colour c over opaque pixels."""
        h, w = mask.shape
        x0, y0, x1, y1 = max(0, x), max(0, y), min(self.w, x + w), min(self.h, y + h)
        if x1 <= x0 or y1 <= y0:
            return
        m = mask[y0 - y:y1 - y, x0 - x:x1 - x, None].astype(np.float32)
        reg = self.a[y0:y1, x0:x1, :3].astype(np.float32)
        reg += (np.array(c[:3], np.float32) - reg) * m
        self.a[y0:y1, x0:x1, :3] = np.clip(reg + 0.5, 0, 255).astype(np.uint8)

    def disc(self, cx: float, cy: float, rx: float, ry: float, c, a: int = 255) -> None:
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        m = ((xx + 0.5 - cx) / rx) ** 2 + ((yy + 0.5 - cy) / ry) ** 2 <= 1.0
        self.a[m] = (c[0], c[1], c[2], a)

    def line(self, x0: int, y0: int, x1: int, y1: int, c) -> None:
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.put(x0, y0, c)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def poly(self, pts, c, a: int = 255) -> None:
        im = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(im).polygon([tuple(p) for p in pts], fill=255)
        self.a[np.asarray(im) > 127] = (c[0], c[1], c[2], a)

    # -- composition -------------------------------------------------------
    def blit(self, src: "Img", x: int, y: int) -> None:
        x0, y0 = max(0, x), max(0, y)
        x1, y1 = min(self.w, x + src.w), min(self.h, y + src.h)
        if x1 <= x0 or y1 <= y0:
            return
        s = src.a[y0 - y:y1 - y, x0 - x:x1 - x]
        d = self.a[y0:y1, x0:x1]
        sa = s[:, :, 3:4].astype(np.float32) / 255.0
        da = d[:, :, 3:4].astype(np.float32) / 255.0
        oa = sa + da * (1 - sa)
        rgb_ = np.where(oa > 0, (s[:, :, :3] * sa + d[:, :, :3] * da * (1 - sa)) / np.maximum(oa, 1e-6), 0)
        d[:, :, :3] = np.clip(rgb_ + 0.5, 0, 255).astype(np.uint8)
        d[:, :, 3:4] = np.clip(oa * 255 + 0.5, 0, 255).astype(np.uint8)

    def ascii(self, rows, key: dict, x: int = 0, y: int = 0) -> None:
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in ". ":
                    continue
                c = key.get(ch)
                if c is not None:
                    self.put(x + i, y + j, c)

    def crop(self, x: int, y: int, w: int, h: int) -> "Img":
        out = Img(w, h)
        x0, y0, x1, y1 = max(0, x), max(0, y), min(self.w, x + w), min(self.h, y + h)
        if x1 > x0 and y1 > y0:
            out.a[y0 - y:y1 - y, x0 - x:x1 - x] = self.a[y0:y1, x0:x1]
        return out

    def flip(self) -> "Img":
        out = Img(self.w, self.h)
        out.a = self.a[:, ::-1].copy()
        return out

    def copy(self) -> "Img":
        out = Img(self.w, self.h)
        out.a = self.a.copy()
        return out

    def outline(self, dark: float = 0.34, floor=INK, diagonal: bool = False) -> None:
        """One-pixel selective outline: a darker, cooler version of the touching fill."""
        a = self.a
        op = a[:, :, 3] > 0
        acc = np.zeros((self.h, self.w, 3), np.float32)
        cnt = np.zeros((self.h, self.w), np.float32)
        dirs = [(0, 1), (0, -1), (1, 0), (-1, 0)]
        if diagonal:
            dirs += [(1, 1), (1, -1), (-1, 1), (-1, -1)]
        for dy, dx in dirs:
            sh = np.zeros_like(op)
            col = np.zeros((self.h, self.w, 3), np.float32)
            ys, yd = (slice(max(0, -dy), self.h - max(0, dy)), slice(max(0, dy), self.h - max(0, -dy)))
            xs, xd = (slice(max(0, -dx), self.w - max(0, dx)), slice(max(0, dx), self.w - max(0, -dx)))
            sh[yd, xd] = op[ys, xs]
            col[yd, xd] = a[ys, xs, :3]
            m = sh & ~op
            acc[m] += col[m]
            cnt[m] += 1
        m = cnt > 0
        base = acc[m] / cnt[m][:, None]
        f = np.array(floor, np.float32)
        out = base * dark + f * (1 - dark) * 0.9
        a[m, :3] = np.clip(out, 0, 255).astype(np.uint8)
        a[m, 3] = 255

    def tint(self, c, amount: float) -> None:
        m = self.a[:, :, 3] > 0
        reg = self.a[m, :3].astype(np.float32)
        reg += (np.array(c, np.float32) - reg) * amount
        self.a[m, :3] = np.clip(reg + 0.5, 0, 255).astype(np.uint8)

    def save(self, name: str) -> str:
        p = name if os.path.isabs(name) else os.path.join(ART, name)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        Image.fromarray(self.a, "RGBA").save(p, optimize=True)
        return p

    def pil(self) -> Image.Image:
        return Image.fromarray(self.a, "RGBA")


def from_pil(im: Image.Image) -> Img:
    im = im.convert("RGBA")
    out = Img(im.width, im.height)
    out.a = np.array(im)
    return out


# --------------------------------------------------------------------------
# Text drawn with the bundled Cubic 11 pixel font (crisp at multiples of 12).
# --------------------------------------------------------------------------
_fonts: dict[int, ImageFont.FreeTypeFont] = {}


def text(img: Img, s: str, x: int, y: int, c, size: int = 12, spacing: int = 0) -> int:
    f = _fonts.get(size)
    if f is None:
        f = _fonts[size] = ImageFont.truetype(FONT_PATH, size)
    cx = x
    for ch in s:
        w = int(round(f.getlength(ch)))
        im = Image.new("L", (size + 6, size + 8), 0)
        ImageDraw.Draw(im).text((0, 0), ch, font=f, fill=255)
        m = np.asarray(im) > 127
        for yy, xx in zip(*np.nonzero(m)):
            img.put(cx + int(xx), y + int(yy), c)
        cx += w + spacing
    return cx - x


def text_width(s: str, size: int = 12, spacing: int = 0) -> int:
    f = _fonts.get(size)
    if f is None:
        f = _fonts[size] = ImageFont.truetype(FONT_PATH, size)
    return sum(int(round(f.getlength(ch))) + spacing for ch in s) - spacing


# --------------------------------------------------------------------------
# Deterministic noise helpers
# --------------------------------------------------------------------------
def rng(tag: str) -> np.random.Generator:
    return np.random.default_rng(zlib.crc32(tag.encode("utf-8")))


def value_noise(w: int, h: int, cell: int, tag: str) -> np.ndarray:
    """Smooth 0..1 noise, no dependencies."""
    r = rng(tag)
    gw, gh = w // cell + 3, h // cell + 3
    g = r.random((gh, gw)).astype(np.float32)
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    fx, fy = xs / cell, ys / cell
    ix, iy = fx.astype(int), fy.astype(int)
    tx, ty = fx - ix, fy - iy
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    a = g[iy, ix] * (1 - tx) + g[iy, ix + 1] * tx
    b = g[iy + 1, ix] * (1 - tx) + g[iy + 1, ix + 1] * tx
    return a * (1 - ty) + b * ty


def fbm(w: int, h: int, cell: int, tag: str, octaves: int = 3) -> np.ndarray:
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        out += value_noise(w, h, max(2, cell >> o), f"{tag}/{o}") * amp
        tot += amp
        amp *= 0.5
    return out / tot


BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) / 16.0 + 1 / 32.0


def dither(h: int, w: int, ox: int = 0, oy: int = 0) -> np.ndarray:
    ys, xs = np.mgrid[oy:oy + h, ox:ox + w]
    return BAYER[ys % 4, xs % 4]


def lerp_c(a, b, t: float):
    return tuple(int(round(float(a[i]) + (float(b[i]) - float(a[i])) * t)) for i in range(3))


def shade(c, f: float):
    """f<0 darkens toward cool ink, f>0 lightens toward warm white."""
    return lerp_c(c, (30, 22, 48), -f) if f < 0 else lerp_c(c, (255, 246, 220), f)


# --------------------------------------------------------------------------
# Review helpers
# --------------------------------------------------------------------------
def preview(img: Img, path: str, scale: int = 6, bg=(96, 120, 112)) -> str:
    im = Image.new("RGBA", (img.w, img.h), bg + (255,))
    im.alpha_composite(img.pil())
    im = im.resize((img.w * scale, img.h * scale), Image.NEAREST).convert("RGB")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)
    return path


def write_json(name: str, data) -> str:
    p = os.path.join(DATA, name)
    os.makedirs(DATA, exist_ok=True)
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))
    return p
