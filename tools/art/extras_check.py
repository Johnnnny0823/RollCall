"""Checks shared by extras.py and portraits.py: names, sizes, borders, transparency, colours."""
from __future__ import annotations

import hashlib
import importlib
import json
import os
import sys

import numpy as np
from PIL import Image

import px


def sha(path: str) -> str:
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def ledger(modules: list[str], draw) -> set:
    """Every colour that px.shade, px.lerp_c and Img.outline hand out while the sprites are drawn again."""
    seen = {px.rgb(h) for r in px.RAMPS.values() for h in r} | {px.INK}
    keep = px.shade, px.lerp_c, px.Img.outline

    def lerp_c(a, b, t):
        c = keep[1](a, b, t)
        seen.add(c)
        return c

    def outline(self, *args, **kw):
        before = self.a[:, :, 3] > 0
        keep[2](self, *args, **kw)
        new = (self.a[:, :, 3] > 0) & ~before
        seen.update(tuple(int(v) for v in c) for c in np.unique(self.a[new][:, :3], axis=0))

    px.lerp_c, px.Img.outline = lerp_c, outline           # px.shade goes through px.lerp_c
    try:
        for m in modules:
            importlib.reload(sys.modules[m])
        draw()
    finally:
        px.shade, px.lerp_c, px.Img.outline = keep
        for m in modules:
            importlib.reload(sys.modules[m])
    return seen


def records(sheet: str, meta: str, names: list[str], flush: set, soft: tuple, colours: set) -> list[str]:
    """Print one line per name and return the list of problems."""
    im = np.asarray(Image.open(os.path.join(px.ART, sheet)).convert("RGBA"))
    with open(os.path.join(px.DATA, meta), encoding="utf-8") as f:
        rec = json.load(f)
    bad, used = [], np.zeros(im.shape[:2], np.int32)
    for n in names:
        if n not in rec:
            bad.append(f"{n}: missing")
            continue
        x, y, w, h, px_, py_ = rec[n]
        if x < 0 or y < 0 or x + w > im.shape[1] or y + h > im.shape[0]:
            bad.append(f"{n}: leaves the sheet")
            continue
        used[y:y + h, x:x + w] += 1
        a = im[y:y + h, x:x + w]
        al = a[:, :, 3]
        note = []
        if not al.any():
            bad.append(f"{n}: empty")
        if not (0 <= px_ <= w and 0 <= py_ <= h):
            bad.append(f"{n}: pivot outside")
        edge = np.concatenate([al[0], al[-1], al[:, 0], al[:, -1]]).any()
        if n in flush:
            note.append("fills its record")
        elif edge:
            bad.append(f"{n}: pixels on the border")
        half = int(((al > 0) & (al < 255)).sum())
        if n.endswith(soft) if soft else False:
            note.append(f"{half} soft pixels")
        elif half:
            bad.append(f"{n}: {half} half-transparent pixels")
        tones = {tuple(int(v) for v in c) for c in np.unique(a[al > 0][:, :3], axis=0)}
        odd = tones - colours
        if odd:
            bad.append(f"{n}: colours outside the ramps {['#%02x%02x%02x' % c for c in sorted(odd)[:6]]}")
        print(f"  {n:<24}{w:>4} x {h:<4} pivot {px_:>3},{py_:<4}{len(tones):>4} colours  {'; '.join(note)}")
    extra = sorted(set(rec) - set(names))
    if extra:
        bad.append(f"names nobody asked for: {extra}")
    if (used > 1).any():
        bad.append("records overlap")
    print(f"  sheet {sheet} {im.shape[1]} x {im.shape[0]}, {len(rec)} records")
    return bad


def verdict(title: str, bad: list[str]) -> None:
    for b in bad:
        print("  FAIL", b)
    print(f"{title}: {'FAILED' if bad else 'ok'}")
    if bad:
        sys.exit(1)
