"""Makes every sound of the game from nothing:  python tools/audio/build.py [names...]

Writes game/assets/audio/* and game/data/audio.json; with names, only those banks and pieces and their
rows in the table. Same code, same bytes: every random stream
is seeded by the name of the sound it belongs to. ffmpeg is only the Ogg Vorbis encoder.

Long pieces are one Ogg file each. Short sounds are packed into a few WAV banks. Inside a bank
every take starts on a multiple of 5120 samples, because the engine stores imported WAVs in
blocks of that size and can then cut a take out without unpacking the file.
"""
from __future__ import annotations

import os

os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")          # six workers, one thread each

import hashlib
import json
import sys
import time
from concurrent.futures import ProcessPoolExecutor, as_completed

import numpy as np

import ambience
import files
import objects
import people                                               # registers its sounds in objects.BOOK
import belongings                                           # so does this one, later: older sounds keep their place in the banks
import dread                                                # what 0.3.1 added, again in a bank of its own
import outbreak                                             # and this one, into two banks of its own
import street                                               # version 0.4: things on the day of the fair
import wild                                                 # and throats
import club                                                 # version 0.6: what the clubs leave behind
import campus                                               # version 0.7: the bell and the water of the new campus
import fair
import places
import song
import tunes
from dsp import SR, db, loudness, punch, rng, to_db

BLOCK = 5120
WORKERS = 6
DATA = os.path.join(files.OUT, "audio.json") if "ROLLCALL_AUDIO_OUT" in os.environ else os.path.join(files.ROOT, "game", "data", "audio.json")

# name: (maker, Ogg quality, loops, slowest first)
PIECES = {
    "song": (song.build, 6.0, False),
    "title": (tunes.title, 5.0, True),
    "birds": (ambience.birds, 4.0, True),
    "day": (ambience.day, 4.0, True),
    "rain_heavy": (ambience.rain_heavy, 4.0, True),
    "rain_light": (ambience.rain_light, 4.0, True),
    "rain_roof": (ambience.rain_roof, 4.0, True),
    "wind": (ambience.wind, 4.0, True),
    "drone": (ambience.drone, 3.0, True),
    "tension": (ambience.tension, 3.0, True),
    "siren": (ambience.siren, 4.0, False),
    "crowd": (ambience.crowd, 4.0, True),
    "thunder_0": (lambda: ambience.thunder(0), 4.0, False),
    "thunder_1": (lambda: ambience.thunder(1), 3.0, False),
    "thunder_2": (lambda: ambience.thunder(2), 4.0, False),
    "dawn": (tunes.dawn, 5.0, True),
    "last_bar": (tunes.last_bar, 5.0, False),
    "metronome": (tunes.metronome, 4.0, True),
    "horn": (tunes.horn, 4.0, False),
    "chime": (tunes.announcement_chime, 4.0, False),
    "room": (ambience.room, 3.0, True),
    "bell": (ambience.bell, 4.0, False),
    "blackout": (ambience.blackout, 5.0, False),
    **places.PIECES,
    **fair.PIECES,
}
MOST = 1.5             # dB; the files peak at -3 dBFS, so nothing is ever mixed above -1.5
BANKS = ["steps", "gear", "doors", "body", "sick", "voice", "desk", "dread", "scene", "cry", "street", "wild", "club", "campus"]
SLOW = ["wild", "scene", "cry", "street"]


def make_piece(name: str) -> dict:
    make, quality, loop = PIECES[name]
    x = make()
    extra = {}
    if name == "song":
        x = x["audio"]
        extra["env"] = song.envelope(x)
    files.write_ogg(os.path.join(files.OUT, name + ".ogg"), x, quality)
    return {"seconds": round(x.shape[-1] / SR, 4), "loop": loop, "lufs": round(loudness(x), 1), **extra}


def make_bank(bank: str) -> dict:
    rows, parts, at = {}, [], 0
    for name, q in objects.BOOK.items():
        if q["bank"] != bank:
            continue
        r = rng("level " + name)
        takes = []
        for i in range(q["takes"]):
            x = objects.finish(q["make"](rng(f"{name} {i}"), i), q["loop"])
            takes.append(x * db(-punch(x) + r.uniform(-0.7, 0.7) * (q["takes"] > 1)))
        top = max(float(np.max(np.abs(x))) for x in takes)
        lift = db(-3.0) / top                               # fill the 16 bits; the mix level goes in the table
        cuts = []
        for x in takes:
            room = -(-len(x) // BLOCK) * BLOCK
            if q["loop"]:                                   # the encoder must arrive already humming, or the join clicks
                parts.append(x[-BLOCK:] * lift)
                at += BLOCK
            # a loop goes on past its end, so the resampler never reaches into silence at the join
            parts.append(np.pad(x * lift, (0, room - len(x)), "wrap" if q["loop"] else "constant"))
            cuts.append([at, len(x)])
            at += room
        rows[name] = {"bank": bank, "takes": cuts, "gain": min(MOST, round(q["level"] - to_db(lift), 1))}
        if q["pitch"]:
            rows[name]["pitch"] = q["pitch"]
        if q["loop"]:
            rows[name]["loop"] = True
    files.write_wav(os.path.join(files.OUT, bank + ".wav"), np.concatenate(parts))
    return rows


def job(name: str):
    t = time.time()
    out = make_bank(name) if name in BANKS else make_piece(name)
    return name, out, time.time() - t


def main(only: list[str]) -> None:
    os.makedirs(files.OUT, exist_ok=True)
    t0 = time.time()
    todo = [n for n in SLOW + list(PIECES) + [b for b in BANKS if b not in SLOW] if not only or n in only]
    done = {}
    with ProcessPoolExecutor(min(WORKERS, len(todo))) as pool:
        for f in as_completed([pool.submit(job, n) for n in todo]):
            name, out, took = f.result()
            done[name] = out
            print(f"  {name:12s} {took:5.1f} s", flush=True)
    if only:
        patch(done)
        return
    first = done["song"]
    env = first.pop("env")
    sounds = {}
    for b in BANKS:
        sounds.update(done[b])
    table = {
        "song": {"bpm": song.BPM, "env_rate": 20, "env": env, "beats": song.beats(), "sections": [[n, a, z] for n, a, z in song.SECTIONS], "motif": list(song.MOTIF)},
        "sfx": sounds,
        "pieces": {n: done[n] for n in PIECES},
        "block": BLOCK,
    }
    with open(DATA, "w", encoding="utf-8", newline="\n") as f:
        f.write(pretty(table))
    keep = {n + ".ogg" for n in PIECES} | {b + ".wav" for b in BANKS}
    for n in sorted(os.listdir(files.OUT)):                 # sounds that were renamed do not linger
        if n.endswith((".ogg", ".wav")) and n not in keep:
            os.remove(os.path.join(files.OUT, n))
            print("  removed old", n)
    size = sum(os.path.getsize(os.path.join(files.OUT, n)) for n in keep)
    print(f"{len(keep)} files, {size / 1e6:.2f} MB, {len(sounds)} short sounds, {sum(len(s['takes']) for s in sounds.values())} takes, {time.time() - t0:.0f} s")
    print("hash", digest(keep))


def patch(done: dict) -> None:
    """After a partial build: put the new rows into the table that is there, in the order a full build gives them."""
    if not os.path.exists(DATA):
        print("partial build: there is no audio.json yet, so none was written")
        return
    with open(DATA, encoding="utf-8") as f:
        table = json.load(f)
    if "env" in done.get("song", {}):
        table["song"]["env"] = done["song"].pop("env")
    rows = {b: done.get(b) or {n: q for n, q in table["sfx"].items() if q["bank"] == b} for b in BANKS}
    table["sfx"] = {n: q for b in BANKS for n, q in rows[b].items()}
    table["pieces"] = {n: done.get(n) or table["pieces"][n] for n in PIECES if n in done or n in table["pieces"]}
    with open(DATA, "w", encoding="utf-8", newline="\n") as f:
        f.write(pretty(table))
    print("partial build: new rows for " + ", ".join(sorted(done)))


def pretty(table: dict) -> str:
    """JSON with one sound per line: readable, and small diffs."""
    def flat(v) -> str:
        return json.dumps(v, ensure_ascii=False, separators=(", ", ": "))
    out = ["{"]
    keys = list(table)
    for k in keys:
        end = "," if k != keys[-1] else ""
        v = table[k]
        if isinstance(v, dict):
            out.append(f'"{k}": {{')
            names = list(v)
            out += [f'  "{n}": {flat(v[n])}{"," if n != names[-1] else ""}' for n in names]
            out.append("}" + end)
        else:
            out.append(f'"{k}": {flat(v)}{end}')
    return "\n".join(out + ["}", ""])


def digest(names) -> str:
    h = hashlib.sha256()
    for n in sorted(names):
        with open(os.path.join(files.OUT, n), "rb") as f:
            h.update(hashlib.sha256(f.read()).digest())
    with open(DATA, "rb") as f:
        h.update(f.read())
    return h.hexdigest()[:24]


if __name__ == "__main__":
    main(sys.argv[1:])
