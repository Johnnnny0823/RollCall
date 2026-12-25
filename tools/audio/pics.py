"""Waveform and spectrogram pictures, drawn with Pillow. The only way this project can look at its sound."""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw

from dsp import SR

INK, PAPER, WAVE, MARK = (224, 220, 210), (22, 20, 28), (122, 196, 170), (232, 150, 80)
FMIN, FMAX = 40.0, 20000.0


def _heat(v: np.ndarray) -> np.ndarray:
    """0..1 to a dark-to-light ramp whose lightness rises evenly."""
    stops = np.array([[22, 20, 28], [44, 40, 90], [116, 52, 118], [206, 84, 88], [246, 164, 92], [255, 244, 206]], float)
    x = np.clip(v, 0, 1) * (len(stops) - 1)
    i = np.minimum(x.astype(int), len(stops) - 2)
    f = (x - i)[..., None]
    return (stops[i] * (1 - f) + stops[i + 1] * f).astype(np.uint8)


def spectrogram(x: np.ndarray, w: int, h: int, floor: float = -96.0, size: int = 2048) -> Image.Image:
    """Log-frequency power picture, 0 dB = full-scale sine."""
    m = x if x.ndim == 1 else x.mean(axis=0)
    pad = np.concatenate([np.zeros(size // 2), m, np.zeros(size)])
    at = np.linspace(0, len(m) - 1, w).astype(int)
    win = np.hanning(size)
    f = np.fft.rfftfreq(size, 1 / SR)
    rows = np.geomspace(FMAX, FMIN, h)
    lo = np.searchsorted(f, rows * (FMIN / FMAX) ** (0.5 / h))
    hi = np.maximum(np.searchsorted(f, rows * (FMAX / FMIN) ** (0.5 / h)), lo + 1)
    hi = np.minimum(hi, len(f))
    lo = np.minimum(lo, hi - 1)
    out = np.empty((h, w))
    for a in range(0, w, 200):
        seg = pad[at[a:a + 200][:, None] + np.arange(size)] * win
        p = np.abs(np.fft.rfft(seg, axis=1)) ** 2 * (4 / win.sum() ** 2)
        c = np.concatenate([np.zeros((p.shape[0], 1)), np.cumsum(p, axis=1)], axis=1)
        out[:, a:a + 200] = ((c[:, hi] - c[:, lo]) / (hi - lo)).T
    v = 10 * np.log10(out + 1e-14)
    return Image.fromarray(_heat((v - floor) / (0 - floor) * 1.18), "RGB")


def waveform(x: np.ndarray, w: int, h: int) -> Image.Image:
    im = Image.new("RGB", (w, h), PAPER)
    d = ImageDraw.Draw(im)
    s = x if x.ndim == 2 else x[None]
    row = h // s.shape[0]
    for c, ch in enumerate(s):
        mid = row * c + row // 2
        d.line([(0, mid), (w, mid)], fill=(70, 66, 80))
        for lev in (1.0, 0.5):
            for sgn in (-1, 1):
                y = mid - sgn * lev * (row / 2 - 2)
                d.line([(0, y), (w, y)], fill=(44, 41, 54))
        edge = np.linspace(0, len(ch), w + 1).astype(int)
        for i in range(w):
            seg = ch[edge[i]:max(edge[i + 1], edge[i] + 1)]
            if seg.size:
                d.line([(i, mid - float(seg.max()) * (row / 2 - 2)), (i, mid - float(seg.min()) * (row / 2 - 2))], fill=WAVE)
    return im


def sheet(items, path: str, w: int = 1500, wave_h: int = 90, spec_h: int = 260, cols: int = 1, marks=None, floor: float = -96.0) -> None:
    """items = [(title, samples)]. Stacks waveform over spectrogram for each, with time and frequency ticks."""
    left, top, gap = 44, 18, 20
    cw = (w - 10) // cols
    pw = cw - left - 8
    block = top + wave_h + spec_h + gap
    rows = -(-len(items) // cols)
    im = Image.new("RGB", (w, rows * block + 8), PAPER)
    d = ImageDraw.Draw(im)
    for k, (title, x) in enumerate(items):
        ox, oy = (k % cols) * cw + left, (k // cols) * block + 4
        n = x.shape[-1]
        d.text((ox, oy), title, fill=INK)
        im.paste(waveform(x, pw, wave_h), (ox, oy + top))
        im.paste(spectrogram(x, pw, spec_h, floor, 2048 if n > SR else 1024), (ox, oy + top + wave_h))
        for f in (100, 300, 1000, 3000, 10000):
            y = oy + top + wave_h + int(math.log(FMAX / f) / math.log(FMAX / FMIN) * spec_h)
            d.line([(ox - 4, y), (ox, y)], fill=INK)
            d.text((ox - 40, y - 6), f"{f}" if f < 1000 else f"{f // 1000}k", fill=INK)
        dur = n / SR
        step = next(s for s in (0.02, 0.05, 0.1, 0.25, 0.5, 1, 2, 5, 10) if dur / s <= 16)
        t = 0.0
        while t <= dur + 1e-6:
            px = ox + int(t / dur * (pw - 1))
            base = oy + top + wave_h + spec_h
            d.line([(px, base), (px, base + 4)], fill=INK)
            d.text((px - 8, base + 4), f"{t:g}", fill=INK)
            t = round(t + step, 6)
        for m in (marks or []):
            if m < dur:
                px = ox + int(m / dur * (pw - 1))
                d.line([(px, oy + top), (px, oy + top + wave_h)], fill=MARK)
    im.save(path)
