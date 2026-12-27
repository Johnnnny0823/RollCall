"""Version 0.7: the new campus. A bronze bell, water round the shins, an old board, a curtain on its rail, high corn;
the refrigerated room, a number that is called in an empty waiting room, and two ducks who have seen nothing."""
from __future__ import annotations

import math

import numpy as np

from dsp import SR, curve, fade, filt, glide, ns, put, saturate, tl, white
from people import _bubble
from street import burst, mixed, place, soft, thump

TAU = 2 * np.pi


@soft("campus", 1, -13.5, pitch=0.0)
def roll_bell(r, i):
    """One stroke. A hand bell the size of a bucket: hum, prime, a minor third above it, and beating between two halves that were never cast quite alike."""
    n = ns(5.2)
    t = tl(n)
    x = np.zeros(n)
    f = 392.0
    for k, a, d in ((0.5, 0.55, 0.75), (1.0, 0.95, 0.95), (1.19, 0.60, 1.3), (1.5, 0.32, 1.7), (2.0, 0.62, 1.9), (2.61, 0.30, 3.0), (3.02, 0.22, 3.8), (4.1, 0.16, 5.2), (5.43, 0.10, 7.5)):
        for off in (0.0, 0.0021 + 0.0007 * k):
            x += np.sin(TAU * f * k * (1 + off) * t + k) * a * 0.5 * np.exp(-t * d)
    put(x, mixed(burst(ns(0.05), r, 2600, 0.6, 0.012) * 0.9, thump(ns(0.10), 210, 0.03) * 0.8), 0.0, 0.7)
    return place(fade(saturate(x, 1.2), 0.0006, 0.5), r, 1.9, 0.2, 0.3, 0.07, 0.2, 0.4)


def _wade(r, gentle: bool) -> np.ndarray:
    """A leg goes in, pushes the water aside and comes out again dripping."""
    d = 0.62 if gentle else 0.50
    n = ns(d + 0.15)
    x = np.zeros(n)
    env = curve([(0, 0), (0.02 if not gentle else 0.07, 1.0), (0.12, 0.45), (0.24, 0.6), (d, 0.0)], n)
    x += filt(white(n, r), ("bp", 1050 if gentle else 1500, 0.45)) * env * (0.20 if gentle else 0.42)
    x += filt(white(n, r), ("hp", 3200, 0.6)) * curve([(0, 0), (0.015, 0.8), (0.07, 0.15), (0.3, 0.0)], n) * (0.05 if gentle else 0.20)
    put(x, thump(ns(0.14), r.uniform(105, 130), 0.05), 0.0, 0.25 if gentle else 0.55)
    for _ in range(16 if gentle else 24):
        put(x, _bubble(r, math.exp(r.uniform(math.log(420), math.log(2400)))), r.uniform(0.02, d - 0.05), r.uniform(0.05, 0.18))
    return place(fade(x, 0.002, 0.08), r, 0.5, 0.07, 0.3, 0.05, 0.1, 0.18)


@soft("campus", 5, -29.0, pitch=0.05)
def step_wade(r, i):
    return _wade(r, False)


@soft("campus", 4, -37.0, pitch=0.05)
def soft_wade(r, i):
    return _wade(r, True)


@soft("campus", 4, -21.0, pitch=0.05)
def creak(r, i):
    """An old board takes the weight, slowly, and lets everybody know."""
    d = r.uniform(0.36, 0.55)
    n = ns(d)
    u = np.linspace(0, 1, n)
    f = curve([(0, 1.0), (0.4 * d, r.uniform(1.18, 1.34)), (d, r.uniform(0.82, 0.95))], n) * r.uniform(300, 390)
    slip = np.clip(np.sin(np.cumsum(f * 0.19) * TAU / SR), 0, 1) ** 3              # stick and slip, not a tone
    x = (glide(f, 0.1) + 0.55 * glide(f * 2.02, 0.4) + 0.28 * glide(f * 3.31, 1.2)) * (0.30 + 0.70 * slip) * np.sin(math.pi * u ** 0.8) ** 0.9
    out = np.zeros(n + ns(0.2))
    put(out, x, 0.0, 0.55)
    put(out, thump(ns(0.12), 116, 0.05), 0.0, 0.45)
    return place(fade(out, 0.004, 0.06), r, 0.5, 0.10, 0.3, 0.04, 0.1, 0.18)


@soft("campus", 3, -25.0, pitch=0.05)
def drape(r, i):
    """Twelve rings along a rail and the cloth after them."""
    n = ns(0.62)
    x = filt(white(n, r), ("bp", 2300, 0.5)) * curve([(0, 0), (0.08, 0.8), (0.30, 1.0), (0.55, 0.0)], n) * 0.30
    at = 0.02
    for k in range(12):
        m = ns(0.07)
        t = tl(m)
        put(x, sum(np.sin(TAU * f * t + p) for f, p in ((3150 + 40 * k, 0.2), (5230, 1.0), (7400, 2.1))) * np.exp(-t * 85), at, r.uniform(0.05, 0.12))
        at += r.uniform(0.028, 0.048)
    return place(x, r, 0.4, 0.06, 0.25, 0.04, 0.1, 0.16)


@soft("campus", 4, -27.0, pitch=0.06)
def corn(r, i):
    """Long dry leaves that close again behind somebody."""
    n = ns(0.55)
    x = np.zeros(n)
    for _ in range(9):
        m = ns(r.uniform(0.05, 0.14))
        put(x, filt(white(m, r), ("bp", r.uniform(2300, 5200), 0.7)) * np.sin(math.pi * np.linspace(0, 1, m)) ** 1.6, r.uniform(0.0, 0.38), r.uniform(0.2, 0.6))
    put(x, thump(ns(0.10), 88, 0.04), 0.01, 0.35)
    return place(fade(x, 0.002, 0.06), r, 0.3, 0.05, 0.3, 0.05, 0.1, 0.12)


@soft("campus", 1, -20.0, pitch=0.0)
def cold_beep(r, i):
    """The refrigerated room does not like to be open."""
    x = np.zeros(ns(1.1))
    for k in range(3):
        m = ns(0.16)
        t = tl(m)
        put(x, (np.sin(TAU * 1975 * t) + 0.25 * np.sin(TAU * 3950 * t)) * np.sin(math.pi * np.linspace(0, 1, m)) ** 0.3, 0.30 * k, 0.6)
    return place(x, r, 0.6, 0.12, 0.25, 0.05, 0.12, 0.25)


@soft("campus", 1, -18.0, pitch=0.0)
def cold_door(r, i):
    """A thick door that sucks at its frame, and a compressor that begins to run behind it."""
    n = ns(1.8)
    x = np.zeros(n)
    put(x, burst(ns(0.10), r, 900, 0.6, 0.03), 0.0, 0.8)
    put(x, thump(ns(0.3), 74, 0.12), 0.03, 1.0)
    x += filt(white(n, r), ("bp", 640, 0.5)) * curve([(0, 0), (0.05, 0.9), (0.5, 0.15), (1.8, 0.0)], n) * 0.5
    t = tl(n)
    x += (np.sin(TAU * 60 * t) + 0.5 * np.sin(TAU * 120 * t + 0.5) + 0.3 * np.sin(TAU * 183 * t)) * curve([(0, 0), (0.5, 0.0), (1.1, 0.35), (1.5, 0.35), (1.8, 0)], n)
    return place(x, r, 0.8, 0.12, 0.3, 0.05, 0.12, 0.2)


@soft("campus", 1, -20.0, pitch=0.0)
def queue(r, i):
    """Two tones out of a small loudspeaker: the next number, please."""
    x = np.zeros(ns(1.5))
    for at, f in ((0.0, 988.0), (0.34, 784.0)):
        m = ns(0.9)
        t = tl(m)
        put(x, (np.sin(TAU * f * t) + 0.35 * np.sin(TAU * 2 * f * t) + 0.12 * np.sin(TAU * 3.01 * f * t)) * np.exp(-t * 4.2), at, 0.6)
    return place(filt(x, ("hp", 300, 0.7), ("lp", 5200, 0.7)), r, 0.7, 0.14, 0.25, 0.05, 0.12, 0.25)


@soft("campus", 3, -26.0, pitch=0.05)
def duck(r, i):
    """Two or three quacks that sound like an opinion."""
    x = np.zeros(ns(1.0))
    at = 0.0
    for k in range(2 + i % 2):
        d = r.uniform(0.13, 0.19)
        m = ns(d)
        f = curve([(0, 1.0), (0.3 * d, 1.18), (d, 0.82)], m) * r.uniform(205, 235) * (1 - 0.06 * k)
        buzz = np.sign(np.sin(np.cumsum(f) * TAU / SR)) * 0.5
        y = filt(buzz, ("bp", 1150, 1.6)) + 0.7 * filt(buzz, ("bp", 2350, 2.0))
        put(x, y * np.sin(math.pi * np.linspace(0, 1, m) ** 0.7) ** 0.7, at, 0.8 - 0.18 * k)
        at += d + r.uniform(0.06, 0.13)
    return place(x, r, 0.7, 0.08, 0.3, 0.05, 0.12, 0.2)


@soft("campus", 2, -19.0, pitch=0.03)
def splash(r, i):
    """Something falls into the water, or somebody."""
    n = ns(1.4)
    x = filt(white(n, r), ("bp", 1300, 0.4)) * curve([(0, 0), (0.012, 1.0), (0.10, 0.4), (0.35, 0.25), (1.2, 0.0)], n) * 0.6
    x += filt(white(n, r), ("hp", 3600, 0.6)) * curve([(0, 0), (0.02, 0.8), (0.18, 0.2), (0.7, 0.0)], n) * 0.3
    put(x, thump(ns(0.25), 92, 0.09), 0.0, 1.0)
    for _ in range(34):
        put(x, _bubble(r, math.exp(r.uniform(math.log(300), math.log(1900)))), r.uniform(0.05, 1.0), r.uniform(0.05, 0.2))
    return place(x, r, 0.9, 0.12, 0.3, 0.05, 0.12, 0.25)
