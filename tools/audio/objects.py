"""Things: wheels, switches, doors, paper. Each sound is a function of (random stream, take).

`BOOK` lists every short sound with its bank, number of takes and mix level. The level is the
loudest 50 ms, K-weighted, in dB as it should leave the game at full volume, so sounds of one
family can be compared by reading the numbers.
"""
from __future__ import annotations

import math

import numpy as np

from dsp import SR, TAU, convolve, curve, decay, drift, fade, filt, glide, grains, modes, ns, put, saturate, svf, tilted, tl, white

BOOK: dict[str, dict] = {}


def sound(bank: str, takes: int, level: float, loop: bool = False, pitch: float = 0.04):
    """Register a sound. pitch = how far the game may vary its speed at random."""
    def keep(f):
        BOOK[f.__name__] = {"make": f, "bank": bank, "takes": takes, "level": level, "loop": loop, "pitch": pitch}
        return f
    return keep


# --------------------------------------------------------------------------
# Building blocks
# --------------------------------------------------------------------------
def mixed(*parts) -> np.ndarray:
    """Sum of sounds that may differ in length, all starting together."""
    out = np.zeros(max(len(x) for x in parts))
    for x in parts:
        out[:len(x)] += x
    return out


def finish(x: np.ndarray, loop: bool) -> np.ndarray:
    """What every sound goes through: no rumble below hearing, no dead tail."""
    if loop:
        return filt(x, ("hp", 32, 0.7), loop=True)
    x = filt(x, ("hp", 32, 0.7))
    env = np.maximum.accumulate(np.abs(x)[::-1])[::-1]
    last = int(np.searchsorted(-env, -env[0] * 0.0014))              # 57 dB under its own peak
    return fade(x[:min(len(x), last + ns(0.01))], 0.0003, 0.012)


def thump(n: int, f: float, t60: float, drop: float = 0.35, fall: float = 0.02) -> np.ndarray:
    """The low part of an impact: a sine that sinks as it dies."""
    return glide(f * (1 + drop * np.exp(-tl(n) / fall))) * decay(n, t60, 0.0012)


def burst(n: int, r, f: float, q: float, t60: float, attack: float = 0.0005) -> np.ndarray:
    return filt(white(n, r), ("bp", f, q)) * decay(n, t60, attack)


def board(n: int, f: float, r, t: float = 0.09, hard: float = 2200.0, click: float = 0.35) -> np.ndarray:
    """A knocked panel: unrelated modes whose highs die first, and the click of contact."""
    x = modes(n, [(f * k * r.uniform(0.97, 1.03), a * r.uniform(0.75, 1.1), t * d) for k, a, d in
                  ((1, 1.0, 1.0), (1.59, 0.7, 0.85), (2.14, 0.5, 0.7), (2.92, 0.36, 0.55), (3.61, 0.25, 0.45), (4.73, 0.16, 0.35))], 0.0005)
    k = min(n, ns(0.012))
    x[:k] += burst(k, r, hard, 0.7, 0.009) * click * 2.0
    return x


def metal(n: int, f: float, r, count: int = 10, t: float = 0.35, bright: float = 0.55) -> np.ndarray:
    """Sheet or tube: a cluster of partials with no order in it."""
    out = []
    k = f
    for i in range(count):
        out.append((k, (i + 1) ** -bright * r.uniform(0.5, 1.0), t / (1 + 0.28 * i) * r.uniform(0.7, 1.2)))
        k *= r.uniform(1.18, 1.52)
        if k > 12000:
            break
    x = modes(n, out, 0.0003, r)
    return x / math.sqrt(count) * 1.6


def ringing(x: np.ndarray, ir: np.ndarray, loop: bool = False) -> np.ndarray:
    """Let an object ring to whatever shakes it."""
    return convolve(x, ir, loop=loop) if loop else convolve(x, ir, keep=len(x))


def stick(n: int, freq: np.ndarray, r, jitter: float = 0.12, soft: float = 0.35) -> np.ndarray:
    """Stick and slip: two dry surfaces catching each other `freq` times a second."""
    out = np.zeros(n)
    t = 0.0
    while t < n - 1:
        i = int(t)
        out[i] += math.exp(r.normal(0, soft)) * r.choice([1.0, 1.0, -0.6])
        t += SR / max(freq[i], 1.0) * max(0.3, 1 + r.normal(0, jitter))
    return out


def swish(n: int, r, points, q: float = 1.1, shape: float = 1.0) -> np.ndarray:
    """Air moved by something: a noise band that slides through `points` = [(seconds, Hz)]."""
    f = np.exp(np.interp(tl(n), [p[0] for p in points], [math.log(p[1]) for p in points]))
    u = np.linspace(0, 1, n)
    return svf(white(n, r), f, q, "bp") * np.sin(math.pi * u ** shape) ** 1.6


def crackle(n: int, r, rate: float, f: float, q: float, env, spread: float = 0.7) -> np.ndarray:
    return filt(np.clip(grains(n, r, rate, spread, env), -2.2, 2.2), ("bp", f, q)) * 2.0


def small_room(x: np.ndarray, r, wet: float = 0.08, t60: float = 0.28) -> np.ndarray:
    """A hint of corridor, mono, so hard floors do not sound like a studio."""
    n = ns(t60 * 0.9)
    ir = filt(white(n, r), ("hp", 250, 0.7), ("lp", 3200, 0.7)) * decay(n, t60, 0.004)
    ir /= math.sqrt(float(np.sum(ir ** 2)))
    out = np.zeros(len(x) + n)
    out[:len(x)] = x
    return fade(out + wet * convolve(x, ir, keep=len(out)) * 2.0, 0.0, 0.03)


def settle_table(rate: float, bounces: int, first: float, squash: float = 0.62):
    """Times and strengths of a dropped thing's bounces."""
    t, gap, g, out = 0.0, first, 1.0, []
    for _ in range(bounces):
        out.append((t, g))
        t += gap
        gap *= squash
        g *= rate
    return out


# --------------------------------------------------------------------------
# Rolling and dragging (loops: whole turns of the wheel)
# --------------------------------------------------------------------------
def _rumble(n: int, r, slope: float, lo: float, hi: float) -> np.ndarray:
    return filt(tilted(n, r, slope), ("hp", lo, 0.7), ("lp", hi, 0.7), loop=True)


@sound("gear", 1, -27.0, loop=True, pitch=0.0)
def roll_speaker(r, i):
    """Portable speaker on two plastic wheels. One of them has squeaked since last year."""
    n = ns(2.4)
    turn = np.arange(n) / n * 4.0                          # four turns
    wob = 0.75 + 0.25 * np.sin(TAU * turn)
    x = _rumble(n, r, 3.0, 90, 900) * wob * 0.55
    ir = modes(ns(0.10), [(210, 0.8, 0.05), (365, 0.6, 0.05), (640, 0.5, 0.04), (1180, 0.4, 0.03), (2100, 0.2, 0.02)])
    x += ringing(grains(n, r, 75, 0.7, wob), ir, True) * 0.20
    for k in range(4):                                     # the bad wheel: two notes, up and back
        for at, f, d, g in ((0.10, 1720, 0.13, 1.0), (0.33, 1540, 0.09, 0.55)):
            m = ns(d)
            u = np.linspace(0, 1, m)
            ph = TAU * np.cumsum(f * r.uniform(0.985, 1.015) * (1 + 0.10 * np.sin(math.pi * u))) / SR
            y = (np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.18 * np.sin(3 * ph)) * np.sin(math.pi * u) ** 1.3
            y *= 1 + 0.35 * filt(white(m, r), ("lp", 160, 0.7)) * 6
            put(x, y, (k + at) * 0.6, 0.13 * g * r.uniform(0.7, 1.0), loop=True)
    return x


def _trolley(r, heavy: bool) -> np.ndarray:
    n = ns(2.0)
    t = np.arange(n) / n
    shake = 0.6 + 0.4 * np.abs(np.sin(TAU * 9 * t + 0.6 * np.sin(TAU * 2 * t)))        # a caster that shimmies
    x = _rumble(n, r, 3.5, 70, 620 if heavy else 900) * (0.85 + 0.15 * np.sin(TAU * 5 * t)) * (0.75 if heavy else 0.55)
    frame = metal(ns(0.30), 410 if not heavy else 300, r, 11, 0.16 if not heavy else 0.08, 0.35)
    x += ringing(grains(n, r, 34 if not heavy else 20, 0.8, shake), frame, True) * (0.34 if not heavy else 0.20)
    if heavy:                                              # boxes shift, bottles touch
        for _ in range(5):
            put(x, board(ns(0.12), r.uniform(120, 190), r, 0.06, 900, 0.15), r.uniform(0, 2.0), 0.20, loop=True)
        for _ in range(6):
            f = r.uniform(2300, 3900)
            put(x, modes(ns(0.10), [(f, 1.0, 0.09), (f * 1.52, 0.5, 0.05)], 0.0004), r.uniform(0, 2.0), 0.035, loop=True)
    return x


@sound("gear", 1, -26.0, loop=True, pitch=0.0)
def roll_cart(r, i):
    return _trolley(r, False)


@sound("gear", 1, -26.0, loop=True, pitch=0.0)
def roll_load(r, i):
    return _trolley(r, True)


@sound("gear", 1, -32.0, loop=True, pitch=0.0)
def roll_soft(r, i):
    """Any wheels on grass or the rubber track."""
    n = ns(2.0)
    t = np.arange(n) / n
    x = _rumble(n, r, 4.5, 60, 360) * (0.8 + 0.2 * np.sin(TAU * 4 * t))
    return x + filt(grains(n, r, 420, 0.7), ("bp", 2300, 0.5), loop=True) * 0.12


@sound("gear", 1, -28.0, loop=True, pitch=0.0)
def drag_table(r, i):
    """Four steel feet over the floor."""
    n = ns(1.6)
    t = np.arange(n) / n
    f = 118 + 26 * np.sin(TAU * 2 * t) + 14 * np.sin(TAU * 5 * t + 1.0)
    ir = modes(ns(0.14), [(205, 0.9, 0.07), (388, 0.8, 0.06), (611, 0.7, 0.05), (985, 0.55, 0.045), (1530, 0.4, 0.035), (2420, 0.25, 0.025), (3600, 0.12, 0.015)])
    x = ringing(stick(n, f, r, 0.22, 0.5), ir, True) * 0.16
    x += filt(tilted(n, r, 2.0), ("bp", 1500, 0.5), loop=True) * 0.05 * (0.7 + 0.3 * drift(n, r, 0.12, 0, 1, loop=True))
    return x + _rumble(n, r, 4.0, 70, 300) * 0.10


@sound("gear", 1, -40.0, loop=True, pitch=0.0)
def amp_hum(r, i):
    """A small amplifier waiting: 60 Hz country, so 120 and its family, and a little hiss."""
    n = ns(2.5)
    t = tl(n)
    x = sum(a * np.sin(TAU * f * t + p) for f, a, p in ((60, 0.5, 0.3), (120, 1.0, 1.1), (180, 0.35, 0.2), (240, 0.45, 2.0), (360, 0.22, 0.9), (480, 0.10, 0.1), (600, 0.06, 1.4)))
    return x * 0.2 + filt(tilted(n, r, 0.0), ("bp", 3600, 0.4), loop=True) * 0.07


@sound("gear", 1, -44.0, loop=True, pitch=0.0)
def lights(r, i):
    """Fluorescent tubes and everything else that is plugged in. Gone at the blackout."""
    n = ns(2.5)
    t = tl(n)
    x = sum(a * np.sin(TAU * f * t + r.uniform(0, 6)) for f, a in ((120, 1.0), (240, 0.5), (360, 0.42), (480, 0.25), (600, 0.24), (840, 0.16), (1080, 0.11), (1560, 0.06), (2160, 0.03)))
    return x * 0.2 * (1 + 0.05 * np.sin(TAU * 0.8 * t))


@sound("gear", 1, -36.0, loop=True, pitch=0.0)
def simmer(r, i):
    """A pot on the electric cooker: bubbles under a lid that cannot sit still."""
    n = ns(4.0)
    x = _rumble(n, r, 4.0, 90, 500) * 0.10
    for _ in range(150):
        f = math.exp(r.uniform(math.log(210), math.log(820)))
        m = ns(r.uniform(0.03, 0.07))
        put(x, fade(glide(f * np.linspace(1, 1.35, m)) * decay(m, 0.055, 0.004), 0.0, 0.004), r.uniform(0, 4), r.uniform(0.05, 0.20), loop=True)
    lid = metal(ns(0.10), 980, r, 7, 0.07, 0.4)
    busy = (0.5 + 0.5 * np.sin(TAU * 3 * np.arange(n) / n)) ** 2
    return x + ringing(grains(n, r, 16, 0.6, busy), lid, True) * 0.10 + filt(tilted(n, r, 1.0), ("bp", 3000, 0.5), loop=True) * 0.012


# --------------------------------------------------------------------------
# Gear, one-shots
# --------------------------------------------------------------------------
@sound("gear", 4, -27.0)
def rattle(r, i):
    """The empty cart going over a joint in the floor."""
    n = ns(0.42)
    e = np.zeros(n)
    for t, g in ((0.0, 1.0), (r.uniform(0.05, 0.08), 0.7), (r.uniform(0.11, 0.15), 0.4), (r.uniform(0.17, 0.24), 0.22)):
        put(e, burst(ns(0.006), r, 2500, 0.5, 0.004), t, g)
    return fade(ringing(e, metal(ns(0.3), r.uniform(360, 430), r, 11, 0.20, 0.3)) + 0.25 * thump(n, 105, 0.08), 0.0, 0.08)


@sound("gear", 4, -20.0)
def cart_bump(r, i):
    n = ns(0.62)
    x = thump(n, r.uniform(78, 92), 0.16, 0.5) * 0.9 + metal(n, r.uniform(230, 290), r, 13, 0.42, 0.5) * 0.55
    x += burst(n, r, 1600, 0.6, 0.02) * 0.6
    for t in (r.uniform(0.06, 0.09), r.uniform(0.13, 0.19)):
        put(x, metal(ns(0.25), r.uniform(420, 620), r, 9, 0.16, 0.4), t, 0.16)
    return fade(x, 0.0, 0.10)


@sound("gear", 4, -25.0)
def scrape(r, i):
    """One pull of the table. Never the same two notes."""
    d = r.uniform(0.34, 0.46)
    n = ns(d)
    f = curve([(0, r.uniform(120, 170)), (d * 0.4, r.uniform(150, 230)), (d, r.uniform(95, 140))], n)
    ir = modes(ns(0.14), [(205, 0.9, 0.07), (388, 0.8, 0.06), (611, 0.7, 0.05), (985, 0.6, 0.045), (1530, 0.5, 0.035), (2420, 0.3, 0.025), (3600, 0.14, 0.015)])
    return fade(ringing(stick(n, f, r, 0.14, 0.4), ir) * np.sin(math.pi * np.linspace(0, 1, n) ** 0.7) ** 0.8, 0.004, 0.05)


@sound("gear", 3, -23.0)
def table_down(r, i):
    n = ns(0.40)
    x = np.zeros(n)
    for t, g in ((0.0, 1.0), (r.uniform(0.03, 0.05), 0.6), (r.uniform(0.07, 0.10), 0.35)):
        put(x, mixed(board(ns(0.22), r.uniform(128, 160), r, 0.10, 1500, 0.4), 0.3 * metal(ns(0.2), r.uniform(480, 640), r, 7, 0.09)), t, g)
    return small_room(fade(x, 0.0, 0.05), r)


@sound("gear", 3, -21.0)
def wedge(r, i):
    """The table top slides under the door handle and jams."""
    n = ns(0.75)
    x = np.zeros(n)
    m = ns(0.16)
    f = np.linspace(210, 420, m)
    put(x, ringing(stick(m, f, r, 0.10, 0.3), modes(ns(0.1), [(430, 1, 0.05), (820, 0.8, 0.04), (1460, 0.5, 0.03), (2300, 0.3, 0.02)])) * np.linspace(0.2, 1, m), 0.0, 0.35)
    put(x, thump(ns(0.3), 88, 0.17, 0.4) + board(ns(0.3), 142, r, 0.13, 1500, 0.4) * 0.8, 0.15, 1.0)
    put(x, metal(ns(0.32), r.uniform(620, 760), r, 9, 0.20, 0.4), 0.157, 0.35)
    put(x, board(ns(0.16), 176, r, 0.07, 1300, 0.2), r.uniform(0.25, 0.29), 0.28)
    return small_room(x, r)


@sound("gear", 2, -27.0)
def turn(r, i):
    n = ns(0.46)
    x = np.zeros(n)
    for t, g in ((0.0, 1.0), (r.uniform(0.17, 0.22), 0.8)):
        put(x, scrape(r, 0)[:ns(0.2)], t, 0.5 * g)
    put(x, board(ns(0.12), 170, r, 0.06, 1400, 0.3), 0.36, 0.5)
    return fade(x, 0.002, 0.03)


@sound("gear", 3, -33.0)
def grab(r, i):
    n = ns(0.16)
    x = burst(n, r, 900, 0.6, 0.05, 0.006) * 0.6 + metal(n, r.uniform(520, 700), r, 6, 0.07) * 0.30
    return fade(x, 0.001, 0.03)


@sound("gear", 3, -31.0)
def let_go(r, i):
    n = ns(0.22)
    x = metal(n, r.uniform(460, 600), r, 7, 0.10) * 0.45 + burst(n, r, 1300, 0.6, 0.03) * 0.4
    put(x, board(ns(0.1), 210, r, 0.05, 1500, 0.2), 0.05, 0.35)
    return fade(x, 0.0005, 0.04)


@sound("gear", 3, -26.0)
def plug(r, i):
    """Two prongs into a wall socket."""
    n = ns(0.26)
    x = np.zeros(n)
    m = ns(0.055)
    put(x, burst(m, r, 2100, 0.8, 0.06, 0.01) * np.linspace(0.3, 1, m), 0.0, 0.30)
    put(x, board(ns(0.14), r.uniform(380, 440), r, 0.05, 2600, 0.5), 0.055, 0.9)
    put(x, modes(ns(0.06), [(3100, 0.5, 0.02), (4650, 0.3, 0.012), (1900, 0.4, 0.02)]), 0.062, 0.5)
    return fade(x, 0.001, 0.03)


@sound("gear", 3, -29.0)
def switch(r, i):
    n = ns(0.09)
    x = np.zeros(n)
    for t, g, f in ((0.0, 0.7, 2500), (r.uniform(0.014, 0.022), 1.0, 1900)):
        put(x, modes(ns(0.05), [(f * r.uniform(0.96, 1.04), 1.0, 0.014), (f * 1.83, 0.5, 0.009), (f * 0.42, 0.6, 0.022)], 0.0002), t, g)
    return fade(x, 0.0, 0.015)


@sound("gear", 2, -25.0, pitch=0.0)
def amp_on(r, i):
    """The thud every speaker makes when it wakes, and the hum arriving."""
    n = ns(0.55)
    x = thump(n, 62, 0.16, 0.9, 0.012) * 1.0 + burst(n, r, 1800, 0.5, 0.008) * 0.6
    hum = sum(a * np.sin(TAU * f * tl(n)) for f, a in ((120, 1.0), (240, 0.4), (360, 0.2)))
    return fade(x + hum * curve([(0, 0), (0.12, 0.10), (0.35, 0.06), (0.55, 0)], n), 0.0004, 0.05)


@sound("gear", 2, -26.0, pitch=0.0)
def amp_off(r, i):
    n = ns(0.30)
    x = thump(n, 78, 0.10, 0.6, 0.010) * 0.9 + burst(n, r, 2300, 0.6, 0.006) * 0.7
    return fade(x, 0.0004, 0.04)


@sound("gear", 1, -21.0, pitch=0.0)
def sag(r, i):
    """Power dying in an amplifier: the hum sinks through the floor and the cone lets go."""
    n = ns(1.5)
    f = 124 * curve([(0, 1.0), (0.15, 0.96), (0.7, 0.55), (1.5, 0.22)], n)
    x = np.zeros(n)
    for h, a in ((1, 1.0), (2, 0.55), (3, 0.42), (4, 0.22), (5, 0.20), (7, 0.10), (9, 0.05)):
        x += a * glide(f * h, 0.7 * h)
    x = saturate(x * 0.5, 2.0) * curve([(0, 0.0), (0.02, 1.0), (0.5, 0.75), (1.2, 0.18), (1.5, 0)], n)
    put(x, thump(ns(0.2), 52, 0.12), 1.22, 0.30)
    return fade(filt(x, ("lp", 2400, 0.7)), 0.001, 0.08)


@sound("gear", 2, -25.0)
def battery_in(r, i):
    """A brick of a battery slides into its bay and the catch bites."""
    n = ns(0.55)
    x = np.zeros(n)
    m = ns(0.20)
    put(x, burst(m, r, 1100, 0.6, 0.5, 0.02) * np.sin(math.pi * np.linspace(0, 1, m) ** 1.4), 0.0, 0.62)
    put(x, board(ns(0.2), r.uniform(150, 175), r, 0.09, 1300, 0.4), 0.19, 1.0)
    put(x, modes(ns(0.07), [(1650, 0.8, 0.03), (2780, 0.6, 0.02), (4300, 0.3, 0.012)], 0.0002), 0.31, 0.8)
    return fade(x, 0.002, 0.05)


@sound("gear", 2, -29.0)
def lamp_on(r, i):
    """Rotary switch, then the tube catching."""
    n = ns(0.42)
    x = np.zeros(n)
    put(x, switch(r, 0), 0.0, 1.0)
    for t in (0.09, 0.15, 0.20):
        put(x, modes(ns(0.05), [(r.uniform(3400, 4200), 1.0, 0.02), (r.uniform(5200, 6400), 0.4, 0.012)], 0.0003), t, 0.16)
    m = ns(0.28)
    put(x, sum(a * np.sin(TAU * f * tl(m)) for f, a in ((120, 1.0), (360, 0.5), (600, 0.3), (1080, 0.12))) * curve([(0, 0), (0.05, 1), (0.28, 0)], m), 0.13, 0.05)
    return fade(x, 0.0, 0.05)


@sound("gear", 2, -30.0)
def lamp_off(r, i):
    n = ns(0.16)
    x = np.zeros(n)
    put(x, switch(r, 0), 0.0, 1.0)
    put(x, modes(ns(0.06), [(r.uniform(3300, 4100), 1.0, 0.03)], 0.0003), 0.05, 0.10)
    return fade(x, 0.0, 0.03)


@sound("gear", 1, -26.0, pitch=0.0)
def lamp_out(r, i):
    """The battery is empty: buzz, two flutters, gone."""
    n = ns(0.95)
    t = tl(n)
    f = 120 * curve([(0, 1), (0.5, 0.96), (0.95, 0.72)], n)
    x = sum(a * glide(f * h) for h, a in ((1, 1.0), (3, 0.6), (5, 0.4), (9, 0.2), (13, 0.1)))
    gate = curve([(0, 0.7), (0.12, 0.7), (0.14, 0.1), (0.2, 0.1), (0.22, 0.8), (0.34, 0.6), (0.36, 0.05), (0.47, 0.05), (0.49, 0.45), (0.95, 0)], n)
    x = x * gate * 0.3 * (1 + 0.3 * np.sin(TAU * 31 * t))
    put(x, modes(ns(0.08), [(3700, 1.0, 0.04), (5600, 0.4, 0.02)], 0.0003), 0.60, 0.12)
    return fade(x, 0.002, 0.10)


@sound("gear", 1, -26.0, pitch=0.0)
def cook_on(r, i):
    """The lever of an electric cooker going down."""
    n = ns(0.36)
    x = board(n, 260, r, 0.07, 2000, 0.5) + metal(n, 740, r, 8, 0.14) * 0.4
    put(x, modes(ns(0.05), [(1900, 1.0, 0.02), (3000, 0.5, 0.012)], 0.0002), 0.035, 0.5)
    return fade(x, 0.0, 0.05)


@sound("gear", 1, -22.0, pitch=0.0)
def cook_done(r, i):
    """The same lever jumping back up: that dry pop means dinner in every kitchen here."""
    n = ns(0.7)
    x = board(n, 330, r, 0.08, 2600, 0.8) + metal(n, 1120, r, 9, 0.38, 0.4) * 0.40
    put(x, board(ns(0.15), 280, r, 0.05, 1800, 0.3), 0.055, 0.35)
    return small_room(fade(x, 0.0, 0.1), r, 0.10, 0.4)


@sound("gear", 3, -31.0)
def take(r, i):
    n = ns(0.24)
    x = crackle(n, r, 1500, 2100, 0.5, np.sin(math.pi * np.linspace(0, 1, n)) ** 1.2, 0.5) * 0.5
    put(x, board(ns(0.12), r.uniform(230, 300), r, 0.05, 1500, 0.25), 0.03, 0.40)
    return fade(x, 0.004, 0.05)


@sound("gear", 3, -28.0)
def put_down(r, i):
    n = ns(0.28)
    x = board(n, r.uniform(170, 220), r, 0.07, 1300, 0.35)
    put(x, board(ns(0.12), r.uniform(200, 260), r, 0.05, 1500, 0.2), r.uniform(0.045, 0.07), 0.35)
    return small_room(fade(x, 0.0, 0.05), r, 0.05)


@sound("gear", 2, -32.0)
def can_pick(r, i):
    n = ns(0.18)
    return fade(modes(n, [(1480 * r.uniform(0.96, 1.04), 0.6, 0.05), (2620, 0.45, 0.06), (3900, 0.3, 0.04), (5650, 0.15, 0.025)], 0.0008) + burst(n, r, 1200, 0.6, 0.04, 0.004) * 0.4, 0.001, 0.04)


@sound("gear", 3, -25.0)
def crate(r, i):
    """Plastic crate with bottles onto the cart or the floor."""
    n = ns(0.5)
    x = thump(n, 96, 0.12, 0.4) * 0.8 + board(n, r.uniform(190, 230), r, 0.09, 1500, 0.4) * 0.7
    for _ in range(6):
        f = r.uniform(2100, 4200)
        put(x, modes(ns(0.16), [(f, 1.0, 0.14), (f * 1.47, 0.5, 0.08), (f * 2.1, 0.2, 0.04)], 0.0003), r.uniform(0.005, 0.16), r.uniform(0.04, 0.13))
    return fade(x, 0.0, 0.08)


# --------------------------------------------------------------------------
# Doors
# --------------------------------------------------------------------------
def _frame(r, t: float = 0.09) -> np.ndarray:
    """An aluminium sliding door with loose glass."""
    return modes(ns(0.22), [(172, 0.8, t), (318, 0.7, t), (540, 0.6, t * 0.9), (905, 0.55, t * 0.8), (1480, 0.45, t * 0.7), (2260, 0.38, t * 0.6), (3420, 0.25, t * 0.5), (5100, 0.12, t * 0.3)], 0.0003)


def _slide(r, d: float, loud: bool) -> np.ndarray:
    n = ns(d)
    u = np.linspace(0, 1, n)
    env = (np.sin(math.pi * u ** 0.8) ** 0.6) if loud else (0.55 + 0.45 * np.sin(math.pi * u))
    x = filt(tilted(n, r, 3.0), ("hp", 120, 0.7), ("lp", 1500 if loud else 700, 0.7)) * env * (0.5 if loud else 0.35)
    e = np.zeros(n)
    t = 0.004
    while t < d - 0.01:                                    # rollers over the joints of the rail
        put(e, burst(ns(0.004), r, 2600 if loud else 1100, 0.5, 0.003), t, r.uniform(0.3, 1.0))
        t += (0.030 if loud else 0.085) * r.uniform(0.6, 1.4)
    x += ringing(e, _frame(r, 0.05)) * env * (0.8 if loud else 0.45)
    return fade(x, 0.004, 0.02)


@sound("doors", 3, -24.0)
def slide(r, i):
    x = np.zeros(ns(0.52))
    put(x, _slide(r, 0.29, True), 0.0, 1.0)
    e = np.zeros(ns(0.22))
    put(e, burst(ns(0.006), r, 1900, 0.5, 0.005), 0.0)
    put(x, ringing(e, _frame(r)) * 1.2 + thump(ns(0.22), 108, 0.08) * 0.5, 0.28, 0.8)
    return small_room(x, r)


@sound("doors", 3, -25.0)
def slide_in(r, i):
    """Closing. The end stop is a sound of its own, because the door may not get that far."""
    return small_room(np.pad(_slide(r, 0.31, True), (0, ns(0.08))), r)


@sound("doors", 3, -35.0)
def slide_soft(r, i):
    """Two hands and a held breath."""
    x = np.zeros(ns(0.82))
    put(x, _slide(r, 0.74, False), 0.0, 1.0)
    m = ns(0.10)
    f = np.linspace(620, 700, m) * r.uniform(0.95, 1.05)
    put(x, (np.sin(TAU * np.cumsum(f) / SR) + 0.4 * np.sin(TAU * np.cumsum(f * 2.01) / SR)) * np.sin(math.pi * np.linspace(0, 1, m)) ** 2, r.uniform(0.2, 0.45), 0.025)
    return fade(x, 0.02, 0.05)


@sound("doors", 3, -22.0)
def shut(r, i):
    n = ns(0.40)
    e = np.zeros(n)
    for t, g in ((0.0, 1.0), (r.uniform(0.028, 0.045), 0.45), (r.uniform(0.07, 0.10), 0.2)):
        put(e, burst(ns(0.006), r, 1700, 0.5, 0.005), t, g)
    x = ringing(e, _frame(r, 0.12)) * 1.5 + thump(n, r.uniform(98, 112), 0.11, 0.4) * 0.8
    return small_room(fade(x, 0.0, 0.05), r, 0.10)


@sound("doors", 2, -34.0)
def shut_soft(r, i):
    n = ns(0.20)
    x = thump(n, 130, 0.05) * 0.5 + filt(burst(n, r, 900, 0.6, 0.03, 0.003), ("lp", 1500, 0.7)) * 0.7
    return fade(x, 0.002, 0.04)


@sound("doors", 3, -26.0)
def latch(r, i):
    """A hook dropping into its eye."""
    n = ns(0.24)
    x = np.zeros(n)
    for t, g, f in ((0.0, 0.55, 2700), (r.uniform(0.06, 0.09), 1.0, 2150)):
        put(x, modes(ns(0.12), [(f, 0.8, 0.05), (f * 1.62, 0.6, 0.04), (f * 2.4, 0.4, 0.025), (f * 0.37, 0.6, 0.03)], 0.0002), t, g)
    return small_room(fade(x, 0.0, 0.03), r, 0.08)


@sound("doors", 2, -26.0)
def unlock(r, i):
    """Key over the pins, a turn, the bolt."""
    n = ns(0.72)
    x = np.zeros(n)
    t = 0.02
    for _ in range(6):
        put(x, modes(ns(0.03), [(r.uniform(3000, 4600), 0.8, 0.012), (r.uniform(1800, 2600), 0.6, 0.014)], 0.0002), t, r.uniform(0.4, 0.8))
        t += r.uniform(0.022, 0.040)
    m = ns(0.12)
    put(x, burst(m, r, 2700, 0.9, 0.5, 0.01) * np.sin(math.pi * np.linspace(0, 1, m)), 0.30, 0.30)
    put(x, board(ns(0.2), 310, r, 0.08, 2000, 0.6) + metal(ns(0.2), 880, r, 8, 0.14) * 0.5, 0.47, 1.0)
    return small_room(fade(x, 0.001, 0.04), r, 0.09)


@sound("doors", 3, -23.0)
def locked(r, i):
    """Two or three tugs. It gives a finger's width and no more."""
    n = ns(0.62)
    e = np.zeros(n)
    t = 0.0
    for _ in range(3 if i == 1 else 2):
        put(e, burst(ns(0.007), r, 1500, 0.5, 0.005), t, r.uniform(0.8, 1.0))
        put(e, burst(ns(0.006), r, 2100, 0.5, 0.005), t + r.uniform(0.035, 0.055), r.uniform(0.4, 0.7))
        t += r.uniform(0.14, 0.19)
    x = ringing(e, _frame(r, 0.10)) * 1.4 + ringing(e, modes(ns(0.1), [(118, 1.0, 0.06)])) * 0.5
    return small_room(fade(x, 0.0, 0.05), r, 0.09)


@sound("doors", 3, -23.0)
def knock(r, i):
    """Knuckles, three times, evenly: somebody who can count."""
    x = np.zeros(ns(0.78))
    t = 0.0
    for g in (0.85, 1.0, 0.9):
        y = board(ns(0.18), r.uniform(205, 222), r, 0.09, 1500, 0.35) + 0.2 * _frame(r, 0.06)[:ns(0.18)]
        put(x, y, t, g)
        t += r.uniform(0.205, 0.225)
    return small_room(fade(x, 0.0, 0.05), r, 0.10)


@sound("doors", 2, -20.0)
def shutter(r, i):
    """Roll-up steel shutter: slat after slat."""
    d = 1.05
    n = ns(d + 0.35)
    e = np.zeros(n)
    t = 0.0
    while t < d:
        put(e, burst(ns(0.006), r, 1800, 0.4, 0.004), t, r.uniform(0.35, 1.0) * (0.5 + 0.5 * math.sin(math.pi * min(1, t / d * 1.1))))
        t += r.uniform(0.014, 0.030)
    x = ringing(e, metal(ns(0.32), 230, r, 14, 0.18, 0.25)) * 1.0
    x[:ns(d)] += filt(tilted(ns(d), r, 3.0), ("hp", 90, 0.7), ("lp", 700, 0.7)) * 0.10
    put(x, thump(ns(0.3), 74, 0.18) + metal(ns(0.3), 190, r, 12, 0.35, 0.5) * 0.7, d, 0.9)
    return small_room(fade(x, 0.01, 0.12), r, 0.14, 0.5)


def _groan(r, d: float, f0: float, f1: float) -> np.ndarray:
    n = ns(d)
    f = f0 + (f1 - f0) * np.linspace(0, 1, n) + 9 * filt(white(n, r), ("lp", 6, 0.7)) * 12
    ir = modes(ns(0.2), [(330, 0.8, 0.10), (560, 0.9, 0.12), (870, 0.8, 0.10), (1340, 0.5, 0.07), (2050, 0.3, 0.05)])
    return fade(ringing(stick(n, np.clip(f, 30, 400), r, 0.05, 0.25), ir), 0.02, 0.05)


@sound("doors", 2, -21.0)
def metal_open(r, i):
    n = ns(0.95)
    x = np.zeros(n)
    put(x, mixed(metal(ns(0.5), 280, r, 12, 0.30, 0.5), board(ns(0.2), 190, r, 0.07, 1900, 0.4)), 0.0, 0.8)
    put(x, _groan(r, 0.55, 74, 128), 0.08, 0.16)
    return small_room(fade(x, 0.0, 0.12), r, 0.14, 0.6)


@sound("doors", 2, -18.0)
def metal_shut(r, i):
    n = ns(1.2)
    x = thump(n, 68, 0.26, 0.3) * 1.0 + metal(n, r.uniform(128, 146), r, 15, 0.85, 0.55) * 0.9 + burst(n, r, 1500, 0.5, 0.02) * 0.5
    put(x, metal(ns(0.4), 410, r, 10, 0.24, 0.5), 0.05, 0.3)
    return small_room(fade(x, 0.0, 0.3), r, 0.16, 0.7)


@sound("doors", 4, -17.0, pitch=0.05)
def gate_bang(r, i):
    """Palms on the school gate, and the chain that holds it."""
    n = ns(1.15)
    x = np.zeros(n)
    for t, g in ((0.0, 1.0), (r.uniform(0.07, 0.16), r.uniform(0.35, 0.7))):
        y = mixed(thump(ns(0.7), r.uniform(56, 66), 0.30, 0.3), metal(ns(0.95), r.uniform(94, 118), r, 15, 0.75, 0.5) * 0.9, burst(ns(0.2), r, 900, 0.5, 0.025) * 0.5)
        put(x, y, t, g)
    e = np.zeros(n)
    for t in np.sort(r.uniform(0.02, 0.5, 9)):
        put(e, burst(ns(0.003), r, 4000, 0.5, 0.002), t, r.uniform(0.2, 0.8) * math.exp(-t * 3))
    x += ringing(e, metal(ns(0.2), 1500, r, 9, 0.10, 0.3)) * 0.40
    return small_room(fade(x, 0.0, 0.25), r, 0.16, 0.7)


def _blow(r, f: float, glass: float, weight: float) -> np.ndarray:
    """A body or a fist against a door panel."""
    n = ns(0.62)
    e = np.zeros(n)
    put(e, burst(ns(0.010), r, 1000, 0.4, 0.008), 0.0, 1.0)
    for t in np.sort(r.uniform(0.02, 0.22, 7)):
        put(e, burst(ns(0.004), r, 2600, 0.5, 0.003), t, 0.5 * math.exp(-t * 9) * r.uniform(0.4, 1.0))
    x = thump(n, f * r.uniform(0.95, 1.05), 0.17, 0.5) * weight + ringing(e, _frame(r, 0.13)) * glass
    return fade(x + burst(n, r, 420, 0.7, 0.05) * 0.5, 0.0, 0.10)


@sound("doors", 4, -17.0, pitch=0.05)
def bang_slide(r, i):
    x = np.zeros(ns(0.80))
    put(x, _blow(r, 92, 1.5, 1.0), 0.0)
    put(x, _blow(r, 104, 1.2, 0.7), r.uniform(0.13, 0.17), r.uniform(0.35, 0.8))
    return small_room(x, r, 0.10)


@sound("doors", 4, -17.0, pitch=0.05)
def bang_metal(r, i):
    n = ns(0.9)
    x = thump(n, r.uniform(68, 80), 0.24, 0.4) + metal(n, r.uniform(150, 185), r, 14, 0.50, 0.55) * 0.8 + burst(n, r, 700, 0.5, 0.04) * 0.6
    put(x, metal(ns(0.3), 520, r, 8, 0.16), r.uniform(0.05, 0.10), 0.22)
    return small_room(fade(x, 0.0, 0.2), r, 0.14, 0.5)


@sound("doors", 3, -20.0, pitch=0.05)
def bang_table(r, i):
    """The door jumps and the table behind it takes the hit."""
    x = np.zeros(ns(0.66))
    put(x, mixed(board(ns(0.35), r.uniform(118, 140), r, 0.14, 1200, 0.4), thump(ns(0.3), 84, 0.14) * 0.9), 0.0)
    put(x, metal(ns(0.25), r.uniform(430, 560), r, 8, 0.12), 0.012, 0.35)
    m = ns(0.14)
    put(x, scrape(r, 0)[:m], 0.05, 0.30)
    return small_room(fade(x, 0.0, 0.05), r, 0.08)


@sound("doors", 4, -27.0, pitch=0.06)
def scratch(r, i):
    """Nothing angry in it. Fingers going over the door as if they had forgotten what it is."""
    x = np.zeros(ns(1.15))
    t = 0.0
    for _ in range(3):
        d = r.uniform(0.20, 0.34)
        m = ns(d)
        u = np.linspace(0, 1, m)
        catch = stick(m, r.uniform(55, 80) * (1 - 0.35 * u), r, 0.25, 0.5)
        y = ringing(catch, modes(ns(0.05), [(1350, 0.6, 0.02), (2150, 0.9, 0.018), (3300, 0.8, 0.014), (4900, 0.4, 0.009), (420, 0.5, 0.03)])) * 0.5
        y += filt(white(m, r), ("bp", 2900, 0.7)) * 0.08
        put(x, fade(y * np.sin(math.pi * u ** 0.6) ** 1.1, 0.01, 0.04), t, r.uniform(0.6, 1.0))
        t += d + r.uniform(0.02, 0.09)
        if t > 0.8:
            break
    return fade(x, 0.002, 0.05)


@sound("doors", 3, -15.5)
def crack(r, i):
    """The door will not take many more."""
    n = ns(0.62)
    env = curve([(0, 1.0), (0.03, 0.5), (0.18, 0.18), (0.45, 0.0)], n)
    x = crackle(n, r, 1100, 1700, 0.5, env, 0.9) * 1.6
    x += board(n, r.uniform(150, 185), r, 0.12, 2300, 0.9) + thump(n, 80, 0.15) * 0.7
    put(x, board(ns(0.2), 260, r, 0.06, 2600, 0.8), r.uniform(0.07, 0.12), 0.45)
    for _ in range(4):
        f = r.uniform(3000, 6200)
        put(x, modes(ns(0.1), [(f, 1.0, 0.07), (f * 1.4, 0.4, 0.04)], 0.0002), r.uniform(0.02, 0.25), 0.07)
    return small_room(fade(x, 0.0, 0.08), r, 0.12, 0.4)


@sound("doors", 2, -12.5)
def break_down(r, i):
    """Door and frame come in together; the glass takes a while to finish."""
    n = ns(1.9)
    x = thump(n, 54, 0.40, 0.5) * 1.3 + metal(n, 118, r, 15, 0.7, 0.5) * 0.9
    env = curve([(0, 1), (0.05, 0.7), (0.4, 0.12), (1.0, 0.0)], n)
    x += crackle(n, r, 1800, 1500, 0.4, env, 0.9) * 1.6
    for _ in range(46):
        t = r.gamma(1.5, 0.22)
        f = math.exp(r.uniform(math.log(2300), math.log(8800)))
        put(x, modes(ns(0.2), [(f, 1.0, r.uniform(0.05, 0.16)), (f * r.uniform(1.3, 1.7), 0.5, 0.05)], 0.0002), 0.02 + t, r.uniform(0.10, 0.42) * math.exp(-t * 0.6))
    put(x, _blow(r, 70, 1.2, 1.2), 0.19, 0.8)
    put(x, board(ns(0.3), 120, r, 0.12, 900, 0.3), 0.44, 0.5)
    return small_room(fade(x, 0.0, 0.35), r, 0.16, 0.7)


@sound("doors", 2, -19.0)
def table_moved(r, i):
    """The barricade gives way by a hand's breadth."""
    x = np.zeros(ns(0.80))
    put(x, bang_table(r, 0)[:ns(0.4)], 0.0, 0.8)
    put(x, scrape(r, 0), 0.10, 0.9)
    put(x, scrape(r, 1), 0.30, 0.6)
    return fade(x, 0.0, 0.06)


# --------------------------------------------------------------------------
# Desk, blackboard, food
# --------------------------------------------------------------------------
@sound("desk", 4, -31.0)
def pen(r, i):
    """A tick in a box: short down, long up."""
    x = np.zeros(ns(0.30))
    put(x, board(ns(0.03), 620, r, 0.02, 2600, 0.2), 0.0, 0.18)
    for t, d, f0, f1, g in ((0.004, r.uniform(0.045, 0.06), 2600, 1900, 0.7), (0.072, r.uniform(0.11, 0.15), 1900, 3600, 1.0)):
        m = ns(d)
        y = swish(m, r, [(0, f0), (d, f1)], 0.8, 0.8) * (1 + 0.5 * filt(white(m, r), ("lp", 240, 0.7)) * 5)
        put(x, y, t, 0.5 * g)
    return fade(filt(x, ("hp", 350, 0.7)), 0.0005, 0.03)


@sound("desk", 3, -30.0)
def page(r, i):
    d = r.uniform(0.34, 0.44)
    n = ns(d)
    x = swish(n, r, [(0, 1500), (d * 0.45, 4300), (d, 2000)], 0.6, 0.75) * 0.7
    x += crackle(n, r, 900, 3600, 0.6, np.sin(math.pi * np.linspace(0, 1, n) ** 0.7) ** 2, 0.8) * 0.5
    put(x, burst(ns(0.07), r, 620, 0.8, 0.05, 0.004), d * 0.72, 0.35)
    return fade(x, 0.01, 0.06)


@sound("desk", 3, -29.0)
def chalk(r, i):
    x = np.zeros(ns(0.40))
    t = 0.0
    for d in ((0.06, 0.15), (0.12, 0.05), (0.05, 0.05))[i % 3]:
        put(x, board(ns(0.06), r.uniform(980, 1200), r, 0.02, 3000, 0.4), t, 0.7)
        m = ns(d)
        c = stick(m, np.linspace(330, 250, m), r, 0.10, 0.3)
        put(x, ringing(c, modes(ns(0.02), [(1700, 0.7, 0.010), (2900, 0.8, 0.008), (4400, 0.4, 0.006)])) * np.sin(math.pi * np.linspace(0, 1, m) ** 0.6), t + 0.004, 0.16)
        t += d + r.uniform(0.05, 0.08)
    return fade(x, 0.0, 0.03)


@sound("desk", 3, -26.0)
def magnet(r, i):
    """A round magnet jumping onto the steel blackboard."""
    n = ns(0.30)
    x = modes(n, [(640 * r.uniform(0.97, 1.03), 0.8, 0.10), (1130, 0.7, 0.09), (1890, 0.6, 0.07), (3050, 0.45, 0.05), (4700, 0.25, 0.03)], 0.0002)
    put(x, modes(ns(0.08), [(1190, 0.7, 0.04), (2050, 0.5, 0.03), (3300, 0.3, 0.02)], 0.0002), r.uniform(0.018, 0.026), 0.35)
    return small_room(fade(x, 0.0, 0.06), r, 0.08)


@sound("desk", 2, -26.0, pitch=0.0)
def phone(r, i):
    """Somebody's phone, face down on a desk, asking twice."""
    d = 0.40
    x = np.zeros(ns(1.25))
    ir = modes(ns(0.08), [(196, 0.7, 0.05), (352, 0.8, 0.04), (705, 0.5, 0.03), (1410, 0.35, 0.02), (2600, 0.2, 0.012)])
    for t in (0.0, 0.62):
        m = ns(d)
        f = 158 * curve([(0, 0.8), (0.04, 1.0), (d, 1.0)], m)
        body = glide(f) * 0.6 + 0.3 * glide(f * 2, 0.6) + 0.12 * glide(f * 3, 0.2)
        chat = ringing(stick(m, f, r, 0.02, 0.25), ir) * 0.30
        walk = 0.75 + 0.25 * np.sin(TAU * 11 * tl(m) + i)             # it creeps, so the buzz flutters
        put(x, fade((body * 0.5 + chat * walk), 0.012, 0.03), t)
    return fade(x, 0.0, 0.02)


def _chew(r, wet: float) -> np.ndarray:
    n = ns(0.16)
    return crackle(n, r, 700, 1500, 0.6, np.sin(math.pi * np.linspace(0, 1, n)) ** 1.5, 0.7) * 0.5 + burst(n, r, 480, 0.8, 0.10, 0.02) * wet


@sound("desk", 2, -30.0)
def eat_hot(r, i):
    """Soup noodles from a lunch box: chopsticks, one long pull, a breath."""
    x = np.zeros(ns(1.55))
    for t in (0.0, 0.07):
        put(x, modes(ns(0.06), [(2300, 0.7, 0.03), (3700, 0.4, 0.02), (1250, 0.4, 0.03)], 0.0003), t, 0.20)
    m = ns(0.62)
    y = swish(m, r, [(0, 1100), (0.35, 2300), (0.62, 2900)], 0.9, 1.2) * (0.65 + 0.35 * np.sin(TAU * (19 + 4 * i) * tl(m)))
    put(x, y, 0.20, 0.85)
    put(x, _chew(r, 0.5), 0.92, 0.5)
    put(x, _chew(r, 0.5), 1.12, 0.4)
    put(x, thump(ns(0.08), 190, 0.04), 1.38, 0.12)
    return fade(x, 0.001, 0.05)


@sound("desk", 2, -30.0)
def eat_cold(r, i):
    """Tin lid, a spoon that finds the bottom quickly."""
    x = np.zeros(ns(1.2))
    put(x, modes(ns(0.10), [(2100, 0.8, 0.05), (3300, 0.6, 0.04), (5200, 0.3, 0.02)], 0.0002) + burst(ns(0.1), r, 3000, 0.6, 0.03) * 0.4, 0.0, 0.7)
    for t in (0.34, 0.47, 0.80, 0.91):
        m = ns(0.07)
        put(x, ringing(stick(m, np.full(m, 240.0), r, 0.2, 0.4), modes(ns(0.06), [(1750, 0.8, 0.03), (2900, 0.6, 0.02), (4400, 0.4, 0.015)])) * np.sin(math.pi * np.linspace(0, 1, m)), t, 0.14)
    put(x, _chew(r, 0.35), 0.60, 0.5)
    put(x, _chew(r, 0.35), 1.02, 0.4)
    return fade(x, 0.0, 0.05)


@sound("desk", 2, -30.0)
def eat_bread(r, i):
    """Plastic wrapper, soft bread."""
    n = ns(1.2)
    env = curve([(0, 0), (0.03, 1), (0.22, 0.3), (0.30, 0.9), (0.42, 0.05), (1.2, 0.02)], n)
    x = crackle(n, r, 1500, 4600, 0.5, env, 1.0) * 0.6
    for t in (0.62, 0.83, 1.02):
        put(x, _chew(r, 0.35), t, 0.45)
    return fade(x, 0.003, 0.05)


@sound("desk", 2, -30.0)
def bandage(r, i):
    """Tape off the roll, cloth pulled round, a pat."""
    x = np.zeros(ns(1.45))
    m = ns(0.34)
    tape = ringing(stick(m, np.linspace(320, 520, m), r, 0.25, 0.7), modes(ns(0.02), [(2100, 0.7, 0.012), (3500, 0.8, 0.010), (5200, 0.4, 0.007)]))
    put(x, tape * np.linspace(0.4, 1, m), 0.0, 0.20)
    for t in (0.44, 0.70, 0.95):
        k = ns(r.uniform(0.16, 0.22))
        put(x, crackle(k, r, 1900, 1900, 0.5, np.sin(math.pi * np.linspace(0, 1, k)) ** 1.4, 0.5), t, 0.45)
    put(x, burst(ns(0.09), r, 520, 0.8, 0.05, 0.002), 1.24, 0.6)
    return fade(x, 0.001, 0.05)


@sound("desk", 2, -32.0)
def blanket(r, i):
    n = ns(1.3)
    env = curve([(0, 0), (0.12, 1), (0.4, 0.25), (0.62, 0.8), (0.95, 0.1), (1.3, 0)], n) ** 1.3
    x = crackle(n, r, 2600, 1300, 0.5, env, 0.4) * 0.6 + filt(white(n, r), ("bp", 520, 0.6)) * env * 0.35
    put(x, thump(ns(0.2), 72, 0.10) + burst(ns(0.2), r, 260, 0.7, 0.08, 0.004), 1.02, 0.35)
    return fade(x, 0.01, 0.08)


@sound("desk", 2, -28.0)
def rummage(r, i):
    """Going through a crate of cartons and tins."""
    n = ns(1.05)
    env = curve([(0, 0), (0.05, 1), (0.3, 0.4), (0.5, 1), (0.8, 0.4), (1.05, 0)], n)
    x = crackle(n, r, 1300, 2200, 0.5, env, 0.8) * 0.5
    for _ in range(7):
        t = r.uniform(0.02, 0.85)
        put(x, board(ns(0.12), r.uniform(240, 520), r, 0.05, 1800, 0.3) if r.uniform() < 0.6 else modes(ns(0.12), [(r.uniform(1500, 2600), 0.6, 0.05), (r.uniform(3000, 4500), 0.3, 0.03)], 0.0004), t, r.uniform(0.2, 0.5))
    return fade(x, 0.004, 0.06)


@sound("desk", 2, -29.0)
def wires(r, i):
    """Pulling a battery lead off the wall and clipping it on."""
    x = np.zeros(ns(0.5))
    k = ns(0.2)
    put(x, crackle(k, r, 900, 1700, 0.6, np.sin(math.pi * np.linspace(0, 1, k)), 0.6), 0.0, 0.4)
    put(x, plug(r, 0), 0.22, 0.9)
    return fade(x, 0.004, 0.03)


@sound("desk", 3, -30.0)
def dull(r, i):
    """No: hands are full, nothing there, does not fit. A soft double pat."""
    x = np.zeros(ns(0.20))
    for t, g in ((0.0, 1.0), (0.085, 0.7)):
        put(x, thump(ns(0.09), r.uniform(170, 190), 0.045) * 0.6 + burst(ns(0.09), r, 620, 0.8, 0.03, 0.002) * 0.6, t, g)
    return fade(x, 0.001, 0.03)


@sound("desk", 1, -33.0, pitch=0.0)
def pick(r, i):
    n = ns(0.05)
    return fade(modes(n, [(1180, 0.5, 0.030), (2360, 0.16, 0.018), (590, 0.2, 0.03)]), 0.001, 0.015)

