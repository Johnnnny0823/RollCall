"""The festival song: exactly thirty seconds at 120 beats a minute.

The tune is built on four notes, F#4 B4 E5 D5: two leaps of a fourth and one step back home
(short short long, then an early fourth note). Beat 1 of every section is a real downbeat:
0 intro, 4 verse, 13 chorus, 26 outro. The verse is four bars and a half; the half bar is the
snare build into the chorus. The outro plays the motif once more and stops before its last
note: that note is what is missing the next morning.
"""
from __future__ import annotations

import numpy as np

from band import Kit, Strings, amp
from dsp import SR, chorus, curve, db, fade, filt, in_room, limit, loudness, ns, pan, rng, room_ir, saturate, shift, squeeze

BPM = 120.0
BEAT = 60.0 / BPM
LENGTH = 30.0
SECTIONS = [("intro", 0.0, 4.0), ("verse", 4.0, 13.0), ("chorus", 13.0, 26.0), ("outro", 26.0, 30.0)]
MOTIF = (66, 71, 76, 74)                       # F#4 B4 E5 D5
MOTIF_AT = (0.0, 0.5, 1.0, 2.5)                # beats

# chord shapes, low E string first
G = (43, 50, 55, 59, 62, None)                 # no high G: it would rub against the F# of the tune
A = (None, 45, 52, 57, 61, 64)
FSM = (42, 49, 52, 57, 61, 66)
BM = (None, 47, 54, 57, 62, 66)
ASUS = (None, 45, 52, 57, 62, 64)

VERSE_ARP = [                                  # eighth notes, let ring: (string, note)
    [(3, 50), (4, 57), (6, 64), (5, 62), (6, 66), (5, 62), (6, 64), (4, 57)],
    [(2, 49), (4, 57), (6, 64), (5, 61), (6, 64), (5, 61), (4, 57), (6, 64)],
    [(2, 47), (3, 54), (4, 57), (5, 62), (6, 66), (5, 62), (4, 57), (5, 62)],
    [(1, 43), (3, 50), (4, 55), (5, 59), (6, 66), (5, 59), (4, 55), (5, 59)],
    [(2, 45), (4, 55), (5, 62), (6, 64)],
]
VERSE_LEAD = [                                 # beat in verse, note, beats, strength: the motif without its first note
    (2.0, 71, 0.5, 0.50), (2.5, 76, 1.0, 0.58), (3.5, 74, 0.5, 0.50), (4.0, 73, 2.2, 0.55), (6.5, 69, 1.2, 0.42),
    (10.0, 71, 0.5, 0.50), (10.5, 76, 1.0, 0.60), (11.5, 74, 0.5, 0.52), (12.0, 71, 1.4, 0.55), (13.5, 69, 0.5, 0.45), (14.0, 66, 1.9, 0.48),
]
CHORUS_LEAD = [                                # beat in chorus, note, beats
    (0.0, 66, 0.5), (0.5, 71, 0.5), (1.0, 76, 1.5), (2.5, 74, 1.45),
    (4.0, 66, 0.5), (4.5, 71, 0.5), (5.0, 76, 1.5), (6.5, 73, 1.0), (7.5, 69, 0.5),
    (8.0, 69, 0.5), (8.5, 73, 0.5), (9.0, 78, 1.5), (10.5, 76, 1.45),
    (12.0, 74, 1.0), (13.0, 73, 0.5), (13.5, 71, 1.4), (15.0, 69, 0.5), (15.5, 71, 0.5),
    (16.0, 66, 0.5), (16.5, 71, 0.5), (17.0, 76, 1.5), (18.5, 74, 1.45),
    (20.0, 76, 0.5), (20.5, 78, 0.5), (21.0, 79, 1.0), (22.0, 78, 0.5), (22.5, 76, 0.5), (23.0, 73, 0.95),
    (24.0, 76, 0.45), (24.5, 76, 0.45), (25.0, 81, 0.55),
]
SECOND = [                                     # a second singer below, only in the second half
    (16.0, 62, 0.5), (16.5, 67, 0.5), (17.0, 71, 1.5), (18.5, 71, 1.45),
    (20.0, 73, 0.5), (20.5, 74, 0.5), (21.0, 76, 1.0), (22.0, 74, 0.5), (22.5, 73, 0.5), (23.0, 69, 0.95),
    (24.0, 73, 0.45), (24.5, 73, 0.45), (25.0, 76, 0.55),
]
# the motif as a ringing 3+3+2 figure, bent to each chord: G A F#m7 Bm7 G A
RINGING = [(66, 71, 76, 66, 71, 76, 74, 71), (66, 71, 76, 66, 71, 76, 73, 69), (66, 69, 76, 66, 69, 76, 73, 69),
           (66, 71, 74, 66, 71, 74, 73, 71), (66, 71, 76, 66, 71, 76, 74, 71), (64, 71, 76, 64, 71, 76, 73, 69)]
CHORUS_CHORDS = [(0, G, 31), (4, A, 33), (8, FSM, 30), (12, BM, 35), (16, G, 31), (20, A, 33), (24, A, 33)]


def _bass(b: Strings) -> None:
    for bar, root in enumerate((38, 37, 35, 31)):
        t = 4.0 + bar * 2.0
        after = (37, 35, 33, 33)[bar]
        b.note(t, 0, root, 0.70, 0.62, tight=True)
        b.note(t + 0.75, 0, root, 0.22, 0.45)
        b.note(t + 1.0, 0, root, 0.70, 0.56)
        b.note(t + 1.75, 0, after, 0.24, 0.48)
    for i in range(3):
        b.note(12.0 + i * 0.25, 0, 33, 0.20, 0.50 + 0.10 * i)
    for start, _, root in CHORUS_CHORDS:
        t = 13.0 + start * BEAT
        if start == 24:
            for k in (0.0, 0.25, 0.5):
                b.note(t + k, 0, root, 0.17 if k < 0.5 else 0.22, 0.95, tight=True)
            continue
        for i in range(8):
            up = 12 if i in (3, 7) else 0
            b.note(t + i * 0.25, 0, root + up, 0.235, 0.92 if i % 2 == 0 else 0.76, tight=i == 0)


def _drums(k: Kit) -> None:
    for i in range(4):                                    # intro: only a foot on the hi-hat
        k.hit(0.5 + i, "foot", 0.35 + 0.05 * i)
    k.hit(3.5, "snare", 0.10)
    k.hit(3.75, "snare", 0.16)
    for bar in range(4):                                  # verse: side stick, quiet hats
        t = 4.0 + bar * 2.0
        k.hit(t, "kick", 0.52, tight=True)
        k.hit(t + 1.25, "kick", 0.42)
        k.hit(t + 0.5, "rim", 0.46)
        k.hit(t + 1.5, "rim", 0.50)
        for i in range(8):
            k.hit(t + i * 0.25, "hat", 0.42 if i % 2 == 0 else 0.26, tight=i == 0)
    for i in range(7):                                    # half bar of build, then a breath
        k.hit(12.0 + i * 0.125, "snare", 0.10 + 0.055 * i)
    k.hit(12.0, "kick", 0.45)
    k.hit(12.5, "kick", 0.5)
    for bar in range(6):                                  # chorus
        t = 13.0 + bar * 2.0
        if bar in (0, 4):
            k.hit(t, "crash", 1.0, tight=True)
            k.hit(t, "crash2", 0.8, tight=True)
        for x in ((0.0, 1.0, 1.25) if bar % 2 == 0 else (0.0, 0.75, 1.0, 1.25)):
            k.hit(t + x, "kick", 1.0 if x == 0.0 else 0.88, tight=x == 0.0)
        if bar == 3:                                      # fill round the kit into the second half
            k.hit(t + 0.5, "snare", 0.95)
            for i, d in enumerate(("snare", "snare", "tom1", "tom1", "tom2", "tom2", "tom3", "tom3")):
                k.hit(t + 1.0 + i * 0.125, d, 0.62 + 0.045 * i)
            for i in range(4):
                k.hit(t + i * 0.25, "open", 0.9 if i % 2 == 0 else 0.6)
            continue
        k.hit(t + 0.5, "snare", 1.0)
        k.hit(t + 1.5, "snare", 1.0)
        if bar % 2 == 1:
            k.hit(t + 1.875, "snare", 0.32)
        for i in range(8):
            if not (i == 0 and bar in (0, 4)):
                k.hit(t + i * 0.25, "open", 0.95 if i % 2 == 0 else 0.62)
    for x in (0.0, 0.25, 0.5):                            # three stops, hand on the cymbals
        k.hit(25.0 + x, "kick", 1.0, tight=True)
        k.hit(25.0 + x, "snare", 0.95, tight=True)
        k.hit(25.0 + x, "crash", 0.85, tight=True, cut=0.16 if x < 0.5 else 0.24)


def _tune(row, t0: float, name: str, vel=0.8, octave: float = 0.0, kind: str = "lead") -> np.ndarray:
    """One singing string with vibrato on the long notes. The motif's big leaps are slid into."""
    s = Strings(LENGTH, kind, "tune " + name, 0.003)
    for q in row:
        at, midi, beats = q[0], q[1], q[2]
        v = q[3] if len(q) > 3 else vel
        s.note(t0 + at * BEAT, 1, midi + octave, beats * BEAT + 0.02, v, tight=at == 0.0)
    x = s.render()
    # vibrato grows inside each long note and is back to nothing before the next one
    depth = np.zeros(len(x))
    for q in row:
        if q[2] >= 1.0:
            a, b = ns(t0 + (q[0] + 0.45) * BEAT), ns(t0 + (q[0] + q[2]) * BEAT)
            depth[a:b] = np.sin(np.pi * np.linspace(0, 1, b - a)) ** 0.6
    t = np.arange(len(x))
    lag = depth * 0.00020 * SR * (1 - np.cos(2 * np.pi * 5.6 * t / SR))
    return np.interp(t - lag, t, x)


def _echo(x: np.ndarray, time: float, feed: float, wet: float) -> np.ndarray:
    """Tape-style repeats, each one darker."""
    y, tap = x.copy(), x
    for i in range(1, 5):
        tap = filt(shift(tap, time * SR), ("lp", 2600, 0.6), ("hp", 220, 0.6)) * (wet if i == 1 else feed)
        y = y + tap
    return y


def _balance(x: np.ndarray, want: dict) -> np.ndarray:
    """Bring a part to the wanted LUFS in each section it plays in; it is silent elsewhere."""
    gain = np.zeros(x.shape[-1])
    k = ns(0.004)
    for name, a, z in SECTIONS:
        if name in want:
            g = db(want[name] - loudness(x[:, ns(a):ns(z)]))
            gain[ns(a):ns(z)] = g
            i = ns(a)
            if i:
                gain[i - k:i] = np.linspace(gain[i - k - 1], g, k)
        else:                                  # let the last chord ring over the bar line
            i = ns(a)
            if i:
                m = min(ns(0.6), len(gain) - i)
                gain[i:i + m] = gain[i - 1] * np.linspace(1, 0, m) ** 2
    return x * gain


def build() -> dict:
    r = rng("song")
    n = ns(LENGTH)

    # --- guitars -----------------------------------------------------------
    solo = Strings(LENGTH, "clean", "solo", 0.004)         # intro and outro: one guitar, both octaves of the motif
    for t0, notes in ((0.0, (66, 71, 76, 74)), (2.0, (66, 71, 76, 73)), (26.0, (66, 71, 76, 74)), (28.0, (66, 71, 76))):
        out = t0 >= 26.0
        for i, m in enumerate(notes):
            at = t0 + MOTIF_AT[i] * BEAT
            last = i == len(notes) - 1
            solo.note(at, 6 if i % 2 == 0 else 7, m, 2.2 if (out and last) else (2.0 - MOTIF_AT[i] * BEAT), (0.66, 0.62, 0.74, 0.62)[i] * (0.92 if out else 1.0), tight=i == 0)
            solo.note(at, (3, 5, 8, 5)[i], m - 12, min(1.6, t0 + 1.98 - at), 0.40, tight=i == 0)
    solo.note(0.0, 1, 43, 1.95, 0.52, tight=True)
    solo.note(0.0, 4, 50, 1.9, 0.34, tight=True)
    solo.note(2.0, 2, 45, 1.95, 0.52, tight=True)
    solo.note(2.0, 4, 52, 1.9, 0.36)
    solo.strum(26.0, (43, 50, 55, 59, None, None), 2.0, 0.42, spread=0.05, tight=True)
    solo.strum(28.0, (None, 45, 52, 55, 62, None), 2.0, 0.44, spread=0.07, tight=True)

    arp = Strings(LENGTH, "clean", "arp", 0.004)
    for bar, row in enumerate(VERSE_ARP):
        for i, (s, m) in enumerate(row):
            left = 2.02 - i * 0.25                         # nothing rings on into the next chord
            arp.note(4.0 + bar * 2.0 + i * 0.25, s, m, min(left, 1.3 if s > 2 else 1.9), 0.52 if i == 0 else (0.40 if i % 2 else 0.45), tight=i == 0)
    for bar, figure in enumerate(RINGING):
        for i, m in enumerate(figure):
            arp.note(13.0 + bar * 2.0 + i * 0.25, 6 if m > 72 else (5 if m > 67 else 4), m, min(0.7, 2.02 - i * 0.25), 0.70 if i in (0, 3, 6) else 0.56, tight=i == 0)

    left = Strings(LENGTH, "drive", "rhythm left", 0.004)
    right = Strings(LENGTH, "drive", "rhythm right", 0.005)
    for start, shape, _ in CHORUS_CHORDS:
        t = 13.0 + start * BEAT
        low = [m if i < 4 else None for i, m in enumerate(shape)]
        if start == 24:
            for k in (0.0, 0.25, 0.5):
                left.strum(t + k, shape, 0.17 if k < 0.5 else 0.24, 0.95, spread=0.008, tight=True)
                right.strum(t + k, low, 0.17 if k < 0.5 else 0.24, 0.95, spread=0.006, tight=True)
            continue
        for i, v in ((0, 0.95), (2, 0.72), (3, 0.55), (5, 0.62), (6, 0.80), (7, 0.55)):
            up = i % 2 == 1
            left.strum(t + i * 0.25, shape, 0.46, v, up=up, top=4 if up else 0, tight=i == 0)
        for i, v in ((0, 0.95), (3, 0.70), (6, 0.80)):     # power chords, long
            right.strum(t + i * 0.25, low, 0.72, v, spread=0.008, tight=i == 0)

    verse_tune = _tune(VERSE_LEAD, 4.0, "verse", kind="clean")
    lead = _tune(CHORUS_LEAD, 13.0, "lead")
    high = _tune(CHORUS_LEAD, 13.0, "high", vel=0.7, octave=12.0)
    alto = _tune(SECOND, 13.0, "second", vel=0.7)

    # --- rhythm section ------------------------------------------------------
    b = Strings(LENGTH, "bass", "bass", 0.003)
    _bass(b)
    kit = Kit(LENGTH, "song")
    _drums(kit)

    # --- tone ----------------------------------------------------------------
    clean = chorus(amp(solo.render(), 0.9), r, depth=0.0016, rate=0.55, mix=0.42)
    shimmer = chorus(amp(arp.render(), 0.9, 6000), r, depth=0.0019, rate=0.8, mix=0.5)
    scoop = (("pk", 1450, 0.7, -4.5), ("pk", 210, 0.8, 1.5))   # leaves the middle to the tune
    crunch_l = filt(amp(left.render(), 3.6, 5000), *scoop)
    crunch_r = filt(amp(right.render(), 4.2, 4400), *scoop)
    soft_tune = _echo(amp(verse_tune, 1.0), 0.375, 0.42, 0.30)
    big_tune = amp(lead, 6.0, 4600) + 0.34 * amp(high, 3.0, 5200)
    # the second half answers an octave up
    half = curve([(0, 0), (20.98, 0), (21.0, 1), (30, 1)], n)
    big_tune = big_tune * (1 - 0.12 * half) + 0.38 * half * amp(high, 5.0, 5000)
    big_tune = _echo(filt(big_tune, ("pk", 1300, 0.7, -2.0)), 0.375, 0.30, 0.16)
    second = amp(alto, 4.5, 4200)
    low = b.render()
    low = filt(low, ("lp", 900, 0.6)) + 0.55 * filt(saturate(low, 3.5), ("hp", 260, 0.7), ("lp", 2400, 0.7))
    low = filt(low, ("hp", 34, 0.7), ("ls", 110, 0.7, 3.0))

    # --- balance: every part is set to a measured loudness, section by section -----
    parts = {
        "solo": _balance(clean, {"intro": -20.0, "verse": -34.0, "outro": -20.0}),
        "arp": _balance(shimmer * np.array([[0.82], [1.15]]), {"verse": -21.5, "chorus": -25.0}),
        "rhythm": _balance(pan(crunch_l, -0.62) + pan(crunch_r, 0.60) * 0.95, {"chorus": -18.0}),
        "verse tune": _balance(pan(soft_tune, 0.12), {"verse": -21.0}),
        "lead": _balance(pan(big_tune, 0.04), {"chorus": -16.0}),
        "second": _balance(pan(second, -0.24), {"chorus": -25.5}),
        "bass": _balance(pan(low, 0.0), {"verse": -23.0, "chorus": -18.5}),
        "drums": _balance(kit.out, {"intro": -34.0, "verse": -24.0, "chorus": -14.5}),
    }
    mix = sum(parts.values())
    ir = room_ir(0.62, rng("song room"), bright=0.32, pre=0.014, early=8, size=0.035)
    mix = in_room(mix, ir, 0.085)
    out = squeeze(mix, -19.0, 2.2, 0.010, 0.14)

    # section levels in dBFS RMS; the chorus is the one that carries across the field
    want = {"intro": -25.5, "verse": -22.0, "chorus": -13.8, "outro": -24.5}
    gain = np.ones(n)
    for name, a, z in SECTIONS:
        part = out[:, ns(a):ns(z)]
        g = db(want[name]) / np.sqrt(np.mean(part ** 2))
        gain[ns(a):ns(z)] = g
    gain *= curve([(0, 1), (12.86, 1), (12.90, 0.45), (12.992, 0.45), (13.0, 1), (30, 1)], n)     # the band breathes in
    k = ns(0.006)                                          # 6 ms ramps, ending on the downbeat
    for _, a, _z in SECTIONS[1:]:
        i = ns(a)
        gain[i - k:i] = np.linspace(gain[i - k - 1], gain[i], k)
    out = filt(out * gain, ("hp", 32, 0.7), ("hs", 7500, 0.7, 1.0))
    # tube hiss and mains hum of the combo, only noticeable when the band stops
    hiss = filt(r.standard_normal((2, n)), ("hp", 900, 0.7), ("lp", 6500, 0.7)) * db(-73) + db(-70) * np.sin(2 * np.pi * 120 * np.arange(n) / SR)
    out = limit(out + hiss, -1.6)
    out = fade(out, 0.0, 0.32)
    return {"audio": out, "stems": parts}


def envelope(x: np.ndarray, rate: int = 20) -> list[float]:
    """RMS of each 50 ms, as a share of the loudest one. Drives the speaker's level meter."""
    p = np.mean(x ** 2, axis=0) if x.ndim == 2 else x ** 2
    k = SR // rate
    e = np.sqrt(p[:len(p) // k * k].reshape(-1, k).mean(axis=1))
    return [round(float(v), 3) for v in e / e.max()]


def beats() -> list[float]:
    return [round(i * BEAT, 4) for i in range(int(LENGTH / BEAT))]
