"""The anniversary: what stands on the campus because of it, and the keys of map.json the game needs for that day (CONTRACT 9.2).

Imported by campusdress.py when everything else has its place. Tiles, like there: x = middle, y = foot line.
  keys()   cars, ext, burn, fair_stand, fair_paths. x, y of cars and burn = middle of the foot line, as for a prop.
Posts are wishes: settle() moves each to the nearest free spot that is far enough from things, doors, anchors and other people,
and what finds none is listed in LOST.
"""
from __future__ import annotations

import math
import sys

import numpy as np

import fair_out  # noqa: F401  campuscheck.py asks px.py for the folder after this
from px import rng

D = sys.modules["campusdress"]
C, T = D.C, D.T
OLD = (C.M.W * T, C.M.H * T)
CANOPY = ("booth_tent_a", "booth_tent_b", "food_stall", "drink_stall", "game_stall", "craft_stall")
BOARD = {"food_stall": 34, "drink_stall": 34, "game_stall": 34, "craft_stall": 34, "food_truck": 38}        # px, middle of the empty board over the foot
WORDS = {"food_stall": iter("炒泡麵 臭豆腐 蔥油餅 章魚燒 烤玉米 地瓜球 雞蛋糕 蚵仔煎 鹽酥雞 車輪餅 滷味 麵線".split()),
         "drink_stall": iter("檸檬汁 冬瓜茶 青草茶 珍奶 楊桃汁 仙草冰 甘蔗汁 豆花 紅茶冰 酸梅湯 木瓜汁 運動水".split()),
         "game_stall": iter("套圈圈 射氣球 撈金魚 夾彈珠 賓果 打地鼠 丟教授 猜拳王".split()),
         "craft_stall": iter("魔術社 資訊社 求歐趴 捐發票 圍棋社 象棋社 寫情書 系學會 合唱團 算命社 二手衣 認養貓 問退選".split()),
         "food_truck": iter("炸雞排 紅豆餅 熱狗".split())}
LOST: list[str] = []


def near_way(x: float, y: float, bw: int, bh: int, gap: float = 30.0) -> str:
    """New solid things stay two cells away from doors, stairs and named places, more than campusdress asks for."""
    a = (x * T - bw / 2, y * T - bh, x * T + bw / 2, y * T)
    far = lambda q: math.hypot(max(q[0] - a[2], a[0] - q[2], 0), max(q[1] - a[3], a[1] - q[3], 0))
    for d in C.DOORS:
        r = (d["x"] * T, d["y"] * T, (d["x"] + (d["size"] if d["axis"] == "h" else 1)) * T, (d["y"] + (3 if d["axis"] == "h" else d["size"])) * T)
        if far(r) < gap:
            return "door " + d["id"]
    for k, (px, py) in C.ANCHORS.items():
        if not k.startswith("cut_") and far((px, py, px, py)) < (40 if k in SIX else gap):
            return "anchor " + k
    for s in C.STAIRS:
        for e in ("a", "b"):
            if far((s[e][0], s[e][1], s[e][0], s[e][1])) < gap + 8:
                return "stairs " + s["id"]
    return ""


SIX = ("crash", "pram", "suit_hide", "suit_door", "suit_seat", "baby_bed")


def put(name: str, x: float, y: float, **kw) -> bool:
    bw, bh, _ = D.FOOT[name]
    why = "the old quad" if x * T < OLD[0] and y * T < OLD[1] else near_way(x, y, bw, bh)
    if why:
        D.CLASHES.append(f"{name} at ({x}, {y}): {why}")
        return False
    return D.put(name, x, y, **kw)


def loose(name: str, x: float, y: float, **kw) -> None:
    """Without a box: it hangs, or it stands where nobody can walk anyway."""
    C.prop(name, x, y, 0, 0, False, **kw)


def flags(x: float, y: float, n: int = 1, name: str = "bunting_h") -> None:
    """Bamboo poles four tiles apart with bunting between them; the poles are skipped where something stands."""
    for i in range(n + 1):
        D.put("fair_pole", x + i * 4, y, True)
    for i in range(n):
        loose(name, x + 2 + i * 4, y + 0.03)


def across(x: float, y: float, n: int = 3) -> None:
    """A string over the road, away from us, between two poles."""
    if D.put("fair_pole", x, y, True) and D.put("fair_pole", x, y + n * 4, True):
        for i in range(n):
            loose("bunting_v", x, y + 4 * (i + 1) - 0.05)
    else:
        D.CLASHES.append(f"string over the road at x {x}")


def balloons(x: float, y: float, k: int = 0, up: float = 1.9) -> None:
    """Three on the post behind a canopy: only their heads look over it."""
    for i, (dx, dy) in enumerate(((-0.42, 0.0), (0.36, -0.12), (0.0, -0.42))):
        loose("balloon_" + "abc"[(i + k) % 3], x + dx, y - up + dy)


# --------------------------------------------------------------------------
# Main gate and avenue
# --------------------------------------------------------------------------
for _x, _y in ((13.05, 84.6), (16.8, 83.6), (20.8, 82.7), (24.9, 83.6), (11.5, 95.2), (14.4, 95.2), (17.3, 95.2)):
    put("flag_stand", _x, _y)
put("queue_rope", 12.9, 95.1)
put("fair_sign_b", 14.4, 91.7)
# second row: on the green between the palms, looking at the southern lane
_two = iter("food_stall game_stall craft_stall craft_stall food_stall drink_stall craft_stall food_stall game_stall drink_stall".split())
for _i, _x in enumerate((26.0, 33.5, 48.5, 56.0, 78.5, 86.0, 101.0, 108.5, 116.0, 123.5)):
    put(next(_two), _x, 91.0)
for _x in (20.35, 39.4, 61.6, 76.25, 99.1, 113.9, 128.9):
    across(_x, 83.95)
# the southern pavement: parasols, a queue, two games
for _i, _x in enumerate((24.4, 51.0, 57.4, 84.2, 91.0, 109.6, 123.2)):
    put("parasol_" + "ab"[_i % 2], _x, 98.3)
put("ring_toss", 114.0, 98.4)
put("queue_rope", 45.9, 95.9)
for _x, _y, _n in ((52.8, 82.8, "a"), (65.4, 82.8, "b"), (87.6, 82.8, "a"), (111.0, 82.8, "b"), (125.0, 82.8, "a"), (35.9, 90.8, "a"), (103.6, 90.8, "a")):
    put("fair_sign_" + _n, _x, _y)
# lorries of the stalls
put("car_b", 126.6, 94.75)
put("car_a", 131.0, 94.75)
put("car_b", 64.0, 94.75)

# --------------------------------------------------------------------------
# Fronts on the south road
# --------------------------------------------------------------------------
for _n, _x in (("food_stall", 28.2), ("craft_stall", 36.2), ("drink_stall", 52.6), ("game_stall", 62.6), ("craft_stall", 95.2), ("food_stall", 109.2), ("drink_stall", 121.2)):
    put(_n, _x, 121.6)
for _x, _n in ((26.2, 1), (50.6, 1), (60.6, 1), (93.2, 1), (107.2, 1), (119.2, 1)):
    flags(_x, 120.45, _n)

# --------------------------------------------------------------------------
# Forecourt of the sports centre and the stadium: trucks, a corner for games
# --------------------------------------------------------------------------
put("food_truck", 149.6, 46.4)
put("food_truck", 181.8, 46.6)
put("food_truck", 197.8, 46.6)
put("game_stall", 157.0, 46.6)
put("ring_toss", 162.6, 47.2)
put("dart_wall", 166.4, 46.6)
put("drink_stall", 187.6, 46.3)
put("craft_stall", 126.4, 46.2)
put("food_stall", 137.6, 46.2)
put("drink_stall", 101.0, 46.4)
put("craft_stall", 105.2, 46.4)
put("parasol_a", 191.0, 46.4)
put("parasol_b", 153.2, 48.9)
put("parasol_a", 186.6, 49.3)
put("queue_rope", 176.6, 46.0)
D.flo("chalk", 160.9, 47.6, 54, 26)
D.flo("confetti", 146, 45, 44 * T, 4 * T, 260)
for _x0, _n in ((148.0, 5), (178.0, 6)):                    # poles in the hedge of the stadium, where nobody walks
    for _i in range(_n + 1):
        loose("fair_pole", _x0 + _i * 4, 43.9)
    for _i in range(_n):
        loose("bunting_h", _x0 + 2 + _i * 4, 43.92)

# --------------------------------------------------------------------------
# The programme on the main field
# --------------------------------------------------------------------------
put("stand_deck", 176.0, 21.4)
for _x in (171.6, 180.4):
    put("flag_stand", _x, 21.4)
    put("flag_stand", _x + (-1.6 if _x < 176 else 1.6), 21.4)
for _y in (24.7, 26.7, 28.7):
    for _x in (168.8, 173.4, 178.6, 183.6):
        put("audience_chairs", _x, _y)
for _x, _y in ((162.6, 24.0), (165.0, 24.0), (163.8, 25.8)):
    put("stage_drum", _x, _y)
put("booth_tent_b", 189.2, 22.2)
put("drink_stall", 163.0, 20.6)
put("parasol_b", 189.6, 28.0)
put("food_stall", 157.4, 10.4)
put("craft_stall", 194.6, 10.4)
D.flo("confetti", 168, 21, 16 * T, 9 * T, 240)
for _x0, _n in ((154.0, 3), (179.0, 3), (191.0, 2)):
    flags(_x0, 41.3, _n)
flags(163.0, 8.6, 2)
flags(181.0, 8.6, 2)

# --------------------------------------------------------------------------
# Square of the library, car park
# --------------------------------------------------------------------------
put("parasol_a", 141.6, 93.4)
D.flo("bays", 154.1, 110.95, 6, int(2.45 * T), 44)
D.flo("bays", 154.1, 115.9, 6, int(2.45 * T), 44)
for _i, _n in enumerate("vcvd.v"):
    if _n != ".":
        put("car_" + _n, 155.35 + _i * 2.4375, 113.9)
for _i, _n in enumerate("cv.vdc"):
    if _n != ".":
        put("car_" + _n, 155.35 + _i * 2.4375, 118.8)

# --------------------------------------------------------------------------
# The old quad: nothing solid. Bunting on the pillars of the corridor, balloons, and things on the planters between the stalls
# --------------------------------------------------------------------------
for _x in (28.5, 34.5, 47.5, 53.5):
    loose("bunting_w", _x, 14.98)
for _k, _x in enumerate((33.0, 37.0, 45.0, 49.0)):
    balloons(_x + (-1.7 if _k % 2 == 0 else 1.7), 23.9, _k, 2.9)
loose("gas_bottle", 30.5, 23.9)
loose("gas_bottle", 51.5, 23.9)
loose("fair_sign_a", 28.6, 23.92)
loose("fair_sign_b", 54.4, 23.92)
for _x in (34.3, 47.7):
    loose("balloon_" + ("a" if _x < 40 else "c"), _x, 33.95)
for _x in (28.0, 34.0, 40.0, 46.0, 52.0, 58.0):
    loose("flag_stand", _x, 46.9)

# --------------------------------------------------------------------------
# Names of the stalls, ids of what can burn and of the cars
# --------------------------------------------------------------------------
BURN: list[dict] = []
CARS: list[dict] = []
_n = {"stall": 0, "tent": 0}
for _p in C.PROPS:
    _s = _p["s"]
    if _s.startswith("stall") and _s[5:].isdigit() or _s in CANOPY:
        _kind = "stall" if _s.startswith("stall") else "tent"
        _p["id"] = f"{_kind}_{_n[_kind]}"
        _n[_kind] += 1
        BURN.append(dict(id=_p["id"], x=_p["x"], y=_p["y"], w=_p["bw"] or 62, h=_p["bh"] or 14, s=_s))
    if _s in BOARD:
        C.sign(next(WORDS[_s]), _p["x"] / T - (0.75 if _s == "food_truck" else 0), (_p["y"] - BOARD[_s]) / T, False)
        C.SIGNS[-1].update(size=12, painted=False, on=_p.get("id", ""))
for _i, _q in enumerate(q for q in BURN if q["id"].startswith("tent") and int(q["id"][5:]) % 3 != 1):
    balloons(_q["x"] / T + (1.2 if _i % 2 else -1.2), _q["y"] / T, _i, 2.0)
_cars = [p for p in C.PROPS if p["s"].startswith("car_") and p["s"] != "car_crash"]
_cars.sort(key=lambda p: p["y"] >= 28 * T)                 # the two in the east street come first
for _i, _p in enumerate(_cars):
    _p["id"] = f"car_{_i}"
    CARS.append(dict(id=_p["id"], x=_p["x"], y=_p["y"], bw=_p["bw"], bh=_p["bh"], s=_p["s"]))

# Red boxes: on the wall over the first row of floor
EXT: list[dict] = []
for _x, _y in ((22.8, 9.02), (69.5, 17.02), (73.8, 28.02), (38.5, 73.02), (29.3, 145.02), (91.5, 145.02), (91.0, 62.02), (24.4, 113.02), (27.6, 168.02), (78.7, 113.02),
               (128.5, 113.02), (142.6, 145.02), (160.8, 88.02), (81.6, 157.02), (106.0, 33.02), (143.2, 33.02)):
    EXT.append(dict(id=f"ext_{len(EXT)}", x=int(_x * T), y=int(_y * T)))
    loose("ext_box", _x, _y, id=EXT[-1]["id"])


# --------------------------------------------------------------------------
# Where people stand and stroll
# --------------------------------------------------------------------------
def solid_rects() -> np.ndarray:
    out = [(p["x"] - p["bw"] / 2, p["y"] - p["bh"], p["x"] + p["bw"] / 2, p["y"]) for p in C.PROPS if p["bw"] and p["bh"] and not p.get("late")]
    out += [(t["x"] - 15, t["y"] - 7, t["x"] + 15, t["y"] + 7) for t in C.M.TABLES]
    return np.array(out, np.float32)


def afternoon(rects: np.ndarray) -> np.ndarray:
    """Cells one can walk to in the afternoon: only through doors that stand open."""
    g = np.array([[c == C.FREE for c in row] for row in C.grid])
    cy, cx = np.mgrid[0:C.H, 0:C.W] * T + 8
    for x0, y0, x1, y1 in rects:
        g &= np.hypot(np.maximum(np.maximum(x0 - cx, cx - x1), 0), np.maximum(np.maximum(y0 - cy, cy - y1), 0)) >= 5.5
    for d in C.DOORS:
        if not d["open"]:
            x, y, w, h = d["rect"]
            g[int(y // T):int((y + h - 1) // T) + 1, int(x // T):int((x + w - 1) // T) + 1] = False
    seen, todo = np.zeros_like(g), [(int(C.ANCHORS["player_start"][0] // T), int(C.ANCHORS["player_start"][1] // T))]
    seen[todo[0][1], todo[0][0]] = True
    while todo:
        x, y = todo.pop()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < C.W and 0 <= ny < C.GROUND and g[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True
                todo.append((nx, ny))
    return seen


class Floor:
    """Answers whether somebody can stand at a point (px)."""

    def __init__(self) -> None:
        self.rects, self.taken = solid_rects(), []
        self.seen = afternoon(self.rects)
        self.wall = np.array([[c != C.FREE for c in row] for row in C.grid])
        self.away = [(x, y, 40 if k in SIX else 16) for k, (x, y) in C.ANCHORS.items() if not k.startswith("cut_")]
        self.away += [(i["x"], i["y"], 14) for i in C.M.ITEMS] + [(e[0] * T, e[1] * T, 15) for e in C.M.CROWD_STAND + C.CROWD_STAND]
        self.away += [((60.6 + i * 1.6) * T, 31.4 * T, 15) for i in range(2)]
        self.shut = []
        for d in C.DOORS:
            x, y, n = d["x"] * T, d["y"] * T, d["size"] * T
            self.shut.append((x - 4, y - 24, x + n + 4, y + 3 * T + 24) if d["axis"] == "h" else (x - 28, y - 4, x + T + 28, y + n + 4))
        self.shut += [(s[e][0] - 26, s[e][1] - 12, s[e][0] + 26, s[e][1] + 40) for s in C.STAIRS for e in ("a", "b")]

    def solid(self, x: float, y: float) -> float:
        """Distance to the nearest box or wall, px, at most 32."""
        r = self.rects
        d = float(np.hypot(np.maximum(np.maximum(r[:, 0] - x, x - r[:, 2]), 0), np.maximum(np.maximum(r[:, 1] - y, y - r[:, 3]), 0)).min())
        cx, cy = int(x // T), int(y // T)
        for j in range(cy - 2, cy + 3):
            for i in range(cx - 2, cx + 3):
                if not (0 <= i < C.W and 0 <= j < C.H) or self.wall[j, i]:
                    d = min(d, math.hypot(max(i * T - x, x - i * T - T, 0), max(j * T - y, y - j * T - T, 0)))
        return d

    def ok(self, x: float, y: float, gap: float = 14.5, post: bool = True) -> bool:
        i, j = int(x // T), int(y // T)
        if not (0 <= i < C.W and 0 <= j < C.GROUND) or not self.seen[j, i] or C.floor[j][i] == "d":
            return False
        if any(a <= x <= c and b <= y <= d for a, b, c, d in self.shut):
            return False
        if post and any(math.hypot(x - a, y - b) < 15 for a, b in self.taken):
            return False
        if any(math.hypot(x - a, y - b) < r for a, b, r in self.away):
            return False
        if post and (7 * T <= x < 10 * T and 50 * T <= y < 93 * T or 7 * T <= x < 25 * T and 50 * T <= y < 54 * T):
            return False                                   # where they run
        return self.solid(x, y) >= gap

    def settle(self, x: float, y: float, reach: float = 26.0, post: bool = True):
        X, Y = x * T, y * T
        for r in range(0, int(reach), 2):
            n = max(1, int(r * 1.6))
            for k in range(n):
                a = 2 * math.pi * k / n + math.pi / 2
                px, py = round(X + r * math.cos(a)), round(Y + r * math.sin(a))
                if self.ok(px, py, post=post):
                    if post:
                        self.taken.append((px, py))
                    return px, py
        return None


STAND: list[list] = []
UNIT: list[int] = []              # who belongs together: a grown-up and their children
PATHS: list[list] = []


def people() -> None:
    f = Floor()

    def who(x, y, face, kind="any") -> bool:
        q = f.settle(x, y)
        if q is None:
            LOST.append(f"{kind} at ({x:.1f}, {y:.1f})")
            return False
        STAND.append([round(q[0] / T, 3), round(q[1] / T, 3), face, kind])
        UNIT.append(UNIT[-1] if kind == "child" else len(STAND))
        return True

    def family(x, y, face, n: int = 1) -> None:
        """A grown-up and the child beside them, never further apart than two tiles."""
        k = len(STAND)
        if who(x, y, face, "parent"):
            px, py = STAND[k][:2]
            for i in range(n):
                if who(px + (1.0 if i == 0 else -1.0), py + 0.25, face, "child") and math.hypot(STAND[-1][0] - px, STAND[-1][1] - py) > 1.95:
                    f.taken.pop()
                    STAND.pop()
                    UNIT.pop()

    def customers(x, y, i, vendor=True) -> None:
        """In front of a stall whose foot is at (x, y); every stall gets another mixture."""
        if vendor:
            who(x + (2.35 if i % 2 else -2.35), y - 0.1, "d", "vendor")
        k = i % 6
        if k == 0:                                         # a queue that bends
            for a, b, c in ((0.2, 1.5, "u"), (0.5, 2.6, "u"), (1.5, 3.1, "l")):
                who(x + a, y + b, c, "any" if b < 3 else "alumni")
        elif k == 1:
            family(x - 0.6, y + 1.5, "u")
            who(x + 1.6, y + 1.7, "l", "elder")
        elif k == 2:
            who(x - 0.7, y + 1.4, "u")
            who(x + 0.7, y + 1.5, "u")
        elif k == 3:
            who(x + 0.3, y + 1.5, "u", "elder")
            who(x - 1.6, y + 2.2, "r", "alumni")
            who(x - 0.4, y + 2.7, "l")
        elif k == 4:
            family(x + 0.3, y + 1.6, "u", 2)
        else:
            who(x - 1.0, y + 1.5, "u", "athlete")
            who(x + 0.4, y + 1.4, "u")

    # courtyard and stage
    for x, y, d, k in ((30.8, 21.8, "u", "any"), (35.0, 20.2, "d", "alumni"), (28.4, 20.2, "r", "any"), (30.0, 21.0, "l", "any"), (37.6, 17.6, "d", "any"), (38.9, 17.9, "l", "any"),
                       (44.0, 17.6, "u", "press"), (47.6, 17.4, "d", "alumni"), (48.8, 17.7, "l", "elder"), (56.6, 21.6, "l", "any"), (55.4, 22.0, "r", "any"),
                       (54.6, 16.8, "d", "elder"), (26.8, 16.8, "r", "mascot"), (56.8, 16.6, "l", "any"), (42.6, 21.4, "d", "vendor"), (34.0, 17.0, "r", "any")):
        who(x, y, d, k)
    family(33.4, 18.4, "d")
    family(52.0, 21.8, "u")
    family(28.2, 17.6, "r")
    for x, y, d, k in ((26.6, 26.6, "r", "any"), (29.0, 27.0, "l", "any"), (32.2, 26.4, "d", "band"), (50.6, 26.2, "l", "band"), (52.0, 30.0, "l", "press"), (56.0, 29.4, "l", "any"),
                       (57.2, 30.4, "u", "any"), (26.4, 31.0, "r", "any"), (29.4, 31.8, "r", "elder"), (28.0, 33.0, "r", "any"), (53.4, 32.6, "l", "elder")):
        who(x, y, d, k)
    for i, (x, y) in enumerate(((33.0, 35.6), (34.8, 36.6), (37.4, 36.0), (39.2, 36.9), (41.2, 35.8), (43.0, 36.8), (47.0, 36.2), (48.8, 35.5), (50.4, 36.8), (36.2, 37.8), (46.0, 37.9))):
        who(x, y, "u", ("any", "alumni", "any", "elder", "press", "any")[i % 6])
    family(31.2, 36.9, "u")
    family(52.6, 36.2, "u")
    for x, y, d, k in ((28.0, 40.2, "r", "athlete"), (27.0, 41.4, "u", "athlete"), (54.6, 40.2, "l", "any"), (56.2, 41.2, "l", "any"), (57.4, 43.8, "u", "band"), (59.0, 43.8, "u", "band"),
                       (63.6, 41.0, "l", "athlete"), (40.0, 44.8, "u", "any"), (66.4, 26.6, "l", "any"), (64.6, 22.2, "d", "alumni"), (70.0, 21.4, "l", "any"), (30.8, 44.4, "u", "any"),
                       (46.4, 44.6, "u", "elder"), (22.6, 36.6, "r", "any")):
        who(x, y, d, k)
    family(35.6, 44.6, "u")
    family(72.0, 41.0, "l")

    # every stall outside the old quad
    i = 0
    for p in C.PROPS:
        if (p["s"] in CANOPY or p["s"].startswith("stall") and p["bw"]) and not (p["x"] < OLD[0] and p["y"] < OLD[1]):
            customers(p["x"] / T, p["y"] / T, i, i % 2 == 0)
            i += 1
        elif p["s"] == "food_truck":
            for a, b, c, k in ((-1.4, 1.6, "u", "any"), (-0.4, 1.9, "u", "elder"), (0.8, 1.7, "u", "any"), (2.0, 2.2, "l", "athlete")):
                who(p["x"] / T + a, p["y"] / T + b, c, k)
        elif p["s"] == "ring_toss":
            who(p["x"] / T - 1.0, p["y"] / T + 2.0, "u")
            family(p["x"] / T + 0.5, p["y"] / T + 1.6, "u")

    # main gate
    for x, y, d, k in ((13.6, 87.4, "l", "band"), (15.0, 87.4, "l", "band"), (16.4, 87.4, "l", "band"), (13.6, 93.0, "l", "mascot"), (16.2, 93.2, "l", "press"), (11.4, 88.2, "r", "alumni"),
                       (11.6, 90.0, "r", "alumni"), (12.0, 98.2, "u", "any"), (15.6, 96.0, "l", "elder"), (14.0, 89.4, "r", "press"), (17.4, 96.0, "l", "any"), (15.0, 91.2, "u", "any")):
        who(x, y, d, k)
    family(17.6, 88.6, "l")
    family(12.2, 93.8, "r", 2)
    # avenue: by the crossings, under the parasols, in the middle of the road
    for x, y, d, k in ((43.0, 86.4, "d", "band"), (44.4, 87.2, "l", "any"), (42.4, 93.0, "u", "any"), (44.6, 96.4, "u", "elder"), (69.6, 86.0, "d", "press"), (71.6, 87.4, "l", "any"),
                       (70.2, 93.8, "u", "any"), (72.4, 95.0, "l", "alumni"), (92.6, 86.6, "d", "mascot"), (94.2, 87.2, "l", "any"), (93.2, 93.4, "u", "any"), (47.4, 86.0, "r", "any"),
                       (95.6, 95.4, "r", "alumni"), (97.0, 95.4, "l", "alumni"), (111.6, 86.2, "d", "any"), (126.8, 86.4, "r", "any"), (128.4, 86.8, "l", "any"), (135.6, 86.2, "d", "elder"),
                       (137.0, 93.0, "l", "any"), (133.0, 88.0, "d", "any"), (120.2, 95.6, "l", "any"), (66.6, 87.6, "r", "any"), (74.8, 87.0, "l", "elder"), (89.0, 87.2, "d", "any")):
        who(x, y, d, k)
    family(135.0, 91.0, "d")
    family(93.4, 90.0, "d")
    family(113.0, 87.4, "u")
    for i, (x, y) in enumerate(((22.4, 87.6), (29.8, 87.4), (36.6, 88.0), (50.8, 87.8), (54.6, 88.2), (59.4, 87.4), (62.8, 92.6), (66.4, 92.0), (78.6, 87.6), (82.0, 88.0), (99.4, 87.8),
                                (104.6, 88.2), (108.4, 87.4), (117.2, 87.8), (124.4, 88.0), (131.4, 87.6), (139.4, 88.4), (141.0, 91.6), (138.2, 86.8), (142.6, 93.6))):
        if i % 4 == 3:                                     # small groups in the middle of the road: every picture of the avenue shows them
            family(x, y, "d")
        else:
            who(x - 0.6, y, "r", ("any", "alumni", "elder")[i % 3])
            who(x + 0.7, y + 0.2, "l")
    for x in (24.4, 51.0, 57.4, 84.2, 91.0, 109.6, 123.2):
        who(x - 1.6, 97.0, "d")
        if int(x) % 2:
            who(x + 1.6, 97.0, "l", "elder")
    # field: in front of the stand, the band, runners, along the bleachers and the northern stands
    for x, y, d, k in ((176.0, 23.2, "u", "press"), (170.5, 30.4, "u", "any"), (173.0, 30.6, "u", "alumni"), (175.0, 30.2, "u", "any"),
                       (178.6, 30.6, "u", "alumni"), (181.6, 30.2, "u", "any"), (184.6, 30.6, "u", "elder"), (162.6, 25.6, "r", "band"), (165.0, 25.9, "r", "band"), (163.8, 27.4, "r", "band"),
                       (161.4, 27.6, "r", "band"), (166.2, 27.6, "r", "band"), (186.4, 24.6, "l", "mascot"), (188.4, 26.4, "l", "any"), (191.2, 26.6, "l", "any"),
                       (152.0, 21.6, "d", "athlete"), (153.4, 25.0, "u", "athlete"), (155.8, 24.6, "d", "athlete"), (153.0, 30.2, "r", "athlete"), (198.0, 20.0, "d", "athlete"),
                       (199.4, 24.4, "u", "athlete"), (197.4, 30.0, "l", "athlete"), (166.0, 13.2, "r", "athlete"), (171.0, 12.4, "r", "athlete"), (174.0, 14.0, "r", "athlete"),
                       (184.0, 12.6, "l", "press"), (187.6, 13.0, "l", "athlete"), (166.0, 8.2, "d", "any"), (171.4, 8.1, "d", "elder"), (175.6, 8.2, "d", "any"), (179.0, 8.2, "d", "any"),
                       (186.0, 8.2, "d", "alumni"), (190.4, 8.2, "d", "any"), (157.0, 39.8, "u", "any"), (161.6, 39.6, "u", "elder"), (165.2, 39.9, "u", "any"), (182.4, 39.8, "u", "any"),
                       (187.0, 39.6, "u", "alumni"), (192.0, 39.8, "u", "any"), (196.6, 39.8, "u", "any"), (166.6, 36.4, "r", "athlete"), (168.0, 37.4, "r", "athlete"), (166.6, 38.2, "r", "athlete"),
                       (179.0, 36.6, "l", "press"), (194.0, 33.0, "l", "any"), (158.6, 32.8, "r", "any")):
        who(x, y, d, k)
    for x, y, d, k in ((158.0, 13.8, "r", "athlete"), (155.4, 16.6, "d", "athlete"), (160.6, 11.2, "r", "athlete"), (162.4, 14.8, "d", "press"), (196.0, 15.2, "d", "athlete"),
                       (193.0, 14.0, "l", "athlete"), (195.6, 35.2, "l", "athlete"), (198.6, 34.0, "u", "any"), (155.0, 34.6, "r", "athlete"), (158.4, 36.8, "r", "athlete"), (161.0, 29.8, "r", "any"),
                       (165.0, 18.6, "d", "any"), (187.4, 18.0, "d", "any"), (190.4, 31.0, "u", "any"), (172.4, 16.0, "d", "athlete"), (180.0, 16.2, "d", "athlete")):
        who(x, y, d, k)
    for x, y in ((163.2, 39.9), (190.0, 39.8), (174.0, 32.0), (168.6, 8.2), (183.0, 8.2)):
        family(x, y, "d" if y < 10 else "u")
    # forecourt
    for x, y, d, k in ((121.8, 48.0, "d", "any"), (117.0, 47.8, "r", "press"), (115.6, 48.4, "r", "any"), (131.0, 47.6, "l", "any"), (171.6, 46.4, "u", "any"), (169.6, 48.0, "u", "elder"),
                       (177.6, 47.6, "l", "band"), (164.6, 48.0, "u", "any"), (111.0, 47.4, "u", "any"), (98.8, 47.8, "r", "alumni")):
        who(x, y, d, k)
    family(174.6, 47.0, "u")
    family(163.4, 47.8, "u")
    # south road
    for x, y, d, k in ((12.0, 121.6, "r", "any"), (13.4, 121.6, "l", "elder"), (22.0, 122.6, "d", "any"), (31.6, 121.4, "r", "any"), (39.6, 122.8, "u", "press"), (45.0, 123.2, "u", "alumni"),
                       (46.8, 123.2, "l", "alumni"), (57.0, 122.8, "r", "any"), (65.0, 123.0, "l", "any"), (68.6, 119.0, "d", "any"), (17.8, 120.2, "r", "any"), (49.6, 123.4, "l", "any"),
                       (90.0, 122.6, "r", "any"), (99.0, 123.4, "u", "any"), (106.0, 123.4, "l", "any"), (115.8, 122.4, "l", "elder")):
        who(x, y, d, k)
    family(42.4, 123.6, "u")
    family(24.6, 123.4, "u")
    family(101.6, 123.8, "u")
    for x, y in ((8.8, 110.6), (9.0, 113.0), (8.2, 117.6), (10.6, 123.0), (15.8, 121.2), (18.6, 124.6), (12.6, 124.8), (20.6, 122.8), (28.6, 124.6), (31.0, 124.4), (33.4, 123.6), (39.0, 124.6), (55.0, 124.4), (60.4, 123.8), (68.4, 113.0), (72.0, 117.0), (70.0, 121.6)):
        who(x, y, "d" if y < 120 else "u", "any")
    # library square, garden, pond, inside the two halls whose doors stand open
    for x, y, d, k in ((145.6, 92.0, "u", "press"), (148.6, 94.0, "l", "any"), (143.4, 89.0, "r", "any"), (150.4, 86.4, "l", "elder"), (163.0, 59.4, "d", "any"), (168.0, 63.8, "u", "press"),
                       (140.2, 107.0, "r", "elder"), (140.0, 112.0, "r", "any"), (171.0, 111.0, "r", "any"), (184.8, 118.0, "u", "any"),
                       (84.6, 67.2, "u", "any"), (92.4, 66.6, "u", "any"), (95.0, 66.8, "u", "elder"), (99.6, 70.6, "l", "any"), (90.4, 73.2, "r", "alumni"), (105.6, 72.0, "l", "any"),
                       (43.8, 67.0, "d", "alumni"), (44.8, 75.4, "l", "any"), (24.6, 75.6, "u", "any"), (35.4, 75.4, "r", "elder"), (56.2, 75.4, "u", "any")):
        who(x, y, d, k)
    family(147.2, 89.4, "u")
    family(84.8, 73.6, "u")

    # loops
    for lane in (
        [(12.4, 86.6), (24, 87.2), (38, 86.6), (52, 87.2), (66, 86.6), (70.6, 90), (66, 93.4), (52, 94.0), (38, 93.4), (24, 94.0), (12.4, 93.2)],
        [(75.6, 86.6), (90, 87.2), (106, 86.6), (120, 87.2), (133, 86.6), (136.6, 90), (133, 93.0), (119, 93.6), (105, 93.4), (90, 94.0), (75.6, 93.4), (71.4, 90)],
        [(40.6, 16.4), (35.6, 17.6), (32.2, 20.6), (26.4, 18.6), (22.6, 19.0), (22.6, 26.4), (30.4, 27.0), (31.0, 34.6), (51.0, 34.6), (52.6, 27.2), (61.4, 27.0), (61.6, 19.4), (57.0, 18.8), (47.6, 20.6)],
        [(21.6, 36.6), (36, 34.8), (52, 35.2), (64.4, 37.0), (64.4, 44.4), (56.8, 45.2), (44, 45.1), (32.8, 45.2), (28.8, 42.0), (28.0, 38.6)],
        [(97.4, 48.0), (112, 47.4), (124, 48.4), (142, 47.6), (156, 48.4), (170, 47.4), (186, 47.7), (199, 48.2), (184, 49.2), (150, 49.4), (120, 49.3)],
        [(173.4, 39.8), (160, 37.6), (152.6, 30), (152.4, 20), (160, 12.0), (176, 10.4), (192, 12.0), (199.6, 20), (199.4, 30), (192, 37.6), (178.6, 39.6)],
        [(22.6, 55.0), (45, 52), (66, 52.4), (70.6, 60), (70.6, 78), (62, 84.2), (43.6, 84.4), (26, 84.2), (11.4, 83.8), (43.6, 86), (70.4, 66)],
        [(11.4, 97.2), (9.2, 107), (9.4, 121.2), (24, 124.8), (42.6, 124.6), (58, 124.8), (69.6, 123.6), (70.6, 110), (70.4, 98), (50, 96.4), (36, 96.4)],
        [(146.6, 94), (145.2, 80), (145.2, 66), (156, 64.0), (176, 64.0), (193.6, 63.6), (198, 74), (198, 92), (198, 110), (198, 121), (184.8, 116), (172, 123.6), (152.6, 118.4), (139.8, 117.6), (139.8, 100.2)],
        [(93.4, 84.4), (93.4, 74.0), (84.6, 73.4), (84.4, 70.3), (92.4, 67.0), (100.4, 70.4), (105.2, 73.4), (93.6, 76)],
        [(75.4, 98.6), (76.0, 121.6), (92, 124.6), (102, 124.4), (118, 124.8), (133, 124), (136.6, 112), (136.4, 98), (118, 96.4), (98.6, 96.4)],
    ):
        out = []
        for x, y in lane:
            q = f.settle(x, y, 40, False)
            if q is None:
                LOST.append(f"corner of a loop at ({x}, {y})")
            else:
                out.append([round(q[0] / T, 3), round(q[1] / T, 3)])
        PATHS.append(out)


people()

# Where the picture may be centred (x0, y0, x1, y1): everywhere there at least twelve people have their feet in 640 x 360 px
AREAS = {"courtyard": (24, 15, 60, 26), "stage": (33, 25, 49, 38), "old field": (19, 34, 67, 46), "avenue": (7, 83, 144, 97), "main gate": (7, 84, 20, 96),
         "teaching front": (10, 80, 68, 85), "union front": (77, 80, 131, 85), "business front": (10, 119, 66, 125), "field": (150, 9, 202, 41)}
LIKED = {"vendor": 1.45, "mascot": 1.6, "press": 1.2, "band": 1.2, "parent": 1.1}         # a stall without anybody behind it looks closed
MOST = 220                        # posts in all; some thirty more people walk the loops


def windows(step: float = 0.5) -> np.ndarray:
    out = []
    for k, (x0, y0, x1, y1) in AREAS.items():
        for x in np.arange(x0, x1 + 0.01, step):
            for y in np.arange(y0, y1 + 0.01, step):
                if k != "field" or math.hypot(x - min(max(x, 167), 185), y - 25) <= 16:              # on the track or inside it
                    out.append((x, y))
    return np.array(out)


def thin(enough: int = 12) -> None:
    """First the smallest crowd that fills every picture, then more of the others up to MOST. The order stays in the file: whoever needs
    fewer people takes them from the front."""
    global CORE
    pos, w = np.array([e[:2] for e in STAND]), windows()
    see = (np.abs(w[:, None, 0] - pos[None, :, 0]) <= 19.8) & (np.abs(w[:, None, 1] - pos[None, :, 1]) <= 11.0)
    units = sorted(set(UNIT))
    member = {u: [i for i, v in enumerate(UNIT) if v == u] for u in units}
    adds = {u: see[:, member[u]].sum(1) for u in units}
    goal = np.minimum(enough, see.sum(1))
    weight = {u: LIKED.get(STAND[member[u][0]][3], 1.0) for u in units}
    have, order, left = np.zeros(len(w), int), [], list(units)
    while (have < goal).any():
        u = max(left, key=lambda q: (np.minimum(adds[q], np.maximum(goal - have, 0)).sum() / len(member[q]) ** 0.9 * weight[q], -q))
        order.append(u)
        left.remove(u)
        have += adds[u]
    for u in sorted(order, key=lambda q: (adds[q].sum() / len(member[q]) * weight[q], q)):             # who turned out not to be needed
        if (have - adds[u] >= goal).all():
            have -= adds[u]
            order.remove(u)
            left.append(u)
    CORE = sum(len(member[u]) for u in order)
    left.sort()
    rng("the others").shuffle(left)
    special = ("parent", "vendor", "band", "mascot", "press")
    left.sort(key=lambda u: (not (96 < STAND[member[u][0]][0] < 203 and 44 < STAND[member[u][0]][1] < 50), STAND[member[u][0]][3] not in special))      # the forecourt first
    for u in left:
        if sum(len(member[q]) for q in order) + len(member[u]) <= MOST:
            order.append(u)
    STAND[:] = [STAND[i] for u in order for i in member[u]]


CORE = 0
thin()


def keys() -> dict:
    return dict(cars=CARS, ext=EXT, burn=BURN, fair_stand=STAND, fair_paths=PATHS)
