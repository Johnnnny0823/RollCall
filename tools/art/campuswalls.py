"""Walls of the big campus: wall tops, wall faces in the colours of each building, windows, stairs, and what hangs on walls.

A wall is one row of top and two rows (32 px) of face. Wall tops keep the colour of the old quad, because the pieces the
game draws over a doorway have that colour; what tells buildings apart is the face. Glass must stay in the blues of GL/GL2:
the ground shader finds panes by their colour and lets them glow.
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import campusdef as C  # noqa: E402
from campusfloors import hsh  # noqa: E402
from px import INK, Img, lerp_c, rgb, rng, shade, text, text_width  # noqa: E402

T, W, H = C.T, C.W, C.H
CAP, FACE, GLASS, FREE, LOW, VOID = C.CAP, C.FACE, C.GLASS, C.FREE, C.LOW, C.VOID
CODE = np.array(C.grid)
FLOOR = np.array(C.floor)
ROOF = np.array(C.roof)
GL, GL2, GL3 = rgb("#35506b"), rgb("#4d7189"), rgb("#2b4258")
CREAM, CARD = rgb("#f1e8d2"), rgb("#e8ddc7")


def style(top, low, pat="tile4", lh=14, trim=None, joint=0.24, grime=0.10):
    return dict(top=rgb(top), low=rgb(low), pat=pat, lh=lh, trim=rgb(trim) if trim else None, joint=joint, grime=grime)


# Inside: by room where a room has a character of its own, else by building.
INSIDE = {
    "teach": style("#ecdfc3", "#b0624a", "tile4"),
    "teach2": style("#e9e0c8", "#6d95a8", "tile4"),
    "teach3": style("#eee0bd", "#c08a48", "tile4"),
    "t101": style("#e9e2c8", "#7fae8c"), "t102": style("#e6e0cb", "#7fae8c"), "t103": style("#e9e2c8", "#7fae8c"),
    "t201": style("#e6e3d0", "#7ba3ae"), "t203": style("#e6e3d0", "#7ba3ae"),
    "t202": style("#dfe3e0", "#66788c", "plain", 12, "#c9d3d3"),
    "t_office": style("#e6dcc0", "#9a7350", "panel", 14),
    "t301": style("#c79a66", "#8a5a3e", "acoustic", 14),
    "t302": style("#efeade", "#b9ab98", "plain", 10, "#d8a83f", grime=0.2),
    "t1wc": style("#dfeae4", "#86c0b8", "full", 14),
    "terrace": style("#b3aba4", "#968e90", "plain", 12),
    "union": style("#f0dfb8", "#d98a4a", "tile8"),
    "canteen": style("#f2e3bd", "#d9813f", "tile8", 15),
    "kitchen": style("#e6ebe2", "#c9d6d3", "full", 14),
    "club": style("#d9e2c2", "#5e9187", "plain", 13, "#f0cf74", grime=0.16),
    "biz": style("#d5cfc8", "#8f8a90", "stone", 14, "#cfa858"),
    "b101": style("#a97c55", "#6e4536", "panel", 16, "#d6a870"),
    "b_lounge": style("#d9c7a4", "#4f7d78", "panel", 13, "#e4c48a"),
    "b201": style("#dcd8d0", "#3f4f70", "panel", 14, "#cfa858"),
    "b202": style("#d6dccb", "#4a6d58", "panel", 13, "#cfa858"),
    "ee": style("#dde3e2", "#8ba0ab", "plain", 12, "#c94c28"),
    "e101": style("#e3e8e4", "#a7b8b4", "tile8", 14), "e201": style("#dfe6e8", "#7f95a2", "tile8", 14),
    "e202": style("#b9c4c9", "#5d6d78", "rib", 14, "#f0c04c"),
    "e102": style("#b0a9a6", "#8d8586", "block", 14, "#e0b23f"),
    "lib": style("#e8dcc0", "#8a5a3e", "panel", 16, "#d6a870"),
    "lib_stacks": style("#dccbaa", "#744636", "panel", 15, "#b37f55"),
    "lib_desk": style("#e2dac2", "#587a66", "panel", 14, "#d6a870"),
    "lib_study": style("#e6dabd", "#84543c", "panel", 15, "#d6a870"),
    "lib2_read": style("#e6dcc2", "#5d6f56", "panel", 15, "#d6a870"),
    "sport": style("#cfd3d2", "#5f7f9c", "block", 13, "#eef3ec"),
    "dorm": style("#e9e2cc", "#7fae9c", "tile4", 14, "#f4eedc"),
    "court": style("#c69458", "#a9743f", "slats", 16, "#eef3ec"),
    "fitness": style("#8d93a0", "#50566a", "plain", 12, "#ef7a30"),
    "lockers": style("#dfe9e6", "#6fa0b4", "full", 14), "showers": style("#e2ece6", "#7cbcb0", "full", 14),
}
OUTSIDE = {
    "teach": style("#ecdcbc", "#a5573f", "tile4", 15, "#7d3f33"),
    "union": style("#f0d9a4", "#cf7b3c", "tile8", 13, "#f8f1de"),
    "biz": style("#c9c4bd", "#77727e", "stone", 15, "#cfa858"),
    "ee": style("#d5dcdb", "#9fb0b4", "tile8", 13, "#c94c28"),
    "lib": style("#a9644c", "#8b4c3e", "brick", 14, "#e2d2ad"),
    "sport": style("#bcbcb8", "#98999b", "board", 14, "#4f86a8"),
    "dorm": style("#d9b48a", "#b5654a", "brick", 15, "#f0e4c6"),
}
FENCE = style("#cdbfa8", "#a5573f", "tile4", 14)
HOARD = style("#8fa39a", "#6f8a86", "rib", 14, "#e8ddc7")


# --------------------------------------------------------------------------
# Who owns a wall
# --------------------------------------------------------------------------
_zone = np.full((H, W), -1, np.int32)
for _i in range(len(C.ZONES) - 1, -1, -1):
    _z = C.ZONES[_i]
    _zone[max(0, _z["y"]):_z["y"] + _z["h"], max(0, _z["x"]):_z["x"] + _z["w"]] = _i


def zone_at(x: int, y: int) -> str:
    i = _zone[y, x] if 0 <= x < W and 0 <= y < H else -1
    return C.ZONES[i]["id"] if i >= 0 else ""


def home_of(x: int, y: int) -> tuple[str, str]:
    """(building, storey) of a tile; storey is "" on the open ground."""
    for r in C.REGIONS[1:]:
        if r["x"] <= x < r["x"] + r["w"] and r["y"] <= y < r["y"] + r["h"]:
            return r["building"], r["id"]
    for b in C.BUILDINGS:
        if b["x"] <= x < b["x"] + b["w"] and b["y"] <= y < b["y"] + b["h"]:
            return b["id"], ""
    return "", ""


def dress_of(x: int, y: int) -> tuple[dict, bool]:
    """Style of the face whose upper row is y, and whether it looks out into the open."""
    b, storey = home_of(x, y)
    if not b:
        return (HOARD if y >= 78 and x < 6 else FENCE), True
    if ROOF[min(H - 1, y + 2), x] == 0 and zone_at(x, y + 2) != "terrace":
        return OUTSIDE[b], True
    z = zone_at(x, y + 2)
    return INSIDE.get(z) or INSIDE.get(storey) or INSIDE[b], False


# --------------------------------------------------------------------------
# Faces
# --------------------------------------------------------------------------
def face_art(X: int, Y: int, w: int, s: dict, h: int = 32) -> np.ndarray:
    """A stretch of wall face, h px tall, as an array. X, Y only anchor the pattern."""
    x = np.arange(X, X + w)[None, :].repeat(h, 0)
    y = np.arange(h)[:, None].repeat(w, 1)
    a = np.zeros((h, w, 3), np.float32)
    top, low, lh, pat = s["top"], s["low"], s["lh"], s["pat"]
    a[:] = top
    cut = h - lh
    r = hsh(x, y + Y, 101)
    up_, dn = y < cut, y >= cut
    dark = lambda c, k: np.array(shade(c, -k), np.float32)
    lite = lambda c, k: np.array(shade(c, k), np.float32)
    # rain marks and scuffs run down the plaster
    col = hsh(x, x * 0 + Y, 102)
    a[up_ & (col > 0.90) & (y < 4 + hsh(x, x * 0 + Y, 103) * 12)] = dark(top, s["grime"])
    a[up_ & (r > 0.988)] = dark(top, s["grime"] * 0.8)
    a[dn] = low
    j = y - cut
    if pat in ("tile4", "brick"):
        bw, bh = (6, 4) if pat == "brick" else (4, 4)
        rows = y if pat == "brick" else j
        zone = np.ones_like(dn) if pat == "brick" else dn
        base = np.where((dn | (pat != "brick"))[..., None], np.array(low, np.float32), np.array(top, np.float32))
        off = np.where((rows // bh) % 2 == 0, 0, bw // 2)
        v = hsh((x + off) // bw, rows // bh + Y, 104)
        b = base * (0.92 + 0.16 * v)[..., None]
        ln = (rows % bh == bh - 1) | ((x + off) % bw == bw - 1)
        b[ln] = (base * (1 - s["joint"]))[ln]
        hi = (v > 0.78) & (rows % bh == 0) & ~ln
        b[hi] = b[hi] * 0.7 + 255 * 0.27
        a[zone] = b[zone]
    elif pat in ("tile8", "full"):
        zone = np.ones_like(dn) if pat == "full" else dn
        base = np.where(dn[..., None], np.array(low, np.float32), np.array(top, np.float32))
        v = hsh(x // 8, (j + 64) // 7 + Y, 105)
        b = base * (0.95 + 0.09 * v)[..., None]
        ln = (x % 8 == 7) | ((j + 63) % 7 == 6)
        b[ln] = (base * 0.84)[ln]
        hi = (x % 8 == 1) & ((j + 63) % 7 == 1) & ~ln
        b[hi] = b[hi] * 0.5 + 127
        a[zone] = b[zone]
    elif pat == "panel":
        v = hsh(x // 12, x * 0 + Y, 106)
        b = np.array(low, np.float32) * (0.93 + 0.12 * v)[..., None]
        b[(x % 12 == 11)] = dark(low, 0.36)
        b[(x % 12 == 0)] = lite(low, 0.16)
        fr = (j == 3) | (j == lh - 4)
        b[fr & (x % 12 > 1) & (x % 12 < 10)] = dark(low, 0.18)
        a[dn] = b[dn]
    elif pat == "slats":                              # sports hall: timber all the way up, white line, padded foot
        v = hsh(x // 5, x * 0 + Y, 107)
        b = np.where(up_[..., None], np.array(top, np.float32), np.array(low, np.float32)) * (0.90 + 0.17 * v)[..., None]
        b[x % 5 == 4] = b[x % 5 == 4] * 0.72
        a[:] = b
        pad = j >= lh - 9
        a[pad] = np.array(rgb("#3f5f86"), np.float32)
        a[pad & (x % 24 == 23)] = dark(rgb("#3f5f86"), 0.4)
        a[pad & (j == lh - 9)] = lite(rgb("#3f5f86"), 0.3)
    elif pat == "acoustic":                           # music room: perforated boards
        b = np.where(up_[..., None], np.array(top, np.float32), np.array(low, np.float32))
        b = b * (0.94 + 0.10 * hsh(x // 24, x * 0 + Y, 108))[..., None]
        b[up_ & (x % 3 == 1) & (y % 3 == 1) & (y > 2)] = dark(top, 0.40)
        b[x % 24 == 23] = dark(low, 0.40)
        a[:] = b
    elif pat == "stone":                              # polished slabs with narrow joints
        zone = dn
        v = hsh(x // 20, x * 0 + Y, 109)
        b = np.array(low, np.float32) * (0.92 + 0.14 * v)[..., None]
        b[(hsh(x, y // 2 + Y, 110) > 0.93)] = lite(low, 0.14)
        b[x % 20 == 19] = dark(low, 0.34)
        a[zone] = b[zone]
        a[up_ & (x % 20 == 19)] = dark(top, 0.16)
        a[up_ & (y == cut // 2)] = dark(top, 0.12)
    elif pat == "block":                              # painted breeze blocks
        rows = y // 8
        off = np.where(rows % 2 == 0, 0, 8)
        b = np.where(up_[..., None], np.array(top, np.float32), np.array(low, np.float32))
        b = b * (0.96 + 0.07 * hsh((x + off) // 16, rows + Y, 111))[..., None]
        ln = (y % 8 == 7) | ((x + off) % 16 == 15)
        b[ln] *= 0.87
        a[:] = b
    elif pat == "board":                              # fair-faced concrete with tie holes, blue band
        b = np.where(up_[..., None], np.array(top, np.float32), np.array(low, np.float32))
        b = b * (0.96 + 0.07 * hsh(x // 32, y // 16 + Y, 112))[..., None]
        b[x % 32 == 31] *= 0.84
        b[(y == 15)] *= 0.90
        b[((x % 32 == 6) | (x % 32 == 25)) & ((y % 16) == 7)] *= 0.66
        a[:] = b
    elif pat == "rib":
        b = np.where(up_[..., None], np.array(top, np.float32), np.array(low, np.float32))
        b[x % 4 == 0] = b[x % 4 == 0] * 0.8 + 50
        b[x % 4 == 2] *= 0.84
        a[:] = b
    else:                                             # plain oil paint
        a[dn & (r > 0.985)] = dark(low, 0.16)
        a[dn & (r < 0.012)] = lite(low, 0.16)
    if pat not in ("full", "brick", "slats", "rib", "board"):
        a[y == cut - 1] = dark(low, 0.34)
        a[y == cut] = np.array(s["trim"], np.float32) if s["trim"] else lite(low, 0.34)
    elif s["trim"]:
        a[y == cut - 1] = dark(top, 0.34)
        a[(y == cut) | (y == cut + 1)] = s["trim"]
    a[0] = a[0] * 0.66 + np.array(rgb("#1e1630"), np.float32) * 0.34
    a[1] = a[1] * 0.83 + np.array(rgb("#1e1630"), np.float32) * 0.17
    a[h - 1] = shade(INK, 0.06)
    a[h - 2] = a[h - 2] * 0.80 + np.array(rgb("#1e1630"), np.float32) * 0.20
    return np.clip(a, 0, 255)


def lay(im: Img, X: int, Y: int, a: np.ndarray) -> None:
    im.a[Y:Y + a.shape[0], X:X + a.shape[1], :3] = np.clip(a + 0.5, 0, 255).astype(np.uint8)


def upper(x: int, y: int) -> bool:
    """Tile x, y is the upper row of a wall face."""
    c = CODE[y, x]
    if c == FACE:
        return y + 1 < H and CODE[y + 1, x] == FACE and (y == 0 or CODE[y - 1, x] != FACE)
    return c == GLASS and y > 0 and CODE[y - 1, x] == GLASS and y + 1 < H and CODE[y + 1, x] == GLASS


def runs() -> list[tuple[int, int, int, dict, bool]]:
    """(x0, x1, y, style, outside) of every stretch of face outside the old quad."""
    out = []
    for y in range(H - 1):
        x = 0
        while x < W:
            if (x < C.M.W and y < C.M.H) or not upper(x, y):
                x += 1
                continue
            s, o = dress_of(x, y)
            x1 = x + 1
            while x1 < W and upper(x1, y) and dress_of(x1, y)[0] is s:
                x1 += 1
            out.append((x, x1, y, s, o))
            x = x1
    return out


# --------------------------------------------------------------------------
# Windows in the fronts, one kind for every building. x0..x0+w px, Y = top of the face
# --------------------------------------------------------------------------
def pane(im: Img, x: int, y: int, w: int, h: int, k: int = 0) -> None:
    """Glass with a slanted reflection and a dark upper edge."""
    im.rect(x, y, w, h, GL)
    if w > 5:
        for j in range(h):
            q = x + w - 3 - (j * 2) // 3 - (k * 3) % 5
            for i in range(3 if w > 9 else 2):
                if x <= q + i < x + w:
                    im.put(q + i, y + j, GL2)
    im.hl(x, y, w, GL3)
    im.vl(x, y, h, GL3)


def win_teach(im, X, Y, w):
    fr, dk = rgb("#5f8f78"), rgb("#33564c")
    im.rect(X, Y + 3, w, 17, fr)
    im.hl(X, Y + 3, w, shade(fr, 0.35))
    n = max(1, round(w / 14))
    for i in range(n):
        a, b = X + 1 + i * (w - 1) // n, X + 1 + (i + 1) * (w - 1) // n - 1
        pane(im, a, Y + 5, b - a, 8, i)
        pane(im, a, Y + 14, b - a, 5, i + 1)
        if i % 4 == 2:
            im.rect(a + 1, Y + 6, b - a - 2, 6, rgb("#c7bfa8"))       # a blind half down
            for j in (7, 9, 11):
                im.hl(a + 1, Y + j, b - a - 2, rgb("#a59d8b"))
    im.hl(X, Y + 20, w, dk)
    im.rect(X - 2, Y + 21, w + 4, 2, CARD)
    im.hl(X - 2, Y + 23, w + 4, rgb("#6e3a30"))


def win_union(im, X, Y, w):
    fr = rgb("#b8433a")
    im.rect(X, Y + 2, w, 28, fr)
    im.hl(X, Y + 2, w, rgb("#e88a6d"))
    n = max(1, round(w / 18))
    for i in range(n):
        a, b = X + 2 + i * (w - 2) // n, X + (i + 1) * (w - 2) // n
        pane(im, a, Y + 5, b - a, 20, i)
        if i % 3 == 1:
            c = [rgb("#fad676"), rgb("#f7a38a"), rgb("#a6d3ae")][(X // 16 + i) % 3]
            im.rect(a + 3, Y + 9, 8, 10, c)
            im.hl(a + 4, Y + 11, 6, shade(c, -0.4))
            im.hl(a + 4, Y + 14, 5, shade(c, -0.4))
    im.rect(X, Y + 25, w, 5, shade(fr, -0.22))
    im.hl(X, Y + 25, w, shade(fr, 0.2))


def win_biz(im, X, Y, w):
    fr, gold = rgb("#4a4652"), rgb("#cfa858")
    im.rect(X, Y + 2, w, 24, fr)
    n = max(1, round(w / 11))
    for i in range(n):
        a, b = X + 1 + i * (w - 1) // n, X + (i + 1) * (w - 1) // n
        pane(im, a, Y + 3, b - a, 13, i)
        im.rect(a, Y + 17, b - a, 8, GL3)
        im.hl(a, Y + 17, b - a, GL2)
    im.hl(X, Y + 16, w, gold)
    im.rect(X - 1, Y + 26, w + 2, 2, rgb("#dcd6cc"))


def win_ee(im, X, Y, w):
    fr = rgb("#9aa9b1")
    for yy, hh in ((3, 8), (13, 6)):
        im.rect(X, Y + yy, w, hh + 2, fr)
        im.hl(X, Y + yy, w, rgb("#dbe4e2"))
        n = max(1, round(w / 16))
        for i in range(n):
            a, b = X + 1 + i * (w - 1) // n, X + (i + 1) * (w - 1) // n
            pane(im, a, Y + yy + 1, b - a, hh, i + yy)
    # air conditioners on a rail
    k = rng(f"ac{X},{Y}")
    for x in range(X + 8, X + w - 18, 34):
        if k.random() < 0.7:
            im.rect(x, Y + 21, 16, 9, rgb("#c9cfcb"))
            im.frame(x, Y + 21, 16, 9, rgb("#7f8a8d"))
            im.rect(x + 2, Y + 23, 8, 5, rgb("#8d9896"))
            im.hl(x + 2, Y + 25, 8, rgb("#5f6a6c"))
            im.vl(x + 12, Y + 23, 5, rgb("#7f8a8d"))


def win_lib(im, X, Y, w):
    stone, dk = rgb("#dccba6"), rgb("#8d7a5e")
    n = max(1, round(w / 16))
    for i in range(n):
        cx = X + (2 * i + 1) * w // (2 * n)
        for j in range(25):
            half = 6 if j > 4 else (2, 4, 5, 5, 6)[j]
            im.hl(cx - half, Y + 3 + j, half * 2, stone)
        for j in range(22):
            half = 4 if j > 3 else (1, 3, 4, 4)[j]
            im.hl(cx - half, Y + 5 + j, half * 2, GL)
            if j > 2:
                im.put(cx + 2 - j // 6, Y + 5 + j, GL2)
                im.put(cx + 1 - j // 6, Y + 5 + j, GL2)
        im.vl(cx - 1, Y + 6, 21, dk)
        for j in (11, 17):
            im.hl(cx - 4, Y + 5 + j - 2, 8, dk)
        im.rect(cx - 7, Y + 28, 14, 2, stone)
        im.hl(cx - 7, Y + 30, 14, dk)


def win_sport(im, X, Y, w):
    fr = rgb("#dbe4e2")
    im.rect(X, Y + 2, w, 17, fr)
    for i in range((w - 1) // 8):
        for j in range(2):
            a = X + 1 + i * 8
            im.rect(a, Y + 3 + j * 8, 7, 7, GL if (i + j) % 3 else GL2)
            im.put(a + 1, Y + 4 + j * 8, rgb("#86b7ce"))
    im.rect(X - 1, Y + 19, w + 2, 2, rgb("#8d9396"))


WINS = {"teach": win_teach, "union": win_union, "biz": win_biz, "ee": win_ee, "lib": win_lib, "sport": win_sport, "dorm": win_teach}


def fronts(im: Img) -> None:
    for ax, wx, wy, n in C.WINDOWS:
        if ax == "h":
            b, _ = home_of(wx, wy)
            WINS[b](im, wx * T + 4, (wy + 1) * T, n * T - 8)


def pilasters(im: Img, x0: int, x1: int, y: int, s: dict, b: str) -> None:
    """What stands between the windows of a front: ribs, drain pipes, a band."""
    X, Y, w = x0 * T, y * T, (x1 - x0) * T
    if b in ("teach", "biz", "sport"):
        for x in range(x0, x1):
            free = CODE[y, x] != GLASS
            edge = free and (x + 1 < x1 and CODE[y, x + 1] == GLASS or x > x0 and CODE[y, x - 1] == GLASS or x in (x0, x1 - 1))
            if edge:
                c = {"teach": s["trim"], "biz": rgb("#8f8a90"), "sport": rgb("#a6a7a6")}[b]
                px_ = x * T + 5
                im.rect(px_, Y, 6, 31, c)
                im.vl(px_, Y, 31, shade(c, 0.28))
                im.vl(px_ + 5, Y, 31, shade(c, -0.30))
                im.hl(px_ - 1, Y + 29, 8, shade(c, -0.3))
    if b in ("union", "ee"):
        for x in range(x0 + 1, x1 - 1):
            if CODE[y, x] != GLASS and CODE[y, x - 1] == GLASS and x % 2:
                c = rgb("#c9b893") if b == "union" else rgb("#8d9ba0")
                im.vl(x * T + 7, Y, 31, shade(c, 0.2))
                im.vl(x * T + 8, Y, 31, c)
                im.vl(x * T + 9, Y, 31, shade(c, -0.35))
                for j in (6, 19):
                    im.hl(x * T + 6, Y + j, 5, shade(c, -0.35))
    if b == "sport":
        im.rect(X, Y + 23, w, 3, rgb("#4f86a8"))
        im.hl(X, Y + 23, w, rgb("#8fc0d6"))
        for ax, wx, wy, n in C.WINDOWS:           # the band must not run over glass cells: it would glow at night
            if ax == "h" and wy + 1 == y and x0 <= wx < x1:
                im.rect(wx * T, Y + 23, n * T, 3, rgb("#d9dcd6"))


def upper_front(im: Img, r: dict) -> None:
    """South side of an upper storey, seen over the edge: front with windows, then the drop into shadow."""
    b = r["building"]
    y = r["y"] + r["h"] - 2
    s = OUTSIDE[b]
    for x0, x1 in [(r["x"], r["x"] + r["w"])]:
        lay(im, x0 * T, y * T, face_art(x0 * T, y * T, (x1 - x0) * T, s))
        pilasters(im, x0, x1, y, s, b)


def drop(im: Img, r: dict) -> None:
    """The lower half of such a front sinks into the shade of the height."""
    y, X, w = (r["y"] + r["h"] - 1) * T, r["x"] * T, r["w"] * T
    k = np.linspace(0.0, 0.80, 16, dtype=np.float32)
    k = np.floor(k * 5) / 5
    im.blend_mask(X, y, np.repeat(k[:, None], w, 1), rgb("#17152a"))


# --------------------------------------------------------------------------
# Wall tops
# --------------------------------------------------------------------------
def caps(im: Img) -> None:
    top, hi, lo = (np.array(rgb(c), np.uint8) for c in ("#625969", "#8f848c", "#3b3344"))
    solid = CODE == CAP
    gtop = np.zeros_like(solid)
    gtop[1:-1] = (CODE[1:-1] == GLASS) & (CODE[2:] == GLASS) & (CODE[:-2] != GLASS)
    gtop[:C.M.H, :C.M.W] = False
    for r in C.REGIONS[1:]:                         # rows that upper_front() paints
        solid[r["y"] + r["h"] - 2:r["y"] + r["h"], r["x"]:r["x"] + r["w"]] = False
    like = np.pad(solid | gtop, 1, constant_values=True)
    ys, xs = np.nonzero(solid | gtop)
    for y, x in zip(ys, xs):
        if x < C.M.W and y < C.M.H:
            continue
        X, Y = x * T, y * T
        q = im.a[Y:Y + T, X:X + T, :3]
        q[:] = top
        r = rng(f"cap{x},{y}")
        for _ in range(3):
            q[int(r.integers(0, 16)), int(r.integers(0, 16))] = shade(tuple(int(v) for v in top), 0.10)
        if not like[y, x + 1]:
            q[0:2] = hi
        if not like[y + 1, x]:
            q[:, 0] = hi
        if not like[y + 1, x + 2]:
            q[:, 14:] = lo
        if not like[y + 2, x + 1]:
            q[13:] = lo
        if gtop[y, x]:
            q[5:10] = GL2
            q[5] = rgb("#86b7ce")


def low_wall(im: Img, x: int, y0: int, y1: int) -> None:
    """The campus wall that runs north to south: a tiled coping on top of the plain wall top."""
    X = x * T
    im.rect(X + 2, y0 * T, 11, (y1 - y0) * T, rgb("#8a5648"))
    im.vl(X + 2, y0 * T, (y1 - y0) * T, rgb("#b98068"))
    im.vl(X + 7, y0 * T, (y1 - y0) * T, rgb("#6e4038"))
    im.vl(X + 12, y0 * T, (y1 - y0) * T, rgb("#54303a"))
    for y in range(y0 * T, y1 * T, 6):
        im.hl(X + 3, y, 9, rgb("#6e4038"))


# --------------------------------------------------------------------------
# Lettering
# --------------------------------------------------------------------------
PLATE = {"teach": ("#7d3f33", "#f8f1de"), "union": ("#f8f1de", "#b8433a"), "biz": ("#3b3947", "#e4c48a"), "ee": ("#475468", "#eef3ec"),
         "lib": ("#f0e2bf", "#6e3a30"), "sport": ("#2f5f80", "#eef3ec"), "dorm": ("#2f6b5c", "#f8f1de"), "": ("#1f6a52", "#f8f1de")}


def letters(im: Img, q: dict) -> None:
    """q x, y: middle of the word, y on the upper face row."""
    b, _ = home_of(q["x"] // T, q["y"] // T)
    bg, fg = (rgb(c) for c in PLATE[b])
    size = 24 if q.get("size") == 24 else 12
    gap = 1 if size == 12 else 2
    w = text_width(q["text"], size, gap)
    Y = q["y"] // T * T
    if q["big"]:
        x, y = q["x"] - w // 2, Y + (3 if size == 24 else 5)
        board, col, rim = {"teach": ("#f3e7cc", "#7d3f33", "#7d3f33"), "union": ("#f8f1de", "#a8362f", "#a8362f"), "biz": ("#34323f", "#cfa858", "#cfa858"),
                           "ee": ("#eef1ee", "#2f5f80", "#5d7f95"), "lib": ("#5a2c2c", "#f3e3b8", "#cfa858"),
                           "sport": ("#2f5f80", "#f8f1de", "#8fb0c4")}.get(b, ("#f3e7cc", "#3a3144", "#8d7a66"))
        im.rect(x - 5, y - 2, w + 12, size + 5, rgb("#4a4350"))
        im.rect(x - 6, y - 3, w + 12, size + 5, rgb(board))
        im.frame(x - 6, y - 3, w + 12, size + 5, rgb(rim))
        text(im, q["text"], x, y, rgb(col), size, gap)
        return
    x, y = q["x"] - w // 2, Y + 3
    im.rect(x - 4, y - 1, w + 8, 14, bg)
    im.hl(x - 4, y - 1, w + 8, shade(bg, 0.25))
    im.hl(x - 4, y + 12, w + 8, shade(bg, -0.35))
    im.hl(x - 3, y + 13, w + 8, rgb("#4a4350"))
    text(im, q["text"], x, y, fg, 12, gap)


# --------------------------------------------------------------------------
# Things on walls. x px, Y = top of the face
# --------------------------------------------------------------------------
POSTER = [rgb(c) for c in ("#f8f1de", "#fad676", "#f7a38a", "#a6d3ae", "#86b7ce", "#e56a58", "#c9b4da")]


def poster(im, X, Y, seed=0, big=False):
    r = rng(f"poster{seed},{X},{Y}")
    w, h = (13, 16) if big else (9, 12)
    c = POSTER[int(r.integers(0, len(POSTER)))]
    im.rect(X, Y + 3, w, h, c)
    im.vl(X + w - 1, Y + 3, h, shade(c, -0.2))
    im.hl(X, Y + 2 + h, w, shade(c, -0.3))
    d = POSTER[int(r.integers(0, len(POSTER)))] if r.random() < 0.6 else shade(c, -0.45)
    im.rect(X + 2, Y + 5, w - 4, h // 3, d if d != c else shade(c, -0.4))
    for j in range(5 + h // 3 + 1, h + 1, 2):
        im.hl(X + 2, Y + j, int(r.integers(3, w - 3)), shade(c, -0.42))


def blackboard(im, X, Y, w, note="", green=True):
    im.rect(X, Y + 2, w, 23, rgb("#885843"))
    im.hl(X, Y + 2, w, rgb("#d6a870"))
    im.vl(X + w - 1, Y + 2, 23, rgb("#5e3a39"))
    bd = rgb("#2b5049") if green else rgb("#31424a")
    im.rect(X + 3, Y + 5, w - 6, 17, bd)
    r = rng(f"chalk{X},{Y}")
    for _ in range(w // 18):
        x, l = X + int(r.integers(5, max(6, w - 34))), int(r.integers(12, 30))
        im.blend(x, Y + int(r.integers(7, 19)), l, 2, rgb("#7fa99a"), 0.25)
    chalk = rgb("#d9e6d6")
    if note:
        text(im, note, X + 9, Y + 7, chalk)
    x = X + 14 + (text_width(note) if note else 0)
    while x < X + w - 26:
        l = int(r.integers(8, 22))
        if r.random() < 0.72:
            for j in range(2):
                im.hl(x, Y + 9 + j * 5, max(3, l - 4 * j), rgb("#a9c4b6"))
        x += l + 6
    im.vl(X + w // 2, Y + 5, 17, shade(bd, -0.25))
    im.rect(X, Y + 24, w, 2, rgb("#b37f55"))
    for i, c in enumerate(("#f8f1de", "#e56a58", "#fad676")):
        im.hl(X + 22 + i * 6, Y + 23, 4, rgb(c))


def whitewall(im, X, Y, w, tag="w"):
    im.rect(X, Y + 3, w, 19, rgb("#aeb9bd"))
    im.rect(X + 1, Y + 4, w - 2, 16, rgb("#f2f5ee"))
    r = rng(f"ww{X}{tag}")
    x = X + 5
    while x < X + w - 14:
        l = int(r.integers(6, 18))
        c = [rgb("#345783"), rgb("#c43c40"), rgb("#3a3144"), rgb("#356b40")][int(r.integers(0, 4))]
        k = r.random()
        if k < 0.55:
            for j in range(int(r.integers(1, 4))):
                im.hl(x, Y + 7 + j * 4, max(3, l - 3 * j), c)
        elif k < 0.75:
            im.frame(x, Y + 7, min(l, 12), 8, c)
        x += l + 5
    im.rect(X, Y + 21, w, 2, rgb("#7f8d93"))


def corkboard(im, X, Y, w):
    im.rect(X, Y + 2, w, 20, rgb("#885843"))
    im.rect(X + 2, Y + 4, w - 4, 16, rgb("#b98a5c"))
    r = rng(f"cork{X},{Y}")
    x = X + 4
    while x < X + w - 9:
        ww, hh = int(r.integers(6, 10)), int(r.integers(7, 12))
        c = POSTER[int(r.integers(0, len(POSTER)))]
        yy = Y + 5 + int(r.integers(0, max(1, 14 - hh)))
        im.rect(x, yy, ww, hh, c)
        im.hl(x + 1, yy + 2, ww - 3, shade(c, -0.4))
        im.hl(x + 1, yy + 4, ww - 2, shade(c, -0.4))
        im.put(x + ww // 2, yy, rgb("#c43c40"))
        x += ww + int(r.integers(1, 4))


def clock(im, X, Y, minutes=966):
    im.disc_local(X + 5, Y + 8, 5, rgb("#372f40"), rgb("#fbf8ee"))
    im.vl(X + 5, Y + 5, 4, rgb("#372f40"))
    im.hl(X + 5, Y + 8, 3, rgb("#372f40"))


def inner_window(im, X, Y, w, dark=False):
    """High windows between a corridor and a room: frosted, no view."""
    fr, g = rgb("#9aa39f"), rgb("#a9bcb8") if not dark else rgb("#5b6b72")
    im.rect(X, Y + 3, w, 12, fr)
    im.hl(X, Y + 3, w, rgb("#d7ddd6"))
    im.hl(X, Y + 14, w, rgb("#5f6b6d"))
    n = max(1, round(w / 15))
    for i in range(n):
        a, b = X + 1 + i * (w - 1) // n, X + (i + 1) * (w - 1) // n
        im.rect(a, Y + 5, b - a, 8, g)
        im.hl(a, Y + 5, b - a, shade(g, -0.18))
        for j in range(5):
            im.put(b - 3 - j, Y + 6 + j, shade(g, 0.4))
            im.put(b - 4 - j, Y + 6 + j, shade(g, 0.4))


def mirror(im, X, Y, w):
    im.rect(X, Y + 2, w, 26, rgb("#6d7d8d"))
    n = max(1, w // 32)
    for i in range(n):
        a, b = X + 1 + i * (w - 1) // n, X + (i + 1) * (w - 1) // n
        im.rect(a, Y + 3, b - a, 23, rgb("#a3b4b8"))
        im.rect(a, Y + 17, b - a, 9, rgb("#7d8a94"))
        for j in range(12):
            for k in (0, 1, 2, 6):
                im.put(a + 16 - j + k, Y + 5 + j, rgb("#cfdcda"))


def pipes(im, X, Y, w):
    for j, c in ((3, "#c94c28"), (7, "#9aa9b1"), (10, "#9aa9b1")):
        cc = rgb(c)
        im.rect(X, Y + j, w, 2, cc)
        im.hl(X, Y + j + 2, w, shade(cc, -0.4))
        for x in range(X + 6, X + w, 40):
            im.rect(x, Y + j - 1, 3, 4, shade(cc, -0.25))


def curtain_wall(im, X, Y, w, c="#7c3340"):
    cc = rgb(c)
    im.rect(X, Y + 1, w, 29, cc)
    for i in range(0, w, 5):
        im.vl(X + i, Y + 2, 28, shade(cc, 0.18))
        im.vl(X + i + 2, Y + 2, 28, shade(cc, -0.28))
        im.vl(X + i + 3, Y + 2, 28, shade(cc, -0.14))
    im.rect(X - 2, Y + 1, w + 4, 2, rgb("#d6a870"))


def aircon(im, X, Y):
    im.rect(X, Y + 3, 22, 8, rgb("#eef0e8"))
    im.hl(X, Y + 3, 22, rgb("#fffaf0"))
    im.hl(X + 1, Y + 9, 20, rgb("#8d9896"))
    im.hl(X, Y + 11, 22, rgb("#a9aca6"))
    im.put(X + 19, Y + 6, rgb("#5a9149"))


def fusebox(im, X, Y):
    im.rect(X, Y + 5, 11, 15, rgb("#8d9ba0"))
    im.frame(X, Y + 5, 11, 15, rgb("#4d5b66"))
    im.hl(X + 3, Y + 9, 5, rgb("#f0c04c"))
    im.hl(X + 2, Y + 10, 7, rgb("#f0c04c"))
    im.put(X + 8, Y + 14, rgb("#2c3444"))
    im.vl(X + 5, Y, 5, rgb("#7f8d93"))


def exit_plate(im, X, Y, way="r"):
    """Green evacuation plate: running figure and arrow."""
    im.rect(X, Y + 3, 24, 11, rgb("#1f7a5c"))
    im.frame(X, Y + 3, 24, 11, rgb("#cfe8d8"))
    w = rgb("#eef3ec")
    ox = 14 if way == "l" else 4
    im.ascii(["..WW.", "..WW.", ".WWWW", "W.WW.", ".WWW.", "W..W.", "...WW"], {"W": w}, X + ox, Y + 5)
    ax = X + (4 if way == "l" else 13)
    im.hl(ax, Y + 8, 7, w)
    for d in (1, 2):
        ex = ax + (d if way == "l" else 6 - d)
        im.put(ex, Y + 8 - d, w)
        im.put(ex, Y + 8 + d, w)


def photo_row(im, X, Y, n, c="#d6a870"):
    r = rng(f"photo{X},{Y}")
    for i in range(n):
        x = X + i * 18
        im.rect(x, Y + 4, 13, 11, rgb(c))
        im.frame(x, Y + 4, 13, 11, rgb("#5e3a39"))
        b = [rgb("#86b7ce"), rgb("#a6d3ae"), rgb("#d2c6ac"), rgb("#c9b4da")][int(r.integers(0, 4))]
        im.rect(x + 2, Y + 6, 9, 7, b)
        im.rect(x + 2, Y + 10, 9, 3, shade(b, -0.35))
        im.rect(x + 5, Y + 8, 3, 3, rgb("#51475a"))


def paper_strip(im, X, Y, w, words, c="#c43c40"):
    """Festival streamer with words."""
    im.rect(X, Y + 2, w, 15, rgb(c))
    im.hl(X, Y + 2, w, shade(rgb(c), 0.3))
    im.hl(X, Y + 16, w, shade(rgb(c), -0.35))
    text(im, words, X + (w - text_width(words, 12, 1)) // 2, Y + 4, rgb("#fff0b4"), 12, 1)


def bunting(im, X, Y, w, dy=0):
    cols = [rgb(c) for c in ("#e56a58", "#fad676", "#a6d3ae", "#86b7ce", "#f8f1de")]
    for i in range(0, w - 8, 11):
        sag = int(round(3 * np.sin((i % 88) / 88 * np.pi)))
        c = cols[(i // 11) % 5]
        im.hl(X + i, Y + dy + sag, 11, rgb("#51475a"))
        for j in range(6):
            im.hl(X + i + 1 + j // 2, Y + dy + sag + 1 + j, max(1, 8 - 2 * (j // 2) - (j % 2)), c if j else shade(c, 0.3))


def shelf_wall(im, X, Y, w):
    """Built-in shelves full of folders."""
    im.rect(X, Y + 2, w, 28, rgb("#6e4a38"))
    r = rng(f"shelfw{X},{Y}")
    for j in (4, 13, 22):
        im.rect(X + 2, Y + j, w - 4, 7, rgb("#3b2430"))
        x = X + 3
        while x < X + w - 5:
            k = int(r.integers(2, 4))
            hh = int(r.integers(4, 7))
            c = [rgb(v) for v in ("#c43c40", "#345783", "#d6a870", "#356b40", "#e8ddc7", "#6b5494")][int(r.integers(0, 6))]
            if r.random() < 0.88:
                im.rect(x, Y + j + 7 - hh, k, hh, c)
            x += k + (1 if r.random() < 0.15 else 0)
        im.hl(X + 2, Y + j + 7, w - 4, rgb("#b37f55"))


def hooks(im, X, Y, w):
    im.rect(X, Y + 6, w, 2, rgb("#885843"))
    r = rng(f"hooks{X},{Y}")
    for i in range(4, w - 4, 9):
        im.put(X + i, Y + 8, rgb("#c9d3d3"))
        if r.random() < 0.45:
            c = [rgb("#c43c40"), rgb("#345783"), rgb("#ecb44a"), rgb("#e8ddc7")][int(r.integers(0, 4))]
            im.rect(X + i - 2, Y + 9, 5, 9, c)
            im.vl(X + i + 2, Y + 9, 9, shade(c, -0.3))


def flags(im, X, Y, n):
    cols = ("#c43c40", "#345783", "#ecb44a", "#356b40", "#6b5494")
    for i in range(n):
        c = rgb(cols[i % 5])
        x = X + i * 15
        for j in range(15):
            im.hl(x + max(0, j - 10), Y + 2 + j, 10 - 2 * max(0, j - 10), c if j else shade(c, 0.3))
        im.hl(x + 3, Y + 7, 4, rgb("#fff0b4"))
        im.put(x + 4, Y + 9, rgb("#fff0b4"))


def hatch(im, X, Y, w):
    """Serving hatch with a steel shutter half up."""
    im.rect(X, Y + 3, w, 19, rgb("#3a3340"))
    for j in range(3, 11, 2):
        im.hl(X, Y + j, w, rgb("#9aa9b1"))
        im.hl(X, Y + j + 1, w, rgb("#6d7d8d"))
    im.rect(X - 1, Y + 21, w + 2, 3, rgb("#c9d3d3"))
    im.hl(X - 1, Y + 23, w + 2, rgb("#6d7d8d"))
    im.frame(X - 1, Y + 2, w + 2, 21, rgb("#6d7d8d"))


def map_plate(im, X, Y):
    im.rect(X, Y + 2, 20, 16, rgb("#f1e8d2"))
    im.frame(X, Y + 2, 20, 16, rgb("#6d7d8d"))
    for x, y, w, h, c in ((2, 2, 7, 4, "#a5573f"), (11, 2, 6, 4, "#d98a4a"), (2, 8, 7, 4, "#8f8a90"), (11, 8, 6, 5, "#86b7ce")):
        im.rect(X + x, Y + 2 + y, w, h, rgb(c))
    im.put(X + 8, Y + 9, rgb("#c43c40"))
    im.put(X + 9, Y + 9, rgb("#c43c40"))


def _disc_local(self, cx, cy, r, edge, fill):
    for j in range(-r, r + 1):
        for i in range(-r, r + 1):
            d = (i * i + j * j) ** 0.5
            if d <= r + 0.3:
                self.put(cx + i, cy + j, fill if d <= r - 0.9 else edge)


Img.disc_local = _disc_local


# --------------------------------------------------------------------------
# Stairs
# --------------------------------------------------------------------------
def rail(im, X, Y0, Y1):
    """Steel handrail with a wooden grip, seen from the front, going into the picture."""
    im.vl(X, Y1, Y0 - Y1, rgb("#4d5b66"))
    im.vl(X + 1, Y1, Y0 - Y1, rgb("#d6a870"))
    im.vl(X + 2, Y1, Y0 - Y1, rgb("#885843"))
    for y in range(Y0, Y1, -9):
        im.rect(X, y - 3, 3, 3, rgb("#c9d3d3"))
        im.hl(X, y, 3, rgb("#2c3444"))


def stairs_up(im: Img, cx: int, ly: int, tread="#c9bda6") -> None:
    """A flight that climbs away from us into a recess of the wall: lit risers and treads, narrower and dimmer with height.
    cx, ly: landing in px. The wall face above the landing ends at the tile row of the landing."""
    foot = ly // T * T                       # bottom of the wall face
    top = foot - 32
    x0, w = cx - 24, 48
    im.rect(x0 - 3, top, w + 6, 32, rgb("#3b3344"))
    im.rect(x0, top, w, 32, rgb("#211c2b"))
    im.hl(x0 - 3, top, w + 6, rgb("#8f848c"))
    c = rgb(tread)
    n, rise = 8, 5
    y = foot + 7
    for i in range(n):
        k = i / (n - 1)
        ins = i // 2
        yy = y - (i + 1) * rise
        tr, rs = lerp_c(shade(c, 0.16), rgb("#4a4350"), k * 0.75), lerp_c(shade(c, -0.36), rgb("#241d2d"), k * 0.8)
        im.rect(x0 + ins, yy, w - 2 * ins, 2, tr)
        im.hl(x0 + ins, yy, w - 2 * ins, shade(tr, 0.22))
        im.rect(x0 + ins, yy + 2, w - 2 * ins, rise - 2, rs)
        im.hl(x0 + ins, yy + 2, w - 2 * ins, lerp_c(rgb("#e0a23a"), rs, 0.25 + 0.6 * k))
    im.hl(x0, foot + 7, w, shade(INK, 0.06))
    for i in range(8):                       # shadow of the wall on both cheeks
        im.vl(x0 + i // 2, top, 32 - i * 3, rgb("#2b2435"))
        im.vl(x0 + w - 1 - i // 2, top, 32 - i * 3, rgb("#2b2435"))
    rail(im, x0 - 2, foot + 6, top + 6)
    rail(im, x0 + w, foot + 6, top + 6)


def stairs_down(im: Img, cx: int, ly: int, tread="#c9bda6") -> None:
    """A flight that sinks away from us: a dark well in the floor and wall, treads only (no risers show), rail round its rim."""
    foot = ly // T * T
    top = foot - 32
    x0, w = cx - 24, 48
    im.rect(x0 - 3, top, w + 6, 40, rgb("#2b2435"))
    im.rect(x0, top, w, 40, rgb("#15121c"))
    im.hl(x0 - 3, top, w + 6, rgb("#8f848c"))
    # far wall of the well, lit a little by the storey below
    im.rect(x0 + 6, top + 2, w - 12, 9, rgb("#34303f"))
    im.rect(x0 + 10, top + 6, w - 20, 5, rgb("#4d4a55"))
    c = rgb(tread)
    n = 7
    y = foot + 8
    for i in range(n):
        k = i / (n - 1)
        hgt = 5 if i < 3 else 4
        y -= hgt
        ins = 1 + i
        tr = lerp_c(shade(c, 0.06), rgb("#2a2533"), min(1.0, k * 1.05))
        im.rect(x0 + ins, y, w - 2 * ins, hgt, tr)
        im.hl(x0 + ins, y, w - 2 * ins, lerp_c(rgb("#e0a23a"), rgb("#2a2533"), 0.15 + 0.8 * k))     # nosing on the far edge
        im.hl(x0 + ins, y + 1, w - 2 * ins, shade(tr, -0.35))
    im.hl(x0, foot + 8, w, rgb("#e4d8bf"))
    # kerb and railing along both sides of the opening
    for x in (x0 - 3, x0 + w):
        im.rect(x, top + 4, 3, foot + 8 - top - 4, rgb("#8d8586"))
        im.vl(x, top + 4, foot + 4 - top, rgb("#cdc1b1"))
        for yy in range(foot + 7, top + 6, -9):
            im.rect(x, yy - 11, 3, 11, rgb("#9aa9b1"))
            im.vl(x + 2, yy - 11, 11, rgb("#475468"))
        im.rect(x, top - 4, 3, foot - 4 - top + 4, rgb("#b37f55"))
        im.vl(x, top - 4, foot - top, rgb("#d6a870"))


def stair_plate(im, cx, ly, words, up, twin=None):
    """Little plate beside the flight: arrow and floor. Right of it, or left where a wall follows; between twins one under
    the other, with an arrow to the side."""
    foot = ly // T * T
    w = text_width(words, 12, 1) + 16
    x, y = cx + 30, foot - 29
    if twin is not None:
        left = cx < twin
        w = 24
        x, y = (cx + twin) // 2 - w // 2, foot - (31 if left else 15)
        im.rect(x, y, w, 14, rgb("#1f6a52"))
        im.frame(x, y, w, 14, rgb("#cfe8d8"))
        for j in range(4):
            im.vl(x + (3 + j if left else w - 4 - j), y + 7 - j, 1 + 2 * j, rgb("#f8f1de"))
        text(im, words, x + (9 if left else 2), y + 1, rgb("#f8f1de"), 12, 0)
        return
    if any(C.grid[(foot - 8) // T][(x + i) // T] != C.FACE for i in range(0, w + 1, 4)):
        x = cx - 30 - w
    im.rect(x, y, w, 14, rgb("#1f6a52"))
    im.frame(x, y, w, 14, rgb("#cfe8d8"))
    c = rgb("#f8f1de")
    for j in range(4):
        jj = j if up else 3 - j
        im.hl(x + 7 - j, y + (4 + j if up else 9 - j), 1 + 2 * j, c)
    im.rect(x + 6, y + (7 if up else 3), 3, 4, c)
    text(im, words, x + 14, y + 1, c, 12, 1)
