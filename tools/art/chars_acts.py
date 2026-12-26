"""Acting for the scenes of 0.3: poses the integer puppet of chars.py cannot strike.

Side views hang on a small skeleton: torso and head are the same hand-placed pixels, turned by three
shears (every pixel survives, nothing is blended), limbs run through joints given in frame pixels.
Front and back views are composed from the same heads, outfits and limbs.
Frame 32x42, feet stand on y = 38. Lying figures keep the head to the left, like `down` always did.
"""
from __future__ import annotations

import math

from heads import bowed
from px import Img, lerp_c, rgb, shade

FW, FH, BASE = 32, 42, 38
INK_MOUTH = rgb("#3a2030")
# animations drawn here, and how many frames they have
CROWD_ACTS = {"knock": 4, "cower": 2, "peek": 2, "fall": 4, "down": 2}
SICK_ACTS = {"rise": 5, "feed": 4, "knock": 4}
ONE_WAY = ("down", "fall", "rise", "feed", "lie")


def rnd(v: float) -> int:
    return int(math.floor(v + 0.5))


def spin(x: float, y: float, deg: float) -> tuple[float, float]:
    """Clockwise on the screen."""
    a = math.radians(deg)
    return x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)


def turned(src: dict, deg: float) -> dict:
    """{(x, y) from the pivot, pixel centres: colour} turned by quarter turns and three shears."""
    quarter = rnd(deg / 90.0)
    rest = math.radians(deg - 90 * quarter)
    pts = dict(src)
    for _ in range(quarter % 4):
        pts = {(-y, x): c for (x, y), c in pts.items()}
    k, s = -math.tan(rest / 2), math.sin(rest)
    pts = {(x + rnd(k * y), y): c for (x, y), c in pts.items()}
    pts = {(x, y + rnd(s * x)): c for (x, y), c in pts.items()}
    return {(x + rnd(k * y), y): c for (x, y), c in pts.items()}


def lay(img: Img, pts: dict, x: float, y: float) -> None:
    for (dx, dy), c in pts.items():
        img.put(math.floor(x + dx), math.floor(y + dy), c)


def pixels(rows, key: dict, px: float, py: float) -> dict:
    return {(i + 0.5 - px, j + 0.5 - py): key[ch] for j, row in enumerate(rows) for i, ch in enumerate(row) if key.get(ch) is not None}


# --------------------------------------------------------------------------
# Parts
# --------------------------------------------------------------------------
def limb(img: Img, pts, w: int, bands, floor: int = BASE) -> None:
    """Runs through the joints `pts`, never below `floor`. bands: [(length, colour, shade)], the last one goes on to the end."""
    s0 = 0.0
    for n, ((xa, ya), (xb, yb)) in enumerate(zip(pts, pts[1:])):
        dx, dy = xb - xa, yb - ya
        long = max(abs(dx), abs(dy), 0.01)
        size = math.hypot(dx, dy)
        steep = abs(dy) >= abs(dx)
        for i in range(max(1, rnd(long))):
            t = (i + 0.5) / max(1, rnd(long))
            x, y, s = xa + dx * t, ya + dy * t, s0 + size * t
            run = 0.0
            for length, col, cold in bands:
                run += length
                if s < run:
                    break
            for k in range(w):
                c = cold if k == w - 1 else col
                px, py = (rnd(x - w / 2) + k, math.floor(y)) if steep else (math.floor(x), rnd(y - w / 2) + k)
                if py < floor:
                    img.put(px, py, c)
        s0 += size


def arm(img: Img, c, pts, near: bool = True, torn: bool = False, hand: int = 3) -> None:
    """Shoulder, elbow, hand. The sleeve ends where the outfit says; the hand is a block of its own."""
    col, cold = (c.sleeve, c.sleeved) if near else (c.sleeved, shade(c.sleeved, -0.18))
    sk, skd = (c.skin, c.skind) if near else (c.skind, shade(c.skind, -0.15))
    total = sum(math.dist(a, b) for a, b in zip(pts, pts[1:]))
    cover = total if c.outfit["sleeve"] > 4 else total * 0.42
    if torn:
        cover = total * 0.30
    limb(img, pts, 3, [(cover, col, cold), (99, sk, skd)])
    x, y = pts[-1]
    x, y = rnd(x - hand / 2), min(rnd(y - hand / 2), BASE - hand)
    img.rect(x, y, hand, hand, sk)
    img.hl(x, y + hand - 1, hand, skd)


def cloth(c, near: bool = True):
    """Colours of thigh and shin: a skirt covers the first and leaves the second."""
    p, pd = (c.p, c.pd) if near else (c.pd, shade(c.pd, -0.22))
    if c.skirt:
        s, sd = c.skirt
        return ((s, sd) if near else (sd, shade(sd, -0.18))), (p, pd)
    return (p, pd), (p, pd)


def leg(img: Img, c, pts, foot: str, near: bool = True) -> None:
    (t, td), (p, pd) = cloth(c, near)
    limb(img, pts[:2], 5 if c.skirt else 4, [(99, t, td)])
    limb(img, pts[1:], 3 if c.skirt else 4, [(99, p, pd)])
    x, y = rnd(pts[-1][0]), rnd(pts[-1][1])
    s, sd = (c.s, c.sd) if near else (c.sd, shade(c.sd, -0.25))
    if foot == "flat":
        img.rect(x - 2, y - 2, 5, 2, s)
        img.hl(x - 2, y - 1, 5, sd)
    elif foot == "toe":                  # kneeling or pushing off: heel in the air
        img.rect(x - 2, y - 4, 2, 4, s)
        img.rect(x - 2, y - 1, 4, 1, sd)
    elif foot == "up":                   # lying or falling: sole to the right
        img.rect(x - 1, y - 4, 2, 5, s)
        img.vl(x, y - 4, 5, sd)


def soil(c, pts: dict) -> dict:
    """Rain and dirt on the clothes of the infected, turned with the cloth."""
    if c.sick:
        dk = rgb("#2b2433")
        for x, y in ((-2.5, -3.5), (-1.5, -3.5), (-2.5, -2.5), (2.5, -5.5), (2.5, -4.5)):
            if (x, y) in pts:
                pts[(x, y)] = lerp_c(pts[(x, y)], dk, 0.55)
    return pts


def face_rows(c, d: str, bow: int = 0, eyes: str = "", mouth: str = "") -> list[str]:
    """eyes: shut or aside. mouth: open."""
    rows = list(c.head[d])
    if mouth == "open" and d != "u":
        i = next((j for j, r in enumerate(rows) if "m" in r or "M" in r), 11)
        for j, a, b in ((i - 1, 6, 10), (i, 6, 10)) if d == "d" else ((i, 11, 14), (i + 1, 10, 12)):
            r = rows[j]
            a, b = a + (len(r) - 16) // 2, b + (len(r) - 16) // 2
            rows[j] = r[:a] + "".join("M" if q != "." else q for q in r[a:b]) + r[b:]
    if eyes == "aside" and d == "d":
        rows = [r.replace("eW", "We").replace("eS", "Se") for r in rows]
    if eyes == "shut":
        rows = [r.replace("e", "s") if "e" in rows[min(j + 1, len(rows) - 1)] else r for j, r in enumerate(rows)]
    return bowed(rows, bow) if bow else rows


def head(img: Img, c, rows, x: float, y: float, deg: float = 0.0, stream: float = 0.0) -> None:
    """Neck at (x, y). stream: hair behind the neck lags to the left by this much per row."""
    wide = len(rows[0])
    key = {**c.key, "M": c.key.get("M", INK_MOUTH)}
    if stream:
        back, pts = wide // 2 - 1, {}
        for j, r in enumerate(rows):
            k = rnd(max(0, j - 7) * abs(stream)) * (1 if stream > 0 else -1)
            for i, ch in enumerate(r):
                if key.get(ch) is not None:
                    pts[(i - (k if i < back else 0) + 0.5 - wide / 2, j + 0.5 - 13)] = key[ch]
            for i in range(back - k, back):               # what the lagging hair uncovers is more hair
                if j < 12 and r[back - 1] in "Hh":
                    pts.setdefault((i + 0.5 - wide / 2, j + 0.5 - 13), key["h"])
    else:
        pts = pixels(rows, key, wide / 2, 13)
    lay(img, turned(pts, deg), x, y)


def side(c, hip, ta, ha, near_arm, far_arm, near_leg, far_leg, feet=("flat", "flat"), neck=(0, 0), under=False,
         arm_first=False, rows=None, stream=0.0, hand=3) -> Img:
    """One figure in profile. Joints in frame pixels; the shoulder follows from hip and torso angle.
    under: the head hangs behind the shoulders. arm_first: the near arm passes behind the head."""
    img = Img(FW, FH)
    hx, hy = hip

    def at(x, y):
        a, b = spin(x, y, ta)
        return hx + a, hy + b

    sn, sf = at(-0.5, -6.5), at(0.8, -6.5)
    nx, ny = at(0, -9)
    nx, ny = nx + neck[0], ny + neck[1]
    rows = rows or face_rows(c, "r")
    arm(img, c, [sf, *far_arm], False, hand=hand)
    leg(img, c, [(hx, hy), *far_leg], feet[1], False)
    leg(img, c, [(hx, hy), *near_leg], feet[0], True)
    if under:
        head(img, c, rows, nx, ny, ha, stream)
    lay(img, turned(soil(c, pixels(c.outfit["r"], c.okey, 4, 9)), ta), hx, hy)
    if arm_first:
        arm(img, c, [sn, *near_arm], True, c.torn, hand)
    if not under:
        head(img, c, rows, nx, ny, ha, stream)
    if not arm_first:
        arm(img, c, [sn, *near_arm], True, c.torn, hand)
    return img


# --------------------------------------------------------------------------
# Front and back
# --------------------------------------------------------------------------
def stand(img: Img, c, hip_y: int, a: float = 0, b: float = 0, back: bool = False, wide: int = 0) -> None:
    """Two legs seen from the front or back. a, b: rows by which a foot is lifted; negative = nearer, longer."""
    (t, td), (p, pd) = cloth(c)
    for n, up in ((0, a), (1, b)):
        x = 12 - wide if n == 0 else 16 + wide
        r = max(1, BASE - 2 - hip_y - rnd(up))
        far = up > 0.5
        col, cold = (pd, shade(pd, -0.2)) if far else (p, pd)
        img.rect(x, hip_y, 4, r, col)
        img.vl(x + 3, hip_y, r, cold)
        s, sd = (c.sd, shade(c.sd, -0.2)) if far else (c.s, c.sd)
        img.rect(x, hip_y + r, 4, 2, s)
        img.hl(x, hip_y + r + 1, 4, sd)
    if not wide:
        img.vl(15, hip_y + 1, max(1, BASE - 4 - hip_y), shade(pd, -0.25))
    if c.skirt:
        n = min(4, BASE - 3 - hip_y)
        img.rect(11, hip_y, 10, 1, t)
        img.rect(10 - wide, hip_y + 1, 12 + 2 * wide, n - 1, t)
        img.vl(20 + wide, hip_y + 1, n - 1, td)
        img.vl(14, hip_y + 2, n - 2, td)
        img.hl(10 - wide, hip_y + n - 1, 12 + 2 * wide, td)


def torso(img: Img, c, d: str, x: int, y: int, slant: float = 0.0, rows: int = 9) -> None:
    pts = soil(c, pixels(c.outfit[d], c.okey, 4 if d == "r" else 5, 9))
    for (px, py), col in pts.items():
        if py < rows - 9:
            img.put(math.floor(x + 5 + px) + rnd(slant * -py / 9), math.floor(y + 9 + py), col)


def other(pts):
    """The same joints on the other side of the body."""
    return [(32 - x, y) for x, y in pts]


def crouch(c, d: str, shake: int) -> Img:
    """Small on the ground, both arms over the head."""
    img = Img(FW, FH)
    (t, td), _ = cloth(c)
    s = shake
    if d == "r":
        rows = face_rows(c, "r", 0, "shut")
        return side(c, (12 + s * 0.6, 35.4), 38, 40, [(24.5 + s, 27), (18.5 + s, 18 + s)], [(26 + s, 24), (22.5 + s, 17)],
                    [(20.5, 31.5), (18.5, 38)], [(22, 32), (21, 38)], neck=(0.5, 1.0), rows=rows)
    if d == "d":
        for x in (10, 17):
            img.rect(x, 36, 5, 2, c.s)
            img.hl(x, 37, 5, c.sd)
        torso(img, c, d, 11, 26, 0, 9)
        for x in (10, 16):                    # knees drawn up in front of the chest
            img.rect(x, 31, 6, 5, t)
            img.vl(x + 5, 31, 5, td)
            img.hl(x, 35, 6, td)
        head(img, c, face_rows(c, "d", 3, "shut")[:17], 16 + s, 32, 0)      # a long braid would trail below the feet
        for x in (9, 20):                     # shoulders pulled up beside the ears
            img.rect(x, 29, 3, 4, c.sleeve)
            img.vl(x + 2, 29, 4, c.sleeved)
        squeeze = s * 0.8
        for pts in ([(9.5, 31), (6.5 + squeeze, 29), (8 + s, 22), (13.5 + s, 19.5 + s)], [(22, 31), (25.5 + squeeze, 29), (24 + s, 22), (18.5 + s, 19.5 + s)]):
            arm(img, c, pts, True, c.torn and pts[0][0] < 16)
    else:
        for x in (11, 17):
            img.rect(x, 36, 4, 2, c.s)
            img.hl(x, 37, 4, c.sd)
        img.rect(10, 33, 12, 4, t)
        img.hl(10, 36, 12, td)
        img.vl(21, 33, 4, td)
        torso(img, c, d, 11, 26, 0, 9)
        head(img, c, face_rows(c, "u")[:18], 16 + s, 31, 0)
        for pts in ([(10, 30), (6.5 + s, 27), (8 + s, 23), (14 + s, 21 + s)], [(22, 30), (25.5 + s, 27), (24 + s, 23), (18.5 + s, 21 + s)]):
            arm(img, c, pts, True, c.torn and pts[0][0] > 16)
    return img


def peek(c, d: str, i: int) -> Img:
    """Leaning round an edge on the right with one hand on it. Mirrored it serves an edge on the left."""
    if d == "r":
        rows = face_rows(c, "r")
        if i == 0:
            return side(c, (13, 30), 16, 4, [(18.5, 27), (23.5, 23)], [(20, 25), (24.5, 20)], [(16, 34), (17, 38)], [(12, 34), (10, 38)],
                        neck=(0.5, 0.5), rows=rows)
        return side(c, (14, 30.6), 32, 8, [(19.5, 28), (23.5, 24)], [(21, 26), (24.5, 21)], [(17, 34), (18, 38)], [(11, 34), (8, 38)],
                    ("flat", "toe"), neck=(2, 0.5), rows=rows)
    img = Img(FW, FH)
    back = d == "u"
    k, deg = ((1.5, 6), (3.6, 13))[i]
    stand(img, c, 30, 0 if i == 0 else 1, 0, back)
    grip = [(20.5 + k, 23.5), (24.5 + i, 28), (27 + i, 24.5)]
    rest = [(10.5 + k, 23.5), (9.5 + k * 0.5, 27), (10.5 + k * 0.3, 30)]
    if back:
        arm(img, c, grip, True, c.torn)
        arm(img, c, rest, True)
    torso(img, c, d, 11, 21, k)
    head(img, c, face_rows(c, d, 0, "aside"), 16 + k - 0.4, 21 + i, deg)
    if not back:
        arm(img, c, rest, True, c.torn)
        arm(img, c, grip, True)
    return img


def knock(c, d: str, i: int) -> Img:
    """A person at a door: knuckles from the wrist, two quick ones. Frames 1 and 3 touch the door."""
    hit = i in (1, 3)
    y = 21 - c.tall
    weak = c.ill                             # holds on to the door as much as she knocks
    if d == "r" and weak:
        return side(c, (13, 30), 14 + 3 * hit, 26 + 4 * hit, [(19, 28.5), (24, 24.5)] if not hit else [(20.5, 28), (27.5, 24.5 - (i == 3))],
                    [(17, 29), (18, 33)], [(15, 34), (16, 38)], [(12.5, 34), (11, 38)], neck=(-1, 0.5))
    if d == "r":
        reach = [(19.5, 25.5), (22.5, 20.5)] if not hit else [(20.5, 24.5), (26, 20 - (i == 3))]
        return side(c, (15, 30 - c.tall), 7 if hit else 3, 3 if hit else 0, lift(reach, c), lift([(16, 28), (16.5, 30)], c),
                    [(16.5, 34), (17, 38)], [(14.5, 34), (13, 38)])
    img = Img(FW, FH)
    back = d == "u"
    stand(img, c, 30 - c.tall, 0, 0, back)
    rest = lift([(10.5, 23.5), (10.0, 26), (10.5, 29)], c)
    if back:
        pts = [(20.5, 23.5), (24.5, 21), (25, 15)] if not hit else [(20.5, 23), (25, 19), (24.5, 11.5 - (i == 3))]
        arm(img, c, lift(pts, c), True, c.torn)
        arm(img, c, rest, True)
        torso(img, c, d, 11, y)
        head(img, c, face_rows(c, d), 16 + (0.6 if hit else 0), y - (1 if hit else 0) + 2 * weak)
    else:
        torso(img, c, d, 11, y + hit)
        head(img, c, face_rows(c, d, 2 * weak), 16, y + hit + weak)
        arm(img, c, rest, True, c.torn)
        pts = [(21.5, 23.5), (24, 26.5), (22.5, 21.5)] if not hit else [(21.5, 24), (23.5, 28), (20, 26)]
        arm(img, c, lift(pts, c), True, False, 3 if not hit else 4)
    return img


def lift(pts, c):
    """Joints above the hips of somebody tall."""
    return [(x, y - c.tall) for x, y in pts]


# lying on the back, head to the left
DOWN = [
    dict(hip=(24, 30), ta=-90, ha=-88, neck=(0, -0.5), near_arm=[(19, 34), (15.5, 35.5)], far_arm=[(19, 25), (22.5, 24)],
         near_leg=[(27.5, 27), (27, 35)], far_leg=[(27, 29), (29, 30)], feet=("flat", "up")),
    dict(hip=(24, 30), ta=-90, ha=-92, neck=(0, -0.5), near_arm=[(18.5, 34.5), (14.5, 36)], far_arm=[(19.5, 26), (23, 28)],
         near_leg=[(27, 32), (29, 34)], far_leg=[(27, 29), (29, 29)], feet=("up", "up")),
]
FALL = [
    dict(hip=(17, 30), ta=-14, ha=-24, near_arm=[(20, 21.5), (24, 17.5)], far_arm=[(21, 22), (26, 21)],
         near_leg=[(20.5, 33), (23, 37)], far_leg=[(17, 34), (16, 38)], feet=("up", "flat"), stream=-0.3),
    dict(hip=(20, 31), ta=-44, ha=-50, neck=(0.5, 0), near_arm=[(19, 21), (23, 16.5)], far_arm=[(21, 22), (26, 20)],
         near_leg=[(24, 30), (28, 32)], far_leg=[(23, 34), (26, 37)], feet=("up", "up")),
    dict(hip=(22.5, 32), ta=-74, ha=-76, neck=(0.5, 0), near_arm=[(17, 25), (20.5, 20)], far_arm=[(19, 26), (24, 23.5)],
         near_leg=[(26, 28.5), (29, 27)], far_leg=[(26, 32), (29, 33)], feet=("up", "up")),
]


def flat(c, i: int) -> Img:
    P = dict(DOWN[i])
    return side(c, rows=face_rows(c, "r", 0, "" if c.sick else "shut"), under=False, **P)


def fall(c, i: int) -> Img:
    if i == 3:
        return flat(c, 0)
    return side(c, rows=face_rows(c, "r", 0, "", "open"), **FALL[i])


# --------------------------------------------------------------------------
# Infected
# --------------------------------------------------------------------------
RISE = [
    # the chest is pulled up by one shoulder while the head still lies on the ground
    dict(hip=(23, 31.5), ta=-66, ha=-110, neck=(0, 0), near_arm=[(13.5, 32.5), (17.5, 36.5)], far_arm=[(20, 33), (23, 36)],
         near_leg=[(27, 29), (28, 38)], far_leg=[(26, 33), (29, 35)], feet=("flat", "up"), under=True),
    dict(hip=(21, 34), ta=-40, ha=-108, near_arm=[(11.5, 31), (12, 37)], far_arm=[(20, 29), (23.5, 32)],
         near_leg=[(25, 30), (26, 38)], far_leg=[(23, 31), (22, 38)], under=True),
    # already on its feet, the head hangs over the back
    dict(hip=(16, 33), ta=14, ha=-78, near_arm=[(19, 30), (21, 35)], far_arm=[(22, 29), (25, 33)],
         near_leg=[(20.5, 33.5), (18, 38)], far_leg=[(17, 35), (13, 38)], under=True),
    dict(hip=(15, 30.4), ta=26, ha=-38, near_arm=[(18.5, 28), (20, 33.5)], far_arm=[(21.5, 27), (23.5, 32)],
         near_leg=[(17.5, 34), (17, 38)], far_leg=[(14, 34), (12, 38)], under=True),
]
FEED = [
    dict(hip=(9, 33), ta=62, ha=82, neck=(0, 1.5)),
    dict(hip=(9, 32.5), ta=50, ha=62, neck=(-1, 0)),
    dict(hip=(9, 33), ta=64, ha=86, neck=(0.5, 1)),
    dict(hip=(9, 33), ta=56, ha=76, neck=(-1.5, 1)),
]


def rise(c, i: int) -> Img:
    return side(c, rows=face_rows(c, "r"), **RISE[i])


def feed(c, i: int) -> Img:
    tug = (0, -2, 0.5, -1)[i]
    return side(c, near_arm=[(17 + tug * 0.5, 34), (22 + tug, 37)], far_arm=[(20, 33), (26 + tug, 36)],
                near_leg=[(14, 36), (6, 36.5)], far_leg=[(16, 36), (8, 36.5)], feet=("toe", "toe"), rows=face_rows(c, "r"), **FEED[i])


def beat(c, d: str, i: int) -> Img:
    """The infected at a door: the whole forearm falls against it and slides, the head hangs. Frame 1 touches."""
    if d == "r":
        pts = ([(20.5, 21), (19.5, 11.5)], [(25, 21.5), (27.5, 13.5)], [(25, 24), (27.5, 17)], [(22, 26), (24.5, 20)])[i]
        return side(c, (14.5, 30), (10, 18, 18, 14)[i], (40, 52, 56, 48)[i], pts, [(18, 28), (19, 33)], [(17, 34), (17, 38)], [(13.5, 34), (11.5, 38)],
                    neck=(0, (1, 1.5, 2, 1.5)[i]))
    img = Img(FW, FH)
    back = d == "u"
    dip = (0, 1, 1, 1)[i]
    stand(img, c, 30, 0, 0, back)
    if back:
        head(img, c, face_rows(c, "u"), 16 + (0, 1, 1, 0)[i], 26 + dip)
        pts = ([(20.5, 23.5), (25, 20.5), (25.5, 10.5)], [(20.5, 23.5), (25, 18), (20.5, 9)], [(20.5, 23.5), (25.5, 20), (21.5, 12)],
               [(20.5, 24), (26, 22), (26, 15.5)])[i]
        arm(img, c, pts, True, c.torn)
        torso(img, c, d, 11, 21)
        arm(img, c, [(10.5, 23.5), (9.5, 28), (10, 33)], True)
        return img
    torso(img, c, d, 11, 21 + dip)
    head(img, c, face_rows(c, "d", 3), 16 + (0, -1, -1, 0)[i], 24 + dip)
    arm(img, c, [(10.5, 24), (9.5, 28), (10, 33)], True, c.torn)
    pts = ([(22, 24), (25.5, 24), (25.5, 14)], [(22, 25), (24.5, 27), (18.5, 27)], [(22, 25), (24.5, 29), (18.5, 30)], [(22, 25), (25.5, 27), (24, 22)])[i]
    arm(img, c, pts, True, False, 4 if i in (1, 2) else 3)
    return img


WINDUP = [
    dict(hip=(16, 30), ta=-6, ha=-10, near_arm=[(17, 28), (21.5, 25)], far_arm=[(20, 27), (25, 23)],
         near_leg=[(18, 34), (18.5, 38)], far_leg=[(14.5, 34), (13, 38)]),
    dict(hip=(17, 31), ta=-18, ha=-24, near_arm=[(19, 23), (23.5, 18.5)], far_arm=[(21, 22), (27, 18)],
         near_leg=[(20.5, 34), (20, 38)], far_leg=[(14.5, 35), (12, 38)]),
    dict(hip=(18.5, 33), ta=-28, ha=-34, near_arm=[(19, 19), (24, 13)], far_arm=[(22, 22), (28, 16)],
         near_leg=[(23, 34), (22, 38)], far_leg=[(15, 36), (11, 38)]),
]
LUNGE = [
    dict(hip=(12, 30), ta=34, ha=4, near_arm=[(22, 24), (28.5, 21)], far_arm=[(22, 21), (28, 17)],
         near_leg=[(17, 33), (20, 38)], far_leg=[(8, 33), (4, 37)], feet=("flat", "toe"), stream=0.35),
    dict(hip=(10, 31.5), ta=54, ha=8, near_arm=[(20, 28), (28.5, 26)], far_arm=[(21, 24), (28.5, 21)],
         near_leg=[(16, 34), (19, 38)], far_leg=[(5, 34), (3.5, 37)], feet=("flat", "toe"), neck=(0, 0.5), stream=0.5),
    dict(hip=(12, 33), ta=44, ha=16, near_arm=[(23, 30), (26.5, 33)], far_arm=[(25, 27), (28.5, 30)],
         near_leg=[(18, 34), (18, 38)], far_leg=[(9, 36), (6, 38)], feet=("flat", "toe"), neck=(0.5, 0.5)),
]


def windup(c, d: str, i: int) -> Img:
    """Rears up with both hands open above the shoulders."""
    if d == "r":
        return side(c, rows=face_rows(c, "r", 0, "", "open" if i else ""), hand=3 + (i == 2), **WINDUP[i])
    img = Img(FW, FH)
    back = d == "u"
    low = (0, 1, 3)[i]
    stand(img, c, 30 + low, 0, 0, back, (0, 1, 2)[i])
    pts = ([(21.5, 24), (25, 27), (26.5, 22)], [(21.5, 24), (26.5, 24), (27.5, 17)], [(21.5, 25), (27, 23), (28, 13.5)])[i]
    if back:
        arm(img, c, pts, True, c.torn, 3 + (i == 2))
        arm(img, c, other(pts), True, False, 3 + (i == 2))
        torso(img, c, d, 11, 21 + low)
        head(img, c, face_rows(c, d), 16, 22 + low)
        return img
    torso(img, c, d, 11, 21 + low)
    head(img, c, face_rows(c, d, 0, "", "open" if i else ""), 16 + (i == 1), 20 + low, (0, 5, -7)[i])
    arm(img, c, pts, True, False, 3 + (i == 2))
    arm(img, c, other(pts), True, c.torn, 3 + (i == 2))
    return img


def lunge(c, d: str, i: int) -> Img:
    """Throws the whole body forward, arms first."""
    if d == "r":
        return side(c, rows=face_rows(c, "r", 0, "", "open"), hand=3 + (i == 1), **LUNGE[i])
    img = Img(FW, FH)
    if d == "u":
        stand(img, c, 31 - (i == 0), 0, 2 if i < 2 else 0, True, i == 2)
        pts = ([(21.5, 23), (26, 18), (25.5, 10)], [(21.5, 22), (25.5, 13), (22, 6.5)], [(21.5, 24), (26, 17), (21.5, 9.5)])[i]
        arm(img, c, pts, True, c.torn)
        arm(img, c, other(pts), True)
        torso(img, c, d, 11, 21 + (i == 2))
        head(img, c, face_rows(c, d), 16, 22 + (0, 0, 2)[i])
        return img
    low = (1, 3, 4)[i]
    stand(img, c, 30 + min(low, 3), 0 if i == 2 else 2, 0, False, 1)
    torso(img, c, d, 11, 21 + low)
    # thrown wide, then both hands come straight at whoever is looking, then they close
    pts = ([(22, 24), (26.5, 23), (28, 17.5)], [(22, 27), (25.5, 28.5), (23.5, 35)], [(22, 28), (24.5, 31), (18.5, 34)])[i]
    head(img, c, face_rows(c, d, 0, "", "open"), 16, 22 + low + (0, 1, 2)[i], (4, 0, 0)[i])
    arm(img, c, pts, True, False, (4, 5, 5)[i])
    arm(img, c, other(pts), True, c.torn, (4, 5, 5)[i])
    return img


def draw(c, anim: str, d: str, i: int) -> Img:
    if anim == "down":
        img = flat(c, i)
    elif anim == "fall":
        img = fall(c, i)
    elif anim == "rise":
        img = rise(c, i)
    elif anim == "feed":
        img = feed(c, i)
    elif anim == "cower":
        img = crouch(c, d, i)
    elif anim == "peek":
        img = peek(c, d, i)
    elif anim == "knock":
        img = beat(c, d, i) if c.sick else knock(c, d, i)
    elif anim == "windup":
        img = windup(c, d, i)
    else:
        img = lunge(c, d, i)
    img.outline()
    return img
