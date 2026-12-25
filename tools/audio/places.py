"""The bigger campus and the days after: what each new place sounds like when nothing happens,
the crowd when it stops being a crowd, the hand bell, and five very short pieces of music.

Loops are built on a circle like the ones in ambience.py. Beds that belong to a place are quiet
on purpose; the game puts them under everything else and only ever plays two or three at once.
"""
from __future__ import annotations

import math

import numpy as np

import outbreak
import people
import throats as h
import voices as vx
from ambience import _cicada, _partials, at_level, frames, moving_band, noise2, ping
from band import chime, pad, tom
from dsp import SR, TAU, convolve, curve, db, decay, drift, fade, filt, glide, grains, in_room, limit, loudness, modes, ns, pan, peak, put, rng, room_ir, tilted, tl, white
from objects import _frame, board, burst, metal, thump
from tunes import B, _wooden
from voices import murmur


# --------------------------------------------------------------------------
# Outside
# --------------------------------------------------------------------------
def traffic() -> np.ndarray:
    """The road beyond the wall, ordinary life: tyres in slow waves, two scooters, a bus that brakes."""
    r = rng("traffic")
    n = frames(32.0)
    x = np.zeros((2, n))
    for ch in range(2):
        wave = 0.45 + 0.55 * np.roll(drift(n, r, 3.4, 0, 1, loop=True), ns(0.5) * ch)
        x[ch] = moving_band(n, r, 330 + 260 * wave, 0.95) * wave ** 1.7 * 1.1 + filt(tilted(n, r, 6.0, 35.0), ("lp", 140, 0.7), loop=True) * 0.16 * (0.4 + 0.6 * wave)
    for at, f, way in ((4.0, 92.0, 1), (19.5, 104.0, -1)):              # scooters
        k = ns(6.5)
        u = np.linspace(-1, 1, k)
        near = 1 / (1 + (u * 4.2) ** 2)
        pitch = f * (1 + 0.035 * np.tanh(-u * 6)) * (1 + 0.012 * drift(k, r, 0.3, -1, 1))
        y = sum(glide(pitch * m, m) * g for m, g in ((1, 0.5), (2, 1.0), (3, 0.6), (4, 0.5), (6, 0.25), (8, 0.12)))
        y = filt(y, ("hp", 110, 0.7), ("lp", 900, 0.6)) * near
        for ch in range(2):
            put(x[ch], y * (0.5 + 0.35 * way * (1 if ch else -1) * np.tanh(u * 3)), at, 0.35, loop=True)
    k = ns(1.6)                                                          # air brakes, once
    put(x, pan(filt(white(k, r), ("bp", 1500, 0.8)) * curve([(0, 0), (0.05, 1), (0.4, 0.4), (1.6, 0)], k), 0.5), 13.0, 0.14, loop=True)
    x = in_room(x, room_ir(1.2, r, bright=0.2, pre=0.05, early=4, size=0.2), 0.25, loop=True)
    return at_level(filt(x, ("hp", 45, 0.7), ("lp", 2200, 0.6), loop=True), -32.0)


def palms() -> np.ndarray:
    """Royal palms: long dry leaves slapping each other high up, never all at once, and the trunks' own low sway."""
    r = rng("palms")
    n = frames(28.0)
    out = np.zeros((2, n))
    for k in range(7):                                                   # seven crowns along the avenue
        gust = np.clip(drift(n, r, 2.3, -0.30, 1.0, loop=True), 0, 1) ** 1.5
        clap = np.zeros(n)
        ir = filt(white(ns(0.05), r), ("bp", r.uniform(1700, 3300), 0.8)) * decay(ns(0.05), 0.035, 0.002)
        e = np.clip(grains(n, r, r.uniform(22, 38), 0.45, gust), -1.6, 1.6)
        clap = convolve(e, ir, loop=True) * 0.7
        hush = filt(tilted(n, r, 1.5), ("hp", 1500, 0.7), ("lp", 6200, 0.6), loop=True) * gust ** 1.4 * 0.16
        out += pan(clap + hush, -0.9 + 0.3 * k) * r.uniform(0.6, 1.0)
    low = filt(noise2(n, r, 5.0), ("hp", 60, 0.7), ("lp", 330, 0.6), loop=True) * (0.3 + 0.7 * drift(n, r, 3.0, 0, 1, loop=True)) * 0.10
    x = in_room(out * 0.5, room_ir(0.9, r, bright=0.4, pre=0.03, early=5, size=0.12), 0.16, loop=True) + low
    return at_level(x, -33.0, -14.0)


def terrace() -> np.ndarray:
    """Five storeys up. Wind with nothing in front of it, over an edge, through a railing, and a
    sheet of tin that was never screwed down."""
    r = rng("terrace")
    n = frames(28.0)
    gust = drift(n, r, 2.6, 0.0, 1.0, loop=True) * 0.7 + drift(n, r, 0.7, 0.0, 1.0, loop=True) * 0.3
    out = np.zeros((2, n))
    for ch in range(2):
        lean = np.roll(gust, ns(0.22) * ch)
        low = filt(tilted(n, r, 5.0, 30.0), ("lp", 300, 0.6), loop=True) * (0.35 + 0.65 * lean)
        mid = moving_band(n, r, 420 + 700 * lean ** 1.4, 0.45) * lean ** 1.4
        rail = moving_band(n, r, 1180 + 240 * np.roll(lean, ns(0.05)), 0.030) * lean ** 3.2 + moving_band(n, r, 1610 + 300 * lean, 0.025) * lean ** 4.0 * 0.6
        out[ch] = low * 0.34 + mid * 1.1 + rail * 0.55
    tin = metal(ns(0.4), 190, r, 12, 0.22, 0.4)
    for _ in range(16):
        at = float(r.uniform(0, n / SR))
        g = float(gust[ns(at) % n]) ** 2.5
        for j in range(int(r.integers(1, 4))):
            put(out, pan(tin, 0.55), at + 0.09 * j * r.uniform(0.7, 1.3), 0.30 * g * r.uniform(0.4, 1.0), loop=True)
    return at_level(filt(out, ("hp", 65, 0.7), loop=True), -29.0)


def pond() -> np.ndarray:
    """Small water against stone, something that jumps in, reeds."""
    r = rng("pond")
    n = frames(28.0)
    x = np.zeros((2, n))
    for k in range(230):                                                 # laps: bubbles in little groups
        t, p = r.uniform(0, 28.0), r.uniform(-0.8, 0.8)
        f = math.exp(r.uniform(math.log(280), math.log(1100)))
        for j in range(int(r.integers(1, 5))):
            put(x, pan(ping(f * r.uniform(0.85, 1.25), r.uniform(0.03, 0.08), r, 0.35), p), t + j * r.uniform(0.03, 0.09), r.uniform(0.02, 0.10), loop=True)
    lap = filt(noise2(n, r, 2.5), ("bp", 620, 0.6), loop=True) * np.clip(drift(n, r, 1.1, -0.4, 1.0, loop=True), 0, 1) ** 1.6 * 0.045
    reeds = filt(noise2(n, r, 1.0), ("hp", 2400, 0.7), ("lp", 7500, 0.6), loop=True) * np.clip(drift(n, r, 2.4, -0.5, 1.0, loop=True), 0, 1) ** 1.5 * 0.022
    for at, p, g in ((8.3, 0.4, 1.0), (21.9, -0.5, 0.6)):                # a frog leaves the bank
        k = ns(0.35)
        y = burst(k, r, 900, 0.5, 0.12, 0.004) + burst(k, r, 2600, 0.5, 0.07, 0.002) * 0.5
        put(x, pan(y, p), at, 0.22 * g, loop=True)
        for j in range(6):
            put(x, pan(ping(r.uniform(350, 800), 0.08, r, 0.5), p), at + 0.05 + 0.045 * j, 0.10 * g, loop=True)
    x = in_room(x, room_ir(0.8, r, bright=0.4, pre=0.02, early=5, size=0.08), 0.12, loop=True)
    return at_level(x + lap + reeds, -34.0)


def afternoon() -> np.ndarray:
    """The second day, two o'clock. No voices anywhere. One insect far off, a rope that taps on a
    flagpole, and air. It should take a moment to notice what is missing."""
    r = rng("afternoon")
    n = frames(36.0)
    x = filt(noise2(n, r, 4.5), ("hp", 80, 0.7), ("lp", 620, 0.6), loop=True) * (0.45 + 0.55 * drift(n, r, 3.6, 0, 1, loop=True)) * 0.055
    x += pan(filt(_cicada(n, r, 4300.0, 58.0, 0.0), ("lp", 5200, 0.6), loop=True), -0.7) * 0.10
    x += pan(filt(_cicada(n, r, 5200.0, 71.0, 1.6), ("lp", 5600, 0.6), loop=True), 0.8) * 0.05
    rope = modes(ns(0.9), [(612, 0.7, 0.75), (1690, 0.6, 0.5), (3290, 0.35, 0.3), (5400, 0.15, 0.15)], 0.0004)
    t = 1.0
    while t < 35.0:
        for j in range(int(r.integers(1, 5))):
            put(x, pan(rope, 0.45), t, r.uniform(0.010, 0.030), loop=True)
            t += r.uniform(0.35, 0.8)
        t += r.uniform(2.0, 6.5)
    paper = filt(white(ns(0.5), r), ("bp", 2600, 0.7)) * np.sin(math.pi * np.linspace(0, 1, ns(0.5))) ** 2       # a sheet of paper over the ground
    for at, p in ((11.0, -0.4), (11.6, -0.2), (27.0, 0.5)):
        put(x, pan(paper, p), at, 0.020, loop=True)
    x = in_room(x, room_ir(1.4, r, bright=0.35, pre=0.04, early=5, size=0.16), 0.22, loop=True)
    return at_level(x, -36.0)


def _cricket(n: int, r, f: float, rate: float) -> np.ndarray:
    """Three-pulse chirps at a steady rate, with rests."""
    secs = n / SR
    t = np.arange(n) / n
    cyc = (t * round(rate * secs)) % 1.0
    pulse = np.where(cyc < 0.42, np.sin(math.pi * ((cyc / 0.42 * 3) % 1.0)) ** 2, 0.0)
    rest = np.clip(drift(n, r, 2.8, -0.6, 1.6, loop=True), 0, 1)
    return np.sin(TAU * round(f * secs) * t) * pulse * rest


def _frog(r, f: float) -> np.ndarray:
    """One croak out of the drain by the pond."""
    d = r.uniform(0.18, 0.26)
    n = ns(d)
    rate = r.uniform(42, 50)
    buzz = np.clip(np.sin(TAU * rate * tl(n)), 0, 1) ** 2
    x = (glide(np.linspace(f, f * 1.12, n)) + 0.5 * glide(np.linspace(f * 2.1, f * 2.3, n), 0.5)) * buzz
    return fade(x * np.sin(math.pi * np.linspace(0, 1, n) ** 0.6) ** 0.8, 0.004, 0.02)


def evening() -> np.ndarray:
    """Forty minutes before dark: crickets take over from the birds, frogs by the water, low air."""
    r = rng("evening")
    n = frames(32.0)
    x = filt(noise2(n, r, 5.0), ("hp", 70, 0.7), ("lp", 480, 0.6), loop=True) * (0.5 + 0.5 * drift(n, r, 4.0, 0, 1, loop=True)) * 0.05
    for f, rate, p, g in ((4150, 2.3, -0.8, 0.030), (4480, 2.6, 0.5, 0.036), (3870, 1.9, 0.9, 0.018), (4720, 3.1, -0.3, 0.014)):
        x += pan(_cricket(n, r, f, rate), p) * g
    for f, p, gap in ((410.0, 0.6, 5.5), (530.0, 0.75, 7.5)):
        t = r.uniform(0, 4)
        while t < 31.0:
            for j in range(int(r.integers(2, 6))):
                put(x, pan(_frog(r, f * r.uniform(0.97, 1.03)), p), t, 0.055 * r.uniform(0.6, 1.0), loop=True)
                t += r.uniform(0.30, 0.42)
            t += gap * r.uniform(0.6, 1.4)
    x = in_room(filt(x, ("lp", 6800, 0.6), loop=True), room_ir(1.3, r, bright=0.35, pre=0.04, early=5, size=0.14), 0.30, loop=True)
    return at_level(x, -34.0)


# --------------------------------------------------------------------------
# Inside
# --------------------------------------------------------------------------
def hall() -> np.ndarray:
    """A sports hall with nobody in it. The size of the air is the sound; the roof ticks as it cools."""
    r = rng("hall")
    n = frames(24.0)
    x = filt(noise2(n, r, 5.5), ("hp", 38, 0.7), ("lp", 260, 0.6), ("pk", 61, 3.0, 7.0), ("pk", 97, 3.5, 5.0), ("pk", 148, 4.0, 3.0), loop=True)
    x = x * (0.75 + 0.25 * drift(n, r, 3.0, 0, 1, loop=True)) * 0.30
    x += filt(noise2(n, r, 2.5), ("hp", 700, 0.7), ("lp", 3000, 0.6), loop=True) * 0.012
    e = np.zeros((2, n))
    for _ in range(9):                                                   # steel sheets
        put(e, pan(metal(ns(0.3), r.uniform(330, 900), r, 8, 0.12, 0.5), r.uniform(-0.9, 0.9)), r.uniform(0, 24.0), r.uniform(0.05, 0.20), loop=True)
    put(e, pan(metal(ns(0.9), 84, r, 10, 0.7, 0.8), -0.3), 9.7, 0.25, loop=True)                       # a basket ring swings back
    x += in_room(e, room_ir(3.4, r, bright=0.35, pre=0.045, early=8, size=0.16), 0.55, loop=True) * 0.5
    return at_level(x, -39.0)


def showers() -> np.ndarray:
    """Wet tiles: a cistern that never quite closes, water going down somewhere, single drops."""
    r = rng("showers")
    n = frames(24.0)
    pipe = filt(noise2(n, r, 1.5), ("bp", 3300, 1.1), loop=True) * 0.030 + filt(noise2(n, r, 3.0), ("bp", 410, 2.2), loop=True) * 0.05 * (0.5 + 0.5 * drift(n, r, 1.8, 0, 1, loop=True))
    d = np.zeros((2, n))
    for f, p, gap in ((980.0, -0.6, 2.6), (1420.0, 0.3, 3.9), (740.0, 0.8, 6.1)):
        t = r.uniform(0, gap)
        while t < 23.6:
            y = ping(f * r.uniform(0.94, 1.07), 0.06, r, 0.4)
            y[:60] += white(min(60, len(y)), r) * 0.2
            put(d, pan(y, p), t, r.uniform(0.35, 1.0) * 0.30, loop=True)
            t += gap * r.uniform(0.7, 1.35)
    for t0 in (7.0, 18.2):                                               # the drain swallows
        for j in range(14):
            put(d, pan(ping(r.uniform(180, 420), 0.07, r, 0.5), -0.2), t0 + 0.07 * j * r.uniform(0.7, 1.3), 0.08 * math.sin(math.pi * (j + 1) / 15), loop=True)
    x = in_room(d, room_ir(2.4, r, bright=0.6, pre=0.006, early=9, size=0.045), 0.42, loop=True) + pipe
    return at_level(filt(x, ("hp", 90, 0.7), loop=True), -37.0)


def library() -> np.ndarray:
    """Dead quiet. Books take everything, and what is left is one wall clock."""
    r = rng("library")
    n = frames(24.0)
    x = filt(noise2(n, r, 6.0), ("hp", 55, 0.7), ("lp", 210, 0.6), loop=True) * 0.030
    d = np.zeros((2, n))
    for k in range(24):                                                  # one second is 24/24 of the loop
        f = 1.0 if k % 2 == 0 else 0.93
        y = modes(ns(0.10), [(1950 * f, 0.6, 0.016), (3150 * f, 0.4, 0.010), (820 * f, 0.6, 0.028), (240, 0.5, 0.05)], 0.0004)
        put(d, pan(y, -0.35), 0.05 + k * n / SR / 24.0, 0.16 * r.uniform(0.93, 1.0) * (1.0 if k % 2 == 0 else 0.8), loop=True)
        put(d, pan(modes(ns(0.03), [(2700 * f, 0.5, 0.008), (1300, 0.3, 0.012)], 0.0003), -0.35), 0.05 + k * n / SR / 24.0 + 0.032, 0.045, loop=True)
    for at, p, g in ((6.4, 0.7, 0.10), (17.3, 0.2, 0.06)):               # a shelf gives a little
        put(d, pan(board(ns(0.12), 185, r, 0.06, 700, 0.1), p), at, g, loop=True)
    x += in_room(filt(d, ("lp", 4200, 0.6), loop=True), room_ir(0.5, r, bright=0.12, pre=0.008, early=5, size=0.04), 0.12, loop=True)
    return at_level(x, -43.0, -9.0)


def canteen() -> np.ndarray:
    """Three old display fridges, each sure that its own note is the right one. Only while there is power."""
    r = rng("canteen")
    n = frames(20.0)
    t = np.arange(n) / n
    secs = n / SR
    x = np.zeros((2, n))
    for f, p, g, wob in ((119.9, -0.6, 1.0, 3), (120.4, 0.2, 0.8, 5), (59.7, 0.7, 0.7, 2)):
        y = np.zeros(n)
        for k, a in ((1, 1.0), (2, 0.55), (3, 0.34), (4, 0.20), (5, 0.16), (7, 0.08), (9, 0.04)):
            y += a * np.sin(TAU * round(f * k * secs) * t + r.uniform(0, TAU))
        x += pan(y * (1 + 0.12 * np.sin(TAU * wob * t + r.uniform(0, TAU))), p) * 0.10 * g
    x += filt(noise2(n, r, 3.0), ("hp", 160, 0.7), ("lp", 1500, 0.6), loop=True) * 0.05
    glass = metal(ns(0.10), 2300, r, 7, 0.05, 0.3)                       # bottles against each other, on and off
    e = np.zeros(n)
    on = np.clip(drift(n, r, 2.0, -0.9, 1.0, loop=True), 0, 1)
    for k in range(int(11 * secs)):
        at = k / 11.0
        put(e, glass, at, 0.05 * float(on[ns(at) % n]) * r.uniform(0.6, 1.0), loop=True)
    x += pan(e, 0.4)
    x = in_room(x, room_ir(0.9, r, bright=0.4, pre=0.01, early=8, size=0.05), 0.16, loop=True)
    return at_level(x, -36.0)


def lab() -> np.ndarray:
    """His corner of the laboratory, still alive: a fan, two power supplies, the lamp's ballast, and
    a relay that keeps asking the same question. Mono, because it stands in one spot."""
    r = rng("lab")
    n = frames(18.0)
    t = np.arange(n) / n
    secs = n / SR
    x = np.zeros(n)
    for f, a in ((60, 0.35), (120, 1.0), (180, 0.22), (240, 0.45), (360, 0.30), (480, 0.16), (600, 0.12), (720, 0.07), (1080, 0.03)):
        x += a * np.sin(TAU * round(f * secs) * t + r.uniform(0, TAU))
    x *= 0.10
    blade = round(173 * secs)
    x += (np.sin(TAU * blade * t) * 0.05 + np.sin(TAU * 2 * blade * t + 1) * 0.03) * (1 + 0.2 * np.sin(TAU * 5 * t))
    x += filt(tilted(n, r, 3.0), ("hp", 180, 0.7), ("lp", 2400, 0.6), ("pk", 760, 0.8, 4.0), loop=True) * 0.055
    at = 0.8
    while at < 17.4:
        y = outbreak.relay(r, int(r.integers(0, 4)))
        put(x, y, at, r.uniform(0.10, 0.20), loop=True)
        at += r.uniform(1.1, 3.6)
    return at_level(filt(x, ("hp", 45, 0.7), loop=True), -30.0)


# --------------------------------------------------------------------------
# People, many
# --------------------------------------------------------------------------
def uneasy() -> np.ndarray:
    """The same crowd when the talk changes: shorter, higher, everybody asking, two or three who
    call a name, and holes in it where all of them listen at the same time."""
    r = rng("uneasy")
    secs = 22.0
    n = frames(secs)
    x = np.zeros((2, n))
    base = murmur(n / SR, "uneasy", 14, 0.25, 1900)[:, :n] * 0.8
    listen = np.clip(0.25 + 1.3 * drift(n, r, 1.9, 0, 1, loop=True), 0.15, 1.0)
    x += base * listen
    pool = [outbreak.ask("f" if i % 2 else "m", r) for i in range(14)]
    dry, far = np.zeros((2, n)), np.zeros((2, n))
    for _ in range(64):
        y = pool[int(r.integers(0, len(pool)))]
        k = 1.0 / r.uniform(0.92, 1.10)
        y = np.interp(np.arange(int(len(y) * k)) / k, np.arange(len(y)), y)
        at = r.uniform(0, secs)
        close = r.uniform() < 0.25
        put(dry if close else far, pan(y, r.uniform(-0.9, 0.9)), at, r.uniform(0.35, 0.8) * (0.4 + 0.6 * float(listen[ns(at) % n])), loop=True)
    for at, sex in ((5.2, "f"), (13.8, "m"), (18.6, "f")):
        put(far, pan(h.shout(sex, r), r.uniform(-0.8, 0.8)), at, 0.50, loop=True)
    for at in (2.7, 9.9, 15.1):
        put(dry, pan(h.gasp("f" if at < 12 else "m", r), r.uniform(-0.7, 0.7)), at, 0.30, loop=True)
    x += in_room(filt(far, ("lp", 2300, 0.6), loop=True), room_ir(1.2, r, bright=0.25, pre=0.03, early=6, size=0.10), 0.35, loop=True) * 0.8
    x += filt(dry, ("lp", 4200, 0.6), loop=True) * 0.6
    return at_level(filt(x, ("hp", 150, 0.7), loop=True), -26.0, -5.0)


def panic() -> np.ndarray:
    """Everybody at once. Sixty pairs of shoes that do not keep time, things knocked over, shouting,
    and here and there a scream that has nothing to do with the others."""
    r = rng("panic")
    secs = 24.0
    n = frames(secs)
    near, far = np.zeros((2, n)), np.zeros((2, n))
    feet = [filt(people._foot(r, "conc" if i % 3 else "tile", False), ("hp", 105, 0.7)) for i in range(26)]
    for k in range(64):                                                  # they come in three surges
        close = r.uniform() < 0.35
        t = r.uniform(0, secs) if k % 4 == 0 else (2.0, 9.5, 17.5)[k % 3] + r.gamma(2.0, 0.9)
        life = r.uniform(3.0, 6.5)
        beat = 1.0 / r.uniform(2.9, 3.9)
        a, b = r.uniform(-1, 1), r.uniform(-1, 1)
        g = r.uniform(0.5, 1.0)
        k = 0.0
        while k < life:
            u = k / life
            put(near if close else far, pan(feet[int(r.integers(0, len(feet)))], a + (b - a) * u), t + k, g * math.sin(math.pi * u) ** 0.8 * r.uniform(0.6, 1.0), loop=True)
            k += beat * r.uniform(0.88, 1.14)
    shouts = [h.shout("f" if i % 2 else "m", r) for i in range(12)]
    for k in range(46):
        put(far if r.uniform() < 0.8 else near, pan(shouts[int(r.integers(0, len(shouts)))], r.uniform(-0.9, 0.9)), (k + r.uniform(-1.2, 1.2)) * secs / 46, r.uniform(0.35, 1.0) * 1.2, loop=True)
    for at, sex, how in ((3.1, "f", "short"), (8.4, "f", "long"), (12.9, "m", "short"), (17.2, "f", "short"), (20.6, "m", "long")):
        put(far, pan(h.scream(sex, how, r), r.uniform(-0.9, 0.9)), at, r.uniform(0.35, 0.60), loop=True)
    for _ in range(7):                                                   # a table, a sign, a rack of leaflets
        at, p = r.uniform(0, secs), r.uniform(-0.8, 0.8)
        put(near, pan(board(ns(0.2), r.uniform(150, 280), r, 0.09, 1500, 0.4), p), at, 0.8, loop=True)
        put(near, pan(metal(ns(0.5), r.uniform(240, 500), r, 11, 0.3, 0.5), p), at + r.uniform(0.02, 0.10), 0.35, loop=True)
    x = in_room(filt(far, ("lp", 2100, 0.6), loop=True), room_ir(1.5, r, bright=0.3, pre=0.04, early=7, size=0.14), 0.40, loop=True)
    x += filt(near, ("lp", 6000, 0.6), loop=True) * 0.55
    return at_level(filt(x, ("hp", 70, 0.7), loop=True), -21.0, -3.0)


def door_crowd() -> np.ndarray:
    """Too many people at one door: shoulders, a frame that takes all of it, voices with no air in them."""
    r = rng("door crowd")
    secs = 14.0
    n = frames(secs)
    e = np.zeros(n)
    t = 0.0
    while t < secs - 0.05:
        g = r.uniform(0.35, 1.0)
        y = np.zeros(ns(0.4))
        put(y, thump(ns(0.2), r.uniform(80, 110), 0.11, 0.4), 0.0, 0.9)
        put(y, board(ns(0.2), r.uniform(140, 200), r, 0.08, 900, 0.15), 0.0, 0.7)
        put(y, _frame(r, 0.07), r.uniform(0, 0.02), 0.22)
        put(e, y, t, g, loop=True)
        t += r.choice([r.uniform(0.06, 0.16), r.uniform(0.18, 0.40)])
    cl = filt(tilted(n, r, 1.0), ("bp", 1500, 0.5), loop=True) * np.clip(drift(n, r, 0.25, -0.2, 1.0, loop=True), 0, 1) * 0.10
    vox = np.zeros((2, n))
    pool = [h.shout("f" if i % 2 else "m", r) for i in range(8)] + [h.panting("f" if i % 2 else "m", r) * 0.8 for i in range(4)] + [h.gasp("f" if i % 2 else "m", r) * 0.9 for i in range(4)]
    for _ in range(44):
        put(vox, pan(pool[int(r.integers(0, len(pool)))], r.uniform(-0.5, 0.5)), r.uniform(0, secs), r.uniform(0.3, 0.8), loop=True)
    x = pan(e * 0.55 + cl, 0.0) + filt(vox, ("lp", 2700, 0.6), loop=True) * 0.55
    x = in_room(x, room_ir(0.7, r, bright=0.35, pre=0.01, early=8, size=0.05), 0.18, loop=True)
    return at_level(filt(x, ("hp", 60, 0.7), loop=True).mean(axis=0), -21.0, -3.0)


def horde() -> np.ndarray:
    """A dozen of them on the way, none of them in a hurry and none in step: feet that are dragged
    along behind, long breath with a throat in it, now and then one that asks the air something.
    Mono and without a place: the game puts it where they walk and lets it come nearer."""
    r = rng("horde")
    secs = 18.0
    n = frames(secs)
    feet, throat = np.zeros(n), np.zeros(n)
    steps = [people.shuffle(r, i) for i in range(16)]
    for _ in range(9):
        beat = secs / round(secs / r.uniform(0.70, 1.15))                # once round the circle, each at a pace of their own
        t, g, lame = r.uniform(0, secs), r.uniform(0.25, 1.0), r.uniform(0.0, 0.20)
        for k in range(round(secs / beat)):
            put(feet, steps[int(r.integers(0, len(steps)))], t + k * beat + (lame if k % 2 else 0.0) + r.normal(0, 0.03), g * r.uniform(0.45, 1.0), loop=True)
    leak = [vx.sick_idle(r) for _ in range(6)]
    groan = [filt(vx.sick_growl(r), ("lp", 1500, 0.6)) for _ in range(5)] + [vx.sick_alert(r) for _ in range(4)] + [vx.sick_tired(r) for _ in range(2)]
    for i in range(22):
        put(throat, leak[int(r.integers(0, len(leak)))], (i + r.uniform(-0.6, 0.6)) * secs / 22, r.uniform(0.3, 0.7), loop=True)
    for i in range(17):                                                  # one of them, then another, never an answer
        y = groan[int(r.integers(0, len(groan)))]
        k = r.uniform(0.86, 1.22)                                        # longer and lower, or the other way round
        y = np.interp(np.arange(int(len(y) * k)) / k, np.arange(len(y)), y)
        put(throat, y / np.sqrt(np.mean(y ** 2)) * 0.10, (i + r.uniform(-0.45, 0.45)) * secs / 17, r.uniform(0.35, 1.0), loop=True)
    swell = 0.62 + 0.38 * drift(n, r, 3.0, 0, 1, loop=True)
    x = feet / np.sqrt(np.mean(feet ** 2)) * 0.62 + throat / np.sqrt(np.mean(throat ** 2)) * 1.0 * swell
    ground = filt(tilted(n, r, 3.0, 40.0), ("lp", 150, 0.7), loop=True)  # so many soles are also one low noise
    x += ground / np.sqrt(np.mean(ground ** 2)) * 0.18 * swell
    x = in_room(np.stack([x, x]), room_ir(1.3, r, bright=0.25, pre=0.03, early=6, size=0.12), 0.30, loop=True).mean(axis=0)
    return at_level(filt(x, ("hp", 65, 0.7), ("lp", 5200, 0.6), loop=True), -23.0, -4.0)


def fire_bell() -> np.ndarray:
    """An iron gong on a wall and somebody beating it with the hammer that hangs beside it. Not a
    motor: the arm tires, changes, misses, starts again. Mono; it hangs in one spot."""
    r = rng("fire bell")
    secs = 15.0
    n = frames(secs)
    base = [(612, 0.55, 2.8), (616.5, 0.35, 2.6), (1251, 1.0, 2.1), (1262, 0.6, 1.9), (2168, 0.75, 1.3), (3290, 0.55, 0.85), (4580, 0.40, 0.55), (6020, 0.24, 0.34), (7700, 0.12, 0.20)]
    kinds = []
    for k in range(4):                                                   # where on the rim it lands
        tab = [(f, a * r.uniform(0.45, 1.25), t) for f, a, t in base]
        y = modes(ns(3.4), tab, 0.0004)
        y[:ns(0.02)] += burst(ns(0.02), r, 2500, 0.6, 0.008) * 0.9
        y[:ns(0.06)] += board(ns(0.06), 340, r, 0.03, 1800, 0.4) * 0.35
        kinds.append((y, np.zeros(n)))
    t, left, tired = 0.0, 9, 0.0
    while t < secs - 0.20:
        y, e = kinds[int(r.integers(0, 4))]
        e[ns(t) % n] += r.uniform(0.62, 1.0) * (1 - 0.25 * tired)
        if r.uniform() < 0.10:                                           # the hammer bounces
            e[ns(t + 0.055) % n] += 0.28
        t += (0.265 + 0.07 * tired) * r.uniform(0.86, 1.18)
        tired = min(1.0, tired + 0.10)
        left -= 1
        if left <= 0:
            left, tired = int(r.integers(7, 14)), 0.0
            t += r.uniform(0.30, 0.62)
    x = sum(convolve(e, y, loop=True) for y, e in kinds)
    x = in_room(filt(x, ("hp", 260, 0.7), ("lp", 7500, 0.6), loop=True), room_ir(1.5, r, bright=0.35, pre=0.03, early=8, size=0.12), 0.16, loop=True).mean(axis=0)
    return at_level(x, -20.0, -4.0)


# --------------------------------------------------------------------------
# Music, a few seconds of it
# --------------------------------------------------------------------------
def _bed(chord, secs: float, name: str, soft: float = 600.0, up: float = 1.2) -> np.ndarray:
    """The pad of the title piece, one chord, in and out once."""
    x = pad([(0.0, secs - up - 0.4, chord)], secs, name, loop=False, soft=soft, swell=up)
    return filt(x, ("hp", 60, 0.7), ("lp", 1600, 0.6))


def _set(x: np.ndarray, lufs: float, tail: float) -> np.ndarray:
    return fade(limit(x * db(lufs - loudness(x)), -3.0), 0.004, tail)


def cue_cut() -> np.ndarray:
    """Somewhere else, meanwhile: a breath of the pad drawn in, one low string, one note too high for it."""
    r = rng("cue cut")
    secs = 4.6
    x = _bed((43, 50, 57), secs, "cue cut", 500.0, 1.1) * 0.9
    x += _wooden([(0.55, 1, 42, 5.0, 0.62), (1.15, 5, 65, 4.0, 0.26), (1.95, 6, 71, 3.4, 0.22)], secs, "cue cut", False, 0.22)
    return _set(in_room(x, room_ir(2.4, r, bright=0.25, pre=0.03, early=5, size=0.08), 0.18), -27.0, 1.4)


def cue_dusk() -> np.ndarray:
    """The light goes: the four notes from the last to the first, each left alone for a while."""
    r = rng("cue dusk")
    secs = 9.5
    x = _bed((43, 50, 59, 62), secs, "cue dusk", 600.0, 1.8) * 0.55
    x += _wooden([(0.0, 1, 43, 8.0, 0.40), (0.35, 6, 74, 2.6, 0.44), (2.2, 6, 76, 1.8, 0.36), (3.7, 5, 71, 2.8, 0.38), (4.0, 2, 47, 6.0, 0.26), (6.0, 4, 66, 5.0, 0.34), (6.6, 3, 54, 5.0, 0.20)], secs, "cue dusk", False, 0.16)
    return _set(in_room(x, room_ir(2.2, r, bright=0.3, pre=0.03, early=5, size=0.08), 0.14), -26.0, 2.4)


def cue_nightfall() -> np.ndarray:
    """A night that comes without a bang: a low fifth, a hand on the soundboard twice, half of the motif."""
    r = rng("cue nightfall")
    secs = 8.5
    x = _bed((38, 45, 52), secs, "cue nightfall", 420.0, 1.6) * 1.0
    for at, g in ((0.15, 0.9), (0.62, 0.55), (4.2, 0.6)):
        put(x, pan(filt(tom(66, g, r), ("lp", 420, 0.7)), 0.0), at, 0.55)
    x += _wooden([(1.4, 5, 66, 3.0, 0.40), (2.4, 6, 71, 4.0, 0.40), (5.6, 2, 45, 5.0, 0.36), (5.6, 5, 65, 5.0, 0.24)], secs, "cue nightfall", False, 0.18)
    return _set(in_room(x, room_ir(2.8, r, bright=0.22, pre=0.03, early=5, size=0.09), 0.18), -25.0, 2.0)


def cue_wave() -> np.ndarray:
    """They are on their way. Feet that are not quite a rhythm, two notes that rub."""
    r = rng("cue wave")
    secs = 6.0
    x = _bed((40, 41, 47), secs, "cue wave", 520.0, 0.9) * 0.9
    for at, g in ((0.0, 0.8), (0.41, 0.5), (1.12, 0.9), (1.50, 0.55), (2.30, 1.0), (2.66, 0.6), (3.55, 0.7)):
        put(x, pan(filt(tom(58 * r.uniform(0.98, 1.02), g, r), ("lp", 520, 0.7)), r.uniform(-0.2, 0.2)), at, 0.60)
    x += _wooden([(1.5, 5, 71, 1.0, 0.36), (2.0, 6, 72, 1.0, 0.30), (3.1, 5, 71, 1.2, 0.34), (3.6, 6, 70, 3.2, 0.32)], secs, "cue wave", False, 0.18)
    return _set(in_room(x, room_ir(1.9, r, bright=0.25, pre=0.02, early=5, size=0.08), 0.16), -25.0, 1.4)


def cue_day() -> np.ndarray:
    """Another morning. The motif as she would play it with stiff fingers, and it does get to its last note."""
    r = rng("cue day")
    secs = 10.0
    x = _bed((50, 57, 62, 66), secs, "cue day", 700.0, 2.0) * 0.40
    x += _wooden([(0.0, 3, 50, 5.0, 0.42), (0.15, 4, 57, 4.5, 0.28), (0.8, 5, 66, 1.6, 0.42), (1.75, 6, 71, 1.1, 0.42), (2.7, 6, 76, 3.2, 0.50), (4.6, 2, 45, 4.5, 0.32), (5.9, 6, 74, 6.0, 0.46), (6.0, 3, 50, 6.0, 0.36), (6.1, 4, 57, 6.0, 0.24)], secs, "cue day", False, 0.13)
    return _set(in_room(x, room_ir(1.8, r, bright=0.4, pre=0.02, early=6, size=0.06), 0.10), -25.0, 2.4)


PIECES = {
    # name: (maker, Ogg quality, loops)
    "panic": (panic, 4.0, True), "uneasy": (uneasy, 4.0, True), "door_crowd": (door_crowd, 4.0, True), "horde": (horde, 4.0, True), "fire_bell": (fire_bell, 4.0, True),
    "traffic": (traffic, 3.0, True), "palms": (palms, 3.0, True), "terrace": (terrace, 3.0, True), "pond": (pond, 3.0, True),
    "afternoon": (afternoon, 3.0, True), "evening": (evening, 3.0, True), "hall": (hall, 3.0, True), "showers": (showers, 3.0, True),
    "library": (library, 3.0, True), "canteen": (canteen, 3.0, True), "lab": (lab, 3.0, True),
    "cue_cut": (cue_cut, 4.0, False), "cue_dusk": (cue_dusk, 4.0, False), "cue_nightfall": (cue_nightfall, 4.0, False),
    "cue_wave": (cue_wave, 4.0, False), "cue_day": (cue_day, 4.0, False),
}
