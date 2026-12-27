"""The three that go on changing: runner, wailer, breaker. Each has to be known by its outline alone.

runner   long legs, the trunk almost level, the head far in front, the arms trailing behind
wailer   a narrow bell of cloth and hair, both hands at the throat; the head falls back when it screams
breaker  as wide as its cell, one shoulder above the head, in what is left of a mascot suit

Joints here are meant for the wearer itself (`raw`), not for the standard build.
"""
from __future__ import annotations

import copy
import math

import chars_acts as acts
import people_rig as rig
from people_cast import FAIR, cut, trio
from people_heads import FACES
from people_rig import BASE, SICK_SKIN, Body, Canvas, arm, aside, face, head, rnd, stand, torso
from px import Img, lerp_c, rgb, shade  # noqa: F401

EYE = {"e": "#eaf6d8", "m": "#4a2c38", "M": "#1f1626"}


def ill(b: Body) -> Body:
    b.sick, b.keep = True, 1.0
    return b


def step(p: float, s: float, lift: float):
    """Where a foot is in the stride: forwards of the hip, above the ground."""
    from chars import gait
    return gait(p, s, lift)


def knee(hip, foot, size: float, bend: float = 1.0):
    """Joint between two bones of the same length; bend > 0 = the knee points to the right."""
    dx, dy = foot[0] - hip[0], foot[1] - hip[1]
    d = max(0.1, math.hypot(dx, dy))
    h = math.sqrt(max(0.0, (size / 2) ** 2 - (d / 2) ** 2))
    return hip[0] + dx / 2 + dy / d * h * bend, hip[1] + dy / 2 - dx / d * h * bend


def facing(b, d, hip, up=(0, 0), wide=0, neck=None, left=(), right=(), deg=0.0, bow=0, rows=None, arms="over", slant=0.0, hand=0) -> Img:
    """Front or back view from joints. arms: over the head, under it, or behind the body."""
    img = Canvas()
    back = d == "u"
    stand(img, b, hip, up, wide)
    nx, ny = neck or (16 + aside(b, d), hip - b.th + b.sink[0])
    rows = rows or face(b, d, bow)

    def limbs():
        for pts in (left, right):
            if pts:
                arm(img, b, pts, True, False, hand)
    if arms == "behind":
        limbs()
    if back and arms == "far":                             # leaning away: the head is beyond the shoulders
        head(img, b, rows, nx, ny, deg)
    torso(img, b, d, hip, slant)
    if arms == "under":
        limbs()
    if not (back and arms == "far"):
        head(img, b, rows, nx, ny, deg)
    if arms in ("over", "far"):
        limbs()
    return img


def other(pts, dy=0.0):
    return [(32 - x, y + dy) for x, y in pts]


# --------------------------------------------------------------------------
# Runner
# --------------------------------------------------------------------------
RUN = ill(Body("runner", FACES["runner"], cut(
    ["..TSST..", "sTTSSTTs", "sTLTTTTs", ".TTTTTt.", ".TWWWWt.", ".TWWKWt.", ".TWWKKt.", ".TTTTTt.", ".tTsTTt.", "..TssTt.", "..t.sT.."],
    ["..TSST..", "sTTSsTTs", "SsTTTTss", ".LTTTTt.", ".TWWWWt.", ".TWKWKt.", ".TWWWWt.", ".TTTTTt.", ".tTTTTt.", "..TTTtt.", "..t.TT.."],
    ["..TTS.", ".STTTS", "sSTLTT", "TTTTTT", "TTTTTT", "TTTTTt", "TTTTTt", "tTTTTt", "tTTTtt", ".TTtt.", ".t.t.."], (4, 11), (3, 11)),
    SICK_SKIN, "#33303a", {**trio("TtL", "#b23248"), "W": "#dcd6c8", "K": "#2b2433"},
    "#d2cdc4", "#b99a3e", SICK_SKIN[0], accents={**EYE, "W": "#dcd6c8", "w": "#a49c94"}, tw=8, th=11, sw=6, leg=12, aw=2, lw=3, arm=1.35, shorts=4, sl=0,
    crown=4, low=(3, 2), stride=1.1))


def seventh() -> Body:
    """Number seven of the sports day, the evening after: the runner in the yellow vest, the bib still legible."""
    b = copy.copy(RUN)
    b.name = "seven"
    b.cut = cut(
        ["..TSST..", "sTTSSTTs", "sWWWWWWs", ".WKKKWt.", ".WWWKWt.", ".WWKWWt.", ".WWKWst.", ".TTTTTt.", ".tTsTTt.", "..TssTt.", "..t.sT.."],
        ["..TSST..", "sTTSsTTs", "SWWWWWWs", ".WKKKWt.", ".WWWKWt.", ".WWKWWt.", ".WWKWWt.", ".TTTTTt.", ".tTTTTt.", "..TTTtt.", "..t.TT.."],
        ["..TTS.", ".STTTS", "sSTLTT", "TTTWWT", "TTTWWT", "TTTWWt", "TTTTTt", "tTTTTt", "tTTTtt", ".TTtt.", ".t.t.."], (4, 11), (3, 11))
    b.okey = {**b.okey, **trio("TtL", "#d9a02c"), "W": rgb("#ece6d4"), "K": rgb("#1f1822")}
    b.spots = False
    return b


SEVEN = seventh()


def runner(a: str, d: str, i: int, n: int, b: Body = RUN) -> Img:
    p = i / n
    opened = "open" if a in ("run", "lunge", "alert", "windup") else ""
    if a in ("wail", "stagger", "bang", "down", "rise", "feed", "knock"):
        if a == "rise" and i == n - 1:
            return runner("idle", "r", 0, 6, b)
        if a == "wail":
            a, n = "idle", 6
        else:
            return rig.frame(b, a, d, i, n)
    sway = (0, 1, 1, 0, -1, -1)[i % 6]
    if d == "r":
        if a == "idle":                                    # never quite still: the trunk hangs between the knees, the arms dangle
            y = 27.5 + (i in (2, 5)) * 0.8
            hip = (11, y)
            return rig.side(b, hip, 58 + sway * 2, 24 + sway * 4, [(16 + sway * .5, 28), (12.5 + sway, 33.5)], [(19 + sway * .5, 28.5), (17 + sway, 34)],
                            [knee(hip, (14, 37), 12.5), (14, 38)], [knee(hip, (8, 37), 12.5), (8, 38)], raw=True, neck=(0.5, 0.5))
        if a in ("walk", "run"):
            fast = a == "run"
            y = (27 if fast else 27.5) + (0, .6, 0, -.6)[i % 4] * (1.5 if fast else 1)
            hip = (11.5, y)
            legs = []
            for q in (p, p + 0.5):
                fx, up = step(q, 9.5 if fast else 6.0, 6.5 if fast else 3.0)
                foot = (min(27, 12.5 + fx), 38 - up)
                legs.append([knee(hip, foot, 13), foot])
            s = math.cos(p * math.tau)
            if fast:                                       # like streamers behind him
                near, far = [(11, 20 + s), (3.5, 18.5 + 2.5 * s)], [(12, 18 - s), (4.5, 15 - 2 * s)]
            else:
                near, far = [(13 - s, 25.5), (7.5 - 2 * s, 28.5 + s)], [(14.5 + s, 26), (10 + 2 * s, 30 - s)]
            toe = ["toe" if q[-1][1] < 36.5 else "flat" for q in legs]
            return rig.side(b, hip, (70 if fast else 62), (36 if fast else 26) + 3 * s, near, far, legs[0], legs[1], tuple(toe), raw=True,
                            rows=face(b, "r", 0, "", opened), neck=(0.5, 0.5))
        if a == "alert":                                   # the head snaps up, the body does not follow
            hip = (11, 27.5 + (i == 0))
            return rig.side(b, hip, (62, 52, 58)[i], (40, -18, -4)[i], [(13, 27), (9.5, 32 - i)], [(16, 28), (13, 33 - i)],
                            [knee(hip, (15, 37), 12.5), (15, 38)], [knee(hip, (7, 37), 12.5), (7, 38)], raw=True, rows=face(b, "r", 0, "", opened))
        if a == "windup":                                  # down like a sprinter in the blocks
            hip = (10 - i, (27, 28.5, 29)[i])
            return rig.side(b, hip, (66, 80, 88)[i], (30, 34, 36)[i], [(15, 31 + i), (15 - i, 37)], [(18, 31 + i), (19, 37)],
                            [knee(hip, (14, 37), 13), (14, 38)], [knee(hip, (4, 37), 13), (4, 38)], ("flat", "toe"), raw=True, rows=face(b, "r", 0, "", opened))
        if a == "lunge":                                   # flat through the air
            hip = [(9, 28), (8, 28), (9, 31)][i]
            return rig.side(b, hip, (68, 78, 74)[i], (20, 24, 40)[i], [[(21, 21), (27, 19)], [(23, 26), (27.5, 25)], [(22, 32), (26, 37)]][i],
                            [[(21, 18), (26, 14)], [(23, 22), (27.5, 20)], [(24, 31), (27.5, 36)]][i],
                            [[(15, 32), (18, 38)], [(12, 33), (7, 36)], [(14, 34), (12, 38)]][i], [[(6, 33), (4, 37)], [(5, 31), (4, 34)], [(6, 35), (4, 37.5)]][i],
                            (("flat", "toe"), ("toe", "up"), ("flat", "toe"))[i], raw=True, rows=face(b, "r", 0, "", opened), hand=4)
        # pant: hands on the knees, the back goes up and down, nothing else
        breath = (0, 1, 2, 1)[i]
        hip = (10, 27.5)
        k = (17.5, 31.5)
        return rig.side(b, hip, 74 + breath * 4, 78 + breath * 5, [(19.5, 27 + breath * .5), (17.5, 31.5)], [(21, 27 + breath * .5), (19.5, 32)],
                        [k, (14.5, 38)], [(17, 33), (12, 38)], raw=True, neck=(0, 1), rows=face(b, "r", 0, "shut"), hand=3)
    back = d == "u"
    hip = 26
    if a == "idle":
        dip = 6 + (i in (2, 5))
        l = [(12.5, 18), (7, 23 + (sway > 0)), (7.5 + sway * .6, 31)]
        r = other([(12.5, 18), (7, 23 + (sway < 0)), (7.5 - sway * .6, 31)])
        if back:
            return facing(b, d, hip, (0, 0), 1, (16 + sway, 15 + 4), l, r, arms="far")
        return facing(b, d, hip, (0, 0), 1, (16 + sway, 15 + dip), l, r, deg=sway * 5, arms="behind")
    if a in ("walk", "run"):
        fast = a == "run"
        ups = []
        for q in (p, p + 0.5):
            fx, up = step(q, 6, 4 if fast else 2)
            ups.append(max(0.0, up * 0.9 + max(0.0, -fx / 6 * (-1 if back else 1)) * (2.4 if fast else 1.2)))
        s = math.cos(p * math.tau)
        y = hip + (i % 4 in (0, 1)) * (1 if not fast else 2)
        if back:                                           # trailing arms come towards whoever looks
            l, r = ([(12.5, y - 7), (6, y - 4 + s), (3.5, y + 3 + s)], other([(12.5, y - 7), (6, y - 4 - s), (3.5, y + 3 - s)])) if fast else \
                   ([(12.5, y - 7), (7.5, y - 3), (6.5, y + 5 + s)], other([(12.5, y - 7), (7.5, y - 3), (6.5, y + 5 - s)]))
            return facing(b, d, y, tuple(ups), 1, (16, y - 11 + (7 if fast else 4)), l, r, arms="far")
        l, r = ([(12.5, y - 7), (6, y - 10 + s), (3, y - 17 + 1.5 * s)], other([(12.5, y - 7), (6, y - 10 - s), (3, y - 17 - 1.5 * s)])) if fast else \
               ([(12.5, y - 7), (6.5, y - 6 + s), (4, y - 1 + s)], other([(12.5, y - 7), (6.5, y - 6 - s), (4, y - 1 - s)]))
        return facing(b, d, y, tuple(ups), 1, (16 + (0, 0, 1, 1, 0, 0, -1, -1)[i], y - 11 + (9 if fast else 7)), l, r, arms="behind",
                      rows=face(b, d, 0, "", opened))
    if a == "alert":
        up = (2, -3, -1)[i]
        l = [(12.5, 18), (7, 23), (6, 30 - 2 * i)]
        return facing(b, d, hip, (0, 0), 1, (16 + (0, -1, 1)[i], 15 + (4 if back else 5) + up), l, other(l), arms="far" if back else "behind",
                      deg=(0, -14, 8)[i], rows=face(b, d, 0, "", opened))
    if a == "windup":
        low = (1, 3, 4)[i]
        l = [(12, 19 + low), (7, 26 + low), (8.5, 35)]
        return facing(b, d, hip + low, (0, 1.5), 2, (16, 15 + low + (5 if back else 9)), l, other(l), arms="far" if back else "behind", rows=face(b, d, 0, "", opened))
    if a == "lunge":
        if back:
            l = [(12.5, 18), (8, 10), (9.5, (5, 3, 6)[i])]
            return facing(b, d, hip, (0, 3 if i < 2 else 1), 1, (16, 15 + (4, 3, 5)[i]), l, other(l), arms="behind", hand=3)
        y = hip + (0, 2, 4)[i]
        l = [[(12, 20), (6, 21), (4, 15)], [(12, 23), (7, 28), (10, 34)], [(12, 25), (8, 31), (12, 36)]][i]
        return facing(b, d, y, (2, 0), 1, (16, 15 + (7, 10, 13)[i]), l, other(l), arms="over", hand=(3, 5, 4)[i], rows=face(b, d, 0, "", opened))
    breath = (0, 1, 2, 1)[i]                               # pant
    if back:
        l = [(12.5, 18 + breath), (8.5, 24), (11, 30.5)]
        return facing(b, d, hip, (0, 0), 1, (16, 15 + 9 + breath), l, other(l), arms="far")
    l = [(12, 20 + breath), (7, 25 + breath * .5), (11, 31.5)]
    return facing(b, d, hip, (0, 0), 1, (16, 15 + 12 + breath), l, other(l), arms="behind", bow=3)


# --------------------------------------------------------------------------
# Wailer
# --------------------------------------------------------------------------
ROBE = "#aeb0c4"
WAIL = ill(Body("wailer", FACES["wailer"], cut(
    [".RrRRrR.", "TTRRRRTt", "TLTRRTTt", "TLTTTTTt", "TTTTTTTt", "TTtTTtTt", "tTTTTTtt", ".rrrrrr."],
    [".RRRRRR.", "TTRRRRTt", "TLTRRTTt", "TLTTTTTt", "TTTtTTTt", "TTTtTTTt", "tTTtTTtt", ".rrrrrr."],
    [".RRRR.", "TTTRRR", "TLTTRR", "TLTTTT", "TTTTTT", "TTTTTt", "tTTTtt", ".rrrr."], (4, 8), (3, 8)),
    SICK_SKIN, "#2c2a38", {**trio("TtL", ROBE), "R": "#6e2f44", "r": "#4c1d2c"},
    SICK_SKIN[1], "#2b2433", ROBE, accents=EYE, tw=8, th=8, sw=6, leg=11, aw=3, lw=3, arm=0.95, sl=6, skirt=(ROBE, 10, 7), low=(1, 0), headw=16, hunch=1))
UP = {"heads": FACES["wail"]}


def robe(img: Img, b, hip: int, x: float, sway: float, wide: float, lean: float = 0.0, slope: float = 0.0) -> None:
    """Cloth down to the ground: no feet, only a hem that drags."""
    c, cd = b.skirt[0], b.skirt[1]
    deep, dirt = shade(cd, -0.25), lerp_c(cd, rgb("#2b2433"), 0.45)
    n = BASE - hip
    for j in range(n):
        t = (j + 1) / n
        w = b.tw / 2 + (wide - b.tw / 2) * math.sqrt(t)
        mid = x + lean * (1 - t) + sway * t * t
        a, z = rnd(mid - w + slope * t), rnd(mid + w)
        ragged = j == n - 1
        for px in range(a, z):
            col = cd if px >= z - 2 or px == a else c
            if (px - rnd(mid)) % 4 == (1 if j > 2 else 9) and j > 2:
                col = cd
            if j >= n - 3 and (px * 7 + j) % 5 < 2 + (j == n - 1):
                col = dirt
            if ragged and (px * 5 + 3) % 7 == 0:
                continue
            img.put(px, hip + j, col)
        img.put(z - 1, hip + j, deep)


def lock(img: Img, b, pts, w: int) -> None:
    acts.limb(img, pts, w, [(99, b.key["H"], b.key["h"])])


def wailer(a: str, d: str, i: int, n: int) -> Img:
    b, p = WAIL, i / n
    if a == "rise" and i == n - 1:
        return wailer("idle", "r", 0, 6)
    if a in ("pant", "stagger", "bang", "down", "rise", "feed", "knock", "windup", "lunge"):
        if a == "pant":
            a, n = "idle", 6
        else:
            return rig.frame(b, a, d, i, n)
    sway = (0, 1, 1, 0, -1, -1)[i % 6] if a == "idle" else math.sin(p * math.tau)
    img = Canvas()
    if a == "wail":
        q = rig.copy.copy(b)
        q.heads = FACES["wail"]
        full = (0, 1, 1, 1)[i]
        shake = (0, 1, -1, 0)[i]
        if d == "r":
            hip, ta, ha = 26, -8 - 6 * full, (-34, -58, -64, -54)[i]
            robe(img, b, hip, 16, -1, 7.5, 0, -2)
            nx, ny = 16 + math.sin(math.radians(ta)) * 8, hip - math.cos(math.radians(ta)) * 8
            fx = nx - (4.5, 7, 7.5, 7)[i]                  # the hair falls straight down from the back of the head
            lock(img, b, [(fx - 1, ny - 3), (fx - 1.5 + shake * .5, ny + 13)], 4)
            lock(img, b, [(fx + 2, ny - 2), (fx + 2 + shake * .5, ny + 9)], 4)
            arm(img, b, [(nx + 1, ny + 3), (nx + 6, ny + 7), (nx + 4.5, ny + 1)], False)
            rig.lay(img, rig.turned(rig.wear(b, b.cut, "r"), ta), 16, hip)
            head(img, q, FACES["wail"]["r"], nx + 0.5, ny + 0.5, ha + shake * 3)
            arm(img, b, [(nx, ny + 3), (nx + 4.5, ny + 9), (nx + 3.5, ny + 2)], True)
            return img
        hip = 26
        robe(img, b, hip, 16, 0, 8)
        ny = hip - 8 - full
        if d == "u":
            for pts in ([(12.5, hip - 5), (7.5 - full, hip - 1), (11, ny + 2)], [(19.5, hip - 5), (24.5 + full, hip - 1), (21, ny + 2)]):
                arm(img, b, pts)
            torso(img, b, d, hip)
            head(img, q, FACES["wail"]["u"], 16 + shake, ny, 0)
            return img
        torso(img, b, d, hip)
        rows = list(FACES["wail"]["d"])
        if not full:                                       # drawing breath: the mouth is only opening
            rows[8], rows[9], rows[13] = rows[8].replace("MMMMMM", "SSSSSS"), rows[9].replace("MMMMMMMM", "SSMMMMSS"), rows[13].replace("MMMM", "SSSS")
        head(img, q, rows, 16 + shake, ny, 0)
        for pts in ([(12.5, hip - 4), (8 - full, hip + 1), (13, hip - 5)], [(19.5, hip - 4), (24 + full, hip + 1), (19, hip - 5)]):
            arm(img, b, pts)
        return img
    fast = a == "run"
    hx, dip = sway, 0
    if a == "alert":
        hx, dip = (0, -1, 1)[i], (1, -3, -2)[i]
    if a in ("walk", "run"):
        dip = (0, 0, 1, 1, 0, 0, 1, 1)[i] * (1 if not fast else 0)
    hip = 28 if not fast else 29
    drag = math.sin(p * math.tau) * (1.2 if a == "walk" else 2 if fast else 0.4)
    if d == "r":
        ta = 34 if a != "alert" else (36, 16, 22)[i]
        ha = (30 if not fast else 16) + sway * 3 if a != "alert" else (40, -6, 6)[i]
        robe(img, b, hip, 14.5, drag - (4 if fast else 2.5), 6.5, 0, -1.5 if not fast else -4)
        nx, ny = 14.5 + math.sin(math.radians(ta)) * 8 + 0.5, hip - math.cos(math.radians(ta)) * 8 + 0.8
        arm(img, b, [(nx - 1, ny + 3), (nx + 3, ny + 8), (nx + 3.5, ny + 1.5)], False)
        rig.lay(img, rig.turned(rig.wear(b, b.cut, "r"), ta), 14.5, hip)
        ny += dip * .5
        head(img, b, face(b, "r"), nx + hx * .3, ny, ha)
        back = -5 if a != "alert" or i == 0 else -7
        lag = 5 if fast else 0
        lock(img, b, [(nx + back, ny - 5), (nx + back - 1.5 - drag - lag, ny + 11 - lag * .5)], 5)
        if a != "alert" or i == 0:                         # what hangs over the face
            lock(img, b, [(nx + 7, ny - 3), (nx + 6.5 - drag * .7 - lag * .4, ny + 7)], 2)
        arm(img, b, [(nx - 2.5, ny + 3.5), (nx + 0.5, ny + 9), (nx + 2.5, ny + 2)], True)
        return img
    robe(img, b, hip, 16, drag, 7.5)
    ny = hip - 8 + 2 + dip
    back = d == "u"
    up = dip < 0
    l = [(12.5, hip - 4.5), (9 - fast, hip + 1), (13.5, hip - 4 + dip * .4)]
    if back:
        arm(img, b, l)
        arm(img, b, other(l))
        torso(img, b, d, hip)
        head(img, b, face(b, d), 16 + hx, ny)
        return img
    torso(img, b, d, hip)
    head(img, b, face(b, d), 16 + hx, ny, 0 if not up else -6 * hx)
    arm(img, b, l)
    arm(img, b, other(l))
    return img


# --------------------------------------------------------------------------
# Breaker
# --------------------------------------------------------------------------
_D = [
    "...FFFF...................",
    "..FFOOFF..................",
    "..FOOOOFFFF...............",
    "..FFOOFFlFFFFF............",
    ".FFFFFFNFFFFFFFf..........",
    ".FFFlFFNNFFFNFFFf.....FFf.",
    "FFFlFFFFNFFFNNFFFfffFFFFFf",
    "FFlFFFFFFFFFFNFFFFFFFFFFFf",
    "FFFFNFFFFCCCCCCCCCFFFFNNFf",
    "FFNNFFFFCCCCCCCCCCCFFFFNNf",
    "FFFNFFFCCCCcCCCCCCCcFFFFFf",
    ".FFFFFFCCCcXXcCCCCCCcFFFf.",
    ".FFFFFCCCcXSSXcCCCCCCFFNf.",
    ".FFFNFCCCXSSSsXCCCCCcFFNf.",
    ".FFNNFCCCcXSSsXcCCCCcFFFf.",
    ".FFFFFCCCCcXXXccCCCCcFFff.",
    "..FFFFFCCCCCcCCCCCCcFFFf..",
    "..fFFFFFCCCCCCCCCCcFFFff..",
    "...fFFFFFFccccccFFFFFff...",
    "....ffFFFFFFFFFFFFFfff....",
]
_U = [
    "...................FFFF...",
    "..................FFFFFF..",
    "...............FFFFFFFFF..",
    "............FFFFFlFFFFFf..",
    "..........FFFFFlFFFFFFFFf.",
    ".FFf.....FFFFNFFFNNFFFFFf.",
    "FFFFFfffFFFFNNFFFNFFFFFFff",
    "FFlFFFFFFFFFNFFFFFFNNFFFff",
    "FlFNNFFFFFFXXFFFFFFFNFFFff",
    "FFNNFFFNFFFXXXFFNFFFFNFFff",
    "FFFFFFNNFFXSSXFFNNFFFFFFff",
    ".FFFFFNFFFXSSsXFFNFFFNFff.",
    ".FFNFFFFFFXSSsXFFFFFNNFff.",
    ".FFNNFFPPPPXSXFFFFFFNFFff.",
    ".FFFNFFPBPPXXFFFFNFFFFFff.",
    ".FFFFFFPPBPFKFFFNNFFFFfff.",
    "..FFFFFPPPPFKFFFNFFFFfff..",
    "..fFFNNFFFFFKFFFFFFFffff..",
    "...fFFNFFFFFKFFFFFfffff...",
    "....ffFFFFFFFFFFFffff.....",
]
_R = [
    "......FFFF............",
    ".....FFOOFF...........",
    ".....FOOOOFF..........",
    "....FFFOOFFlFF........",
    "...FFFFFFFNFFFFf......",
    "..FFFlFFNFFNFFFFf.....",
    ".FFFlFFFNNFFNFFFFf....",
    ".FFlFFFFFNFFNNFFFFf...",
    "FFFFFNFFFFFFFNFFFFCC..",
    "FFFFNNFFFFFFFFFFFCCCC.",
    "FFNFFFFNFFFFFFFFCCCCC.",
    "FNNFFFFNNFFFFFFFCCCCCc",
    "FFNFFFFFNFFFFFFFCCXXCc",
    "FFFFFNFFFFFFFFFFCXSSXc",
    ".FFFNNFFFNFFFFFFCXSsXc",
    ".FFFFNFFFNNFFFFFCCXXcc",
    ".fFFFFFFFFNFFFFFCCCCc.",
    "..fFFFFFFFFFFFFFFCCcc.",
    "...ffFFFFFFFFFFFFFff..",
    ".....ffffFFFFFffff....",
]


def ripped(rows, rip, col):
    """The belly cloth without its hole, then a jagged rip: (columns from `col`, pixels) from the chest down."""
    out = [r[:col] + r[col:col + 9].translate(str.maketrans("cXSs", "CCCC")) + r[col + 9:] for r in rows]
    for y, x, bits in rip:
        out[y] = out[y][:col + x] + bits + out[y][col + x + len(bits):]
    return out


_D = ripped(_D, [(9, 1, "X"), (10, 1, "XX"), (11, 2, "XX"), (12, 2, "XsX"), (13, 3, "XSX"), (14, 3, "XSsX"), (15, 4, "XXSXX"), (16, 6, "XX")], 8)
_R = ripped(_R, [(11, 1, "X"), (12, 1, "XX"), (13, 2, "XX"), (14, 2, "XX"), (15, 3, "X")], 16)
_WET = rgb("#4a4a52")
_FUR = {k: lerp_c(rgb(v) if isinstance(v, str) else v, _WET, 0.24) for k, v in {**trio("Ffl", "#d29338"), "C": "#e2d2b0", "c": "#b39878", "N": "#7c4528", "O": "#c97a6e",
                                                                              "P": "#4d79a2", "B": "#b6d3d6", "K": "#5a3a24"}.items()}
BREAK = ill(Body("breaker", FACES["breaker"], cut(_D, _U, _R, (13, 20), (10, 20)), SICK_SKIN, "#33303a", {**_FUR, "X": "#2b2433"}, _FUR["f"], SICK_SKIN[1], _FUR["F"],
                 accents=EYE, tw=20, th=15, sw=16, leg=8, aw=6, lw=7, arm=1.45, hand=6, sl=5, stride=0.85, headw=12, spots=False, low=(2, 2), nod=0.7,
                 sink=(5, 3, 6), shrug=4))


def breaker(a: str, d: str, i: int, n: int) -> Img:
    from chars import pose
    b, p = BREAK, i / n
    if a == "rise" and i == n - 1:
        return breaker("idle", "r", 0, 6)
    if a in ("wail", "pant"):
        a, n = "idle", 6
    s = math.sin(p * math.tau)
    if a in ("bang", "lunge", "windup") and d == "r":      # the high shoulder goes first
        k = {"bang": (0, 2, 3, 1), "windup": (0, 0, 0), "lunge": (1, 2, 3)}[a][i]
        ta, hip = {"bang": ((-10, 14), (30, 17), (24, 16), (8, 15)), "windup": ((-4, 15), (-10, 14), (-14, 13)), "lunge": ((22, 14), (38, 14), (30, 15))}[a][i]
        reach = [[(10, 24), (8, 32)], [(18, 24), (24, 30)], [(22, 25), (27, 28)], [(20, 25), (26, 26)]][k]
        lead = {"bang": 0, "windup": 1, "lunge": 1}[a]
        far = [(21, 25), (26, 30)] if k else [(20, 25), (25, 31)]
        if lead and a == "windup":                         # both fists go up over the head
            reach, far = [[(16, 24), (22, 22)], [(17, 18), (22, 11)], [(15, 16), (19, 7)]][i], [[(21, 25), (26, 24)], [(23, 20), (27, 14)], [(22, 17), (25, 9)]][i]
        if lead and a == "lunge":
            reach, far = [[(22, 17), (28, 17)], [(25, 22), (28.5, 30)], [(24, 28), (28, 34)]][i], [[(23, 19), (28, 22)], [(26, 24), (28.5, 33)], [(25, 30), (28, 35)]][i]
        hy = 30 + (a == "lunge") * i * 0.7
        return rig.side(b, (hip, hy), ta, ta * 0.3 + (12 if a != "windup" else -14), reach, far, [(hip + 4, 34), (hip + 4, 38)], [(hip - 4, 34), (hip - 6 - 2 * (k > 1), 38)],
                        ("flat", "toe" if k > 1 else "flat"), raw=True, rows=face(b, "r", 0, "", "open"))
    if a in ("bang", "windup", "lunge"):
        hip, back = 30, d == "u"
        beat_ = {"bang": (0, 2, 3, 1), "windup": (1, 0, 0), "lunge": (0, 2, 3)}[a][i]
        far = [[(24, 16), (27, 8)], [(25, 18), (26, 12)], [(23, 15), (21, 8)], [(24, 17), (22, 12)]][beat_]
        near = [[(24, 26), (22, 31)], [(26, 24), (27, 18)], [(23, 30), (21, 36)], [(23, 31), (20, 34)]][beat_] if a != "windup" else [[(27, 22), (27, 14)], [(26, 16), (26, 8)], [(25, 14), (24, 5)]][i]
        dip = (0, 0, 1, 1)[beat_]
        if back:
            r = [(24, 19), *far]
            l = other([(24, 22), *[(x, y + 3) for x, y in far]])
            return facing(b, d, hip, (0, 0), 0, (16 + aside(b, d), 20 + dip), l, r, arms="behind")
        l = other([(24, 19), *near])
        r = [(24, 23), *[(x, min(36, y + 2)) for x, y in near]]
        return facing(b, d, hip + dip, (0, 0), 0, (16 + aside(b, d), 20 + dip), l, r, arms="over", rows=face(b, d, 0, "", "open"))
    if a in rig.STRUCK:
        return rig.frame(b, a, d, i, n)
    P = pose(a, i, n, True)
    P["tilt"] = 0
    if a in ("idle", "walk", "run"):
        P["arms"] = "hang"
        P["lean"] = {"idle": 1, "walk": 2, "run": 4}[a]
        P["bob"] = {"idle": (0, 0, 1, 1, 1, 0), "walk": (1, 1, 0, 0, 1, 1, 0, 0), "run": (1, 0, 0, 1, 1, 0, 0, 1)}[a][i]
        P["hx"], P["sw"] = 0, s * (1.6 if a != "idle" else 0.3)
        if a != "idle":                                    # the whole trunk swings from leg to leg
            P["hx"] = rnd(s)
    if a == "run" and d == "r":
        hip = (13, 30 + P["bob"] * .7)
        legs = []
        for q in (p, p + 0.5):
            fx, up = step(q, 6.5, 3)
            foot = (hip[0] + 1 + fx, 38 - up)
            legs.append([knee(hip, foot, 8.5), foot])
        return rig.side(b, hip, 32 + 3 * s, 22, [(20, 29 + s), (22 + 2 * s, 34)], [(24, 28 - s), (27 - 2 * s, 33)], legs[0], legs[1], raw=True, rows=face(b, "r", 0, "", "open"))
    return rig.puppet(b, P, d)


def finished(draw):
    def one(a, d, i, n):
        img = draw(a, d, i, n).settle()
        img.outline()
        return img
    return one


MUTANTS = {"runner": finished(runner), "seven": finished(lambda a, d, i, n: runner(a, d, i, n, SEVEN)), "wailer": finished(wailer), "breaker": finished(breaker)}
