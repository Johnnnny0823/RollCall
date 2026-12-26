"""The integer puppet of chars.py / chars_acts.py for people of any build: children, broad fathers, a mascot suit.

A `Body` carries its own proportions; the movements stay those of the old sheets. Joints of the struck
poses are written for the standard build (hip 8, torso 9 rows, arms as long as they are) and carried over
to the build at hand, so that feet stay on the ground and hands stay at the end of their arms.
Frame 32x42, feet stand on y = 38, horizontal centre between columns 15 and 16.
"""
from __future__ import annotations

import copy
import math

import numpy as np

import chars_acts as acts
from px import Img, lerp_c, rgb, shade

FW, FH, BASE = 32, 42, 38
SICK_SKIN = ("#a3b1a1", "#74857f")
ASH = rgb("#39424c")
rnd, spin, turned, lay = acts.rnd, acts.spin, acts.turned, acts.lay


def hexed(c):
    return rgb(c) if isinstance(c, str) else c


class Canvas(Img):
    """A frame with room on both sides: what would leave the cell is moved back into it at the end instead of being cut off."""
    PAD = 16

    def __init__(self):
        super().__init__(FW + 2 * self.PAD, FH)

    def put(self, x, y, c, a=255):
        super().put(x + self.PAD, y, c, a)

    def rect(self, x, y, w, h, c, a=255):
        super().rect(x + self.PAD, y, w, h, c, a)

    def settle(self, m: int = 1) -> Img:
        """m: free columns left and right; 2 leaves room for the outline and one more."""
        self.a[BASE:] = 0                                  # bags and brims lie on the ground, not in it
        used = self.a[:, :, 3].any(axis=0).nonzero()[0]
        x0, x1 = int(used[0]) - self.PAD, int(used[-1]) - self.PAD
        dx = max(m - x0, 0) if x1 + max(m - x0, 0) <= FW - 1 - m else 0
        if x1 > FW - 1 - m and x0 - (x1 - FW + 1 + m) >= m:
            dx = FW - 1 - m - x1
        elif not dx and (x0 < m or x1 > FW - 1 - m):           # wider than the cell: keep the middle
            dx = rnd((FW - 1) / 2 - (x0 + x1) / 2)
        return self.crop(self.PAD - dx, 0, FW, FH)


def trim(img: Img) -> Img:
    """New sheets: whatever still does not fit (a paw, a plume) ends where the outline can close round it inside the cell."""
    img.a[:2] = 0
    img.a[:, :2] = 0
    img.a[:, -2:] = 0
    return img


def rim(b, img: Img) -> Img:
    """A thin cold light on the upper left edge of dark cloth, for people who would be a hole in the night otherwise."""
    light = getattr(b, "rim", None)
    if light:
        dark = {tuple(c[:3]) for c in (*b.okey.values(), *(b.key[n] for n in "AaB"), b.p, b.pd, b.pl, b.sleeve, b.sleeved) if sum(c[:3]) < 300}
        solid = np.pad(img.a[:, :, 3] > 0, 1)
        left, up = ~solid[1:-1, :-2], ~solid[:-2, 1:-1]
        for y, x in zip(*np.nonzero(solid[1:-1, 1:-1] & (left | up))):
            if tuple(int(v) for v in img.a[y, x, :3]) in dark:
                img.put(int(x), int(y), light if left[y, x] or x < 18 else lerp_c(light, b.okey["T"], 0.5))
    return img


class Body:
    def __init__(self, name, head, cut, skin, hair, cols, pants, shoes, sleeve, *, accents=None, tw=10, th=9, sw=8, leg=8, aw=3, lw=4,
                 arm=1.0, hand=3, sl=3, shoe=2, shorts=0, sock=None, skirt=None, stride=1.0, hunch=0, hold=False, cane=False, over=None,
                 keep=0.5, child=False, mask=False, headw=16, spots=True, crown=None, low=(0, 0), nod=1.0, sink=(0, 0, 0), shrug=0):
        """head: {d, u, r, up}; up = rows above the usual fourteen. cut: {d, u, r, at}: clothes, `at` = (centre column, hip row).
        over: like cut, drawn above the arms (bags, a camera). shorts: rows covered, the leg below is bare.
        skirt: (colour, rows, half width at the hem). sl: rows of an upright arm that the sleeve covers.
        crown: head row that is repeated when the head bows. low: for tall hats and big heads on the ground, how far the hip
        moves towards the feet and the head towards the hip. nod: share of the usual angle when such a head hangs.
        sink: a head between the shoulders: rows down, columns aside (front view), columns forward (profile). shrug: rows by which
        the right shoulder is higher than the left one."""
        self.name, self.heads, self.up, self.cut, self.over = name, head, head.get("up", 0), cut, over or {}
        self.tw, self.th, self.sw, self.leg, self.aw, self.lw = tw, th, sw, leg, aw, lw
        self.ka, self.hand, self.sl, self.shoe, self.shorts = arm, hand, sl, shoe, shorts
        self.stride, self.hunch, self.hold, self.cane, self.child, self.mask = stride, hunch, hold, cane, child, mask
        self.keep, self.sick, self.torn, self.headw, self.spots = keep, False, False, headw, spots
        self.crown, self.low, self.nod = self.up + 4 if crown is None else crown, low, nod
        self.sink, self.shrug = sink, shrug
        self.skin, self.skind = hexed(skin[0]), hexed(skin[1])
        h = hexed(hair)
        self.key = {"H": h, "h": shade(h, -0.40), "L": shade(h, 0.30), "S": self.skin, "s": self.skind, "e": rgb("#2a1c2a"),
                    "m": rgb("#a2564c"), "b": lerp_c(self.skin, rgb("#e8756a"), 0.42), "W": rgb("#eef3ec"),
                    "T": shade(self.skin, 0.4)}
        self.key.update({k: hexed(v) for k, v in (accents or {}).items()})
        self.okey = {"S": self.skin, "s": self.skind}
        self.okey.update({k: hexed(v) for k, v in cols.items()})
        p, s, v = hexed(pants), hexed(shoes), hexed(sleeve)
        self.p, self.pd, self.pl = p, shade(p, -0.36), shade(p, 0.18)
        self.s, self.sd = s, shade(s, -0.4)
        self.sleeve, self.sleeved = v, shade(v, -0.32)
        self.sock = hexed(sock) if sock else None
        self.skirt = (hexed(skirt[0]), shade(hexed(skirt[0]), -0.34), skirt[1], skirt[2]) if skirt else None

    @property
    def top(self) -> int:
        return BASE - self.leg - self.th

    @property
    def nape(self) -> int:
        return self.top + self.sink[0]

    def infected(self, **more) -> "Body":
        """The same person in the same clothes: colour drained, skin grey, eyes that catch the light."""
        b = copy.copy(self)
        b.key, b.okey = dict(self.key), dict(self.okey)
        k = b.keep
        skins = {} if self.mask else {self.skin: rgb(SICK_SKIN[0]), self.skind: rgb(SICK_SKIN[1])}

        def wash(c):
            if c in skins:
                return skins[c]
            g = sum(c) / 3
            return lerp_c(lerp_c(c, (g, g, g), 0.42 * (1 - k)), ASH, 0.24 * (1 - k))
        b.okey = {n: wash(c) for n, c in b.okey.items()}
        if b.mask:                                         # under the suit nobody knows; the suit itself is soaked
            wet = rgb("#4a4a52")
            b.key = {n: lerp_c(c, wet, 0.26) for n, c in b.key.items()}
            b.okey = {n: lerp_c(c, wet, 0.18) for n, c in b.okey.items()}
            b.skin, b.skind = lerp_c(self.skin, wet, 0.30), lerp_c(self.skind, wet, 0.30)
        else:
            b.key = {n: c if n in "SsebmTHhL" else lerp_c(c, ASH, 0.16) for n, c in b.key.items()}
            for n in ("H", "h", "L"):
                b.key[n] = lerp_c(b.key[n], ASH, 0.30)
            b.key.update(S=rgb(SICK_SKIN[0]), s=rgb(SICK_SKIN[1]), b=rgb(SICK_SKIN[1]), T=rgb(SICK_SKIN[0]), e=rgb("#eaf6d8"), m=rgb("#5a3a42"))
            b.skin, b.skind = rgb(SICK_SKIN[0]), rgb(SICK_SKIN[1])
        for n in ("p", "pd", "pl", "s", "sd"):
            setattr(b, n, skins.get(getattr(b, n)) or lerp_c(getattr(b, n), ASH, 0.26))
        for n in ("sleeve", "sleeved"):
            c = getattr(b, n)
            setattr(b, n, skins.get(c) or lerp_c(c, ASH, 0.30 * (1 - k)))
        if b.sock:
            b.sock = lerp_c(b.sock, ASH, 0.25)
        if b.skirt:
            b.skirt = (lerp_c(b.skirt[0], ASH, 0.24), lerp_c(b.skirt[1], ASH, 0.24), b.skirt[2], b.skirt[3])
        b.sick, b.cane, b.hold = True, False, False
        for n, v in more.items():
            setattr(b, n, v)
        return b

    # what chars_acts.face_rows asks for
    @property
    def head(self):
        return self.heads


# --------------------------------------------------------------------------
# Heads and clothes as clouds of pixels around their joint
# --------------------------------------------------------------------------
def face(b, d: str, bow: int = 0, eyes: str = "", mouth: str = "") -> list[str]:
    if mouth == "open" and getattr(b, "covered", False):   # a mask over the mouth
        mouth = ""
    rows = list(b.heads[d]) if b.mask else acts.face_rows(b, d, 0, eyes, mouth)
    if bow:
        u = b.up
        k = b.crown
        rows = rows[:k + 1] + [rows[k]] * bow + rows[k + 1:12 + u - bow] + [rows[12 + u]] + rows[13 + u:]
    return rows


def head(img: Img, b, rows, x: float, y: float, deg: float = 0.0, stream: float = 0.0, tilt: int = 0) -> None:
    """Neck at (x, y)."""
    wide, piv = len(rows[0]), 13 + b.up
    key = {**b.key, "M": b.key.get("M", acts.INK_MOUTH)}
    pts, back = {}, wide // 2 - 1
    for j, r in enumerate(rows):
        k = rnd(max(0, j - b.up - 7) * abs(stream)) * (1 if stream > 0 else -1)
        off = tilt if j < 5 + b.up else 0
        for i, ch in enumerate(r):
            if key.get(ch) is not None:
                pts[(i - (k if i < back else 0) + off + 0.5 - wide / 2, j + 0.5 - piv)] = key[ch]
        for i in range(back - k, back):
            if stream and j < 12 + b.up and r[back - 1] in "Hh":
                pts.setdefault((i + 0.5 - wide / 2, j + 0.5 - piv), key["h"])
    lay(img, turned(pts, deg), x, y)


def wear(b, layer: dict, d: str, lean: float = 0.0) -> dict:
    """Pixels of a garment around the middle of the hip line, sheared forward by `lean` at the shoulders."""
    if d not in layer:
        return {}
    rows, (cx, hy) = layer[d], layer["at"][d]
    pts = {}
    for j, row in enumerate(rows):
        off = rnd(lean * max(0, hy - 1 - j) / max(1, b.th - 1))
        for i, ch in enumerate(row):
            c = b.okey.get(ch)
            if c is not None:
                pts[(i + off + 0.5 - cx, j + 0.5 - hy)] = c
    if b.sick and b.spots and layer is b.cut:
        for x, y in ((-2.5, -3.5), (-1.5, -3.5), (-2.5, -2.5), (2.5, -5.5), (2.5, -4.5), (-0.5, -1.5)):
            if (x, y) in pts:
                pts[(x, y)] = lerp_c(pts[(x, y)], rgb("#2b2433"), 0.55)
    return pts


def aside(b, d: str) -> int:
    return b.sink[1] * (1 if d == "d" else -1)


# --------------------------------------------------------------------------
# Limbs
# --------------------------------------------------------------------------
def leg_bands(b, near: bool = True, far: bool = False, scale: float = 1.0):
    """What covers the leg, from the hip downwards: [(rows, colour, shade)]."""
    p, pd = (b.p, b.pd) if near else (b.pd, shade(b.pd, -0.22))
    sk, sd = (b.skin, b.skind) if near else (b.skind, shade(b.skind, -0.2))
    if far:
        p, pd = b.pd, shade(b.pd, -0.2)
        sk, sd = b.skind, shade(b.skind, -0.2)
    if not b.shorts:
        return [(99, p, pd)]
    out = [(b.shorts * scale, p, pd)]
    if b.sock:
        so = b.sock if near and not far else shade(b.sock, -0.25)
        out.append((max(1, b.leg - b.shoe - b.shorts - 1) * scale, sk, sd))
        out.append((99, so, shade(so, -0.2)))
    else:
        out.append((99, sk, sd))
    return out


def pick(bands, s):
    run = 0.0
    for n, c, cd in bands:
        run += n
        if s < run:
            break
    return c, cd


def column(img: Img, x: int, y: int, rows: int, dx: float, w: int, bands, bend: float = 0.0) -> tuple[int, int]:
    """Limb of whole rows that step sideways."""
    ox = 0
    for j in range(rows):
        t = (j + 1) / max(1, rows)
        ox = rnd(dx * t + bend * math.sin(math.pi * t))
        c, cd = pick(bands, j)
        for i in range(w):
            img.put(x + i + ox, y + j, cd if i == w - 1 else c)
    return x + ox, y + rows


def arm_bands(b, near=True, dark=False, torn=False, total=None):
    v, vd = (b.sleeve, b.sleeved) if near and not dark else (b.sleeved, shade(b.sleeved, -0.18))
    k, kd = (b.skin, b.skind) if near and not dark else (b.skind, shade(b.skind, -0.15))
    n = 2 if torn else b.sl
    if total is not None:                                  # along a bent arm: a share of its length
        n = total if n > 5 else total * n / 7.0
    return [(n, v, vd), (99, k, kd)]


def arm(img: Img, b, pts, near: bool = True, torn: bool = False, hand: int = 0) -> None:
    """Through shoulder, elbow, hand; the hand is a block of its own."""
    total = sum(math.dist(p, q) for p, q in zip(pts, pts[1:]))
    bands = arm_bands(b, near, False, torn, total)
    pts = [(x, max(y, 1 + b.hand / 2)) for x, y in pts]    # a long arm bends before it leaves the cell
    acts.limb(img, pts, b.aw, bands)
    hand = hand or b.hand
    k, kd = bands[1][1:]
    x, y = pts[-1]
    x, y = rnd(x - hand / 2), max(1, min(rnd(y - hand / 2), BASE - hand))
    img.rect(x, y, hand, hand, k)
    img.hl(x, y + hand - 1, hand, kd)


def leg(img: Img, b, pts, foot: str, near: bool = True) -> None:
    size = sum(math.dist(p, q) for p, q in zip(pts, pts[1:]))
    bands = leg_bands(b, near, scale=size / max(1.0, b.leg - 1.0))
    if b.skirt:
        c, cd = (b.skirt[0], b.skirt[1]) if near else (b.skirt[1], shade(b.skirt[1], -0.18))
        acts.limb(img, pts, b.lw, bands)
        n = math.dist(pts[0], pts[1])
        cover = n if b.skirt[2] < b.leg - 3 else n + math.dist(pts[1], pts[-1]) * 0.7
        skirted(img, pts, b.lw + 1, cover, c, cd)
    else:
        acts.limb(img, pts, b.lw, bands)
    x, y = rnd(pts[-1][0]), rnd(pts[-1][1])
    s, sd = (b.s, b.sd) if near else (b.sd, shade(b.sd, -0.25))
    w, h, back = b.lw + 1, b.shoe, b.lw // 2
    if foot == "flat":
        img.rect(x - back, y - h, w, h, s)
        img.hl(x - back, y - 1, w, sd)
    elif foot == "toe":
        img.rect(x - back, y - 4, 2, 4, s)
        img.rect(x - back, y - 1, w - 1, 1, sd)
    elif foot == "up":
        img.rect(x - 1, y - w + 1, h, w, s)
        img.vl(x - 2 + h, y - w + 1, w, sd)


def gown(img, b, hx, hy, foot, foot2) -> None:
    """A long skirt between two feet that stand apart."""
    c, cd = b.skirt[0], b.skirt[1]
    a, z = sorted((foot[0], foot2[0]))
    top, end = math.floor(hy), BASE - 2
    for y in range(top, end):
        t = (y - top + 1) / max(1, end - top)
        x0, x1 = rnd(hx - 3 + (a - 2.5 - hx + 3) * t), rnd(hx + 3 + (z + 2.5 - hx - 3) * t)
        for x in range(x0, x1):
            img.put(x, y, cd if x >= x1 - 2 or x == x0 or y == end - 1 or (x - x0) % 5 == 3 and t > 0.3 else c)


def skirted(img, pts, w, cover, c, cd) -> None:
    """The cloth over a leg: only the first `cover` pixels of its way."""
    s0 = 0.0
    for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
        size = math.hypot(xb - xa, yb - ya)
        n = max(1, rnd(max(abs(xb - xa), abs(yb - ya))))
        steep = abs(yb - ya) >= abs(xb - xa)
        for i in range(n):
            t = (i + 0.5) / n
            if s0 + size * t > cover:
                return
            x, y = xa + (xb - xa) * t, ya + (yb - ya) * t
            for k in range(w):
                px, py = (rnd(x - w / 2) + k, math.floor(y)) if steep else (math.floor(x), rnd(y - w / 2) + k)
                if py < BASE:
                    img.put(px, py, cd if k == w - 1 else c)
        s0 += size


# --------------------------------------------------------------------------
# Struck poses in profile
# --------------------------------------------------------------------------
def side(b, hip, ta, ha, near_arm, far_arm, near_leg, far_leg, feet=("flat", "flat"), neck=(0, 0), under=False, arm_first=False,
         rows=None, stream=0.0, hand=0, lie=False, raw=False) -> Img:
    """Joints for the standard build in frame pixels, see chars_acts.side. lie: hips on the ground. raw: joints are meant for this very build."""
    img = Canvas()
    hx, hy = hip
    kl = 1.0 if raw else b.leg / 8.0
    ka = 1.0 if raw else b.ka
    if lie and hx <= 16 and b.sw > 12:
        hip = hx, hy = hx, hy - 3
    ny_ = hy if raw or lie else BASE - (BASE - hy) * kl
    big = max(0, (b.headw - 16) / 2)
    if lie and hx > 16:                                    # head to the left; what is long needs the whole cell
        ny_ -= max(0, b.sw / 2 - 5)                        # a thick body lies higher
        hx, neck = hx + b.low[0], (neck[0] + b.low[1], neck[1])

    def at(x, y, o=(hx, ny_)):
        p, q = spin(x, y, ta)
        return o[0] + p, o[1] + q

    def legs(pts):
        if raw:
            return [(hx, hy), *pts]
        if lie:
            k = (0.5 + 0.5 * kl) * (0.55 if b.low[0] else 1)
            return [(hx, ny_)] + [(hx + (x - hip[0]) * k, min(38, ny_ + (y - hy))) for x, y in pts]
        return [(hx, ny_)] + [(hx + (x - hip[0]) * (0.4 + 0.6 * kl), BASE - (BASE - y) * kl) for x, y in pts]

    def arms(pts, x0):
        new = at(x0, -b.th + 2.5)
        if raw:
            return [new, *pts]
        old = at(x0, -6.5, (hip[0], hy))
        out = [new]
        for x, y in pts:
            yy = y if y >= 35 else new[1] + (y - old[1]) * ka
            out.append((new[0] + (x - old[0]) * ka, yy))
        return out

    near, far = arms(near_arm, -0.5), arms(far_arm, 0.8)
    nx, ny = at(b.sink[2], b.sink[0] - b.th)
    nx, ny = nx + neck[0], ny + neck[1]
    if big and abs(ha) > 45 and not under:                  # a big head cannot sink into the floor
        ny = min(ny, BASE - b.headw / 2 - 0.5)
    rows = rows or face(b, "r")
    arm(img, b, far, False, hand=hand)
    leg(img, b, legs(far_leg), feet[1], False)
    leg(img, b, legs(near_leg), feet[0], True)
    if b.skirt and b.skirt[2] >= b.leg - 3 and not lie:
        gown(img, b, hx, ny_, legs(near_leg)[-1], legs(far_leg)[-1])
    if under:
        head(img, b, rows, nx, ny, ha, stream)
    lay(img, turned(wear(b, b.cut, "r"), ta), hx, ny_)
    if arm_first:
        arm(img, b, near, True, b.torn, hand)
    if not under:
        head(img, b, rows, nx, ny, ha, stream)
    if not arm_first:
        arm(img, b, near, True, b.torn, hand)
    lay(img, turned(wear(b, b.over, "r"), ta), hx, ny_)
    return img


# --------------------------------------------------------------------------
# Front and back
# --------------------------------------------------------------------------
def skirt_front(img: Img, b, hip_y: int, sway: int = 0, wide: int = 0, n: int = 0) -> None:
    c, cd, rows, half = b.skirt
    n = min(n or rows, BASE - 1 - hip_y)
    x0 = b.tw // 2
    for j in range(n):
        w = x0 + rnd((half + wide - x0) * min(1.0, (j + 1) / max(1, min(n, 4))))
        img.hl(16 - w, hip_y + j, 2 * w, c)
        img.hl(16 + w - 2, hip_y + j, 2, cd)
        if j > 1:
            img.put(14 + sway, hip_y + j, cd)
            if half > 6:
                img.put(18 + sway, hip_y + j, cd)
    w = half + wide
    img.hl(16 - w, hip_y + n - 1, 2 * w, cd)


def stand(img: Img, b, hip_y: int, up=(0.0, 0.0), wide: int = 0) -> None:
    """Two legs seen from the front or back; up: rows by which a foot is lifted."""
    for n, u in enumerate(up):
        x = 16 - b.lw - wide if n == 0 else 16 + wide
        r = max(1, BASE - b.shoe - hip_y - rnd(u))
        far = u > 0.5
        column(img, x, hip_y, r, 0, b.lw, leg_bands(b, True, far))
        s, sd = (b.sd, shade(b.sd, -0.2)) if far else (b.s, b.sd)
        img.rect(x, hip_y + r, b.lw, b.shoe, s)
        img.hl(x, hip_y + r + b.shoe - 1, b.lw, sd)
    if not wide:
        img.vl(15, hip_y + 1, max(1, BASE - b.shoe - 1 - hip_y), shade(b.pd, -0.25))
    if b.skirt:
        skirt_front(img, b, hip_y, 0, wide)


def torso(img: Img, b, d: str, hip_y: float, slant: float = 0.0, layer: str = "cut", dx: float = 0) -> None:
    for (px, py), c in wear(b, getattr(b, layer), d).items():
        img.put(math.floor(16 + dx + px) + rnd(slant * max(0.0, -py) / b.th), math.floor(hip_y + py), c)


def reach(b, pts, dy: float = 0.0):
    """Joints of a front view, shoulder first, moved to the shoulders of this build."""
    side_ = 1 if pts[0][0] > 16 else -1
    x0, y0 = pts[0]
    nx = x0 + side_ * (b.tw - 10) / 2
    ny = y0 + (b.top - 21) + dy
    return [(nx, ny)] + [(nx + (x - x0) * b.ka, ny + (y - y0) * b.ka) for x, y in pts[1:]]


def crouch(b, d: str, s: int) -> Img:
    """Small on the ground, both arms over the head."""
    big = max(0, (b.headw - 16) / 2)
    small = 9 - b.th if b.child else 0
    if d == "r":
        k = b.leg / 8
        return side(b, (12 + s * 0.6, BASE - 2.6), 38, 40, [(24.5 + s, 27 + small), (18.5 + s, 18 + s + small - big)], [(26 + s, 24 + small), (22.5 + s, 17 + small - big)],
                    [(12 + 8.5 * max(k, .8), 38 - 6.5 * max(k, .8)), (12 + 6.5 * max(k, .8), 38)], [(12 + 10 * max(k, .8), 38 - 6 * max(k, .8)), (12 + 9 * max(k, .8), 38)],
                    neck=(0.5, 1.0), rows=face(b, "r", 0, "shut"), raw=True)
    img = Canvas()
    c, cd = (b.skirt[0], b.skirt[1]) if b.skirt else (b.p, b.pd)
    w = b.tw // 2
    hip = 36 if not b.child else 37
    ny = {"d": 32, "u": 31}[d] + small
    if d == "d":
        for x in (15 - b.lw, 17):
            img.rect(x, 36, b.lw + 1, 2, b.s)
            img.hl(x, 37, b.lw + 1, b.sd)
        torso(img, b, d, hip - 1)
        kh = 5 if not b.child else 4
        for x in (16 - w - 1, 16):
            img.rect(x, 36 - kh, w + 1, kh, c)
            img.vl(x + w, 36 - kh, kh, cd)
            img.hl(x, 35, w + 1, cd)
        head(img, b, face(b, "d", 3, "shut")[:17 + b.up], 16 + s, ny)
        for x in (16 - w - 2, 16 + w - 1):
            img.rect(x, 29 + small, 3, 4 - small // 2, b.sleeve)
            img.vl(x + 2, 29 + small, 4 - small // 2, b.sleeved)
    else:
        for x in (15 - b.lw, 17):
            img.rect(x, 36, b.lw, 2, b.s)
            img.hl(x, 37, b.lw, b.sd)
        img.rect(16 - w - 1, 33, 2 * w + 2, 4, c)
        img.hl(16 - w - 1, 36, 2 * w + 2, cd)
        img.vl(16 + w, 33, 4, cd)
        torso(img, b, d, hip - 1)
        head(img, b, face(b, "u")[:18 + b.up], 16 + s, ny)
    out = (b.tw - 10) / 2
    q = s * 0.8
    el = max(6.5 - max(out, big) * 0.8, 3) if not b.child else 8
    hy = {"d": 19.5, "u": 21}[d] + small * 1.4 - big * 1.3
    left = [(9.5 - out + small * .4, 31 + small * .5), (el + q, 28.5 + small * .6), (el + 1.5 + s, 22.5 + small - big), (13.5 + s, hy + s)]
    right = [(22 + out - small * .4, 31 + small * .5), (32 - el + q, 28.5 + small * .6), (30.5 - el + s, 22.5 + small - big), (18.5 + s, hy + s)]
    for pts in (left, right):
        arm(img, b, pts, True, b.torn and (pts is left) == (d == "d"))
    return img


def peek(b, d: str, i: int) -> Img:
    if d == "r":
        if i == 0:
            return side(b, (13, 30), 16, 4, [(18.5, 27), (23.5, 23)], [(20, 25), (24.5, 20)], [(16, 34), (17, 38)], [(12, 34), (10, 38)], neck=(0.5, 0.5))
        return side(b, (14, 30.6), 32, 8, [(19.5, 28), (23.5, 24)], [(21, 26), (24.5, 21)], [(17, 34), (18, 38)], [(11, 34), (8, 38)],
                    ("flat", "toe"), neck=(2, 0.5))
    img = Canvas()
    back = d == "u"
    k, deg = ((1.5, 6), (3.6, 13))[i]
    if b.headw > 18:
        k, deg = k * 0.6, deg * 0.6
    hip = BASE - b.leg
    stand(img, b, hip, (0, i))
    grip = [(x + k, y) if n == 0 else (x, y) for n, (x, y) in enumerate(reach(b, [(20.5, 23.5), (24.5 + i, 28), (27 + i, 24.5)]))]
    rest = [(x + k * (1 - n * .35), y) for n, (x, y) in enumerate(reach(b, [(10.5, 23.5), (9.5, 27), (10.5, 30)]))]
    if back:
        arm(img, b, grip, True, b.torn)
        arm(img, b, rest)
    torso(img, b, d, hip, k)
    if back:
        torso(img, b, d, hip, k, "over")
    head(img, b, face(b, d, 0, "aside"), 16 + aside(b, d) + k - 0.4, b.nape + i, deg)
    if not back:
        arm(img, b, rest, True, b.torn)
        arm(img, b, grip)
        torso(img, b, d, hip, k, "over")
    return img


def knock(b, d: str, i: int) -> Img:
    hit = i in (1, 3)
    if d == "r":
        pts = [(19.5, 25.5), (22.5, 20.5)] if not hit else [(20.5, 24.5), (26, 20 - (i == 3))]
        return side(b, (15, 30), 7 if hit else 3, 3 if hit else 0, pts, [(16, 28), (16.5, 30)], [(16.5, 34), (17, 38)], [(14.5, 34), (13, 38)])
    img = Canvas()
    hip = BASE - b.leg
    stand(img, b, hip)
    rest = reach(b, [(10.5, 23.5), (10.0, 26), (10.5, 29)])
    if d == "u":
        pts = [(20.5, 23.5), (24.5, 21), (25, 15)] if not hit else [(20.5, 23), (25, 19), (24.5, 11.5 - (i == 3))]
        arm(img, b, reach(b, pts), True, b.torn)
        arm(img, b, rest)
        torso(img, b, d, hip)
        torso(img, b, d, hip, 0, "over")
        head(img, b, face(b, d), 16 + aside(b, d) + (0.6 if hit else 0), b.nape - hit)
    else:
        torso(img, b, d, hip)
        head(img, b, face(b, d), 16 + aside(b, d), b.nape + hit)
        arm(img, b, rest, True, b.torn)
        pts = [(21.5, 23.5), (24, 26.5), (22.5, 21.5)] if not hit else [(21.5, 24), (23.5, 28), (20, 26)]
        arm(img, b, reach(b, pts), True, False, b.hand + hit)
        torso(img, b, d, hip, 0, "over")
    return img


def flat(b, i: int) -> Img:
    return side(b, rows=face(b, "r", 0, "" if b.sick else "shut"), lie=True, **{**acts.DOWN[i], **({"feet": ("flat", "up")} if i == 0 else {})})


def fall(b, i: int) -> Img:
    if i == 3:
        return flat(b, 0)
    return side(b, rows=face(b, "r", 0, "", "open"), lie=i > 0, **acts.FALL[i])


def curled(b, i: int) -> Img:
    """A child on the ground, knees drawn up, face on the arms. Nothing worse is ever shown."""
    img = side(b, (13 - i * 0.4, 35.0), 24, 30, [(20.5, 31.5), (22.0, 34.0)], [(21.5, 31), (23, 33.5)], [(19.0, 30.5), (21.0, 38)], [(20, 31), (22.5, 38)],
               neck=(0.5, 0.8 + i * 0.6), rows=face(b, "r", 0, "shut"), raw=True)
    return img


def stumble(b, i: int) -> Img:
    """A child trips: arms out, one knee, both hands, and sits down where it is."""
    if i == 0:
        return side(b, (13, 33), 30, 14, [(20, 27.5), (23.5, 25)], [(21, 27), (25, 23)], [(17, 35), (18, 38)], [(10, 35), (7, 36.5)], ("flat", "toe"),
                    rows=face(b, "r", 0, "", "open"), raw=True)
    if i == 1:
        return side(b, (11, 34), 52, 26, [(20, 33), (23, 36)], [(21, 31), (25.5, 34)], [(15, 36), (11, 37.5)], [(10, 37), (5.5, 37)], ("toe", "toe"),
                    rows=face(b, "r", 0, "", "open"), raw=True)
    if i == 2:
        return side(b, (11.5, 34.5), 36, 28, [(19, 34), (20, 37)], [(20, 33), (22, 37)], [(16, 36), (12, 37.5)], [(11, 37), (7, 37)], ("toe", "toe"),
                    rows=face(b, "r", 0, "shut"), raw=True)
    return curled(b, 0)


# --------------------------------------------------------------------------
# Infected
# --------------------------------------------------------------------------
def rise(b, i: int) -> Img:
    P = dict(acts.RISE[i])
    P["ha"] *= 1 - (1 - b.nod) * 0.5
    return side(b, rows=face(b, "r"), lie=i < 2, **P)


def feed(b, i: int) -> Img:
    tug = (0, -2, 0.5, -1)[i]
    P = dict(acts.FEED[i])
    if b.nod < 1:
        P["ha"], P["neck"], P["hip"] = P["ha"] * b.nod, (P["neck"][0] - 1, P["neck"][1] - 1), (P["hip"][0] - 1.5, P["hip"][1])
    return side(b, near_arm=[(17 + tug * 0.5, 34), (22 + tug, 37)], far_arm=[(20, 33), (26 + tug, 36)], lie=True,
                near_leg=[(14, 36), (6, 36.5)], far_leg=[(16, 36), (8, 36.5)], feet=("toe", "toe"), rows=face(b, "r"), **P)


def beat(b, d: str, i: int) -> Img:
    if d == "r":
        pts = ([(20.5, 21), (19.5, 11.5)], [(25, 21.5), (27.5, 13.5)], [(25, 24), (27.5, 17)], [(22, 26), (24.5, 20)])[i]
        ha = (40, 52, 56, 48)[i] * b.nod
        return side(b, (14.5, 30), (10, 18, 18, 14)[i], ha, pts, [(18, 28), (19, 33)], [(17, 34), (17, 38)], [(13.5, 34), (11.5, 38)],
                    neck=(0, (1, 1.5, 2, 1.5)[i]))
    img = Canvas()
    hip, dip = BASE - b.leg, (0, 1, 1, 1)[i]
    stand(img, b, hip)
    low = min(5, b.th - 4) if b.headw <= 18 else 2
    if d == "u":
        head(img, b, face(b, "u"), 16 + aside(b, d) + (0, 1, 1, 0)[i], b.nape + low + dip)
        pts = ([(20.5, 23.5), (25, 20.5), (25.5, 10.5)], [(20.5, 23.5), (25, 18), (20.5, 9)], [(20.5, 23.5), (25.5, 20), (21.5, 12)],
               [(20.5, 24), (26, 22), (26, 15.5)])[i]
        arm(img, b, reach(b, pts), True, b.torn)
        torso(img, b, d, hip)
        torso(img, b, d, hip, 0, "over")
        if len(b.heads["u"]) > 17 + b.up or b.sink[0]:
            head(img, b, face(b, "u"), 16 + aside(b, d) + (0, 1, 1, 0)[i], b.nape + 2 + dip)
        arm(img, b, reach(b, [(10.5, 23.5), (9.5, 28), (10, 33)]))
        return img
    torso(img, b, d, hip + dip)
    head(img, b, face(b, "d", 3 if not b.mask else 0), 16 + aside(b, d) + (0, -1, -1, 0)[i], b.nape + 3 + dip)
    arm(img, b, reach(b, [(10.5, 24), (9.5, 28), (10, 33)]), True, b.torn)
    pts = ([(22, 24), (25.5, 24), (25.5, 14)], [(22, 25), (24.5, 27), (18.5, 27)], [(22, 25), (24.5, 29), (18.5, 30)], [(22, 25), (25.5, 27), (24, 22)])[i]
    arm(img, b, reach(b, pts), True, False, b.hand + (i in (1, 2)))
    torso(img, b, d, hip, 0, "over")
    return img


def windup(b, d: str, i: int) -> Img:
    n = b.hand + (i == 2)
    if d == "r":
        return side(b, rows=face(b, "r", 0, "", "open" if i else ""), hand=n, **acts.WINDUP[i])
    img = Canvas()
    low = rnd((0, 1, 3)[i] * min(1, b.leg / 8))
    hip = BASE - b.leg + low
    stand(img, b, hip, (0, 0), (0, 1, 2)[i])
    pts = ([(21.5, 24), (25, 27), (26.5, 22)], [(21.5, 24), (26.5, 24), (27.5, 17)], [(21.5, 25), (27, 23), (28, 13.5)])[i]
    pts = [(min(x, 29), y) for x, y in reach(b, pts, low)]
    if d == "u":
        arm(img, b, pts, True, b.torn, n)
        arm(img, b, acts.other(pts), True, False, n)
        torso(img, b, d, hip)
        torso(img, b, d, hip, 0, "over")
        head(img, b, face(b, d), 16 + aside(b, d), b.nape + 1 + low)
        return img
    torso(img, b, d, hip)
    torso(img, b, d, hip, 0, "over")
    head(img, b, face(b, d, 0, "", "open" if i else ""), 16 + aside(b, d) + (i == 1), b.nape - 1 + low, (0, 5, -7)[i])
    arm(img, b, pts, True, False, n)
    arm(img, b, acts.other(pts), True, b.torn, n)
    return img


def lunge(b, d: str, i: int) -> Img:
    if d == "r":
        return side(b, rows=face(b, "r", 0, "", "open"), hand=b.hand + (i == 1), **acts.LUNGE[i])
    img = Canvas()
    if d == "u":
        hip = BASE - b.leg + 1 - (i == 0)
        stand(img, b, hip, (0, 2 if i < 2 else 0), i == 2)
        pts = ([(21.5, 23), (26, 18), (25.5, 10)], [(21.5, 22), (25.5, 13), (22, 6.5)], [(21.5, 24), (26, 17), (21.5, 9.5)])[i]
        pts = [(min(x, 29), y) for x, y in reach(b, pts)]
        arm(img, b, pts, True, b.torn)
        arm(img, b, acts.other(pts))
        torso(img, b, d, hip)
        torso(img, b, d, hip, 0, "over")
        head(img, b, face(b, d), 16 + aside(b, d), b.nape + 1 + (0, 0, 2)[i])
        return img
    low = (1, 3, 4)[i]
    hip = BASE - b.leg + rnd(min(low, 3) * min(1, b.leg / 8))
    stand(img, b, hip, (0 if i == 2 else 2, 0), 1)
    torso(img, b, d, hip + (i == 2))
    torso(img, b, d, hip + (i == 2), 0, "over")
    pts = ([(22, 24), (26.5, 23), (28, 17.5)], [(22, 27), (25.5, 28.5), (23.5, 35)], [(22, 28), (24.5, 31), (18.5, 34)])[i]
    pts = [(min(x, 29), y) for x, y in reach(b, pts)]
    head(img, b, face(b, d, 0, "", "open"), 16 + aside(b, d), b.nape + 1 + low + (0, 1, 2)[i], (4, 0, 0)[i])
    n = b.hand + (1, 2, 2)[i]
    arm(img, b, pts, True, False, n)
    arm(img, b, acts.other(pts), True, b.torn, n)
    return img


# --------------------------------------------------------------------------
# The walking puppet
# --------------------------------------------------------------------------
def legs_front(img: Img, b, P: dict, hip_y: int, back: bool) -> None:
    rows = BASE - b.shoe - hip_y
    for n, (fx, up_) in ((0, P["a"]), (1, P["b"])):
        x = 16 - b.lw if n == 0 else 16
        fwd = fx / 6.0 * (-1 if back else 1)
        up = rnd((up_ * 0.9 + max(0.0, -fwd) * 1.4) * min(1.0, b.leg / 8 + 0.1))
        far = fwd < -0.25
        r = max(1, rows - up)
        column(img, x, hip_y, r, 0, b.lw, leg_bands(b, True, far))
        if n == 0 and not far and not b.shorts:
            img.vl(x, hip_y, r, b.pl)
        s, sd = (b.sd, shade(b.sd, -0.2)) if far else (b.s, b.sd)
        img.rect(x, hip_y + r, b.lw, b.shoe, s)
        img.hl(x, hip_y + r + b.shoe - 1, b.lw, sd)
    img.vl(15, hip_y + 1, max(1, rows - 2), shade(b.pd, -0.25))


def legs_side(img: Img, b, P: dict, hip_y: int) -> None:
    rows = BASE - b.shoe - hip_y
    k = b.leg / 8 * b.stride
    for n, near in (("b", False), ("a", True)):
        fx, up = P[n]
        r = max(1, rows - rnd(up * min(1.0, b.leg / 8)))
        x, y = column(img, 16 - b.lw // 2 - b.lw % 2, hip_y, r, fx * 0.85 * k, b.lw, leg_bands(b, near), 1.2 * up / 3 + P["crouch"] * 0.55)
        s, sd = (b.s, b.sd) if near else (b.sd, shade(b.sd, -0.25))
        w = b.lw + (1 if up < 1.2 else 0)
        img.rect(x, y, w, b.shoe, s)
        img.hl(x, y + b.shoe - 1, w, sd)


def skirt_side(img: Img, b, P: dict, hip_y: int) -> None:
    c, cd, rows, half = b.skirt
    n = min(rows, BASE - 1 - hip_y)
    k = b.leg / 8 * b.stride
    lo, hi = min(P["a"][0], P["b"][0], 0.0) * k, max(P["a"][0], P["b"][0], 0.0) * k
    w = b.sw / 2 - 0.5
    grow = max(0, half - b.tw / 2)
    for j in range(n):
        t = (j + 1) / n
        a, z = rnd(16 - w - grow * t * 0.8 + lo * 0.5 * t), rnd(16 + w + grow * t * 0.6 + hi * 0.5 * t)
        img.hl(a, hip_y + j, z - a, cd if j == n - 1 else c)
        img.hl(a, hip_y + j, 2, cd)


def arm_front(img: Img, b, n: int, P: dict, sy: int, back: bool) -> None:
    mode, sw = P["arms"], P["sw"] * (1 if n == 0 else -1)
    x = 16 - b.tw // 2 - b.aw + 1 if n == 0 else 16 + b.tw // 2 - 1
    torn = b.torn and (n == 0) != back
    if (n == 0) != back:
        sy -= b.shrug
    bands = arm_bands(b, True, False, torn)
    if n == 1:
        bands = [(r, lerp_c(c, cd, 0.4), cd) for r, c, cd in bands]
    dark = arm_bands(b, True, True, torn)
    k, kd = bands[1][1:]
    c, cd = bands[0][1:]
    long = lambda r: max(3, rnd(r * b.ka))
    inner = 16 - b.tw // 2 if n == 0 else 16 + b.tw // 2 - 3       # hands before the body
    if b.tw > 10:
        inner = 11 if n == 0 else 18
    w = b.aw
    if mode in ("swing", "pump"):
        sw = -sw if back else sw
        inward = (1 if n == 0 else -1) * (1 if sw > 0.6 else 0)
        column(img, x, sy, max(3, long(7) + rnd(sw * (1.2 if mode == "swing" else 1.6))), inward, w, dark if sw < -0.5 else bands)
    elif mode == "hang":
        column(img, x, sy + 1, long(8) + (2 if n == 0 else 0) + rnd(sw), 0, w, bands)
    elif mode in ("reach", "bang", "push"):
        if back:
            img.rect(x, sy - 1, w, 4, c)
            img.vl(x + w - 1, sy - 1, 4, cd)
            img.rect(x, sy - 4, w, 3, k)
        else:
            low = 2 if mode == "bang" and P["sw"] > 0 else 0
            hx = x + (1 if n == 0 else -1)
            img.rect(hx, sy, w, 4, c)
            img.vl(hx + w - 1, sy, 4, cd)
            img.rect(hx, sy + 4 + low, w, b.hand, k)
            img.hl(hx, sy + 3 + low + b.hand, w, kd)
    elif mode == "guard":
        column(img, x, sy, long(5), 0 if back else (2 if n == 0 else -2), w, bands)
    elif mode in ("lap", "carry", "work", "hold"):
        j = rnd(P["sw"]) * (1 if n == 0 else -1) if mode == "work" else 0
        r = long(4)
        column(img, x, sy, r, 0, w, bands)
        if not back:
            a, z = (x + 1, inner + 3) if n == 0 else (inner, x + w - 1)
            fc, fd = (c, cd) if b.sl > 5 else (k, kd)
            img.rect(a, sy + r - j, z - a, 2, fc)
            img.hl(a, sy + r + 1 - j, z - a, fd)
            img.rect(inner + j, sy + r - j, 3, 2, k)
    elif mode == "windup":
        o = -1 if n == 0 else 1
        img.rect(x + o, sy - 3, w, 6, c)
        img.vl(x + o + w - 1, sy - 3, 6, cd)
        img.rect(x + o, sy - 6, w, b.hand, k)
    elif mode == "flail":
        o = -1 if n == 0 else 1
        img.rect(x + 2 * o, sy, w + 1, 3 + w // 5, c)
        img.hl(x + 2 * o, sy + 2 + w // 5, w + 1, cd)
        img.rect(min(31 - b.hand, max(1, x + 4 * o + (1 if n else 0))), sy - 1, b.hand, b.hand, k)
    elif mode == "cane" and n == 0:                         # leans on it, a little in front of the foot
        column(img, x - 1, sy, long(6), 0, w, bands)
    else:
        column(img, x, sy, long(7), 0, w, bands)


def arm_side(img: Img, b, near: bool, P: dict, sx: int, sy: int) -> None:
    mode, sw = P["arms"], P["sw"] * (1 if near else -1)
    bands = arm_bands(b, near, False, b.torn and near)
    (sl, c, cd), (_, k, kd) = bands
    w = b.aw
    long = lambda r: max(3, rnd(r * b.ka))

    def fwd(y, length, x0=0, up=0.0):
        length = max(4, rnd(length * b.ka) + max(0, b.sw // 2 - 4))
        for i in range(length):
            yy = y - rnd(up * i / max(1, length - 1))
            bare = i >= length - 3 or (i >= sl + 1 and b.sl < 6) or (b.torn and near and i > 2)
            for j in range(w):
                img.put(sx + x0 + i, yy + j, (kd if bare else cd) if j == w - 1 else (k if bare else c))

    if mode in ("swing", "pump", "cane"):
        dx = -sw * (3.6 if mode != "pump" else 5.0) * b.ka
        rows = long(5 if mode == "pump" else (7 if abs(sw) < 0.6 else 6))
        x, y = column(img, sx, sy, rows, dx, w, bands)
        if mode == "pump":
            img.rect(x + (1 if -sw > 0 else 0), y - 2, w, 2, k)
    elif mode == "work":
        fwd(sy + 3 + rnd(P["sw"] * (1 if near else -1)), 7)
    elif mode == "hang":
        column(img, sx + 1, sy + 1, long(9 if near else 8), 2 + sw * 1.5, w, bands)
    elif mode == "reach":
        fwd(sy + (1 if near else -1) + rnd(P["sw"] * (1 if near else -1)), 10, 1, 1.0)
    elif mode == "bang":
        fwd(sy - 2 + (3 if P["sw"] > 0 else 0) + (0 if near else -1), 9, 1, 2.0)
    elif mode == "guard":
        fwd(sy + 2 + (0 if near else -1), 6)
    elif mode in ("carry", "lap", "hold"):
        fwd(sy + 3, 7)
    elif mode == "windup":
        column(img, sx - 1, sy, long(5), -4, w, bands)
        img.rect(sx - 6, sy + 2, 3, 3, k)
    elif mode == "flail":
        fwd(sy - (2 if near else 0), 7, -1, 3.0)
    else:
        column(img, sx, sy, long(7), 0, w, bands)


def cane(img: Img, x: int, y: int, x1: int) -> None:
    """A walking stick from the hand to the ground."""
    c, cd = rgb("#8a4f3a"), rgb("#4b2b33")
    img.line(x, y, x1, BASE - 1, c)
    img.rect(x - 1, y - 1, 3, 1, cd)
    img.put(x1, BASE - 1, cd)


def puppet(b, P: dict, d: str) -> Img:
    img = Canvas()
    sit = P.get("sit", False)
    hip_y = 35 + P["bob"] if sit else BASE - b.leg + rnd(P["crouch"] * min(1.0, b.leg / 8)) + P["bob"]
    ty, lean = hip_y - b.th, P["lean"] + (b.hunch if not sit else 0)
    if d == "r":
        hx = P["hx"] + (1 if b.hunch > 1 else 0)
        sx, sy = 16 - b.aw // 2 - 1 + rnd(lean * 0.8), ty + 2
        arm_side(img, b, False, P, sx + 1, sy)
        if sit:
            c, cd = (b.skirt[0], b.skirt[1]) if b.skirt else (b.p, b.pd)
            n = rnd(8 * (0.5 + 0.5 * b.leg / 8))
            img.rect(14, hip_y - 1, n, 4, c)
            img.hl(14, hip_y + 2, n, cd)
            img.rect(14 + n - 3, hip_y + 2, 4, 1, b.s)
        else:
            legs_side(img, b, P, hip_y)
            if b.skirt:
                skirt_side(img, b, P, hip_y)
        for (x, y), c in wear(b, b.cut, "r", lean).items():
            if not sit or y < 1:
                img.put(math.floor(16 + x), math.floor(hip_y + y), c)
        head(img, b, face(b, "r"), 16 + b.sink[2] + lean + hx, ty + b.sink[0] + P["hy"], 0, 0, P["tilt"])
        arm_side(img, b, True, P, sx, sy)
        if P["arms"] == "cane":
            dx = rnd(-P["sw"] * 3.0)
            cane(img, sx + 2 + dx, sy + rnd(6 * b.ka), sx + 5 + dx)
        for (x, y), c in wear(b, b.over, "r", lean).items():
            if hip_y + y < BASE - 1:
                img.put(math.floor(16 + x), math.floor(hip_y + y), c)
        return img
    back = d == "u"
    if sit and not back:
        c, cd = (b.skirt[0], b.skirt[1]) if b.skirt else (b.p, b.pd)
        w = b.lw
        img.rect(16 - w, hip_y - 1, 2 * w, 3, c)
        img.hl(16 - w, hip_y + 1, 2 * w, cd)
        img.vl(15, hip_y - 1, 3, cd)
        img.rect(16 - w, hip_y + 2, w - 1, 1, b.s)
        img.rect(17, hip_y + 2, w - 1, 1, b.s)
    elif not sit:
        legs_front(img, b, P, hip_y, back)
    yl = ty + (max(0, lean) // 3 if not back else 0)
    dip = max(0, lean) // 2 if not back else (max(0, lean) + 1) // 3
    hd = 16 + aside(b, d) + (P["hx"] if b.sick else 0), ty + b.sink[0] + P["hy"] + dip
    sway = rnd((P["b"][0] - P["a"][0]) / 9.0)

    def arms():
        arm_front(img, b, 0, P, yl + 1, back)
        arm_front(img, b, 1, P, yl + 1, back)
        if P["arms"] == "cane":
            x = 16 - b.tw // 2 - b.aw + 1 if not back else 16 + b.tw // 2 + 1
            cane(img, x, yl + 1 + rnd(5 * b.ka), x - 1 if not back else x + 1)

    def cloth(layer):
        for (x, y), c in wear(b, layer, d).items():
            if (not sit or y < 1 or layer is b.over) and yl + b.th + y < BASE:
                img.put(math.floor(16 + x), math.floor(yl + b.th + y), c)

    if back:
        arms()
        if b.skirt and not sit:
            skirt_front(img, b, hip_y, sway)
        cloth(b.cut)
        cloth(b.over)
        head(img, b, face(b, d), *hd, 0, 0, P["tilt"])
    else:
        if b.skirt and not sit:
            skirt_front(img, b, hip_y, sway)
        cloth(b.cut)
        early = P["arms"] == "windup"
        if early:
            arms()
        head(img, b, face(b, d), *hd, 0, 0, P["tilt"])
        if not early:
            arms()
        cloth(b.over)
    return img


STRUCK = {"knock", "cower", "peek", "fall", "down", "rise", "feed", "windup", "lunge"}


def frame(b, anim: str, d: str, i: int, n: int) -> Img:
    """One frame without its outline."""
    from chars import pose
    if b.sick and anim in ("wail", "pant"):                # only the mutants have these; the others hold still
        anim, n = "idle", 6
    if anim == "rise" and i == n - 1:
        anim, d, i, n = "idle", "r", 0, 6
    if anim in STRUCK:
        if anim == "down":
            return curled(b, i) if b.child else flat(b, i)
        if anim == "fall":
            return stumble(b, i) if b.child else fall(b, i)
        if anim == "rise":
            return rise(b, i)
        if anim == "feed":
            return feed(b, i)
        if anim == "cower":
            return crouch(b, d, i)
        if anim == "knock":
            return beat(b, d, i) if b.sick else knock(b, d, i)
        return {"peek": peek, "windup": windup, "lunge": lunge}[anim](b, d, i)
    P = pose(anim, i, n, b.sick)
    if not b.sick:
        if b.hold and anim in ("idle", "walk"):
            P["arms"] = "hold"
        if b.cane and anim in ("idle", "walk"):
            P["arms"] = "cane"
            P["sw"] *= 0.5
    if b.headw > 18:
        P["tilt"] = 0
    return puppet(b, P, d)


def draw(b, anim: str, d: str, i: int, n: int) -> Img:
    import people_life
    if anim in people_life.LIFE and not b.sick:
        return people_life.draw(b, anim, d, i, n)
    img = frame(b, anim, d, i, n).settle(getattr(b, "margin", 1))
    if getattr(b, "margin", 1) > 1:
        trim(img)
    rim(b, img)
    img.outline()
    return img
