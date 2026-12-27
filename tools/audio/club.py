"""Version 0.6: what the clubs leave behind. A small loud box, a megaphone, a flash of paper; and the starting gun."""
from __future__ import annotations

import numpy as np

from dsp import curve, drift, filt, glide, ns, put, saturate, tl, white
from street import burst, mixed, place, soft, thump

TAU = 2 * np.pi
BAR = 60.0 / 128.0 * 4


@soft("club", 4, -16.5, pitch=0.0)
def beat(r, i):
    """One bar out of the dance club's box: four kicks, a clap on two and four, hats between, a bass that answers. Four bars, then again."""
    x = np.zeros(ns(BAR + 0.25))
    q = BAR / 4
    for k in range(4):
        put(x, thump(ns(0.22), 122, 0.10), k * q, 1.0)
        put(x, filt(white(ns(0.05), r), ("hp", 6200, 0.7)) * np.linspace(1, 0, ns(0.05)) ** 3, k * q + q / 2, 0.22)
        if k % 2:
            put(x, burst(ns(0.12), r, 1700, 0.6, 0.05), k * q, 0.75)
    for step, note in zip((0.5, 1.5, 2.5, 2.75, 3.5), ((45, 45, 48, 50, 52), (45, 45, 52, 50, 48), (41, 41, 45, 48, 50), (43, 43, 47, 50, 55))[i % 4]):
        n = ns(0.17)
        f = 440.0 * 2 ** ((note - 69) / 12)
        t = tl(n)
        put(x, np.sign(np.sin(TAU * f * t)) * 0.5 * np.exp(-t * 11) + np.sin(TAU * 2 * f * t) * 0.4 * np.exp(-t * 8), step * q, 0.42)
    x = filt(saturate(x, 1.8), ("hp", 95, 0.8), ("pk", 1500, 1.2, 3.0), ("lp", 7200, 0.7))
    return place(x, r, 0.6, 0.12, 0.3, 0.05, 0.12, 0.2)


@soft("club", 3, -16.5, pitch=0.03)
def mega(r, i):
    """Hey, over here: two syllables through a tin horn, with the switch before and after."""
    x = np.zeros(ns(1.25))
    put(x, burst(ns(0.02), r, 1900, 0.5, 0.008), 0.0, 0.6)
    for at, d, a, b in ((0.10, 0.24, 250, 330), (0.42, 0.52, 345, 262)):
        n = ns(d)
        f = np.linspace(a, b, n) * (1.0 + 0.012 * np.sin(TAU * 6 * tl(n))) * (1.0 + 0.02 * i)
        v = sum(glide(f * k, 0.3 * k) / k ** 0.75 for k in range(1, 13)) + 0.15 * white(n, r)
        v = filt(v, ("pk", 760, 2.4, 10.0), ("pk", 1650, 3.0, 11.0), ("hp", 480, 0.8), ("lp", 3300, 0.8))
        put(x, v * curve([(0, 0), (0.03, 1), (d * 0.7, 0.9), (d, 0)], n), at, 0.5)
    put(x, burst(ns(0.02), r, 1500, 0.5, 0.008), 1.05, 0.5)
    return place(saturate(x, 2.6), r, 1.3, 0.24, 0.3, 0.08, 0.2, 0.4)


@soft("club", 2, -17.0, pitch=0.03)
def flash(r, i):
    """Paper that is gone in one breath: a soft whump, then fine crackling."""
    n = ns(0.7)
    x = filt(white(n, r), ("bp", 900, 0.6)) * curve([(0, 0), (0.02, 1), (0.10, 0.55), (0.7, 0)], n) ** 2
    put(x, thump(ns(0.25), 95, 0.11), 0.0, 0.8)
    x += filt(white(n, r), ("hp", 4200, 0.7)) * (drift(n, r, 0.004, 0, 1) > 0.8) * curve([(0, 0), (0.05, 0.6), (0.7, 0)], n) * 0.6
    return place(mixed(x), r, 0.8, 0.16, 0.3, 0.05, 0.15, 0.3)


@soft("club", 3, -19.0, pitch=0.02)
def fan(r, i):
    """Two seconds of a dozen small fans in racks, swelling in and out so that one can follow another without a seam."""
    n = ns(2.3)
    t = tl(n)
    x = filt(white(n, r), ("bp", 620, 0.5)) * 0.9 + filt(white(n, r), ("bp", 2300, 0.8)) * 0.35
    for f, g in ((118, 0.30), (236, 0.22), (331 + 4 * i, 0.12), (708, 0.06)):
        x += np.sin(TAU * f * t + 0.4 * np.sin(TAU * 0.7 * t)) * g
    return place(filt(x, ("hp", 90, 0.7)) * curve([(0, 0), (0.6, 1), (1.7, 1), (2.3, 0)], n), r, 0.9, 0.1, 0.3, 0.05, 0.12, 0.2)


@soft("club", 1, -17.0, pitch=0.0)
def net_on(r, i):
    """A plug, a relay, and everything in the rack winds up."""
    n = ns(1.4)
    x = np.zeros(n)
    put(x, burst(ns(0.03), r, 1600, 0.6, 0.012), 0.0, 0.8)
    put(x, burst(ns(0.02), r, 2600, 0.6, 0.008), 0.16, 0.6)
    f = curve([(0, 40), (0.2, 60), (1.4, 420)], n)
    x += glide(f, 0.2) * 0.35 * curve([(0, 0), (0.25, 0.4), (1.0, 1), (1.4, 0)], n)
    x += filt(white(n, r), ("bp", 900, 0.6)) * curve([(0, 0), (0.3, 0.1), (1.1, 0.6), (1.4, 0)], n)
    return place(x, r, 0.7, 0.12, 0.3, 0.05, 0.12, 0.2)


@soft("club", 1, -18.0, pitch=0.0)
def net_done(r, i):
    """Somebody answers: three small tones going up, the last one held."""
    x = np.zeros(ns(1.3))
    for k, f in enumerate((660, 880, 1318)):
        n = ns(0.16 if k < 2 else 0.7)
        t = tl(n)
        put(x, (np.sin(TAU * f * t) + 0.3 * np.sin(TAU * 2 * f * t)) * np.exp(-t * (9 if k < 2 else 4)), 0.14 * k, 0.6)
    return place(x, r, 0.4, 0.06, 0.2, 0.05, 0.1, 0.15)


@soft("club", 2, -17.0, pitch=0.02)
def drum(r, i):
    """Pots on a string behind the stage: three slow beats, and the lids that go on trembling."""
    x = np.zeros(ns(1.9))
    for k, at in enumerate((0.0, 0.42, 0.84)):
        put(x, thump(ns(0.34), 104 - 8 * i + 6 * (k == 2), 0.15), at, 1.0)
        n = ns(0.7)
        t = tl(n)
        ring = sum(np.sin(TAU * f * (1 + 0.01 * i) * t + p) * a for f, p, a in ((417, 0.3, 0.5), (893, 1.1, 0.35), (1471, 2.0, 0.22), (2310, 0.7, 0.12)))
        put(x, ring * np.exp(-t * 7.5), at + 0.004, 0.30)
        put(x, burst(ns(0.05), r, 1900, 0.6, 0.016), at, 0.35)
    return place(x, r, 1.2, 0.22, 0.3, 0.06, 0.18, 0.35)


@soft("club", 1, -15.5, pitch=0.0)
def stand(r, i):
    """A shoulder against the door at the last moment: wood, iron, and everything outside takes a step back."""
    x = np.zeros(ns(1.3))
    put(x, thump(ns(0.4), 78, 0.18), 0.0, 1.2)
    put(x, burst(ns(0.12), r, 520, 0.7, 0.05), 0.0, 1.0)
    put(x, burst(ns(0.08), r, 2300, 0.8, 0.025), 0.03, 0.5)
    for k in range(5):
        put(x, burst(ns(0.09), r, 380 + 90 * (k % 3), 0.8, 0.035), 0.22 + 0.12 * k + 0.03 * r.random(), 0.4 - 0.05 * k)
    return place(x, r, 0.8, 0.14, 0.3, 0.05, 0.12, 0.25)


@soft("club", 2, -16.0, pitch=0.03)
def gun(r, i):
    """A starting pistol over a wide field: dry crack, and the stand gives it back."""
    x = np.zeros(ns(1.1))
    for t, g in ((0.0, 1.0), (0.19, 0.22), (0.34, 0.12)):
        put(x, mixed(burst(ns(0.09), r, 2100, 0.5, 0.02), thump(ns(0.12), 260, 0.03) * 0.8), t, g)
    return place(saturate(x, 2.2), r, 1.4, 0.2, 0.3, 0.07, 0.2, 0.4)
