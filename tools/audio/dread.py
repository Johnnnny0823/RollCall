"""What a quiet night does to somebody who listens: their own heart, words that are left over in the throats
outside, a flat hand on the window, a loudspeaker that breathes. A bank of its own, so the older ones stay as they are."""
from __future__ import annotations

import math

import numpy as np

import throats as h
import voices as v
from dsp import SR, curve, drift, fade, filt, modes, ns, put, saturate, white
from objects import BOOK, board, crackle, mixed, small_room, sound, thump


@sound("dread", 3, -27.0, pitch=0.02)
def heart(r, i):
    """Two beats felt in the ribs more than heard."""
    x = np.zeros(ns(0.62))
    put(x, mixed(thump(ns(0.26), 52, 0.13), filt(thump(ns(0.12), 96, 0.05), ("lp", 240, 0.7)) * 0.45), 0.0, 1.0)
    put(x, mixed(thump(ns(0.22), 60, 0.10), filt(thump(ns(0.10), 110, 0.04), ("lp", 260, 0.7)) * 0.35), 0.235 + 0.012 * i, 0.68)
    return fade(saturate(filt(x, ("lp", 420, 0.7)), 1.6), 0.002, 0.08)


@sound("dread", 3, -21.0, pitch=0.04)
def slap(r, i):
    """A flat, wet hand on a window pane, which then slides down."""
    n = ns(1.25)
    x = np.zeros(n)
    pane = modes(ns(0.5), [(148 * r.uniform(0.96, 1.05), 1.0, 0.20), (231, 0.7, 0.15), (402, 0.5, 0.11), (677, 0.35, 0.08), (1130, 0.2, 0.05), (2300, 0.10, 0.03)], 0.0006, r)
    put(x, mixed(pane, board(ns(0.12), 190, r, 0.05, 1500, 0.4) * 0.7, fade(filt(white(ns(0.03), r), ("bp", 1500, 0.8)), 0.0005, 0.02) * 0.5), 0.0, 1.0)
    m = ns(0.8)
    rub = filt(white(m, r), ("bp", 820 + 160 * i, 7.0)) * np.clip(drift(m, r, 0.05, -0.4, 1.0), 0, 1) * curve([(0, 0), (0.1, 1.0), (0.5, 0.5), (0.8, 0)], m)
    put(x, rub, 0.24, 0.30)
    return small_room(fade(x, 0.0, 0.1), r, 0.14, 0.4)


@sound("dread", 2, -25.0, pitch=0.0)
def pa_breath(r, i):
    """The loudspeakers have no power. Something is close to the microphone all the same."""
    x = np.zeros(ns(4.4))
    for t, inward in ((0.35, True), (1.45, False), (2.75, True)):
        b = v.breath(r, inward)
        long = np.interp(np.linspace(0, len(b) - 1, int(len(b) * 1.8)), np.arange(len(b)), b)
        put(x, long, t, 1.0)
    n = len(x)
    y = v.through_pa(x, r)
    y = y[:n] if len(y) >= n else np.pad(y, (0, n - len(y)))
    y += crackle(n, r, 60, 2600, 0.6, np.clip(drift(n, r, 0.3, -0.5, 1.0), 0, 1), 0.8) * 0.10
    y += np.sin(2 * math.pi * 60 * np.arange(n) / SR) * 0.015
    return fade(y, 0.02, 0.4)


def left_over(sex: str, r) -> np.ndarray:
    """Words somebody was saying when it happened. The mouth still knows them; nobody is behind it any more."""
    x = np.zeros(ns(3.4))
    t = 0.0
    scale = h.PEOPLE[sex][0] * r.uniform(0.92, 0.98)
    for k in range(int(r.integers(4, 7))):
        a, b = [("u", "@"), ("a", "e"), ("o", "a"), ("i", "@"), ("@", "o")][int(r.integers(0, 5))]
        d = r.uniform(0.17, 0.34)
        n = ns(d)
        tr = h.mouth([(0, a), (d, b)], n, scale, r, 0.05)
        env = curve([(0, 0), (0.03, 1.0), (d * 0.7, 0.6), (d, 0)], n) * h.shiver(n, r, 9, 0.35)
        y = h.air(n, env, tr, r, 1.7, 5200.0, 300.0) * 0.8
        f0 = h.PEOPLE[sex][1] * np.linspace(0.74, 0.58, n) * r.uniform(0.95, 1.05)
        y += h.voice(f0, env ** 1.3, tr, r, 2.0, 0.8, rough=0.5, jitter=0.05, shimmer=0.35, chaos=0.35) * r.uniform(0.35, 0.7)
        put(x, y, t, r.uniform(0.6, 1.0))
        t += d + (r.uniform(0.28, 0.5) if r.random() < 0.35 else r.uniform(0.02, 0.09))
    return fade(filt(x[:ns(t + 0.12)], ("hp", 90, 0.7), ("lp", 4200, 0.6)), 0.004, 0.08)


for _sex in ("f", "m"):
    BOOK["left_" + _sex] = {"make": (lambda r, i, s=_sex: left_over(s, r)), "bank": "dread", "takes": 5, "level": -26.0, "loop": False, "pitch": 0.05}
