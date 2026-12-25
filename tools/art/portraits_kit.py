"""Drawing helpers shared by portraits.py and portraits_scene.py: layers, outlines, colours of hair and skin."""
from __future__ import annotations

import numpy as np

from px import INK, Img, lerp_c, ramp, shade

SIZE = 48
PLASTER, INKR, RED, AWN, WOOD = (ramp(n) for n in ("plaster", "ink", "red", "awning", "wood"))
SKY, TILE, ORG = ramp("sky"), ramp("tile"), ramp("orange")


def new() -> Img:
    return Img(SIZE, SIZE)


def spans(im: Img, y: int, rows, c) -> None:
    """One (first, last) column pair per line, or a list of pairs."""
    for i, r in enumerate(rows):
        for a, b in (r if isinstance(r, list) else [r]):
            im.hl(a, y + i, b - a + 1, c)


def stack(layers) -> Img:
    """(layer, outline darkness or None) from back to front."""
    out = new()
    for im, dark in layers:
        if dark is not None:
            im.outline(dark)
        out.blit(im, 0, 0)
    return out


def hair_key(ch, sheen=None) -> dict:
    """H base, h shade, k strand line, N sheen, L light, M glint."""
    h = ch.key
    return {"H": h["H"], "h": lerp_c(h["H"], INK, 0.30), "k": lerp_c(h["H"], INK, 0.62), "N": lerp_c(h["H"], sheen or h["L"], 0.34),
            "L": h["L"], "M": shade(h["L"], 0.32)}


def skin_key(ch) -> dict:
    s, d = ch.key["S"], ch.key["s"]
    return {"S": s, "s": d, "T": shade(s, 0.55), "u": lerp_c(s, d, 0.5), "t": shade(d, -0.32), "b": lerp_c(s, RED[3], 0.42),
            "K": ch.key["e"], "W": PLASTER[4], "w": lerp_c(PLASTER[3], SKY[4], 0.35), "m": ch.key["m"], "n": shade(ch.key["m"], -0.45), "v": PLASTER[2]}


def sweat(x: int, y: int, flip: bool = False) -> tuple:
    """Two drops flying off the brow, as a layer of their own."""
    rows = [
        "..d...",
        ".dD...",
        ".DDd..",
        "dDWD.d",
        "dDDD.D",
        ".dd..d",
    ]
    im = new()
    im.ascii([r[::-1] for r in rows] if flip else rows, {"d": SKY[4], "D": SKY[5], "W": PLASTER[4]}, x, y)
    return im, .30


def shrug(im: Img) -> Img:
    """The same layer one pixel higher, bottom row kept."""
    out = im.copy()
    out.a[:-1] = im.a[1:]
    last = int(np.nonzero(im.a[:, :, 3].any(axis=1))[0].max())
    out.a[last] = im.a[last]
    return out


def moved(im: Img, dx: int, dy: int) -> Img:
    """The same layer somewhere else; what leaves the picture is gone."""
    out = new()
    out.blit(im, dx, dy)
    return out


def art(im: Img, rows, key: dict, x: int, y: int) -> None:
    """Img.ascii that refuses crooked maps."""
    assert len({len(r) for r in rows}) == 1, [(i, len(r)) for i, r in enumerate(rows)]
    im.ascii(rows, key, x, y)


def mirror(rows) -> list[str]:
    return [r[::-1] for r in rows]


def trimmed(im: Img) -> Img:
    """Nothing may touch the edge of the record, or neighbours on the sheet bleed into each other."""
    im.a[0, :] = im.a[-1, :] = 0
    im.a[:, 0] = im.a[:, -1] = 0
    return im
