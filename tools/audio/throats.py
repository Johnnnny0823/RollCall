"""Real people in trouble: screams, sobs, gasps, breath, shouts without words.

voices.py is built for blips and for the infected. A person who screams needs more: vocal folds
that lose their rhythm, a voice that cracks into another register, breath that is chopped by the
folds, and a mouth whose resonances follow the pitch when the pitch climbs above them.

Three parts, as in a throat:
  Folds   the cycles one after another, each a little too long or too short (jitter), too loud or
          too soft (shimmer), every other one weaker (a rough octave below), or simply lost (chaos)
  breath  noise that is let through in puffs by those same cycles
  tract   the mouth as a chain of resonators, with a real impulse response (not only a loudness
          curve), redone every three milliseconds

Everything below is made of these; nothing is recorded and nothing is a word.
"""
from __future__ import annotations

import math

import numpy as np

from dsp import SR, TAU, curve, db, drift, fade, filt, modes, ns, put, saturate, white

HOP = 128
WIN = 512
FFT = 2048
PEOPLE = {
    # sex: (throat length factor of the formants, normal pitch, how high a scream goes, breathiness)
    "f": (1.15, 225.0, 1180.0, 0.30),
    "m": (0.99, 122.0, 560.0, 0.22),
}
VOWEL = {
    # five formants of an adult male mouth
    "a": (760, 1220, 2550, 3500, 4400), "ae": (690, 1680, 2500, 3600, 4500), "A": (880, 1380, 2700, 3650, 4500),
    "o": (500, 880, 2480, 3350, 4300), "u": (330, 800, 2300, 3300, 4200), "e": (500, 1800, 2520, 3500, 4400),
    "i": (300, 2200, 2950, 3600, 4500), "@": (520, 1450, 2480, 3450, 4350), "h": (620, 1350, 2500, 3500, 4400),
    "m": (260, 1000, 2150, 3200, 4200),
}
WIDTH = np.array([70.0, 90.0, 130.0, 190.0, 260.0])


# --------------------------------------------------------------------------
# Folds
# --------------------------------------------------------------------------
class Folds:
    """One stretch of voice, cycle by cycle. f0 is a curve in Hz, one value per sample."""

    def __init__(self, f0: np.ndarray, r, jitter: float = 0.008, shimmer: float = 0.06, sub=0.0, chaos=0.0, wander: float = 0.012):
        n = len(f0)
        self.n = n
        self.r = r
        slow = drift(n, r, 0.16, -1, 1) * wander * 1.3 + drift(n, r, 0.055, -1, 1) * wander + drift(n, r, 0.016, -1, 1) * wander * 0.55
        f = f0 * (1 + slow)
        sub = np.broadcast_to(np.asarray(sub, float), (n,))
        chaos = np.broadcast_to(np.asarray(chaos, float), (n,))
        at, amp, odd = [0.0], [1.0], [0.0]
        t, i = 0.0, 0
        while t < n:
            k = min(n - 1, int(t))
            c = chaos[k]
            step = SR / f[k] * math.exp(r.normal(0, jitter + 0.17 * c))
            s = sub[k]
            step *= 1 + (0.05 * s if i % 2 else -0.05 * s)
            t += max(step, SR / 4000.0)
            i += 1
            at.append(t)
            amp.append(math.exp(r.normal(0, shimmer + 0.35 * c)) * (1 - s * (i % 2)))
            odd.append(c)
        self.at = np.array(at)
        self.phase = np.interp(np.arange(n), self.at, np.arange(len(at)))          # whole cycles
        self.level = np.interp(np.arange(n), self.at, amp)
        self.f = SR * np.gradient(self.phase)
        self.f = np.clip(np.convolve(np.pad(self.f, 220, "edge"), np.hanning(441) / np.hanning(441).sum(), "valid"), 20, 5000)

    def tone(self, tilt, top: float = 15000.0, first: float = 1.0) -> np.ndarray:
        """Harmonics up to `top`, falling off as h ** -tilt: 2 is a soft voice, below 1 a shout at the top of the lungs."""
        n = self.n
        tilt = np.broadcast_to(np.asarray(tilt, float), (n,))
        x = np.zeros(n)
        lowest = float(np.percentile(self.f, 2))
        ph = TAU * self.phase
        for h in range(1, int(min(top / max(lowest, 40.0), 190)) + 1):
            room = np.clip((top - h * self.f) / (0.12 * top), 0, 1)
            if not room.any():
                break
            x += np.cos(h * ph - 0.35 * h ** 0.5) * np.exp(-tilt * math.log(h)) * room * (first if h == 1 else 1.0)
        return x * self.level

    def puffs(self, depth: float = 0.65) -> np.ndarray:
        """Breath noise that comes through while the folds are apart."""
        gate = (0.5 + 0.5 * np.cos(TAU * self.phase + 2.4)) ** 1.4
        return white(self.n, self.r) * (1 - depth + depth * 1.6 * gate)


def shiver(n: int, r, rate: float, depth: float, loose: float = 0.25) -> np.ndarray:
    """A muscle that trembles: 1 on average, never quite regular."""
    f = rate * (1 + loose * drift(n, r, 0.12, -1, 1))
    a = depth * (0.55 + 0.45 * drift(n, r, 0.15, -1, 1))
    return 1 + a * np.sin(TAU * np.cumsum(f) / SR + r.uniform(0, TAU))


def grind(n: int, r, rate: float, depth) -> np.ndarray:
    """The roughness that makes a scream a scream: loudness torn 40 to 100 times a second."""
    f = rate * (1 + 0.22 * drift(n, r, 0.05, -1, 1))
    return 1 - np.asarray(depth) * (0.5 + 0.5 * np.sin(TAU * np.cumsum(f) / SR + r.uniform(0, TAU))) ** 1.5


# --------------------------------------------------------------------------
# Tract
# --------------------------------------------------------------------------
def mouth(points, n: int, scale: float, r=None, loose: float = 0.03) -> np.ndarray:
    """Formant tracks, 5 x frames; points = [(seconds, vowel)]. loose = how much the mouth wavers."""
    k = n // HOP + 2
    t = np.arange(k) * HOP / SR
    at = [p[0] for p in points]
    out = []
    for j in range(5):
        y = np.interp(t, at, [VOWEL[p[1]][j] * scale for p in points])
        if len(points) > 1:                              # jaws have weight, corners are round
            w = np.hanning(9) / np.hanning(9).sum()
            y = np.convolve(np.pad(y, 4, "edge"), w, "valid")
        if r is not None:
            y = y * (1 + loose * (np.interp(t, np.arange(0, t[-1] + 0.14, 0.07), r.normal(0, 0.6, len(np.arange(0, t[-1] + 0.14, 0.07))))))
        out.append(y)
    return np.stack(out)


def tract(x: np.ndarray, tr: np.ndarray, wide: float = 1.0, f0=None, nose: float = 0.0, follow: float = 1.0) -> np.ndarray:
    """x through the moving mouth. When f0 passes the first resonance the jaw drops and takes it along."""
    n = len(x)
    k = n // HOP + 2
    tr = tr[:, np.minimum(np.arange(k), tr.shape[1] - 1)].copy()
    if f0 is not None:
        p = f0[np.minimum(np.arange(k) * HOP, n - 1)] * 1.04
        tr[0] = np.where(p > tr[0], tr[0] + (p - tr[0]) * follow, tr[0])
        tr[1] = np.maximum(tr[1], tr[0] * 1.22)
        tr[2] = np.maximum(tr[2], tr[1] * 1.25)
    z = np.exp(-1j * TAU * np.arange(FFT // 2 + 1) / FFT)
    win = np.hanning(WIN + 1)[:WIN]
    norm = 1.0 / (win.sum() / HOP)
    src = np.concatenate([np.zeros(WIN), x, np.zeros(WIN * 2)])
    out = np.zeros(len(src) + FFT)
    w = WIDTH * wide
    for a in range(0, k, 200):
        b = min(k, a + 200)
        h = np.ones((b - a, len(z)), complex)
        for j in range(5):
            rad = math.exp(-math.pi * w[j] / SR)
            c = 2 * rad * np.cos(TAU * tr[j, a:b] / SR)[:, None]
            h *= (1 - c + rad * rad) / (1 - c * z + rad * rad * z * z)
        if nose:                                         # a side branch swallows one band
            rad = math.exp(-math.pi * 160.0 / SR)
            c = 2 * rad * math.cos(TAU * 780.0 / SR)
            notch = (1 - c * z + rad * rad * z * z) / (1 - c + rad * rad)
            rp = math.exp(-math.pi * 420.0 / SR)
            cp = 2 * rp * math.cos(TAU * 780.0 / SR)
            h *= 1 + nose * (notch * (1 - cp + rp * rp) / (1 - cp * z + rp * rp * z * z) - 1)
        at = np.arange(a, b) * HOP + WIN // 2
        seg = src[at[:, None] + np.arange(WIN)] * win
        y = np.fft.irfft(np.fft.rfft(seg, FFT, axis=1) * h, FFT, axis=1)
        for i, s in enumerate(at):
            out[s:s + FFT] += y[i]
    y = out[WIN:WIN + n] * norm
    return np.concatenate([[0.0], np.diff(y)]) * 6.0 + y * 0.10             # lips let the highs out more easily


def voice(f0: np.ndarray, env: np.ndarray, tr: np.ndarray, r, tilt=1.2, breath=0.3, rough=0.0, rate: float = 68.0, **folds) -> np.ndarray:
    """A voiced stretch: folds, breath and mouth together, about 0.3 rms at env = 1."""
    wide = folds.pop("wide", 1.0)
    nose = folds.pop("nose", 0.0)
    first = folds.pop("first", 1.0)
    f = Folds(f0, r, **folds)
    n = f.n
    tone = f.tone(tilt, first=first)
    air = filt(f.puffs(), ("hp", 500, 0.6), ("lp", 7500, 0.6))
    g = grind(n, r, rate, rough) if np.any(np.asarray(rough) > 0) else 1.0
    s = tone * g + air * np.asarray(breath) * (0.6 + 0.4 * np.asarray(g))
    y = tract(s, tr, wide, f.f, nose)
    # the ear hears effort as brightness, not as level: even out what resonance does to single notes
    e = np.sqrt(np.convolve(y * y, np.hanning(1764) / np.hanning(1764).sum(), "same") + 1e-9)
    y = y / (e ** 0.55 * (e.max() ** 0.45))
    return y * 0.42 * env


def air(n: int, env: np.ndarray, tr: np.ndarray, r, wide: float = 2.4, bright: float = 7000.0, low: float = 260.0) -> np.ndarray:
    """Breath without voice. Air rubbing in throat and teeth, coloured by the open mouth."""
    s = white(n, r) * (1 + 0.35 * filt(white(n, r), ("lp", 60, 0.7)) * 8)
    y = tract(filt(s, ("hp", low, 0.7), ("lp", bright, 0.6)), tr, wide)
    return y / (np.sqrt(np.mean(y * y)) + 1e-9) * 0.3 * env


def spit(r, wet: float = 1.0) -> np.ndarray:
    """A lip or a throat coming unstuck."""
    n = ns(0.02)
    f = r.uniform(900, 2200)
    x = modes(n, [(f, 1.0, 0.010), (f * r.uniform(1.6, 2.3), 0.5, 0.006), (f * 0.45, 0.6 * wet, 0.014)], 0.0004)
    return fade(x, 0.0003, 0.004) * 0.3


def breaks(n: int, spots, r) -> np.ndarray:
    """Pitch factor of a voice that cracks: spots = [(second, length, factor)]. It jumps in one cycle
    and climbs back in several."""
    y = np.ones(n)
    for at, length, k in spots:
        a, b = ns(at), min(n, ns(at + length))
        if a >= b:
            continue
        back = min(n - b, ns(r.uniform(0.018, 0.055)))
        y[a:b] = k * (1 + 0.10 * drift(b - a, r, 0.02, -1, 1)) if b - a > 8 else k
        y[b:b + back] = k + (1 - k) * np.linspace(0, 1, back) ** 1.6
    w = np.hanning(ns(0.004))
    return np.convolve(np.pad(y, len(w) // 2, "edge"), w / w.sum(), "valid")[:n]


def patches(n: int, r, count: int, shortest: float, longest: float, lo: float = 0.0, hi: float = 1.0) -> np.ndarray:
    """0..1: a few stretches somewhere between lo and hi of the length, soft at the edges."""
    y = np.zeros(n)
    for _ in range(count):
        k = ns(r.uniform(shortest, longest))
        a = int(r.uniform(lo * n, max(lo * n + 1, hi * n - k)))
        y[a:a + k] = np.maximum(y[a:a + k], r.uniform(0.7, 1.0))
    w = np.hanning(ns(0.012))
    return np.convolve(y, w / w.sum(), "same")


# --------------------------------------------------------------------------
# Screams
# --------------------------------------------------------------------------
def scream(sex: str, how: str, r) -> np.ndarray:
    """how: short, long, cut. The voice starts in the chest and flips up; once it is there the folds
    are driven too hard to agree, so an octave below comes and goes and the tone tears into noise."""
    scale, base, top, breathy = PEOPLE[sex]
    who = r.uniform(0.90, 1.10)                          # another person every time
    scale *= r.uniform(0.96, 1.05)
    top *= who * r.uniform(0.90, 1.12)
    d = r.uniform(0.50, 0.78) if how == "short" else (r.uniform(1.55, 2.15) if how == "long" else r.uniform(0.95, 1.25))
    n = ns(d)
    flip = r.uniform(0.030, 0.085)                       # chest until here
    low = base * r.uniform(1.7, 2.1)
    pts = [(0, low * 0.85), (flip, low * 1.15), (flip + 0.012, top * r.uniform(0.80, 0.95))]
    if how == "short":
        pts += [(d * 0.32, top * r.uniform(1.02, 1.12)), (d * 0.62, top * r.uniform(0.88, 0.98)), (d * 0.85, top * 0.66), (d, top * 0.38)]
        spots = [(d * r.uniform(0.60, 0.74), r.uniform(0.03, 0.06), 0.58)]
    elif how == "long":
        t, p = flip + 0.012, pts[-1][1]
        while t < d * 0.70:                              # it climbs in lurches and sags between them
            t += r.uniform(0.09, 0.26)
            goal = top * (0.92 + 0.26 * math.sin(math.pi * min(1.0, t / (d * 0.8)))) * r.uniform(0.92, 1.09)
            pts.append((min(t, d * 0.74), goal))
        pts += [(d * 0.84, top * r.uniform(0.66, 0.78)), (d * 0.94, top * 0.52), (d, top * 0.34)]
        spots = [(d * r.uniform(0.18, 0.30), 0.030, 1.40), (d * r.uniform(0.44, 0.58), r.uniform(0.06, 0.11), 0.54), (d * r.uniform(0.78, 0.84), 0.09, 0.62)]
    else:                                                # it is still climbing when it stops
        pts += [(d * 0.25, top * r.uniform(0.94, 1.02)), (d * 0.45, top * r.uniform(0.90, 1.0)), (d * 0.66, top * r.uniform(1.04, 1.10)), (d - 0.10, top * 1.22), (d - 0.03, top * 1.15), (d, top * 0.55)]
        spots = [(d * r.uniform(0.32, 0.48), r.uniform(0.04, 0.08), 0.56)]
    f = curve(pts, n)
    w = np.hanning(ns(0.022))
    k = ns(flip + 0.012)
    soft = np.convolve(np.pad(f, len(w) // 2, "edge"), w / w.sum(), "valid")[:n]
    f[k:] = soft[k:]
    f = f * breaks(n, spots, r) * shiver(n, r, r.uniform(6.0, 8.5), 0.026, 0.5)
    torn = patches(n, r, {"short": 1, "long": 3, "cut": 2}[how], 0.10, 0.30, 0.15, 0.92)              # tone gone to noise
    half = patches(n, r, {"short": 1, "long": 3, "cut": 2}[how], 0.12, 0.38, 0.10, 0.95)              # every other cycle weak
    for at, length, _ in spots:
        a = max(0, ns(at - 0.012))
        torn[a:a + ns(length + 0.03)] = np.maximum(torn[a:a + ns(length + 0.03)], 0.8)
    torn = np.convolve(torn, np.hanning(500) / np.hanning(500).sum(), "same")
    if how == "cut":
        env = curve([(0, 0), (0.012, 0.45), (flip, 0.50), (flip + 0.03, 0.95), (d - 0.06, 1.0), (d - 0.010, 0.8), (d, 0)], n)
    else:
        env = curve([(0, 0), (0.012, 0.45), (flip, 0.50), (flip + 0.03, 1.0), (d * 0.55, 0.95), (d * 0.80, 0.62), (d * 0.93, 0.25), (d, 0)], n)
    env = env * shiver(n, r, r.uniform(7, 10), 0.10) * (0.72 + 0.28 * drift(n, r, 0.10, 0, 1)) * (1 - 0.25 * torn)
    open_ = str(r.choice(["A", "ae", "A"]))
    tr = mouth([(0, "@"), (flip + 0.05, open_), (d * r.uniform(0.35, 0.55), str(r.choice(["A", "ae", "a"]))), (d * 0.8, open_), (d, "@" if how != "cut" else "u")], n, scale, r, 0.05)
    push = np.clip(env, 0, 1)
    x = voice(f, env, tr, r, tilt=1.25 - 0.75 * push, breath=0.30 + 0.9 * torn, rough=np.clip(0.28 + 0.40 * push * drift(n, r, 0.14, 0.0, 1.0) + 0.25 * torn, 0, 0.85),
              rate=r.uniform(58, 86) if sex == "f" else r.uniform(44, 66), jitter=0.014, shimmer=0.13, sub=half * 0.62, chaos=torn * 0.62, wander=0.030, wide=1.7, first=0.50)
    # air tearing at the folds rides on top when it is this loud
    x += air(n, env ** 1.3, tr, r, 1.9, 10500.0, 1100.0) * (0.20 + 0.55 * torn)
    x = filt(x, ("hp", 230.0 if sex == "f" else 140.0, 0.7), ("pk", 3300.0 * scale / 1.1, 0.8, 6.5))
    x = filt(saturate(x * 0.62, 2.4), ("hp", 200.0 if sex == "f" else 120.0, 0.7), ("hp", 160.0 if sex == "f" else 100.0, 0.7), ("lp", 11500.0, 0.6))
    if how == "cut":
        out = np.zeros(n + ns(0.34))
        out[:n] = fade(x, 0.002, 0.010)
        k = ns(0.06)                                     # the throat shuts on what was left of it
        fry = voice(np.linspace(150, 62, k) * (1.25 if sex == "f" else 1.0), np.linspace(0.5, 0, k), mouth([(0, "u"), (0.06, "u")], k, scale), r, 1.3, 0.4, jitter=0.12, shimmer=0.4)
        put(out, fry, d - 0.004, 0.55)
        put(out, spit(r), d + r.uniform(0.03, 0.05), 0.45)
        k = ns(0.16)                                     # half a breath that finds no way out
        put(out, air(k, np.sin(math.pi * np.linspace(0, 1, k) ** 0.5) ** 2, mouth([(0, "u"), (0.16, "@")], k, scale * 0.95), r, 1.8, 3200.0, 350.0), d + r.uniform(0.08, 0.12), 0.09)
        return fade(out, 0.0, 0.04)
    if how == "long":                                    # and the air for the next one
        k = ns(r.uniform(0.30, 0.40))
        gap = r.uniform(0.05, 0.12)
        out = np.zeros(n + ns(gap) + k)
        out[:n] = fade(x, 0.002, 0.02)
        put(out, gulp(sex, r, k, scale), d + gap, 0.34)
        return fade(out, 0.0, 0.03)
    return fade(x, 0.002, 0.03)


def gulp(sex: str, r, k: int, scale: float) -> np.ndarray:
    """Air dragged in past folds that are still half shut: noise with a squeak in it."""
    d = k / SR
    env = curve([(0, 0), (d * 0.25, 0.7), (d * 0.7, 1.0), (d, 0)], k) ** 1.2 * shiver(k, r, 21, 0.25)
    tr = mouth([(0, "@"), (d * 0.6, "e"), (d, "ae")], k, scale * 1.10, r)
    x = air(k, env, tr, r, 2.0, 8200.0, 420.0)
    f = PEOPLE[sex][1] * curve([(0, 1.5), (d * 0.6, 2.5), (d, 2.1)], k)
    x += voice(f, env ** 1.6, tr, r, 1.9, 1.1, jitter=0.05, shimmer=0.3, chaos=0.35) * 0.42
    return x


# --------------------------------------------------------------------------
# Gasps and breath
# --------------------------------------------------------------------------
def gasp(sex: str, r) -> np.ndarray:
    """Startled: the breath goes in all at once and catches."""
    scale = PEOPLE[sex][0] * r.uniform(0.97, 1.04)
    d = r.uniform(0.26, 0.38)
    n = ns(d)
    x = np.zeros(n + ns(0.10))
    env = curve([(0, 0), (0.035, 0.85), (d * 0.7, 1.0), (d - 0.015, 0.8), (d, 0)], n)
    tr = mouth([(0, "@"), (d * 0.5, "ae"), (d, "A")], n, scale * 1.08, r)
    put(x, air(n, env, tr, r, 1.9, 9000.0, 420.0), 0.0, 0.80)
    f = PEOPLE[sex][1] * curve([(0, 1.35), (d * 0.5, 2.2), (d, 2.7)], n)
    put(x, voice(f, env ** 1.7, tr, r, 1.7, 0.8, jitter=0.03, shimmer=0.2, chaos=0.2), 0.0, 0.62)
    put(x, spit(r, 0.3), d + 0.004, 0.40)
    return fade(x, 0.002, 0.04)


def panting(sex: str, r) -> np.ndarray:
    """Three breaths of somebody who cannot get enough of it. In and out both have an edge of voice."""
    scale = PEOPLE[sex][0] * r.uniform(0.97, 1.04)
    base = PEOPLE[sex][1]
    parts, t = [], 0.0
    for i in range(3):
        a, b = r.uniform(0.25, 0.32), r.uniform(0.24, 0.34)
        k = ns(a)
        env = np.sin(math.pi * np.linspace(0, 1, k) ** 0.8) ** 1.1 * shiver(k, r, r.uniform(9, 13), 0.30)
        tr = mouth([(0, "@"), (a, "e")], k, scale * 1.12, r)
        y = air(k, env, tr, r, 2.0, 8000.0, 480.0) * 0.75
        if r.uniform() < 0.6:
            y += voice(base * np.linspace(1.4, 1.9, k), env ** 2, tr, r, 2.0, 1.2, jitter=0.05, shimmer=0.3, chaos=0.3) * 0.22
        parts.append((t, y))
        t += a + r.uniform(0.015, 0.05)
        k = ns(b)
        env = curve([(0, 0), (0.03, 1), (b * 0.5, 0.65), (b, 0)], k) * shiver(k, r, r.uniform(8, 12), 0.28)
        tr = mouth([(0, "h"), (b * 0.5, "@"), (b, "@")], k, scale, r)
        y = air(k, env, tr, r, 2.2, 6200.0, 300.0) * 0.70
        y += voice(base * r.uniform(1.15, 1.6) * np.linspace(1.1, 0.8, k), env ** 1.8, tr, r, 2.1, 1.0, jitter=0.03, shimmer=0.2) * r.uniform(0.25, 0.55)
        parts.append((t, y))
        t += b + r.uniform(0.03, 0.09)
    x = np.zeros(ns(t + 0.1))
    for at, y in parts:
        put(x, y, at, r.uniform(0.85, 1.0))
    return fade(x, 0.004, 0.05)


def held(sex: str, r) -> np.ndarray:
    """Somebody hiding. A sip of air, held; the chest shakes; then it leaks out through the nose in
    pieces, each one stopped again because it was too loud."""
    scale = PEOPLE[sex][0] * r.uniform(0.98, 1.04)
    base = PEOPLE[sex][1]
    a = r.uniform(0.22, 0.30)
    k = ns(a)
    parts = [(0.0, air(k, curve([(0, 0), (a * 0.7, 1), (a, 0)], k) ** 1.4 * shiver(k, r, 14, 0.35), mouth([(0, "e"), (a, "i")], k, scale * 1.12, r), r, 1.8, 7500.0, 900.0), 0.62)]
    parts.append((a + 0.01, spit(r, 0.2), 0.22))
    t = a + r.uniform(0.42, 0.62)
    parts.append((t - 0.16, spit(r, 1.0), 0.16))         # swallows
    puff = 1.0
    for i in range(r.integers(4, 7)):
        d = r.uniform(0.07, 0.15) * (1.0 + 0.16 * i)
        k = ns(d)
        env = np.sin(math.pi * np.linspace(0, 1, k) ** 0.6) ** 1.4 * shiver(k, r, 26, 0.35)
        tr = mouth([(0, "m"), (d, "@")], k, scale, r)
        y = air(k, env, tr, r, 2.4, 3800.0, 350.0)
        if r.uniform() < 0.55:                           # a thread of voice gets out with it
            y += voice(base * r.uniform(1.5, 2.2) * np.linspace(1.06, 0.92, k), env ** 1.5, tr, r, 2.4, 0.9, jitter=0.03, shimmer=0.25, nose=0.8) * 0.45
        parts.append((t, y, puff))
        t += d + r.uniform(0.035, 0.10)
        puff *= r.uniform(0.78, 1.0)
    x = np.zeros(ns(t + 0.12))
    for at, y, g in parts:
        put(x, y, at, g)
    return fade(x, 0.004, 0.06)


# --------------------------------------------------------------------------
# Crying
# --------------------------------------------------------------------------
def wail(sex: str, r) -> np.ndarray:
    """One long cry with the whole chest behind it. The pitch leans up, cracks, and slides off."""
    scale, base, top, breathy = PEOPLE[sex]
    scale *= r.uniform(0.97, 1.05)
    d = r.uniform(1.5, 2.1)
    n = ns(d)
    p = base * r.uniform(2.0, 2.4) if sex == "f" else base * r.uniform(2.1, 2.5)
    a, b = d * r.uniform(0.18, 0.26), d * r.uniform(0.50, 0.62)
    f = curve([(0, p * 0.72), (a, p * 1.08), (b * 0.8, p * 1.14), (b, p * 1.02), (d * 0.8, p * 0.80), (d, p * 0.58)], n)
    spots = [(a * r.uniform(0.7, 1.1), 0.05, 1.36), (b + r.uniform(0.02, 0.16), r.uniform(0.05, 0.10), 0.70), (d * r.uniform(0.80, 0.88), 0.06, 1.28)]
    f = f * breaks(n, spots, r) * shiver(n, r, r.uniform(5.0, 6.6), 0.045, 0.4)
    env = curve([(0, 0), (0.09, 0.55), (a, 0.95), (b, 1.0), (d * 0.8, 0.60), (d, 0)], n) ** 1.15 * shiver(n, r, r.uniform(5.5, 7.5), 0.20, 0.4)
    lost = np.zeros(n)
    for at, length, _ in spots:
        k = max(0, ns(at - 0.015))
        lost[k:k + ns(length + 0.03)] = 0.6
    lost = np.convolve(lost, np.hanning(500) / np.hanning(500).sum(), "same")
    tr = mouth([(0, "u"), (a, "a"), (b, "ae" if r.uniform() < 0.5 else "a"), (d, "o")], n, scale, r, 0.05)
    x = voice(f, env, tr, r, tilt=1.75 - 0.6 * np.clip(env, 0, 1), breath=0.30 + 0.45 * lost, rough=0.12 + 0.35 * lost, rate=r.uniform(38, 56),
              jitter=0.012, shimmer=0.10, sub=lost * 0.35, chaos=lost * 0.35, wander=0.020, wide=1.25, nose=0.25)
    out = np.zeros(n + ns(0.62))
    out[:n] = saturate(x, 1.4)
    k = ns(0.12)                                         # what is left of the breath
    put(out, air(k, np.linspace(1, 0, k) ** 1.5, mouth([(0, "o"), (0.12, "@")], k, scale), r, 2.2, 5000.0), d - 0.03, 0.16)
    t = d + r.uniform(0.10, 0.16)
    for i in range(r.integers(2, 4)):                    # and in again, in hiccups
        k = ns(r.uniform(0.07, 0.11))
        put(out, gulp(sex, r, k, scale), t, 0.22 + 0.05 * i)
        t += k / SR + r.uniform(0.02, 0.05)
    return fade(out, 0.004, 0.05)


def sob(sex: str, r) -> np.ndarray:
    """Quiet crying with the mouth shut for fear of being heard: the diaphragm knocks the voice out
    in short pushes, each lower than the last, then the air comes back in jerks."""
    scale, base, _, _ = PEOPLE[sex]
    scale *= r.uniform(0.97, 1.05)
    x = np.zeros(ns(3.2))
    t = 0.0
    p = base * r.uniform(1.75, 2.15)
    g = r.uniform(0.7, 0.9)
    count = int(r.integers(4, 7))
    big = int(r.integers(0, 2))
    for i in range(count):
        d = r.uniform(0.24, 0.40) if i == big else r.uniform(0.055, 0.17)
        k = ns(d)
        top = r.uniform(1.02, 1.28)
        at = r.uniform(0.15, 0.55)
        f = p * curve([(0, r.uniform(0.86, 1.0)), (d * at, top), (d, r.uniform(0.68, 0.88))], k) * shiver(k, r, 15, 0.05, 0.5)
        if i == big or r.uniform() < 0.3:
            f = f * breaks(k, [(d * r.uniform(0.45, 0.75), 0.03, r.choice([1.34, 0.72]))], r)
        env = curve([(0, 0), (r.uniform(0.012, 0.030), 1), (d * r.uniform(0.35, 0.7), r.uniform(0.55, 0.95)), (d, 0)], k) ** r.uniform(1.0, 1.5) * shiver(k, r, 19, 0.22)
        tr = mouth([(0, "h"), (d * 0.4, str(r.choice(["@", "u", "o"]))), (d, "m")], k, scale, r, 0.05)
        thin = r.uniform(0.35, 1.5)                      # now more voice, now more air
        y = voice(f, env, tr, r, 1.85, 0.8 * thin, jitter=0.024, shimmer=0.18, chaos=0.16, sub=0.25 * (r.uniform() < 0.4), wander=0.03, wide=1.25, nose=0.7) * min(1.0, 1.25 - 0.4 * thin)
        k2 = ns(min(d, r.uniform(0.04, 0.10)))
        put(y, air(k2, np.linspace(1, 0, k2), tr, r, 2.2, 5600.0), 0.0, 0.45 * thin)
        put(x, y, t, g)
        t += d + (r.uniform(0.02, 0.06) if r.uniform() < 0.6 else r.uniform(0.09, 0.20))
        p *= r.uniform(0.86, 1.04)
        g = max(0.35, min(1.0, g * r.uniform(0.72, 1.18)))
    t += r.uniform(0.05, 0.12)
    for i in range(r.integers(3, 5)):
        k = ns(r.uniform(0.07, 0.12))
        put(x, gulp(sex, r, k, scale), t, 0.28 + 0.07 * i)
        t += k / SR + r.uniform(0.025, 0.06)
    k = ns(0.26)
    put(x, air(k, np.sin(math.pi * np.linspace(0, 1, k) ** 0.6) ** 1.5 * shiver(k, r, 11, 0.4), mouth([(0, "m"), (0.26, "@")], k, scale), r, 2.4, 3600.0), t + 0.06, 0.20)
    return fade(filt(x[:ns(t + 0.36)], ("hp", 130, 0.7)), 0.004, 0.06)


# --------------------------------------------------------------------------
# Speech that is not speech
# --------------------------------------------------------------------------
def talk(sex: str, r, vowels, d: float, pitch: float = 1.0, effort: float = 0.4, lift: float = 0.0, onset: str = "", breath: float = 0.3) -> np.ndarray:
    """One syllable. effort 0 = murmured, 1 = shouted. lift = how far the pitch goes up (or down) in it."""
    scale, base, _, _ = PEOPLE[sex]
    scale *= r.uniform(0.95, 1.06)
    n = ns(d)
    f = base * pitch * (1 + 0.75 * effort) * curve([(0, 0.94), (d * 0.35, 1.0 + 0.10 * effort), (d, 1.0 + lift)], n)
    env = curve([(0, 0), (0.014, 0.9), (d * 0.4, 1.0), (d * 0.8, 0.7), (d, 0)], n)
    first = {"m": "m", "w": "u", "y": "i", "": vowels[0], "h": "h"}[onset]
    pts = [(0, first), (min(0.05, d * 0.35), vowels[0])] + [(d * (0.35 + 0.65 * (i + 1) / max(1, len(vowels) - 1)), v) for i, v in enumerate(vowels[1:])]
    if len(vowels) == 1:
        pts.append((d, vowels[0]))
    x = voice(f, env, mouth(pts, n, scale, r), r, 2.0 - 1.05 * effort, breath, rough=0.25 * max(0.0, effort - 0.6), rate=52, jitter=0.009 + 0.006 * effort, shimmer=0.07, wander=0.014, wide=1.0 + 0.3 * effort)
    if onset == "h":
        k = ns(min(0.07, d * 0.5))
        x[:k] += air(k, np.linspace(1, 0, k), mouth([(0, "h"), (0.07, vowels[0])], k, scale), r, 2.0, 6500.0) * 0.5
    return fade(x, 0.003, 0.012)


def shout(sex: str, r) -> np.ndarray:
    """One to three syllables at the top of the voice, no word in any language on purpose. One breath:
    between two syllables the voice dips, it does not stop."""
    scale, base, _, _ = PEOPLE[sex]
    scale *= r.uniform(0.94, 1.06)
    count = int(r.integers(1, 4))
    p = base * r.uniform(1.75, 2.30)
    t, pf, pe, pm = 0.0, [], [(0.0, 0.0)], []
    for i in range(count):
        last = i == count - 1
        d = r.uniform(0.26, 0.46) if last else r.uniform(0.12, 0.19)
        v = [["a", "A"], ["ae", "a"], ["o", "a"], ["e", "i"], ["a", "o"], ["@", "ae"]][r.integers(0, 6)]
        q = p * (r.uniform(1.10, 1.30) if last else r.uniform(0.88, 1.08))
        g = r.uniform(0.9, 1.0) if last else r.uniform(0.62, 0.85)
        pf += [(t, q * r.uniform(0.80, 0.90)), (t + d * 0.30, q * 1.04), (t + d * 0.62, q * r.uniform(0.92, 1.0)), (t + d, q * (r.uniform(0.52, 0.68) if last else r.uniform(0.84, 0.94)))]
        pe += [(t + 0.016, 0.7 * g), (t + d * 0.32, g), (t + d * 0.70, 0.78 * g), (t + d, 0.0 if last else r.uniform(0.05, 0.22))]
        pm += [(t, str(r.choice(["m", "u", "i", "@", "h"]))), (t + 0.045, v[0]), (t + d * 0.85, v[1])]
        t += d + 0.004
    n = ns(t)
    f = curve(pf, n) * shiver(n, r, 7.0, 0.018)
    f = f * breaks(n, [(t * r.uniform(0.6, 0.85), 0.035, 0.68)] if r.uniform() < 0.45 else [], r)
    env = curve(pe, n)
    torn = patches(n, r, 1, 0.05, 0.16, 0.4, 1.0) * r.uniform(0.3, 1.0)
    tr = mouth(pm, n, scale, r, 0.04)
    x = voice(f, env, tr, r, 1.45 - 0.60 * env, 0.22 + 0.5 * torn, rough=0.15 + 0.35 * torn, rate=52, jitter=0.012, shimmer=0.09, chaos=torn * 0.3, sub=torn * 0.4, wander=0.020, wide=1.35, first=0.8)
    x += air(n, env, tr, r, 2.0, 7500.0, 700.0) * 0.10
    return fade(filt(saturate(x * 0.7, 1.9), ("hp", 120, 0.7)), 0.002, 0.03)
