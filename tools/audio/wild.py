"""Throats of version 0.4: the wailer, the runner, a baby, and the people of the fair before and after.

One bank, "wild". The rule of the afternoon holds here too: nothing is a word in any language, and nothing is
louder than a scream of version 0.3. The wail is worse than a scream for other reasons: it is breathed in first,
it has two voices, its throat changes size while it sounds, and it does not run out of air.
"""
from __future__ import annotations

import math

import numpy as np

import throats as h
import voices as v
from dsp import SR, curve, drift, fade, filt, modes, ns, put, saturate, tilted, white
from objects import burst, crackle, mixed, small_room, thump
from outbreak import place
from street import _whoomp, soft

h.PEOPLE["c"] = (1.38, 318.0, 1350.0, 0.34)              # a child of about seven
v.CAST["suit"] = (116.0, 0.97, 0.30, 0.080, "oa@eao")    # about 45, careful voice, not enough air


def sized(points, sizes, n: int, r, loose: float = 0.04) -> np.ndarray:
    """A mouth whose throat changes length: sizes = [(seconds, factor)], 1 = a man."""
    tr = h.mouth(points, n, 1.0, r, loose)
    t = np.arange(tr.shape[1]) * h.HOP / SR
    return tr * np.interp(t, [p[0] for p in sizes], [p[1] for p in sizes])


# --------------------------------------------------------------------------
# The changed ones
# --------------------------------------------------------------------------
@soft("wild", 3, -14.9, pitch=0.02)
def wail(r, i):
    """Air goes in, much too long. Then two voices out of one throat: they start far apart, close in on each
    other until they beat like a motor, and part again. It stops because something shuts, not for lack of breath."""
    suck, d = r.uniform(0.34, 0.42), r.uniform(1.95, 2.25)
    n = ns(d)
    x = np.zeros(ns(suck + d + 0.5))
    k = ns(suck)
    tr = sized([(0, "@"), (suck, "u")], [(0, 1.05), (suck, 0.80)], k, r)
    y = h.air(k, curve([(0, 0), (suck * 0.8, 1.0), (suck, 0.15)], k) ** 1.6 * h.shiver(k, r, 23, 0.35), tr, r, 1.6, 6200.0, 240.0) * 0.55
    t, gap = 0.02, 0.055                                 # the folds knock while the air goes past them, faster and faster
    while t < suck - 0.01:
        put(y, h.spit(r, 1.4), t, 0.25 + 1.1 * t)
        t += gap
        gap = max(0.007, gap * 0.86)
    put(x, y, 0.0, 0.75)

    up = 0.30 + 0.05 * i
    top = (930.0, 1010.0, 880.0)[i % 3]
    a = curve([(0, 185), (0.05, 215), (up * 0.6, top * 0.62), (up, top), (d * 0.45, top * 1.09), (d * 0.75, top * 1.05), (d - 0.05, top * 1.19), (d, top * 0.8)], n)
    shake = drift(n, r, 0.05, -1, 1) * 0.5 + np.sin(2 * math.pi * np.cumsum(np.linspace(9.0, 17.0, n) * (1 + 0.35 * drift(n, r, 0.10, -1, 1))) / SR) * 0.5
    a = a * (1 + shake * curve([(0, 0.0), (up, 0.012), (d * 0.6, 0.040), (d, 0.065)], n))
    if i % 3 == 1:                                       # the second voice comes from below
        gap2 = curve([(0, 0.62), (up, 0.707), (d * 0.34, 0.80), (d * 0.52, 0.935), (d * 0.66, 0.950), (d * 0.80, 0.74), (d, 0.53)], n)
    else:
        gap2 = curve([(0, 1.5), (up, 1.414), (d * 0.34, 1.33), (d * 0.52, 1.075), (d * 0.66, 1.055), (d * 0.80, 1.26), (d, 1.62)], n)
    env = curve([(0, 0), (0.02, 0.35), (up, 0.95), (d * 0.6, 1.0), (d - 0.03, 1.0), (d - 0.006, 0.6), (d, 0)], n) * (0.82 + 0.18 * drift(n, r, 0.08, 0, 1))
    size = [(0, 0.80), (up, 0.98), (d * 0.45, 1.30), (d * 0.62, 0.84), (d * 0.85, 1.22), (d, 0.75)]
    pts = [(0, "u"), (up, "A"), (d * 0.45, "ae"), (d * 0.62, "o"), (d * 0.85, "A"), (d, "u")]
    torn = h.patches(n, r, 3, 0.10, 0.26, 0.25, 0.95)
    one = h.voice(a, env, sized(pts, size, n, r), r, tilt=0.58, breath=0.30 + 0.7 * torn, rough=np.clip(0.42 + 0.35 * torn, 0, 0.85), rate=71.0, jitter=0.012, shimmer=0.12,
                  sub=h.patches(n, r, 2, 0.15, 0.4) * 0.55, chaos=torn * 0.4, wander=0.022, wide=1.5, first=0.6)
    two = h.voice(a * gap2, env * curve([(0, 0), (up * 0.8, 0.2), (up + 0.1, 0.9), (d * 0.8, 0.8), (d, 0.45)], n), sized(pts, [(t0, s * 1.12) for t0, s in size], n, r), r, tilt=0.80, breath=0.25,
                  rough=0.22, rate=53.0, jitter=0.010, shimmer=0.08, wander=0.016, wide=1.4, first=0.7)
    low = h.voice(np.linspace(64, 47, n) * (1 + 0.12 * drift(n, r, 0.1, -1, 1)), env ** 0.7, sized([(0, "o"), (d, "a")], [(0, 0.74), (d, 0.80)], n, r), r, 1.05, 0.5, rough=0.3, rate=27, jitter=0.07, shimmer=0.3, sub=0.4, chaos=0.25)
    y = one + 0.85 * two + 0.40 * low + h.air(n, env ** 1.5, sized(pts, size, n, r), r, 1.8, 9500.0, 1300.0) * 0.24
    put(x, fade(saturate(filt(y, ("hp", 95, 0.7), ("pk", 3100, 0.8, 7.5)) * 0.50, 2.0), 0.004, 0.006), suck, 1.0)
    put(x, h.spit(r, 1.5), suck + d + 0.004, 0.8)
    put(x, thump(ns(0.12), 105, 0.05), suck + d, 0.18)
    return place(filt(x, ("lp", 10500, 0.6)), r, 2.0, 0.30, 0.35, 0.09, 0.30, 0.75)


def _soles(r, g: float) -> np.ndarray:
    """A bare foot thrown at the ground."""
    return (mixed(thump(ns(0.12), r.uniform(92, 110), 0.055, 0.5) * 0.9, burst(ns(0.07), r, r.uniform(780, 1050), 0.7, 0.028), burst(ns(0.03), r, 2600, 0.7, 0.008) * 0.5)) * g


@soft("wild", 3, -17.5, pitch=0.05)
def sprint(r, i):
    """It drops its shoulders, and then it is a runner: snarl on the first step, feet much too fast."""
    x = np.zeros(ns(1.5))
    d = r.uniform(0.62, 0.78)
    n = ns(d)
    f = curve([(0, 78), (0.10, 150), (d * 0.45, 205), (d * 0.8, 165), (d, 88)], n) * (1 + 0.08 * drift(n, r, 0.06, -1, 1))
    env = curve([(0, 0), (0.05, 0.8), (d * 0.4, 1.0), (d * 0.8, 0.6), (d, 0)], n) * h.shiver(n, r, 17, 0.28)
    tr = sized([(0, "m"), (0.10, "ae"), (d * 0.6, "e"), (d, "@")], [(0, 0.86), (d, 0.93)], n, r)
    y = h.voice(f, env, tr, r, 0.95, 0.75, rough=0.55, rate=38, jitter=0.05, shimmer=0.28, sub=0.45, chaos=0.30, wide=1.4)
    y += h.air(n, env, tr, r, 1.8, 8000.0, 500.0) * 0.45
    put(x, y, 0.0, 1.0)
    t, gap = 0.17, 0.205
    for k in range(7):
        put(x, _soles(r, r.uniform(0.75, 1.0)), t, 0.95 * (1.0 - 0.07 * k))
        t += gap * r.uniform(0.94, 1.06)
        gap = max(0.125, gap * 0.87)
    return small_room(fade(x[:ns(t + 0.1)], 0.002, 0.05), r, 0.07)


@soft("wild", 3, -24.0, pitch=0.04)
def wheeze(r, i):
    """Bent over, and its lungs are still a person's lungs: four breaths, each a little longer than the last."""
    x = np.zeros(ns(3.6))
    t = 0.0
    for k in range(4):
        a, b = r.uniform(0.26, 0.31) * (1 + 0.10 * k), r.uniform(0.30, 0.36) * (1 + 0.13 * k)
        n = ns(a)
        tr = sized([(0, "@"), (a, "i")], [(0, 0.92), (a, 1.02)], n, r)
        env = np.sin(math.pi * np.linspace(0, 1, n) ** 0.8) * h.shiver(n, r, 19, 0.4)
        y = h.air(n, env, tr, r, 1.5, 6800.0, 420.0) * 0.8
        y += h.voice(np.linspace(260, 410, n), env ** 2, tr, r, 2.0, 1.2, jitter=0.06, shimmer=0.35, chaos=0.4) * 0.30      # it whistles in there
        put(x, y, t, 0.75)
        t += a + 0.03
        n = ns(b)
        tr = sized([(0, "h"), (b * 0.5, "a"), (b, "@")], [(0, 0.90), (b, 0.84)], n, r)
        env = curve([(0, 0), (0.03, 1), (b * 0.5, 0.7), (b, 0)], n) * h.shiver(n, r, 15, 0.35)
        y = h.air(n, env, tr, r, 1.7, 5200.0, 220.0) * 0.8
        y += h.voice(np.linspace(104, 66, n), env ** 1.3, tr, r, 1.3, 0.8, rough=0.4, rate=29, jitter=0.09, shimmer=0.35, sub=0.4, chaos=0.35) * 0.65
        for _ in range(3):
            put(y, h.spit(r), r.uniform(0.02, b - 0.03), 0.35)
        put(x, y, t, 1.0 - 0.08 * k)
        t += b + r.uniform(0.05, 0.11)
    return fade(x[:ns(t + 0.05)], 0.004, 0.06)


@soft("wild", 3, -20.0, pitch=0.05)
def choke(r, i):
    """Powder in the face: two dry coughs with a voice stuck in them, then it snorts and looks for you by ear."""
    x = np.zeros(ns(1.9))
    t = 0.0
    for k in range(2 + i % 2):
        d = r.uniform(0.16, 0.22)
        n = ns(d)
        tr = sized([(0, "@"), (0.05, "ae"), (d, "o")], [(0, 0.95), (d, 0.86)], n, r)
        env = curve([(0, 0), (0.006, 1.0), (d * 0.35, 0.55), (d, 0)], n)
        y = h.air(n, env, tr, r, 1.9, 7500.0, 260.0) * 1.1
        y += h.voice(np.linspace(210, 95, n), env ** 1.2, tr, r, 0.9, 0.8, rough=0.5, rate=44, jitter=0.07, shimmer=0.3, sub=0.4, chaos=0.4) * 0.8
        put(y, thump(ns(0.08), 118, 0.04), 0.0, 0.5)
        put(x, y, t, 1.0 - 0.12 * k)
        t += d + r.uniform(0.06, 0.12)
    d = 0.62
    n = ns(d)
    tr = sized([(0, "m"), (0.3, "@"), (d, "m")], [(0, 0.88), (d, 0.92)], n, r)
    env = np.sin(math.pi * np.linspace(0, 1, n) ** 0.7) ** 1.3 * h.shiver(n, r, 13, 0.5)
    put(x, h.air(n, env, tr, r, 1.6, 4600.0, 300.0) * 0.8 + h.voice(np.linspace(92, 74, n), env, tr, r, 1.4, 0.6, rough=0.4, rate=26, jitter=0.1, shimmer=0.4, sub=0.5, chaos=0.4) * 0.5, t, 0.6)
    return fade(x[:ns(t + d + 0.03)], 0.0005, 0.05)


@soft("wild", 3, -17.0, pitch=0.04)
def sick_fire(r, i):
    """The fire takes one. It does not scream; a low howl comes up and tears, as if it were surprised."""
    d = r.uniform(1.5, 1.9)
    n = ns(d)
    f = curve([(0, 92), (0.35, 168), (d * 0.45, 236), (d * 0.7, 205), (d, 74)], n) * (1 + 0.07 * drift(n, r, 0.09, -1, 1)) * h.breaks(n, [(d * r.uniform(0.45, 0.6), 0.10, 1.5), (d * 0.78, 0.07, 0.6)], r)
    env = curve([(0, 0), (0.25, 0.6), (d * 0.45, 1.0), (d * 0.75, 0.7), (d, 0)], n) * h.shiver(n, r, 9, 0.22)
    torn = h.patches(n, r, 3, 0.12, 0.3, 0.2, 0.95)
    tr = sized([(0, "m"), (0.35, "o"), (d * 0.5, "a"), (d * 0.8, "o"), (d, "u")], [(0, 0.80), (d * 0.5, 0.92), (d, 0.78)], n, r)
    y = h.voice(f, env, tr, r, 0.95, 0.5 + 0.6 * torn, rough=0.35 + 0.4 * torn, rate=33, jitter=0.03, shimmer=0.2, sub=0.35, chaos=torn * 0.5, wide=1.3) + h.air(n, env, tr, r, 1.8, 7000.0, 500.0) * 0.3
    x = np.zeros(ns(d + 0.6))
    put(x, _whoomp(r, 0.95, 190), 0.0, 0.85)
    put(x, y, 0.16, 0.85)
    m = ns(d)
    put(x, crackle(m, r, 420, 2600, 0.5, curve([(0, 0), (0.2, 1), (d, 0.2)], m), 0.8), 0.15, 0.45)
    return small_room(fade(x, 0.002, 0.2), r, 0.10, 0.6)


# --------------------------------------------------------------------------
# A baby
# --------------------------------------------------------------------------
@soft("wild", 4, -20.0, pitch=0.02)
def baby_cry(r, i):
    """A few weeks old. Every cry uses up all its air; then there is a hiccup, and a pause in which one hopes.
    The top is rounded off: it should pull at people, not hurt them."""
    x = np.zeros(ns(5.4))
    t = 0.0
    base = (438.0, 456.0, 425.0, 470.0)[i % 4]
    size = 1.72 + 0.03 * (i % 4)
    count = (3, 4, 3, 2)[i % 4]
    for k in range(count):
        d = r.uniform(0.62, 0.98) * (0.72 if k == 0 else 1.0)
        n = ns(d)
        p = base * r.uniform(0.95, 1.05) * (1.0 + 0.04 * k)
        f = p * curve([(0, 0.74), (0.07, 1.0), (d * 0.35, 1.07), (d * 0.7, 0.98), (d * 0.9, 0.84), (d, 0.66)], n) * h.shiver(n, r, r.uniform(6.0, 7.5), 0.030, 0.4)
        spots = [(d * r.uniform(0.55, 0.75), 0.05, 1.32)] if k == count - 1 or r.uniform() < 0.3 else []
        f = f * h.breaks(n, spots, r)
        env = curve([(0, 0), (0.05, 0.75), (d * 0.3, 1.0), (d * 0.7, 0.8), (d * 0.92, 0.25), (d, 0)], n) * h.shiver(n, r, 8.0, 0.16)
        tr = h.mouth([(0, "@"), (0.10, "ae"), (d * 0.6, "a"), (d, "@")], n, size, r, 0.03)
        y = h.voice(f, env, tr, r, tilt=1.55 - 0.25 * env, breath=0.26, rough=0.10 + 0.22 * h.patches(n, r, 1, 0.08, 0.2, 0.3, 0.9), rate=44, jitter=0.010, shimmer=0.08, wander=0.014, wide=1.35, nose=0.35)
        put(x, y, t, (0.70, 0.95, 1.0, 0.9)[k])
        t += d + r.uniform(0.05, 0.10)
        for _ in range(int(r.integers(1, 3))):           # the hiccup: air snatched in, with a squeak
            m = ns(r.uniform(0.07, 0.11))
            e = np.sin(math.pi * np.linspace(0, 1, m) ** 0.7)
            u = h.mouth([(0, "@"), (m / SR, "e")], m, size, r)
            put(x, h.air(m, e, u, r, 2.0, 6500.0, 700.0) * 0.5 + h.voice(p * np.linspace(0.95, 1.30, m), e ** 1.6, u, r, 2.0, 0.9, jitter=0.03, shimmer=0.2) * 0.30, t, 0.5)
            t += m / SR + r.uniform(0.03, 0.06)
        t += (r.uniform(0.10, 0.22) if k < count - 2 else r.uniform(0.32, 0.5))
    for k in range(2 + i % 2):                           # and it runs down in small knocks
        d = r.uniform(0.09, 0.14)
        n = ns(d)
        e = np.sin(math.pi * np.linspace(0, 1, n) ** 0.6) ** 1.2
        put(x, h.voice(base * np.linspace(0.92, 0.74, n), e, h.mouth([(0, "@"), (d, "e")], n, size, r), r, 1.9, 0.5, jitter=0.015, shimmer=0.12, nose=0.4), t, 0.40 * 0.8 ** k)
        t += d + r.uniform(0.07, 0.12)
    x = filt(x[:ns(t + 0.05)], ("hp", 210, 0.7), ("pk", 3100, 1.0, -5.0), ("lp", 4600, 0.7))
    return small_room(fade(x, 0.003, 0.05), r, 0.06)


@soft("wild", 3, -30.0, pitch=0.03)
def baby_coo(r, i):
    """It has stopped: a long breath that still catches twice, and a very small voice at the end of it."""
    x = np.zeros(ns(2.0))
    size = 1.75
    t = 0.0
    for d in (0.16, 0.13, 0.34):                         # in, in, in
        n = ns(d)
        e = np.sin(math.pi * np.linspace(0, 1, n) ** 0.8) ** 1.2
        put(x, h.air(n, e, h.mouth([(0, "@"), (d, "e")], n, size, r), r, 2.2, 5200.0, 600.0), t, 0.34)
        t += d + 0.03
    d = r.uniform(0.42, 0.60)
    n = ns(d)
    e = curve([(0, 0), (0.08, 1), (d * 0.5, 0.7), (d, 0)], n) ** 1.2
    tr = h.mouth([(0, "m"), (d * 0.3, ("u", "@", "o")[i % 3]), (d, "m")], n, size, r)
    put(x, h.voice(352.0 * curve([(0, 1.0), (d * 0.3, (1.10, 1.02, 1.16)[i % 3]), (d, 0.80)], n), e, tr, r, 2.3, 0.5, jitter=0.008, shimmer=0.07, nose=0.6) + h.air(n, e, tr, r, 2.4, 4000.0, 500.0) * 0.4, t + 0.06, 0.8)
    return fade(filt(x[:ns(t + d + 0.12)], ("hp", 180, 0.7), ("lp", 4200, 0.7)), 0.01, 0.05)


# --------------------------------------------------------------------------
# The fair
# --------------------------------------------------------------------------
def laugh(sex: str, r, count: int = 0, pitch: float = 1.0) -> np.ndarray:
    """Out of breath from the front to the back; the first ha is the highest but one."""
    x = np.zeros(ns(2.6))
    t = 0.0
    count = count or int(r.integers(4, 8))
    p = pitch * r.uniform(1.25, 1.55)
    word = [["a"], ["ae"], ["@", "a"], ["e"]][int(r.integers(0, 4))]
    step = r.uniform(0.135, 0.175)
    for k in range(count):
        q = p * (1.10 if k == 1 else 1.0) * (1.0 - 0.055 * k)
        put(x, h.talk(sex, r, word, r.uniform(0.085, 0.12), q, 0.32 * (1 - 0.6 * k / count), r.uniform(-0.12, 0.02), "h", 0.55), t, (0.8 if k == 0 else 1.0) * 0.90 ** k)
        t += step * r.uniform(0.92, 1.08) * (1 + 0.03 * k)
    k = ns(0.26)
    put(x, h.gulp(sex, r, k, h.PEOPLE[sex][0]), t + 0.04, 0.16)
    return fade(x[:ns(t + 0.32)], 0.002, 0.04)


for _sex in ("f", "m"):
    soft("wild", 3, -27.0, pitch=0.05, name="laugh_" + _sex)(lambda r, i, s=_sex: small_room(filt(laugh(s, r), ("hp", 120, 0.7), ("lp", 6500, 0.6)), r, 0.05))


@soft("wild", 5, -25.0, pitch=0.05)
def kids(r, i):
    """Giggles, a squeal, one who wants something now, shoes that run past, two of them at once."""
    x = np.zeros(ns(2.6))
    if i == 0:
        put(x, laugh("c", r, 7, 0.95), 0.0)
    elif i == 1:                                         # delight, not fear: round, no roughness, and it bounces
        for t, d, a, b in ((0.0, 0.46, 1.5, 2.7), (0.56, 0.22, 2.3, 1.9)):
            n = ns(d)
            e = np.sin(math.pi * np.linspace(0, 1, n) ** 0.6)
            put(x, h.voice(318.0 * np.linspace(a, b, n), e, h.mouth([(0, "u"), (d * 0.5, "i"), (d, "e")], n, 1.38, r), r, 1.8, 0.3, jitter=0.006, shimmer=0.06), t, 0.9)
        put(x, laugh("c", r, 4, 1.0), 0.86, 0.6)
    elif i == 2:                                         # the same two notes, three times
        for k in range(3):
            put(x, h.talk("c", r, ["a", "@"], 0.15, 1.12, 0.45, 0.02, "m", 0.3), 0.52 * k, 0.8)
            put(x, h.talk("c", r, ["a", "ae"], 0.27 + 0.05 * k, 0.94, 0.45, -0.06, "m", 0.3), 0.52 * k + 0.16, 0.9)
    elif i == 3:
        for k in range(10):
            put(x, mixed(burst(ns(0.05), r, r.uniform(1300, 1900), 0.8, 0.018), thump(ns(0.06), 165, 0.03) * 0.5), 0.17 * k * r.uniform(0.97, 1.03), 0.5 * math.sin(math.pi * (k + 1) / 11))
        put(x, laugh("c", r, 5, 1.05), 0.42, 0.7)
    else:
        put(x, laugh("c", r, 5, 0.9), 0.0, 0.8)
        put(x, h.talk("c", r, ["i", "e"], 0.20, 1.3, 0.4, 0.15, "y", 0.3), 0.50, 0.7)
        put(x, laugh("c", r, 5, 1.12), 0.74, 0.7)
    return small_room(fade(filt(x, ("hp", 200, 0.7), ("lp", 7000, 0.6)), 0.002, 0.05), r, 0.07)


@soft("wild", 3, -22.0, pitch=0.02)
def hawker(r, i):
    """A stall keeper with a battery loudhailer. Three quick syllables thrown away, one that is sung out."""
    x = np.zeros(ns(4.0))
    t = 0.0
    p = (1.45, 1.55, 1.38)[i]
    tune = (((1.0, .13), (1.0, .13), (1.19, .16), (1.0, .62), (0.89, .30)), ((1.19, .14), (1.12, .14), (1.0, .50), (1.12, .13), (1.33, .62)), ((1.0, .12), (1.0, .12), (1.0, .12), (1.26, .20), (1.12, .72)))[i]
    word = ["a", "o", "e", "a", "i"]
    for rep in range(2):
        for k, (q, d) in enumerate(tune):
            put(x, h.talk("m", r, [word[(k + i) % 5], word[(k + i + 1) % 5]] if d > 0.25 else [word[(k + i) % 5]], d, p * q, 0.62, -0.05 if d > 0.4 else 0.02, ("m", "", "y", "h", "")[k], 0.2), t, 0.7 if d < 0.2 else 1.0)
            t += d + 0.015
        t += 0.30
    x = x[:ns(t)]
    y = filt(saturate(filt(x, ("hp", 520, 0.8), ("lp", 3600, 0.8)), 3.0, 0.1), ("hp", 480, 0.8), ("pk", 1500, 2.2, 5.0), ("lp", 4200, 0.8))
    y += crackle(len(y), r, 40, 2700, 0.7, np.ones(len(y)), 0.8) * 0.02
    return place(fade(y, 0.002, 0.05), r, 0.8, 0.12, 0.3, 0.05, 0.12, 0.5)


def calling(sex: str, r) -> np.ndarray:
    """Somebody has let go of a hand and calls the same thing three times. The third time it is hardly a voice."""
    scale, base, _, _ = h.PEOPLE[sex]
    scale *= r.uniform(0.95, 1.05)
    a, b = [("a", "i"), ("o", "e"), ("ae", "u")][int(r.integers(0, 3))]
    first = str(r.choice(["m", "u", "i"]))
    x = np.zeros(ns(4.6))
    t = 0.0
    p = base * r.uniform(1.70, 1.95)
    for k in range(3):
        d1, d2 = r.uniform(0.16, 0.20), r.uniform(0.34, 0.42) * (1 + 0.22 * k)
        n = ns(d1 + d2)
        q = p * (1.0 + 0.16 * k)
        f = curve([(0, q * 0.86), (d1 * 0.6, q), (d1, q * 0.97), (d1 + d2 * 0.25, q * 1.26), (d1 + d2 * 0.7, q * 1.18), (d1 + d2, q * 0.80)], n)
        spots = [(d1 + d2 * r.uniform(0.35, 0.6), 0.05 + 0.03 * k, 0.62 if k == 2 else 1.35)] if k else []
        f = f * h.breaks(n, spots, r) * h.shiver(n, r, 7.5, 0.016 + 0.012 * k)
        env = curve([(0, 0), (0.02, 0.7), (d1 * 0.8, 0.8), (d1, 0.45), (d1 + 0.05, 1.0), (d1 + d2 * 0.75, 0.85), (d1 + d2, 0)], n)
        torn = h.patches(n, r, 1, 0.06, 0.16, 0.45, 1.0) * (0.35 * k)
        tr = h.mouth([(0, first), (0.05, a), (d1 * 0.8, a), (d1 + 0.03, "m"), (d1 + 0.10, b), (d1 + d2, b)], n, scale, r, 0.04)
        y = h.voice(f, env, tr, r, 1.30 - 0.5 * env - 0.08 * k, 0.25 + 0.6 * torn, rough=0.15 + 0.16 * k + 0.2 * torn, rate=54, jitter=0.012, shimmer=0.10, chaos=torn * 0.4, sub=torn * 0.4, wander=0.02, wide=1.4, first=0.8)
        put(x, y, t, 0.82 + 0.09 * k)
        t += d1 + d2 + (0.42 - 0.13 * k) * r.uniform(0.85, 1.15)
    return fade(filt(saturate(x[:ns(t)] * 0.7, 1.9), ("hp", 130, 0.7)), 0.002, 0.05)


for _sex in ("f", "m"):
    soft("wild", 3, -18.0, pitch=0.04, name="calling_" + _sex)(lambda r, i, s=_sex: calling(s, r))


# --------------------------------------------------------------------------
# Voices behind lines of text
# --------------------------------------------------------------------------
@soft("wild", 8, -23.0, pitch=0.03)
def talk_pa_t(r, i):
    """The same announcer, an hour later. Too close to the microphone, too fast, and not breathing."""
    x = v.syllable("pa", i + 2, r, 1.24 + 0.05 * (i % 3), 0.84)
    return v.through_pa(saturate(x * 2.6, 2.2), r)


@soft("wild", 6, -26.5, pitch=0.03)
def talk_suit(r, i):
    return v.syllable("suit", i, r)
