"""Checks the furnished campus and prints numbers: free lanes, clashes, names of sprites, walkable rooms, old block unchanged.

  python tools/art/campuscheck.py [OLD_GROUND.png OLD_SUN_DAY.png OLD_SUN_DAWN.png OLD_WET.png]
"""
from __future__ import annotations

import collections
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import campusdef as C  # noqa: E402
import campusdress as D  # noqa: E402
from px import ART, DATA  # noqa: E402

T = C.T
GAP = (18 * T, 46 * T, 24 * T, 50 * T)          # the window of the old block that may change, px


# The changing room has no other wall for its two lockers. They stand beside the door leaf; the lane through it is free.
KNOWN = {("locker", 98.6), ("locker", 104.6), ("roll_bell", 400.5), ("office_desk", 374.6)}       # the last two: the anchor is their own


def boxes():
    return [(p["x"] - p["bw"] / 2, p["y"] - p["bh"], p["x"] + p["bw"] / 2, p["y"], p["s"]) for p in C.PROPS if p["bw"] and p["bh"]
            and not (p["x"] < C.M.W * T and p["y"] < C.M.H * T)]


def lanes() -> list[str]:
    """Every rule of D.KEEP against every solid box, whoever placed it."""
    out = []
    for b in boxes():
        for k in D.KEEP:
            if b[0] < k[2] and b[2] > k[0] and b[1] < k[3] and b[3] > k[1] and not (b[4], round((b[0] + b[2]) / 2 / T, 1)) in KNOWN:
                out.append(f"{b[4]} at ({(b[0] + b[2]) / 2 / T:.1f}, {b[3] / T:.1f}) stands in: {k[4]}")
    return out


def rooms(r: float = 5.5) -> tuple[int, int, list[str]]:
    """Tiles nobody can walk to although no furniture stands on them, per zone."""
    seen = C.reach_from((C.M.ANCHORS["base_center"][0] // T, C.M.ANCHORS["base_center"][1] // T))
    block = C.blocked_by_props()
    lost, free, at = collections.Counter(), collections.Counter(), collections.defaultdict(list)
    for y in range(C.H):
        for x in range(C.W):
            if C.grid[y][x] == C.FREE and not (x < C.M.W and y < C.M.H):
                z = next((q["id"] for q in C.ZONES if q["x"] <= x < q["x"] + q["w"] and q["y"] <= y < q["y"] + q["h"]), "-")
                free[z] += 1
                if not block[y][x] and not seen[y][x]:
                    lost[z] += 1
                    at[z].append((x, y))
    return sum(free.values()), sum(lost.values()), [f"{z}: {n} of {free[z]} tiles cut off, {at[z][:6]}" for z, n in lost.most_common() if z != "city_w"]


def main() -> int:
    bad = 0
    names = set()
    for f in ("props", "place"):
        names |= set(json.load(open(os.path.join(DATA, f + ".json"), encoding="utf-8")))
    used = collections.Counter(p["s"] for p in C.PROPS)
    miss = [n for n in used if n not in names and n + "0" not in names]
    print(f"props {len(C.PROPS)} (solid {len(boxes())} outside the old quad), kinds {len(used)}, lamps {len(C.LIGHTS)}, signs {len(C.SIGNS)}")
    print("sprite names that do not exist:", miss or "none")
    old = [p for p in C.PROPS if p["x"] < C.M.W * T and p["y"] < C.M.H * T]
    key = lambda p: (p["s"], p["x"], p["y"], p["bw"], p["bh"])
    had = collections.Counter(map(key, C.M.PROPS))
    now = collections.Counter(map(key, old))
    gone = list((had - now).elements())
    solid = [k for k in (now - had).elements() if k[3] and k[4] and k[0] not in ("bus", "barricade_a")]      # these two have been there since 0.2
    print(f"props in the old quad: {len(old)} (mapdef has {len(C.M.PROPS)}), missing {gone or 'none'}, added with a box {solid or 'none'}")
    print("refused by put():", len(D.CLASHES))
    for c in D.CLASHES:
        print("   ", c)
    q = lanes()
    print(f"boxes in places that have to stay free: {len(q)} (rules checked: {len(D.KEEP)})")
    for c in q:
        print("   ", c)
    free, lost, where = rooms()
    print(f"walkable tiles {free}, cut off {lost}")
    for c in where:
        print("   ", c)
    p = C.problems()
    print("campusdef:", "\n".join(p) if p else "no problems")
    bad += len(miss) + len(q) + len(p) + len(gone) + len(solid)
    for a, b in zip(sys.argv[1:], ("ground.png", "sun_day.png", "sun_dawn.png", "wet.png")):
        o, n = (np.asarray(Image.open(f)) for f in (a, os.path.join(ART, b)))
        n = n[:o.shape[0], :o.shape[1]]
        d = (o != n).any(-1) if o.ndim == 3 else o != n
        inside = d[GAP[1]:GAP[3], GAP[0]:GAP[2]].sum()
        print(f"{b}: {d.sum() - inside} pixels differ outside the south gate, {inside} inside")
        bad += d.sum() - inside
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
