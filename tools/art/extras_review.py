"""Contact sheets and mock-ups for judging the extra sprites. Writes only to the folder it is given."""
from __future__ import annotations

import json
import os

import numpy as np
from PIL import Image

import mapdef as M
from px import ART, DATA, RAMPS, rgb

T = 16
GROUND = os.path.join(ART, "ground.png")
DAY, NIGHT = (np.array([0.62, 0.62, 0.78]) + np.array([0.48, 0.42, 0.20])), np.array([0.20, 0.26, 0.44])


def light(im: Image.Image, k) -> Image.Image:
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    a[:, :, :3] = np.clip(a[:, :, :3] * np.array(k, np.float32), 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def ground(x: int, y: int, w: int, h: int) -> Image.Image:
    return Image.open(GROUND).convert("RGBA").crop((x, y, x + w, y + h))


def backdrops(w: int, h: int) -> list[Image.Image]:
    """Mid-grey, courtyard in the afternoon, courtyard in the blackout."""
    g = Image.open(GROUND).convert("RGBA").crop((26 * T, 25 * T + 8, 33 * T, 32 * T))
    tile = Image.new("RGBA", (w, h))
    for y in range(0, h, g.height):
        for x in range(0, w, g.width):
            tile.paste(g, (x, y))
    return [Image.new("RGBA", (w, h), (128, 128, 128, 255)), light(tile, DAY), light(tile, NIGHT)]


def contact(sprites: dict, names, out: str, scale: int = 4, width: int = 300, gap: int = 4, split: bool = False) -> None:
    """All names over each backdrop: stacked in one picture, or `split` into out_grey, out_day, out_night."""
    x = y = gap
    shelf = 0
    pos = []
    for n in names:
        im = sprites[n][0]
        if x + im.w + gap > width and x > gap:
            x, y, shelf = gap, y + shelf + gap, 0
        pos.append((x, y))
        x += im.w + gap
        shelf = max(shelf, im.h)
    h = y + shelf + gap
    strips = backdrops(width, h)
    for bg in strips:
        for n, at in zip(names, pos):
            bg.alpha_composite(sprites[n][0].pil(), at)
    if split:
        for bg, tag in zip(strips, ("grey", "day", "night")):
            big(bg, scale).save(out.replace(".png", f"_{tag}.png"))
        return
    sheet = Image.new("RGBA", (width, h * len(strips)))
    for i, bg in enumerate(strips):
        sheet.paste(bg, (0, i * h))
    big(sheet, scale).save(out)


def paper(sprites: dict, names, out: str, scale: int = 6, width: int = 150, gap: int = 5) -> None:
    """Bag icons in rows on the cream paper they are shown on."""
    cw, ch = max(sprites[n][0].w for n in names) + gap, max(sprites[n][0].h for n in names) + gap
    cols = (width - gap) // cw
    sheet = Image.new("RGBA", (width, -(-len(names) // cols) * ch + gap), rgb(RAMPS["plaster"][4]) + (255,))
    for i, n in enumerate(names):
        sheet.alpha_composite(sprites[n][0].pil(), (gap + i % cols * cw, gap + i // cols * ch))
    big(sheet, scale).save(out)


def big(im: Image.Image, k: int) -> Image.Image:
    return im.resize((im.width * k, im.height * k), Image.NEAREST).convert("RGB")


# --------------------------------------------------------------------------
# Doors in the real map
# --------------------------------------------------------------------------
def sprite_for(d: dict) -> str:
    if d["axis"] == "v":
        return "door_gate_v" if d["kind"] == "gate" else "door_slide_v"
    return {"metal": "door_metal_h", "shutter": "door_shutter_h"}.get(d["kind"], "door_slide_h" if d["size"] == 3 else "door_slide_h2")


PROP_SHEET = Image.open(os.path.join(ART, "props.png")).convert("RGBA")
with open(os.path.join(DATA, "props.json"), encoding="utf-8") as f_:
    PROPS = json.load(f_)
# door id -> room sign from props.json, x of its middle, bottom edge; as in game/src/view/stage_set.gd
SIGNS = {"base_s": ("sign_base", 168, 246), "clinic_s": ("sign_clinic", 1144, 246), "booth": ("sign_booth", 704, 118), "coop_s": ("sign_coop", 104, 502)}


def leaf(im: Image.Image, name: str, slide: float) -> Image.Image:
    """Opens a door the way stage_set.gd does: two panels part, a single one goes up or north."""
    out = Image.new("RGBA", im.size)
    w, h = im.size
    if name.endswith("_v") or "shutter" in name:
        show = max(4, round(h * (1 - slide)))
        out.paste(im.crop((0, h - show, w, h)), (0, 0))
    else:
        half = w // 2
        show = max(3, round(half * (1 - slide)))
        out.paste(im.crop((half - show, 0, half, h)), (0, 0))
        out.paste(im.crop((half, 0, half + show, h)), (w - show, 0))
    return out


def place(canvas: Image.Image, d: dict, sprites: dict, state: str, ox: int, oy: int, lintel_v: bool = False) -> None:
    name = sprite_for(d)
    flat = d["axis"] == "h"
    cx = d["x"] * T + (d["size"] * T if flat else T) // 2
    by = (d["y"] + 3) * T if flat else (d["y"] + d["size"]) * T
    if state == "broken":
        im = sprites[name + "_broken"][0].pil()
    else:
        im = sprites[name][0].pil()
        if state in ("crack1", "crack2"):
            im.alpha_composite(sprites[f"{name}_{state}"][0].pil())
        im = leaf(im, name, {"half": 0.5, "open": 1.0}.get(state, 0.0))
    rec = sprites[name]
    canvas.alpha_composite(im, (cx - rec[1] - ox, by - rec[2] - oy))
    if flat or (lintel_v and d["kind"] != "gate"):        # the street gate stands in the open
        li, px, py = sprites[f"lintel_h{d['size']}" if flat else "lintel_v3"]
        ly = (d["y"] + 1) * T if flat else (d["y"] + d["size"] - 2) * T
        canvas.alpha_composite(li.pil(), (cx - px - ox, ly - py - oy))
    if d["id"] in SIGNS:
        n, sx, bottom = SIGNS[d["id"]]
        q = PROPS[n]
        canvas.alpha_composite(PROP_SHEET.crop((q[0], q[1], q[0] + q[2], q[1] + q[3])), (sx - q[4] - ox, bottom - q[5] - oy))


def doors_mock(sprites: dict, out: str, scale: int = 3, states=("closed", "half", "broken"), k=DAY, ids=None, lintel_v=False) -> None:
    rows = [d for d in M.DOORS if ids is None or d["id"] in ids]
    cw, ch = 104, 104
    sheet = Image.new("RGBA", (len(states) * (cw + 4), len(rows) * (ch + 4)), (24, 20, 32, 255))
    for r, d in enumerate(rows):
        flat = d["axis"] == "h"
        cx = d["x"] * T + (d["size"] * T if flat else T) // 2
        by = (d["y"] + 3) * T if flat else (d["y"] + d["size"]) * T
        ox, oy = max(0, cx - cw // 2), max(0, by - ch + 24)
        for c, st in enumerate(states):
            g = ground(ox, oy, cw, ch)
            place(g, d, sprites, st, ox, oy, lintel_v)
            sheet.paste(light(g, k), (c * (cw + 4), r * (ch + 4)))
    big(sheet, scale).save(out)


def boarded(sprites: dict, out: str, scale: int = 4) -> None:
    """Both classroom doors with planks over them, whole and about to give way, by day and by lamplight."""
    size = 80
    sheet = Image.new("RGBA", (4 * (size + 4), 2 * (size + 4)), (24, 20, 32, 255))
    for r, d in enumerate(d for d in M.DOORS if d["id"] in ("base_s", "base_e")):
        flat = d["axis"] == "h"
        cx = d["x"] * T + (d["size"] * T if flat else T) // 2
        by = (d["y"] + 3) * T if flat else (d["y"] + d["size"]) * T
        ox, oy = max(0, cx - size // 2), by - size + 16
        im, px, py = sprites["plank_h" if flat else "plank_v"]
        for c, (st, k) in enumerate((("closed", DAY), ("crack2", DAY), ("closed", NIGHT * 1.9), ("crack2", NIGHT * 1.9))):
            g = ground(ox, oy, size, size)
            place(g, d, sprites, st, ox, oy)
            g.alpha_composite(im.pil(), (cx - px - ox, by - py - oy))
            sheet.paste(light(g, k), (c * (size + 4), r * (size + 4)))
    big(sheet, scale).save(out)
