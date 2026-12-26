"""What people do on an ordinary evening (0.5): eleven actions for every crowd sheet, in rows below the old ones.

All of them hang on the puppet of people_rig.py, so clothes, builds and heads are those of the wearer. The people of
chars.py (looks 0..5 and the scenes of 0.3) are lent a Body for it, see `borrow`. Only two things are new here: arms whose
elbow follows from shoulder and hand (`elbow`), and small hand-placed belongings.

What belongs to the action is painted into it: phone, book, bowl, guitar, dumbbell, blanket, towel, controller, basin.
What somebody otherwise carries (camera, leaflets, bags) stays away meanwhile; hats and hoods come off in bed and bathroom.
"""
from __future__ import annotations

import copy
import math
import zlib

import chars_acts as acts
import people_rig as rig
from heads import HEADS
from people_faces import FRIENDS
from people_rig import BASE, Body, Canvas, arm, face, head, leg_bands, legs_side, rnd, side, stand, wear
from px import Img, lerp_c, rgb, shade

LIFE = {"phone": 4, "read": 4, "eat": 4, "guitar": 4, "dance": 8, "lift": 4, "floor": 4, "lie": 4, "towel": 4, "play": 4, "wash": 4}
ONE_WAY = ("lie",)
DARK, GLOW = rgb("#262433"), rgb("#9fe8f0")


# --------------------------------------------------------------------------
# Who
# --------------------------------------------------------------------------
# what is under the hat
BARE = {"c3": "crop", "c4": "pixie", "guard": "crop", "grandpa": "crop", "band": "crop", "photo": "bob"}


def borrow(c, name: str) -> Body:
    """A Body with the clothes, colours and head of a Char."""
    o = c.outfit
    b = Body(name, {**c.head, "up": c.head.get("up", 0)}, {"d": o["d"], "u": o["u"], "r": o["r"], "at": {"d": (5, 9), "u": (5, 9), "r": (4, 9)}},
             (c.skin, c.skind), c.key["H"], {}, c.p, c.s, c.sleeve, leg=8 + c.tall, sl=6 if o["sleeve"] > 4 else o["sleeve"])
    b.key.update(c.key)
    b.okey = dict(c.okey)
    b.sleeved, b.pd, b.pl, b.sd = c.sleeved, c.pd, c.pl, c.sd
    if c.skirt:
        b.skirt = (*c.skirt, 4, 6)
    b.bare = BARE.get(name)
    return b


def plain(b: Body) -> Body:
    """Hands free, back free."""
    b = copy.copy(b)
    b.over, b.hold, b.cane = {}, False, False
    return b


def indoors(b: Body) -> Body:
    """No hat, no hood."""
    b = plain(b)
    name = getattr(b, "bare", None) or BARE.get(b.name)
    if name:
        b.heads = {**(HEADS.get(name) or FRIENDS[name]), "up": 0}
        b.up, b.crown = 0, 4
    return b


def fresh(b: Body) -> Body:
    """Out of the shower: hair dark and flat with water, bare arms, shorts, slippers."""
    b = indoors(b)

    def wet(c):
        return lerp_c(c, rgb("#1c2338"), 0.45)
    b.key, b.okey = dict(b.key), dict(b.okey)
    h = b.key["H"]
    b.key.update(H=wet(h), h=shade(wet(h), -0.35), L=lerp_c(wet(h), rgb("#b9d4e4"), 0.55))
    b.p, b.pd, b.pl = rgb("#4d5f86"), rgb("#36446a"), rgb("#6f82aa")
    b.shorts, b.sock, b.skirt = 4 if b.leg > 6 else 3, None, None
    b.s, b.sd = rgb("#4a86c4"), rgb("#2f5a8c")
    b.sl, b.sleeve, b.sleeved = 0, b.skin, b.skind
    return b


def pick(b, colours, salt: str = ""):
    return rgb(colours[zlib.crc32((b.name + salt).encode()) % len(colours)])


# --------------------------------------------------------------------------
# Arms that find their own elbow
# --------------------------------------------------------------------------
def elbow(s, h, k: float, bend: int, fold: float = 1.0):
    """Two bones of 4.9 pixels each at arm length k; bend says on which side of the line from shoulder to hand the elbow lies,
    fold how much of the bones one sees when they point towards the eye."""
    a = 4.9 * k * fold
    a = max(a, min(4.9 * k, math.dist(s, h) / 2 + 0.2))
    dx, dy = h[0] - s[0], h[1] - s[1]
    n = max(0.01, math.hypot(dx, dy))
    if n > 2 * a:                                          # out of reach
        h = (s[0] + dx * 2 * a / n, s[1] + dy * 2 * a / n)
        dx, dy, n = h[0] - s[0], h[1] - s[1], 2 * a
    o = math.sqrt(max(0.0, a * a - n * n / 4)) * bend
    return (s[0] + dx / 2 - dy / n * o, s[1] + dy / 2 + dx / n * o), h


class Pose:
    """One figure in the making. Hands are given as (columns from the middle, rows below the shoulder line) for the standard build."""

    def __init__(self, b, d: str, sit: bool = False, bob: int = 0, lean: float = 0, dx: float = 0, hip: int | None = None):
        self.b, self.d, self.sit, self.lean, self.dx = b, d, sit, lean, dx
        self.img = Canvas()
        self.hip = hip if hip is not None else (35 + bob if sit else BASE - b.leg + bob)
        self.top = self.hip - b.th
        self.ky = b.th / 9 * (0.5 + 0.5 * b.ka)
        self.at = {}

    def shoulder(self, n: int):
        """0: on the left of the picture (front, back) or near (profile); 1: the other one."""
        b = self.b
        if self.d == "r":
            return 15.5 + n + self.dx + rnd(self.lean * 0.8), self.top + 3
        return 16 + (-1 if n == 0 else 1) * (b.tw / 2 + 0.5) + self.dx, self.top + 2.5

    def hand(self, n: int, x: float, y: float, bend: int | None = None, near: bool | None = None, size: int = 0) -> None:
        b, (sx, sy) = self.b, self.shoulder(n)
        k = 0.4 + 0.6 * b.ka
        if self.d == "r":
            goal = (sx - 0.5 + x * k + (max(0, b.sw - 8) / 2 if x > 2 else 0), self.top + y * self.ky)
            bend = 1 if bend is None else bend
        else:
            wide = (b.tw - 10) / 2 * (1 if x > 0 else -1) * min(1.0, abs(x) / 5.5)
            goal = (16 + self.dx + x * k + wide, self.top + y * self.ky)
            bend = (1 if n == 0 else -1) if bend is None else bend
        el, goal = elbow((sx, sy), goal, b.ka, bend, 1 if self.d == "r" else 0.76 if self.d == "d" else 0.66)
        arm(self.img, b, [(sx, sy), el, goal], (n == 0 or self.d != "r") if near is None else near, False, size)
        self.at[n] = (rnd(goal[0]), rnd(goal[1]))

    def legs(self) -> None:
        b, img, hip = self.b, self.img, self.hip
        if not self.sit:
            if self.d == "r":
                P = {"a": (1.5, 0), "b": (-1.5, 0), "crouch": 0}
                legs_side(img, b, P, hip)
                if b.skirt:
                    rig.skirt_side(img, b, P, hip)
            else:
                stand(img, b, hip)
            return
        c, cd = (b.skirt[0], b.skirt[1]) if b.skirt else (b.p, b.pd)
        if self.d == "r":
            n = rnd(8 * (0.5 + 0.5 * b.leg / 8))
            img.rect(14, hip - 1, n, 4, c)
            img.hl(14, hip + 2, n, cd)
            img.rect(14 + n - 3, hip + 2, 4, 1, b.s)
        elif self.d == "d":
            w = b.lw
            img.rect(16 - w, hip - 1, 2 * w, 3, c)
            img.hl(16 - w, hip + 1, 2 * w, cd)
            img.vl(15, hip - 1, 3, cd)
            img.rect(16 - w, hip + 2, w - 1, 1, b.s)
            img.rect(17, hip + 2, w - 1, 1, b.s)

    def torso(self) -> None:
        b = self.b
        for (x, y), c in wear(b, b.cut, self.d, self.lean if self.d == "r" else 0).items():
            if not self.sit or y < 1:
                self.img.put(math.floor(16 + x + self.dx), math.floor(self.hip + y), c)

    def head(self, bow: int = 0, deg: float = 0, dx: float = 0, dy: float = 0, eyes: str = "", mouth: str = "") -> None:
        b, d = self.b, self.d
        tilt = 0
        if abs(deg) < 12:                                 # a slight turn in whole pixels: a sheared head frays
            tilt = (1 if deg > 0 else -1) if abs(deg) > 2.5 and b.headw <= 18 else 0
            dx, deg = dx + tilt * 0.4, 0
        if d == "r":
            n = 0 if b.mask else bow
            head(self.img, b, face(b, d, n, eyes, mouth), 16 + b.sink[2] + self.lean + self.dx + dx + (bow > 0), self.top + b.sink[0] + dy + (bow > 1), deg, 0,
                 tilt or int(bow > 1 and b.headw <= 18))
        elif d == "u":
            head(self.img, b, face(b, d), 16 + rig.aside(b, d) + self.dx + dx, self.top + b.sink[0] + dy + (bow + 1) // 2, deg, 0, tilt)
        else:
            head(self.img, b, face(b, d, 0 if b.mask else bow, eyes, mouth), 16 + rig.aside(b, d) + self.dx + dx, self.top + b.sink[0] + dy + (bow > 1), deg, 0, tilt)

    def item(self, rows, key: dict, x: float, y: float) -> None:
        self.img.ascii(rows, key, rnd(x), rnd(y))


# --------------------------------------------------------------------------
# Standing with something in the hands
# --------------------------------------------------------------------------
def phone(b, d: str, i: int) -> Img:
    """The head hangs over the light, one thumb goes up and down, the other hand is in the pocket."""
    b = plain(b)
    p = Pose(b, d, bob=(0, 0, 1, 1)[i])
    img, up = p.img, i in (1, 2)
    p.legs()
    if d == "u":
        p.hand(0, -6, 9)
        p.hand(1, 5.5, 5.5 - up * 1.3)
        p.torso()
        p.head(2, dx=(0, 0, 0, 0.6)[i])
        return img
    p.torso()
    if d == "r":
        p.hand(1, 0.5, 9, near=False)
        p.head(2)
        p.hand(0, 7, 4.4)
        x, y = p.at[0]
        for k in range(5):                                # seen from the edge, the screen towards the face
            img.put(x + 2 - k // 3, y - 4 + k, DARK)
            if k < 4:
                img.put(x + 1 - k // 3, y - 4 + k, GLOW if k != 1 + up else rgb("#e9fbff"))
        img.rect(x, y - 1 - up, 1, 2, b.skin)
        return img
    p.head(2)
    p.hand(0, -5.8, 9)
    p.hand(1, 1.8, 6.2)
    x, y = p.at[1]
    img.rect(x - 2, y - 5, 4, 6, DARK)
    img.hl(x - 2, y - 5, 4, rgb("#5d5a74"))
    img.put(x - 1 + up, y - 4 + up, GLOW)
    img.rect(x - 2, y - 1, 5, 2, b.skin)
    img.hl(x - 2, y + 1, 4, b.skind)
    img.rect(x + 2, y - 2 - 2 * up, 1, 2 + up, b.skin)    # the thumb
    return img


BOOKS = ("#c8503f", "#3f7fb8", "#d9a23a", "#5b9a6a", "#8a6bb8", "#c86a94")
BOOK_D = ["CCCCcCCCC", "CLCCcCCCC", "CWWWcCCCC", "CCCCcCCCC", "CCCCcCCCC", "cccc.cccc"]
BOOK_R = ["PP....", "CPP...", ".CPPPP", "..CCCC"]


def read(b, d: str, i: int) -> Img:
    """A book in both hands. The third frame turns the page."""
    b = plain(b)
    c = pick(b, BOOKS)
    key = {"C": c, "c": shade(c, -0.4), "L": shade(c, 0.35), "W": rgb("#fff3d8"), "P": rgb("#fff8e6"), "p": rgb("#d2c6ac")}
    p = Pose(b, d, bob=(0, 1, 1, 0)[i])
    img, turn = p.img, i == 2
    p.legs()
    if d == "u":
        p.hand(0, -5, 6.2)
        p.hand(1, 5 - turn * 0.5, 6.2 - turn)
        p.torso()
        p.head(2, dx=(0, 0, 0.6, 0.6)[i])
        return img
    p.torso()
    if d == "r":
        p.hand(1, 7.5, 6, near=False)
        p.head(2 if i != 3 else 1)
        x, y = p.at[1]
        p.item(BOOK_R, key, x - 2, y - 4)
        if turn:
            img.line(x + 1, y - 3, x + 2, y - 6, key["P"])
            img.put(x + 3, y - 5, key["p"])
        p.hand(0, 6.6, 6.5)
        return img
    p.head(2 if i != 3 else 1)
    p.hand(0, -3.8, 6.8)
    p.hand(1, 3.8, 6.8)
    y = min(p.at[0][1], p.at[1][1])
    p.item(BOOK_D, key, 12, y - 4)
    img.hl(12, y - 5, 4, key["P"])
    img.hl(17, y - 5, 4, key["P"])
    if turn:                                              # the page stands up over the cover
        img.rect(15, y - 7, 2, 3, key["P"])
        img.put(17, y - 6, key["p"])
    for x in (11, 19):                                    # fingers over the covers
        img.rect(x, y - 1, 2, 2, b.skin)
        img.hl(x, y + 1, 2, b.skind)
    return img


def eat(b, d: str, i: int) -> Img:
    """Bowl under the chin. Down, up with something hot, in, and chew."""
    b = plain(b)
    if b.name == "jiahao":
        b.heads, b.covered = FRIENDS["jiahao_eats"], False
    p = Pose(b, d, sit=True, bob=(0, 0, 0, 1)[i])
    bowl, bd, rim, food, stick = rgb("#e6e9ea"), rgb("#8fa3b4"), pick(b, ("#c8503f", "#3f7fb8", "#5b9a6a"), "bowl"), rgb("#f6d98a"), rgb("#8a4a3a")
    up = (0, 3, 5, 1)[i]
    img = p.img
    p.legs()
    if d == "u":
        p.hand(0, -5, 4.6)
        p.hand(1, 5.6, 5.4 - up * 0.55)
        p.torso()
        p.head((2, 1, 0, 1)[i])
        return img
    p.torso()
    if d == "r":
        p.hand(1, 6.8, 4.6, near=False)
        p.head((2, 1, 1, 0)[i], mouth="open" if i == 2 else "")
        x, y = p.at[1]
        img.rect(x, y - 3, 6, 1, rim)
        img.rect(x, y - 2, 6, 1, bowl)
        img.rect(x + 1, y - 1, 4, 1, bowl)
        img.hl(x + 1, y, 4, bd)
        hy, fx = y - 5 - up, x + (4, 3, 1, 4)[i]
        if i in (1, 2):
            img.vl(fx, hy + 2, 4 if i == 1 else 3, food)
            img.vl(fx + 1, hy + 3, 2, food)
        img.line(fx + 4, hy - 1, fx, hy + 2, stick)
        p.hand(0, 9.2, 3.4 - up * 0.6)
        return img
    p.head((2, 1, 1, 0)[i], mouth="open" if i == 2 else "")
    p.hand(0, -3, 5.4)
    x, y = 13, p.at[0][1]
    if i in (1, 2):
        img.vl(16, y - 2 - up, up + 1, food)
        img.vl(17, y - 1 - up, up - 1, food)
    img.rect(x, y - 2, 7, 1, rim)
    img.rect(x, y - 1, 7, 1, bowl)
    img.rect(x + 1, y, 5, 1, bowl)
    img.hl(x + 1, y + 1, 5, bd)
    img.rect(x - 1, y - 1, 2, 2, b.skin)
    p.hand(1, 5.4, 4.6 - up * 0.6)
    hx, hy = p.at[1]
    img.line(hx + 1, hy - 2, 16, y - 2 - up, stick)
    img.line(hx, hy, 17, y - 1 - up, stick)
    return img


GUITAR_D = [
    "..OOo....",
    ".OLOOoOo.",
    "OLOOOOOOo",
    "OOKKOOOOo",
    "OOKKOSOOo",
    "OOOOOOOOo",
    ".OOOoOOo.",
    "..ooo.o..",
]
GUITAR_R = [".OOO..", "OLOOo.", "OOKOo.", "OOKKo.", "OOOOo.", "OOOoo.", ".ooo.."]


def guitar(b, d: str, i: int) -> Img:
    """Sits and strums: down, down, up, and the left hand looks for the next chord."""
    b = plain(b)
    p = Pose(b, d, sit=True, bob=(0, 1, 0, 0)[i])
    wood = pick(b, ("#d08a45", "#c0673a", "#e0a95e"), "guitar")
    key = {"O": wood, "o": shade(wood, -0.35), "L": shade(wood, 0.4), "K": rgb("#3b2430"), "S": rgb("#f0d09c")}
    neck, fret = rgb("#7d4b3c"), rgb("#f0d09c")
    s, m = (0, 2.4, 0.8, -0.6)[i], (0, 0, 0, 1.6)[i]
    img = p.img
    p.legs()
    if d == "u":
        x, y = 12, p.top + 5
        for k in range(9):                                # the neck looks out on the left side
            img.rect(x - k, y - k // 3, 1, 2, neck)
        img.rect(x - 10, y - 4, 3, 3, neck)
        p.hand(0, -7.4 + m, 3.4)
        p.hand(1, 5, 5 + s * 0.7)
        img.rect(20, p.top + 4, 3, 6, key["o"])
        p.torso()
        p.head(1, dx=(0, 0.5, 0, -0.5)[i], dy=i == 2)
        return img
    p.torso()
    if d == "r":                                          # the box is towards us, the neck goes away from us
        p.hand(1, 8.6 - m * 0.6, 2.6, near=False)
        x, y = 16, p.top + 3
        for k in range(9):
            img.rect(x + 4 + k, y + 2 - k // 3, 1, 2, neck)
            if k % 3 == 1:
                img.put(x + 4 + k, y + 2 - k // 3, fret)
        img.rect(x + 13, y - 2, 2, 3, neck)
        p.item(GUITAR_R, key, x, y)
        ex, ey = p.at[1]
        img.rect(ex, ey, 2, 2, b.skind)
        p.head(2 if i < 3 else 1)
        p.hand(0, 4.2, 5 + s)
        return img
    y = p.top + 3
    for k in range(9):
        img.rect(18 + k, y + 2 - k // 3, 1, 2, neck)
        if k % 2 == 0:
            img.put(18 + k, y + 2 - k // 3, fret)
    img.rect(27, y - 2, 3, 3, neck)
    img.put(27, y - 3, fret)
    img.put(29, y - 3, fret)
    p.item(GUITAR_D, key, 10, y - 1)
    p.head(2 if i < 3 else 1, dx=(0, 0, 0, 0.6)[i])
    p.hand(1, 7.6 - m, 4)
    p.hand(0, -1.6, 5.2 + s)
    return img


# --------------------------------------------------------------------------
# Dance and dumbbell
# --------------------------------------------------------------------------
# feet (x from the middle, rows in the air), hips (x, rows down), hands; the second half is the first one mirrored
STEPS = [
    dict(feet=((-5, 0), (5, 0)), hip=(0, 2), hands=((-1.5, 4.5), (1.5, 5.5)), tilt=0),                 # wide, arms locked before the chest
    dict(feet=((-6, 0), (3, 0)), hip=(-2, 1), hands=((-9.4, 1.0), (7.5, -6.5)), tilt=-8),               # one arm out, one up
    dict(feet=((-3, 0), (6, 0)), hip=(2, 1), hands=((-5.5, 8.5), (9.8, 2.2)), tilt=7),                   # hips to the other side, a point
    dict(feet=((-3, 0), (4, 5)), hip=(-1, 0), hands=((-8.5, -5.5), (8.5, -5.5)), tilt=0),                # knee up, both arms high
]
STEPS_R = [
    dict(hip=(15, 32), ta=4, ha=0, near_arm=[(17, 30), (21, 27.5)], far_arm=[(20, 30), (22, 26)], near_leg=[(19, 34), (18, 38)], far_leg=[(12, 35), (9, 38)]),
    dict(hip=(14, 31), ta=-8, ha=-4, near_arm=[(9, 24), (5, 22)], far_arm=[(18, 19), (22, 14)], near_leg=[(17.5, 34), (20, 38)], far_leg=[(12, 34), (9, 38)]),
    dict(hip=(16, 32), ta=16, ha=6, near_arm=[(23, 25), (27.5, 24)], far_arm=[(16, 28), (13, 31)], near_leg=[(20.5, 34), (20, 38)], far_leg=[(12, 35), (8, 37.5)], feet=("flat", "toe")),
    dict(hip=(14, 30), ta=-4, ha=-6, near_arm=[(17, 17), (20, 11)], far_arm=[(20, 19), (24, 14)], near_leg=[(20.5, 28), (20, 34)], far_leg=[(14, 34), (13, 38)]),
    dict(hip=(15, 32), ta=-6, ha=-2, near_arm=[(12, 30), (17, 30)], far_arm=[(15, 31), (20, 30)], near_leg=[(17, 35), (13, 38)], far_leg=[(18, 34), (20, 38)]),
    dict(hip=(14, 31), ta=8, ha=2, near_arm=[(18, 19), (21, 14)], far_arm=[(11, 26), (7, 24)], near_leg=[(13, 34), (10, 38)], far_leg=[(17, 34), (19, 38)]),
    dict(hip=(15, 32), ta=-14, ha=-6, near_arm=[(13, 28), (15, 31)], far_arm=[(18, 24), (24, 22)], near_leg=[(16, 35), (12, 38)], far_leg=[(20, 33), (21, 38)]),
    dict(hip=(15, 30), ta=10, ha=4, near_arm=[(21, 20), (25, 15)], far_arm=[(18, 18), (22, 12)], near_leg=[(15, 34), (14, 38)], far_leg=[(20, 29), (19, 34)]),
]


def dance(b, d: str, i: int) -> Img:
    b = plain(b)
    if d == "r":
        P = dict(STEPS_R[i], ha=0)                        # the chin stays level, whatever the rest does
        return side(b, rows=face(b, "r", 0, "", "open" if i % 4 == 3 else ""), **P)
    q, flip = dict(STEPS[i % 4]), (i >= 4) != (d == "u")
    if i == 4:                                            # the second time the arms are higher, the knees less bent
        q.update(hip=(0, 1), hands=((-1.5, 3.0), (1.5, 4.0)))

    def f(x):
        return -x if flip else x
    order = (1, 0) if flip else (0, 1)
    feet = [(f(q["feet"][n][0]), q["feet"][n][1]) for n in order]
    hands = [(f(q["hands"][n][0]), q["hands"][n][1]) for n in order]
    hx, down = f(q["hip"][0]), rnd(q["hip"][1] * min(1, b.leg / 8))
    p = Pose(b, d, hip=BASE - b.leg + down, dx=hx)
    img = p.img

    def reach(n):                                         # raised arms bend outwards the other way round
        p.hand(n, *hands[n], bend=(1 if n == 0 else -1) * (1 if hands[n][1] > 2 else -1))
    if d == "u":
        reach(0)
        reach(1)
    for n, s in ((0, -1), (1, 1)):
        x0, y0 = 16 + hx + s * b.lw / 2, p.hip
        x1, y1 = 16 + feet[n][0] * (0.6 + 0.4 * b.leg / 8), BASE - b.shoe - feet[n][1] * b.leg / 8
        kx, ky = (x0 + x1) / 2 + s * (1.4 if down or feet[n][1] else 0.3), (y0 + y1) / 2 - (1 if feet[n][1] else 0)
        acts.limb(img, [(x0, y0), (kx, ky), (x1, y1)], b.lw, leg_bands(b))
        fx = rnd(x1 - b.lw / 2)
        img.rect(fx, rnd(y1), b.lw + 1, b.shoe, b.s)
        img.hl(fx, rnd(y1) + b.shoe - 1, b.lw + 1, b.sd)
    if b.skirt:                                           # swings after the hips
        x0 = rnd(hx)
        c, cd, rows, half = b.skirt
        rows = min(rows, BASE - 2 - p.hip)
        for j in range(rows):
            w = b.tw // 2 + rnd((half + 1 - b.tw // 2) * min(1, (j + 1) / 3))
            sway = rnd(-hx * j / max(1, rows) * 0.6)
            img.hl(16 - w + x0 + sway, p.hip + j, 2 * w, c if j < rows - 1 else cd)
            img.hl(16 + w - 2 + x0 + sway, p.hip + j, 2, cd)
            if j > 1:
                img.put(14 + x0 + sway, p.hip + j, cd)
    p.torso()
    if d == "u":
        p.head(0, deg=f(q["tilt"]) * 0.6, dx=0.6 * (i == 4))
        return img
    for n in (0, 1):
        if hands[n][1] <= 2:
            reach(n)
    p.head(0, deg=f(q["tilt"]), mouth="open" if i % 4 == 3 else "")
    for n in (0, 1):
        if hands[n][1] > 2:
            reach(n)
    return img


BELL = ["kKk...kKk", "KLK...KLK", "KKKGGGKKK", "KKK...KKK", "kkk...kkk"]
BELL_S = [".KK.", "KLKK", "KKKk", "KKKk", ".kk."]


def lift(b, d: str, i: int) -> Img:
    """A curl: down, half way, at the shoulder, slowly back. The other hand holds on to the hip."""
    b = plain(b)
    t = (0, 0.55, 1, 0.35)[i]
    p = Pose(b, d, bob=(0, 0, 0, 1)[i], lean=(1, 0, -1, 0)[i] if d == "r" else 0)
    img = p.img
    key = {"K": rgb("#4a4f66"), "k": rgb("#2c2f40"), "L": rgb("#9aa9b1"), "G": rgb("#c9d3d3")}
    y = 10 - 8 * t
    p.legs()

    def bell(n):
        x, yy = p.at[n]
        rows = BELL if d != "r" else BELL_S
        p.item(rows, key, x - len(rows[0]) / 2, yy - 2)
        img.rect(x - 1, yy - 1, 3, 2, b.skin)
    if d == "u":
        p.hand(1, 7 - t, y)
        bell(1)
        p.hand(0, -5.2, 7.6)
        p.torso()
        p.head(0, dy=(0, 0, -1, 0)[i])
        return img
    p.torso()
    if d == "r":
        p.hand(1, 0.5, 8.6, near=False)
        p.head(0, deg=(4, 0, -5, 0)[i], mouth="open" if i == 2 else "")
        p.hand(0, 1.5 + 6 * math.sin(math.pi * min(t, 0.75)), y)
        bell(0)
        return img
    p.head(0, deg=(0, 0, -4, 0)[i], mouth="open" if i == 2 else "")
    p.hand(0, -5.2, 7.6)
    p.hand(1, 8 - t * 1.2, y)
    bell(1)
    return img


# --------------------------------------------------------------------------
# On the ground
# --------------------------------------------------------------------------
def floor(b, d: str, i: int) -> Img:
    """Cross-legged, hands on the knees, swaying a little with whatever is being said."""
    b = plain(b)
    s = (0, 0.6, 0, -0.6)[i]
    p = Pose(b, d, hip=35, dx=s)
    p.sit, img = True, p.img
    p.top += (0, 0, 1, 0)[i]
    c, cd = (b.skirt[0], b.skirt[1]) if b.skirt else (b.p, b.pd)
    w = min(12, rnd(b.tw / 2 + 3.4 + b.leg / 4))
    bare = b.shorts and not b.skirt
    if d == "r":
        L = min(14, rnd(8 + b.leg / 2))
        p.hand(1, 7.5, 9, near=False)
        p.torso()
        fc, fd = (b.skin, b.skind) if bare else (cd, shade(cd, -0.25))
        img.rect(12, 34, 8, 4, c)                         # seat and thigh, the knee points at us
        img.rect(18, 34, L - 7, 2, c)
        img.rect(18, 36, L - 8, 1, fc)                    # the shin goes back underneath
        img.hl(14, 37, L - 6, fd)
        img.hl(12, 37, 4, cd)
        img.put(12 + L - 1, 34, cd)
        if bare:
            img.rect(12 + L - 5, 34, 4, 2, b.skin)
        img.rect(14, 36, 5, 2, b.s)
        img.hl(14, 37, 5, b.sd)
        p.head(0, dx=s)
        p.hand(0, 4.4, 8.4)
        return img
    if d == "u":
        img.rect(16 - w, 34, 2 * w, 3, c)
        img.hl(16 - w + 1, 33, 2 * w - 2, c)
        img.hl(16 - w, 37, 2 * w, cd)
        img.vl(16 + w - 1, 34, 3, cd)
        p.hand(0, -5.6, 9)
        p.hand(1, 5.6, 9)
        p.torso()
        p.head(0, dx=s)
        return img
    p.torso()
    img.hl(16 - w + 1, 33, 2 * w - 2, shade(c, 0.12))
    img.rect(16 - w, 34, 2 * w, 3, c)
    img.vl(16 + w - 1, 34, 3, cd)
    if bare:
        img.rect(16 - w, 34, w - 2, 2, b.skin)
        img.rect(18, 34, w - 3, 2, b.skin)
    if not b.skirt:
        for k in range(5):                                # one shin over the other
            img.put(13 + k, 34 + k // 2, cd)
            img.put(19 - k, 35 + k // 3, cd)
    img.hl(16 - w + 1, 36, 2 * w - 2, cd)
    for x in (16 - w + 2, 16 + w - 7):
        img.rect(x, 36, 5, 2, b.s)
        img.hl(x, 37, 5, b.sd)
    img.hl(16 - w + 7, 37, 2 * w - 14, cd)
    p.head(0, dx=s * 1.2)
    p.hand(0, -4.2, 9.2)
    p.hand(1, 4.2, 9.2)
    return img


BLANKETS = (("#5f86b8", "#dfe6ea"), ("#b86a5f", "#f0dcc4"), ("#6a9a78", "#e6ecd0"), ("#8a72b0", "#e4dcec"), ("#c99a4a", "#f6e6c0"), ("#5a6a88", "#b9c6d3"))


def lie(b, d: str, i: int) -> Img:
    """Asleep on the back, head to the left like `down`. The blanket goes up with the breath, first the chest, then the belly."""
    b = indoors(b)
    img = Canvas()
    main, line = BLANKETS[zlib.crc32((b.name + "bed").encode()) % len(BLANKETS)]
    c, cl = rgb(main), rgb(line)
    cd, cdd = shade(c, -0.26), shade(c, -0.44)
    big = max(0, (b.headw - 16) / 2)
    nx, end = (14, 25) if b.child else (15, 29)
    rows = face(b, "r", 0, "shut")[:15 + b.up]            # hair that would hang down the back lies under the blanket
    head(img, b, rows, nx, 31.5 - big, -90)
    x0 = int(img.a[:, :, 3].any(axis=0).nonzero()[0][0]) - img.PAD
    end = min(end, x0 + 27)                               # tall hair costs length at the feet
    chest, belly = (0, 1, 1, 0)[i], (0, 0, 1, 1)[i]
    fat = max(0, (b.sw - 8) // 2)
    for x in range(nx - 1, end + 1):
        t = (x - nx + 1) / (end - nx + 1)
        top = 28.7 - fat * math.sin(math.pi * min(1, t * 1.3)) - (chest if t < 0.4 else belly if t < 0.72 else 0) + 2.2 * max(0, t - 0.62) / 0.38
        if t > 0.86:                                      # the feet stand up under it
            top -= 2.2
        top = rnd(top + (x in (nx - 1, end)))
        for y in range(top, BASE):
            q = shade(c, 0.25) if y == top else c if y < 35 else cd
            if (x - nx) % 6 in (3, 4) and y > top:
                q = lerp_c(q, cl, 0.55)
            if x < nx + 2:                                # turned-back edge
                q = cl if y < 35 else shade(cl, -0.25)
            img.put(x, y, cdd if y == BASE - 1 else q)
    for x, y0 in ((nx + 6, 32), (nx + 11, 33)):           # folds
        for k in range(4):
            img.put(x + k // 2 + (belly if k < 2 else 0), y0 + k, cdd)
    if not b.child:                                       # one arm on top of it
        ax, ay = nx + 3, 30 - chest - fat // 2
        v, vd = (b.sleeve, b.sleeved) if b.sl > 2 else (b.skin, b.skind)
        n = min(6, end - ax - b.hand)
        img.rect(ax, ay, n, 3, v)
        img.hl(ax, ay + 2, n, vd)
        img.rect(ax + n, ay, b.hand, 3, b.skin)
        img.hl(ax + n, ay + 2, b.hand, b.skind)
    return img


# --------------------------------------------------------------------------
# Bathroom
# --------------------------------------------------------------------------
TOWELS = ("#eef3f6", "#6fb4d8", "#7fc79a", "#a996dc", "#5fbfbd")


def towel(b, d: str, i: int) -> Img:
    """Just out of the shower: a large towel from under the arms to the knees over shorts, a small one for the hair.
    Children and the mascot are simply dressed and have the towel round the neck."""
    dressed = b.child or b.mask
    c = pick(b, TOWELS, "towel")
    cd, cl, band = shade(c, -0.24), shade(c, 0.4), lerp_c(c, rgb("#33507e"), 0.55)
    if dressed:
        hair = fresh(b).key if not b.mask else b.key
        b = indoors(b)
        b.key = hair
    else:
        b = fresh(b)
    p = Pose(b, d, bob=(0, 1, 0, 1)[i])
    img = p.img
    p.legs()
    half = b.tw / 2 if d != "r" else b.sw / 2
    w = rnd(half)

    def body():
        if dressed:
            p.torso()
            if d == "r":
                img.rect(13, p.top, 6, 2, c)
                img.rect(17, p.top + 1, 2, 5, c)
                img.vl(18, p.top + 1, 5, cd)
                return
            img.rect(16 - w + 1, p.top, 2 * w - 2, 2, c)
            img.hl(16 - w + 1, p.top + 1, 2 * w - 2, cd)
            for x in (16 - w + 1, 16 + w - 3):
                if d == "d":
                    img.rect(x, p.top, 2, 6, c)
                    img.hl(x, p.top + 5, 2, band)
            return
        for x, y in wear(b, b.cut, d):
            if y < 0 and abs(x) < half + 0.6:
                img.put(math.floor(16 + x), math.floor(p.hip + y), b.skind if x > half - 1.6 else b.skin)
        y0, y1 = p.top + 2, min(BASE - 4, p.hip + 4)
        for y in range(y0, y1):
            g = int(y > p.hip)
            a, z = 16 - w - g, 16 + w + g
            for x in range(a, z):
                img.put(x, y, cd if x >= z - 2 or y == y1 - 1 else cl if y == y0 or x == a + 1 else c)
        img.hl(16 - w - 1, y1 - 3, 2 * w + 2, band)
        if d == "d":                                      # where it is tucked in
            for k in range(y1 - y0 - 1):
                img.put(18 - k // 4, y0 + 1 + k, cd)
            img.rect(17, y0, 3, 2, cl)
            img.hl(17, y0 + 1, 3, cd)

    def rag():
        x, y = p.at[0]
        img.rect(x - 2, y - 2, 4, 5, cl)
        img.hl(x - 2, y + 2, 4, cd)
        img.rect(x - 1, y - 1, 3, 2, b.skin)
    rub, high = (0, 1.4, 0, -1.2)[i], 6.5 if not b.child else 5
    if d == "u":
        p.hand(1, 5.2, 4.6)
        body()
        p.head(0, dx=(0, -0.6, 0, 0.6)[i])
        p.hand(0, -7.6 + rub * 0.4, -high + rub)
    elif d == "r":
        p.hand(1, 5, 4.6, near=False)
        body()
        p.head(1, dx=(0, 0.6, 0, 0)[i])
        p.hand(0, 0.5 + rub * 0.6, -high + rub * 0.5)
    else:
        body()
        p.head(0, deg=(-3, -6, -3, 0)[i])
        p.hand(0, -8 + rub * 0.4, -high + rub)
        p.hand(1, 3 if not dressed else 4.5, 4.6)
    rag()
    drop, dl = rgb("#c6e3e6"), rgb("#86b7ce")
    spots = {"d": ((21, 12), (24, 17)), "u": ((21, 13), (24, 18)), "r": ((9, 14), (8, 19))}[d]
    for n, (x, y) in enumerate(spots):                    # it still drips
        y += (i + 2 * n) % 4 * 2 + (BASE - b.leg - b.th - 21)
        free = not img.a[y:y + 2, x + img.PAD, 3].any()
        img.put(x, y, drop if free else dl)
        if free:
            img.put(x, y + 1, dl)
    return img


PAD_D = [".KKKKKKK.", "KBKKKKRKK", "KKKKKKKKk", "KK.....Kk"]
PAD_R = [".KKK", "KRKk", "KKk.", "K..."]


def play(b, d: str, i: int) -> Img:
    """A game: the whole body steers. Sideways and from behind they lean, from the front one sees the thumbs."""
    b = plain(b)
    s = (0, 1, 0, -1)[i]
    p = Pose(b, d, sit=True, bob=(0, 1, 0, 0)[i], dx=s if d != "r" else 0, lean=(2, 3, 1, 0)[i] if d == "r" else 0)
    key = {"K": rgb("#565b74"), "k": rgb("#33364a"), "R": rgb("#f0604c"), "B": rgb("#8ff0d0")}
    img = p.img
    p.legs()
    if d == "u":
        p.hand(0, -5.2, 6 + (s > 0) - (i == 2) * 0.8)
        p.hand(1, 5.2, 6 + (s < 0) - (i == 2) * 0.8)
        p.torso()
        p.head(0, deg=s * 9, dx=s * 0.8, dy=i == 2)
        return img
    p.torso()
    if d == "r":
        p.hand(1, 7.6, 5.6, near=False)
        p.head(0, deg=(4, 8, 4, -4)[i], mouth="open" if i == 3 else "")
        x, y = p.at[1]
        p.item(PAD_R, key, x, y - 3)
        p.hand(0, 6.8, 6)
        img.put(x + 1, y - 3 - (i % 2), b.skin)
        return img
    p.head(1, deg=s * 8, dx=s * 0.6, mouth="open" if i == 3 else "")
    p.hand(0, -3.4, 6.6 + (s < 0))
    p.hand(1, 3.4, 6.6 + (s > 0))
    y = min(p.at[0][1], p.at[1][1])
    p.item(PAD_D, key, 12 + s, y - 2)
    for n, x in ((0, 12 + s), (1, 19 + s)):
        press = (i + 2 * n) % 4 in (1, 2)
        img.rect(x - (n == 0), y - 1 + (s < 0 if n == 0 else s > 0), 2, 2, b.skin)
        img.put(x, y - 2 - press, b.skin)
    return img


def wash(b, d: str, i: int) -> Img:
    """Squats at a plastic basin and rubs something in the foam."""
    b = plain(b)
    s = (-1, 0, 1, 0)[i]
    c = pick(b, ("#e0607a", "#4f9fd0", "#e8a83a", "#5fae86"), "basin")
    cd, cl, water, foam = shade(c, -0.32), shade(c, 0.35), rgb("#a9dbe6"), rgb("#f6fbfb")
    kid = b.child
    if d == "r":
        k = max(b.leg / 8, 0.7)
        img = side(b, (9.5, 33.2 if not kid else 35), 34 if not kid else 26, 0, [(19 + s * 0.4, 31), (22.5 + s, 33.5)], [(21 - s * 0.4, 30), (24.5 - s, 33.5)],
                   [(9.5 + 7.5 * k, 38 - 7 * k), (11 + 1.5 * k, 38)], [(9.5 + 8.5 * k, 38 - 6.6 * k), (12.5 + 1.5 * k, 38)], neck=(0.8, 0.8), rows=face(b, "r", 0 if b.mask else 2), raw=True)
        x0, x1, y = 18, 30, 34
        img.rect(x0, y, x1 - x0, 1, cl)
        for j in range(3):
            img.rect(x0 + 1 + (j > 1), y + 1 + j, x1 - x0 - 2 - 2 * (j > 1), 1, c if j < 2 else cd)
        img.vl(x1 - 2, y + 1, 2, cd)
        img.rect(x0 + 1, y - 1, x1 - x0 - 2, 1, water)
        for n, x in enumerate((20, 22, 25, 27)):
            if (n + i) % 4 != 1:
                img.put(x, y - 1, foam)
        for x, yy in (((22, 32), (26, 31)), ((24, 31), (27, 32)), ((21, 32), (25, 30)), ((23, 31), (28, 32)))[i]:
            img.put(x, yy, foam)
        return img
    p = Pose(b, d, hip=35 if not kid else 36)
    p.sit, img = True, p.img
    q, qd = (b.skirt[0], b.skirt[1]) if b.skirt else (b.p, b.pd)
    w = b.tw // 2
    if d == "u":
        img.rect(4, 33, 24, 1, cl)                        # the rim to both sides of whoever sits before it
        img.rect(5, 34, 22, 2, c)
        img.rect(6, 36, 20, 1, cd)
        p.hand(0, -6 + s * 0.6, 7.4 + s * 0.6)
        p.hand(1, 6 + s * 0.6, 7.4 - s * 0.6)
        img.rect(16 - w - 1, 32, 2 * w + 2, 4, q)
        img.hl(16 - w - 1, 35, 2 * w + 2, qd)
        for x in (15 - b.lw, 17):
            img.rect(x, 36, b.lw, 2, b.s)
            img.hl(x, 37, b.lw, b.sd)
        p.top += 2
        p.torso()
        p.head(1, dx=s * 0.6, dy=1)
        for n, x in enumerate((6, 8, 24, 26)):
            if (n + i) % 3:
                img.put(x, 32, foam)
        return img
    for x in (16 - w - 2, 16 + w - 3):                    # knees to both sides
        img.rect(x, 30, 5, 6, q)
        img.vl(x + 4, 30, 6, qd)
    p.top, p.hip = p.top - 1, p.hip - 1
    p.torso()
    p.head(3, dy=2, dx=s * 0.5)
    p.hand(0, -3 + s, 8.6 + 0.6 * s)
    p.hand(1, 3 + s, 8.6 - 0.6 * s)
    img.rect(7, 33, 18, 1, cl)
    img.rect(8, 32, 16, 1, water)
    for n, x in enumerate((9, 11, 14, 17, 20, 22)):
        if (n + i) % 3:
            img.put(x, 32, foam)
        if (n + i) % 5 == 0:
            img.put(x + 1, 31, foam)
    for x in (12 + s, 17 + s):                            # hands go under
        img.rect(x, 31, 3, 1, b.skin)
    img.rect(7, 34, 18, 2, c)
    img.rect(8, 36, 16, 1, c)
    img.vl(23, 34, 3, cd)
    img.hl(9, 37, 14, cd)
    return img


ACTS = {f.__name__: f for f in (phone, read, eat, guitar, dance, lift, floor, lie, towel, play, wash)}


def draw(b, anim: str, d: str, i: int, n: int) -> Img:
    img = rig.rim(b, rig.trim(ACTS[anim](b, d, i).settle(2)))
    img.outline()
    return img
