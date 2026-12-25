"""What came with the bag: sticks and bats, straps, tape and nails, a clock tied to a can, an empty stomach.

Registered after everything else, so inside each bank the older sounds stay exactly where they were.
"""
from __future__ import annotations

import math

import numpy as np

import voices as v
from band import chime
from dsp import SR, TAU, curve, decay, fade, filt, glide, modes, ns, put, saturate, tl, white
from objects import _chew, _frame, _groan, board, burst, crackle, metal, mixed, ringing, small_room, sound, stick, swish, thump
from people import _cloth


# --------------------------------------------------------------------------
# Swinging and hitting
# --------------------------------------------------------------------------
@sound("body", 4, -26.0, pitch=0.07)
def swing(r, i):
    """A mop handle: thin, so the air whistles more than it rushes."""
    d = r.uniform(0.20, 0.25)
    x = np.zeros(ns(d + 0.06))
    top = r.uniform(2100, 2600)
    put(x, swish(ns(d), r, [(0, 620), (d * 0.55, top), (d, 900)], 2.4, 1.3), 0.0, 0.9)
    put(x, swish(ns(d * 0.8), r, [(0, 1300), (d * 0.5, top * 1.7), (d * 0.8, 1700)], 3.0, 1.4), d * 0.12, 0.30)
    put(x, _cloth(r, 0.12), 0.0, 0.20)
    return fade(x, 0.004, 0.03)


@sound("body", 4, -23.0, pitch=0.06)
def swing_heavy(r, i):
    """A bat, both hands, from the hip."""
    d = r.uniform(0.30, 0.35)
    x = np.zeros(ns(d + 0.08))
    top = r.uniform(820, 1000)
    put(x, swish(ns(d), r, [(0, 190), (d * 0.58, top), (d, 300)], 1.5, 1.3), 0.0, 1.0)
    put(x, swish(ns(d), r, [(0, 110), (d * 0.58, 330), (d, 140)], 2.0, 1.3), 0.0, 0.8)
    put(x, _cloth(r, 0.18, 1600), 0.0, 0.32)
    return fade(x, 0.004, 0.04)


def _body_hit(r, f: float, hard: float) -> np.ndarray:
    """Weight going into something soft through a coat."""
    n = ns(0.40)
    x = thump(n, f, 0.15, 0.7, 0.012) * 1.1 + burst(n, r, r.uniform(420, 540), 0.7, 0.055) * 1.9 + burst(n, r, 1500, 0.7, 0.014) * hard
    put(x, _cloth(r, 0.20, 1500), 0.03, 0.30)
    return fade(x, 0.0, 0.06)


@sound("body", 4, -17.5, pitch=0.06)
def club(r, i):
    """Wood on a body: dull, with only a little of the stick in it."""
    x = _body_hit(r, r.uniform(84, 98), 0.7)
    put(x, board(ns(0.16), r.uniform(290, 360), r, 0.055, 1700, 0.35), 0.002, 0.60)
    return fade(x, 0.0, 0.05)


@sound("body", 4, -17.0, pitch=0.05)
def club_metal(r, i):
    """The aluminium bat on a body: the same dull hit, and a hollow tube that is stopped at once."""
    n = ns(0.50)
    s = r.uniform(0.97, 1.03)
    tube = modes(n, [(212 * s, 0.7, 0.11), (596 * s, 0.75, 0.15), (1168 * s, 0.7, 0.19), (1905 * s, 0.75, 0.24), (2230 * s, 0.6, 0.26), (3410 * s, 0.32, 0.15), (4980 * s, 0.16, 0.08)], 0.0003)
    x = mixed(_body_hit(r, r.uniform(78, 90), 0.8), tube * r.uniform(0.42, 0.52))
    return small_room(fade(x, 0.0, 0.08), r, 0.06)


@sound("body", 3, -18.5, pitch=0.05)
def drop_body(r, i):
    """Somebody goes down on tiles: knee, hip and shoulder together, then a hand."""
    x = np.zeros(ns(1.0))
    put(x, mixed(thump(ns(0.2), 104, 0.09), burst(ns(0.15), r, 640, 0.6, 0.03) * 0.7), 0.0, 0.50)
    t = r.uniform(0.13, 0.17)
    put(x, mixed(thump(ns(0.4), r.uniform(60, 70), 0.22, 0.6, 0.016) * 1.1, burst(ns(0.3), r, 390, 0.6, 0.075) * 1.3, burst(ns(0.05), r, 1500, 0.7, 0.02) * 0.4), t, 1.0)
    put(x, _cloth(r, 0.34, 1400), t, 0.32)
    t += r.uniform(0.17, 0.24)
    put(x, mixed(thump(ns(0.12), 170, 0.045) * 0.5, burst(ns(0.08), r, 1250, 0.6, 0.022)), t, 0.40)
    put(x, _cloth(r, 0.22, 1700), t + 0.03, 0.12)
    return small_room(fade(x, 0.0, 0.12), r, 0.11, 0.34)


@sound("body", 3, -17.0, pitch=0.05)
def snap(r, i):
    """The stick breaks: a dry crack, fibres letting go, and the end of it lands on the floor."""
    n = ns(0.78)
    x = np.zeros(n)
    put(x, mixed(board(ns(0.25), r.uniform(520, 640), r, 0.055, 3200, 1.1), burst(ns(0.05), r, 3300, 0.5, 0.012) * 1.2, thump(ns(0.12), 170, 0.05) * 0.5), 0.0, 1.0)
    put(x, mixed(board(ns(0.2), r.uniform(700, 860), r, 0.04, 3600, 0.9), burst(ns(0.04), r, 4200, 0.6, 0.008)), r.uniform(0.018, 0.034), 0.55)
    m = ns(0.22)
    put(x, crackle(m, r, 900, 2800, 0.6, curve([(0, 1.0), (0.05, 0.45), (0.22, 0.0)], m), 0.9), 0.01, 0.60)
    t, gap, g = r.uniform(0.26, 0.31), r.uniform(0.075, 0.095), 0.30
    f = r.uniform(760, 900)
    for _ in range(4):                                    # a hollow bit of broom handle on tiles
        put(x, board(ns(0.10), f * r.uniform(0.96, 1.05), r, 0.045, 2600, 0.5), t, g)
        t += gap
        gap *= 0.66
        g *= 0.58
    return small_room(fade(x, 0.0, 0.08), r, 0.12)


# --------------------------------------------------------------------------
# Going down
# --------------------------------------------------------------------------
@sound("body", 3, -18.5, pitch=0.03)
def mate_down(r, i):
    """One of yours: the air goes out of them, knees, floor. More breath than voice, so it fits all three."""
    x = np.zeros(ns(1.5))
    a = v.gasp(("cen", "you", "cen")[i % 3], r, strong=0.42)
    put(x, a * np.linspace(1.0, 0.35, len(a)), 0.0, 0.95)
    t = r.uniform(0.40, 0.46)
    put(x, mixed(thump(ns(0.25), 92, 0.12), burst(ns(0.2), r, 520, 0.6, 0.04) * 0.8), t, 0.62)
    put(x, _cloth(r, 0.26, 1500), t, 0.15)
    t += r.uniform(0.24, 0.29)
    put(x, mixed(thump(ns(0.4), 66, 0.20), burst(ns(0.3), r, 360, 0.7, 0.08)), t, 0.95)
    put(x, _cloth(r, 0.30, 1400), t, 0.22)
    put(x, burst(ns(0.07), r, 1200, 0.6, 0.02), t + r.uniform(0.09, 0.13), 0.24)
    return small_room(fade(x, 0.0, 0.2), r, 0.10, 0.34)


# --------------------------------------------------------------------------
# Hunger
# --------------------------------------------------------------------------
@sound("body", 2, -28.0, pitch=0.05)
def stomach(r, i):
    """An empty stomach asking a question. Round tones and bubbles, no breath and no rasp in it,
    which is what the infected are made of; it wobbles upward at the end."""
    d = (1.18, 1.10)[i % 2]
    n = ns(d)
    path = ([(0, 118), (0.22, 86), (0.50, 142), (0.72, 104), (0.92, 190), (d, 300)],
            [(0, 150), (0.18, 104), (0.36, 160), (0.62, 92), (0.86, 170), (d, 262)])[i % 2]
    f = curve(path, n) * (1 + 0.05 * np.sin(TAU * 6.5 * tl(n)))
    x = sum(a * glide(f * h, 0.4 * h) for h, a in ((1, 0.8), (2, 1.0), (3, 0.55), (4, 0.22), (5, 0.10)))
    rate = curve([(0, 17), (0.5, 21), (d, 12)], n)                     # the gurgle: it opens and closes
    gate = (0.5 + 0.5 * np.sin(TAU * np.cumsum(rate) / SR)) ** 1.6
    x *= 0.22 + 0.78 * gate
    x = filt(x, ("pk", 430, 1.4, 6.0), ("lp", 1300, 0.7))
    env = curve([(0, 0), (0.05, 0.75), (0.24, 1.0), (0.40, 0.45), (0.56, 1.0), (0.74, 0.35), (0.90, 0.8), (d - 0.06, 0.5), (d, 0)], n)
    x = x * env * 0.34
    t = 0.06
    while t < d - 0.10:                                                # bubbles
        m = ns(r.uniform(0.030, 0.055))
        b = math.exp(r.uniform(math.log(300), math.log(720)))
        put(x, fade(glide(b * np.linspace(1, 1.55, m)) * decay(m, 0.05, 0.003), 0.0, 0.004), t, r.uniform(0.10, 0.26))
        t += r.uniform(0.05, 0.13)
    m = ns(0.13)                                                       # the last word: "...hm?"
    put(x, glide(np.linspace(330, 610, m)) * np.sin(math.pi * np.linspace(0, 1, m)) ** 1.5, d - 0.16, 0.16)
    return fade(x, 0.012, 0.03)


@sound("desk", 2, -27.0)
def munch(r, i):
    """A bun with a sugar crust: one big bite, chewing, down it goes."""
    x = np.zeros(ns(1.35))
    m = ns(0.12)
    put(x, crackle(m, r, 1500, 2900, 0.6, curve([(0, 0.3), (0.02, 1.0), (0.12, 0.0)], m), 0.6), 0.0, 0.36)
    put(x, burst(ns(0.12), r, 560, 0.8, 0.07, 0.010), 0.01, 0.28)
    t = 0.27
    for g in (1.10, 0.98, 0.84, 0.66):
        put(x, _chew(r, 0.45), t, g)
        k = ns(0.05)
        put(x, crackle(k, r, 900, 2700, 0.6, np.linspace(1, 0, k), 0.7), t + 0.05, 0.22 * g)
        t += r.uniform(0.185, 0.215)
    m = ns(0.10)                                                       # swallowed
    put(x, glide(np.linspace(150, 290, m)) * np.sin(math.pi * np.linspace(0, 1, m)) ** 1.4, t + 0.03, 0.30)
    put(x, thump(ns(0.07), 210, 0.03), t + 0.12, 0.12)
    return fade(x, 0.0005, 0.04)


# --------------------------------------------------------------------------
# Wearing and making
# --------------------------------------------------------------------------
def _tape(r, d: float, f0: float, f1: float) -> np.ndarray:
    """Cloth tape coming off its roll in one pull."""
    m = ns(d)
    ir = modes(ns(0.02), [(1450, 0.6, 0.012), (2300, 0.8, 0.011), (3600, 0.7, 0.009), (5300, 0.35, 0.006)])
    y = ringing(stick(m, np.linspace(f0, f1, m), r, 0.28, 0.7), ir) * np.linspace(0.45, 1.0, m)
    y = saturate(y * 0.5, 1.6) + filt(white(m, r), ("bp", 2600, 0.6)) * 0.08 * np.linspace(0.4, 1.0, m)
    return fade(y, 0.004, 0.006)


@sound("body", 2, -29.0, pitch=0.04)
def wear(r, i):
    """Cloth over an arm, webbing through a buckle, click."""
    x = np.zeros(ns(0.86))
    put(x, _cloth(r, 0.30, 1500), 0.0, 0.85)
    m = ns(0.17)
    pull = ringing(stick(m, np.linspace(150, 260, m), r, 0.15, 0.4), modes(ns(0.03), [(1100, 0.8, 0.018), (1900, 0.7, 0.014), (3100, 0.4, 0.009)]))
    put(x, pull * np.sin(math.pi * np.linspace(0, 1, m) ** 1.3), 0.33, 0.20)
    t = r.uniform(0.53, 0.56)
    put(x, modes(ns(0.05), [(2350, 0.6, 0.014), (3700, 0.5, 0.010), (980, 0.7, 0.022)], 0.0002), t, 0.55)
    put(x, modes(ns(0.05), [(1900, 0.7, 0.016), (3150, 0.5, 0.010), (820, 0.8, 0.025)], 0.0002), t + 0.028, 0.58)
    put(x, burst(ns(0.09), r, 520, 0.8, 0.045, 0.003), t + 0.10, 0.45)
    return fade(x, 0.006, 0.04)


@sound("desk", 2, -27.0)
def craft(r, i):
    """Two pulls of tape, wood knocked together between them, a thumb pressing it flat."""
    x = np.zeros(ns(1.45))
    put(x, _tape(r, 0.30, 300, 520), 0.0, 0.62)
    f = r.uniform(300, 350)
    for t, g, k in ((0.40, 0.75, 1.0), (0.56, 1.0, 0.92)):
        put(x, board(ns(0.16), f * k, r, 0.065, 2000, 0.45), t, 0.44 * g)
    put(x, _tape(r, 0.25, 360, 640), 0.74, 0.60)
    put(x, burst(ns(0.03), r, 3000, 0.6, 0.010), 0.995, 0.45)          # torn off
    put(x, _cloth(r, 0.16, 1700), 1.06, 0.40)
    put(x, board(ns(0.14), f * 0.8, r, 0.055, 1300, 0.25), 1.24, 0.42)
    return small_room(fade(x, 0.002, 0.04), r, 0.05)


@sound("desk", 2, -26.0)
def made(r, i):
    """Two knuckles on something that holds: low, then a little higher."""
    x = np.zeros(ns(0.42))
    f = r.uniform(255, 275)
    for t, g, k in ((0.0, 0.70, 1.0), (0.105, 1.0, 4 / 3)):
        wood = modes(ns(0.26), [(f * k, 1.0, 0.16), (f * k * 2.02, 0.30, 0.09), (f * k * 3.9, 0.14, 0.04)], 0.0006)
        put(x, mixed(wood, board(ns(0.12), f * k, r, 0.05, 1700, 0.35) * 0.45), t, g)
    return small_room(fade(x, 0.0, 0.06), r, 0.07)


@sound("doors", 4, -18.0, pitch=0.05)
def hammer(r, i):
    """One blow on a nail in a plank, and the door behind it answers."""
    n = ns(0.50)
    x = thump(n, r.uniform(108, 124), 0.09, 0.5, 0.010) * 0.7 + board(n, r.uniform(205, 240), r, 0.09, 2600, 0.6)
    s = r.uniform(0.94, 1.08)
    x += modes(n, [(2640 * s, 0.7, 0.07), (3980 * s, 0.6, 0.055), (5650 * s, 0.4, 0.035), (7900 * s, 0.2, 0.02)], 0.0002) * 0.55
    e = np.zeros(n)
    put(e, burst(ns(0.005), r, 1500, 0.5, 0.004), 0.0)
    x += ringing(e, _frame(r, 0.10)) * 0.55
    put(x, board(ns(0.12), 330, r, 0.04, 1900, 0.3), r.uniform(0.045, 0.065), 0.16)
    return small_room(fade(x, 0.0, 0.08), r, 0.11, 0.36)


# --------------------------------------------------------------------------
# The clock on the can, a level, the gate
# --------------------------------------------------------------------------
@sound("gear", 2, -19.0, pitch=0.0)
def ring(r, i):
    """A wind-up alarm clock: a hammer between two bells, twenty strokes in exactly one second,
    so asking for it again every second makes one long ring. The can it is tied to rattles along."""
    x = np.zeros(ns(1.32))
    bells = []
    for f in (1815.0, 2090.0):
        bells.append(modes(ns(0.42), [(f, 0.9, 0.40), (f * 1.006, 0.45, 0.36), (f * 2.41, 0.65, 0.22), (f * 3.92, 0.40, 0.13), (f * 5.3, 0.20, 0.08)], 0.0002))
    tin = modes(ns(0.08), [(1390, 0.5, 0.04), (2210, 0.6, 0.05), (3370, 0.4, 0.04), (620, 0.6, 0.03)], 0.0003)
    for k in range(20):
        t = k * 0.05
        put(x, bells[k % 2], t, r.uniform(0.86, 1.0) * 0.30)
        put(x, burst(ns(0.006), r, 3400, 0.6, 0.004), t, 0.35)
        put(x, tin, t + 0.012, r.uniform(0.05, 0.16))
    return fade(filt(x, ("hp", 480, 0.7), ("lp", 9000, 0.7)), 0.0, 0.12)


@sound("desk", 1, -24.0, pitch=0.0)
def level(r, i):
    """The first three notes of the motif on the announcement chime, soft mallet."""
    x = np.zeros(ns(1.16))
    for t, m, d, g in ((0.0, 66, 0.50, 0.75), (0.15, 71, 0.60, 0.85), (0.30, 76, 0.86, 1.0)):
        put(x, mixed(chime(m, d, 1.0, wood=0.55), chime(m - 12, d * 0.8, 1.0, wood=0.9) * 0.30), t, g)
    return fade(x, 0.0, 0.10)


@sound("doors", 2, -9.5, pitch=0.03)
def gate_fall(r, i):
    """The school gate comes off: the chain bursts, one hinge screams, and all of it lands flat on the road."""
    n = ns(2.3)
    x = np.zeros(n)
    put(x, mixed(metal(ns(0.5), 310, r, 13, 0.30, 0.4), burst(ns(0.06), r, 2600, 0.5, 0.015) * 1.2, thump(ns(0.3), 74, 0.16)), 0.0, 0.62)
    e = np.zeros(ns(0.7))
    for t in np.sort(r.uniform(0.01, 0.45, 12)):          # links running out
        put(e, burst(ns(0.003), r, 4000, 0.5, 0.002), t, r.uniform(0.3, 1.0))
    put(x, ringing(e, metal(ns(0.2), 1450, r, 9, 0.09, 0.3)), 0.02, 0.40)
    put(x, _groan(r, 0.46, 150, 62), 0.10, 0.17)
    hit = r.uniform(0.54, 0.58)
    slab = mixed(thump(ns(1.2), 52, 0.55, 0.7, 0.03) * 1.2, metal(ns(1.7), r.uniform(82, 92), r, 15, 1.7, 0.35) * 1.7,
                 metal(ns(1.5), r.uniform(205, 230), r, 14, 1.3, 0.3) * 1.3, burst(ns(0.4), r, 520, 0.4, 0.10) * 1.4, burst(ns(0.1), r, 2200, 0.5, 0.03) * 0.9)
    put(x, slab, hit, 1.0)
    for t, g in ((r.uniform(0.20, 0.23), 0.62), (r.uniform(0.36, 0.40), 0.36), (r.uniform(0.47, 0.51), 0.20)):       # it rocks until it lies
        put(x, mixed(thump(ns(0.4), 58, 0.22), metal(ns(0.6), r.uniform(120, 170), r, 13, 0.42, 0.45), burst(ns(0.1), r, 900, 0.5, 0.03) * 0.5), hit + t, g)
    m = ns(0.8)
    put(x, crackle(m, r, 420, 1700, 0.5, curve([(0, 1.0), (0.15, 0.4), (0.8, 0.0)], m), 0.8), hit + 0.02, 0.45)     # grit off the road
    x = small_room(fade(x, 0.0, 0.45), r, 0.18, 0.8)
    return saturate(x / float(np.max(np.abs(x))), 1.8)
