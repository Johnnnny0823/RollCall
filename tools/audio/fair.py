"""The long pieces of version 0.4: the fair while it is still a fair, the band that rehearses behind it, and
three hundred people who want to be somewhere else.

The game never plays them as "scenes". It counts the people round the listener and mixes these beds by that
number, so they have to be even: nothing in them may stand out so far that one hears it come round again.
"""
from __future__ import annotations

import math

import numpy as np

import people
import street
import throats as h
import wild
from ambience import at_level, frames
from band import plate, snare, tom
from dsp import SR, TAU, curve, drift, fade, filt, hz, in_room, modes, ns, pan, put, rng, room_ir, saturate, tilted, white
from objects import _frame, board, burst, crackle, metal, thump
from voices import murmur


def _stretch(y: np.ndarray, k: float) -> np.ndarray:
    """The same take from a slightly longer or shorter throat."""
    return np.interp(np.arange(int(len(y) * k)) / k, np.arange(len(y)), y)


def _even(y: np.ndarray, to: float = 0.1) -> np.ndarray:
    return y * (to / (float(np.sqrt(np.mean(y ** 2))) + 1e-9))


# --------------------------------------------------------------------------
# The afternoon
# --------------------------------------------------------------------------
def fair() -> np.ndarray:
    """A thick, contented noise: a hundred people talking over each other, children, laughter, ladles and
    crates, somebody who advertises something three stalls further on, applause from the stage."""
    r = rng("fair")
    secs = 36.0
    n = frames(secs)
    dry, far = np.zeros((2, n)), np.zeros((2, n))
    x = murmur(n / SR, "fair", 34, 0.30, 2300)[:, :n]
    x = x / np.sqrt(np.mean(x ** 2)) * 0.10

    ha = [_even(wild.laugh(s, r)) for s in "fmfcmfcm"]
    for k in range(26):
        close = r.uniform() < 0.25
        put(dry if close else far, pan(_stretch(ha[k % len(ha)], r.uniform(0.92, 1.10)), r.uniform(-0.95, 0.95)), (k + r.uniform(-0.5, 0.5)) * secs / 26, r.uniform(0.35, 0.9), loop=True)
    small = [_even(wild.kids(r, i)) for i in (0, 1, 2, 3, 4)]
    for k in range(15):
        put(far if k % 4 else dry, pan(_stretch(small[k % 5], r.uniform(0.90, 1.12)), r.uniform(-0.9, 0.9)), (k + r.uniform(-0.4, 0.4)) * secs / 15, r.uniform(0.35, 0.8), loop=True)
    for at, i, p, g in ((2.5, 0, -0.75, 0.55), (13.0, 2, -0.75, 0.50), (20.5, 1, 0.8, 0.40), (29.5, 0, -0.75, 0.5)):
        put(far, pan(_even(wild.hawker(r, i)), p), at, g, loop=True)
    word = [h.shout("f" if i % 2 else "m", r) for i in range(6)]                                 # greeting each other across the lawn
    for k in range(9):
        put(far, pan(_even(word[k % 6]), r.uniform(-0.9, 0.9)), r.uniform(0, secs), r.uniform(0.25, 0.5), loop=True)

    feet = [filt(people._foot(r, "conc" if i % 2 else "grass", i % 3 == 0), ("hp", 120, 0.7)) for i in range(18)]
    for _ in range(30):                                                                          # strolling
        t, p, q = r.uniform(0, secs), r.uniform(-1, 1), r.uniform(-1, 1)
        beat, steps, g = r.uniform(0.50, 0.66), int(r.integers(6, 14)), r.uniform(0.3, 0.8)
        for k in range(steps):
            u = k / steps
            put(dry, pan(feet[int(r.integers(0, 18))], p + (q - p) * u), t + k * beat * r.uniform(0.96, 1.04), 0.22 * g * math.sin(math.pi * (u + 0.04)) ** 0.7, loop=True)
    for k in range(34):                                                                          # behind the counters
        at, p = r.uniform(0, secs), r.choice([-0.75, -0.4, 0.35, 0.8]) + r.uniform(-0.08, 0.08)
        what = k % 4
        if what == 0:                                                                            # a ladle on the rim of a pot, twice
            for j in range(2):
                put(far, pan(modes(ns(0.25), [(1240 * r.uniform(0.97, 1.03), 1.0, 0.12), (2950, 0.5, 0.07), (640, 0.4, 0.09)], 0.0004), p), at + 0.16 * j, 0.20, loop=True)
        elif what == 1:
            put(far, pan(board(ns(0.12), r.uniform(240, 520), r, 0.05, 1900, 0.3), p), at, 0.30, loop=True)
        elif what == 2:                                                                          # ice into a cup
            put(dry, pan(crackle(ns(0.35), r, 130, 3800, 0.9, np.linspace(1, 0.1, ns(0.35)), 0.7), p), at, 0.16, loop=True)
        else:
            put(far, pan(metal(ns(0.3), r.uniform(420, 800), r, 9, 0.12, 0.5), p), at, 0.16, loop=True)
    fry = filt(tilted(n, r, 0.0), ("bp", 4300, 0.5), loop=True) * np.clip(drift(n, r, 2.6, -0.35, 1.0, loop=True), 0, 1) ** 1.2
    dry += pan(fry, -0.42) * 0.022
    for at, long in ((9.0, 3.4), (26.0, 2.6)):                                                   # sixty pairs of hands
        m = ns(long)
        env = curve([(0, 0), (0.35, 1), (long * 0.55, 0.8), (long, 0)], m) ** 1.3
        for side in (-1.0, 1.0):
            clap = crackle(m, r, 330, 1350, 0.5, env, 0.8) + crackle(m, r, 260, 900, 0.6, env, 0.8) * 0.6
            put(far, pan(clap, 0.25 + 0.5 * side), at, 0.10, loop=True)

    x += in_room(filt(far, ("lp", 2900, 0.6), loop=True), room_ir(1.2, r, bright=0.28, pre=0.03, early=7, size=0.12), 0.34, loop=True) * 0.85
    x += filt(dry, ("lp", 6000, 0.6), loop=True) * 0.62
    return at_level(filt(x, ("hp", 130, 0.7), loop=True), -24.5, -6.0)


# --------------------------------------------------------------------------
# The marching band
# --------------------------------------------------------------------------
BPM = 112.0
BEAT = 60.0 / BPM
# the motif of the game as a march: bar, beat, midi, beats
TUNE = (
    (0, 0, 66, 1), (0, 1, 71, 1), (0, 2, 76, 1.5), (0, 3.5, 74, 0.5), (1, 0, 74, 1), (1, 1, 73, .5), (1, 1.5, 71, .5), (1, 2, 69, 2),
    (2, 0, 67, 1), (2, 1, 71, 1), (2, 2, 74, 1.5), (2, 3.5, 73, 0.5), (3, 0, 71, 1.5), (3, 1.5, 69, .5), (3, 2, 66, 2),
    (4, 0, 66, 1), (4, 1, 71, 1), (4, 2, 76, 1.5), (4, 3.5, 74, 0.5), (5, 0, 74, 1), (5, 1, 76, .5), (5, 1.5, 78, .5), (5, 2, 79, 2),
    (6, 0, 78, 1), (6, 1, 76, .5), (6, 1.5, 74, .5), (6, 2, 73, 1),                              # here two of them are lost
)
AGAIN = (
    (12, 0, 66, 1), (12, 1, 71, 1), (12, 2, 76, 1.5), (12, 3.5, 74, 0.5), (13, 0, 74, 1), (13, 1, 76, .5), (13, 1.5, 78, .5), (13, 2, 79, 1.5), (13, 3.5, 78, .5),
    (14, 0, 76, 1), (14, 1, 74, .5), (14, 1.5, 73, .5), (14, 2, 71, 1), (14, 3, 73, 1), (15, 0, 74, 2.6),
)
BASS = {0: (47, 54), 1: (50, 45), 2: (43, 50), 3: (47, 42), 4: (47, 54), 5: (50, 45), 6: (42, 49), 12: (47, 54), 13: (50, 45), 14: (43, 45), 15: (50, 45)}
HARM = {0: (59, 62), 1: (57, 62), 2: (59, 62), 3: (59, 62), 4: (59, 62), 5: (57, 62), 6: (58, 61), 12: (59, 62), 13: (57, 62), 14: (59, 61), 15: (57, 62)}


def brass(midi: float, d: float, vel: float, r, bright: float = 1.0) -> np.ndarray:
    """A student on a trumpet: the note is approached from below, opens, and is let go a little early."""
    d = max(0.12, d * r.uniform(0.80, 0.93))
    n = ns(d + 0.09)
    f0 = hz(midi + r.normal(0, 0.09))
    f = f0 * (1 - 0.035 * np.exp(-np.arange(n) / SR / 0.028)) * (1 + 0.0055 * np.sin(TAU * r.uniform(4.6, 5.6) * np.arange(n) / SR) * np.clip((np.arange(n) / SR - 0.22) / 0.2, 0, 1))
    env = curve([(0, 0), (0.035, 0.85), (0.09, 1.0), (d * 0.8, 0.82), (d, 0.6), (d + 0.09, 0)], n)
    ph = TAU * np.cumsum(f) / SR
    x = np.zeros(n)
    for k in range(1, 15):
        if k * f0 > 8500:
            break
        x += np.sin(k * ph + 0.4 * k * k) * k ** -(0.75) * np.exp(-(k - 1) * (0.42 - 0.24 * env * vel * bright))
    x[:ns(0.03)] += filt(white(ns(0.03), r), ("bp", 1900, 0.8)) * np.linspace(0.3, 0, ns(0.03))
    return x * env * vel * 0.3


def parade() -> np.ndarray:
    """Sixteen bars of a rehearsal on the far side of the stadium. They play the eight bars they know, two
    get lost, it falls apart, a whistle, some laughter, four clicks, and once more from the top. Mono: the
    game puts it where the band stands."""
    r = rng("parade")
    secs = 64 * BEAT
    n = int(round(secs * SR))
    horns, drums = np.zeros(n), np.zeros(n)

    def at(bar: float, beat: float) -> float:
        return (bar * 4 + beat) * BEAT

    late = [r.normal(0, 0.012) for _ in range(4)]
    for who in range(4):                                                 # four trumpets, never quite one
        for bar, beat, midi, long in TUNE + AGAIN:
            t = at(bar, beat) + late[who] + r.normal(0, 0.014)
            if bar == 6 and who >= 2:                                    # these two are one beat behind, and notice
                t += BEAT * (0.5 if who == 2 else 1.0)
            put(horns, brass(midi, long * BEAT, r.uniform(0.75, 1.0), r), t % secs, 0.55, loop=True)
        if who == 1:                                                     # one plays on alone
            for k, midi in enumerate((71, 69)):
                put(horns, brass(midi, BEAT * 0.9, 0.6, r), at(7, k * 1.1), 0.5, loop=True)
    for bar, (a, b) in HARM.items():
        for beat in (0, 1, 2, 3):
            for m in (a, b):
                put(horns, brass(m, BEAT * 0.62, 0.62, r, 0.7), (at(bar, beat) + r.normal(0, 0.012)) % secs, 0.42 if bar != 6 or beat < 2 else 0.2, loop=True)
    for bar, (a, b) in BASS.items():
        for beat, m in ((0, a), (2, b)):
            put(horns, brass(m - 12, BEAT * 0.9, 0.9, r, 0.45), (at(bar, beat) + r.normal(0, 0.01)) % secs, 0.75, loop=True)

    big = tom(58.0, 1.0, r)
    cadence = ((0, .9), (.75, .4), (1, .75), (1.5, .4), (1.75, .4), (2, .9), (2.5, .45), (2.75, .45), (3, .75), (3.25, .35), (3.5, .5), (3.75, .4))
    for bar in list(range(0, 7)) + list(range(12, 16)):
        for beat, g in cadence:
            if bar == 6 and beat > 2.6:
                break
            put(drums, snare(g, r), (at(bar, beat) + r.normal(0, 0.006)) % secs, 0.42, loop=True)
        for beat in (0, 1, 2, 3):
            if bar == 6 and beat > 2:
                break
            put(drums, big, (at(bar, beat) + r.normal(0, 0.007)) % secs, 0.75 if beat % 2 == 0 else 0.5, loop=True)
        if bar % 2 == 1:
            put(drums, plate("crash", r) * 0.5, at(bar, 2), 0.22, loop=True)
    put(drums, snare(0.5, r), at(7, 0.6), 0.4, loop=True)                # the last drummer
    k = ns(0.55)                                                         # a whistle, twice
    trill = np.sin(TAU * np.cumsum(2650 * (1 + 0.018 * np.sign(np.sin(TAU * 31 * np.arange(k) / SR)))) / SR) + filt(white(k, r), ("bp", 2700, 2.0)) * 0.5
    put(horns, trill * curve([(0, 0), (0.02, 1), (0.5, 0.9), (0.55, 0)], k), at(7, 3), 0.20, loop=True)
    put(horns, trill[:ns(0.22)] * curve([(0, 0), (0.02, 1), (0.20, 1), (0.22, 0)], ns(0.22)), at(8, 0.6), 0.20, loop=True)
    for t, s in ((at(8, 1.2), "f"), (at(8, 2.8), "m"), (at(9, 2.0), "f")):
        put(horns, _even(wild.laugh(s, r)), t, 0.80, loop=True)
    for i in range(5):                                                   # somebody explains it, somebody tries the bar again
        put(horns, h.talk("m", r, [["a", "o"], ["e"], ["o", "@"], ["a"], ["i", "e"]][i], 0.16 + 0.04 * (i % 2), 1.1, 0.7, 0.04, "", 0.2), at(9, 0.2) + 0.24 * i, 0.75, loop=True)
    for beat, midi in ((0, 73), (0.5, 74), (1.0, 76), (2.0, 73)):
        put(horns, brass(midi, BEAT * 0.45, 0.45, r), at(10, beat), 0.4, loop=True)
    for beat in range(4):                                                # sticks
        put(drums, modes(ns(0.06), [(1850, 1.0, 0.02), (2900, 0.6, 0.014)], 0.0002), at(11, beat), 0.8, loop=True)

    x = filt(horns, ("pk", 1200, 0.8, 3.0), loop=True) + drums * 0.8
    x = filt(x, ("hp", 70, 0.7), ("lp", 2600, 0.6), ("lp", 3800, 0.6), loop=True)                # a field and a grandstand away
    x = in_room(x, room_ir(1.9, r, bright=0.22, pre=0.09, early=6, size=0.30), 0.42, loop=True).mean(axis=0)
    return at_level(x, -26.0, -6.0)


# --------------------------------------------------------------------------
# Everybody
# --------------------------------------------------------------------------
def stampede() -> np.ndarray:
    """What "panic" is a corner of. So many soles that they are one sound, which comes in waves; above it
    shouting that answers nothing, names, children, somebody who only breathes, things that are run over."""
    r = rng("stampede")
    secs = 28.0
    n = frames(secs)
    near, far, dust = np.zeros((2, n)), np.zeros((2, n)), np.zeros(n)
    feet = [filt(people._foot(r, ("conc", "tile", "conc", "grass")[i % 4], False), ("hp", 135, 0.7)) for i in range(32)]
    waves = (1.5, 8.0, 13.5, 21.0)
    for j in range(230):
        t = r.uniform(0, secs) if j % 3 == 0 else waves[j % 4] + r.gamma(2.2, 1.0)
        life = r.uniform(2.5, 6.0)
        beat = 1.0 / r.uniform(3.0, 4.2)
        a, b = r.uniform(-1, 1), r.uniform(-1, 1)
        g = r.uniform(0.4, 1.0) ** 1.5
        close = r.uniform() < 0.30
        u, k = 0.0, 0.0
        while k < life:
            u = k / life
            s = g * math.sin(math.pi * min(1.0, u + 0.02)) ** 0.8 * r.uniform(0.55, 1.0)
            put(near if close else far, pan(feet[int(r.integers(0, 32))], a + (b - a) * u), t + k, s * (0.62 if close else 0.42), loop=True)
            dust[ns(t + k) % n] += s
            k += beat * r.uniform(0.86, 1.16)
    w = np.hanning(ns(0.7))
    size = 1 << 21
    thick = np.fft.irfft(np.fft.rfft(np.pad(dust, (0, size - n))) * np.fft.rfft(np.pad(w, (0, size - len(w)))), size)
    thick[:len(w)] += thick[n:n + len(w)]                                # round the circle
    thick = np.roll(thick[:n], -len(w) // 2)
    thick = thick / thick.max()
    ground = filt(tilted(n, r, 3.0, 45.0), ("hp", 55, 0.7), ("lp", 190, 0.7), loop=True) * thick

    shouts = [_even(h.shout("f" if i % 2 else "m", r)) for i in range(16)]
    for j in range(84):
        put(far if r.uniform() < 0.78 else near, pan(_stretch(shouts[j % 16], r.uniform(0.93, 1.08)), r.uniform(-0.95, 0.95)), (j + r.uniform(-1.3, 1.3)) * secs / 84, r.uniform(0.35, 1.15), loop=True)
    broken = []                                                          # half a sentence, stopped by somebody's elbow
    for i in range(10):
        y = np.zeros(ns(0.9))
        t = 0.0
        for _ in range(int(r.integers(2, 5))):
            d = r.uniform(0.08, 0.15)
            put(y, h.talk("f" if i % 2 else "m", r, [str(r.choice(["a", "e", "o", "i", "@"]))], d, r.uniform(1.05, 1.3), 0.85, r.uniform(-0.05, 0.12), str(r.choice(["m", "h", "y", ""])), 0.35), t, r.uniform(0.7, 1.0))
            t += d + 0.01
        broken.append(_even(fade(y[:ns(t)], 0.002, 0.006)))
    for j in range(46):
        put(near if j % 3 == 0 else far, pan(broken[j % 10], r.uniform(-0.9, 0.9)), r.uniform(0, secs), r.uniform(0.3, 0.75), loop=True)
    for j, s in enumerate("fmfmfmf"):
        put(far, pan(_even(wild.calling(s, r)), (-0.8, 0.6, 0.1, -0.4, 0.85, -0.1, 0.4)[j]), (j + r.uniform(-0.2, 0.2)) * secs / 7, r.uniform(0.45, 0.7), loop=True)
    for at, sex, how in ((2.4, "f", "short"), (6.1, "m", "short"), (9.9, "f", "long"), (14.2, "f", "short"), (18.0, "m", "long"), (22.3, "f", "short"), (25.4, "f", "long")):
        put(far, pan(_even(h.scream(sex, how, r)), r.uniform(-0.9, 0.9)), at, r.uniform(0.35, 0.6), loop=True)
    for at, p in ((4.4, 0.5), (12.1, -0.7), (19.6, 0.2), (26.2, -0.3)):  # a child that has lost somebody
        put(far, pan(_even(h.sob("c", r)), p), at, 0.55, loop=True)
    for j in range(9):
        put(near, pan(_even(h.panting("f" if j % 2 else "m", r)), r.uniform(-0.7, 0.7)), r.uniform(0, secs), 0.32, loop=True)
    for j in range(12):                                                  # stools, a barrier, crates, a pane
        at, p = r.uniform(0, secs), r.uniform(-0.85, 0.85)
        put(near, pan(board(ns(0.2), r.uniform(140, 280), r, 0.09, 1500, 0.4), p), at, 0.55, loop=True)
        put(far, pan(metal(ns(0.6), r.uniform(230, 560), r, 11, 0.32, 0.5), p), at + r.uniform(0.02, 0.10), 0.45, loop=True)
        if j % 4 == 0:
            put(far, pan(crackle(ns(0.5), r, 500, 4200, 0.6, np.linspace(1, 0, ns(0.5)) ** 2, 0.8), p), at + 0.1, 0.40, loop=True)
    for j in range(5):                                                   # somebody goes down among them
        put(near, pan(_even(street.trip(r, j % 4)), r.uniform(-0.8, 0.8)), (j + r.uniform(0.1, 0.9)) * secs / 5, 0.45, loop=True)

    x = in_room(filt(far, ("lp", 2500, 0.6), loop=True), room_ir(1.6, r, bright=0.3, pre=0.04, early=7, size=0.15), 0.36, loop=True)
    x += filt(near, ("lp", 6500, 0.6), loop=True) * 0.55
    x = x / np.sqrt(np.mean(x ** 2)) * 0.1 + pan(ground / np.sqrt(np.mean(ground ** 2)) * 0.045, 0.0)
    return at_level(filt(x, ("hp", 60, 0.7), loop=True), -20.0, -5.0)


PIECES = {
    # name: (maker, Ogg quality, loops)
    "fair": (fair, 4.0, True), "parade": (parade, 4.0, True), "stampede": (stampede, 4.0, True),
}
