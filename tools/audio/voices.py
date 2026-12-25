"""Throats without words: breath noise and glottal pulses pushed through moving formants.

Used for the infected (mostly breath, irregular pulses, a slightly too long throat), for the
short syllables that stand in for the companions' speech, and for the crowd in the distance.
"""
from __future__ import annotations

import math

import numpy as np

from dsp import SR, TAU, curve, fade, filt, in_room, modes, ns, pan, put, rng, room_ir, saturate, shape, white

VOWELS = {
    "a": (780, 1260, 2600, 3500), "o": (490, 870, 2500, 3350), "e": (510, 1850, 2560, 3500), "i": (310, 2250, 2950, 3650),
    "u": (345, 760, 2350, 3300), "@": (530, 1430, 2450, 3400), "m": (250, 1050, 2200, 3200),
}
WIDTH = (75.0, 95.0, 150.0, 230.0)
LEVEL = (1.0, 0.62, 0.34, 0.20)
HOP = 256

# pitch in Hz, throat length factor, breathiness, syllable seconds, vowels
CAST = {
    "cen": (228.0, 1.13, 0.20, 0.088, "o@aeu@"),
    "you": (136.0, 0.98, 0.14, 0.092, "a@oe@i"),
    "man": (296.0, 1.20, 0.12, 0.080, "ieaoei"),
    "player": (176.0, 1.05, 0.26, 0.084, "@aeo"),
    "pa": (244.0, 1.13, 0.10, 0.112, "aeoi@e"),
}


def track(points, n: int, scale: float = 1.0) -> np.ndarray:
    """Formant frequencies over time, one column per 256 samples: points = [(seconds, vowel)]."""
    k = n // HOP + 1
    t = np.arange(k) * HOP / SR
    at = [p[0] for p in points]
    return np.stack([np.interp(t, at, [VOWELS[p[1]][j] * scale for p in points]) for j in range(4)])


def hiss(n: int, tr: np.ndarray, r, open_: float = 2.6, floor: float = 0.05, high: float = 6500.0) -> np.ndarray:
    """Breath: white noise shaped by the same formants, much wider than when voiced."""
    f = np.fft.rfftfreq(1024, 1 / SR)
    g = np.full((tr.shape[1], len(f)), floor)
    for j in range(4):
        c, w = tr[j][:, None], WIDTH[j] * open_
        g += LEVEL[j] ** 0.6 / np.sqrt(1 + ((f - c) / w) ** 2)
    g /= np.sqrt(1 + (f / high) ** 6)
    g *= (f / 180.0) / np.sqrt(1 + (f / 180.0) ** 2)
    return shape(white(n, r), g, HOP)


def pulses(n: int, f0, r, jitter: float = 0.0, shimmer: float = 0.0, sub: float = 0.0, start: float = 0.0):
    """Times and strengths of glottal pulses. sub weakens every other one, which roughens the voice."""
    f = np.broadcast_to(np.asarray(f0, float), (n,))
    out, t, i = [], start, 0
    while t < n / SR:
        k = min(n - 1, int(t * SR))
        out.append((t, (1 - sub * (i % 2)) * math.exp(r.normal(0, shimmer)) if shimmer or sub else 1.0))
        t += (1 / f[k]) * max(0.35, 1 + r.normal(0, jitter)) if jitter else 1 / f[k]
        i += 1
    return out


def voiced(n: int, beats, tr: np.ndarray, r, dark: float = 1.0, tight: float = 1.0) -> np.ndarray:
    """Each pulse rings the formants that hold at that moment."""
    out = np.zeros(n + ns(0.05))
    g = ns(0.030)
    t = np.arange(g) / SR
    rise = ns(0.0016)
    env = np.ones(g)
    env[:rise] = 0.5 - 0.5 * np.cos(np.pi * np.arange(rise) / rise)
    env[-ns(0.004):] *= np.linspace(1, 0, ns(0.004))
    for at, amp in beats:
        k = min(tr.shape[1] - 1, int(at * SR / HOP))
        x = np.zeros(g)
        for j in range(4):
            x += LEVEL[j] ** dark * np.exp(-math.pi * WIDTH[j] * tight * t) * np.sin(TAU * tr[j, k] * t)
        i = int(at * SR)
        out[i:i + g] += x * env * amp
    return out[:n]


# --------------------------------------------------------------------------
# The infected
# --------------------------------------------------------------------------
def _throat(x: np.ndarray, r) -> np.ndarray:
    y = filt(x, ("hp", 95, 0.7), ("lp", 7000, 0.6))
    return fade(y, 0.004, 0.03)


def _click(r) -> np.ndarray:
    n = ns(0.014)
    return modes(n, [(r.uniform(1100, 2100), 1.0, 0.009), (r.uniform(2300, 3400), 0.4, 0.005)], 0.0005)


def sick_idle(r) -> np.ndarray:
    """In, a pause that lasts slightly too long, and a long leaking breath out."""
    a, gap, b = r.uniform(0.42, 0.58), r.uniform(0.12, 0.26), r.uniform(0.75, 1.0)
    n = ns(a + gap + b + 0.05)
    s = r.uniform(0.82, 0.93)
    x = np.zeros(n)
    k = ns(a)
    put(x, hiss(k, track([(0, "e"), (a, "@")], k, s * 1.18), r, 2.2, high=5200) * np.sin(np.pi * np.linspace(0, 1, k) ** 0.8) ** 1.4, 0.0, 0.30)
    k = ns(b)
    tr = track([(0, "@"), (b * 0.4, "o"), (b, "u")], k, s)
    env = curve([(0, 0), (0.07, 1), (b * 0.35, 0.72), (b, 0)], k) ** 1.3
    fry = voiced(k, pulses(k, np.linspace(r.uniform(44, 58), r.uniform(24, 32), k), r, 0.22, 0.45, 0.3), tr, r, 0.9, 1.5)
    put(x, (hiss(k, tr, r, 2.4, high=4200) * 0.42 + fry * 0.16) * env, a + gap)
    for _ in range(r.integers(1, 4)):
        put(x, _click(r), r.uniform(0.1, a + gap + b * 0.7), r.uniform(0.03, 0.08))
    return _throat(x, r)


def sick_alert(r) -> np.ndarray:
    """A sniff, then a rising question from too low in the chest."""
    a, b = 0.13, r.uniform(0.55, 0.75)
    n = ns(a + 0.07 + b)
    s = r.uniform(0.80, 0.92)
    x = np.zeros(n)
    k = ns(a)
    put(x, filt(hiss(k, track([(0, "@"), (a, "i")], k, 1.15), r, 2.0), ("hp", 900, 0.7)) * np.linspace(0.1, 1, k) ** 1.5, 0.0, 0.40)
    k = ns(b)
    tr = track([(0, "u"), (b * 0.6, "@"), (b, "a")], k, s)
    p0 = r.uniform(46, 60)
    f0 = curve([(0, p0), (b * 0.7, p0 * 1.7), (b, p0 * 1.55)], k)
    env = curve([(0, 0), (b * 0.45, 0.8), (b * 0.8, 1.0), (b, 0)], k) ** 1.2
    put(x, (voiced(k, pulses(k, f0, r, 0.13, 0.30, 0.35), tr, r, 0.8, 1.2) * 0.34 + hiss(k, tr, r, 2.2) * 0.30) * env, a + 0.07)
    return _throat(x, r)


def sick_chase(r) -> np.ndarray:
    """Forced, torn exhale while running, ending in a grab of air."""
    b, c = r.uniform(0.55, 0.72), r.uniform(0.18, 0.24)
    n = ns(b + 0.04 + c)
    s = r.uniform(0.84, 0.98)
    x = np.zeros(n)
    k = ns(b)
    tr = track([(0, "@"), (b * 0.3, "a"), (b * 0.75, r.choice(["a", "e"])), (b, "@")], k, s)
    p0 = r.uniform(92, 128)
    f0 = curve([(0, p0 * 0.8), (b * 0.25, p0 * 1.18), (b, p0 * 0.72)], k) * (1 + 0.05 * np.sin(TAU * 7 * np.arange(k) / SR))
    rough = 1 - 0.55 * (0.5 + 0.5 * np.sin(TAU * np.cumsum(r.uniform(31, 43) * (1 + 0.2 * np.sin(TAU * 3.1 * np.arange(k) / SR))) / SR)) ** 2
    env = curve([(0, 0), (0.035, 1), (b * 0.6, 0.85), (b, 0)], k)
    put(x, (voiced(k, pulses(k, f0, r, 0.10, 0.28, 0.5), tr, r, 0.7, 1.4) * 0.42 + hiss(k, tr, r, 2.0, high=7500) * 0.44) * env * rough, 0.0)
    k = ns(c)
    put(x, hiss(k, track([(0, "@"), (c, "e")], k, 1.12), r, 2.0) * np.linspace(0.2, 1, k) ** 1.2 * np.linspace(1, 0.6, k), b + 0.04, 0.30)
    return _throat(saturate(x, 1.6), r)


def sick_windup(r) -> np.ndarray:
    """0.46 s of air dragged in, getting louder: the warning before a lunge."""
    n = ns(0.46)
    tr = track([(0, "u"), (0.30, "e"), (0.46, "i")], n, r.uniform(1.0, 1.12))
    x = hiss(n, tr, r, 1.7, high=8500) * np.linspace(0.05, 1, n) ** 1.6
    x += voiced(n, pulses(n, np.linspace(38, 74, n), r, 0.16, 0.4, 0.4), tr, r, 0.6, 1.8) * np.linspace(0, 1, n) ** 2 * 0.16
    return fade(_throat(x, r), 0.01, 0.012)


def sick_lunge(r) -> np.ndarray:
    b = r.uniform(0.40, 0.52)
    n = ns(b)
    s = r.uniform(0.88, 1.0)
    tr = track([(0, "a"), (b * 0.5, "a"), (b, "o")], n, s)
    p0 = r.uniform(135, 165)
    env = curve([(0, 0), (0.008, 1), (0.16, 0.8), (b, 0)], n) ** 1.2
    x = (voiced(n, pulses(n, np.linspace(p0, p0 * 0.5, n), r, 0.09, 0.25, 0.55), tr, r, 0.6, 1.3) * 0.5 + hiss(n, tr, r, 1.8, high=9000) * 0.6) * env
    rough = 1 - 0.5 * (0.5 + 0.5 * np.sin(TAU * r.uniform(46, 58) * np.arange(n) / SR)) ** 2
    return _throat(saturate(x * rough, 2.2), r)


def sick_growl(r) -> np.ndarray:
    """It has seen somebody. Always the same shape, so the ear learns it: a catch in the throat,
    then a rattle that climbs more than an octave while the mouth opens, and stops dead."""
    d = r.uniform(0.66, 0.78)
    n = ns(d)
    s = r.uniform(0.84, 0.96)
    x = np.zeros(n + ns(0.05))
    put(x, _click(r), 0.0, 0.5)
    tr = track([(0, "u"), (d * 0.35, "o"), (d * 0.85, "a"), (d, "a")], n, s)
    p0 = r.uniform(60, 68)
    f0 = curve([(0, p0), (d * 0.30, p0 * 1.12), (d * 0.85, p0 * 2.35), (d, p0 * 2.45)], n)
    env = curve([(0, 0.0), (0.02, 0.55), (d * 0.30, 0.5), (d * 0.88, 1.0), (d - 0.03, 0.9), (d, 0)], n)
    rattle = 1 - 0.7 * (0.5 + 0.5 * np.sin(TAU * np.cumsum(np.linspace(21, 34, n)) / SR)) ** 2
    y = (voiced(n, pulses(n, f0, r, 0.06, 0.22, 0.45), tr, r, 0.65, 1.0) * 0.55 + hiss(n, tr, r, 1.8, high=6000) * 0.22 * np.linspace(0.5, 1, n)) * env * rattle
    put(x, y, 0.03)
    return fade(_throat(saturate(x, 2.0), r), 0.001, 0.02)


def sick_tired(r) -> np.ndarray:
    """Morning light: it lets the chase go in one long, low breath."""
    d = r.uniform(1.15, 1.45)
    n = ns(d)
    tr = track([(0, "a"), (d * 0.35, "o"), (d, "u")], n, r.uniform(0.80, 0.90))
    env = curve([(0, 0), (0.09, 1), (d * 0.4, 0.55), (d, 0)], n) ** 1.2
    p0 = r.uniform(74, 88)
    x = (hiss(n, tr, r, 2.4, high=3600) * 0.45 + voiced(n, pulses(n, np.linspace(p0, p0 * 0.42, n), r, 0.09, 0.3, 0.3), tr, r, 1.0, 1.2) * 0.30) * env
    return _throat(x, r)


def sick_stagger(r) -> np.ndarray:
    """Air knocked out of it."""
    b = r.uniform(0.28, 0.40)
    n = ns(b)
    tr = track([(0, "o"), (b, "u")], n, r.uniform(0.84, 0.95))
    env = curve([(0, 0), (0.012, 1), (0.10, 0.6), (b, 0)], n) ** 1.1
    p0 = r.uniform(80, 105)
    return _throat((voiced(n, pulses(n, np.linspace(p0, p0 * 0.6, n), r, 0.12, 0.3, 0.4), tr, r) * 0.4 + hiss(n, tr, r, 2.2) * 0.5) * env, r)


# --------------------------------------------------------------------------
# People
# --------------------------------------------------------------------------
def syllable(who: str, i: int, r, pitch: float = 1.0, length: float = 1.0) -> np.ndarray:
    """One non-word syllable in that person's voice."""
    f0, scale, breath, dur, vowels = CAST[who]
    d = dur * length * r.uniform(0.92, 1.12)
    n = ns(d)
    v = vowels[i % len(vowels)]
    onset = i % 3
    first = "m" if onset == 0 else ("@" if onset == 1 else v)
    tr = track([(0, first), (d * 0.28, v), (d, r.choice(["@", v]))], n, scale)
    lift = r.uniform(-0.05, 0.07) + (0.05 if i % 2 else -0.03)
    f = f0 * pitch * r.uniform(0.96, 1.05) * np.linspace(1 - lift, 1 + lift, n)
    env = curve([(0, 0), (0.010, 0.9), (d * 0.5, 1.0), (d - 0.028, 0.75), (d, 0)], n)
    x = voiced(n, pulses(n, f, r, 0.006, 0.05), tr, r, 1.15) * env
    x += hiss(n, tr, r, 1.6) * env * breath * 0.35
    if onset == 2:                                                   # soft stop consonant
        k = ns(0.008)
        x[:k] += filt(white(k, r), ("bp", 2600 * scale, 0.9)) * np.linspace(1, 0, k) * 0.25
    return fade(filt(x, ("hp", f0 * 0.6, 0.7), ("lp", 6500, 0.7)), 0.003, 0.012)


def through_pa(x: np.ndarray, r) -> np.ndarray:
    """Horn speaker over a yard, with its echo."""
    y = filt(saturate(filt(x, ("hp", 450, 0.8), ("lp", 3300, 0.8)), 2.6, 0.15), ("hp", 420, 0.8), ("pk", 1100, 2.0, 4.0), ("lp", 3800, 0.8))
    out = np.zeros(len(y) + ns(0.24))
    out[:len(y)] = y
    for lag, g in ((0.085, 0.30), (0.17, 0.16)):
        put(out, filt(y, ("lp", 1700, 0.6)), lag, g)
    return fade(out, 0.0, 0.05)


def gasp(who: str, r, strong: float = 1.0) -> np.ndarray:
    """Caught by the sleeve: a short voiced intake, startled rather than in pain."""
    f0, scale, _, _, _ = CAST[who]
    d = 0.30 * r.uniform(0.9, 1.15)
    n = ns(d)
    tr = track([(0, "@"), (d * 0.3, "a"), (d, "@")], n, scale)
    f = f0 * curve([(0, 1.15), (d * 0.35, 1.55), (d, 1.15)], n)
    env = curve([(0, 0), (0.014, 1), (d * 0.45, 0.8), (d, 0)], n)
    x = (voiced(n, pulses(n, f, r, 0.015, 0.08), tr, r, 0.9) * 0.8 * strong + hiss(n, tr, r, 1.8) * 0.45) * env
    return fade(filt(x, ("hp", 160, 0.7), ("lp", 7000, 0.7)), 0.003, 0.03)


def hum(who: str, r, again: bool = False) -> np.ndarray:
    """A short 'mm' of agreement; the second one is longer and comes down from higher up."""
    f0, scale, _, _, _ = CAST[who]
    d = 0.215 if again else 0.17
    n = ns(d)
    tr = track([(0, "m"), (d, "m")], n, scale)
    env = np.sin(np.pi * np.linspace(0, 1, n)) ** 0.7
    return fade(filt(voiced(n, pulses(n, f0 * (np.linspace(1.12, 0.86, n) if again else np.linspace(1.02, 0.90, n)), r, 0.005), tr, r, 1.5) * env, ("lp", 2200, 0.7)), 0.01, 0.03)


def hurt(r) -> np.ndarray:
    """The player: breath knocked out with a short closed voice in it."""
    d = r.uniform(0.30, 0.40)
    n = ns(d)
    tr = track([(0, "@"), (d * 0.4, "o"), (d, "u")], n, 1.05)
    env = curve([(0, 0), (0.010, 1), (0.09, 0.75), (d, 0)], n) ** 1.2
    x = (voiced(n, pulses(n, 176 * curve([(0, 1.12), (0.06, 1.0), (d, 0.66)], n), r, 0.03, 0.12), tr, r) * 0.7 + hiss(n, tr, r, 2.0) * 0.6) * env
    return fade(filt(x, ("hp", 110, 0.7), ("lp", 6500, 0.7)), 0.002, 0.03)


def breath(r, inward: bool) -> np.ndarray:
    d = r.uniform(0.34, 0.42) if inward else r.uniform(0.40, 0.50)
    n = ns(d)
    if inward:
        tr = track([(0, "@"), (d, "e")], n, 1.15)
        env = np.sin(np.pi * np.linspace(0, 1, n) ** 0.75) ** 1.3
    else:
        tr = track([(0, "a"), (d, "@")], n, 1.02)
        env = curve([(0, 0), (0.05, 1), (d * 0.4, 0.6), (d, 0)], n) ** 1.2
    return fade(filt(hiss(n, tr, r, 2.4, high=5500) * env, ("hp", 260, 0.7)), 0.01, 0.05)


def call(r) -> np.ndarray:
    """Two quick open syllables thrown across a corridor. Not a word."""
    x = np.zeros(ns(0.36))
    for i, (at, p, d, a, b) in enumerate(((0.0, 1.15, 0.11, "@", "e"), (0.14, 1.42, 0.20, "e", "a"))):
        n = ns(d)
        tr = track([(0, a), (d, b)], n, 1.05)
        env = curve([(0, 0), (0.014, 1), (d * 0.6, 0.85), (d, 0)], n)
        put(x, (voiced(n, pulses(n, 172 * p * r.uniform(0.97, 1.04) * np.linspace(1.0, 0.93, n), r, 0.008, 0.05), tr, r, 0.9) + hiss(n, tr, r) * 0.12) * env, at, 0.8 + 0.2 * i)
    return fade(filt(x, ("hp", 130, 0.7), ("lp", 7000, 0.7)), 0.003, 0.03)


def psst(r) -> np.ndarray:
    x = np.zeros(ns(0.34))
    for at, d, g in ((0.0, 0.06, 0.7), (0.10, 0.20, 1.0)):
        n = ns(d)
        put(x, filt(white(n, r), ("bp", r.uniform(5600, 6400), 1.0), ("hp", 2800, 0.7)) * curve([(0, 0), (0.006, 1), (d * 0.5, 0.6), (d, 0)], n), at, g)
    return fade(x, 0.002, 0.03)


def squelch(r, opening: bool) -> np.ndarray:
    """Walkie-talkie carrier: a click and a rush of static."""
    d = 0.10 if opening else 0.20
    n = ns(d)
    x = filt(white(n, r), ("hp", 700, 0.7), ("bp", 1900, 0.6), ("lp", 4200, 0.7)) * (curve([(0, 1), (0.05, 0.45), (d, 0.0)], n) if opening else curve([(0, 0.5), (0.03, 1.0), (0.14, 0.7), (d, 0)], n))
    x = saturate(x, 2.0) * 0.5
    put(x, modes(ns(0.012), [(1500, 0.7, 0.008), (2700, 0.4, 0.005)]), 0.0 if opening else d - 0.03, 0.8)
    return fade(x, 0.0006, 0.012)


def murmur(seconds: float, name: str, talkers: int, near: float, high: float) -> np.ndarray:
    """Many people talking at once, no words in it. Loops. near = share of drier, closer voices."""
    r = rng("murmur " + name)
    n = ns(seconds)
    bank = []
    kinds = ["cen", "you", "man", "player"]
    for i in range(90):                                        # a pool of syllables reused at random
        who = kinds[i % 4]
        bank.append(syllable(who, int(r.integers(0, 12)), r, pitch=r.uniform(0.82, 1.22), length=r.uniform(1.2, 2.1)))
    dry, far = np.zeros((2, n)), np.zeros((2, n))
    for k in range(talkers):
        mine = r.integers(0, len(bank), 7)
        where, close = r.uniform(-0.9, 0.9), r.uniform() < near
        g = r.uniform(0.5, 1.0) * (1.6 if close else 1.0)
        t = r.uniform(0, 2)
        while t < seconds:
            for _ in range(r.integers(3, 12)):                 # one phrase
                x = bank[mine[r.integers(0, 7)]]
                put(dry if close else far, pan(x, where), t, g * r.uniform(0.4, 1.0), loop=True)
                t += len(x) / SR * r.uniform(0.75, 1.25) + (r.uniform(0.04, 0.12) if r.uniform() < 0.2 else 0)
            t += r.exponential(1.5) + 0.3
    ir = room_ir(1.1, r, bright=0.25, pre=0.02, early=6, size=0.09)
    wet = in_room(filt(far, ("lp", high, 0.6), loop=True), ir, 0.35, loop=True)
    out = wet + filt(dry, ("lp", high * 1.8, 0.6), loop=True) * 0.8
    return filt(out, ("hp", 170, 0.7), loop=True)


