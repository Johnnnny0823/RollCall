"""Feet, bodies and throats: everything somebody's body does, plus the menu sounds."""
from __future__ import annotations

import math

import numpy as np

import tunes
import voices as v
from dsp import SR, decay, fade, filt, glide, modes, ns, put, white
from objects import board, burst, crackle, mixed, small_room, sound, swish, thump

# --------------------------------------------------------------------------
# Feet. Two parts per step: the heel says how heavy, the ball of the foot says on what.
# --------------------------------------------------------------------------
FLOORS = {
    #        thump Hz, weight, heel band, amount, toe band, amount, grit
    "tile": (148, 0.50, 2100, 0.62, 1700, 0.30, 0.00),
    "conc": (118, 0.60, 1250, 0.52, 1100, 0.26, 0.16),
    "track": (96, 0.48, 640, 0.95, 760, 0.50, 0.05),
    "grass": (78, 0.36, 700, 0.16, 900, 0.14, 0.00),
    "wood": (108, 0.26, 1150, 0.55, 900, 0.26, 0.00),
    "wet": (116, 0.45, 1350, 0.40, 1300, 0.24, 0.05),
}


def _foot(r, floor: str, soft: bool) -> np.ndarray:
    f, weight, hb, ha, tb, ta, grit = FLOORS[floor]
    n = ns(0.34)
    x = np.zeros(n)
    gap = r.uniform(0.10, 0.14) if soft else r.uniform(0.072, 0.100)
    rise = 0.007 if soft else 0.0006
    heel = 0.55 if soft else 1.0
    f *= r.uniform(0.94, 1.06)
    put(x, thump(ns(0.13), f, 0.060) * weight * heel, 0.0)
    put(x, burst(ns(0.07), r, hb * r.uniform(0.9, 1.1), 0.7, 0.026, rise) * ha * heel, 0.0)
    put(x, burst(ns(0.10), r, tb * r.uniform(0.9, 1.1), 0.6, 0.050 if not soft else 0.075, 0.006), gap, ta * (1.0 if not soft else 1.3))
    put(x, thump(ns(0.09), f * 1.25, 0.035) * weight * 0.35, gap)
    if grit:
        env = np.interp(np.arange(n) / SR, [0, 0.01, gap, gap + 0.03, gap + 0.12], [0.8, 0.5, 0.4, 1.0, 0.0])
        x += crackle(n, r, 700, 4000, 0.6, env, 0.7) * grit
    if floor == "tile":
        put(x, modes(ns(0.02), [(2900, 0.5, 0.010), (4700, 0.25, 0.006)], 0.0002), 0.0, 0.16 * heel)
    elif floor == "grass":
        env = np.interp(np.arange(n) / SR, [0, 0.02, 0.07, gap, gap + 0.03, gap + 0.14], [0.2, 1.0, 0.35, 0.4, 0.9, 0.0])
        x += crackle(n, r, 3600, 3000, 0.45, env, 0.5) * 0.34
    elif floor == "wood":
        for at, g in ((0.0, 1.0), (gap, 0.45)):
            put(x, modes(ns(0.2), [(124, 0.42, 0.12), (186, 0.45, 0.11), (282, 0.55, 0.09), (431, 0.42, 0.07), (705, 0.24, 0.045), (1120, 0.10, 0.03)], 0.0012), at, 0.55 * g * heel)
        if r.uniform() < 0.4:                              # a stage plank
            m = ns(0.07)
            put(x, glide(np.linspace(390, 470, m) * r.uniform(0.9, 1.1)) * np.sin(math.pi * np.linspace(0, 1, m)) ** 2, gap + 0.03, 0.035)
    elif floor == "wet":
        env = np.interp(np.arange(n) / SR, [0, 0.006, 0.05, gap, gap + 0.02, gap + 0.15], [0, 1.0, 0.35, 0.3, 0.55, 0.0])
        x += filt(white(n, r), ("bp", 2700, 0.45)) * env * 0.26
        for _ in range(9):
            put(x, _bubble(r, math.exp(r.uniform(math.log(800), math.log(3200)))), r.uniform(0.005, gap + 0.10), r.uniform(0.05, 0.16))
    if soft:
        x = filt(x, ("lp", 2300, 0.7))
    x = fade(x, 0.0004, 0.06)
    return small_room(x, r, 0.10 if floor == "tile" else 0.05)


def _bubble(r, f: float) -> np.ndarray:
    m = ns(r.uniform(0.018, 0.035))
    return fade(glide(f * np.linspace(1, 1.25, m)) * decay(m, 0.03, 0.001), 0.0, 0.003)


def _floors(name: str, soft: bool, takes: int, level: float) -> None:
    def make(r, i, floor=name):
        return _foot(r, floor, soft)
    make.__name__ = ("soft_" if soft else "step_") + name
    sound("steps", takes, level, pitch=0.06)(make)


for _name, _level in (("tile", -30.0), ("conc", -30.5), ("track", -31.5), ("grass", -32.0), ("wood", -29.5), ("wet", -29.0)):
    _floors(_name, False, 5, _level)
    _floors(_name, True, 4, _level - 9.0)


@sound("steps", 5, -34.0, pitch=0.08)
def shuffle(r, i):
    """An infected foot: dragged first, then put down as if it belonged to somebody else."""
    d = r.uniform(0.16, 0.26)
    n = ns(d + 0.20)
    m = ns(d)
    x = np.zeros(n)
    u = np.linspace(0, 1, m)
    drag = filt(white(m, r), ("bp", r.uniform(750, 1050), 0.6)) * (0.35 + 0.65 * u) * np.sin(math.pi * u ** 1.4) ** 0.8
    put(x, drag * (1 + 0.5 * filt(white(m, r), ("lp", 40, 0.7)) * 10), 0.0, 0.42)
    put(x, thump(ns(0.16), r.uniform(96, 118), 0.075) * 0.8 + burst(ns(0.16), r, 950, 0.6, 0.035), d * r.uniform(0.86, 0.98), 0.85)
    return small_room(fade(x, 0.005, 0.05), r, 0.07)


# --------------------------------------------------------------------------
# Bodies
# --------------------------------------------------------------------------
def _cloth(r, d: float, f: float = 1900.0) -> np.ndarray:
    n = ns(d)
    u = np.linspace(0, 1, n)
    return crackle(n, r, 2300, f, 0.5, np.sin(math.pi * u ** 0.7) ** 1.5, 0.45) * 0.6


@sound("body", 4, -25.0, pitch=0.07)
def whoosh(r, i):
    """Both arms, all the weight behind them."""
    d = r.uniform(0.21, 0.26)
    x = np.zeros(ns(d + 0.06))
    put(x, swish(ns(d), r, [(0, 260), (d * 0.45, r.uniform(1000, 1250)), (d, 420)], 1.3, 0.9), 0.0, 0.8)
    put(x, _cloth(r, 0.14), 0.02, 0.30)
    return fade(x, 0.003, 0.03)


@sound("body", 4, -18.0, pitch=0.06)
def shove_hit(r, i):
    """Palms into a chest."""
    n = ns(0.34)
    x = thump(n, r.uniform(82, 96), 0.13, 0.7, 0.012) * 1.1
    x += burst(n, r, r.uniform(620, 760), 0.6, 0.050) * 1.3 + burst(n, r, 1900, 0.7, 0.018) * 0.8
    put(x, burst(ns(0.05), r, 1100, 0.6, 0.02), r.uniform(0.010, 0.018), 0.4)
    put(x, _cloth(r, 0.18), 0.03, 0.30)
    return fade(x, 0.0, 0.05)


@sound("body", 4, -20.0, pitch=0.06)
def thud(r, i):
    """A body into a wall or a table: heavy first, then the wall answers."""
    n = ns(0.52)
    x = thump(n, r.uniform(60, 72), 0.22, 0.6, 0.016) * 1.0 + burst(n, r, 430, 0.6, 0.07) * 1.3
    x += board(n, r.uniform(185, 235), r, 0.12, 1300, 0.4) * 0.65
    put(x, thump(ns(0.2), 88, 0.10) + burst(ns(0.2), r, 520, 0.6, 0.05), r.uniform(0.07, 0.12), 0.40)
    put(x, _cloth(r, 0.24, 1500), 0.08, 0.22)
    return small_room(fade(x, 0.0, 0.08), r, 0.10)


@sound("body", 4, -36.0, pitch=0.08)
def cloth(r, i):
    return fade(_cloth(r, r.uniform(0.20, 0.32), r.uniform(1500, 2300)), 0.008, 0.05)


@sound("body", 3, -28.0, pitch=0.07)
def throw(r, i):
    d = r.uniform(0.16, 0.20)
    x = np.zeros(ns(d + 0.05))
    put(x, swish(ns(d), r, [(0, 500), (d * 0.5, 2100), (d, 900)], 1.6, 0.8), 0.0, 0.9)
    put(x, _cloth(r, 0.10), 0.0, 0.25)
    return fade(x, 0.002, 0.02)


@sound("body", 4, -21.0, pitch=0.05)
def can_land(r, i):
    """A dented drink can on a hard floor: five or six bounces, each sooner than the last, then it rolls."""
    n = ns(1.35)
    x = np.zeros(n)
    tune = r.uniform(0.94, 1.06)
    t, gap, g = 0.0, r.uniform(0.20, 0.27), 1.0
    for _ in range(r.integers(5, 8)):
        s = r.uniform(0.95, 1.07) * tune
        y = modes(ns(0.22), [(1390 * s, 0.6, 0.10), (2210 * s, 0.9, 0.14), (3370 * s, 0.7, 0.11), (4720 * s, 0.45, 0.08), (6480 * s, 0.3, 0.05), (620 * s, 0.4, 0.04)], 0.0002)
        y[:200] += white(200, r) * np.linspace(0.6, 0, 200)
        put(x, y, t, g)
        t += gap
        gap *= r.uniform(0.58, 0.70)
        g *= r.uniform(0.52, 0.66)
    m = n - ns(t)
    if m > ns(0.2):                                       # rolling to a stop
        u = np.linspace(0, 1, m)
        roll = np.zeros(m)
        q = 0.0
        while q < m / SR - 0.02:
            put(roll, modes(ns(0.05), [(1450 * tune, 0.7, 0.03), (2300 * tune, 0.5, 0.025), (3500 * tune, 0.3, 0.015)], 0.0004), q, r.uniform(0.3, 1.0))
            q += r.uniform(0.02, 0.045)
        put(x, roll * (1 - u) ** 1.6, t, 0.085)
    return small_room(fade(x, 0.0, 0.08), r, 0.10)


@sound("body", 2, -32.0)
def empty_hand(r, i):
    """Patting a pocket that has no can in it."""
    x = np.zeros(ns(0.34))
    for t in (0.0, r.uniform(0.12, 0.15)):
        put(x, mixed(burst(ns(0.08), r, 700, 0.6, 0.035, 0.002), _cloth(r, 0.10) * 0.4), t, r.uniform(0.8, 1.0))
    return fade(x, 0.001, 0.04)


@sound("body", 3, -19.0, pitch=0.05)
def hurt(r, i):
    """Hit: the blow, and the breath it costs. No scream."""
    x = np.zeros(ns(0.62))
    put(x, mixed(thump(ns(0.25), 92, 0.11, 0.6, 0.012), burst(ns(0.12), r, 760, 0.6, 0.04) * 0.8), 0.0, 0.55)
    put(x, v.hurt(r), 0.045, 0.55)
    return fade(x, 0.0, 0.05)


@sound("body", 1, -18.0, pitch=0.0)
def down(r, i):
    """Knees, then the rest."""
    x = np.zeros(ns(1.9))
    put(x, v.hurt(r), 0.0, 0.55)
    put(x, mixed(thump(ns(0.3), 84, 0.15), burst(ns(0.2), r, 480, 0.6, 0.05) * 0.8), 0.34, 0.75)
    put(x, _cloth(r, 0.35, 1400), 0.36, 0.30)
    put(x, mixed(thump(ns(0.4), 62, 0.22), burst(ns(0.3), r, 340, 0.7, 0.08) * 0.9), 0.66, 1.0)
    put(x, v.breath(r, False), 0.98, 0.20)
    return fade(x, 0.0, 0.25)


@sound("body", 3, -32.0, pitch=0.05)
def breath_in(r, i):
    return v.breath(r, True)


@sound("body", 3, -33.0, pitch=0.05)
def breath_out(r, i):
    return v.breath(r, False)


@sound("body", 2, -21.0, pitch=0.03)
def call(r, i):
    return v.call(r)


@sound("body", 2, -30.0, pitch=0.03)
def whisper(r, i):
    return v.psst(r)


# --------------------------------------------------------------------------
# The infected
# --------------------------------------------------------------------------
@sound("sick", 6, -32.0, pitch=0.10)
def sick_idle(r, i):
    return v.sick_idle(r)


@sound("sick", 4, -25.0, pitch=0.07)
def sick_alert(r, i):
    return v.sick_alert(r)


@sound("sick", 4, -16.5, pitch=0.05)
def growl(r, i):
    return v.sick_growl(r)


@sound("sick", 5, -23.5, pitch=0.08)
def sick_chase(r, i):
    return v.sick_chase(r)


@sound("sick", 3, -20.0, pitch=0.04)
def windup(r, i):
    return v.sick_windup(r)


@sound("sick", 4, -16.0, pitch=0.06)
def lunge(r, i):
    return v.sick_lunge(r)


@sound("sick", 3, -22.0, pitch=0.07)
def stagger(r, i):
    return v.sick_stagger(r)


@sound("sick", 3, -27.0, pitch=0.06)
def tired(r, i):
    return v.sick_tired(r)


# --------------------------------------------------------------------------
# Speech without words, radio
# --------------------------------------------------------------------------
def _blips(who: str, takes: int, level: float) -> None:
    def make(r, i):
        x = v.syllable(who, i, r)
        return v.through_pa(x, r) if who == "pa" else x
    make.__name__ = "talk_" + who
    sound("voice", takes, level, pitch=0.03)(make)


for _who, _takes, _level in (("cen", 8, -26.0), ("you", 8, -25.5), ("man", 8, -26.5), ("player", 6, -28.0), ("pa", 8, -24.0)):
    _blips(_who, _takes, _level)


def _gasps(who: str) -> None:
    def make(r, i):
        return v.gasp(who, r)
    make.__name__ = "gasp_" + who
    sound("voice", 2, -20.5, pitch=0.03)(make)


def _yeses(who: str) -> None:
    def make(r, i):
        return v.hum(who, r, i == 1)
    make.__name__ = "yes_" + who
    sound("voice", 2, -28.0, pitch=0.03)(make)


for _who in ("cen", "you", "man"):
    _gasps(_who)
    _yeses(_who)


@sound("voice", 2, -31.0, pitch=0.02)
def radio_in(r, i):
    return v.squelch(r, True)


@sound("voice", 2, -31.0, pitch=0.02)
def radio_out(r, i):
    return v.squelch(r, False)


# --------------------------------------------------------------------------
# Menus
# --------------------------------------------------------------------------
@sound("desk", 1, -35.0, pitch=0.0)
def ui_move(r, i):
    return tunes.ui_note("move")


@sound("desk", 1, -28.0, pitch=0.0)
def ui_ok(r, i):
    return tunes.ui_note("ok")


@sound("desk", 1, -29.0, pitch=0.0)
def ui_back(r, i):
    return tunes.ui_note("back")


@sound("desk", 1, -29.0, pitch=0.0)
def ui_no(r, i):
    return tunes.ui_note("no")


