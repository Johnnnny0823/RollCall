"""The whole campus: the old quad of mapdef.py in the north-west corner, everything built around it since 0.3,
and the upper storeys, which are kept on the same grid below the open ground and are reached by stairs.

Same units and cell codes as mapdef.py. Walls are not drawn by hand here: carve() rooms and open ground out of solid
blocks and walls() works out which cells are wall tops and which show their face. Keep three solid rows between two
rooms that lie above each other (one top row, two rows of face) and one solid column between neighbours.

Run directly to print the plan, the routes and everything that is wrong with it.
"""
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mapdef as M  # noqa: E402

T = M.T
W, H = 512, 213
GROUND = 127                    # rows below this one hold the upper storeys
FREE, CAP, FACE, GLASS, LOW, TALL, VOID = M.FREE, M.CAP, M.FACE, M.GLASS, M.LOW, M.TALL, M.VOID
NEW = "@"                       # solid, still to be turned into CAP or FACE

grid = [[VOID] * W for _ in range(H)]
floor = [["x"] * W for _ in range(H)]
roof = [[0] * W for _ in range(H)]
DOORS = [dict(d) for d in M.DOORS]
PROPS = [dict(p) for p in M.PROPS]
WINDOWS: list[tuple] = []       # new ones only: (axis, x, y, n)
ZONES = [dict(id=z[0], name=z[1], x=z[2], y=z[3], w=z[4], h=z[5]) for z in M.ZONES]
ANCHORS = {k: list(v) for k, v in M.ANCHORS.items()}
SPOTS: dict[str, dict] = {}     # cupboards and lockers of the new buildings
STAIRS: list[dict] = []
LOOKS: list[dict] = []          # windows people can stand at and watch the open ground from
LIGHTS: list[dict] = []         # lamps that belong to the buildings, for the picture
SIGNS: list[dict] = []          # words on walls: building names, room numbers
BUILDINGS: list[dict] = []      # id, name, rectangle, wall style
REGIONS = [dict(id="ground", name="", building="", level=1, x=0, y=0, w=W, h=GROUND, over=[0, 0])]


def fill(x, y, w, h, code=None, fl=None, rf=None):
    for yy in range(max(0, y), min(H, y + h)):
        for xx in range(max(0, x), min(W, x + w)):
            if code is not None:
                grid[yy][xx] = code
            if fl is not None:
                floor[yy][xx] = fl
            if rf is not None:
                roof[yy][xx] = rf


def carve(x, y, w, h, fl, rf=1):
    fill(x, y, w, h, FREE, fl, rf)


def zone(zid, name, x, y, w, h):
    ZONES.append(dict(id=zid, name=name, x=x, y=y, w=w, h=h))


def chamber(zid, name, x, y, w, h, fl, rf=1):
    """A room people can be in: floor plus the zone that names it (up to the leaf of a door below it)."""
    carve(x, y, w, h, fl, rf)
    zone(zid, name, x, y, w, h)


def door(did, name, axis, x, y, size, state="closed", latch="", kind="slide", hp=100):
    """axis h: y is the top row of the wall. axis v: x is the column of the wall."""
    if axis == "h":
        fill(x, y, size, 3, FREE, "d", 1)
        rect = [x * T, (y + 2) * T, size * T, 8]
    else:
        fill(x, y, 1, size, FREE, "d", 1)
        rect = [x * T + 4, y * T, 8, size * T]
    DOORS.append(dict(id=did, name=name, axis=axis, x=x, y=y, size=size, open=state == "open", latch=latch, kind=kind, hp=hp, rect=rect))


def window(axis, x, y, n):
    WINDOWS.append((axis, x, y, n))


def building(bid, name, x, y, w, h, style):
    """Solid block with its outer walls; the last two rows are the outside face of the front."""
    fill(x, y, w, h, NEW, "x", 1)
    fill(x, y + h - 2, w, 2, NEW, "x", 0)
    BUILDINGS.append(dict(id=bid, name=name, x=x, y=y, w=w, h=h, style=style))


def storey(rid, name, bid, level, x, y, w, h, style):
    """An upper floor. `over` is the tile of the open ground that lies under its top left corner."""
    b = next(q for q in BUILDINGS if q["id"] == bid)
    fill(x, y, w, h, NEW, "x", 1)
    REGIONS.append(dict(id=rid, name=name, building=bid, level=level, x=x, y=y, w=w, h=h, over=[b["x"], b["y"]], style=style))


def stairs(sid, ax, ay, bx, by, up, down):
    """Two landings, tile coordinates of their middle. Standing on one (radius 10 px) while walking into it takes you to
    the other. `out` is where you arrive: one and a half tiles in front of the landing."""
    STAIRS.append(dict(id=sid, a=[int(ax * T), int(ay * T)], b=[int(bx * T), int(by * T)],
                       a_out=[int(ax * T), int((ay + 1.6) * T)], b_out=[int(bx * T), int((by + 1.6) * T)], up=up, down=down))


def prop(sprite, x, y, bw=0, bh=0, tall=False, **kw):
    """x, y in tiles: middle of the foot, and the line where it touches the ground."""
    PROPS.append(dict(s=sprite, x=int(x * T), y=int(y * T), bw=bw, bh=bh, tall=tall, **kw))


def spot(sid, x, y, pool, kind="cupboard", lock=0):
    """Something to look through. lock 1..3 = number of pins. x, y as for the furniture it belongs to."""
    SPOTS[sid] = dict(x=int(x * T), y=int(y * T), kind=kind, lock=lock, pool=pool)


def locker(sid, x, y, pool, lock=2):
    prop("locker", x, y, 46, 10, True, id="s_" + sid)
    spot(sid, x, y, pool, "locker", lock)


def look(lid, x, y, ox, oy, name):
    """Stand at tile x, y and look out over tile ox, oy of the open ground."""
    LOOKS.append(dict(id=lid, x=int(x * T), y=int(y * T), at=[int(ox * T), int(oy * T)], name=name))


def lamp(kind, x, y, hw=40, hh=1, r=130, core=60, color=(0.90, 1.0, 0.96), power=0.62):
    """Tiles for the place, pixels for the rest. kind groups lamps of one building or room."""
    LIGHTS.append(dict(kind=kind, x=int(x * T), y=int(y * T), hw=hw, hh=hh, r=r, core=core, color=list(color), power=power))


def sign(text, x, y, big=False):
    """Lettering on a wall face; x, y = tile of its middle, on the upper face row."""
    SIGNS.append(dict(text=text, x=int(x * T), y=int(y * T), big=big))


def anchor(k, x, y):
    ANCHORS[k] = [int(x * T), int(y * T)]


# --------------------------------------------------------------------------
# The old quad, untouched, with a way out through its south hedge
# --------------------------------------------------------------------------
for _y in range(M.H):
    for _x in range(M.W):
        grid[_y][_x], floor[_y][_x], roof[_y][_x] = M.grid[_y][_x], M.floor[_y][_x], M.roof[_y][_x]
OLD_GLASS = list(M.WINDOWS)
for _d in DOORS:
    if _d["id"] == "gate":
        _d["name"] = "東校門"

# --------------------------------------------------------------------------
# Open ground.  a asphalt  i brick paving  g grass  r track  c concrete  q water (never walked on)
#   indoors:    h court wood  j rubber  o carpet  u wet-room tile  l library carpet  f lab floor  k classroom  t terrazzo
# --------------------------------------------------------------------------
carve(7, 50, 198, 6, "a", 0)               # north road, runs the whole width
carve(7, 56, 198, 70, "g", 0)              # lawns: whatever is not a road or a house
carve(7, 56, 198, 2, "i", 0)               # pavement of the north road
carve(7, 83, 144, 2, "i", 0)               # the avenue: pavement, lane, green with palms, lane, pavement
carve(7, 85, 144, 4, "a", 0)
carve(7, 89, 144, 2, "g", 0)
carve(7, 91, 144, 4, "a", 0)
carve(7, 95, 144, 2, "i", 0)
carve(7, 122, 198, 4, "a", 0)              # south road
for _x in (68, 134, 196):                  # cross streets
    carve(_x, 56, 5, 66, "a", 0)
carve(10, 89, 6, 2, "a", 0)                # the green is open at both ends and in the middle
carve(68, 89, 6, 2, "a", 0)
carve(134, 89, 6, 2, "a", 0)
carve(144, 85, 8, 12, "i", 0)              # square in front of the library
carve(94, 4, 1, 46, "g", 0)                # strip between the city and the sports centre
carve(94, 44, 111, 6, "i", 0)              # forecourt of the sports centre and the stadium
carve(148, 4, 57, 40, "g", 0)              # stadium
# city street outside the main gate, west side
carve(1, 80, 5, 20, "s", 0)
fill(6, 47, 1, 80, NEW, "x")
fill(0, 79, 7, 1, NEW, "x")
fill(0, 100, 7, 1, NEW, "x")

# city street outside the east gate: it comes down from the town, off the northern edge of the map, and that is
# where they come from. It ends in the south at the backs of the houses.
carve(82, 1, 10, 23, "s", 0)
carve(88, 24, 4, 4, "s", 0)

# the way out of the old quad: three rows of hedge and trees with a gate in them
fill(0, 47, 88, 3, VOID, "x")
fill(18, 46, 3, 1, LOW, "x")
door("gate_s", "南側門", "h", 21, 46, 3, "open", kind="metal", hp=160)
fill(21, 46, 3, 3, None, "c", 0)
carve(21, 49, 3, 1, "c", 0)

# --------------------------------------------------------------------------
# 教學大樓, three floors
# --------------------------------------------------------------------------
building("teach", "教學大樓", 10, 59, 58, 21, "teach")
chamber("t101", "101 教室", 11, 62, 13, 8, "k")
chamber("t102", "102 教室", 25, 62, 13, 8, "k")
chamber("teach_hall", "教學大樓穿堂", 39, 62, 9, 8, "t")
chamber("t103", "103 教室", 49, 62, 11, 8, "k")
chamber("t1wc", "教學大樓洗手間", 61, 62, 6, 8, "u")
chamber("teach_1f", "教學大樓一樓走廊", 11, 73, 56, 4, "t")
carve(39, 70, 9, 3, "t")                    # the hall is open to the corridor
door("t101", "101 教室門", "h", 20, 70, 2)
door("t102", "102 教室門", "h", 34, 70, 2)
door("t103", "103 教室門", "h", 50, 70, 2)
door("t1wc", "洗手間門", "h", 63, 70, 2)
door("teach_s", "教學大樓大門", "h", 42, 77, 3, "open", kind="metal", hp=140)
door("teach_w", "教學大樓側門", "v", 10, 74, 3)
for _x in (12, 20, 28, 50, 58):
    window("h", _x, 77, 6)
stairs("teach_a", 41, 62.7, 33, 134.7, "上 2 樓", "回 1 樓")

storey("teach2", "教學大樓 2 樓", "teach", 2, 2, 131, 58, 21, "teach")
chamber("t201", "201 教室", 3, 134, 13, 8, "k")
chamber("t202", "202 電腦教室", 17, 134, 13, 8, "o")
chamber("teach2_hall", "2 樓樓梯間", 31, 134, 9, 8, "t")
chamber("t203", "203 教室", 41, 134, 11, 8, "k")
chamber("t_office", "教師辦公室", 53, 134, 6, 8, "o")
chamber("teach_2f", "教學大樓二樓走廊", 3, 145, 56, 4, "t")
carve(31, 142, 9, 3, "t")
door("t201", "201 教室門", "h", 12, 142, 2)
door("t202", "202 教室門", "h", 26, 142, 2)
door("t203", "203 教室門", "h", 42, 142, 2)
door("t_office", "辦公室門", "h", 55, 142, 2, latch="lock")
for _x in (4, 13, 22, 32, 42, 51):
    window("h", _x, 149, 7)
stairs("teach_b", 38, 134.7, 101, 134.7, "上 3 樓", "回 2 樓")

storey("teach3", "教學大樓 3 樓", "teach", 3, 63, 131, 58, 21, "teach")
chamber("t301", "301 音樂教室", 64, 134, 13, 8, "w")
chamber("t302", "302 美術教室", 78, 134, 13, 8, "k")
chamber("teach3_hall", "3 樓樓梯間", 92, 134, 11, 8, "t")
carve(92, 142, 11, 3, "t")
chamber("teach_3f", "教學大樓三樓走廊", 64, 145, 39, 4, "t")
chamber("terrace", "頂樓", 104, 134, 16, 15, "c", 0)
door("t301", "301 教室門", "h", 73, 142, 2)
door("t302", "302 教室門", "h", 80, 142, 2)
door("terrace", "頂樓門", "v", 103, 145, 3, latch="lock", kind="metal", hp=140)
for _x in (65, 74, 83, 92):
    window("h", _x, 149, 7)
look("terrace_e", 118.6, 141, 100, 90, "看向向陽大道")
look("terrace_s", 111, 148, 60, 90, "看向正門")
look("teach2_look", 26, 148, 34, 88, "往窗外看")
look("teach2_look2", 46, 148, 54, 88, "往窗外看")
look("teach3_look", 78, 148, 26, 88, "往窗外看")

# --------------------------------------------------------------------------
# 學生活動中心: canteen, kitchen, club room
# --------------------------------------------------------------------------
building("union", "學生活動中心", 77, 59, 54, 21, "union")
chamber("canteen", "學生餐廳", 78, 62, 32, 15, "p")
chamber("kitchen", "餐廳廚房", 111, 62, 19, 6, "u")
chamber("club", "社團辦公室", 111, 71, 19, 6, "o")
door("union_s", "活動中心大門", "h", 92, 77, 3, "open", kind="metal", hp=140)
door("union_w", "活動中心側門", "v", 77, 66, 3)
door("kitchen", "廚房門", "v", 110, 63, 3)
door("club", "社團辦公室門", "v", 110, 73, 3)
for _x in (80, 100, 113, 121):
    window("h", _x, 77, 7)

# --------------------------------------------------------------------------
# 商學院, two floors
# --------------------------------------------------------------------------
building("biz", "商學院", 10, 99, 56, 21, "biz")
chamber("b101", "階梯講堂", 11, 102, 24, 8, "o")
chamber("biz_hall", "商學院大廳", 36, 102, 13, 8, "t")
chamber("b_lounge", "商學院交誼廳", 50, 102, 15, 8, "o")
chamber("biz_1f", "商學院走廊", 11, 113, 54, 4, "t")
carve(36, 110, 13, 3, "t")
door("b101", "階梯講堂門", "h", 28, 110, 3)
door("b_lounge", "交誼廳門", "h", 52, 110, 3)
door("biz_e", "商學院東門", "v", 65, 114, 3, "open", kind="metal", hp=140)
door("biz_s", "商學院南門", "h", 41, 117, 3, kind="metal", hp=140)
for _x in (13, 22, 31, 47, 56):
    window("h", _x, 117, 7)
stairs("biz_a", 38, 102.7, 30, 157.7, "上 2 樓", "回 1 樓")

storey("biz2", "商學院 2 樓", "biz", 2, 2, 154, 56, 21, "biz")
chamber("b201", "個案教室", 3, 157, 24, 8, "o")
chamber("biz2_hall", "商學院 2 樓樓梯間", 28, 157, 13, 8, "t")
chamber("b202", "投資社教室", 42, 157, 15, 8, "o")
chamber("biz_2f", "商學院二樓走廊", 3, 168, 54, 4, "t")
carve(28, 165, 13, 3, "t")
door("b201", "個案教室門", "h", 20, 165, 3)
door("b202", "投資社教室門", "h", 44, 165, 3)
for _x in (5, 14, 23, 33, 43):
    window("h", _x, 172, 7)
look("biz2_look", 20, 171, 28, 124, "往窗外看")

# --------------------------------------------------------------------------
# 電學大樓, two floors
# --------------------------------------------------------------------------
building("ee", "電學大樓", 77, 99, 54, 21, "ee")
chamber("e101", "電子實驗室", 78, 102, 17, 8, "f")
chamber("ee_hall", "電學大樓大廳", 96, 102, 11, 8, "t")
chamber("e102", "電機工坊", 108, 102, 22, 8, "e")
chamber("ee_1f", "電學大樓走廊", 78, 113, 52, 4, "t")
carve(96, 110, 11, 3, "t")
door("e101", "電子實驗室門", "h", 90, 110, 3)
door("e102", "工坊門", "h", 110, 110, 3, kind="metal", hp=140)
door("ee_w", "電學大樓西門", "v", 77, 114, 3, "open", kind="metal", hp=140)
door("ee_s", "電學大樓南門", "h", 100, 117, 3, kind="metal", hp=140)
for _x in (80, 90, 106, 115):
    window("h", _x, 117, 7)
stairs("ee_a", 98, 102.7, 145, 134.7, "上 2 樓", "回 1 樓")

storey("ee2", "電學大樓 2 樓", "ee", 2, 124, 131, 54, 21, "ee")
chamber("e201", "通訊實驗室", 125, 134, 17, 8, "f")
chamber("ee2_hall", "電學大樓 2 樓樓梯間", 143, 134, 11, 8, "t")
chamber("e202", "機房", 155, 134, 22, 8, "f")
chamber("ee_2f", "電學大樓二樓走廊", 125, 145, 52, 4, "t")
carve(143, 142, 11, 3, "t")
door("e201", "通訊實驗室門", "h", 137, 142, 3, latch="zhe", hp=60)
door("e202", "機房門", "h", 157, 142, 3, latch="lock", kind="metal", hp=140)
for _x in (127, 137, 147, 157, 167):
    window("h", _x, 149, 7)
look("ee2_look", 150, 148, 103, 90, "往窗外看")

# --------------------------------------------------------------------------
# 總圖書館, two floors, at the far end of the avenue
# --------------------------------------------------------------------------
building("lib", "總圖書館", 152, 70, 42, 38, "lib")
chamber("lib_stacks", "圖書館書庫", 153, 73, 40, 12, "l")
chamber("lib_hall", "圖書館大廳", 153, 88, 26, 8, "t")
chamber("lib_desk", "圖書館辦公室", 180, 88, 13, 8, "o")
chamber("lib_study", "圖書館自習室", 153, 99, 40, 6, "l")
door("lib_w", "圖書館正門", "v", 152, 89, 3, "open", kind="metal", hp=160)
door("lib_stacks", "書庫門", "h", 164, 85, 3)
door("lib_study", "自習室門", "h", 158, 96, 3)
door("lib_desk", "圖書館辦公室門", "v", 179, 90, 3, latch="lock")
door("lib_s", "圖書館後門", "h", 184, 105, 3, kind="metal", hp=140)
for _x in (155, 164, 173):
    window("h", _x, 105, 7)
stairs("lib_a", 174, 88.7, 82, 157.7, "上 2 樓", "回 1 樓")

storey("lib2", "圖書館 2 樓", "lib", 2, 61, 154, 42, 21, "lib")
chamber("lib2_read", "圖書館二樓閱覽室", 62, 157, 40, 15, "l")
for _x in (64, 73, 82, 91):
    window("h", _x, 172, 8)
look("lib2_look", 68, 171, 140, 90, "往窗外看")
look("lib2_look2", 95, 171, 140, 110, "往窗外看")

# --------------------------------------------------------------------------
# 體育中心: court, fitness room, lockers, showers
# --------------------------------------------------------------------------
building("sport", "體育中心", 96, 3, 49, 41, "sport")
chamber("fitness", "健身房", 97, 6, 22, 11, "j")
chamber("lockers", "更衣室", 97, 20, 12, 10, "u")
chamber("showers", "淋浴間", 110, 20, 9, 10, "u")
chamber("court", "體育館", 120, 6, 24, 24, "h")
chamber("sport_hall", "體育中心大廳", 97, 33, 47, 8, "t")
door("fitness", "健身房門", "v", 119, 11, 3)
door("lockers_n", "更衣室北門", "h", 100, 17, 3)
door("showers", "淋浴間門", "v", 109, 24, 3)
door("lockers", "更衣室門", "h", 102, 30, 3)
door("court", "體育館門", "h", 130, 30, 3, "open")
door("sport_s", "體育中心大門", "h", 118, 41, 3, "open", kind="metal", hp=140)
for _x in (99, 108, 124, 133):
    window("h", _x, 41, 7)

# --------------------------------------------------------------------------
# 大操場
# --------------------------------------------------------------------------
carve(150, 9, 52, 32, "r", 0)
carve(158, 16, 36, 18, "g", 0)
fill(147, 4, 1, 40, LOW, "x")
fill(204, 4, 1, 40, LOW, "x")
fill(147, 43, 24, 1, LOW, "x")
fill(176, 43, 29, 1, LOW, "x")
fill(150, 4, 52, 3, TALL, "x")             # stands along the north side
zone("stadium", "大操場", 147, 3, 58, 42)

# --------------------------------------------------------------------------
# Water, and edges of the world
# --------------------------------------------------------------------------
fill(142, 104, 8, 12, LOW, "q", 0)
fill(141, 106, 10, 8, LOW, "q", 0)
zone("pond", "荷花池", 139, 98, 13, 23)            # 鴨母池 is the lake of the new campus
fill(205, 0, W - 205, 50, VOID, "x")
fill(325, 0, W - 325, GROUND + 4, VOID, "x")
import dormdef  # noqa: E402
dormdef.build(sys.modules[__name__])
import eastdef  # noqa: E402
eastdef.build(sys.modules[__name__])
fill(0, 126, W, 5, VOID, "x")
door("main_gate", "正門", "v", 6, 88, 3, latch="chain", kind="gate", hp=260)

for _z in (("teach_yard", "教學大樓前", 7, 56, 66, 27), ("union_yard", "活動中心前", 73, 56, 60, 27), ("north_road", "環校北路", 7, 47, 198, 9),
           ("avenue", "向陽大道", 7, 83, 137, 14), ("lib_square", "圖書館前廣場", 134, 56, 71, 48), ("sport_yard", "體育中心前", 94, 0, 53, 50),
           ("biz_yard", "商學院外", 7, 97, 66, 25), ("ee_yard", "電學大樓外", 73, 97, 66, 25), ("south_road", "環校南路", 7, 104, 198, 23),
           ("city_w", "校外", 0, 79, 7, 22), ("city_e", "東校門外的街", 82, 0, 10, 28)):
    zone(*_z)

# --------------------------------------------------------------------------
# Fixed things that matter to play. The painter adds the rest in campusdress.py.
# --------------------------------------------------------------------------
MAT = ["cloth", "tape", "wood", "scrap"]
locker("lk_sport1", 98.6, 21, ["plate", "cloth", "bandage", "tape"], 1)
locker("lk_sport2", 104.6, 21, ["plate", "cloth", "bread", "scrap"], 2)
locker("lk_sport3", 107.4, 21, ["plate", "plate", "bandage", "cloth"], 3)
locker("lk_teach1", 13.6, 74, ["cloth", "bread", "tape", "scrap"], 1)
locker("lk_teach2", 28.6, 74, ["tape", "cloth", "can", "bread"], 2)
locker("lk_teach3", 54.8, 74, ["bandage", "cloth", "scrap", "tape"], 2)
locker("lk_t2a", 6.6, 146, ["wood", "tape", "scrap", "cloth"], 1)
locker("lk_t2b", 48.6, 146, ["bread", "bandage", "tape", "scrap"], 2)
locker("lk_biz1", 16.6, 114, ["cloth", "bread", "tape", "bread"], 1)
locker("lk_biz2", 58.6, 114, ["bandage", "tape", "cloth", "scrap"], 2)
locker("lk_ee1", 82.6, 114, ["scrap", "scrap", "tape", "battery"], 2)
locker("lk_ee2", 122.6, 114, ["scrap", "tape", "wood", "scrap"], 1)
locker("lk_club", 114.6, 72, ["cloth", "wood", "tape", "ring"], 2)
locker("lk_lib", 155.3, 100, ["bread", "cloth", "tape", "bandage"], 1)


def cupboard(sid, sprite, x, y, bw, bh, pool, tall=True, lock=0, **kw):
    prop(sprite, x, y, bw, bh, tall, id="s_" + sid, **kw)
    spot(sid, x, y, pool, "cupboard", lock)


cupboard("kitchen1", "fridge", 113, 63, 28, 10, ["bread", "bread", "can", "bread"])
cupboard("kitchen2", "shelf_mid", 126, 63, 36, 10, ["bread", "can", "cloth", "can"])
cupboard("canteen1", "vending", 80, 63, 22, 9, ["bread", "can", "can", "bread"], lock=2)
cupboard("club1", "cabinet", 127, 72, 26, 10, ["tape", "cloth", "wood", "scrap"])
cupboard("wood1", "workbench", 113, 103.3, 60, 14, ["wood", "scrap", "tape", "wood"], False)
cupboard("wood2", "shelf_tools", 119, 103, 34, 10, ["scrap", "wood", "scrap", "tape"])
cupboard("wood3", "crates", 127, 104, 30, 16, ["wood", "wood", "scrap", "wood"])
cupboard("lab1", "cabinet", 80, 103, 26, 10, ["scrap", "tape", "battery", "scrap"])
cupboard("lab2", "server_rack", 157, 135, 22, 10, ["scrap", "battery", "scrap", "tape"])
cupboard("lab3", "server_rack", 175, 135, 22, 10, ["battery", "scrap", "tape", "scrap"])
cupboard("gym1", "ball_rack", 142, 7, 38, 10, ["plate", "cloth", "tape", "cloth"], False)
cupboard("gym2", "weight_rack", 100, 7, 42, 12, ["plate", "scrap", "scrap", "cloth"])
cupboard("office1", "cabinet", 55, 135, 26, 10, ["tape", "bandage", "kit", "cloth"])
cupboard("libdesk", "cabinet", 182, 89, 26, 10, ["tape", "bread", "bandage", "tape"])
cupboard("lounge1", "vending", 51.4, 103, 22, 9, ["bread", "bread", "can", "bread"], lock=2)
cupboard("music1", "cabinet", 66, 135, 26, 10, ["cloth", "scrap", "cloth", "ring"])
cupboard("art1", "shelf_mid", 88, 135, 36, 10, ["wood", "tape", "cloth", "wood"])
cupboard("teach_103", "bookshelf", 58, 63, 30, 10, ["cloth", "tape", "bread", "wood"])

eastdef.fixtures(sys.modules[__name__])

for _x in (112, 114.4, 116.8):              # three cubicles along the upper wall of the showers
    prop("shower_stall", _x, 21.2, 28, 14, True)

# --------------------------------------------------------------------------
# Named places for the story
# --------------------------------------------------------------------------
anchor("gate_man", 78.6, 19.4)              # whoever opens the school gate
anchor("gate_in", 80.1, 19.5)
anchor("bell", 60.6, 14.0)                  # the fire bell somebody hits
anchor("gate_girl", 83.4, 19.5)
anchor("cut_gate", 78.5, 20.0)
anchor("crash", 83.9, 13.6)                 # 0.4: foot of the car that ran into the wall of the east street
anchor("pram", 25.4, 40.4)                  # the pram, in the open, near the south gate
anchor("suit_hide", 20.6, 43.4)             # and the man who let go of it
anchor("suit_door", 10.5, 17.2)             # where he stands on the second night
anchor("suit_seat", 3.6, 8.8)
anchor("baby_bed", 14.6, 12.2)
anchor("cut_t102", 31.5, 69.0)              # the room where they thought it was a teacher knocking
anchor("t102_door_in", 35, 68.6)
anchor("t102_door_out", 35, 74.4)
anchor("t102_a", 33.6, 67.6)
anchor("t102_b", 29.4, 66.6)
anchor("t102_c", 27.0, 68.0)
anchor("cut_showers", 112.0, 25.5)
anchor("shower_in", 114.4, 22.6)            # inside the middle cubicle
anchor("shower_door_out", 107.4, 25.5)
anchor("shower_door_out2", 106.2, 27.0)
anchor("shower_door_in", 111.4, 25.5)
anchor("shower_mid", 112.8, 26.6)
anchor("shower_near", 113.6, 24.6)
anchor("cut_canteen", 113.0, 67.0)          # the second day: somebody lives behind the counters
anchor("kit_hide", 121.4, 67.4)
anchor("kit_rack", 128.6, 64.6)
anchor("kit_door", 112.4, 64.7)
anchor("kit_near", 119.2, 64.7)
anchor("kit_out", 107.6, 64.9)
anchor("kit_out2", 106.0, 66.4)
anchor("kit_far", 101.0, 67.6)
anchor("kit_far2", 99.4, 69.6)
anchor("cut_e201", 134, 140.0)
anchor("zhe", 131.0, 138.6)                 # the one who keeps the lab running
anchor("zhe_switch", 128.0, 135.6)
anchor("zhe_door", 138.5, 140.6)
anchor("e201_out", 138.5, 146.2)
anchor("e201_out2", 136.6, 146.6)
anchor("e201_out3", 140.2, 146.6)
anchor("e201_far", 150.0, 147.0)
anchor("e201_far2", 152.0, 146.4)
anchor("e201_far3", 153.6, 147.4)
anchor("zhe_mid", 135.4, 138.6)
for _k, _x, _y in (("teach", 13.0, 67.6), ("union", 128.0, 75.0), ("biz", 60.0, 107.6), ("ee", 127.0, 107.6), ("lib", 190.0, 94.0), ("sport", 98.5, 28.0)):
    anchor("hide_" + _k, _x, _y)             # where a companion on the run disappears
anchor("bus_far", 40.0, 53.0)               # visitors are gone once they are this far down the north road
anchor("stash", 18.2, 12.4)                 # the box in the base classroom

PLACES = [dict(id=b["id"], name=b["name"], x=b["x"], y=b["y"], w=b["w"], h=b["h"]) for b in BUILDINGS]
PLACES += [dict(id="old", name="舊教學區（基地）", x=1, y=0, w=81, h=47), dict(id="stadium", name="大操場", x=147, y=4, w=58, h=40),
           dict(id="avenue", name="向陽大道", x=7, y=83, w=144, h=14), dict(id="pond", name="荷花池", x=139, y=102, w=13, h=16),
           dict(id="main_gate", name="正門", x=1, y=84, w=8, h=11),
           dict(id="lake", name="鴨母池", x=345, y=8, w=74, h=34), dict(id="bell_way", name="鐘大道", x=396, y=56, w=9, h=66),
           dict(id="farm", name="實驗田", x=452, y=98, w=54, h=22)]

# Where infected stand from the second day on. More than any day needs; the game picks from them.
ROAM = [(16, 64), (14, 67), (30, 65), (28, 67), (45, 74), (60, 75), (56, 65), (24, 52), (52, 53), (90, 52), (84, 70), (98, 68), (104, 73), (116, 75), (122, 64),
        (24, 93), (46, 87), (62, 92), (88, 86), (108, 93), (126, 87), (146, 90), (18, 106), (28, 107), (55, 106), (42, 115), (84, 106), (102, 107), (118, 107), (92, 115),
        (160, 80), (172, 76), (186, 80), (166, 92), (176, 102), (102, 11), (112, 14), (103, 25), (113, 26), (128, 20), (138, 12), (108, 37), (134, 37),
        (160, 24), (176, 12), (190, 30), (30, 124), (90, 124), (150, 123), (10, 138), (24, 139), (46, 138), (20, 147), (70, 138), (86, 139), (112, 142),
        (132, 147), (166, 138), (170, 147), (10, 161), (22, 162), (48, 161), (72, 164), (92, 166)]
CROWD_PATHS = [
    [(22.5, 51), (60, 52), (70.5, 60), (70.5, 84), (45, 84), (43.5, 81), (70, 81), (70.5, 54), (40, 51)],
    [(12, 86), (60, 87), (110, 87), (146, 88), (147, 94), (100, 93), (40, 93), (12, 92)],
    [(93.5, 81), (70, 81), (70.5, 96), (74, 116), (136, 121), (136.5, 84), (110, 84)],
    [(119.5, 46), (160, 47), (173, 46), (173, 38), (152, 24), (173, 40), (140, 51), (119.5, 51)],
    [(44, 75), (43, 81), (60, 84), (92, 84), (93.5, 72), (84, 68), (104, 70), (93.5, 75)],
    [(148, 90), (155, 91), (170, 93), (155, 91), (146, 98), (138, 101), (138, 118), (138, 97)],
]
CROWD_STAND = [(30.0, 65.0, "u"), (18.0, 66.0, "u"), (88.0, 66.0, "r"), (99.0, 69.0, "l"), (45.6, 106.0, "d"), (104.0, 106.0, "l"), (121.0, 37.0, "d"), (132.0, 18.0, "r"),
               (136.0, 16.0, "l"), (104.0, 12.0, "u"), (20.0, 84.6, "d"), (77.0, 95.8, "u"), (145.6, 86.4, "d"), (168.0, 78.0, "u"), (181.0, 26.0, "l")]


# --------------------------------------------------------------------------
# Walls
# --------------------------------------------------------------------------
def walls() -> None:
    """Cells marked NEW become wall tops, or wall faces when floor lies right below them. Runs once, after everything is
    carved and before anything reads the grid."""
    solid = [[c == NEW for c in row] for row in grid]
    for y in range(H):
        for x in range(W):
            if not solid[y][x]:
                continue
            grid[y][x] = CAP
            for d in (1, 2):
                yy = y + d
                if yy < H and not solid[yy][x] and grid[yy][x] in (FREE, LOW) and all(solid[k][x] for k in range(y, yy)):
                    grid[y][x] = FACE
    for ax, wx, wy, n in WINDOWS:
        if ax == "h":
            fill(wx, wy, n, 3, GLASS)
        else:
            fill(wx, wy, 1, n, GLASS)


walls()
try:
    import campusdress  # noqa: E402,F401  the painter's furniture; it calls prop(), lamp(), sign() of this module
except ImportError as _e:
    if "campusdress" not in str(_e):
        raise


# --------------------------------------------------------------------------
# Checks
# --------------------------------------------------------------------------
def blocked_by_props() -> list[list[bool]]:
    out = [[False] * W for _ in range(H)]
    boxes = [(p["x"], p["y"], p["bw"], p["bh"]) for p in PROPS if p["bw"] and p["bh"]] + [(t["x"], t["y"] + 7, 30, 14) for t in M.TABLES]
    for px, py, bw, bh in boxes:
        x0, x1, y0, y1 = px - bw / 2 - 5, px + bw / 2 + 5, py - bh - 5, py + 5
        for y in range(max(0, int(y0) // T), min(H, int(y1) // T + 1)):
            for x in range(max(0, int(x0) // T), min(W, int(x1) // T + 1)):
                if x0 < x * T + 8 < x1 and y0 < y * T + 8 < y1:
                    out[y][x] = True
    return out


def reach_from(start) -> list[list[bool]]:
    """Every tile a person can get to, all doors open, stairs included."""
    block = blocked_by_props()
    ok = lambda x, y: 0 <= x < W and 0 <= y < H and grid[y][x] == FREE and not block[y][x]
    seen = [[False] * W for _ in range(H)]
    todo = [start]
    seen[start[1]][start[0]] = True
    hop = {}
    for s in STAIRS:
        a, b = (s["a"][0] // T, s["a"][1] // T), (s["b"][0] // T, s["b"][1] // T)
        ao, bo = (s["a_out"][0] // T, s["a_out"][1] // T), (s["b_out"][0] // T, s["b_out"][1] // T)
        hop[a], hop[b] = bo, ao
    while todo:
        x, y = todo.pop()
        near = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
        if (x, y) in hop:
            near.append(hop[(x, y)])
        for nx, ny in near:
            if ok(nx, ny) and not seen[ny][nx]:
                seen[ny][nx] = True
                todo.append((nx, ny))
    return seen


def problems() -> list[str]:
    out = []
    seen = reach_from((M.ANCHORS["base_center"][0] // T, M.ANCHORS["base_center"][1] // T))

    def near(x, y, r=1):
        return any(seen[yy][xx] for yy in range(max(0, y - r), min(H, y + r + 1)) for xx in range(max(0, x - r), min(W, x + r + 1)))
    for k, (x, y) in ANCHORS.items():
        if k not in ("gate_out", "gate_girl", "crash") and not k.startswith("cut_") and not near(x // T, y // T):
            out.append(f"anchor {k} cannot be reached ({x / T:.1f}, {y / T:.1f})")
    for k, s in SPOTS.items():
        if not near(s["x"] // T, s["y"] // T + 1):
            out.append(f"spot {k} cannot be reached ({s['x'] / T:.1f}, {s['y'] / T:.1f})")
    for s in STAIRS:
        for e in ("a", "b", "a_out", "b_out"):
            if not near(s[e][0] // T, s[e][1] // T, 0):
                out.append(f"stairs {s['id']} {e} is not standable")
    for q in LOOKS:
        if not near(q["x"] // T, q["y"] // T):
            out.append(f"look-out {q['id']} cannot be reached")
    for z in ZONES:
        cells = [(x, y) for y in range(z["y"], min(H, z["y"] + z["h"])) for x in range(z["x"], min(W, z["x"] + z["w"]))]
        if not any(seen[y][x] for x, y in cells) and z["id"] not in ("city_w",):
            out.append(f"zone {z['id']} cannot be reached")
    for x, y in ROAM + [(int(p[0]), int(p[1])) for path in CROWD_PATHS for p in path] + [(int(p[0]), int(p[1])) for p in CROWD_STAND]:
        if not near(int(x), int(y)):
            out.append(f"post ({x}, {y}) cannot be reached")
    ids = [d["id"] for d in DOORS]
    if len(ids) != len(set(ids)):
        out.append("two doors share an id")
    if any(c == NEW for row in grid for c in row):
        out.append("walls() left something unfinished")
    return out


def ascii_plan(x0=0, y0=0, w=W, h=H) -> str:
    out = [row[:] for row in grid]
    block = blocked_by_props()
    for y in range(H):
        for x in range(W):
            if out[y][x] == FREE and block[y][x]:
                out[y][x] = "o"
    for d in DOORS:
        for i in range(d["size"]):
            if d["axis"] == "h":
                out[d["y"] + 2][d["x"] + i] = "D"
            else:
                out[d["y"] + i][d["x"]] = "D"
    for s in STAIRS:
        for e in ("a", "b"):
            out[s[e][1] // T][s[e][0] // T] = "S"
    head = "    " + "".join(str((x // 10) % 10) for x in range(x0, x0 + w)) + "\n    " + "".join(str(x % 10) for x in range(x0, x0 + w))
    return head + "\n" + "\n".join(f"{y:3d} " + "".join(out[y][x0:x0 + w]) for y in range(y0, y0 + h))


def export() -> dict:
    """Everything the game reads, apart from the pictures."""
    return dict(
        w=W, h=H, tile=T, cells=["".join(r) for r in grid], floor=["".join(r) for r in floor], roof=["".join(str(v) for v in r) for r in roof],
        doors=DOORS, props=PROPS, tables=M.TABLES, items=M.ITEMS, anchors=ANCHORS, zones=ZONES,
        sick=M.SICK_SPAWNS, crowd_paths=M.CROWD_PATHS, crowd_stand=M.CROWD_STAND, opening=M.OPENING,
        awnings=[[sx * T, 24 * T - 2, 1 if sx == 41 else 0] for sx in (33, 37, 41, 45, 49)],
        regions=REGIONS, stairs=STAIRS, spots=SPOTS, looks=LOOKS, lights=LIGHTS, signs=SIGNS, buildings=BUILDINGS, places=PLACES,
        roam=ROAM, far_paths=CROWD_PATHS, far_stand=CROWD_STAND, east_roam=eastdef.ROAM, east_paths=eastdef.PATHS, east_stand=eastdef.STAND,
    )


if __name__ == "__main__":
    a = [int(v) for v in sys.argv[1:] if v.isdigit()]
    if "--write" not in sys.argv:
        print(ascii_plan(*a[:4]))
    bad = problems()
    print("\n".join("PROBLEM " + b for b in bad) if bad else "no problems")
    if "--write" in sys.argv:
        sys.exit("map.json is written by campuspaint.py: it adds the fair")
