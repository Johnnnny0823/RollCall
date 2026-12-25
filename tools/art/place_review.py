"""Contact sheets and mock rooms for judging the campus sprites. Writes only to the folder it is given."""
from __future__ import annotations

import json
import os

import numpy as np
from PIL import Image

from px import ART, DATA, RAMPS, Img, rgb

FLOOR = {"grey": "#8a8680", "terrazzo": "#bcab98", "asphalt": "#6b6570", "grass": "#4f8248", "wet": "#a9bdb6", "wood": "#a5714c", "lab": "#9aa9b1",
         "carpet": "#6b5a72", "brick": "#a5705c", "concrete": "#8e868a", "rubber": "#565066", "books": "#5c6f6a", "canteen": "#c6b79f"}


def person(col: int = 0, row: int = 0, sheet: str = "crowd_c0.png") -> Image.Image:
    return Image.open(os.path.join(ART, sheet)).convert("RGBA").crop((col * 32, row * 42, col * 32 + 32, row * 42 + 42))


def big(im: Image.Image, k: int) -> Image.Image:
    return im.resize((im.width * k, im.height * k), Image.NEAREST).convert("RGB")


def contact(sprites: dict, names, out: str, scale: int = 3, width: int = 330, floor: str = "#8a8680", gap: int = 6) -> None:
    """Everything of a group on one floor colour, feet of a row on one line, a person in front for the size."""
    rows, row, x = [], [], gap + 24
    for n in names:
        im = sprites[n][0]
        if x + im.w + gap > width:
            rows.append(row)
            row, x = [], gap
        row.append((n, x))
        x += im.w + gap
    rows.append(row)
    hs = [max([42] + [sprites[n][0].h for n, _ in r]) for r in rows]
    sheet = Image.new("RGBA", (width, sum(hs) + gap * (len(rows) + 1)), rgb(floor) + (255,))
    y = gap
    for i, (r, h) in enumerate(zip(rows, hs)):
        if i == 0:
            sheet.alpha_composite(person(), (gap - 6, y + h - 38))
        for n, x in r:
            sheet.alpha_composite(sprites[n][0].pil(), (x, y + h - sprites[n][0].h))
        y += h + gap
    os.makedirs(os.path.dirname(out), exist_ok=True)
    big(sheet, scale).save(out)


# --------------------------------------------------------------------------
# Mock rooms: new sprites among old ones, sorted by their foot like the game does it
# --------------------------------------------------------------------------
class Sheet:
    def __init__(self, png: str, meta: str):
        self.im = Image.open(os.path.join(ART, png)).convert("RGBA")
        with open(os.path.join(DATA, meta), encoding="utf-8") as f:
            self.rec = json.load(f)

    def get(self, n: str):
        x, y, w, h, px_, py_ = self.rec[n]
        return self.im.crop((x, y, x + w, y + h)), px_, py_


def ground(cx: int, cy: int, w: int, h: int, old: Image.Image, spec) -> Image.Image:
    """spec: ("tile", x, y, w, h) repeats a piece of the painted ground of the old quad, or a colour."""
    out = Image.new("RGBA", (w, h))
    if isinstance(spec, str):
        out.paste(rgb(spec) + (255,), (0, 0, w, h))
        return out
    _, x, y, tw, th = spec
    piece = old.crop((x, y, x + tw, y + th))
    for j in range(0, h, th):
        for i in range(0, w, tw):
            out.paste(piece, (i, j))
    return out


def mock(out: str, w: int, h: int, floor, items, scale: int = 3, wall: tuple | None = None) -> None:
    """items: (name, x, y) with name of place.json, "old:name" of props.json, or "who:sheet:row:col"."""
    place, props = Sheet("place.png", "place.json"), Sheet("props.png", "props.json")
    old = Image.open(os.path.join(ART, "ground.png")).convert("RGBA")
    im = ground(0, 0, w, h, old, floor)
    if wall:
        cap, face, foot, y = wall                      # colours, and the first floor row
        im.paste(rgb(cap) + (255,), (0, 0, w, y - 32))
        im.paste(rgb(face) + (255,), (0, y - 32, w, y))
        im.paste(rgb(foot) + (255,), (0, y - 10, w, y))
        im.paste(rgb("#241d2d") + (255,), (0, y - 33, w, y - 32))
        im.paste(rgb("#372f40") + (255,), (0, y - 1, w, y))
    flat = {"blood_a", "blood_b", "blood_c", "drag_mark", "papers_a", "papers_b", "glass_bits", "lotus_a", "lotus_b"}
    order = sorted(items, key=lambda q: (0 if q[0] in flat else 2 if q[0].endswith("_top") else 1, q[2]))
    for n, x, y in order:
        if n.startswith("who:"):
            _, sheet, row, col = n.split(":")
            s, px_, py_ = person(int(col), int(row), sheet + ".png"), 16, 38
        else:
            s, px_, py_ = props.get(n[4:]) if n.startswith("old:") else place.get(n)
        im.paste(s, (x - px_, y - py_), s) if not (np.asarray(s)[:, :, 3] % 255).any() else im.alpha_composite(s, (max(0, x - px_), max(0, y - py_)))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    big(im, scale).save(out)


GROUPS = {"lockers": "terrazzo", "teaching": "canteen", "offices": "carpet", "canteen": "canteen", "library": "books", "labs": "lab", "sports": "wood",
          "outdoors": "brick", "roof": "concrete", "after": "terrazzo", "things": "grey", "extra": "terrazzo"}


def run(folder: str, only: str = "") -> None:
    import place
    sprites, _ = place.build()
    groups = {k: list(v) for k, v in place.TABLE.items()}
    groups["extra"] = list(place.EXTRA)
    for g, names in groups.items():
        if not only or g in only.split(","):
            contact(sprites, names, os.path.join(folder, f"sheet_{g}.png"), 3, 440 if g == "outdoors" else 330, FLOOR[GROUPS[g]])
    try:
        import place_mocks
    except ImportError:
        return
    if not only or "mock" in only:
        place_mocks.run(folder)
