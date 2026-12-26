"""Looks at the furnished dormitory without the game: checks where people stand, and draws the rooms at night with them in it.

  python dorm_look.py check                       numbers: places on free floor, free middle of the rooms, sprites asked for
  python dorm_look.py OUT.png ROOM [SCALE]        one room (a zone of dormdef.py) with its walls
  python dorm_look.py OUT.png X Y W H [SCALE]     any part of the map, in tiles. Add --day for plain light, --empty for nobody
"""
from __future__ import annotations

import json
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import campusdef as C  # noqa: E402
import campusdress as D  # noqa: E402
import dormdress as L  # noqa: E402
from px import ART, DATA  # noqa: E402

T = C.T


def check() -> int:
    bad = list(L.MISSING)
    seen = C.reach_from((C.M.ANCHORS["base_center"][0] // T, C.M.ANCHORS["base_center"][1] // T))
    boxes = [(p["x"] - p["bw"] / 2, p["y"] - p["bh"], p["x"] + p["bw"] / 2, p["y"], p["s"]) for p in C.PROPS if p["bw"]]
    have = {(p["s"]) for p in C.PROPS}
    rooms = {**L.PLACES, "cast": list(L.CAST.values())}
    everyone = []
    for r, ps in rooms.items():
        for p in ps:
            who = f"{r} {p.get('act', 'cast')} at ({p['x']}, {p['y']})"
            x, y = p["x"] * T, p["y"] * T
            if p.get("thing") and p["thing"] not in have:
                bad.append(f"{who}: no {p['thing']} in the house")
            if "bed" in p or "in" in p:
                k = p.get("bed") or p["in"]
                if not any(b[4] == k and abs((b[0] + b[2]) / 2 - x) < 9 and abs(b[3] - y) < 9 for b in boxes):
                    bad.append(f"{who}: its {k} is not there")
                continue
            for b in boxes:
                if math.hypot(max(b[0] - x, 0, x - b[2]), max(b[1] - y, 0, y - b[3])) < 5.5:
                    bad.append(f"{who}: stands in a {b[4]}")
            tx, ty = int(x) // T, int(y) // T
            if C.grid[ty][tx] != C.FREE or not any(seen[ty + j][tx + i] for i in (-1, 0, 1) for j in (-1, 0, 1)):
                bad.append(f"{who}: not on floor that can be reached")
            for q, w in everyone:
                if math.hypot(q[0] - x, q[1] - y) < 11:
                    bad.append(f"{who}: on the toes of {w}")
            everyone.append(((x, y), who))
    block = C.blocked_by_props()
    for z in C.ZONES:
        if z["id"][:1] == "d" and z["id"][1:].isdigit():
            free = [[not block[y][x] for x in range(z["x"], z["x"] + z["w"])] for y in range(z["y"], z["y"] + z["h"])]
            best = max((w * h for y in range(z["h"]) for x in range(z["w"]) for h in range(1, z["h"] - y + 1) for w in range(1, z["w"] - x + 1)
                        if (w >= 7 and h >= 5) and all(all(free[j][x:x + w]) for j in range(y, y + h))), default=0)
            if not best:
                bad.append(f"{z['id']}: no free 7 x 5 tiles")
    print(sum(map(len, L.PLACES.values())), "people and", len(L.CAST), "with a name have a place")
    print("\n".join(bad) if bad else "dorm: ok")
    return len(bad)


def look(out, x, y, w, h, scale=1, day=False, empty=False) -> None:
    X, Y, W, H = (int(round(v * T)) for v in (x, y, w, h))
    g = Image.open(os.path.join(ART, "ground.png")).crop((X, Y, X + W, Y + H)).convert("RGBA")
    rec = {}
    for f, png in (("place", "place"), ("props", "props"), ("extras", "extra")):
        sheet = Image.open(os.path.join(ART, png + ".png")).convert("RGBA")
        for k, r in json.load(open(os.path.join(DATA, f + ".json"), encoding="utf-8")).items():
            if isinstance(r, list) and len(r) >= 6:
                rec.setdefault(k, (sheet, r))
    draw = []
    for p in C.PROPS:
        n = p["s"] if p["s"] in rec else f"{p['s']}{p.get('v', 0)}"
        n = n + "_on" if n + "_on" in rec else n
        sheet, r = rec[n]
        flat = n in L.place_dorm.FLAT or n.startswith("papers_")
        draw.append((-1 if flat else p["y"], p["x"] - r[4], p["y"] - r[5], sheet, tuple(r[:4])))
        if p["s"] + "_top" in rec:
            sheet, r = rec[p["s"] + "_top"]
            draw.append((9e9, p["x"] - r[4], p["y"] - r[5], sheet, tuple(r[:4])))
    crowd = [Image.open(os.path.join(ART, f"crowd_c{i}.png")).convert("RGBA") for i in range(18)]
    if not empty:
        for i, p in enumerate([q for v in L.PLACES.values() for q in v] + list(L.CAST.values())):
            row = {"d": 0, "u": 1, "l": 2, "r": 2}[p["face"]]
            s = crowd[(i * 7) % 18].crop((0, row * 42, 32, row * 42 + 42))
            px_, py_ = int(p["x"] * T), int(p["y"] * T)
            if "bed" in p:                                 # only for this picture: a standing person turned on its side, blanket up to the chest
                s = crowd[(i * 7) % 18].crop((0, 0, 32, 42)).rotate(90, expand=True).crop((0, 0, 18, 32))
                draw.append((py_ + 1, px_ - 21, py_ - p["lift"] - 21, s, (0, 0, 18, 32)))
                continue
            if p["face"] == "l":
                s = s.transpose(Image.FLIP_LEFT_RIGHT)
            draw.append((py_, px_ - 16, py_ - 38, s, (0, 0, 32, 42)))
    for _, a, b, sheet, r in sorted(draw, key=lambda q: q[0]):
        a, b = int(a - X), int(b - Y)
        if a < W and b < H and a + r[2] > 0 and b + r[3] > 0:
            g.alpha_composite(sheet.crop((r[0], r[1], r[0] + r[2], r[1] + r[3])), (max(0, a), max(0, b)), (max(0, -a), max(0, -b)))
    a = np.asarray(g.convert("RGB"), np.float32)
    if not day:
        yy, xx = np.mgrid[Y:Y + H, X:X + W]
        s = np.zeros((H, W, 3), np.float32) + np.array([0.34, 0.33, 0.44])
        for q in C.LIGHTS:
            if X - 300 < q["x"] < X + W + 300 and Y - 300 < q["y"] < Y + H + 300:
                d = np.hypot(np.maximum(np.abs(xx - q["x"]) - q["hw"], 0), np.maximum(np.abs(yy - q["y"]) - q["hh"], 0) * 1.15)
                s += np.clip(1 - (d - q["core"]) / (q["r"] - q["core"]), 0, 1)[..., None] ** 1.4 * np.array(q["color"]) * q["power"]
        a = a * s
    o = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")
    o.resize((W * scale, H * scale), Image.NEAREST).save(out)


if __name__ == "__main__":
    a = [v for v in sys.argv[1:] if not v.startswith("--")]
    kw = dict(day="--day" in sys.argv, empty="--empty" in sys.argv)
    if a[0] == "check":
        sys.exit(1 if check() else 0)
    if a[1][0].isalpha():
        z = next(q for q in C.ZONES if q["id"] == a[1])
        look(a[0], z["x"] - 1, z["y"] - 3, z["w"] + 2, z["h"] + 4, int(a[2]) if len(a) > 2 else 2, **kw)
    else:
        look(a[0], *map(float, a[1:5]), int(a[5]) if len(a) > 5 else 1, **kw)
