"""Character sheets: hand-drawn heads and outfits on an integer-pixel puppet.

Every sheet shares one layout (see ANIMS) so the engine needs a single table.
Frame 32x42, feet stand on y = 38, horizontal centre between columns 15 and 16.
Facing left is the mirrored right view.
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from heads import HEADS  # noqa: E402
from px import INK, Img, lerp_c, preview, ramp, rgb, shade, write_json  # noqa: E402

FW, FH, BASE = 32, 42, 38
DIRS = ["d", "u", "r"]

# name: (frames, directions)
HUMAN_ANIMS = {
    "idle": 4, "walk": 8, "run": 8, "sneak": 8, "push": 8, "shove": 4, "throw": 4,
    "hurt": 2, "limp": 8, "carry": 8, "sit": 2, "raise": 3, "work": 4, "phone": 2, "down": 2,
}
CROWD_ANIMS = {"idle": 4, "walk": 8, "run": 8, "sit": 2, "work": 4}
SICK_ANIMS = {
    "idle": 6, "walk": 8, "run": 8, "alert": 3, "windup": 3, "lunge": 3,
    "stagger": 3, "bang": 4, "down": 2,
}

# --------------------------------------------------------------------------
# Outfits. 10x9 for front/back, 8x9 for side.
# --------------------------------------------------------------------------
OUTFITS = {
    "vest": {
        "d": ["..VTTTTV..", ".VVTTTTVv.", "VVVTTTTVVv", "RRRTttTRRr", "VVVVTTVVVv",
              "VVVVttVVvv", "RRRRTTRRRr", "vVVVttVVvv", ".KKKKKKKk."],
        "u": ["..VVVVVV..", ".VVVVVVVv.", "VVRVVVVRVv", "VVRVVVVRVv", "VVRVVVVRvv",
              "RRRRRRRRRr", "VVVVVVVVvv", "vVVVVVVvvv", ".KKKKKKKk."],
        "r": ["..VVVVT.", ".VVVVVTT", ".VVRVVTt", "VVVRVVVT", "VVVRVVVt",
              "RRRRRRRr", "vVVVVVVv", "vVVVVVvv", ".KKKKKKk"],
        "sleeve": 3,
    },
    "denim": {
        "d": ["..JTTTTJ..", ".JLTTTTJj.", "JLJTTTTJJj", "JLJTWWTJJj", "JJjTWWTjJj",
              "JJjTTTTjJj", "JJjTTTTjjj", ".JjTTTTjj.", ".KKKYYKKk."],
        "u": ["..JJJJJJ..", ".JLLLLLJj.", "JLJJYJJJJj", "JLJYYYJJJj", "JJJJYJJJJj",
              "JJJJJJJJjj", "JJjJJJJjjj", ".JJJJJJjj.", ".KKKKKKKk."],
        "r": ["..JJJJT.", ".JLLJJTT", ".JLJJJTT", "JLJJJJJT", "JJJJJJJT",
              "JJJJJJjT", "JJJJJjjT", ".JJJJjj.", ".KKKKKKk"],
        "sleeve": 6,
    },
    "scrub": {
        "d": ["..TTWWTT..", ".TLTWWTTt.", "TLTTTTTTTt", "TLTTTTWWTt", "TTTTTTAATt",
              "TTTTTTTTTt", "TtTTTTTTtt", "TTTTTTTTtt", ".TTTTTTTt."],
        "u": ["..TTTTTT..", ".TLLLTTTt.", "TLTTTTTTTt", "TLTTTTTTTt", "TTTTTTTTTt",
              "TTTTTTTTtt", "TtTTTTTTtt", "TTTTTTTttt", ".TTTTTTTt."],
        "r": ["..TTTTW.", ".TLLTTTW", ".TLTTTTT", "TLTTTTTT", "TTTTTTTT",
              "TTTTTTTt", "tTTTTTTt", "tTTTTTtt", ".TTTTTTt"],
        "sleeve": 4,
    },
    "apron": {
        "d": ["..CWccWC..", ".CcWWWWcC.", "CcCWWWWCcC", "cCWWWWWWcC", "CWWWWWWWWc",
              "cWWwwwwWWC", "CWWwWWwWWc", ".WWWWWWWw.", ".WWWWWWWw."],
        "u": ["..CcCcCc..", ".CWcCcCWC.", "CcCWCcWCcC", "cCcCWWCcCc", "CcCWCcWCcC",
              "cWWWWWWWWc", "CcCWWWWCcC", ".CcCWWCcC.", ".cCcWWcCc."],
        "r": ["..CcCcW.", ".CcCcCWW", ".cCcCcWW", "CcCcCWWW", "cCcCWWWW",
              "WWWWWWWw", "CcCcWWWw", ".cCcWWWw", ".CcCWWWw"],
        "sleeve": 4, "skirt": 3,
    },
    "tee": {
        "d": ["..TTTTTT..", ".TLTTTTTt.", "TLTTTTTTTt", "TLTWWWWTTt", "TTTWWWWTTt",
              "TTTTWWTTTt", "TTTTTTTTtt", "tTTTTTTTtt", ".TTTTTTTt."],
        "u": ["..TTTTTT..", ".TLLTTTTt.", "TLTTTTTTTt", "TLTTTTTTTt", "TTTTTTTTTt",
              "TTTTTTTTtt", "TTTTTTTTtt", "tTTTTTTttt", ".TTTTTTTt."],
        "r": ["..TTTTT.", ".TLLTTTT", ".TLTTTTT", "TLTTTTTW", "TTTTTTTW",
              "TTTTTTTt", "tTTTTTTt", "tTTTTTtt", ".TTTTTTt"],
        "sleeve": 3,
    },
    "track": {
        "d": ["..TWWWWT..", ".TLTKTTTt.", "TLTTKTTTTt", "WLTTKTTTTw", "WTTTKTTTTw",
              "WTTTKTTTTw", "TTTTKTTTtt", "tTTTKTTTtt", ".KKKKKKKk."],
        "u": ["..TWWWWT..", ".TLLTTTTt.", "TLTTTTTTTt", "WLTWWWWTTw", "WTTTTTTTTw",
              "WTTTTTTTtw", "TTTTTTTTtt", "tTTTTTTttt", ".KKKKKKKk."],
        "r": ["..TTTWW.", ".TLWWTTT", ".TLWTTTT", "TLTWTTTT", "TTTWTTTT",
              "TTTWTTTt", "tTTWTTTt", "tTTTTTtt", ".KKKKKKk"],
        "sleeve": 6,
    },
    "hood": {
        "d": [".tTTttTTt.", ".TLTttTTt.", "TLTWTTWTTt", "TLTWTTWTTt", "TTTTTTTTTt",
              "TTttttttTt", "TTtTTTTtTt", "tTTTTTTTtt", ".ttttttttt"],
        "u": [".ttTTTTtt.", ".TttttttT.", "TLTttttTTt", "TLTTttTTTt", "TTTTTTTTTt",
              "TTTTTTTTTt", "TTTTTTTTtt", "tTTTTTTttt", ".ttttttttt"],
        "r": [".ttTTTT.", ".tTTLTTT", ".TTLTTTT", "TTLTTTTT", "TTTTTTTT",
              "TTTTTttt", "TTTTtTTt", "tTTTTTtt", ".ttttttt"],
        "sleeve": 6,
    },
}


def tones(base, light=0.28, dark=0.34):
    base = rgb(base) if isinstance(base, str) else base
    return base, shade(base, -dark), shade(base, light)


class Char:
    def __init__(self, head, outfit, hair, top, pants, shoes="#e8ddc7", skin=None, accents=None,
                 extra=None, top2=None, sick=False, scale_h=0):
        self.head, self.outfit = HEADS[head], OUTFITS[outfit]
        sk = [rgb(c) if isinstance(c, str) else c for c in (skin or ["#f2bf99", "#cf8a69"])]
        hb, hd, hl = tones(hair, 0.30, 0.40)
        t, td, tl = tones(top)
        self.t, self.td, self.tl = t, td, tl
        self.p, self.pd, self.pl = tones(pants, 0.18, 0.36)
        self.s, self.sd, _ = tones(shoes, 0.2, 0.4)
        self.skin, self.skind = sk
        self.sick, self.extra, self.scale_h = sick, extra, scale_h
        acc = accents or {}
        a = rgb(acc.get("A", "#2f8f8a"))
        b = rgb(acc.get("B", "#e8ddc7"))
        self.key = {
            "H": hb, "h": hd, "L": hl, "S": self.skin, "s": self.skind,
            "e": rgb(acc.get("eye", "#2a1c2a")), "W": rgb(acc.get("W", "#eef3ec")),
            "m": rgb("#a2564c") if not sick else rgb("#5a3a42"),
            "b": lerp_c(self.skin, rgb("#e8756a"), 0.42) if not sick else self.skind,
            "A": a, "a": shade(a, -0.35), "B": b,
        }
        v = rgb(top2) if top2 else t
        self.okey = {
            "T": t, "t": td, "l": tl, "L": tl, "W": rgb("#f1ead6"), "w": rgb("#cbbfae"),
            "V": v, "v": shade(v, -0.32), "R": rgb("#f3f2b8"), "r": rgb("#c9c587"),
            "K": rgb("#3a3144"), "k": rgb("#282130"), "J": v, "j": shade(v, -0.32),
            "Y": rgb("#f0c04c"), "A": rgb("#d2484a"), "C": rgb("#c86a4c"), "c": rgb("#8d3f3f"),
        }
        if outfit == "denim":
            self.okey["L"] = shade(v, 0.28)
        if sick:
            for k in list(self.okey):
                g = sum(self.okey[k]) / 3
                self.okey[k] = lerp_c(lerp_c(self.okey[k], (g, g, g), 0.42), rgb("#39424c"), 0.24)
            for n in ("p", "pd", "pl", "s", "sd", "t", "td", "tl"):
                setattr(self, n, lerp_c(getattr(self, n), rgb("#39424c"), 0.30))
        self.sleeve = v if outfit in ("denim",) else t
        self.sleeved = shade(self.sleeve, -0.32)
        if sick:
            self.sleeve = lerp_c(self.sleeve, rgb("#4a5560"), 0.32)
            self.sleeved = lerp_c(self.sleeved, rgb("#39424c"), 0.32)


# --------------------------------------------------------------------------
# Motion
# --------------------------------------------------------------------------
def gait(p: float, s: float, lift: float):
    p %= 1.0
    if p < 0.5:
        return s * (1 - 4 * p), 0.0
    q = (p - 0.5) * 2
    e = q * q * (3 - 2 * q)
    return -s + 2 * s * e, lift * math.sin(math.pi * q)


def pose(anim: str, i: int, n: int, sick: bool) -> dict:
    p = i / n
    P = dict(a=(0, 0), b=(0, 0), bob=0, crouch=0, lean=0, hx=0, hy=0, arms="swing", sw=0.0, t=p, tilt=0)
    if anim == "idle":
        if sick:
            sway = [0, 1, 1, 0, -1, -1][i % 6]
            P.update(hx=sway, hy=1, bob=1 if i in (2, 5) else 0, arms="hang", sw=sway * 0.4, lean=1, tilt=sway)
        else:
            P.update(bob=1 if i in (1, 2) else 0)
    elif anim == "walk":
        if sick:
            ax, al = gait(p, 4, 2.0)
            bx, _ = gait(p + 0.5, 2.6, 0.0)
            P.update(a=(ax, al), b=(bx - 1, 0), bob=[1, 1, 0, 0, 1, 2, 1, 0][i], arms="hang",
                     sw=math.sin(p * math.tau) * 0.8, lean=2, hy=1, hx=[0, 0, 1, 1, 1, 0, 0, 0][i],
                     tilt=[0, 0, 1, 1, 0, 0, -1, -1][i])
        else:
            P.update(a=gait(p, 4.4, 2.2), b=gait(p + 0.5, 4.4, 2.2), bob=[1, 1, 0, 0, 1, 1, 0, 0][i],
                     sw=math.cos(p * math.tau))
    elif anim == "run":
        if sick:
            P.update(a=gait(p, 6.2, 3.4), b=gait(p + 0.5, 5.2, 2.2), bob=[1, 0, 0, 1, 2, 1, 0, 1][i],
                     lean=3, hy=1, hx=1, arms="reach", sw=math.sin(p * math.tau))
        else:
            P.update(a=gait(p, 6.6, 4.2), b=gait(p + 0.5, 6.6, 4.2), bob=[1, 0, -1, 0, 1, 0, -1, 0][i],
                     lean=2, hx=1, sw=math.cos(p * math.tau) * 1.6, arms="pump")
    elif anim == "sneak":
        P.update(a=gait(p, 4.2, 1.6), b=gait(p + 0.5, 4.2, 1.6), crouch=3, lean=2, hx=1,
                 bob=[0, 1, 0, 0, 0, 1, 0, 0][i], arms="guard", sw=math.cos(p * math.tau) * 0.5)
    elif anim == "push":
        P.update(a=gait(p, 5.2, 2.2), b=gait(p + 0.5, 5.2, 2.2), crouch=1, lean=3, hx=1,
                 bob=[0, 1, 0, 0, 0, 1, 0, 0][i], arms="push")
    elif anim == "limp":
        ax, al = gait(p, 4, 1.6)
        bx, bl = gait(p + 0.5, 2.2, 2.6)
        P.update(a=(ax, al), b=(bx, max(bl, 0.8)), bob=[0, 0, 1, 1, 1, 0, 0, 0][i], lean=1,
                 arms="brace", sw=math.cos(p * math.tau) * 0.4)
    elif anim == "carry":
        P.update(a=gait(p, 4.0, 2.0), b=gait(p + 0.5, 4.0, 2.0), bob=[1, 1, 0, 0, 1, 1, 0, 0][i],
                 arms="carry", lean=-1)
    elif anim == "shove":
        P.update(a=([2, -1, 6, 5][i], 0), b=([-3, -4, -4, -4][i], 0), crouch=[1, 2, 1, 0][i],
                 lean=[-1, -2, 4, 2][i], hx=[0, -1, 2, 1][i], arms=["guard", "guard", "push", "push"][i], sw=0)
    elif anim == "throw":
        P.update(a=([1, -1, 5, 4][i], 0), b=([-3, -4, -3, -3][i], 0), lean=[-1, -2, 3, 1][i],
                 hx=[0, -1, 1, 0][i], arms=["throw0", "throw0", "throw1", "swing"][i], crouch=[0, 1, 0, 0][i])
    elif anim == "hurt":
        P.update(a=(3, 0), b=(-3, 0), lean=-2 + i, hx=-1, hy=1, crouch=2 - i, arms="flail")
    elif anim == "sit":
        P.update(arms="lap", bob=i, sit=True)
    elif anim == "raise":
        P.update(arms=["guard", "raise", "raise"][i], bob=[1, -1, 0][i])
    elif anim == "work":
        P.update(arms="work", sw=[-1, 0, 1, 0][i], hy=1 if i in (1, 2) else 0, crouch=1, lean=1)
    elif anim == "phone":
        P.update(arms="phone", hy=i)
    elif anim == "alert":
        P.update(arms="hang", hy=[1, -1, 0][i], hx=[0, -1, 1][i], lean=[1, -1, 1][i], bob=[1, 0, 0][i],
                 tilt=[1, 0, 0][i])
    elif anim == "windup":
        P.update(a=(3, 0), b=(-4, 0), crouch=[1, 3, 4][i], lean=[0, -2, -3][i], hx=[0, -1, -1][i],
                 arms="windup")
    elif anim == "lunge":
        P.update(a=([6, 8, 5][i], [2, 0, 0][i]), b=([-6, -7, -4][i], 0), crouch=[0, 1, 3][i],
                 lean=[4, 6, 4][i], hx=[2, 3, 2][i], arms="reach", sw=1.0)
    elif anim == "stagger":
        P.update(a=([-2, -5, -3][i], [2, 0, 0][i]), b=([3, 4, 2][i], 0), lean=[-4, -5, -2][i],
                 hx=[-2, -2, 0][i], hy=[0, 1, 2][i], arms="flail", crouch=[0, 1, 2][i])
    elif anim == "bang":
        P.update(a=(3, 0), b=(-3, 0), lean=[1, 3, 4, 2][i], hx=[0, 1, 2, 1][i],
                 arms=["windup", "bang", "bang", "guard"][i], sw=[0, 0, 1, 0][i])
    return P


def rnd(v: float) -> int:
    return int(math.floor(v + 0.5))


# --------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------
def draw_head(img: Img, c: Char, d: str, x: int, y: int, tilt: int) -> None:
    rows = c.head[d]
    x -= (len(rows[0]) - 16) // 2
    for j, row in enumerate(rows):
        off = 0
        if tilt:
            off = tilt if j < 5 else 0
        for i, ch in enumerate(row):
            col = c.key.get(ch)
            if col is not None:
                img.put(x + i + off, y + j, col)


def draw_torso(img: Img, c: Char, d: str, x: int, y: int, lean: int, rows_used: int = 9) -> None:
    rows = c.outfit[d]
    for j in range(rows_used):
        row = rows[j]
        off = rnd(lean * (1 - j / 8.0)) if d == "r" else 0
        for i, ch in enumerate(row):
            col = c.okey.get(ch)
            if col is not None:
                img.put(x + i + off, y + j, col)


def vlimb(img: Img, x: int, y: int, rows: int, dx: float, w: int, col, cold, bend: float = 0.0, split=None, col2=None,
          col2d=None) -> tuple[int, int]:
    """Column-shifted limb: crisp steps instead of a rotated blob."""
    ox = 0
    for j in range(rows):
        t = (j + 1) / max(1, rows)
        ox = rnd(dx * t + bend * math.sin(math.pi * t))
        a, b = (col, cold) if split is None or j < split else (col2, col2d)
        for i in range(w):
            img.put(x + i + ox, y + j, b if i == w - 1 else a)
    return x + ox, y + rows


def legs_front(img: Img, c: Char, P: dict, hip_y: int, back: bool) -> None:
    rows = BASE - 2 - hip_y
    for side, (fx, lift) in ((0, P["a"]), (1, P["b"])):
        x = 12 if side == 0 else 16
        fwd = fx / 6.0 * (-1 if back else 1)
        up = rnd(lift * 0.9 + max(0.0, -fwd) * 1.4)
        col, cold = (c.p, c.pd)
        if fwd < -0.25:
            col, cold = c.pd, shade(c.pd, -0.2)
        r = max(1, rows - up)
        img.rect(x, hip_y, 4, r, col)
        img.vl(x + 3 if side == 1 else x + 3, hip_y, r, cold)
        if side == 0:
            img.vl(x, hip_y, r, c.pl if fwd >= -0.25 else col)
        sc, sd = (c.s, c.sd) if fwd >= -0.25 else (c.sd, shade(c.sd, -0.2))
        img.rect(x, hip_y + r, 4, 2, sc)
        img.hl(x, hip_y + r + 1, 4, sd)
    img.vl(15, hip_y + 1, max(1, rows - 2), shade(c.pd, -0.25))


def legs_side(img: Img, c: Char, P: dict, hip_y: int) -> None:
    rows = BASE - 2 - hip_y
    order = [("b", c.pd, shade(c.pd, -0.22), c.sd, shade(c.sd, -0.25)), ("a", c.p, c.pd, c.s, c.sd)]
    for k, col, cold, sc, sd in order:
        fx, lift = P[k]
        up = rnd(lift)
        r = max(1, rows - up)
        bend = 1.2 * lift / 3 + P["crouch"] * 0.55
        x, y = vlimb(img, 14, hip_y, r, fx * 0.85, 4, col, cold, bend)
        toe = 1 if lift < 1.2 else 0
        img.rect(x, y, 4 + toe, 2, sc)
        img.hl(x, y + 1, 4 + toe, sd)


def arm_front(img: Img, c: Char, side: int, P: dict, sy: int, back: bool) -> None:
    mode, sw = P["arms"], P["sw"] * (1 if side == 0 else -1)
    x = 9 if side == 0 else 20
    sl = c.outfit["sleeve"]
    col, cold = c.sleeve, c.sleeved
    sk, skd = c.skin, c.skind
    if side == 1:
        col = lerp_c(col, cold, 0.45)
        sk = lerp_c(sk, skd, 0.4)

    def limb(ax, ay, rows, dx, w=3, split=sl, dark=False):
        a, b = (cold, shade(cold, -0.15)) if dark else (col, cold)
        s1, s2 = (skd, shade(skd, -0.2)) if dark else (sk, skd)
        vlimb(img, ax, ay, rows, dx, w, a, b, 0, split, s1, s2)

    if mode in ("swing", "pump"):
        if back:
            sw = -sw
        k = rnd(sw * (1.2 if mode == "swing" else 1.6))
        inward = (1 if side == 0 else -1) * (1 if sw > 0.6 else 0)
        limb(x, sy, 7 + k, inward, dark=sw < -0.5)
    elif mode == "hang":
        extra = 2 if side == 0 else 0
        limb(x, sy + 1, 8 + extra + rnd(sw), 0)
    elif mode in ("push", "reach", "bang"):
        if back:
            # hands beyond the head: only raised elbows remain visible
            img.rect(x, sy - 1, 3, 4, col)
            img.vl(x + 2, sy - 1, 4, cold)
            img.rect(x + (0 if side else 0), sy - 4, 3, 3, sk)
        else:
            hx = 10 if side == 0 else 19
            low = 2 if (mode == "bang" and P["sw"] > 0) else 0
            img.rect(hx, sy, 3, 4, col)
            img.vl(hx + 2, sy, 4, cold)
            img.rect(hx, sy + 4 + low, 3, 3, sk)
            img.hl(hx, sy + 6 + low, 3, skd)
    elif mode == "guard":
        hx = (1 if side == 0 else -1) * 2
        limb(x, sy, 5, hx if not back else 0)
    elif mode == "carry":
        if not back:
            limb(x, sy, 4, 0)
            img.rect(11 if side == 0 else 18, sy + 4, 3, 2, sk)
        else:
            limb(x, sy, 4, 0)
    elif mode == "lap":
        limb(x, sy, 4, 0)
        if not back:
            img.rect(11 if side == 0 else 18, sy + 4, 3, 2, sk)
    elif mode == "raise" and side == 1:
        img.rect(x, sy - 6, 3, 8, col)
        img.vl(x + 2, sy - 6, 8, cold)
        img.rect(x, sy - 10, 3, 4, c.skin)
        img.vl(x + 2, sy - 10, 4, skd)
    elif mode == "phone" and side == 1:
        limb(x, sy, 4, 0)
        if not back:
            img.rect(17, sy + 1, 3, 3, sk)
            img.rect(17, sy - 2, 3, 4, rgb("#2a2636"))
            img.put(18, sy - 1, rgb("#8ff0b0"))
    elif mode == "work":
        k = rnd(P["sw"]) * (1 if side == 0 else -1)
        limb(x, sy, 4, 0)
        if not back:
            img.rect((11 if side == 0 else 18) + k, sy + 4 - k, 3, 2, sk)
    elif mode == "windup":
        img.rect(x - (1 if side == 0 else -1), sy - 3, 3, 6, col)
        img.rect(x - (1 if side == 0 else -1), sy - 6, 3, 3, sk)
    elif mode == "flail":
        img.rect(x - (2 if side == 0 else -2), sy, 4, 3, col)
        img.rect(x - (4 if side == 0 else -4) + (0 if side == 0 else 1), sy - 1, 3, 3, sk)
    elif mode == "throw0" and side == 1:
        img.rect(x, sy - 5, 3, 7, col)
        img.rect(x, sy - 8, 3, 3, c.skin)
    elif mode == "throw1" and side == 1:
        limb(x, sy, 7, -3)
    elif mode == "brace" and side == 0:
        img.rect(x - 2, sy - 1, 4, 3, col)
        img.rect(x - 4, sy - 2, 3, 3, sk)
    else:
        limb(x, sy, 7, 0)


def arm_side(img: Img, c: Char, near: bool, P: dict, sx: int, sy: int) -> None:
    mode = P["arms"]
    sw = P["sw"] * (1 if near else -1)
    col, cold = (c.sleeve, c.sleeved) if near else (c.sleeved, shade(c.sleeved, -0.18))
    sk, skd = (c.skin, c.skind) if near else (c.skind, shade(c.skind, -0.15))
    sl = c.outfit["sleeve"]

    def fwd(y, length, x0=0, th=3, up=0.0):
        """Horizontal arm reaching forward."""
        for i in range(length):
            yy = y - rnd(up * i / max(1, length - 1))
            hand = i >= length - 3
            cc = sk if hand else (col if i < sl + 1 else sk)
            cd = skd if hand or i >= sl + 1 else cold
            for k in range(th):
                img.put(sx + x0 + i, yy + k, cd if k == th - 1 else cc)

    if mode in ("swing", "pump", "work"):
        reach = 3.6 if mode == "swing" else 5.0
        dx = -sw * reach
        rows = 7 if abs(sw) < 0.6 else 6
        if mode == "pump":
            rows = 5
        x, y = vlimb(img, sx, sy, rows, dx, 3, col, cold, 0, sl, sk, skd)
        if mode == "pump":
            f = 2 if -sw > 0 else 1
            img.rect(x + f - 1, y - 2, 3, 2, sk)
        if mode == "work":
            fwd(sy + 3 + rnd(P["sw"] * (1 if near else -1)), 7)
    elif mode == "hang":
        vlimb(img, sx + 1, sy + 1, 9 if near else 8, 2 + sw * 1.5, 3, col, cold, 0, sl, sk, skd)
    elif mode == "push":
        fwd(sy + (1 if near else 0), 9, 1)
    elif mode == "reach":
        fwd(sy + (1 if near else -1) + rnd(P["sw"] * (1 if near else -1)), 10, 1, 3, 1.0)
    elif mode == "bang":
        fwd(sy - 2 + (3 if P["sw"] > 0 else 0) + (0 if near else -1), 9, 1, 3, 2.0)
    elif mode == "guard":
        fwd(sy + 2 + (0 if near else -1), 6, 0)
    elif mode in ("carry", "lap"):
        fwd(sy + 3, 7, 0)
    elif mode == "raise":
        if near:
            img.rect(sx, sy - 7, 3, 9, col)
            img.vl(sx + 2, sy - 7, 9, cold)
            img.rect(sx, sy - 11, 3, 4, sk)
        else:
            vlimb(img, sx, sy, 7, 0, 3, col, cold, 0, sl, sk, skd)
    elif mode == "phone":
        fwd(sy + (1 if near else 2), 6, 0)
        if near:
            img.rect(sx + 6, sy - 2, 2, 4, rgb("#2a2636"))
            img.put(sx + 6, sy - 1, rgb("#8ff0b0"))
    elif mode == "windup":
        vlimb(img, sx - 1, sy, 5, -4, 3, col, cold, 0, sl, sk, skd)
        img.rect(sx - 6, sy + 2, 3, 3, sk)
    elif mode == "flail":
        fwd(sy - (2 if near else 0), 7, -1, 3, 3.0)
    elif mode == "throw0":
        if near:
            vlimb(img, sx - 2, sy - 5, 6, 2, 3, col, cold)
            img.rect(sx - 4, sy - 8, 3, 3, sk)
        else:
            fwd(sy + 1, 7, 0)
    elif mode == "throw1":
        if near:
            fwd(sy, 10, 1, 3, -2.0)
        else:
            vlimb(img, sx, sy, 6, -3, 3, col, cold, 0, sl, sk, skd)
    elif mode == "brace":
        if near:
            fwd(sy + 1, 7, 0)
        else:
            vlimb(img, sx, sy, 7, 1, 3, col, cold, 0, sl, sk, skd)


def extras(img: Img, c: Char, d: str, x: int, y: int, front_layer: bool) -> None:
    """Role objects that make a silhouette readable without a face."""
    if c.extra == "coil":
        cc, cd, cl = rgb("#2b2a3c"), rgb("#1a1926"), rgb("#6e6c8c")
        if (d == "d" and front_layer) or (d == "r" and front_layer) or (d == "u" and front_layer):
            ox = {"d": x - 1, "u": x + 7, "r": x}[d]
            rows = [".OOO.", "OlllO", "O...O", "Ol..O", ".OOO.", "OlllO", "O...O", "Ol..O", ".OOo."]
            for j, r in enumerate(rows):
                for i, ch in enumerate(r):
                    if ch == "O":
                        img.put(ox + i, y + 1 + j, cc)
                    elif ch == "o":
                        img.put(ox + i, y + 1 + j, cd)
                    elif ch == "l":
                        img.put(ox + i, y + 1 + j, cl)
    elif c.extra == "medbag" and front_layer:
        r1, r2, w = rgb("#c94747"), rgb("#8f2f3c"), rgb("#f4ead6")
        strap = rgb("#6b3a3f")
        if d in "du":
            for k in range(8):
                img.put(x + (1 + k if d == "d" else 8 - k), y + k, strap)
            bx = x + 8 if d == "d" else x - 2
            img.rect(bx, y + 7, 5, 5, r1)
            img.hl(bx, y + 11, 5, r2)
            img.vl(bx + 2, y + 8, 3, w)
            img.hl(bx + 1, y + 9, 3, w)
        else:
            for k in range(7):
                img.put(x + 5 - k // 2, y + k, strap)
            img.rect(x, y + 7, 6, 5, r1)
            img.hl(x, y + 11, 6, r2)
            img.vl(x + 2, y + 8, 3, w)
            img.hl(x + 1, y + 9, 3, w)
    elif c.extra == "radio" and front_layer:
        k1, k2, g = rgb("#2d2c3e"), rgb("#4b4a63"), rgb("#8ff0b0")
        bx = {"d": x + 7, "u": x + 1, "r": x + 1}[d]
        img.rect(bx, y + 6, 2, 4, k1)
        img.put(bx, y + 5, k1)
        img.put(bx, y + 6, k2)
        img.put(bx + 1, y + 7, g)
    elif c.extra == "tickets" and front_layer and d != "u":
        a, b = rgb("#fad676"), rgb("#c98236")
        bx = x + (3 if d == "d" else 4)
        img.rect(bx, y + 6, 4, 2, a)
        img.hl(bx, y + 8, 4, b)
        img.put(bx + 1, y + 7, b)


def draw(c: Char, anim: str, d: str, i: int, n: int) -> Img:
    if anim == "down":
        base = draw(c, "hurt" if not c.sick else "stagger", "r", 0, 2)
        out = Img(FW, FH)
        rot = np.rot90(base.a, 1)  # lies on the back, head to the left
        h, w = rot.shape[:2]
        ys = min(h, FH)
        sub = rot[h - ys:, max(0, (w - FW) // 2):max(0, (w - FW) // 2) + FW]
        shift = 8 - i
        out.a[shift:shift + sub.shape[0], :sub.shape[1]] = sub[:FH - shift]
        return out
    P = pose(anim, i, n, c.sick)
    img = Img(FW, FH)
    crouch, bob, sit = P["crouch"], P["bob"], P.get("sit", False)
    drop = crouch + bob + (5 if sit else 0)
    hip_y = 30 + drop
    ty = 21 + drop
    hd_y = 8 + drop + P["hy"]
    lean = P["lean"]
    if d in "du":
        back = d == "u"
        if sit:
            if not back:
                img.rect(12, hip_y - 1, 8, 3, c.p)
                img.hl(12, hip_y + 1, 8, c.pd)
                img.vl(15, hip_y - 1, 3, c.pd)
                img.rect(12, hip_y + 2, 3, 1, c.s)
                img.rect(17, hip_y + 2, 3, 1, c.s)
        else:
            legs_front(img, c, P, hip_y, back)
        # Leaning away or toward the camera only foreshortens; the neck never opens.
        yl = ty + (max(0, lean) // 3 if not back else 0)
        dip = max(0, lean) // 2 if not back else (max(0, lean) + 1) // 3
        if back:
            arm_front(img, c, 0, P, yl + 1, True)
            arm_front(img, c, 1, P, yl + 1, True)
            draw_torso(img, c, d, 11, yl, 0)
            extras(img, c, d, 11, yl, True)
            draw_head(img, c, d, 8 + (P["hx"] if c.sick else 0), hd_y + dip, P["tilt"])
            if P["arms"] in ("raise",):
                arm_front(img, c, 1, P, yl + 1, True)
        else:
            draw_torso(img, c, d, 11, yl, 0)
            if "skirt" in c.outfit and not sit:
                img.rect(11, hip_y, 9, c.outfit["skirt"], c.okey["W"])
                img.vl(19, hip_y, c.outfit["skirt"], c.okey["w"])
                img.hl(11, hip_y + c.outfit["skirt"] - 1, 9, c.okey["w"])
            extras(img, c, d, 11, yl, True)
            early = P["arms"] in ("raise", "throw0", "windup")
            if early:
                arm_front(img, c, 0, P, yl + 1, False)
                arm_front(img, c, 1, P, yl + 1, False)
            draw_head(img, c, d, 8 + (P["hx"] if c.sick else 0), hd_y + dip, P["tilt"])
            if not early:
                arm_front(img, c, 0, P, yl + 1, False)
                arm_front(img, c, 1, P, yl + 1, False)
    else:
        sx = 14 + rnd(lean * 0.8)
        arm_side(img, c, False, P, sx + 1, ty + 2)
        if sit:
            img.rect(14, hip_y - 1, 8, 4, c.p)
            img.hl(14, hip_y + 2, 8, c.pd)
            img.rect(19, hip_y + 2, 4, 1, c.s)
        else:
            legs_side(img, c, P, hip_y)
        draw_torso(img, c, d, 12, ty, lean)
        if "skirt" in c.outfit and not sit:
            img.rect(15, hip_y, 4, c.outfit["skirt"], c.okey["W"])
            img.hl(15, hip_y + c.outfit["skirt"] - 1, 4, c.okey["w"])
        extras(img, c, d, 12 + rnd(lean * 0.5), ty, True)
        early = P["arms"] in ("raise", "throw0")
        if early:
            arm_side(img, c, True, P, sx, ty + 2)
        draw_head(img, c, d, 8 + lean + P["hx"], hd_y, P["tilt"])
        if not early:
            arm_side(img, c, True, P, sx, ty + 2)
    if c.sick:
        stain(img, c)
    img.outline()
    return img


def stain(img: Img, c: Char) -> None:
    """Rain-soaked, torn clothing. Suggestive, never gory."""
    dk = rgb("#2b2433")
    for x, y in ((13, 27), (14, 27), (13, 28), (18, 24), (18, 25), (12, 32)):
        if img.a[y, x, 3]:
            img.a[y, x, :3] = lerp_c(tuple(img.a[y, x, :3]), dk, 0.55)


def sheet(c: Char, anims: dict) -> Img:
    rows = sum(1 if a == "down" else 3 for a in anims)
    out = Img(FW * 8, FH * rows)
    r = 0
    for a, n in anims.items():
        for d in (["r"] if a == "down" else DIRS):
            for i in range(n):
                f = draw(c, a, d, i, n)
                out.a[r * FH:(r + 1) * FH, i * FW:(i + 1) * FW] = f.a
            r += 1
    return out


# --------------------------------------------------------------------------
# Cast
# --------------------------------------------------------------------------
CAST = {
    "player": Char("crew", "vest", "#4a3140", "#ece4d2", "#3d4866", "#d9503f", top2="#ef7a30",
                   accents={"A": "#2e9a93", "B": "#8ff0d0"}, extra="radio"),
    "cen": Char("cen", "denim", "#2c2b4e", "#2a2536", "#7a93b8", "#2b2433", top2="#456a98",
                skin=["#f6c9a4", "#d3906f"], accents={"A": "#d8423e", "B": "#f7a38a"}, extra="coil"),
    "you": Char("you", "scrub", "#6a452f", "#6fc0a3", "#4f9c88", "#f1ead6",
                skin=["#f0b98f", "#c98362"], accents={"B": "#3b3040", "W": "#dcefea"}, extra="medbag"),
    "man": Char("man", "apron", "#8b5334", "#c86a4c", "#5b4a63", "#8a4a3a",
                skin=["#ffd3b0", "#dd9a78"], accents={"A": "#fad676", "B": "#fbf3df", "a": "#c9bda6", "W": "#ffffff"},
                extra="tickets"),
}
CAST["man"].key["a"] = rgb("#cdbfa6")

CROWD = {
    "c0": ("crop", "tee", "#33293a", "#4f8fc0", "#3a3f55", "#e8ddc7", ["#eab38b", "#c17d5e"], None),
    "c1": ("bob", "tee", "#3d2a35", "#4f8fc0", "#8a93b4", "#c94c4c", ["#f8cfab", "#d8987a"], None),
    "c2": ("long", "track", "#2b2736", "#2f4f86", "#2b3a5e", "#e8ddc7", ["#f3c29c", "#cf8f6d"], None),
    "c3": ("cap", "hood", "#3a2b2d", "#c9574a", "#4a4353", "#e8ddc7", ["#d99a72", "#a9674e"], {"A": "#33507e", "B": "#7292b5"}),
    "c4": ("beanie", "hood", "#5b3b34", "#7d8c5c", "#3f3a4c", "#8a5a44", ["#f2bf99", "#cf8a69"], {"A": "#8a5aa0", "B": "#c9b4da"}),
    "c5": ("bob", "track", "#7a4a34", "#4c9a86", "#2f5f5a", "#f1ead6", ["#ffdcbc", "#dfa07e"], None),
}
SICK_SKIN = ["#a3b1a1", "#74857f"]


def crowd_char(spec, sick: bool) -> Char:
    h, o, hair, top, pants, shoes, skin, acc = spec
    acc = dict(acc or {})
    if sick:
        acc["eye"] = "#eaf6d8"
        hair = "#%02x%02x%02x" % lerp_c(rgb(hair), rgb("#39424c"), 0.35)
    return Char(h, o, hair, top, pants, shoes, skin=SICK_SKIN if sick else skin, accents=acc, sick=sick)


def layout(anims: dict) -> dict:
    out, r = {}, 0
    for a, n in anims.items():
        out[a] = {"row": r, "n": n, "dirs": 1 if a == "down" else 3}
        r += 1 if a == "down" else 3
    return out


def build() -> None:
    for name, c in CAST.items():
        sheet(c, HUMAN_ANIMS).save(f"char_{name}.png")
    for name, spec in CROWD.items():
        sheet(crowd_char(spec, False), CROWD_ANIMS).save(f"crowd_{name}.png")
        sheet(crowd_char(spec, True), SICK_ANIMS).save(f"sick_{name}.png")
    write_json("anims.json", {"fw": FW, "fh": FH, "base": BASE, "human": layout(HUMAN_ANIMS),
                              "crowd": layout(CROWD_ANIMS), "sick": layout(SICK_ANIMS)})


def review(out_dir: str) -> None:
    """Contact sheets at game scale multiples for human inspection."""
    picks = [("idle", 0), ("walk", 0), ("walk", 2), ("run", 1), ("sneak", 1), ("push", 1), ("shove", 2), ("raise", 1)]
    w = Img(FW * len(picks), FH * 3 * len(CAST))
    for k, c in enumerate(CAST.values()):
        for j, d in enumerate(DIRS):
            for i, (a, f) in enumerate(picks):
                w.blit(draw(c, a, d, f, HUMAN_ANIMS[a]), i * FW, (k * 3 + j) * FH)
    preview(w, os.path.join(out_dir, "cast.png"), 3)
    spicks = [("idle", 0), ("walk", 1), ("walk", 5), ("run", 1), ("alert", 1), ("windup", 2), ("lunge", 1), ("stagger", 0), ("bang", 1)]
    w = Img(FW * len(spicks), FH * 6)
    for k, spec in enumerate(CROWD.values()):
        for i, (a, f) in enumerate(spicks):
            w.blit(draw(crowd_char(spec, True), a, DIRS[k % 3], f, SICK_ANIMS[a]), i * FW, k * FH)
    preview(w, os.path.join(out_dir, "sick.png"), 4)
    w = Img(FW * 8, FH * 4)
    for k, a in enumerate(["walk", "run", "push", "limp"]):
        for i in range(8):
            w.blit(draw(CAST["player" if a != "limp" else "man"], a, "r", i, 8), i * FW, k * FH)
    preview(w, os.path.join(out_dir, "cycles.png"), 4)


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "review":
        review(sys.argv[2])
    else:
        build()
