"""Mechanical checks and contact sheets for the people of 0.5.

  python tools/art/people_check.py check [BEFORE]       sizes, borders, dead frames; with a folder of older sheets also "old rows unchanged"
  python tools/art/people_check.py twice                every sheet, both tables and the portraits built again into a scratch folder: same bytes?
  python tools/art/people_check.py sheets DIR           contact sheets
  ROLLCALL_ART_OUT as in chars.py
"""
from __future__ import annotations

import glob
import hashlib
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import px  # noqa: E402

if os.environ.get("ROLLCALL_ART_OUT"):
    px.ART = os.path.join(os.environ["ROLLCALL_ART_OUT"], "art")
    px.DATA = os.path.join(os.environ["ROLLCALL_ART_OUT"], "data")

NEW = ("phone", "read", "eat", "guitar", "dance", "lift", "floor", "lie", "towel", "play", "wash")
MATES = ("player", "cen", "you", "man", "yang")
RESTYLED = ("char_cen", "char_you", "char_man", "char_player")
BG, GROUND = (96, 120, 112), (84, 106, 99)


def tables() -> dict:
    with open(os.path.join(px.DATA, "anims.json"), encoding="utf-8") as f:
        return json.load(f)


def load(name: str) -> np.ndarray:
    return np.asarray(Image.open(os.path.join(px.ART, name + ".png")).convert("RGBA"))


def frames(a: np.ndarray, act: dict, d: int) -> list:
    return [a[(act["row"] + d) * 42:(act["row"] + d + 1) * 42, i * 32:i * 32 + 32] for i in range(act["n"])]


def names() -> list[str]:
    return sorted(os.path.basename(p)[:-4] for k in ("char", "crowd", "sick") for p in glob.glob(os.path.join(px.ART, k + "_*.png")))


def check(before: str = "") -> int:
    T, bad, known, n = tables(), [], 0, 0
    for name in names():
        kind = {"char": "human", "crowd": "crowd", "sick": "sick"}[name.split("_")[0]]
        a, rows = load(name), sum(q["dirs"] for q in T[kind].values())
        if a.shape != (rows * 42, 256, 4):
            bad.append(f"{name}: {a.shape[1]} x {a.shape[0]}, the table says 256 x {rows * 42}")
            continue
        for act, q in T[kind].items():
            for d in range(q["dirs"]):
                fs = frames(a, q, d)
                n += len(fs)
                for i, f in enumerate(fs):
                    al = f[:, :, 3]
                    if not al.any():
                        bad.append(f"{name} {act}/{d}/{i}: empty")
                    elif max(al[0].max(), al[-1].max(), al[:, 0].max(), al[:, -1].max()):
                        if before and os.path.exists(os.path.join(before, name + ".png")) and act not in NEW and name not in RESTYLED:
                            known += 1                    # a row of 0.4 that must not change
                            continue
                        side = [s for s, e in zip(("top", "bottom", "left", "right"), (al[0], al[-1], al[:, 0], al[:, -1])) if e.any()]
                        bad.append(f"{name} {act}/{d}/{i}: touches the border ({', '.join(side)})")
                if kind == "crowd" and act in NEW:
                    for i in range(len(fs)):
                        for j in range(i):
                            if np.array_equal(fs[i], fs[j]):
                                bad.append(f"{name} {act}/{d}: frames {j} and {i} are the same")
                if a[(q["row"] + d) * 42:(q["row"] + d + 1) * 42, q["n"] * 32:, 3].any():
                    bad.append(f"{name} {act}/{d}: something behind the last frame")
        old = os.path.join(before, name + ".png") if before else ""
        if old and os.path.exists(old) and name not in RESTYLED:
            o = np.asarray(Image.open(old).convert("RGBA"))
            if not np.array_equal(o, a[:o.shape[0]]):
                bad.append(f"{name}: old rows have changed")
    for b in bad[:60]:
        print("  FAIL", b)
    print(f"people: {len(names())} sheets, {n} frames, {len(bad)} problems; {known} frames of 0.4 touch their border as they always did")
    return len(bad)


def twice() -> int:
    here = os.path.dirname(os.path.abspath(__file__))
    out = os.path.join(px.ROOT, "pics", "cast", "_twice")
    env = dict(os.environ, ROLLCALL_ART_OUT=out)
    for tool in ("chars.py", "portraits.py"):
        subprocess.run([sys.executable, os.path.join(here, tool)], check=True, env=env)
    bad = 0
    sha = lambda p: hashlib.sha256(open(p, "rb").read()).hexdigest()
    pairs = [(os.path.join(px.ART, os.path.basename(p)), p) for p in glob.glob(os.path.join(out, "art", "*.png"))]
    pairs += [(os.path.join(px.DATA, n), os.path.join(out, "data", n)) for n in ("anims.json", "portraits.json")]
    for a, b in pairs:
        if sha(a) != sha(b):
            bad += 1
            print("  FAIL", os.path.basename(a), "differs")
    print(f"built again: {len(pairs)} files, {bad} different")
    return bad


def board(rows: list, path: str, scale: int, bg=BG, dark: float = 1.0) -> None:
    """rows of frames (or None)."""
    w = max(len(r) for r in rows)
    im = Image.new("RGB", (w * 32, len(rows) * 42), bg)
    for y in range(len(rows)):
        im.paste(GROUND, (0, y * 42 + 38, w * 32, y * 42 + 42))
    for y, r in enumerate(rows):
        for x, f in enumerate(r):
            if f is not None:
                q = Image.fromarray(np.ascontiguousarray(f), "RGBA")
                im.paste(q, (x * 32, y * 42), q)
    if dark < 1:
        im = Image.fromarray(np.clip(np.asarray(im).astype(np.float32) * dark * np.array([.86, .96, 1.18], np.float32), 0, 255).astype(np.uint8))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.resize((im.width * scale, im.height * scale), Image.NEAREST).save(path)


def sheets(folder: str) -> None:
    T = tables()
    from people_friends import CAST5
    H, C = T["human"], T["crowd"]

    def pick(name, table, picks):
        a = load(name)
        return [frames(a, table[p], d)[i] for p, d, i in picks]
    base = [("idle", 0, 0), ("idle", 1, 0), ("idle", 2, 0), ("walk", 0, 1), ("walk", 1, 1), ("walk", 2, 2), ("run", 2, 1)]
    board([pick(f"char_{n}", H, base + [("push", 2, 2), ("shove", 2, 2), ("sneak", 2, 1), ("limp", 2, 1), ("carry", 0, 1), ("raise", 0, 1), ("sit", 0, 0), ("sit", 2, 0), ("phone", 0, 0), ("down", 0, 0)])
           for n in MATES], os.path.join(folder, "mates.png"), 4)
    group = list(CAST5)
    look = base + [("sit", 0, 0), ("work", 2, 1), ("cower", 0, 0), ("peek", 0, 1), ("fall", 0, 1), ("down", 0, 0)]
    for k in range(0, len(group), 9):
        board([pick(f"crowd_{n}", C, look) for n in group[k:k + 9]], os.path.join(folder, f"people_{k // 9 + 1}.png"), 4)
    from people_students import LOOKS
    for k, half in enumerate((range(18, 24), range(24, 30))):
        board([pick(f"crowd_c{n}", C, look) for n in half], os.path.join(folder, f"students_{k + 1}.png"), 4)
    row = [f"crowd_c{n}" for n in range(6)] + [f"crowd_c{n}" for n in LOOKS]
    line = [[frames(load(n), C[a], d)[i] for n in row] for a, d, i in (("idle", 0, 0), ("idle", 1, 0), ("walk", 2, 2))]
    board(line, os.path.join(folder, "students_line_1x.png"), 1)
    board(line, os.path.join(folder, "students_line_3x.png"), 3)
    everyone = [f"char_{n}" for n in MATES] + [f"crowd_{n}" for n in group]
    line = [[frames(load(n), (H if n.startswith("char") else C)[a], d)[i] for n in everyone] for a, d, i in (("idle", 0, 0), ("idle", 1, 0), ("walk", 2, 2))]
    board(line, os.path.join(folder, "line_1x.png"), 1)
    board(line, os.path.join(folder, "line_3x.png"), 3)
    board(line, os.path.join(folder, "line_night.png"), 3, dark=0.27)
    crowd = [n for n in names() if n.startswith("crowd_")]
    for act in NEW:
        q, rows, row = C[act], [], []
        for n in crowd:
            a = load(n)
            row += [f for d in range(q["dirs"]) for f in (frames(a, q, d) if q["n"] < 8 or q["dirs"] == 1 else frames(a, q, d))]
            if len(row) >= 24 or q["n"] == 8:
                rows.append(row)
                row = []
        if row:
            rows.append(row)
        board(rows, os.path.join(folder, f"act_{act}.png"), 2)


if __name__ == "__main__":
    m = sys.argv[1] if len(sys.argv) > 1 else "check"
    if m == "sheets":
        sheets(sys.argv[2])
    else:
        sys.exit(1 if (check(*sys.argv[2:3]) if m == "check" else twice()) else 0)
