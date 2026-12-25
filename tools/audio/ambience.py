"""Places and weather. Every loop is built on a circle: noise that repeats by construction,
filters that wrap round, events that run over the end and come in again at the start. So there
is no cross-fade and no seam to hear.

The far sounds (thunder, siren, bell, blackout) are here too, because distance is most of them.
"""
from __future__ import annotations

import math

import numpy as np

from dsp import SR, TAU, convolve, curve, db, decay, drift, fade, filt, glide, grains, in_room, limit, loudness, modes, ns, pan, peak, put, rng, room_ir, saturate, shape, tilted, tl, white
from voices import murmur

HOP = 256


def frames(seconds: float) -> int:
    """Loop length rounded to whole analysis frames, so the moving equaliser also joins up."""
    return int(round(seconds * SR / HOP)) * HOP


def at_level(x: np.ndarray, lufs: float, ceiling: float = -3.0) -> np.ndarray:
    y = x * db(lufs - loudness(x))
    return limit(y, ceiling) if np.max(np.abs(y)) > db(ceiling) else y


def noise2(n: int, r, slope: float, low: float = 30.0) -> np.ndarray:
    return np.stack([tilted(n, r, slope, low), tilted(n, r, slope, low)])


def moving_band(n: int, r, centre: np.ndarray, width: float, slope: float = 0.0) -> np.ndarray:
    """Looping noise whose resonance wanders along `centre` (Hz per sample). width in octaves."""
    f = np.fft.rfftfreq(1024, 1 / SR)
    f[0] = 1.0
    c = centre[::HOP][:, None]
    g = np.exp(-0.5 * (np.log2(f / c) / width) ** 2) * (f / 1000.0) ** (-slope / 6.02)
    return shape(tilted(n, r, 0.0), g, HOP, loop=True)


def ping(f: float, t60: float, r, rise: float = 0.10) -> np.ndarray:
    """A drop's trapped air bubble: a tiny sine that climbs as it dies."""
    n = ns(t60 * 1.2)
    return fade(glide(f * (1 + rise * np.linspace(0, 1, n))) * decay(n, t60, 0.0004), 0.0, 0.002)


# --------------------------------------------------------------------------
# Rain
# --------------------------------------------------------------------------
def _drops(n: int, r, per_second: float, low: float, high: float, t60: float, kinds: int, spread: float = 0.6) -> np.ndarray:
    out = np.zeros((2, n))
    for _ in range(kinds):
        f = math.exp(r.uniform(math.log(low), math.log(high)))
        x = convolve(grains(n, r, per_second / kinds, spread), ping(f, t60 * r.uniform(0.6, 1.5), r), loop=True)
        out += pan(x, r.uniform(-0.9, 0.9))
    return out


def rain_light() -> np.ndarray:
    r = rng("rain light")
    n = frames(20.0)
    veil = filt(noise2(n, r, 1.5), ("hp", 900, 0.7), ("lp", 7000, 0.6), ("pk", 3400, 0.6, 3.0), loop=True)
    veil *= 1 + 0.10 * drift(n, r, 1.6, -1, 1, loop=True)
    x = veil * 0.12 + _drops(n, r, 80, 1500, 6500, 0.014, 36, 0.45) * 0.36 + _drops(n, r, 9, 700, 2200, 0.035, 16, 0.4) * 0.40
    ticks = filt(np.stack([grains(n, r, 320, 0.45), grains(n, r, 320, 0.45)]), ("hp", 1800, 0.7), ("lp", 5200, 0.6), ("lp", 6500, 0.6), loop=True)
    return at_level(x + ticks * 0.42, -29.0, -8.0)


def rain_heavy() -> np.ndarray:
    """A typhoon-season downpour on concrete: a wall of sound with depth in it, not white noise."""
    r = rng("rain heavy")
    n = frames(20.0)
    sheet = 0.62 + 0.38 * drift(n, r, 0.9, 0, 1, loop=True)
    near = filt(noise2(n, r, 2.0), ("hp", 500, 0.7), ("lp", 8500, 0.6), ("pk", 2300, 0.5, 2.5), loop=True)
    far = filt(noise2(n, r, 4.0), ("hp", 120, 0.7), ("lp", 1500, 0.6), loop=True)
    x = near * 0.13 * sheet + far * 0.10 * (0.7 + 0.3 * drift(n, r, 2.4, 0, 1, loop=True))
    x += _drops(n, r, 420, 1100, 6000, 0.012, 40, 0.6) * 0.17 + _drops(n, r, 34, 420, 1500, 0.035, 22, 0.5) * 0.24
    ticks = filt(np.stack([grains(n, r, 1700, 0.6), grains(n, r, 1700, 0.6)]), ("hp", 1300, 0.7), ("lp", 5600, 0.6), ("lp", 7500, 0.6), loop=True)
    return at_level(x + ticks * 0.34, -21.0, -5.0)


def rain_roof() -> np.ndarray:
    """The same rain heard from under a concrete roof: drumming, a gutter, no hiss."""
    r = rng("rain roof")
    n = frames(20.0)
    roar = filt(noise2(n, r, 5.0), ("hp", 70, 0.7), ("lp", 620, 0.6), loop=True) * (0.8 + 0.2 * drift(n, r, 1.7, 0, 1, loop=True))
    drum = np.zeros((2, n))
    for _ in range(18):
        f = math.exp(r.uniform(math.log(130), math.log(820)))
        k = ns(0.09)
        ir = modes(k, [(f, 1.0, r.uniform(0.025, 0.06)), (f * 2.3, 0.25, 0.02)], 0.0006)
        drum += pan(convolve(grains(n, r, 55, 0.65), ir, loop=True), r.uniform(-0.8, 0.8))
    gutter = np.zeros(n)
    for _ in range(12):
        gutter += convolve(grains(n, r, 7, 0.5), ping(math.exp(r.uniform(math.log(420), math.log(1500))), 0.05, r, 0.25), loop=True)
    x = roar * 0.10 + drum * 0.10 + pan(gutter, 0.7) * 0.10
    x = in_room(x, room_ir(0.6, r, bright=0.25, pre=0.006, early=6, size=0.03), 0.25, loop=True)
    return at_level(filt(x, ("hp", 60, 0.7), ("lp", 2600, 0.6), loop=True), -27.0, -8.0)


# --------------------------------------------------------------------------
# Air
# --------------------------------------------------------------------------
def wind() -> np.ndarray:
    """Pressure before the storm: slow gusts, an edge that whistles, leaves far off."""
    r = rng("wind")
    n = frames(32.0)
    gust = drift(n, r, 3.2, 0.0, 1.0, loop=True) * 0.75 + drift(n, r, 1.1, 0.0, 1.0, loop=True) * 0.25
    out = np.zeros((2, n))
    for ch in range(2):
        lean = np.roll(gust, ns(0.35) * ch)
        low = filt(tilted(n, r, 5.5, 35.0), ("lp", 420, 0.6), loop=True) * (0.30 + 0.70 * lean)
        mid = moving_band(n, r, 260 + 520 * lean ** 1.3, 0.55) * lean ** 1.6
        edge = moving_band(n, r, 640 + 420 * np.roll(lean, ns(0.1)), 0.055) * lean ** 3.0
        leaves = filt(tilted(n, r, 1.0), ("hp", 2200, 0.7), ("lp", 7000, 0.6), loop=True) * lean ** 2.4 * (0.6 + 0.4 * drift(n, r, 0.25, 0, 1, loop=True))
        out[ch] = low * 0.30 + mid * 1.15 + edge * 0.60 + leaves * 0.11
    return at_level(filt(out, ("hp", 70, 0.7), loop=True), -26.0)


def _cicada(n: int, r, centre: float, rate: float, syllable: float) -> np.ndarray:
    """One insect: a narrow band chopped by its drum, in long swells. Rates fit the loop."""
    secs = n / SR
    t = np.arange(n) / n
    buzz = np.cos(math.pi * ((t * round(rate * secs)) % 1.0)) ** 2
    beat = 1.0 if not syllable else 0.35 + 0.65 * np.clip(0.5 + 0.9 * np.sin(TAU * round(syllable * secs) * t), 0, 1)
    swell = np.clip(drift(n, r, 4.5, -0.25, 1.0, loop=True), 0, 1)
    x = filt(tilted(n, r, 0.0), ("bp", centre, 5.0), ("bp", centre * 1.02, 3.0), loop=True)
    return x * buzz * beat * swell


def day() -> np.ndarray:
    """Hot afternoon: cicadas in the trees, canvas awnings moving, a road somewhere."""
    r = rng("day")
    n = frames(32.0)
    out = np.zeros((2, n))
    for i in range(7):
        x = _cicada(n, r, r.uniform(4100, 5600), r.uniform(92, 150), [0, 0, 6.5, 0, 8.2, 0, 5.4][i])
        far = r.uniform(0.35, 1.0)
        out += pan(filt(x, ("lp", 5200 + 2500 * far, 0.7), loop=True), r.uniform(-0.9, 0.9)) * far * 0.50
    out = in_room(out, room_ir(0.9, r, bright=0.5, pre=0.03, early=4, size=0.09), 0.18, loop=True)
    breeze = 0.35 + 0.65 * drift(n, r, 3.0, 0, 1, loop=True)
    air = filt(noise2(n, r, 4.0), ("hp", 110, 0.7), ("lp", 900, 0.6), loop=True) * breeze
    leaves = filt(noise2(n, r, 1.0), ("hp", 2500, 0.7), ("lp", 6500, 0.6), loop=True) * breeze ** 2
    road = filt(noise2(n, r, 6.0), ("hp", 60, 0.7), ("lp", 260, 0.7), loop=True) * (0.6 + 0.4 * drift(n, r, 5.0, 0, 1, loop=True))
    t = np.arange(n) / n
    turn = np.clip(np.sin(TAU * 2 * t + 1.0) * 1.6 - 0.5, 0, 1)      # twice in the loop one starts up close by
    near = _cicada(n, r, 4550, 118, 0) * turn * (0.55 + 0.45 * np.sin(TAU * round(3.4 * n / SR) * t))
    out = out * 0.17 + pan(near, 0.55) * 0.10 + air * 0.030 + leaves * 0.020 + road * 0.016
    for _ in range(15):                            # canvas: a soft low flap, then two or three smaller ones
        t0, p = r.uniform(0, n / SR), r.uniform(-0.7, 0.7)
        for j in range(r.integers(2, 5)):
            k = ns(r.uniform(0.05, 0.11))
            flap = filt(white(k, r), ("bp", r.uniform(170, 420), 0.8), ("lp", 1500, 0.7)) * np.sin(math.pi * np.linspace(0, 1, k) ** 0.6) ** 2
            put(out, pan(flap, p), t0 + j * r.uniform(0.09, 0.17), 0.20 * 0.75 ** j, loop=True)
    for _ in range(9):                             # sparrows on the wires, a long way off
        t0, p = r.uniform(0, n / SR), r.uniform(-0.8, 0.8)
        for j in range(r.integers(1, 5)):
            put(out, pan(_chirp(r, r.uniform(3300, 4300), r.uniform(0.7, 1.3), r.uniform(0.035, 0.07)), p), t0 + j * r.uniform(0.12, 0.22), 0.014, loop=True)
    return at_level(out, -31.0)


def crowd() -> np.ndarray:
    """People round the stalls, setting things up. Voices without words, a knock, a laugh-like run."""
    r = rng("crowd")
    n = ns(24.0)
    x = murmur(24.0, "stalls", 22, 0.25, 1700)
    for _ in range(20):                            # poles, boxes, folding tables
        k = ns(0.14)
        f = r.uniform(260, 900)
        y = modes(k, [(f, 1.0, 0.07), (f * 1.71, 0.5, 0.05), (f * 2.83, 0.3, 0.04)], 0.0008)
        put(x, pan(filt(y, ("lp", 1900, 0.7)), r.uniform(-0.8, 0.8)), r.uniform(0, 24), r.uniform(0.02, 0.09) * 6, loop=True)
    x = filt(x, ("lp", 3200, 0.6), loop=True)
    return at_level(x[:, :n], -27.0)


def room() -> np.ndarray:
    """An empty concrete room. Air, a building settling, nothing electric: the power may be out."""
    r = rng("room")
    n = frames(16.0)
    x = filt(noise2(n, r, 5.0), ("hp", 70, 0.7), ("lp", 480, 0.6), ("pk", 182, 2.0, 5.0), loop=True)
    x = x * (0.85 + 0.15 * drift(n, r, 2.5, 0, 1, loop=True)) + filt(noise2(n, r, 2.0), ("hp", 1500, 0.7), ("lp", 5000, 0.6), loop=True) * 0.03
    for _ in range(4):
        y = modes(ns(0.12), [(r.uniform(180, 420), 1.0, 0.05), (r.uniform(700, 1300), 0.3, 0.02)], 0.001)
        put(x, pan(y, r.uniform(-0.7, 0.7)), r.uniform(0, 16), 0.35, loop=True)
    return at_level(x, -42.0)


# --------------------------------------------------------------------------
# Morning
# --------------------------------------------------------------------------
def _chirp(r, f: float, bend: float, d: float) -> np.ndarray:
    n = ns(d)
    u = np.linspace(0, 1, n)
    x = glide(f * (1 + 0.18 * bend * np.sin(math.pi * u) - 0.10 * u))
    return x * np.sin(math.pi * u) ** 1.2


def _coo(r, f: float, d: float) -> np.ndarray:
    n = ns(d)
    u = np.linspace(0, 1, n)
    x = glide(f * (1 + 0.05 * np.sin(math.pi * u) + 0.006 * np.sin(TAU * 27 * tl(n))))
    return (x + 0.12 * x ** 3) * np.sin(math.pi * u ** 0.7) ** 1.1


def birds() -> np.ndarray:
    """First light after the storm: a few birds, one dove, water still coming off the roofs."""
    r = rng("birds")
    n = frames(40.0)
    out = np.zeros((2, n))
    calls = np.zeros((2, n))
    # three singers, each with its own phrase that never comes back exactly the same
    singers = [(2500.0, -0.6, [(0, .07, 1.0), (.10, .06, .8), (.19, .12, 1.3)], 5.4), (3150.0, 0.5, [(0, .05, .6), (.08, .05, .9), (.16, .05, .6), (.24, .10, 1.4)], 7.3), (3900.0, 0.1, [(0, .04, 1.2), (.07, .04, 1.2)], 4.1)]
    for f, p, phrase, gap in singers:
        t = r.uniform(0, gap)
        while t < n / SR - 1.0:
            up = r.uniform(0.94, 1.07)
            for at, d, b in phrase[:r.integers(1, len(phrase) + 1)]:
                put(calls, pan(_chirp(r, f * up * r.uniform(0.97, 1.03), b, d), p), t + at, r.uniform(0.5, 1.0) * 0.10, loop=True)
            t += gap * r.uniform(0.6, 1.8)
    for t0 in (6.0, 21.5, 33.0):                   # dove on the far roof
        for at, d, g in ((0.0, 0.26, 0.6), (0.42, 0.55, 1.0), (1.12, 0.30, 0.6), (1.52, 0.28, 0.5)):
            put(calls, pan(_coo(r, 455 * (1.05 if d > 0.5 else 1.0), d), 0.75), t0 + at + r.uniform(-0.02, 0.02), 0.075 * g, loop=True)
    ir = room_ir(1.5, r, bright=0.45, pre=0.04, early=5, size=0.15)
    calls = in_room(filt(calls, ("lp", 6500, 0.7), loop=True), ir, 0.45, loop=True)
    drips = np.zeros((2, n))
    for f, p, gap in ((1150.0, -0.3, 1.9), (1730.0, 0.35, 2.7), (820.0, -0.75, 4.3), (2300.0, 0.7, 3.4)):
        t = r.uniform(0, gap)
        while t < n / SR - 0.3:
            put(drips, pan(ping(f * r.uniform(0.93, 1.08), 0.07, r, 0.22), p), t, r.uniform(0.4, 1.0) * 0.16, loop=True)
            if r.uniform() < 0.35:
                put(drips, pan(ping(f * 1.4 * r.uniform(0.95, 1.05), 0.04, r, 0.2), p), t + 0.05, 0.06, loop=True)
            t += gap * r.uniform(0.75, 1.3)
    drips = in_room(drips, room_ir(0.8, r, bright=0.4, pre=0.01, early=8, size=0.05), 0.22, loop=True)
    air = filt(noise2(n, r, 4.5), ("hp", 90, 0.7), ("lp", 700, 0.6), loop=True) * (0.6 + 0.4 * drift(n, r, 4.0, 0, 1, loop=True)) * 0.012
    out = calls + drips * 0.8 + air
    return at_level(out, -34.0)


# --------------------------------------------------------------------------
# Night, under everything
# --------------------------------------------------------------------------
def _partials(n: int, r, table) -> np.ndarray:
    """Slow-breathing low tones; every frequency makes whole turns in the loop. table = (Hz, level, breaths)."""
    t = np.arange(n) / n
    secs = n / SR
    out = np.zeros((2, n))
    for f, a, b in table:
        x = np.sin(TAU * round(f * secs) * t + r.uniform(0, TAU))
        env = (0.5 - 0.5 * np.cos(TAU * b * t + r.uniform(0, TAU))) ** 1.5
        out += pan(x * env, r.uniform(-0.5, 0.5)) * a
    return out


def drone() -> np.ndarray:
    """Dark air with a floor under it. The tones share no scale on purpose."""
    r = rng("drone")
    n = frames(32.0)
    low = _partials(n, r, [(43.7, 1.0, 3), (58.3, 0.8, 2), (71.9, 0.6, 5), (101.3, 0.34, 3), (137.9, 0.22, 4), (189.1, 0.12, 2), (246.7, 0.07, 5)])
    air = filt(noise2(n, r, 6.0), ("hp", 55, 0.7), ("lp", 210, 0.6), loop=True) * (0.5 + 0.5 * drift(n, r, 5.0, 0, 1, loop=True))
    x = low * 0.30 + air * 0.22
    for _ in range(3):                             # something heavy shifts, far below
        k = ns(2.2)
        y = filt(white(k, r), ("bp", r.uniform(75, 130), 5.0)) * np.sin(math.pi * np.linspace(0, 1, k)) ** 2
        put(x, pan(y, r.uniform(-0.6, 0.6)), r.uniform(0, 30), 1.6, loop=True)
    x = in_room(x, room_ir(2.2, r, bright=0.2, pre=0.03, early=4, size=0.1), 0.2, loop=True)
    return at_level(filt(x, ("hp", 36, 0.7), loop=True), -31.0)


def tension() -> np.ndarray:
    """Someone knows where you are. Neighbouring tones that beat against each other, and air
    pressing in slow pulses."""
    r = rng("tension")
    n = frames(24.0)
    t = np.arange(n) / n
    beat = _partials(n, r, [(87.3, 0.9, 6), (92.9, 0.9, 6), (131.7, 0.5, 9), (139.3, 0.5, 9), (207.1, 0.26, 12), (219.7, 0.24, 12), (331.0, 0.10, 8), (352.7, 0.09, 8)])
    push = (0.5 + 0.5 * np.sin(TAU * 20 * t)) ** 3
    air = filt(noise2(n, r, 3.5), ("hp", 150, 0.7), ("lp", 950, 0.7), loop=True) * (0.25 + 0.75 * push)
    thin = np.stack([moving_band(n, r, 1350 + 500 * drift(n, r, 1.5, 0, 1, loop=True), 0.05) for _ in range(2)]) * (0.4 + 0.6 * drift(n, r, 2.0, 0, 1, loop=True))
    x = beat * 0.34 + air * 0.15 + thin * 0.030
    return at_level(filt(x, ("hp", 50, 0.7), loop=True), -27.0)


# --------------------------------------------------------------------------
# Far away
# --------------------------------------------------------------------------
def thunder(i: int) -> np.ndarray:
    """0 = near, a tear and a slam; 1 = long roll; 2 = two strokes behind the hills."""
    r = rng("thunder %d" % i)
    secs, crack, strokes = [(6.0, 1.0, [(0.05, 1.0)]), (8.0, 0.0, [(0.3, 0.55), (1.7, 0.8), (3.2, 0.5)]), (7.0, 0.25, [(0.1, 0.7), (1.5, 1.0)])][i]
    n = ns(secs)
    out = np.zeros((2, n))
    for at, g in strokes:
        if crack:
            k = ns(0.55)
            tear = filt(grains(k, r, 900, 1.0, curve([(0, 1), (0.12, 0.8), (0.55, 0.05)], k)), ("hp", 300, 0.7), ("lp", 5200, 0.7)) * curve([(0, 0.3), (0.06, 1), (0.55, 0)], k)
            put(out, pan(limit(tear, -6.0), r.uniform(-0.2, 0.2)), at, 2.2 * crack * g)
        for j in range(34):                       # the bolt is kilometres long: its parts arrive one after another
            late = r.gamma(1.6, 0.42 if i == 0 else 0.62)
            k = ns(r.uniform(0.35, 1.1))
            fc = 95 + 520 * math.exp(-late * (1.6 if i == 0 else 2.6)) * r.uniform(0.6, 1.2)
            y = filt(white(k, r), ("lp", fc, 0.8), ("lp", fc * 1.7, 0.7), ("hp", 28, 0.7)) * np.sin(math.pi * np.linspace(0, 1, k) ** 0.35) ** 1.5
            put(out, pan(y, r.uniform(-0.7, 0.7)), at + 0.03 + late, g * math.exp(-late * 0.75) * r.uniform(0.4, 1.0) * math.sqrt(400 / fc))
    out = in_room(out, room_ir(2.8, r, bright=0.12, pre=0.06, early=5, size=0.25), 0.35)
    out = limit(filt(out, ("hp", 30, 0.7)) * db(-17.0 - loudness(out)), -3.0)
    return fade(out, 0.002, 1.8)


def siren() -> np.ndarray:
    """Not the school's alarm. A motor siren over the roofs: it climbs for four seconds, holds
    two, and at 6.0 s, when the power goes, it winds down by itself in the quiet."""
    r = rng("siren")
    n = ns(17.0)
    f = curve([(0, 120), (0.7, 205), (1.6, 325), (2.8, 428), (4.0, 466), (6.0, 474), (7.2, 432), (9.0, 330), (11.0, 222), (13.0, 135), (14.5, 85), (17, 60)], n)
    f = np.convolve(np.pad(f, (3000, 3000), "edge"), np.hanning(6001) / np.hanning(6001).sum(), "valid")
    f = f * (1 + 0.004 * np.sin(TAU * 0.9 * tl(n)))
    ph = TAU * np.cumsum(f) / SR
    # a siren is air chopped by a spinning drum with two rows of holes, a minor third apart
    x = np.zeros(n)
    for ratio, g in ((1.0, 1.0), (1.1892, 0.62)):
        for h, a in ((1, 1.0), (2, 0.42), (3, 0.38), (4, 0.16), (5, 0.18), (7, 0.09)):
            x += g * a * np.sin(h * ratio * ph + r.uniform(0, TAU))
    blow = filt(white(n, r), ("bp", 900, 0.7)) * 0.25
    env = curve([(0, 0), (0.5, 0.22), (2.4, 0.8), (4.0, 1.0), (6.0, 1.0), (7.5, 0.72), (10.0, 0.34), (12.5, 0.10), (14.5, 0.0), (17, 0)], n)
    x = filt((x + blow) * env, ("hp", 170, 0.7), ("lp", 2300, 0.7), ("lp", 3200, 0.6))
    out = np.stack([x, x]) * 0.55
    for lag, g, p in ((0.21, 0.42, -0.8), (0.37, 0.34, 0.8), (0.62, 0.24, -0.5), (0.93, 0.17, 0.6), (1.35, 0.10, -0.2)):      # roofs, hills
        put(out, pan(filt(x, ("lp", 1500, 0.6)), p), lag, g)
    out = in_room(out, room_ir(2.6, r, bright=0.2, pre=0.08, early=4, size=0.3), 0.22)
    return peak(fade(out, 0.05, 1.2), -3.0)


def bell() -> np.ndarray:
    """Electric bell on a corridor wall, one push of two seconds."""
    r = rng("bell")
    n = ns(3.8)
    x = np.zeros(n)
    gong = modes(ns(1.4), [(1180, 0.8, 1.3), (1192, 0.5, 1.2), (2470, 0.7, 0.8), (3890, 0.5, 0.5), (5630, 0.3, 0.3), (7420, 0.14, 0.2), (640, 0.25, 0.5)], 0.0003)
    t = 0.02
    while t < 2.1:
        put(x, gong, t, r.uniform(0.75, 1.0) * 0.14)
        put(x, modes(ns(0.02), [(2900, 0.5, 0.01), (1700, 0.6, 0.012)]), t, 0.10)
        t += 1 / 23.0 * r.uniform(0.97, 1.03)
    out = in_room(filt(x, ("lp", 6500, 0.7)), room_ir(1.8, r, bright=0.35, pre=0.02, early=8, size=0.12), 0.28)
    return peak(fade(out, 0.0, 0.6), -5.0)


def blackout() -> np.ndarray:
    """Breakers falling one after another, nearer each time, then every lamp letting go."""
    r = rng("blackout")
    n = ns(3.0)
    out = np.zeros((2, n))
    for at, g, p, dark in ((0.0, 0.40, -0.7, 700), (0.17, 0.55, 0.6, 1000), (0.31, 1.0, 0.0, 4500)):
        k = ns(0.9)
        y = modes(k, [(47, 1.0, 0.45), (71, 0.8, 0.35), (118, 0.6, 0.25), (203, 0.45, 0.20), (331, 0.35, 0.16), (547, 0.25, 0.12), (890, 0.18, 0.09), (1430, 0.12, 0.06), (2350, 0.08, 0.04)], 0.0005)
        c = ns(0.012)
        y[:c] += filt(white(c, r), ("bp", 1900, 0.6)) * decay(c, 0.01) * 0.9
        put(out, pan(filt(saturate(y, 1.6), ("lp", dark, 0.7)), p), at, g)
    k = ns(0.8)                                    # the hum everybody had stopped hearing drops away
    f = 120 * curve([(0, 1), (0.10, 0.97), (0.8, 0.30)], k)
    hum = sum(a * glide(f * h) for h, a in ((1, 0.5), (2, 0.35), (3, 0.22), (5, 0.10))) * curve([(0, 0.8), (0.12, 1.0), (0.8, 0)], k) ** 1.5
    put(out, np.stack([hum, hum]), 0.31, 0.20)
    for _ in range(9):                             # tubes cooling
        put(out, pan(modes(ns(0.05), [(r.uniform(3200, 6400), 1.0, 0.03)], 0.0004), r.uniform(-0.8, 0.8)), r.uniform(0.5, 1.7), r.uniform(0.01, 0.035))
    out = in_room(out, room_ir(1.6, r, bright=0.25, pre=0.02, early=7, size=0.10), 0.20)
    return peak(fade(filt(out, ("hp", 28, 0.7)), 0.0, 0.8), -2.0)
