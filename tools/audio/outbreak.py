"""The afternoon it begins: something at the gate, people who scream, knuckles on doors, a lock.

Two banks. "cry" holds what comes out of throats (built in throats.py), "scene" holds things.
Both are new, so the older banks keep every byte they had. Sounds that are only ever heard far
away (the noise at the gate, the drip in the showers) carry their distance and their room with
them; the game must not dull them a second time.
"""
from __future__ import annotations

import math

import numpy as np

import people
import throats as h
import voices as v
from band import chime
from dsp import SR, TAU, convolve, curve, decay, drift, fade, filt, glide, hz, modes, ns, pan, put, room_ir, saturate, tilted, tl, white
from objects import _frame, _groan, _slide, board, burst, crackle, metal, mixed, ringing, small_room, sound, stick, swish, thump
from people import _cloth


def place(x: np.ndarray, r, t60: float, wet: float, bright: float = 0.35, pre: float = 0.012, size: float = 0.05, tail: float = 1.0) -> np.ndarray:
    """A mono sound with the room it happens in."""
    ir = room_ir(t60, r, bright, pre, 9, size)[0]
    out = np.zeros(len(x) + ns(t60 * tail))
    out[:len(x)] = x
    return fade(out + wet * convolve(x, ir, keep=len(out)), 0.0, min(0.25, t60 * 0.3))


# --------------------------------------------------------------------------
# At the gate
# --------------------------------------------------------------------------
def _bar(r, f: float, t: float = 0.5) -> np.ndarray:
    """One upright of an iron gate: a tube that is welded at both ends."""
    f *= r.uniform(0.97, 1.03)
    return modes(ns(t * 1.2), [(f, 1.0, t), (f * 2.76, 0.62, t * 0.62), (f * 5.40, 0.34, t * 0.34), (f * 8.93, 0.15, t * 0.18), (f * 1.03, 0.4, t * 0.9), (f * 0.41, 0.5, t * 0.7)], 0.0006)


def _odd(r, d: float, hits: int, near: float) -> np.ndarray:
    """Breath through a wet throat, pressed against iron bars that answer. near = 0 far .. 1 close.
    Nothing in it repeats and nothing holds a pitch, so it is not a machine; there is a mouth in it,
    but it opens at the wrong moments, so it is not somebody calling either."""
    n = ns(d)
    # the breath: slow, inward first, then out over a voice that never quite starts
    turn = d * r.uniform(0.40, 0.50)
    env = curve([(0, 0), (turn * 0.55, 0.6), (turn * 0.92, 0.85), (turn, 0.18), (turn + 0.12, 0.7), (turn + (d - turn) * 0.45, 1.0), (d * 0.92, 0.45), (d, 0)], n)
    env = env ** 1.2 * h.shiver(n, r, r.uniform(9, 13), 0.35, 0.6) * (0.55 + 0.45 * drift(n, r, 0.11, 0, 1))
    pts = [(0, "u"), (turn * 0.6, "o"), (turn, "e"), (turn + 0.2, "a"), (turn + (d - turn) * 0.5, "o"), (d * 0.85, "@"), (d, "m")]
    tr = h.mouth(pts, n, 0.84, r, 0.09)
    x = h.air(n, env, tr, r, 1.7, 5200.0, 140.0) * 0.8
    f = curve([(0, 46), (turn, 62), (turn + 0.25, 118), (turn + (d - turn) * 0.4, 88), (d, 34)], n) * (1 + 0.16 * drift(n, r, 0.12, -1, 1))
    out = curve([(0, 0.10), (turn, 0.15), (turn + 0.15, 1.0), (d * 0.8, 0.7), (d, 0.2)], n)
    x += h.voice(f, env ** 1.3 * out, tr, r, 1.25, 0.7, rough=0.45, rate=31, jitter=0.09, shimmer=0.35, sub=0.5, chaos=0.45, wander=0.06, wide=1.3) * 0.75
    thin = h.voice(f * 5.3, env ** 2 * out * drift(n, r, 0.18, 0, 1) ** 2, tr, r, 1.9, 0.9, jitter=0.03, shimmer=0.3, chaos=0.35, wander=0.05) * 0.22
    x += thin                                             # a second, thin voice above it, now and then
    for _ in range(int(9 * d)):                           # spit
        put(x, h.spit(r), r.uniform(0.05, d - 0.05), r.uniform(0.10, 0.45))
    # what it leans on
    iron = np.zeros(n)
    tones = [r.uniform(280, 330) * k for k in (1.0, 1.045, 0.97, 1.09, 1.02)]
    m = ns(d * 0.72)                                      # cloth and nails dragged along the bars
    rate = curve([(0, 18), (d * 0.3, 42), (d * 0.5, 24), (d * 0.72, 11)], m)
    drag = stick(m, rate, r, 0.5, 0.8) * np.sin(math.pi * np.linspace(0, 1, m)) ** 0.8 * (0.3 + 0.7 * drift(m, r, 0.15, 0, 1))
    put(iron, convolve(drag, _bar(r, tones[0], 0.35), keep=m + ns(0.3)), d * 0.16, 0.35)
    t = d * r.uniform(0.10, 0.16)
    for i in range(hits):
        soft = board(ns(0.10), r.uniform(120, 170), r, 0.05, 900, 0.1) * 0.8
        y = np.zeros(ns(0.7))
        put(y, soft, 0.0)
        for j in range(int(r.integers(1, 4))):            # one shoulder, several bars
            put(y, _bar(r, tones[int(r.integers(0, 5))], r.uniform(0.35, 0.6)), 0.004 * j + r.uniform(0, 0.012), r.uniform(0.4, 1.0))
        put(iron, y, t, r.uniform(0.35, 1.0))
        t += (d * 0.80 / hits) * r.uniform(0.45, 1.55)
    y = x * 1.0 + iron * (0.42 + 0.20 * near)
    # and the yard in between
    high = 1500.0 * 3.4 ** near
    y = filt(y, ("hp", 150 - 60 * near, 0.7), ("lp", high, 0.6), ("lp", high * 1.5, 0.6))
    y = place(y, r, 1.9, 0.55 - 0.30 * near, 0.25, 0.075, 0.26, 0.8)
    return fade(y, 0.02, 0.3)


@sound("scene", 1, -25.0, pitch=0.0)
def odd_1(r, i):
    return _odd(r, 2.5 + 0.3 * i, 3, 0.0)


@sound("scene", 2, -21.5, pitch=0.0)
def odd_2(r, i):
    return _odd(r, 3.3 + 0.3 * i, 5, 0.45)


@sound("scene", 2, -18.0, pitch=0.0)
def odd_3(r, i):
    return _odd(r, 4.4 + 0.3 * i, 8, 1.0)


@sound("scene", 1, -27.0, pitch=0.0)
def odd_far(r, i):
    """Something falls down two buildings away and rolls. Enough to turn heads that have no thoughts in them."""
    x = np.zeros(ns(1.7))
    t = 0.0
    for g, f in ((1.0, 190), (0.55, 240), (0.35, 215)):
        put(x, mixed(metal(ns(0.8), f * r.uniform(0.95, 1.05), r, 13, 0.6, 0.4), thump(ns(0.3), 82, 0.16) * 0.8), t, g)
        t += r.uniform(0.14, 0.24)
    m = ns(0.8)
    put(x, convolve(stick(m, np.linspace(26, 7, m), r, 0.25, 0.4), metal(ns(0.2), 420, r, 9, 0.15), keep=m) * np.linspace(1, 0.2, m), t, 0.22)
    return place(filt(x, ("hp", 110, 0.7), ("lp", 950, 0.6), ("lp", 1500, 0.6)), r, 2.4, 0.7, 0.2, 0.09, 0.3, 0.7)


def _hinge(r, d: float, f0: float, f1: float) -> np.ndarray:
    """A hinge moved by a careful hand: it groans in three or four places and is quiet in between."""
    x = _groan(r, d, f0, f1)
    n = len(x)
    catch = np.clip(drift(n, r, d * 0.16, -0.35, 1.0), 0, 1) ** 1.4
    return x * (0.10 + 0.90 * catch) * np.sin(math.pi * np.linspace(0, 1, n) ** 0.8) ** 0.7


def _creep(r, d: float) -> np.ndarray:
    """A sliding door moved a hand's width at a time."""
    x = _slide(r, d, False)
    n = len(x)
    return x * (0.12 + 0.88 * np.clip(drift(n, r, d * 0.18, -0.3, 1.0), 0, 1)) * np.sin(math.pi * np.linspace(0, 1, n) ** 0.7) ** 0.6


def _chain(r, d: float, dense: float = 26.0, f: float = 2100.0) -> np.ndarray:
    """Links running over an edge and piling up."""
    n = ns(d + 0.25)
    e = np.zeros(n)
    t = 0.0
    while t < d:
        put(e, burst(ns(0.003), r, 3600, 0.5, 0.002), t, r.uniform(0.25, 1.0))
        t += r.exponential(1 / dense) + 0.004
    a, b = metal(ns(0.14), f, r, 8, 0.07, 0.3), metal(ns(0.14), f * 1.37, r, 8, 0.05, 0.3)
    return fade(ringing(e, a) + ringing(np.roll(e, ns(0.011)), b) * 0.7, 0.0, 0.05)


@sound("scene", 1, -21.0, pitch=0.03)
def gate_open(r, i):
    """The side gate, let open by a hand: a chain taken off, the bolt, one tired hinge."""
    x = np.zeros(ns(2.1))
    put(x, _chain(r, 0.42, 22), 0.0, 0.42)
    put(x, mixed(metal(ns(0.3), 760, r, 9, 0.20, 0.4), board(ns(0.1), 260, r, 0.05, 2200, 0.4)), 0.52, 0.75)
    put(x, _hinge(r, 0.95, 88, 61), 0.70, 0.24)
    put(x, _hinge(r, 0.40, 132, 108), 0.98, 0.12)
    put(x, _bar(r, 290, 0.6), 1.62, 0.30)
    return place(fade(x, 0.0, 0.1), r, 0.9, 0.14, 0.3, 0.05, 0.12, 0.6)


@sound("scene", 1, -14.0, pitch=0.03)
def gate_down(r, i):
    """A man goes down against the gate: his back slides along the bars, knees, shoulder, and the
    chain he was holding pours after him."""
    x = np.zeros(ns(2.6))
    for j in range(3):
        put(x, _bar(r, 300 + 14 * j, 0.7), 0.03 * j + r.uniform(0, 0.02), 0.34)
    m = ns(0.5)
    put(x, convolve(stick(m, np.linspace(34, 60, m), r, 0.35, 0.6), _bar(r, 310, 0.3), keep=m) * np.linspace(0.6, 1, m), 0.05, 0.08)
    put(x, _cloth(r, 0.5, 1300), 0.06, 0.45)
    at = 0.50
    put(x, mixed(thump(ns(0.25), 96, 0.13), board(ns(0.12), 185, r, 0.05, 1100, 0.2) * 0.5), at, 0.60)      # knees
    at += r.uniform(0.17, 0.23)
    put(x, mixed(thump(ns(0.4), 70, 0.22, 0.5) * 1.3, burst(ns(0.2), r, 420, 0.6, 0.09) * 0.8, _cloth(r, 0.2, 1100) * 0.6), at, 1.0)     # the rest of him
    put(x, board(ns(0.09), 330, r, 0.04, 1500, 0.3), at + 0.09, 0.34)                                       # an elbow
    put(x, _chain(r, r.uniform(0.75, 0.95), 34, 1850), at + 0.12, 0.50)
    put(x, metal(ns(0.5), 520, r, 10, 0.35, 0.4), at + 1.02, 0.16)
    return place(fade(x, 0.0, 0.1), r, 0.8, 0.12, 0.3, 0.04, 0.12, 0.6)


# --------------------------------------------------------------------------
# Bodies
# --------------------------------------------------------------------------
def _wet(r, d: float, f: float = 900.0, rate: float = 1400.0) -> np.ndarray:
    n = ns(d)
    env = np.sin(math.pi * np.linspace(0, 1, n) ** 0.6) ** 1.5
    return crackle(n, r, rate, f, 0.7, env, 0.8) * 0.5 + burst(n, r, f * 0.45, 0.8, d * 0.6, d * 0.12) * 0.6


@sound("scene", 4, -17.5, pitch=0.05)
def bitten(r, i):
    """Two bodies meeting, a hand full of cloth, and one short wet sound that is over at once."""
    x = np.zeros(ns(0.85))
    put(x, mixed(thump(ns(0.25), r.uniform(84, 100), 0.13, 0.45) * 1.1, burst(ns(0.12), r, 620, 0.6, 0.05) * 0.8), 0.0, 0.9)
    put(x, _cloth(r, 0.26, 1500), 0.02, 0.55)
    at = r.uniform(0.17, 0.24)
    put(x, _wet(r, 0.11, 1050), at, 0.62)
    put(x, modes(ns(0.03), [(1650 * r.uniform(0.9, 1.1), 0.6, 0.012), (2900, 0.3, 0.008), (720, 0.6, 0.018)], 0.0003), at + 0.05, 0.40)
    m = ns(0.14)                                          # cloth gives way
    put(x, crackle(m, r, 3400, 2600, 0.5, np.sin(math.pi * np.linspace(0, 1, m)) ** 0.7, 0.4), at + r.uniform(0.10, 0.16), 0.36)
    put(x, _wet(r, 0.09, 760), at + r.uniform(0.27, 0.34), 0.30)
    return small_room(fade(x, 0.0, 0.06), r, 0.06)


def _joint(r) -> np.ndarray:
    """A joint going back to where it was."""
    f = r.uniform(900, 1700)
    x = np.zeros(ns(0.09))
    put(x, modes(ns(0.05), [(f, 1.0, 0.014), (f * 1.9, 0.6, 0.009), (f * 3.3, 0.35, 0.006), (f * 0.4, 0.7, 0.02)], 0.0002), 0.0, 1.0)
    put(x, modes(ns(0.04), [(f * 1.25, 0.8, 0.010), (f * 2.6, 0.4, 0.006)], 0.0002), r.uniform(0.012, 0.03), 0.6)
    put(x, thump(ns(0.06), 150, 0.03), 0.0, 0.5)
    return x


@sound("scene", 2, -21.0, pitch=0.04)
def turned_one(r, i):
    """Somebody who was dead a moment ago gets up: cloth, joints one after another, and the first
    breath, which goes in and in and stops at the wrong place."""
    sex, d = (("m", 3.1), ("f", 2.9), ("m", 3.3))[i % 3]
    x = np.zeros(ns(d + 0.5))
    for t, l in ((0.05, 0.35), (0.62, 0.45), (1.25, 0.40)):
        put(x, _cloth(r, l * r.uniform(0.9, 1.2), 1350), t * r.uniform(0.9, 1.1), r.uniform(0.35, 0.55))
    put(x, board(ns(0.1), 170, r, 0.05, 700, 0.1), 0.42, 0.5)            # a palm on the ground
    t = 0.30
    while t < 1.75:
        put(x, _joint(r), t, r.uniform(0.35, 1.0))
        t += r.choice([r.uniform(0.05, 0.10), r.uniform(0.18, 0.42)])
    a = ns(1.15)
    scale = h.PEOPLE[sex][0] * 0.88
    tr = h.mouth([(0, "u"), (0.5, "e"), (0.9, "ae"), (1.15, "@")], a, scale, r, 0.08)
    env = curve([(0, 0), (0.25, 0.35), (0.60, 0.55), (0.98, 1.0), (1.05, 0.9), (1.075, 0.0), (1.15, 0)], a) * h.shiver(a, r, 15, 0.45, 0.6)
    y = h.air(a, env, tr, r, 1.6, 6000.0, 300.0) * 0.7
    y += h.voice(curve([(0, 58), (0.6, 84), (1.0, 190), (1.15, 210)], a), env ** 1.4, tr, r, 1.3, 0.8, rough=0.4, rate=33, jitter=0.10, shimmer=0.4, sub=0.5, chaos=0.55, wander=0.05) * 0.75
    put(x, y, d - 1.35, 0.80)
    put(x, h.spit(r), d - 0.27, 0.7)
    b = ns(0.42)                                          # and leaves again as something else
    env = curve([(0, 0), (0.05, 0.8), (0.25, 0.6), (0.42, 0)], b)
    put(x, h.voice(np.linspace(92, 51, b), env, h.mouth([(0, "o"), (0.42, "m")], b, scale), r, 1.2, 0.9, rough=0.5, rate=27, jitter=0.12, shimmer=0.45, sub=0.6, chaos=0.5), d - 0.12, 0.42)
    return small_room(fade(x, 0.003, 0.08), r, 0.07)


@sound("scene", 1, -31.0, loop=True, pitch=0.0)
def feed(r, i):
    """Kneeling over something, back turned. Cloth pulled, little wet sounds, breath through a nose.
    Kept low: it is worse to understand what it is than to hear it well."""
    n = ns(6.5)
    x = np.zeros(n)
    t = 0.1
    while t < 6.3:
        d = r.uniform(0.18, 0.45)
        put(x, _cloth(r, d, r.uniform(1100, 1700)), t, r.uniform(0.25, 0.6), loop=True)
        if r.uniform() < 0.75:
            put(x, _wet(r, r.uniform(0.06, 0.14), r.uniform(650, 1150), 1100), t + d * r.uniform(0.3, 0.9), r.uniform(0.25, 0.6), loop=True)
        if r.uniform() < 0.25:
            put(x, _joint(r), t + d, 0.16, loop=True)
        t += d + r.uniform(0.10, 0.65)
    for at in (0.7, 2.5, 4.6):                            # the nose
        a = ns(r.uniform(0.7, 0.95))
        env = np.sin(math.pi * np.linspace(0, 1, a) ** 0.8) ** 1.6 * h.shiver(a, r, 12, 0.4, 0.6)
        tr = h.mouth([(0, "m"), (0.5, "@"), (0.9, "m")], a, 0.86, r, 0.06)
        put(x, h.air(a, env, tr, r, 1.6, 2600.0, 200.0) + h.voice(np.linspace(52, 40, a), env ** 1.5, tr, r, 1.4, 0.6, rough=0.5, rate=24, jitter=0.12, shimmer=0.4, sub=0.5, chaos=0.4) * 0.5, at, 0.40, loop=True)
    return filt(x, ("lp", 3600, 0.6), loop=True)


# --------------------------------------------------------------------------
# Knuckles and forearms
# --------------------------------------------------------------------------
def _rap(r, what: str, g: float) -> np.ndarray:
    """One knuckle. g = how sure of itself it is, which also makes it brighter."""
    if what == "wood":
        y = mixed(board(ns(0.18), r.uniform(208, 226), r, 0.085, 1100 + 900 * g, 0.30), 0.10 * _frame(r, 0.05))
    elif what == "metal":
        y = mixed(metal(ns(0.4), r.uniform(176, 190), r, 13, 0.26, 0.6) * 0.55, board(ns(0.1), 205, r, 0.05, 1500 + 1200 * g, 0.4) * 0.8)
    else:
        y = mixed(_bar(r, 305, 0.45) * 0.55, board(ns(0.07), 420, r, 0.03, 2100, 0.5) * 0.5, _chain(r, 0.10, 20) * 0.22)
    return y * g


def _person(what: str):
    def make(r, i):
        """Somebody who does not want to be heard by everybody: two, a pause to listen, then again."""
        x = np.zeros(ns(2.2))
        first = [[0.55, 0.62], [0.50, 0.66, 0.40], [0.60, 0.45]][i % 3]
        then = [[0.70, 0.88, 0.60], [0.85, 0.95], [0.62, 0.80, 0.92, 0.55]][i % 3]
        t = 0.0
        for g in first:
            put(x, _rap(r, what, g * r.uniform(0.92, 1.08)), t)
            t += r.uniform(0.17, 0.24)
        t += r.uniform(0.34, 0.52)
        for g in then:                                    # a hurried hand is never even
            put(x, _rap(r, what, g * r.uniform(0.92, 1.08)), t)
            t += r.uniform(0.125, 0.20)
        return small_room(fade(x[:ns(t + 0.35)], 0.0, 0.05), r, 0.10)
    make.__name__ = "knock_" + what
    sound("scene", 2 if what == "bars" else 3, -22.0, pitch=0.03)(make)


def _wrong(what: str):
    def make(r, i):
        """The whole forearm, then the weight behind it slides down. No rhythm: nobody is counting."""
        x = np.zeros(ns(3.2))
        t = 0.0
        for k in range((3, 2, 3)[i % 3]):
            g = r.uniform(0.6, 1.0)
            low = thump(ns(0.28), r.uniform(82, 96), 0.15, 0.4) * 0.9
            if what == "wood":
                y = mixed(low, board(ns(0.2), r.uniform(128, 150), r, 0.10, 700, 0.12), 0.16 * _frame(r, 0.08))
            else:
                y = mixed(low, metal(ns(0.7), r.uniform(118, 134), r, 14, 0.5, 0.75) * 0.6, board(ns(0.1), 150, r, 0.06, 600, 0.1) * 0.6)
            put(x, y, t, g)
            put(x, y, t + r.uniform(0.045, 0.075), g * 0.45)               # elbow, then wrist
            m = ns(r.uniform(0.30, 0.55))
            slide = filt(white(m, r), ("bp", r.uniform(650, 900), 0.7)) * np.sin(math.pi * np.linspace(0, 1, m) ** 0.5) ** 1.2
            put(x, slide + _cloth(r, m / SR, 1000) * 0.6, t + 0.12, 0.13 * g)
            t += r.choice([r.uniform(0.42, 0.62), r.uniform(0.85, 1.25)])
        return small_room(fade(x[:ns(t + 0.3)], 0.0, 0.06), r, 0.11)
    make.__name__ = "knock_sick_" + what
    sound("scene", 3, -19.5, pitch=0.04)(make)


for _what in ("wood", "metal", "bars"):
    _person(_what)
for _what in ("wood", "metal"):
    _wrong(_what)


@sound("scene", 2, -23.0, pitch=0.03)
def let_in(r, i):
    """Opened from inside by somebody who holds his breath: fingers on the hook, the hook up, then
    the door a hand wide, slowly, and it still scrapes."""
    x = np.zeros(ns(1.6))
    put(x, _cloth(r, 0.12, 2200), 0.0, 0.25)
    for t, g, f in ((0.10, 0.5, 2050), (0.24, 1.0, 2600)):
        put(x, modes(ns(0.12), [(f, 0.8, 0.045), (f * 1.62, 0.6, 0.035), (f * 2.4, 0.4, 0.02), (f * 0.37, 0.7, 0.03)], 0.0002), t, g * 0.6)
    put(x, _creep(r, 0.95), 0.48, 1.2)
    put(x, board(ns(0.12), 190, r, 0.06, 1200, 0.2), 0.50, 0.35)
    return small_room(fade(x, 0.001, 0.08), r, 0.10)


@sound("scene", 2, -23.0, pitch=0.03)
def let_in_metal(r, i):
    """The same with a steel door: handle down, rubber lets go, hinge."""
    x = np.zeros(ns(1.7))
    put(x, mixed(metal(ns(0.2), 940, r, 8, 0.10, 0.4), board(ns(0.08), 300, r, 0.04, 2000, 0.3)), 0.06, 0.55)
    put(x, burst(ns(0.12), r, 700, 0.6, 0.06, 0.01), 0.30, 0.35)
    put(x, _hinge(r, 0.9, 58, 86), 0.42, 0.26)
    put(x, metal(ns(0.5), 240, r, 11, 0.30, 0.6), 0.32, 0.22)
    return small_room(fade(x, 0.001, 0.1), r, 0.13, 0.5)


# --------------------------------------------------------------------------
# Showers, laboratory
# --------------------------------------------------------------------------
@sound("scene", 5, -30.0, pitch=0.03)
def drip(r, i):
    """One drop from a shower head onto wet tile, and the whole tiled room afterwards."""
    f = (980, 1310, 760, 1640, 1120)[i % 5] * r.uniform(0.97, 1.03)
    x = np.zeros(ns(0.5))
    put(x, burst(ns(0.01), r, 4200, 0.6, 0.004), 0.0, 0.35)
    m = ns(0.09)
    put(x, glide(f * (1 + 0.55 * np.linspace(0, 1, m) ** 1.5)) * decay(m, 0.075, 0.0006), 0.006, 0.9)
    if i % 2:                                              # it brought a small one along
        m = ns(0.05)
        put(x, glide(f * 1.7 * (1 + 0.4 * np.linspace(0, 1, m))) * decay(m, 0.04, 0.0006), r.uniform(0.09, 0.16), 0.35)
    return place(x, r, 2.3, 0.42, 0.55, 0.006, 0.045, 0.85)


RINGTONE = ((0.0, 88, 0.11), (0.125, 95, 0.11), (0.25, 90, 0.23), (0.50, 93, 0.11), (0.75, 86, 0.11), (0.875, 93, 0.11), (1.0, 91, 0.23), (1.375, 83, 0.36))


@sound("scene", 1, -19.0, pitch=0.0)
def phone_tile(r, i):
    """A phone on a tiled ledge: a cheerful little tune out of a thumbnail loudspeaker, twice, and
    the case walking across the tile underneath it."""
    d = 1.75
    x = np.zeros(ns(2 * d + 0.4))
    for rep in range(2):
        for at, m, l in RINGTONE:
            n = ns(l + 0.05)
            f = hz(m)
            tone = glide(np.full(n, f)) + 0.45 * glide(np.full(n, f * 2.0)) + 0.32 * glide(np.full(n, f * 3.0)) + 0.12 * glide(np.full(n, f * 5.0))
            put(x, fade(tone * curve([(0, 1.0), (l, 0.55), (l + 0.05, 0.0)], n), 0.002, 0.02), rep * d + at * 1.02, 0.30)
    x = saturate(filt(x, ("hp", 900, 0.8), ("pk", 2700, 1.6, 6.0), ("lp", 5600, 0.8)), 1.8)
    ir = modes(ns(0.06), [(1240, 0.7, 0.022), (2350, 0.8, 0.018), (3900, 0.5, 0.012), (640, 0.4, 0.03)])
    for rep in range(2):
        for at in (0.0, 0.62):
            m = ns(0.44)
            f = 166 * curve([(0, 0.8), (0.05, 1.0), (0.44, 1.0)], m)
            chat = ringing(stick(m, f, r, 0.03, 0.35), ir) * (0.7 + 0.3 * np.sin(TAU * 9 * tl(m)))
            put(x, fade(glide(f) * 0.25 + chat * 0.45, 0.012, 0.03), rep * d + at, 0.55)
    return place(x, r, 2.1, 0.20, 0.5, 0.005, 0.045, 0.8)


@sound("scene", 1, -20.0, pitch=0.02)
def lab_off(r, i):
    """The big switch by the door, the tubes going one after another, the fans running down."""
    x = np.zeros(ns(2.4))
    put(x, mixed(board(ns(0.15), 240, r, 0.07, 1900, 0.5), metal(ns(0.2), 610, r, 9, 0.12, 0.4) * 0.7), 0.0, 1.0)
    for t in (0.05, 0.09, 0.17, 0.30):
        put(x, modes(ns(0.18), [(r.uniform(3100, 3900), 0.6, 0.10), (r.uniform(5200, 6600), 0.35, 0.06), (r.uniform(1400, 1900), 0.3, 0.05)], 0.0004), t + r.uniform(0, 0.02), r.uniform(0.10, 0.22))
    n = ns(2.2)
    f = 118 * curve([(0, 1), (0.25, 0.93), (1.2, 0.45), (2.2, 0.16)], n)
    fan = (glide(f) + 0.5 * glide(f * 2, 0.4) + 0.3 * glide(f * 7, 1.0) + 0.16 * glide(f * 14, 2.0)) * 0.25
    air = filt(white(n, r), ("bp", 620, 0.6)) * 0.22
    put(x, (fan + air) * curve([(0, 1), (0.4, 0.7), (1.3, 0.22), (2.2, 0)], n), 0.02, 0.45)
    return small_room(fade(x, 0.0, 0.2), r, 0.10, 0.4)


@sound("scene", 1, -20.0, pitch=0.03)
def genny_off(r, i):
    """The little generator behind the building chokes: it coughs, catches itself, coughs, stops."""
    n = ns(2.8)
    e = np.zeros(n)
    t, gap = 0.0, 0.042
    while t < 2.3:
        lost = r.uniform() < 0.12 + 0.35 * min(1.0, t / 1.6)
        put(e, burst(ns(0.02), r, 260, 0.6, 0.016), t, 0.0 if lost else r.uniform(0.7, 1.0))
        if lost and r.uniform() < 0.6:                     # and that one goes off in the pipe instead
            put(e, burst(ns(0.05), r, 700, 0.4, 0.03), t + gap * 0.5, r.uniform(1.0, 1.7))
        gap *= r.uniform(0.98, 1.075)
        t += gap * r.uniform(0.92, 1.10)
    can = modes(ns(0.2), [(96, 1.0, 0.10), (148, 0.7, 0.08), (231, 0.6, 0.07), (412, 0.35, 0.05), (890, 0.2, 0.03)])
    x = ringing(e, can) * curve([(0, 0.9), (1.4, 1.0), (2.3, 0.55), (2.8, 0)], n)
    x += filt(e, ("hp", 300, 0.7), ("lp", 2600, 0.7)) * 0.4
    put(x, metal(ns(0.5), 330, r, 11, 0.3, 0.5), min(2.25, t), 0.05)
    m = ns(0.5)
    put(x, filt(white(m, r), ("bp", 1500, 0.6)) * np.linspace(1, 0, m) ** 2, min(2.2, t), 0.05)             # pressure leaves
    return place(filt(x, ("lp", 3000, 0.6)), r, 0.7, 0.12, 0.3, 0.02, 0.08, 0.6)


@sound("scene", 4, -33.0, pitch=0.05)
def relay(r, i):
    """A relay on a bench deciding something, and thinking better of it."""
    x = np.zeros(ns(0.4))
    t = 0.0
    for g in ((1.0, 0.7), (1.0,), (0.8, 1.0, 0.6), (0.9, 0.9))[i % 4]:
        put(x, modes(ns(0.04), [(2650 * r.uniform(0.96, 1.04), 0.8, 0.014), (4300, 0.5, 0.009), (1150, 0.6, 0.02), (6900, 0.2, 0.005)], 0.0001), t, g)
        put(x, burst(ns(0.004), r, 5200, 0.6, 0.002), t, 0.4 * g)
        t += r.choice([r.uniform(0.045, 0.07), r.uniform(0.12, 0.2)])
    return small_room(fade(x, 0.0, 0.02), r, 0.05)


@sound("scene", 1, -23.0, pitch=0.0)
def scene_dark(r, i):
    """After the scream: a stool goes over, glass under a shoe, something heavy is let down, and
    then only the ringing in one's own ears."""
    x = np.zeros(ns(3.0))
    put(x, mixed(metal(ns(0.5), 260, r, 11, 0.26, 0.5) * 0.7, board(ns(0.15), 175, r, 0.07, 1300, 0.3)), 0.0, 0.75)
    put(x, metal(ns(0.3), 300, r, 9, 0.16, 0.5), 0.19, 0.30)
    m = ns(0.2)
    put(x, crackle(m, r, 420, 4300, 0.6, np.sin(math.pi * np.linspace(0, 1, m)) ** 0.6, 0.8), 0.42, 0.30)
    put(x, mixed(thump(ns(0.5), 62, 0.28, 0.4) * 1.1, _cloth(r, 0.3, 900) * 0.5), 0.62, 0.95)
    m = ns(2.2)
    ring = glide(np.full(m, 3170.0)) * 0.5 + glide(np.full(m, 3188.0), 1.0) * 0.4 + glide(np.full(m, 4730.0), 2.0) * 0.12
    put(x, ring * curve([(0, 0), (0.25, 1.0), (1.0, 0.5), (2.2, 0)], m), 0.72, 0.040)
    return small_room(fade(x, 0.0, 0.3), r, 0.12, 0.5)


# --------------------------------------------------------------------------
# Locks, lockers, the box at home
# --------------------------------------------------------------------------
def _pin(r, f: float, t: float = 0.018) -> np.ndarray:
    return modes(ns(t * 1.4), [(f, 1.0, t), (f * 1.73, 0.6, t * 0.7), (f * 2.61, 0.4, t * 0.5), (f * 0.42, 0.5, t * 1.1)], 0.00015)


def _feel(r, d: float, g: float = 1.0) -> np.ndarray:
    """Thin steel moving inside brass."""
    n = ns(d)
    ir = modes(ns(0.03), [(3100, 0.7, 0.014), (4700, 0.6, 0.010), (6800, 0.3, 0.007), (1500, 0.4, 0.016)])
    return ringing(stick(n, 60 + 90 * drift(n, r, 0.06, 0, 1), r, 0.6, 0.8), ir) * np.sin(math.pi * np.linspace(0, 1, n)) ** 0.7 * (0.3 + 0.7 * drift(n, r, 0.05, 0, 1)) * g


@sound("scene", 2, -31.0, pitch=0.03)
def lock_start(r, i):
    """The bent strip first, then the pick behind it, past one pin after another."""
    x = np.zeros(ns(0.85))
    put(x, _pin(r, 2400, 0.03), 0.0, 0.7)
    put(x, _feel(r, 0.22), 0.05, 0.5)
    put(x, _pin(r, 3300), 0.33, 0.6)
    t = 0.40
    for k in range(5):
        put(x, _pin(r, r.uniform(3600, 4600), 0.010), t, r.uniform(0.25, 0.5))
        t += r.uniform(0.045, 0.075)
    put(x, _feel(r, 0.28, 0.8), 0.38, 0.4)
    return fade(x, 0.0005, 0.03)


@sound("scene", 4, -27.0, pitch=0.02)
def lock_set(r, i):
    """A pin stays up: one round click with a little weight behind it. The one sound worth waiting for."""
    x = np.zeros(ns(0.22))
    put(x, _feel(r, 0.05, 0.5), 0.0, 0.35)
    put(x, _pin(r, 1950 * r.uniform(0.97, 1.03), 0.05), 0.045, 1.0)
    put(x, board(ns(0.06), 560, r, 0.03, 2400, 0.2), 0.045, 0.45)
    return small_room(fade(x, 0.0003, 0.03), r, 0.05)


@sound("scene", 3, -25.0, pitch=0.04)
def lock_miss(r, i):
    """It slips off, and the springs push everything back down."""
    x = np.zeros(ns(0.42))
    put(x, _feel(r, 0.06, 1.0), 0.0, 0.8)
    t = 0.05
    for k in range(4 + i % 2):
        put(x, _pin(r, r.uniform(2900, 4300), 0.012), t, r.uniform(0.5, 1.0))
        t += r.uniform(0.010, 0.026)
    m = ns(0.12)
    put(x, glide(np.linspace(760, 610, m) * (1 + 0.03 * np.sin(TAU * 38 * tl(m)))) * decay(m, 0.10, 0.001), t, 0.28)      # the wrench springs
    return fade(x, 0.0003, 0.03)


@sound("scene", 2, -23.0, pitch=0.02)
def lock_open(r, i):
    """All of them up: the plug turns over, the bolt goes back."""
    x = np.zeros(ns(0.75))
    m = ns(0.13)
    put(x, ringing(stick(m, np.linspace(140, 260, m), r, 0.2, 0.4), modes(ns(0.03), [(1700, 0.8, 0.016), (2900, 0.6, 0.010)])), 0.0, 0.35)
    put(x, mixed(board(ns(0.15), 330, r, 0.07, 2100, 0.5), metal(ns(0.25), 900, r, 8, 0.15, 0.4) * 0.6), 0.15, 1.0)
    put(x, _pin(r, 1500, 0.05), 0.24, 0.4)
    return small_room(fade(x, 0.0005, 0.04), r, 0.09)


@sound("scene", 1, -31.0, pitch=0.03)
def lock_stop(r, i):
    """Both taken out again."""
    x = np.zeros(ns(0.4))
    put(x, _feel(r, 0.18, 0.9), 0.0, 0.5)
    put(x, _pin(r, 3000), 0.16, 0.5)
    put(x, _pin(r, 2300, 0.03), 0.24, 0.6)
    return fade(x, 0.0005, 0.03)


@sound("scene", 2, -22.0, pitch=0.03)
def pick_break(r, i):
    """Spring steel giving up: it sings for a moment, and the end falls somewhere on the floor."""
    x = np.zeros(ns(0.95))
    f = r.uniform(2700, 3000)
    put(x, mixed(burst(ns(0.01), r, 4500, 0.5, 0.004) * 1.2, modes(ns(0.35), [(f, 0.9, 0.22), (f * 1.51, 0.5, 0.14), (f * 2.76, 0.35, 0.08), (f * 0.36, 0.4, 0.05)], 0.0001)), 0.0, 1.0)
    t, gap = r.uniform(0.32, 0.40), 0.13
    for g in (0.42, 0.28, 0.17, 0.10, 0.06):
        put(x, _pin(r, r.uniform(4600, 5600), 0.04), t, g)
        t += gap
        gap *= 0.6
    return small_room(fade(x, 0.0, 0.05), r, 0.07)


@sound("scene", 3, -21.0, pitch=0.05)
def locker(r, i):
    """A row locker: a thumb on the catch, thin sheet steel, and the other two doors join in."""
    x = np.zeros(ns(1.0))
    put(x, _pin(r, 1900, 0.03), 0.0, 0.5)
    put(x, metal(ns(0.6), r.uniform(205, 245), r, 14, 0.34, 0.35), 0.07, 0.75)
    m = ns(0.35)
    wob = curve([(0, 34), (0.35, 22)], m)
    put(x, ringing(stick(m, wob, r, 0.2, 0.4), metal(ns(0.1), 520, r, 10, 0.07, 0.3)) * np.linspace(1, 0, m) ** 1.4, 0.10, 0.20)
    put(x, _groan(r, 0.30, 148, 190), 0.14, 0.05)
    put(x, metal(ns(0.3), 310, r, 10, 0.18, 0.4), 0.46, 0.22)
    return small_room(fade(x, 0.0, 0.08), r, 0.12, 0.4)


@sound("scene", 2, -22.0, pitch=0.04)
def cupboard(r, i):
    """A steel cupboard in an office: the handle turns two long rods, the doors breathe out."""
    x = np.zeros(ns(1.1))
    put(x, mixed(board(ns(0.12), 270, r, 0.06, 1700, 0.4), metal(ns(0.2), 700, r, 9, 0.11, 0.5) * 0.6), 0.0, 0.7)
    put(x, metal(ns(0.7), r.uniform(118, 134), r, 14, 0.5, 0.5), 0.16, 0.65)
    put(x, thump(ns(0.3), 74, 0.16), 0.16, 0.55)
    put(x, _hinge(r, 0.42, 92, 118), 0.24, 0.16)
    return small_room(fade(x, 0.0, 0.1), r, 0.11, 0.4)


@sound("scene", 2, -25.0, pitch=0.05)
def stash(r, i):
    """Lid up, a few things laid down with care, lid down."""
    x = np.zeros(ns(1.25))
    wood = r.uniform(230, 260)
    put(x, board(ns(0.12), wood * 1.2, r, 0.05, 1500, 0.3), 0.0, 0.45)
    m = ns(0.12)
    put(x, ringing(stick(m, np.linspace(90, 140, m), r, 0.2, 0.4), modes(ns(0.03), [(620, 0.8, 0.02), (1100, 0.5, 0.014)])), 0.03, 0.10)
    for t in (0.28, 0.44, 0.62)[:2 + i % 2]:
        t += r.uniform(-0.02, 0.03)
        y = modes(ns(0.1), [(r.uniform(1300, 2400), 0.6, 0.04), (r.uniform(2800, 4200), 0.3, 0.025)], 0.0004) if r.uniform() < 0.5 else _cloth(r, 0.16, 1500)
        put(x, y, t, 0.35)
        put(x, board(ns(0.1), r.uniform(290, 380), r, 0.045, 1200, 0.2), t + 0.02, 0.40)
    put(x, mixed(board(ns(0.16), wood, r, 0.07, 1300, 0.3), thump(ns(0.12), 120, 0.06) * 0.6), 0.92, 0.85)
    return small_room(fade(x, 0.0005, 0.05), r, 0.06)


# --------------------------------------------------------------------------
# Stairs, windows, floors
# --------------------------------------------------------------------------
people.FLOORS.update({
    #          thump Hz, weight, heel band, amount, toe band, amount, grit
    "carpet": (92, 0.50, 520, 0.22, 620, 0.14, 0.00),
    "rubber": (84, 0.62, 430, 0.40, 900, 0.16, 0.00),
    "court": (112, 0.40, 1450, 0.55, 1250, 0.30, 0.00),
    "vinyl": (132, 0.50, 1650, 0.50, 1400, 0.30, 0.02),
    "bathroom": (150, 0.48, 1900, 0.50, 1700, 0.28, 0.00),
})


def _new_floor(name: str, soft: bool, takes: int, level: float) -> None:
    def make(r, i):
        x = people._foot(r, name, soft)
        extra = np.zeros(len(x) + ns(0.5))
        extra[:len(x)] = x
        if name == "court" and r.uniform() < 0.45 and not soft:          # rubber sole on varnish
            m = ns(r.uniform(0.05, 0.08))
            f = r.uniform(1500, 1900)
            put(extra, fade(glide(f * curve([(0, 0.92), (0.03, 1.08), (0.08, 1.0)], m)) + 0.4 * glide(2 * f * np.ones(m)), 0.006, 0.02), r.uniform(0.06, 0.09), 0.05)
        if name == "court":                                              # the floor stands on joists
            put(extra, modes(ns(0.2), [(84, 0.6, 0.12), (131, 0.5, 0.10), (212, 0.35, 0.07)], 0.001), 0.0, 0.30 if not soft else 0.12)
        if name == "bathroom":
            env = np.interp(np.arange(ns(0.2)) / SR, [0, 0.005, 0.05, 0.10, 0.2], [0, 1.0, 0.3, 0.45, 0])
            put(extra, filt(white(ns(0.2), r), ("bp", 3000, 0.5)) * env, 0.0, 0.10)
            return small_room(extra[:len(x)], r, 0.16, 0.25)
        return extra[:len(x)]
    make.__name__ = ("soft_" if soft else "step_") + name
    sound("scene", takes, level, pitch=0.06)(make)


for _name, _level in (("carpet", -37.0), ("rubber", -34.0), ("court", -29.5), ("vinyl", -30.5), ("bathroom", -29.5)):
    _new_floor(_name, False, 4, _level)
    _new_floor(_name, True, 3, _level - 8.0)


@sound("scene", 2, -27.0, pitch=0.02)
def stairs(r, i):
    """Two flights in a concrete stairwell. The sound runs ahead."""
    x = np.zeros(ns(2.4))
    t = 0.0
    for k in range(6):
        if k == 3:
            t += r.uniform(0.10, 0.18)                    # the landing
        put(x, people._foot(r, "tile" if k % 3 else "conc", False), t, r.uniform(0.75, 1.0))
        t += r.uniform(0.27, 0.33)
    put(x, metal(ns(0.5), 178, r, 9, 0.35, 0.7), r.uniform(0.9, 1.1), 0.06)                                  # a hand on the rail
    return place(x[:ns(t + 0.1)], r, 1.7, 0.34, 0.4, 0.010, 0.07, 0.7)


@sound("scene", 2, -32.0, pitch=0.03)
def look_on(r, i):
    """Elbows on a window sill; the pane slides aside a little and the outside comes in."""
    x = np.zeros(ns(0.9))
    put(x, _cloth(r, 0.22, 1600), 0.0, 0.6)
    put(x, board(ns(0.1), 260, r, 0.05, 1100, 0.15), 0.14, 0.40)
    m = ns(0.3)
    put(x, _slide(r, 0.3, False), 0.24, 0.40)
    put(x, swish(m, r, [(0, 380), (0.3, 900)], 0.8, 0.8), 0.32, 0.14)
    return fade(x, 0.002, 0.08)


@sound("scene", 2, -33.0, pitch=0.03)
def look_off(r, i):
    x = np.zeros(ns(0.6))
    put(x, _slide(r, 0.22, False), 0.0, 0.40)
    put(x, board(ns(0.1), 230, r, 0.05, 1000, 0.2), 0.21, 0.35)
    put(x, _cloth(r, 0.24, 1700), 0.20, 0.6)
    return fade(x, 0.002, 0.06)


# --------------------------------------------------------------------------
# The conversation box
# --------------------------------------------------------------------------
@sound("scene", 3, -34.0, pitch=0.02)
def talk_blip(r, i):
    """Behind every few letters: between a tongue and a wooden key. The game pitches it to the speaker."""
    n = ns(0.050)
    f = 392.0 * (1.0, 1.06, 0.95)[i % 3]
    x = modes(n, [(f, 1.0, 0.040), (f * 2.0, 0.42, 0.028), (f * 3.0, 0.16, 0.018), (f * 4.2, 0.07, 0.010)], 0.0022)
    return fade(x + filt(white(n, r), ("bp", 1500, 0.8)) * decay(n, 0.014, 0.001) * 0.06, 0.0, 0.014)


@sound("scene", 1, -33.0, pitch=0.0)
def talk_next(r, i):
    """The next line: one soft wooden note."""
    x = chime(71, 0.20, 1.0, wood=0.95)
    return fade(x, 0.0, 0.05)


@sound("scene", 1, -29.0, pitch=0.0)
def talk_choice(r, i):
    """Something is being asked: two notes that stay open."""
    x = np.zeros(ns(0.62))
    put(x, chime(66, 0.40, 1.0, wood=0.8), 0.0, 0.85)
    put(x, chime(73, 0.50, 1.0, wood=0.8), 0.11, 1.0)
    return fade(x, 0.0, 0.10)


# --------------------------------------------------------------------------
# Throats
# --------------------------------------------------------------------------
def _cry(name: str, takes: int, level: float, make, pitch: float = 0.03) -> None:
    make.__name__ = name
    sound("cry", takes, level, pitch=pitch)(make)


def ask(sex: str, r) -> np.ndarray:
    """A few murmured syllables that end higher than they began: what is going on over there."""
    x = np.zeros(ns(1.6))
    t = 0.0
    count = int(r.integers(3, 6))
    p = r.uniform(0.92, 1.12)
    for i in range(count):
        last = i == count - 1
        d = r.uniform(0.20, 0.28) if last else r.uniform(0.09, 0.14)
        vowel = [["@", "e"], ["a", "@"], ["o", "@"], ["i", "e"], ["u", "o"]][r.integers(0, 5)]
        y = h.talk(sex, r, vowel, d, p * (1.0 + 0.05 * i if last else r.uniform(0.94, 1.05)), 0.18, 0.26 if last else r.uniform(-0.06, 0.05), str(r.choice(["m", "h", "y", "w", ""])), 0.45)
        put(x, y, t, 1.0 if last else r.uniform(0.55, 0.9))
        t += d + r.uniform(0.005, 0.03)
    return fade(filt(x[:ns(t + 0.04)], ("hp", 110, 0.7), ("lp", 5200, 0.6)), 0.002, 0.03)


def plead(sex: str, r) -> np.ndarray:
    """Whispered, nearly without voice, the same short thing three times and faster each time."""
    x = np.zeros(ns(2.2))
    t = 0.0
    scale = h.PEOPLE[sex][0] * r.uniform(0.98, 1.04)
    for rep in range(3):
        for k, (a, b) in enumerate((("u", "@"), ("a", "e"))):
            d = r.uniform(0.11, 0.16) * (1.0 - 0.12 * rep)
            n = ns(d)
            tr = h.mouth([(0, a), (d, b)], n, scale, r, 0.04)
            env = curve([(0, 0), (0.015, 1.0), (d * 0.6, 0.7), (d, 0)], n) * h.shiver(n, r, 14, 0.25)
            y = h.air(n, env, tr, r, 1.5, 7000.0, 350.0) * 0.9
            y += h.voice(h.PEOPLE[sex][1] * np.linspace(1.45, 1.25, n), env ** 1.5, tr, r, 2.2, 1.0, jitter=0.03, shimmer=0.25, chaos=0.2) * r.uniform(0.05, 0.35)
            put(x, y, t, 1.0 - 0.15 * k)
            t += d + r.uniform(0.01, 0.03)
        t += r.uniform(0.10, 0.20) * (1.0 - 0.3 * rep)
    k = ns(0.2)
    put(x, h.gulp(sex, r, k, scale), t, 0.30)
    return fade(x[:ns(t + 0.25)], 0.002, 0.04)


for _sex in ("f", "m"):
    for _how, _takes, _level in (("short", 3, -16.0), ("long", 2, -15.0), ("cut", 2, -15.0)):
        _cry(f"scream_{_how}_{_sex}", _takes, _level, lambda r, i, s=_sex, k=_how: h.scream(s, k, r))
    _cry("wail_" + _sex, 3 if _sex == "f" else 2, -20.0, lambda r, i, s=_sex: h.wail(s, r))
    _cry("sob_" + _sex, 3 if _sex == "f" else 2, -26.0, lambda r, i, s=_sex: h.sob(s, r))
    _cry("startled_" + _sex, 3, -24.0, lambda r, i, s=_sex: h.gasp(s, r))
    _cry("pant_" + _sex, 2, -30.0, lambda r, i, s=_sex: h.panting(s, r))
    _cry("held_" + _sex, 3, -31.0, lambda r, i, s=_sex: h.held(s, r))
    _cry("shout_" + _sex, 5, -18.0, lambda r, i, s=_sex: h.shout(s, r), 0.05)
    _cry("ask_" + _sex, 4, -28.0, lambda r, i, s=_sex: ask(s, r), 0.05)
    _cry("plead_" + _sex, 2, -30.0, lambda r, i, s=_sex: plead(s, r))

# new speakers, for the lines they say over the picture; same kind of syllables as the companions have
v.CAST.update({
    "guard": (112.0, 0.95, 0.24, 0.108, "ao@aeo"),        # about sixty, unhurried
    "girl": (246.0, 1.17, 0.42, 0.120, "@u@oa@"),         # hardly any voice left
    "stu_a": (232.0, 1.16, 0.22, 0.082, "aei@ae"),
    "stu_b": (128.0, 0.96, 0.16, 0.088, "oa@eoa"),
    "stu_c": (262.0, 1.18, 0.26, 0.090, "ie@uae"),
    "zhe": (144.0, 1.00, 0.34, 0.078, "@eoa@i"),          # tired, low, fast
})


def _speaker(who: str, level: float) -> None:
    def make(r, i):
        return v.syllable(who, i, r)
    make.__name__ = "talk_" + who
    sound("cry", 6, level, pitch=0.03)(make)


for _who, _level in (("guard", -26.0), ("girl", -28.0), ("stu_a", -26.0), ("stu_b", -26.5), ("stu_c", -26.5), ("zhe", -27.5)):
    _speaker(_who, _level)


@sound("cry", 6, -27.5, pitch=0.03)
def talk_voice(r, i):
    """Somebody behind a door: the wood keeps everything above a kilohertz."""
    return filt(v.syllable("zhe", i + 3, r, 0.94, 1.15), ("lp", 950, 0.7), ("pk", 240, 1.2, 4.0))
