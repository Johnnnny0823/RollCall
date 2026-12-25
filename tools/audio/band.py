"""The instruments: a student band's guitars, bass and drums, a soft pad, bells."""
from __future__ import annotations

import math

import numpy as np

from dsp import SR, TAU, convolve, curve, decay, fade, filt, glide, hz, modes, ns, pan, put, rms, rng, saturate, shift, string, tl, white

# pick = where the string is struck, pickup = where it is heard, both as a share of its length.
# low/high = seconds to fall 60 dB at the bottom and at 4 kHz, for the low E string.
KINDS = {
    "clean": dict(pick=0.13, pickup=0.17, width=0.30, bright=7000.0, noise=0.12, low=7.5, high=2.2),
    "drive": dict(pick=0.10, pickup=0.11, width=0.24, bright=7500.0, noise=0.16, low=8.0, high=2.2),
    "lead": dict(pick=0.14, pickup=0.19, width=0.30, bright=7000.0, noise=0.08, low=11.0, high=3.4),
    "nylon": dict(pick=0.20, pickup=0.0, width=0.38, bright=6000.0, noise=0.06, low=4.8, high=1.25),
    "steel": dict(pick=0.16, pickup=0.0, width=0.36, bright=6000.0, noise=0.09, low=5.6, high=1.5),
    "bass": dict(pick=0.20, pickup=0.26, width=0.85, bright=3000.0, noise=0.05, low=6.0, high=0.55),
    "muted": dict(pick=0.12, pickup=0.12, width=0.30, bright=5000.0, noise=0.20, low=0.34, high=0.12),
}


def pluck(midi: float, dur: float, vel: float, r: np.random.Generator, kind: str = "clean") -> np.ndarray:
    """One plucked note, levelled so that every pitch is about equally strong."""
    k = KINDS[kind]
    f0 = hz(midi)
    n = ns(dur)
    d = SR / f0
    w = max(5, ns((k["width"] * (1.35 - 0.6 * vel)) / 1000.0))
    ex = np.zeros(int(2.2 * d) + 3 * w + 32)
    ex[:w] = np.hanning(w + 2)[1:-1] * (2.0 / w)
    m = int(d)
    ex[:m] += white(m, r) * np.hanning(m) * k["noise"] / math.sqrt(m) * (0.6 + 0.6 * vel)
    ex = filt(ex, ("lp", k["bright"] * (0.45 + 0.75 * vel), 0.55), ("hs", 1800.0, 0.7, -3.0))
    ex = ex - 0.92 * shift(ex, k["pick"] * d)
    if k["pickup"]:
        ex = ex - 0.8 * shift(ex, k["pickup"] * d)
    bend = (82.4 / f0)
    y = string(f0, n, ex, k["low"] * bend ** 0.42, k["high"] * bend ** 0.22)
    y = filt(y, ("hp", max(28.0, f0 * 0.45), 0.7))
    head = y[:min(n, ns(0.22))]
    return y * (vel ** 1.25 * 0.2 / (rms(head) + 1e-9))


class Strings:
    """A guitar as six separate strings: a new note on a string silences the old one."""

    def __init__(self, seconds: float, kind: str, name: str, loose: float = 0.0035):
        self.n = ns(seconds)
        self.kind = kind
        self.r = rng("strings " + name)
        self.loose = loose
        self.notes: list[tuple] = []
        self.off = self.r.uniform(-2.5, 2.5, 12) / 100.0      # nobody tunes perfectly
        self.cache: dict = {}

    def note(self, t: float, string_no: int, midi: float, dur: float, vel: float, tight: bool = False) -> None:
        late = 0.0 if tight else abs(self.r.normal(0.0, self.loose))
        self.notes.append((t + late, string_no, midi, dur, min(1.0, vel * self.r.uniform(0.93, 1.05))))

    def strum(self, t: float, shape, dur: float, vel: float, up: bool = False, spread: float = 0.013, top: int = 0, tight: bool = False) -> None:
        """Rake across a chord shape (low E first, None = string not played). top = only that many upper strings."""
        order = [i for i, m in enumerate(shape) if m is not None]
        if top:
            order = order[-top:]
        if up:
            order = order[::-1]
        base = t + (0.0 if tight else abs(self.r.normal(0.0, self.loose)))
        for j, i in enumerate(order):
            fall = 1.0 - 0.05 * j if not up else 0.92 - 0.06 * j
            at = base + spread * j / max(1, len(order) - 1) * self.r.uniform(0.85, 1.15)
            self.notes.append((at, i, shape[i], dur, min(1.0, vel * fall * self.r.uniform(0.92, 1.05))))

    def _one(self, string_no: int, midi: float, dur: float, vel: float) -> np.ndarray:
        # three takes of each note at a few strengths are enough to sound played
        lev = round(vel * 8) / 8.0
        key = (string_no, midi, lev, int(self.r.integers(0, 3)))
        have = self.cache.get(key)
        if have is None or len(have) < ns(dur):
            have = pluck(midi + self.off[string_no], max(dur, 1.2), max(lev, 0.12), self.r, self.kind)
            self.cache[key] = have
        return have[:ns(dur)] * (vel / max(lev, 0.12))

    def render(self, loop: bool = False) -> np.ndarray:
        out = np.zeros(self.n)
        for s in sorted({q[1] for q in self.notes}):
            row = sorted(q for q in self.notes if q[1] == s)
            for i, (t, _, midi, dur, vel) in enumerate(row):
                end = t + dur
                if i + 1 < len(row):
                    end = min(end, row[i + 1][0] + 0.004)
                elif loop:
                    end = min(end, row[0][0] + self.n / SR + 0.004)
                x = self._one(s, midi, max(0.03, end - t), vel)
                put(out, fade(x, 0.0, 0.02), t, loop=loop)
        return out


# --------------------------------------------------------------------------
# Amplifiers and bodies
# --------------------------------------------------------------------------
def amp(x: np.ndarray, drive: float, dark: float = 5200.0, bias: float = 0.10) -> np.ndarray:
    """Small tube combo: a little push in the middle, soft clipping, one paper cone."""
    y = filt(x, ("hp", 95, 0.7), ("pk", 750, 0.7, 3.0))
    y = saturate(y, drive, bias) / math.tanh(drive * 0.5 + 0.2)
    return filt(y, ("hp", 80, 0.8), ("pk", 125, 1.0, 1.5), ("pk", 430, 0.9, -3.0), ("pk", 2700, 0.9, 5.0), ("lp", dark, 0.85), ("lp", dark * 1.6, 0.6))


def body(x: np.ndarray, r: np.random.Generator) -> np.ndarray:
    """Wooden guitar body: a handful of box resonances over the direct string."""
    n = ns(0.16)
    ir = np.zeros(n)
    for f, a, t in ((98, 0.9, 0.12), (196, 0.8, 0.09), (278, 0.35, 0.07), (402, 0.45, 0.06), (530, 0.30, 0.05), (760, 0.28, 0.04), (1120, 0.22, 0.03), (1750, 0.18, 0.02), (2600, 0.12, 0.015)):
        ir += a * np.sin(TAU * f * tl(n) + r.uniform(0, TAU)) * decay(n, t)
    ir *= 0.05
    ir[0] += 0.75
    return filt(convolve(x, ir, keep=len(x)), ("hp", 70, 0.7), ("lp", 7800, 0.7))


# --------------------------------------------------------------------------
# Drums
# --------------------------------------------------------------------------
def kick(vel: float, r) -> np.ndarray:
    n = ns(0.30)
    t = tl(n)
    f = 49.0 + 95.0 * np.exp(-t / 0.024) + 420.0 * np.exp(-t / 0.0032)
    x = glide(f) * decay(n, 0.27, 0.0008)
    k = ns(0.012)
    x[:k] += filt(white(k, r), ("bp", 3000, 0.7)) * decay(k, 0.010) * 0.5 * vel
    x += modes(n, [(172, 0.18, 0.06), (264, 0.08, 0.04)])
    return fade(saturate(x, 1.5), 0.0, 0.03) * vel


def snare(vel: float, r) -> np.ndarray:
    n = ns(0.30)
    shell = modes(n, [(186 * r.uniform(0.99, 1.01), 0.75, 0.15), (330, 0.42, 0.10), (496, 0.20, 0.07), (705, 0.12, 0.05)])
    wires = filt(white(n, r), ("hp", 1500, 0.7), ("lp", 9000, 0.7), ("pk", 3600, 0.9, 3.0))
    wires *= 0.22 * decay(n, 0.19, 0.0015) + 0.30 * decay(n, 0.055)
    return fade(shell * (0.4 + 0.6 * vel) + wires * (0.55 + 0.45 * vel), 0.0004, 0.05) * vel


def rim(vel: float, r) -> np.ndarray:
    n = ns(0.12)
    k = r.uniform(0.985, 1.015)
    x = modes(n, [(405 * k, 0.40, 0.055), (1015 * k, 0.9, 0.045), (1735 * k, 0.55, 0.036), (2490 * k, 0.26, 0.026), (3900 * k, 0.10, 0.016)])
    x[:60] += white(60, r) * np.linspace(0.3, 0, 60)
    return fade(x, 0.0003, 0.02) * vel


_plates: dict = {}


def plate(kind: str, r) -> np.ndarray:
    """Cymbal: a dense cloud of unrelated partials plus hiss. Cached, since each takes a while."""
    if kind in _plates:
        return _plates[kind]
    lo, hi, count, t0, t1, dur, hiss = {
        "hat": (3300, 13500, 46, 0.075, 0.045, 0.11, 0.9), "foot": (2900, 11000, 40, 0.06, 0.035, 0.09, 0.7),
        "open": (3000, 13500, 60, 0.42, 0.26, 0.50, 0.7), "crash": (290, 13000, 230, 2.6, 0.95, 2.30, 0.55),
    }[kind]
    n = ns(dur)
    q = rng("plate " + kind)
    f = np.exp(q.uniform(math.log(lo), math.log(hi), count))
    pos = (np.log(f) - math.log(lo)) / (math.log(hi) - math.log(lo))
    x = modes(n, [(fi, q.uniform(0.3, 1.0) * (0.45 + 0.55 * pi), t0 + (t1 - t0) * pi) for fi, pi in zip(f, pos)], 0.0, q) / math.sqrt(count)
    air = filt(white(n, q), ("hp", lo * 1.6 if kind != "crash" else 3400, 0.7), ("lp", 13000, 0.7))
    if kind == "crash":
        x *= 1 - 0.55 * np.exp(-tl(n) / 0.02)
        air = air * (0.7 * decay(n, 0.45) + 0.3 * decay(n, 1.5))
    else:
        air = air * decay(n, t1 * 1.3)
    y = fade(filt(x + air * hiss * 0.55, ("hp", 5200 if kind in ("hat", "open") else (3600 if kind == "foot" else 330), 0.7)), 0.0004, dur * 0.25)
    _plates[kind] = y / (np.max(np.abs(y)) + 1e-9)
    return _plates[kind]


def tom(f: float, vel: float, r) -> np.ndarray:
    n = ns(0.40)
    t = tl(n)
    x = glide(f * (1 + 0.42 * np.exp(-t / 0.028))) * decay(n, 0.36, 0.001) + 0.3 * glide(f * 1.53 * (1 + 0.3 * np.exp(-t / 0.02))) * decay(n, 0.16)
    k = ns(0.01)
    x[:k] += filt(white(k, r), ("bp", 2400, 0.8)) * decay(k, 0.009) * 0.4
    return fade(x, 0.0, 0.05) * vel


class Kit:
    PAN = {"kick": 0.0, "snare": 0.06, "rim": 0.10, "hat": -0.32, "foot": -0.32, "open": -0.32, "crash": 0.34, "crash2": -0.42, "tom1": -0.22, "tom2": 0.05, "tom3": 0.32}
    LEVEL = {"kick": 0.95, "snare": 0.80, "rim": 0.55, "hat": 0.24, "foot": 0.20, "open": 0.26, "crash": 0.55, "crash2": 0.50, "tom1": 0.7, "tom2": 0.7, "tom3": 0.75}

    def __init__(self, seconds: float, name: str):
        self.out = np.zeros((2, ns(seconds)))
        self.r = rng("kit " + name)

    def hit(self, t: float, what: str, vel: float, tight: bool = False, cut: float = 0.0) -> None:
        r = self.r
        t += 0.0 if tight else r.normal(0.0, 0.0022)
        v = min(1.0, vel * (1.0 if tight else r.uniform(0.93, 1.05)))
        if what == "kick":
            x = kick(v, r)
        elif what == "snare":
            x = snare(v, r)
        elif what == "rim":
            x = rim(v, r)
        elif what.startswith("tom"):
            x = tom({"tom1": 172.0, "tom2": 128.0, "tom3": 92.0}[what] * r.uniform(0.995, 1.005), v, r)
        else:
            x = plate("crash" if what.startswith("crash") else what, r)
            k = r.uniform(0.985, 1.015) if what != "crash2" else 1.09
            x = np.interp(np.arange(int(len(x) / k)) * k, np.arange(len(x)), x) * v ** 1.2
        if cut:                               # a hand on the cymbal
            x = fade(x[:ns(cut)], 0.0, min(cut * 0.6, 0.09))
        put(self.out, pan(x * self.LEVEL[what], self.PAN[what]), max(t, 0.0))


# --------------------------------------------------------------------------
# Held and struck tones
# --------------------------------------------------------------------------
def pad(chords, seconds: float, name: str, loop: bool = True, soft: float = 900.0, swell: float = 1.1) -> np.ndarray:
    """Slow organ-like bed: chords = [(start, length, [midi, ...])]. Stereo."""
    r = rng("pad " + name)
    n = ns(seconds)
    out = np.zeros((2, n))
    for t, length, notes in chords:
        k = ns(length + swell)
        env = curve([(0, 0), (swell, 1), (length, 1), (length + swell, 0)], k, 1.0)
        env = 0.5 - 0.5 * np.cos(np.pi * env)
        for m in notes:
            for voice in range(3):
                f = hz(m + (voice - 1) * 0.055 + r.uniform(-0.01, 0.01))
                x = np.zeros(k)
                ph = r.uniform(0, TAU, 9)
                wob = 1.0 + 0.0009 * np.sin(TAU * r.uniform(0.15, 0.4) * tl(k) + r.uniform(0, TAU))
                base = TAU * np.cumsum(f * wob) / SR
                for h in range(1, 9):
                    fh = f * h
                    if fh > 5000:
                        break
                    x += np.sin(h * base + ph[h]) * h ** -1.6 / math.sqrt(1 + (fh / soft) ** 4)
                put(out, pan(x * env, (voice - 1) * 0.7), t, 0.05, loop=loop)
    return out


def chime(midi: float, dur: float, vel: float = 1.0, wood: float = 0.0) -> np.ndarray:
    """Struck metal bar, as in a school's announcement chime. wood = softer mallet."""
    f = hz(midi)
    n = ns(dur)
    top = 1.0 - 0.75 * wood
    x = modes(n, [(f, 1.0, dur * 0.95), (f * 1.003, 0.35, dur * 0.8), (f * 2.0, 0.22 * top, dur * 0.5), (f * 2.756, 0.30 * top, dur * 0.32), (f * 5.404, 0.13 * top, dur * 0.14), (f * 8.93, 0.05 * top, dur * 0.07)])
    return fade(x, 0.0012 + 0.003 * wood, dur * 0.12) * vel * 0.5

