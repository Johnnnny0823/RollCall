"""Things on the day of the fair, version 0.4: a car and a wall, alarms, fire, the extinguisher, people who
fall, a door that is run into, a sheet.

One bank, "street". Nothing in it is louder than a scream of version 0.3 (peak -9.3 dBFS, loudest 50 ms -14.3 dB):
forty of these may sound at once, so what is big has to be long and low, not high in level. `tame` sees to it.
"""
from __future__ import annotations

import math

import numpy as np

from dsp import SR, TAU, convolve, curve, db, drift, fade, filt, glide, grains, in_room, modes, ns, punch, put, room_ir, saturate, tilted, tl, white
from objects import BOOK, _blow, _frame, _groan, board, burst, crackle, metal, mixed, ringing, small_room, stick, swish, thump
from outbreak import place
from people import _cloth

TOP = -10.3            # dBFS as mixed; the takes of one sound differ by up to 0.7 dB on top of that


def tame(x: np.ndarray, level: float, top: float = TOP, loop: bool = False) -> np.ndarray:
    """Bring the loudest 50 ms to `level` without any sample passing `top`, measured behind the filter of
    objects.finish. Points are rounded off, not turned down: that keeps the weight of a blow, and it has no
    memory, so a loop stays a loop."""
    c, k = db(top), 0.55 * db(top)
    for _ in range(24):
        x = x * db(level - punch(x))
        y = filt(x, ("hp", 32, 0.7), loop=loop)
        a = np.abs(y)
        if float(a.max()) <= c * 1.02:
            break
        x = np.where(a > k, np.sign(y) * (k + (c - k) * np.tanh((a - k) / (c - k))), y)
    return x


def soft(bank: str, takes: int, level: float, loop: bool = False, pitch: float = 0.04, name: str = ""):
    """Like objects.sound, with the ceiling of this version. The deepest octave goes first: it would only push the peaks up again."""
    def keep(f):
        def make(r, i):
            return tame(filt(f(r, i), ("hp", 48, 0.6), loop=loop), level, TOP, loop)
        BOOK[name or f.__name__] = {"make": make, "bank": bank, "takes": takes, "level": level, "loop": loop, "pitch": pitch}
        return f
    return keep


# --------------------------------------------------------------------------
# Cars
# --------------------------------------------------------------------------
def _tyres(r, d: float) -> np.ndarray:
    """Rubber that lets go of the road: two howls a little apart, neither of them steady."""
    n = ns(d)
    x = np.zeros(n)
    for f0, g in ((1010.0, 1.0), (1330.0, 0.6), (640.0, 0.4)):
        f = f0 * r.uniform(0.95, 1.05) * np.linspace(1.06, 0.88, n) * (1 + 0.05 * drift(n, r, 0.03, -1, 1))
        x += (glide(f) + 0.45 * glide(2 * f, 0.7) + 0.2 * glide(3 * f, 1.9)) * g * (0.5 + 0.5 * drift(n, r, 0.02, 0, 1))
    x += filt(white(n, r), ("bp", 1500, 0.7)) * 0.5
    return x * curve([(0, 0), (0.05, 0.7), (d * 0.8, 1.0), (d, 0.6)], n) * 0.35


def _hubcap(r, d: float) -> np.ndarray:
    """A wheel trim that rolls off, tips over, and spins down on its rim, faster and flatter."""
    n = ns(d)
    e = np.zeros(n)
    t, gap = 0.0, 0.21
    while t < d - 0.05:
        put(e, burst(ns(0.004), r, 2600, 0.5, 0.003), t, (0.35 + 0.65 * (1 - t / d)) * r.uniform(0.7, 1.0))
        t += gap * r.uniform(0.93, 1.05)
        gap = max(0.028, gap * 0.90)
    return fade(ringing(e, metal(ns(0.35), 690, r, 9, 0.24, 0.35)), 0.0, 0.05)


@soft("street", 2, -16.0, pitch=0.02)
def crash(r, i):
    """Brakes, too late; bonnet and wall; the tail swings round and hits as well; glass, a wheel trim, steam."""
    x = np.zeros(ns(4.4))
    a = 0.62
    put(x, _tyres(r, a), 0.0, 0.55)
    m = ns(1.5)
    hit = saturate(thump(m, 48, 0.45, 0.6) * 0.9 + thump(m, 83, 0.24, 0.5) * 0.8, 1.6)
    hit += metal(m, 122, r, 15, 0.85, 0.45) * 0.9 + metal(m, 214, r, 13, 0.5, 0.4) * 0.6
    hit += crackle(m, r, 2600, 900, 0.4, curve([(0, 1), (0.10, 0.75), (0.32, 0.12), (0.8, 0.0)], m), 0.9) * 1.7
    hit += burst(m, r, 480, 0.4, 0.16, 0.002) * 1.4
    put(x, hit, a, 1.0)
    back = metal(ns(0.8), 168, r, 13, 0.4, 0.5) * 0.8 + thump(ns(0.8), 66, 0.22) * 0.9
    put(x, back, a + r.uniform(0.27, 0.34), 0.62)
    for _ in range(54):                                                  # every window but one
        t = r.gamma(1.6, 0.20)
        f = math.exp(r.uniform(math.log(2100), math.log(7800)))
        put(x, modes(ns(0.2), [(f, 1.0, r.uniform(0.04, 0.15)), (f * r.uniform(1.3, 1.7), 0.5, 0.05)], 0.0002), a + 0.01 + t, r.uniform(0.10, 0.40) * math.exp(-t * 0.7))
    put(x, _hubcap(r, 1.9), a + 0.85, 0.24)
    k = ns(3.0)
    put(x, filt(white(k, r), ("bp", 2900, 0.5), ("hp", 1100, 0.7)) * curve([(0, 0), (0.4, 1.0), (1.4, 0.45), (3.0, 0)], k) ** 1.3, a + 0.6, 0.10)
    put(x, _groan(r, 0.5, 96, 58), a + 0.75, 0.16)
    return place(fade(x, 0.004, 0.3), r, 1.6, 0.20, 0.3, 0.06, 0.2, 0.7)


def _reed(n: int, f: float, r, gate: np.ndarray) -> np.ndarray:
    """A car horn: a steel membrane in a snail shell. Harsh, and it takes a moment to speak."""
    ph = TAU * np.cumsum(f * (1 - 0.05 * np.exp(-tl(n) / 0.03))) / SR
    x = sum(np.cos(k * ph - math.pi * k * (k - 1) / 14) * k ** -0.75 for k in range(1, 15) if k * f < 9000)      # phases spread: loud, not spiky
    return x * gate * 0.16


def _gates(n: int, spans, soft_: float = 0.008) -> np.ndarray:
    """1 inside the [from, to] spans, 0 outside, round corners."""
    g = np.zeros(n)
    for a, b in spans:
        g[ns(a):ns(b)] = 1.0
    w = np.hanning(ns(soft_) | 1)
    return np.convolve(g, w / w.sum(), "same")


def _box(n: int, f: np.ndarray, gate: np.ndarray, drive: float = 2.6) -> np.ndarray:
    """The electronic kind: a square wave through a small horn under the bonnet."""
    x = np.sin(TAU * np.cumsum(f) / SR)
    x = saturate(x, drive)
    return filt(x * gate, ("hp", 480, 0.8), ("pk", 1700, 1.4, 5.0), ("pk", 3100, 2.0, 4.0), ("lp", 5200, 0.8), loop=True) * 0.6


def _parked(x: np.ndarray, r) -> np.ndarray:
    """Between two buildings, on a loop."""
    return in_room(x, room_ir(1.1, r, bright=0.3, pre=0.05, early=6, size=0.16), 0.15, loop=True).mean(axis=0)


@soft("street", 1, -18.0, loop=True, pitch=0.0)
def alarm_0(r, i):
    """Its own horn, on and off, on and off."""
    n = ns(3.2)
    g = _gates(n, [(k * 0.8 + 0.02, k * 0.8 + 0.44) for k in range(4)], 0.014)
    return _parked(filt(_reed(n, 415.0, r, g) + _reed(n, 522.0, r, g), ("hp", 260, 0.7), ("pk", 2400, 1.0, 4.0), ("lp", 6500, 0.7), loop=True), r)


@soft("street", 1, -18.0, loop=True, pitch=0.0)
def alarm_1(r, i):
    """Up, up, up, up: nine short sweeps, then a breath."""
    n = ns(2.7)
    u = (tl(n) / 0.27) % 1.0
    f = 720.0 * (2.15 ** u)
    return _parked(_box(n, f, _gates(n, [(k * 0.27 + 0.004, k * 0.27 + 0.262) for k in range(9)], 0.006)), r)


@soft("street", 1, -18.0, loop=True, pitch=0.0)
def alarm_2(r, i):
    """Two notes, a fourth apart, for ever."""
    n = ns(2.4)
    k = (tl(n) / 0.30).astype(int) % 2
    f = np.where(k == 0, 1075.0, 806.0)
    w = np.hanning(221)
    f = np.convolve(np.pad(f, 110, "wrap"), w / w.sum(), "valid")
    return _parked(_box(n, f, _gates(n, [(j * 0.30 + 0.004, j * 0.30 + 0.294) for j in range(8)], 0.007), 1.7), r)


@soft("street", 1, -18.0, loop=True, pitch=0.0)
def alarm_3(r, i):
    """The kind that cannot decide: trill, slow siren, five barks, a long climb."""
    n = ns(6.4)
    t = tl(n)
    f = np.full(n, 1500.0)
    spans = []
    a = t < 1.2
    f[a] = 1580.0 + 210.0 * np.sign(np.sin(TAU * 13.0 * t[a]))
    spans.append((0.01, 1.18))
    a = (t >= 1.3) & (t < 3.2)
    f[a] = 620.0 + 900.0 * np.sin(math.pi * (t[a] - 1.3) / 1.9) ** 1.2
    spans.append((1.31, 3.18))
    for j in range(5):
        s = 3.35 + 0.24 * j
        a = (t >= s) & (t < s + 0.13)
        f[a] = 1900.0 * (0.52 ** ((t[a] - s) / 0.13))
        spans.append((s, s + 0.125))
    a = (t >= 4.7) & (t < 6.2)
    f[a] = 560.0 * (3.2 ** ((t[a] - 4.7) / 1.5))
    spans.append((4.71, 6.18))
    return _parked(_box(n, f, _gates(n, spans, 0.008)), r)


@soft("street", 1, -18.0, loop=True, pitch=0.0)
def alarm_4(r, i):
    """An old van: a low hooter with a loose lid, short short long."""
    n = ns(2.8)
    g = _gates(n, [(0.02, 0.20), (0.34, 0.52), (0.66, 1.60)], 0.016)
    x = _reed(n, 262.0, r, g) + _reed(n, 330.0, r, g) * 0.7
    lid = ringing(grains(n, r, 46, 0.4, g), metal(ns(0.12), 540, r, 8, 0.06, 0.3), True) * 0.35
    return _parked(filt(saturate(x, 1.4) + lid, ("hp", 180, 0.7), ("pk", 900, 1.0, 5.0), ("lp", 4200, 0.7), loop=True), r)


@soft("street", 2, -23.0, pitch=0.03)
def car_dead(r, i):
    """It wants to, once more. The horn sinks into a groan, and then there is only the relay."""
    x = np.zeros(ns(1.5))
    d = 0.34 + 0.08 * i
    n = ns(d)
    f = np.linspace(1.0, 0.42, n) ** 1.3
    ph = TAU * np.cumsum(330.0 * f) / SR
    y = sum(np.cos(k * ph + 0.3 * k) * k ** -0.9 for k in range(1, 12)) * 0.2
    put(x, fade(filt(y, ("lp", 2200, 0.7)) * np.linspace(1, 0.2, n) ** 1.2, 0.01, 0.05), 0.02, 0.8)
    t = d + 0.10
    for k in range(5 + i):
        put(x, modes(ns(0.05), [(2100 * r.uniform(0.97, 1.03), 0.8, 0.014), (3600, 0.5, 0.009), (820, 0.7, 0.022)], 0.0002), t, 0.9 * 0.83 ** k)
        t += 0.105 + 0.016 * k
    return small_room(fade(x, 0.002, 0.05), r, 0.10, 0.4)


# --------------------------------------------------------------------------
# People who fall
# --------------------------------------------------------------------------
@soft("street", 4, -20.0, pitch=0.06)
def trip(r, i):
    """A shoe that catches, a knee, the whole length of somebody, both palms, and what they carried."""
    x = np.zeros(ns(1.6))
    m = ns(0.10)
    put(x, filt(white(m, r), ("bp", 1300, 0.6)) * np.sin(math.pi * np.linspace(0, 1, m) ** 0.6), 0.0, 0.45)
    at = r.uniform(0.15, 0.20)
    put(x, mixed(thump(ns(0.2), 112, 0.09, 0.4), burst(ns(0.1), r, 760, 0.6, 0.04)), at, 0.55)
    at += r.uniform(0.07, 0.11)
    put(x, mixed(thump(ns(0.35), 74, 0.18, 0.5) * 1.2, burst(ns(0.2), r, 520, 0.6, 0.07), _cloth(r, 0.3, 1300) * 0.6), at, 1.0)
    for k in range(2):
        put(x, burst(ns(0.05), r, 1700, 0.8, 0.018) + burst(ns(0.05), r, 700, 0.8, 0.03) * 0.7, at + r.uniform(0.02, 0.09), 0.50)
    what = i % 4
    if what == 0:                                                        # keys and coins
        for _ in range(9):
            put(x, modes(ns(0.12), [(r.uniform(3400, 6200), 1.0, 0.05), (r.uniform(6300, 8200), 0.4, 0.03)], 0.0002), at + 0.10 + r.gamma(1.6, 0.13), r.uniform(0.08, 0.22))
    elif what == 1:                                                      # a paper cup and ice
        for k in range(5):
            put(x, board(ns(0.06), r.uniform(520, 760), r, 0.025, 2200, 0.3), at + 0.14 + 0.10 * k * r.uniform(0.8, 1.2), 0.30 * 0.75 ** k)
        put(x, crackle(ns(0.3), r, 240, 3600, 0.9, np.linspace(1, 0, ns(0.3)), 0.6), at + 0.16, 0.30)
    elif what == 2:                                                      # a bag that slides
        k = ns(0.4)
        put(x, filt(white(k, r), ("bp", 950, 0.6)) * np.linspace(1, 0, k) ** 1.5, at + 0.10, 0.28)
        put(x, thump(ns(0.15), 130, 0.06), at + 0.50, 0.30)
    else:                                                                # a stool goes with them
        put(x, metal(ns(0.5), 330, r, 11, 0.24, 0.4), at + 0.06, 0.40)
        put(x, metal(ns(0.4), 410, r, 9, 0.18, 0.4), at + 0.27, 0.22)
    return small_room(fade(x, 0.001, 0.08), r, 0.07)


# --------------------------------------------------------------------------
# Fire
# --------------------------------------------------------------------------
def _flutter(n: int, r, quick: float, loop: bool = True) -> np.ndarray:
    """What a flame does to the air: it never holds still and never repeats."""
    return 0.45 + 0.55 * drift(n, r, 1.0 / quick, 0, 1, loop=loop) * (0.55 + 0.45 * drift(n, r, 0.6, 0, 1, loop=loop))


def _pops(x: np.ndarray, r, per_s: float, g0: float, g1: float, secs: float, lo: float = 700.0, hi: float = 3600.0) -> None:
    for _ in range(int(per_s * secs)):
        f = math.exp(r.uniform(math.log(lo), math.log(hi)))
        y = modes(ns(0.05), [(f, 1.0, 0.012), (f * 1.7, 0.6, 0.007), (f * 0.38, 0.7, 0.02)], 0.0002) + burst(ns(0.05), r, f * 1.4, 0.6, 0.006) * 0.8
        put(x, y, r.uniform(0, secs), g0 + (g1 - g0) * r.uniform() ** 3, loop=True)


@soft("street", 1, -28.0, loop=True, pitch=0.0)
def fire_low(r, i):
    """A stall that has just caught: crackling, a little breath, dry wood."""
    secs = 5.8
    n = ns(secs)
    x = filt(tilted(n, r, 3.0), ("hp", 110, 0.7), ("lp", 620, 0.6), loop=True) * _flutter(n, r, 11) * 0.09
    x += filt(tilted(n, r, 0.5), ("bp", 2600, 0.5), loop=True) * _flutter(n, r, 6) * 0.020
    x += filt(grains(n, r, 150, 0.8, 0.3 + 0.7 * drift(n, r, 0.4, 0, 1, loop=True)), ("bp", 2900, 0.6), loop=True) * 0.35
    _pops(x, r, 7.0, 0.05, 0.50, secs)
    return x


@soft("street", 1, -22.5, loop=True, pitch=0.0)
def fire_high(r, i):
    """The whole stall. The roar is lower than one expects, and something in it keeps giving way."""
    secs = 7.2
    n = ns(secs)
    fl = _flutter(n, r, 9)
    x = filt(tilted(n, r, 3.0, 50.0), ("hp", 62, 0.7), ("lp", 260, 0.6), loop=True) * (0.5 + 0.5 * fl) * 0.24
    x += filt(tilted(n, r, 2.5), ("hp", 180, 0.7), ("lp", 1300, 0.6), loop=True) * fl ** 1.5 * 0.24
    x += filt(tilted(n, r, 0.5), ("hp", 1800, 0.7), ("lp", 6200, 0.6), loop=True) * fl * 0.030
    x += filt(grains(n, r, 330, 0.8, fl), ("bp", 2300, 0.5), loop=True) * 0.42
    _pops(x, r, 13.0, 0.06, 0.8, secs, 500, 3200)
    for at in (1.9, 5.3):                                                # a pole bends, a tin falls in
        put(x, metal(ns(0.5), r.uniform(220, 420), r, 10, 0.25, 0.6), at, 0.16, loop=True)
        put(x, board(ns(0.15), r.uniform(120, 170), r, 0.08, 900, 0.3), at + 0.05, 0.30, loop=True)
    return x


def _whoomp(r, d: float, f: float) -> np.ndarray:
    """Gas that has been waiting: the air is pushed away, comes back, and burns."""
    n = ns(d)
    x = swish(n, r, [(0, f), (d * 0.18, f * 3.4), (d, f * 1.2)], 0.7, 0.45) * 1.3
    x += filt(tilted(n, r, 4.0), ("lp", 260, 0.7)) * curve([(0, 0), (0.05, 1.0), (0.22, 0.55), (d, 0)], n) * 0.75
    x += thump(n, 46, 0.35, 0.7, 0.05) * 0.8
    return x


@soft("street", 2, -18.0, pitch=0.03)
def fire_start(r, i):
    """The gas stove goes over: pan, ring, hiss, and then all of it at once."""
    x = np.zeros(ns(2.9))
    put(x, metal(ns(0.6), 270, r, 12, 0.32, 0.4), 0.0, 0.55)
    put(x, metal(ns(0.4), 610, r, 9, 0.2, 0.4), r.uniform(0.09, 0.13), 0.35)
    put(x, metal(ns(0.5), 350, r, 10, 0.26, 0.4), r.uniform(0.25, 0.32), 0.28)
    k = ns(0.55)
    put(x, filt(white(k, r), ("bp", 4100, 0.9)) * np.linspace(0.3, 1, k) ** 1.4, 0.18, 0.10)
    put(x, _whoomp(r, 1.3, 130), 0.72, 1.0)
    m = ns(1.6)
    put(x, crackle(m, r, 520, 2300, 0.5, curve([(0, 0), (0.15, 1), (1.6, 0.15)], m), 0.8), 0.95, 0.5)
    return place(fade(x, 0.0005, 0.4), r, 0.9, 0.12, 0.3, 0.05, 0.14, 0.5)


@soft("street", 3, -20.0, pitch=0.05)
def fire_spread(r, i):
    """The canvas next to it takes hold: a flap, a softer breath, then the same crackling."""
    x = np.zeros(ns(1.9))
    put(x, _cloth(r, 0.35, 1100), 0.0, 0.5)
    put(x, _whoomp(r, r.uniform(0.8, 1.05), r.uniform(170, 230)), 0.10, 1.0)
    m = ns(1.4)
    put(x, crackle(m, r, 640, 2700, 0.5, curve([(0, 0), (0.12, 1), (1.4, 0.1)], m), 0.8), 0.30, 0.5)
    return place(fade(x, 0.002, 0.3), r, 0.8, 0.10, 0.3, 0.05, 0.12, 0.4)


@soft("street", 2, -23.0, pitch=0.04)
def fire_out(r, i):
    """It dies hissing. The metal ticks as it cools."""
    d = 2.1
    n = ns(d)
    env = curve([(0, 0), (0.06, 1.0), (0.5, 0.45), (1.3, 0.12), (d, 0)], n)
    x = filt(white(n, r), ("hp", 1500, 0.6), ("lp", 7000, 0.6)) * env * (0.7 + 0.3 * drift(n, r, 0.05, 0, 1)) * 0.5
    x += filt(tilted(n, r, 4.0), ("lp", 300, 0.7)) * curve([(0, 1), (0.25, 0.2), (0.7, 0)], n) * 0.3
    x += crackle(n, r, 60, 3200, 0.8, env, 0.7) * 0.5
    for _ in range(9):
        put(x, modes(ns(0.09), [(r.uniform(2300, 4300), 1.0, 0.03), (r.uniform(4600, 6500), 0.4, 0.02)], 0.0002), r.uniform(0.5, 1.9), r.uniform(0.04, 0.13))
    return fade(x, 0.003, 0.2)


@soft("street", 3, -19.0, pitch=0.05)
def burn(r, i):
    """Too close: a lick of flame, and hands that beat it out."""
    x = np.zeros(ns(0.95))
    k = ns(0.32)
    put(x, swish(k, r, [(0, 320), (0.10, 1500), (0.32, 500)], 0.8, 0.6), 0.0, 0.9)
    k = ns(0.40)
    put(x, filt(white(k, r), ("bp", 4300, 0.6)) * curve([(0, 0), (0.02, 1), (0.40, 0)], k) ** 1.4, 0.04, 0.40)
    t = 0.26
    for g in (1.0, 0.85, 0.6)[:2 + i % 2]:
        put(x, mixed(burst(ns(0.08), r, 620, 0.6, 0.035), thump(ns(0.1), 128, 0.05) * 0.7, _cloth(r, 0.09, 1600) * 0.7), t, 0.7 * g)
        t += r.uniform(0.12, 0.17)
    return fade(x, 0.001, 0.05)


# --------------------------------------------------------------------------
# The extinguisher
# --------------------------------------------------------------------------
def _bottle(r, t: float = 0.5) -> np.ndarray:
    """A steel cylinder half full of powder: it rings, but not for long."""
    f = r.uniform(395, 425)
    n = ns(t * 1.1)
    return modes(n, [(f, 1.0, t), (f * 2.32, 0.55, t * 0.5), (f * 3.9, 0.35, t * 0.3), (f * 5.7, 0.2, t * 0.2), (f * 0.44, 0.7, t * 0.25)], 0.0004) + burst(n, r, 900, 0.6, 0.02) * 0.4


@soft("street", 2, -21.0, pitch=0.03)
def ext_take(r, i):
    """The red door, the strap, four and a half kilos off a hook, and the pin."""
    x = np.zeros(ns(1.45))
    put(x, metal(ns(0.4), 390, r, 11, 0.20, 0.4), 0.0, 0.55)
    put(x, board(ns(0.1), 300, r, 0.05, 1900, 0.4), 0.0, 0.4)
    put(x, modes(ns(0.08), [(1750, 0.8, 0.03), (2900, 0.5, 0.02), (700, 0.6, 0.03)], 0.0002), 0.30, 0.6)
    put(x, _bottle(r, 0.55), 0.46, 0.85)
    put(x, _cloth(r, 0.18, 1500), 0.50, 0.3)
    for k in range(4):                                                   # a ring on a split pin
        put(x, modes(ns(0.07), [(r.uniform(3300, 4200), 0.8, 0.025), (r.uniform(5000, 6400), 0.4, 0.015)], 0.0002), 0.92 + 0.045 * k * r.uniform(0.8, 1.2), 0.22)
    return small_room(fade(x, 0.0003, 0.05), r, 0.10)


@soft("street", 3, -17.0, pitch=0.05)
def club_ext(r, i):
    """The empty one, used as what it also is."""
    n = ns(0.6)
    x = mixed(_bottle(r, 0.42)[:n] * 0.9, thump(n, r.uniform(82, 96), 0.14, 0.6), burst(n, r, 520, 0.6, 0.05) * 1.1, burst(n, r, 1900, 0.7, 0.012) * 0.7)
    return small_room(fade(x, 0.0, 0.06), r, 0.08)


def _jet(n: int, r, loop: bool) -> np.ndarray:
    """Powder driven through a short hose: broad, and with a body to it."""
    a = 1 + 0.16 * drift(n, r, 0.018, -1, 1, loop=loop) + 0.10 * drift(n, r, 0.11, -1, 1, loop=loop)
    x = filt(tilted(n, r, 0.8), ("hp", 420, 0.6), ("pk", 1450, 0.8, 5.0), ("pk", 3600, 0.9, 4.0), ("lp", 8200, 0.6), loop=loop) * 0.42
    x += filt(tilted(n, r, 3.0), ("bp", 210, 0.7), loop=loop) * 0.30
    return x * a


@soft("street", 1, -20.5, loop=True, pitch=0.0)
def spray(r, i):
    return _jet(ns(3.1), r, True)


@soft("street", 1, -24.0, loop=True, pitch=0.0)
def spray_thin(r, i):
    """What is left in it: the pressure comes in gulps, and between them mostly air."""
    n = ns(3.7)
    gulp = np.clip(drift(n, r, 0.075, -0.35, 1.0, loop=True), 0, 1) ** 1.3
    x = filt(tilted(n, r, 0.3), ("hp", 1500, 0.6), ("pk", 4400, 1.0, 5.0), ("lp", 9000, 0.6), loop=True) * (0.20 + 0.80 * gulp) * 0.36
    x += filt(tilted(n, r, 2.0), ("bp", 620, 1.0), loop=True) * gulp ** 2 * 0.30
    x += filt(grains(n, r, 70, 0.7, gulp), ("bp", 1700, 0.8), loop=True) * 0.6
    return x


@soft("street", 2, -19.5, pitch=0.03)
def spray_on(r, i):
    """The lever bites, and the first second of pressure is the hardest."""
    x = np.zeros(ns(0.62))
    put(x, board(ns(0.1), 420, r, 0.04, 2400, 0.6) + modes(ns(0.1), [(1500, 0.6, 0.02), (2600, 0.4, 0.014)], 0.0002), 0.0, 0.55)
    n = ns(0.56)
    put(x, _jet(n, r, False) * curve([(0, 0), (0.015, 1.0), (0.14, 0.75), (0.56, 0)], n), 0.035, 1.5)
    put(x, thump(ns(0.12), 120, 0.06), 0.035, 0.5)
    return fade(x, 0.0003, 0.04)


@soft("street", 2, -25.0, pitch=0.03)
def spray_off(r, i):
    x = np.zeros(ns(0.55))
    put(x, board(ns(0.1), 360, r, 0.04, 2000, 0.5), 0.0, 0.3)
    n = ns(0.45)
    put(x, filt(white(n, r), ("hp", 2100, 0.7), ("lp", 8000, 0.6)) * curve([(0, 1.0), (0.05, 0.4), (0.45, 0)], n) ** 1.3, 0.0, 0.35)
    return fade(x, 0.0003, 0.05)


@soft("street", 2, -22.0, pitch=0.03)
def spray_empty(r, i):
    """Two coughs, a long thin breath, and the lever clicking on nothing."""
    x = np.zeros(ns(1.7))
    for t, d, g in ((0.0, 0.14, 1.0), (0.21, 0.10, 0.7), (0.38, 0.62, 0.42)):
        n = ns(d)
        put(x, filt(white(n, r), ("hp", 900, 0.6), ("pk", 2700, 1.0, 5.0), ("lp", 7500, 0.6)) * curve([(0, 0), (0.008, 1.0), (d * 0.4, 0.6), (d, 0)], n), t, g * 0.7)
    for t in (1.12, 1.34):
        put(x, board(ns(0.08), 430, r, 0.035, 2300, 0.6) + modes(ns(0.08), [(1650, 0.5, 0.018)], 0.0002), t, 0.55)
    return fade(x, 0.0005, 0.05)


# --------------------------------------------------------------------------
# A door that is run into
# --------------------------------------------------------------------------
def _slam(what: str) -> None:
    def make(r, i):
        """No fist. The whole weight at a run, shoulder first; the building hears it before the door does."""
        x = np.zeros(ns(2.2))
        m = ns(1.6)
        low = saturate(thump(m, r.uniform(52, 58), 0.42, 0.7, 0.03) * 0.8 + thump(m, r.uniform(84, 96), 0.26, 0.5), 2.2) * 0.75
        if what == "wood":
            y = mixed(low, _blow(r, 62, 1.7, 0.9), board(ns(0.4), r.uniform(104, 122), r, 0.20, 1300, 0.5))
        else:
            y = mixed(low * 0.75, metal(m, r.uniform(150, 172), r, 14, 0.8, 0.45), board(ns(0.3), 180, r, 0.10, 1100, 0.3) * 0.8)
        put(x, mixed(y, burst(m, r, 420, 0.45, 0.16, 0.001) * 1.9), 0.0, 1.0)
        put(x, crackle(ns(0.7), r, 420, 2500, 0.5, curve([(0, 1), (0.15, 0.4), (0.7, 0)], ns(0.7)), 0.8), 0.03, 0.6)
        for k in range(9):                                               # everything in the frame settles again
            put(x, _frame(r, 0.05) if what == "wood" else metal(ns(0.2), r.uniform(380, 700), r, 8, 0.09, 0.4), 0.10 + 0.075 * k * r.uniform(0.7, 1.3), 0.30 * 0.75 ** k)
        put(x, thump(ns(0.4), 70, 0.18, 0.4), r.uniform(0.42, 0.55), 0.35)                       # it staggers back
        return small_room(fade(x, 0.0, 0.3), r, 0.18, 0.8)
    soft("street", 3, -16.5 if what == "wood" else -17.2, pitch=0.04, name="slam" if what == "wood" else "slam_metal")(make)


for _what in ("wood", "metal"):
    _slam(_what)


# --------------------------------------------------------------------------
# Cloth, a pram
# --------------------------------------------------------------------------
@soft("street", 2, -28.0, pitch=0.04)
def cover(r, i):
    """A bed sheet shaken out once. It comes down slowly, and then it lies the way he lies."""
    x = np.zeros(ns(2.4))
    n = ns(0.34)
    put(x, swish(n, r, [(0, 190), (0.16, 620), (0.34, 240)], 0.8, 0.8) * 1.2, 0.0, 0.9)
    put(x, burst(ns(0.09), r, 720, 0.6, 0.04, 0.004), 0.25, 0.75)                               # the snap at the end of it
    n = ns(0.95)
    put(x, filt(tilted(n, r, 2.0), ("bp", 420, 0.5)) * np.sin(math.pi * np.linspace(0, 1, n) ** 0.7) ** 1.5, 0.34, 0.30)
    put(x, _cloth(r, 0.7, 1200), 1.05, 0.42)
    put(x, _cloth(r, 0.35, 1700), 1.75, 0.22)
    return fade(x, 0.004, 0.15)


@soft("street", 2, -27.0, pitch=0.03)
def bundle(r, i):
    """A blanket with somebody very small in it, lifted or laid down. Everything about it is careful."""
    x = np.zeros(ns(1.1))
    put(x, _cloth(r, 0.45, 1050), 0.0, 0.8)
    put(x, _cloth(r, 0.40, 1500), 0.36, 0.5)
    put(x, board(ns(0.1), 210, r, 0.05, 700, 0.1), 0.62, 0.25)
    return fade(x, 0.01, 0.08)


@soft("street", 1, -29.0, pitch=0.0)
def pram_rock(r, i):
    """What is heard when the crying has stopped: a spring that has been let go of, three times, each time less."""
    x = np.zeros(ns(3.6))
    for t, g, f in ((0.10, 1.0, 1180.0), (0.95, 0.55, 1120.0), (1.90, 0.26, 1150.0)):
        n = ns(0.30)
        u = np.linspace(0, 1, n)
        ph = TAU * np.cumsum(f * (1 + 0.09 * np.sin(math.pi * u))) / SR
        y = (np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.15 * np.sin(3 * ph)) * np.sin(math.pi * u) ** 1.4 * (1 + 0.35 * filt(white(n, r), ("lp", 130, 0.7)) * 6)
        put(x, y, t, 0.5 * g)
        put(x, board(ns(0.08), 330, r, 0.04, 1100, 0.2), t + 0.31, 0.30 * g)
    return place(filt(x, ("lp", 3400, 0.6)), r, 1.9, 0.30, 0.3, 0.06, 0.2, 0.7)


# --------------------------------------------------------------------------
# The loudspeakers, when something is wrong
# --------------------------------------------------------------------------
@soft("street", 2, -17.5, pitch=0.02)
def pa_squeal(r, i):
    """Somebody has picked the microphone up too fast."""
    n = ns(1.0)
    f = 1240.0 * (1.0, 1.31)[i % 2]
    x = np.zeros(n)
    put(x, mixed(thump(ns(0.12), 170, 0.05), burst(ns(0.1), r, 1100, 0.5, 0.03) * 0.8), 0.0, 0.7)
    env = curve([(0, 0), (0.12, 0.05), (0.55, 1.0), (0.66, 0.9), (0.72, 0.0), (1.0, 0)], n) ** 1.4
    x += (glide(np.full(n, f) * (1 + 0.004 * drift(n, r, 0.1, -1, 1))) + 0.3 * glide(np.full(n, f * 2.0), 0.5)) * env * 0.5
    x = filt(saturate(x, 2.0), ("hp", 420, 0.8), ("lp", 3800, 0.8))
    return place(x, r, 1.2, 0.22, 0.3, 0.08, 0.18, 0.5)


@soft("street", 2, -18.0, pitch=0.02)
def pa_drop(r, i):
    """The microphone hits the desk, is dragged a little way, and the line goes dead."""
    x = np.zeros(ns(1.5))
    for t, g in ((0.0, 1.0), (0.13, 0.5), (0.22, 0.25)):
        put(x, mixed(thump(ns(0.2), 190, 0.07, 0.5), board(ns(0.12), 420, r, 0.05, 1900, 0.6), burst(ns(0.1), r, 900, 0.5, 0.03)), t, g)
    n = ns(0.5)
    put(x, convolve(stick(n, np.linspace(60, 34, n), r, 0.4, 0.6), board(ns(0.05), 560, r, 0.025, 1500, 0.3), keep=n) * np.linspace(1, 0.4, n), 0.34, 0.22)
    put(x, burst(ns(0.02), r, 1900, 0.5, 0.008), 0.98, 1.0)
    k = ns(0.5)
    hum = sum(a * np.sin(TAU * f * tl(k)) for f, a in ((120, 0.4), (480, 0.5), (600, 0.4), (960, 0.2)))
    put(x, hum * np.linspace(1, 0, k) ** 3, 0.99, 0.10)
    x = filt(saturate(x, 2.2), ("hp", 420, 0.8), ("pk", 1100, 2.0, 4.0), ("lp", 3800, 0.8))
    return place(x, r, 1.2, 0.25, 0.3, 0.08, 0.18, 0.5)
