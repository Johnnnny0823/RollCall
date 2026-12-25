"""Checks of place.png and place.json against CONTRACT 7.6 and the house rules. Prints one line per sprite.

  python tools/art/place.py check
  python tools/art/place_check.py selftest      damages copies of the atlas and expects every rule to notice
"""
from __future__ import annotations

import copy
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import extras_check  # noqa: E402
import place  # noqa: E402
import place_kit as K  # noqa: E402
import px  # noqa: E402

PNG, META = os.path.join(px.ART, "place.png"), os.path.join(px.DATA, "place.json")
MODULES = ["place_kit"] + place.PAINTERS
FLAT = {"blood_a", "blood_b", "blood_c", "drag_mark", "papers_a", "papers_b", "glass_bits", "lotus_a", "lotus_b"}
WALL = {"scoreboard", "fire_box", "fire_box_on", "switch_panel", "projector_screen", "stock_board", "menu_board", "hand_print"}
# where a state may differ from the piece it belongs to: x, y, w, h in the record, one pixel of outline included
CHANGES = {"locker_open": (12, 11, 23, 39), "stash_box_open": (0, 0, 34, 24), "server_rack_on": (3, 9, 20, 38), "osc_cart_on": (3, 2, 19, 29),
           "shower_stall_open": (3, 9, 26, 36), "toilet_stall_open": (4, 10, 18, 39), "street_lamp_on": (0, 1, 16, 18), "phone_lost_on": (1, 1, 9, 6),
           "fire_box_on": (4, 1, 10, 21)}


def load() -> tuple[np.ndarray, dict]:
    with open(META, encoding="utf-8") as f:
        return np.asarray(Image.open(PNG).convert("RGBA")), json.load(f)


def cut(im: np.ndarray, r: list) -> np.ndarray:
    return im[r[1]:r[1] + r[3], r[0]:r[0] + r[2]]


def extent(a: np.ndarray, r: list) -> tuple[int, int, int, int]:
    """Box of the opaque pixels, measured from the pivot."""
    ys, xs = np.nonzero(a[:, :, 3])
    return int(xs.min()) - r[4], int(ys.min()) - r[5], int(xs.max()) + 1 - r[4], int(ys.max()) + 1 - r[5]


def problems(im: np.ndarray, rec: dict, colours: set | None, say=lambda s: None) -> list[str]:
    want, bad = place.wanted(), []
    if im.shape[0] > 2048 or im.shape[1] > 2048:
        bad.append(f"sheet: {im.shape[1]} x {im.shape[0]} is larger than 2048")
    for n in want:
        if n not in rec:
            bad.append(f"{n}: missing")
    for n in sorted(set(rec) - set(want)):
        bad.append(f"{n}: not in the tables of place.py")
    if list(rec) != sorted(rec, key=lambda n: (-rec[n][3], n)):
        bad.append("records: keys are not in packing order")
    used = np.zeros((im.shape[0] + 2, im.shape[1] + 2), np.int32)
    boxes = {}
    for n, r in rec.items():
        x, y, w, h, px_, py_ = r
        if len(r) != 6 or not all(isinstance(v, int) for v in r):
            bad.append(f"{n}: record is not six integers")
            continue
        if x < 0 or y < 0 or x + w > im.shape[1] or y + h > im.shape[0]:
            bad.append(f"{n}: leaves the sheet")
            continue
        used[y:y + h + 1, x:x + w + 1] += 1               # one clear pixel to the right and below belongs to it
        a = cut(im, r)
        al = a[:, :, 3]
        if not al.any():
            bad.append(f"{n}: empty")
            continue
        boxes[n] = extent(a, r)
        if al[0].any() or al[-1].any() or al[:, 0].any() or al[:, -1].any():
            bad.append(f"{n}: touches the edge of its record")
        soft = int(((al > 0) & (al < 255)).sum())
        if soft:
            bad.append(f"{n}: {soft} pixels with partial alpha")
        if colours is not None:
            odd = {tuple(int(v) for v in c) for c in np.unique(a[al > 0][:, :3], axis=0)} - colours
            if odd:
                bad.append(f"{n}: colours that no ramp gives {['#%02x%02x%02x' % c for c in sorted(odd)[:5]]}")
    if (used > 1).any():
        bad.append("records: two of them overlap or have no clear pixel between them")
    for n, (tw, th) in want.items():
        if n not in boxes:
            continue
        x0, y0, x1, y1 = boxes[n]
        pair = n[:-4] if n.endswith("_top") else n + "_top"
        if pair in boxes:                                  # a tree is measured with its crown
            q = boxes[pair]
            x0, y0, x1, y1 = min(x0, q[0]), min(y0, q[1]), max(x1, q[2]), max(y1, q[3])
        w, h = x1 - x0, y1 - y0
        r = rec[n]
        kind = "flat" if n in FLAT else "wall" if n in WALL else "top" if n.endswith("_top") else "icon" if n.startswith("item_") else "stand"
        say(f"  {n:<22}{w:>4} x {h:<4} asked {tw:>3} x {th:<4} record {r[2]:>3} x {r[3]:<3} pivot {r[4]:>3},{r[5]:<4} {kind}")
        if w > tw * 1.3 or h > th * 1.3:
            bad.append(f"{n}: {w} x {h}, more than 30 % over {tw} x {th}")
        if w < tw * 0.6 or h < th * 0.6:
            bad.append(f"{n}: {w} x {h}, far below {tw} x {th}")
        foot = boxes[n][3]
        if kind == "stand" and not 0 <= foot <= 3:
            bad.append(f"{n}: foot is {foot} px off the pivot")
        if kind == "flat" and abs(boxes[n][1] + boxes[n][3]) > 4:
            bad.append(f"{n}: pivot is not in the middle row")
        if kind == "wall" and not -14 <= foot <= 0:
            bad.append(f"{n}: hangs {-foot} px over the floor")
        if kind == "icon" and r[2:] != [24, 24, 12, 24]:
            bad.append(f"{n}: not a 24 x 24 icon")
    for n in want:                                         # states do not jump
        for e in place.FAMILIES:
            base = n[:-len(e)]
            if n.endswith(e) and base in want and n in boxes and base in boxes:
                if rec[n][2:] != rec[base][2:]:
                    bad.append(f"{n}: other size or pivot than {base}")
                    continue
                d = (cut(im, rec[n]) != cut(im, rec[base])).any(axis=2)
                ys, xs = np.nonzero(d)
                if not len(xs):
                    bad.append(f"{n}: looks like {base}")
                    continue
                x, y, w, h = CHANGES[n]
                box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
                say(f"  {n:<22} differs from {base} inside {box}, {100 * d.mean():.0f} % of the record")
                if box[0] < x or box[1] < y or box[2] > x + w or box[3] > y + h:
                    bad.append(f"{n}: differs from {base} outside {CHANGES[n]}: {box}")
    return bad


def run() -> None:
    before = {p: extras_check.sha(p) if os.path.exists(p) else "" for p in (PNG, META)}
    bad, seen = [], set()
    for seed in ("1", "2"):                                # two processes of their own, hashing seeded differently
        out = subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "place.py")], capture_output=True, text=True,
                             env={**os.environ, "PYTHONHASHSEED": seed})
        if out.returncode:
            sys.exit(out.stdout + out.stderr)
        seen.add((extras_check.sha(PNG), extras_check.sha(META)))
        if " 0 of them stand-ins" not in out.stdout:
            bad.append("some sprites are only stand-ins: " + out.stdout.strip())
    if len(seen) != 1:
        bad.append("two runs give different files")
    for p, b in before.items():
        print(f"  {extras_check.sha(p)[:16]}  {os.path.basename(p)}{'' if extras_check.sha(p) == b else '  (was out of date)'}")
    place.paint()
    colours = extras_check.ledger(MODULES, place.paint) | {K.LED}
    im, rec = load()
    bad += problems(im, rec, colours, print)
    table = [n for g in place.TABLE.values() for n in g]
    print(f"  sheet {im.shape[1]} x {im.shape[0]}, {len(rec)} records: {sum(n in rec for n in table)} of {len(table)} names of the contract, "
          f"{sum(n in rec for n in place.EXTRA)} of {len(place.EXTRA)} extras")
    extras_check.verdict("place", bad)


def selftest() -> None:
    im, rec = load()
    good = problems(im, rec, None)
    assert not good, good

    def missing(a, r):
        del r["piano"]

    def empty(a, r):
        cut(a, r["bus"])[:] = 0

    def edge(a, r):
        cut(a, r["sofa"])[0, 5] = 255

    def soft(a, r):
        q = cut(a, r["stove"])
        q[20, 20, 3] = 120

    def large(a, r):
        x, y, w, h, u, v = r["bollard"]
        r["bollard"] = [r["bus"][0], r["bus"][1], r["bus"][2], r["bus"][3], u, v]

    def jump(a, r):
        q = cut(a, r["locker_open"])
        q[4, 4, :3] ^= 60

    def stranger(a, r):
        r["zebra"] = list(r["cone"])

    for f, word in ((missing, "missing"), (empty, "empty"), (edge, "edge"), (soft, "partial alpha"), (large, "more than 30 %"), (jump, "outside"),
                    (stranger, "not in the tables")):
        a, r = im.copy(), copy.deepcopy(rec)
        f(a, r)
        hits = [b for b in problems(a, r, None) if word in b]
        print(f"  {f.__name__:<9} {'noticed: ' + hits[0] if hits else 'NOT NOTICED'}")
        assert hits, f.__name__
    print("place_check selftest: ok")


if __name__ == "__main__":
    selftest() if sys.argv[1:] == ["selftest"] else run()
