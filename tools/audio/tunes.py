"""Everything else made of the same four notes: the dawn guitar, her last bar, the metronome
that ticks when she is not there, the title loop, the horn lure and the announcement chime."""
from __future__ import annotations

import numpy as np

from band import Strings, amp, body, chime, pad
from dsp import TAU, chorus, curve, db, fade, filt, glide, in_room, limit, loudness, modes, ns, pan, peak, put, rng, room_ir, saturate, shift, white

SLOW = 80.0
B = 60.0 / SLOW                 # 0.75 s
BAR = 4 * B                     # 3 s
TICK_AT = 0.10                  # the metronome's first tick, so its loop joins in the silence between two ticks

# (beat, string, note, beats, strength). High string = 6. Eight bars; the eighth stops one note short.
DAWN = [
    (0.0, 1, 43, 3.9, 0.46), (0.0, 3, 54, 3.0, 0.40), (0.5, 5, 59, 1.9, 0.40), (1.0, 6, 64, 3.2, 0.50), (2.5, 5, 62, 1.6, 0.42), (3.25, 4, 55, 1.2, 0.24),
    (4.0, 2, 45, 3.9, 0.46), (4.0, 3, 54, 3.0, 0.38), (4.5, 5, 59, 1.9, 0.40), (5.0, 6, 64, 3.0, 0.50), (6.5, 5, 61, 1.5, 0.42), (7.25, 4, 57, 1.0, 0.26),
    (8.0, 2, 47, 3.9, 0.44), (8.0, 6, 66, 1.5, 0.46), (8.75, 4, 57, 2.0, 0.24), (9.5, 6, 64, 0.6, 0.36), (10.0, 5, 62, 1.5, 0.42), (11.0, 4, 57, 1.0, 0.34),
    (12.0, 1, 42, 3.9, 0.42), (12.0, 3, 50, 3.0, 0.26), (12.0, 5, 59, 1.0, 0.40), (13.0, 5, 62, 1.0, 0.42), (13.5, 4, 57, 2.0, 0.22), (14.0, 6, 64, 1.9, 0.46),
    (16.0, 1, 43, 3.9, 0.46), (16.0, 5, 66, 1.6, 0.42), (16.5, 6, 71, 0.5, 0.42), (17.0, 6, 76, 1.5, 0.52), (17.75, 3, 50, 2.0, 0.22), (18.5, 6, 74, 1.4, 0.44), (19.25, 4, 59, 0.8, 0.20),
    (20.0, 2, 45, 3.9, 0.46), (20.0, 5, 66, 1.6, 0.40), (20.5, 6, 71, 0.5, 0.42), (21.0, 6, 76, 1.5, 0.52), (21.75, 3, 52, 2.0, 0.22), (22.5, 6, 73, 1.4, 0.44), (23.25, 4, 57, 0.8, 0.20),
    (24.0, 2, 47, 3.9, 0.44), (24.0, 6, 74, 1.5, 0.48), (24.75, 3, 54, 2.0, 0.22), (25.5, 6, 73, 0.5, 0.38), (26.0, 6, 71, 1.0, 0.42), (26.5, 4, 62, 1.0, 0.20), (27.0, 6, 69, 1.0, 0.38),
    (28.0, 2, 45, 3.8, 0.42), (28.0, 5, 66, 1.4, 0.38), (28.5, 6, 71, 0.5, 0.38), (29.0, 6, 76, 2.9, 0.46),
]
TITLE_CHORDS = [
    (43, 50, 59, 62), (45, 52, 61, 64), (47, 54, 57, 62), (50, 57, 62, 66), (43, 50, 59, 62), (45, 52, 57, 61), (42, 52, 57, 61), (47, 54, 62, 66),
    (43, 50, 59, 62), (45, 52, 61, 64), (47, 54, 57, 62), (42, 50, 57, 62), (40, 52, 55, 62), (42, 52, 57, 61), (43, 50, 54, 59), (45, 52, 55, 62),
]
TITLE_TUNE = [                  # bar, beat, note, beats, strength
    (0, 0.0, 66, 0.5, 0.5), (0, 0.5, 71, 0.5, 0.5), (0, 1.0, 76, 1.5, 0.6), (0, 2.5, 74, 3.0, 0.5),
    (2, 0.0, 69, 1.0, 0.4), (2, 1.0, 71, 1.0, 0.42), (2, 2.0, 66, 3.6, 0.46),
    (4, 0.0, 66, 0.5, 0.5), (4, 0.5, 71, 0.5, 0.5), (4, 1.0, 76, 1.5, 0.6), (4, 2.5, 73, 3.0, 0.5),
    (6, 0.0, 69, 0.5, 0.42), (6, 0.5, 73, 0.5, 0.45), (6, 1.0, 78, 1.5, 0.56), (6, 2.5, 76, 1.4, 0.46), (7, 0.0, 74, 3.5, 0.46),
    (8, 0.0, 66, 0.5, 0.46), (8, 0.5, 71, 0.5, 0.46), (8, 1.0, 76, 1.5, 0.56), (8, 2.5, 74, 3.2, 0.46),
    (10, 1.0, 74, 1.0, 0.4), (10, 2.0, 73, 1.0, 0.4), (10, 3.0, 71, 1.0, 0.4), (11, 0.0, 69, 3.6, 0.44),
    (13, 2.0, 64, 1.0, 0.36), (13, 3.0, 66, 1.0, 0.38), (14, 0.0, 71, 3.4, 0.42), (15, 0.0, 69, 1.5, 0.38), (15, 1.5, 64, 2.2, 0.36),
]


def _squeak(r, up: bool) -> np.ndarray:
    """Finger sliding along a wound string between two positions."""
    n = ns(0.10)
    f = np.linspace(1500, 2600, n) if up else np.linspace(2500, 1400, n)
    x = filt(white(n, r), ("bp", 2100, 1.4)) * 0.6 + glide(f) * 0.10 * (1 + 0.6 * white(n, r))
    return fade(x, 0.02, 0.05)


def _wooden(notes, seconds: float, name: str, loop: bool, wet: float, squeaks=()) -> np.ndarray:
    s = Strings(seconds, "nylon", name, 0.006)
    for beat, st, midi, beats, vel in notes:
        thumb = 0.62 if midi < 50 else 1.0         # the tune leads, the bass only holds it up
        s.note(beat * B, st, midi, beats * B, vel * thumb, tight=beat == 0.0)
    x = s.render(loop=loop)
    r = rng(name + " body")
    for at, up in squeaks:
        put(x, _squeak(r, up), at, 0.012, loop=loop)
    if loop:
        x = np.concatenate([x[-ns(0.3):], x])
        x = body(x, r)[ns(0.3):]
    else:
        x = body(x, r)
    return in_room(pan(x, -0.05), room_ir(0.75, r, bright=0.4, pre=0.010, early=9, size=0.030), wet, loop=loop)


def dawn() -> np.ndarray:
    """Eight bars, 24 s. She keeps stopping before the last note."""
    x = _wooden(DAWN, 8 * BAR, "dawn", True, 0.10, [(15.85 * B, True), (23.9 * B, False), (27.85 * B, True)])
    return x * db(-23.0 - loudness(x))


def last_bar() -> np.ndarray:
    """The bar she had not finished: the same three notes, a held breath, and the one that was missing."""
    notes = [
        (0.0, 2, 45, 2.7, 0.44), (0.0, 5, 66, 1.4, 0.40), (0.5, 6, 71, 0.5, 0.42), (1.04, 6, 76, 1.75, 0.52), (1.75, 4, 55, 1.0, 0.22),
        (2.80, 3, 50, 9.0, 0.50), (2.85, 4, 57, 9.0, 0.40), (2.90, 5, 66, 9.0, 0.42), (2.97, 6, 74, 9.0, 0.56), (4.6, 2, 45, 7.0, 0.20), (5.6, 1, 38, 7.0, 0.30),
    ]
    x = _wooden(notes, 8.0, "last bar", False, 0.11)
    return fade(x * db(-22.0 - loudness(x)), 0.0, 2.2)


def metronome() -> np.ndarray:
    """Clockwork metronome on a school desk, same tempo as the guitar that is not there. Two bars."""
    r = rng("metronome")
    n = ns(2 * BAR)
    x = np.zeros(n)
    for i in range(8):
        tick = i % 2 == 0
        k = ns(0.16)
        f = (1.0 if tick else 0.86) * r.uniform(0.997, 1.003)
        y = modes(k, [(1420 * f, 0.55, 0.030), (2310 * f, 0.85, 0.034), (3270 * f, 0.50, 0.026), (4890 * f, 0.26, 0.018), (610 * f, 0.40, 0.045), (212, 0.45, 0.070), (7100 * f, 0.10, 0.012)])
        y[:40] += white(40, r) * np.linspace(0.5, 0, 40)
        y += 0.06 * modes(k, [(5230, 1.0, 0.13), (6410, 0.6, 0.10)])           # the spring sings a little
        put(x, y * r.uniform(0.94, 1.0) * (1.0 if tick else 0.86), i * B, loop=True)
        whirr = filt(white(ns(0.05), r), ("bp", 3800, 1.5)) * 0.035
        put(x, fade(whirr, 0.01, 0.03), i * B + B * 0.52, loop=True)
    y = in_room(x, room_ir(0.7, r, bright=0.45, pre=0.008, early=9, size=0.028), 0.10, loop=True)
    return peak(np.roll(y, ns(TICK_AT), axis=-1), -7.0)


def title() -> np.ndarray:
    """Sixteen slow bars, 48 s: a pad, a few guitar notes, room between them."""
    r = rng("title")
    sec = 16 * BAR
    n = ns(sec)
    bed = pad([(i * BAR - 0.35, BAR, ch) for i, ch in enumerate(TITLE_CHORDS)], sec, "title", soft=700.0, swell=1.6)
    pick = Strings(sec, "clean", "title pick", 0.008)
    for i, ch in enumerate(TITLE_CHORDS):
        busy = any(q[0] == i and q[1] < 1.0 for q in TITLE_TUNE)
        for j, (beat, k) in enumerate(((0.0, 0), (1.5, 1), (2.0, 2), (3.0, 3)) if not busy else ((0.0, 0), (3.0, 2), (3.5, 1))):
            pick.note(i * BAR + beat * B, k + 1, ch[k], 3.2 * B if k == 0 else 2.4 * B, (0.40, 0.28, 0.30, 0.26)[j])
    tune = Strings(sec, "clean", "title tune", 0.008)
    for bar, beat, midi, beats, vel in TITLE_TUNE:
        tune.note(bar * BAR + beat * B, 6, midi, beats * B, vel)

    def wrapped(s: Strings, dark: float) -> np.ndarray:
        x = s.render(loop=True)
        x = np.concatenate([x[-ns(0.4):], x])
        return amp(x, 0.8, dark)[ns(0.4):]

    low, high = wrapped(pick, 3600), wrapped(tune, 4200)
    echo = high.copy()
    tap = high
    for i in range(1, 6):
        tap = filt(np.roll(tap, ns(1.5 * B)), ("lp", 2100, 0.6), ("hp", 250, 0.6), loop=True) * (0.42 if i == 1 else 0.55)
        echo = echo + tap
    high = chorus(echo, r, depth=0.0018, mix=0.45, turns=23)
    low = chorus(low, r, depth=0.0015, mix=0.40, turns=19)

    def at(x: np.ndarray, lufs: float) -> np.ndarray:
        return x * db(lufs - loudness(x))

    mix = at(filt(bed, ("hp", 90, 0.7), ("lp", 1800, 0.6), loop=True), -28.0) + at(low, -26.5) + at(high, -23.5)
    mix = in_room(mix, room_ir(2.4, r, bright=0.28, pre=0.03, early=6, size=0.07), 0.12, loop=True)
    # gentle movement so a minute of it never sits still
    mix = mix * (1 + 0.05 * np.sin(TAU * 3 * np.arange(n) / n))
    return limit(mix * db(-21.0 - loudness(mix)), -3.0)


def horn() -> np.ndarray:
    """The motif three times through a grey horn speaker on a pole: 6.4 s, loud, thin, a bit broken."""
    r = rng("horn")
    n = ns(6.4)
    x = np.zeros(n)
    for rep in range(3):
        for i, m in enumerate((78, 83, 88, 86)):
            at = 0.16 + rep * 2.0 + (0.0, 0.25, 0.5, 1.25)[i]
            length = (0.55, 0.55, 1.0, 1.0)[i]
            put(x, chime(m, length, 1.0) + 0.25 * chime(m - 12, length, 1.0), at)
    whoop = glide(curve([(0, 1450), (0.10, 1680), (0.16, 1650)], ns(0.16))) * np.hanning(ns(0.16)) * 0.30
    put(x, whoop, 0.0)
    x[:200] += white(200, r) * 0.25 * np.linspace(1, 0, 200)
    x = filt(x, ("hp", 520, 0.8), ("lp", 3600, 0.8))
    x = saturate(x, 5.0, 0.22)
    x = filt(x, ("hp", 480, 0.9), ("hp", 420, 0.7), ("pk", 950, 3.0, 5.0), ("pk", 1850, 3.5, 5.0), ("pk", 2900, 3.0, 4.0), ("lp", 4200, 0.9), ("lp", 5000, 0.7))
    x += filt(white(n, r), ("bp", 2200, 0.8)) * 0.006 * curve([(0, 1), (6.2, 1), (6.4, 0)], n)
    out = np.zeros(ns(7.4))
    out[:n] = x
    for lag, g in ((0.118, 0.26), (0.245, 0.17), (0.402, 0.10)):              # slap from the buildings
        out += g * filt(shift(np.pad(x, (0, ns(1.0))), ns(lag)), ("lp", 1900, 0.6))
    return limit(fade(peak(out, -2.0), 0.0, 0.4) * 1.25, -2.0)


def announcement_chime() -> np.ndarray:
    """School PA chime: the motif backwards. 3.1 s."""
    r = rng("chime")
    n = ns(3.1)
    x = np.zeros(n)
    x[:120] += white(120, r) * 0.05
    for i, m in enumerate((74, 76, 71, 66)):
        put(x, chime(m, 1.6, 1.0, wood=0.35), 0.06 + 0.44 * i)
    x = filt(x, ("hp", 300, 0.8), ("pk", 1100, 1.2, 3.0), ("lp", 4300, 0.8), ("lp", 5200, 0.7))
    x = saturate(x, 1.6, 0.1)
    out = in_room(x, room_ir(1.3, r, bright=0.3, pre=0.05, early=5, size=0.16), 0.16)
    return peak(fade(out, 0.0, 0.5), -4.0)


def ui_note(kind: str) -> np.ndarray:
    """Menu sounds from the motif: two notes up to accept, the same two down to leave."""
    if kind == "move":
        n = ns(0.055)
        return fade(modes(n, [(1180, 0.5, 0.030), (2360, 0.16, 0.018), (590, 0.2, 0.03)]), 0.001, 0.015) * 0.5
    a, b = ((78, 83) if kind == "ok" else (83, 78)) if kind != "no" else (71, 70)
    x = np.zeros(ns(0.42))
    put(x, chime(a, 0.22, 0.8, wood=0.7), 0.0)
    put(x, chime(b, 0.34, 0.9, wood=0.7), 0.075)
    return fade(x, 0.0, 0.08)


