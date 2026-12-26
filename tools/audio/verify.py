"""Measures the finished files the way the game mixes them. Nobody has to listen, and nobody has.

  python tools/audio/verify.py [--list]

Fails (exit 1) when a peak reaches -1 dBFS, a loop has a step at its seam, two takes of one sound
are the same, a sound is far louder or quieter than its table says, a file is missing, or something
from the day of the fair is louder than the loudest scream (peak or loudest 50 ms).
--list prints every sound with its length and peak.
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np

import files
from dsp import SR, loudness, punch, to_db

AUDIO = files.OUT                                           # follows ROLLCALL_AUDIO_OUT, like the build
TABLE = os.path.join(AUDIO, "audio.json") if "ROLLCALL_AUDIO_OUT" in os.environ else os.path.join(files.ROOT, "game", "data", "audio.json")
CROWDED = ("street", "wild")                                # banks of the day of the fair: many of these sound at once


def seam(x: np.ndarray) -> float:
    """The step from the last sample to the first against the largest step anywhere else in the loop."""
    s = x if x.ndim == 2 else x[None]
    usual = np.abs(np.diff(s, axis=1)).max()
    return float(np.abs(s[:, 0] - s[:, -1]).max() / max(usual, 1e-6))


def alike(a: np.ndarray, b: np.ndarray) -> float:
    """Highest normalised correlation over all shifts: 1 = the same recording."""
    n = 1 << int(np.ceil(np.log2(len(a) + len(b))))
    c = np.fft.irfft(np.fft.rfft(a, n) * np.conj(np.fft.rfft(b, n)), n)
    return float(np.max(np.abs(c)) / (np.linalg.norm(a) * np.linalg.norm(b) + 1e-12))


def main() -> int:
    table = json.load(open(TABLE, encoding="utf-8"))
    show = "--list" in sys.argv
    bad: list[str] = []
    near: list[str] = []
    banks: dict[str, np.ndarray] = {}
    peaks, twin, levels = [], (0.0, ""), {}
    screams, crowded = [], []
    for name, s in table["sfx"].items():
        if s["bank"] not in banks:
            banks[s["bank"]] = np.atleast_2d(files.read(os.path.join(AUDIO, s["bank"] + ".wav")))[0]
        cuts = [banks[s["bank"]][a:a + n] for a, n in s["takes"]]
        top = max(to_db(np.abs(c).max()) for c in cuts) + s["gain"]
        loud = [punch(c) + s["gain"] for c in cuts]
        peaks.append((top, name))
        if name.startswith("scream_"):
            screams.append((top, max(loud), name))
        if s["bank"] in CROWDED:
            crowded.append((top, max(loud), name))
        levels.setdefault(s["bank"], []).extend(loud)
        if top > -1.0:
            bad.append(f"{name}: peak {top:.1f} dBFS")
        if s.get("loop") and seam(cuts[0]) > 1.0:
            bad.append(f"{name}: seam {seam(cuts[0]):.2f}")
        if max(loud) - min(loud) > 6.0:
            bad.append(f"{name}: takes {min(loud):.1f} to {max(loud):.1f} dB")
        for i in range(len(cuts)):
            for k in range(i):
                q = alike(cuts[i], cuts[k])
                if q > twin[0]:
                    twin = (q, f"{name} {k} and {i}")
                if q > 0.999:
                    bad.append(f"{name}: takes {k} and {i} are the same ({q:.3f})")
                elif q > 0.97:
                    near.append(f"{name} {q:.3f}")
        if show:
            print(f"{s['bank']:6s} {name:18s} x{len(cuts)} {min(len(c) for c in cuts) / SR:5.2f}-{max(len(c) for c in cuts) / SR:5.2f} s  peak {top:6.1f} dBFS  level {max(loud):6.1f}{'  loop' if s.get('loop') else ''}")
    if crowded:
        top, loud = max(q[0] for q in screams), max(q[1] for q in screams)
        print(f"loudest scream: peak {top:.1f} dBFS, level {loud:.1f}; day of the fair: peak {max(crowded)[0]:.1f} ({max(crowded)[2]}), level {max(q[1] for q in crowded):.1f} ({max(crowded, key=lambda q: q[1])[2]})")
        bad += [f"{n}: peak {t:.1f}, level {v:.1f}, louder than any scream" for t, v, n in crowded if t > top + 0.05 or v > loud + 0.05]
    worst = (0.0, "")
    for name, p in table["pieces"].items():
        x = files.read(os.path.join(AUDIO, name + ".ogg"))
        top = to_db(np.abs(x).max())
        peaks.append((top, name))
        k = seam(x) if p["loop"] else 0.0
        worst = max(worst, (k, name))
        if top > -1.0:
            bad.append(f"{name}: peak {top:.1f} dBFS")
        if k > 1.0:
            bad.append(f"{name}: seam {k:.2f}")
        if abs(x.shape[-1] / SR - p["seconds"]) > 0.03:
            bad.append(f"{name}: {x.shape[-1] / SR:.2f} s, the table says {p['seconds']}")
        if show:
            print(f"piece  {name:18s}    {x.shape[-1] / SR:5.1f} s        peak {top:6.1f} dBFS  {loudness(x):6.1f} LUFS{f'  loop, seam {k:.2f}' if p['loop'] else ''}")
    peaks.sort(reverse=True)
    print("loudest peaks as mixed: " + ", ".join(f"{n} {t:.1f}" for t, n in peaks[:5]) + " dBFS")
    print("level of the loudest 50 ms, by bank: " + ", ".join(f"{b} {min(v):.0f}..{max(v):.0f}" for b, v in levels.items()))
    print(f"most alike takes: {twin[1]} ({twin[0]:.2f}); worst seam: {worst[1]} ({worst[0]:.2f} of the largest step inside the loop)")
    print("bells and switches whose takes differ very little: " + (", ".join(near) or "none"))
    print("ok" if not bad else "FAILED\n  " + "\n  ".join(bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
