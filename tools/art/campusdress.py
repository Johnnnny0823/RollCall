"""Furniture, lamps, signs and painted small things of the big campus. Imported by campusdef.py at the end of its layout.

Coordinates are tiles: x = middle of a thing, y = the line where it touches the floor. Against an upper wall that is one tile
below the wall. People (radius 5.5 px) walk on whole tiles, so a thing blocks fewest of them when it stands in the middle
of a tile: x = n + 0.5, y = n + 0.9. put() refuses places that have to stay free (doors, landings, cupboards, posts of the
story); what it refused is in CLASHES and campuscheck.py prints it.

  FLOORART / WALLART   flat things campuspaint.py draws: (painter, x, y, arguments); on walls y = upper row of the face
  TRODDEN              paths worn into the lawns: (points, half width in px)
"""
from __future__ import annotations

import math
import sys

C = sys.modules.get("campusdef") or sys.modules["__main__"]
T = C.T
FLOORART: list[tuple] = []
WALLART: list[tuple] = []
TRODDEN: list[tuple] = []
CLASHES: list[str] = []

# Solid boxes (w, h px) of the drawings in place.png and props.png, and whether they hide a person behind them.
FOOT = {
    "locker": (46, 10, 1), "shelf_metal": (34, 9, 1), "stall0": (56, 12, 0), "stall1": (56, 12, 0), "stall2": (56, 12, 0), "stall3": (56, 12, 0), "server_rack": (20, 10, 1), "school_desk": (18, 14, 0), "teacher_desk": (38, 13, 0),
    "pc_desk": (42, 13, 0), "lecture_row": (64, 12, 0), "podium": (22, 10, 0), "easel": (16, 8, 0), "bust": (12, 8, 0), "piano": (52, 20, 0),
    "music_stand": (8, 4, 0), "office_desk": (38, 14, 0), "sofa": (44, 14, 0), "armchair": (22, 13, 0), "coffee_table": (28, 10, 0),
    "plant_pot": (10, 7, 0), "plant_tall": (12, 8, 0), "reception": (62, 14, 0), "photocopier": (24, 11, 0), "trophy_case": (38, 9, 1),
    "canteen_table": (52, 20, 0), "canteen_counter": (62, 12, 0), "stove": (38, 13, 0), "kitchen_sink": (34, 12, 0), "tray_rack": (24, 10, 0),
    "stack": (62, 10, 1), "stack_end": (30, 10, 1), "study_table": (54, 16, 0), "book_cart": (22, 9, 0), "card_gate": (28, 8, 0),
    "lab_bench": (58, 13, 0), "solder_bench": (46, 13, 0), "cable_reel": (18, 9, 0), "transformer": (32, 14, 1), "osc_cart": (20, 9, 0),
    "treadmill": (20, 24, 0), "exercise_bike": (18, 9, 0), "bench_press": (34, 14, 0), "weight_rack": (42, 12, 0), "ball_rack": (38, 10, 0),
    "punch_bag": (12, 7, 0), "yoga_mats": (24, 10, 0), "hoop_l": (14, 10, 0), "hoop_r": (14, 10, 0), "net_post": (8, 5, 0), "gym_bench": (42, 8, 0),
    "shower_stall": (28, 14, 1), "basin_row": (42, 10, 0), "toilet_stall": (22, 14, 1), "royal_palm": (12, 8, 0), "camphor": (14, 9, 1),
    "pine": (8, 6, 0), "hedge_block": (32, 12, 0), "flower_bed": (40, 12, 0), "street_lamp": (6, 5, 0), "bike_row": (50, 10, 0), "bus": (108, 20, 1),
    "bus_stop": (50, 8, 1), "car_a": (56, 16, 0), "car_b": (56, 16, 0), "car_v": (32, 42, 0), "bollard": (6, 5, 0), "info_map": (36, 5, 1),
    "stone_sign": (54, 12, 0), "bell_pavilion": (52, 24, 0), "rail_h": (32, 5, 0), "picnic_table": (42, 16, 0), "booth_tent_a": (48, 14, 0),
    "booth_tent_b": (48, 14, 0), "banner_a": (36, 4, 1), "goal_big": (52, 14, 0), "hurdle": (18, 5, 0), "floodlight": (12, 9, 0),
    "ticket_booth": (32, 16, 1), "water_tank": (40, 18, 1), "ac_unit": (32, 11, 0), "vent": (12, 8, 0), "clothes_line": (48, 4, 0),
    "workbench": (60, 14, 0), "drill_press": (14, 9, 0), "motor_rig": (34, 12, 0), "antenna_dish": (18, 10, 0), "whiteboard": (38, 6, 1),
    "meeting_table": (62, 20, 0), "office_chair": (12, 7, 0), "guitar_stand": (10, 6, 0), "canvas_stack": (26, 8, 0), "magazine_rack": (34, 8, 0),
    "globe": (10, 7, 0), "return_box": (18, 9, 0), "rice_pot": (22, 9, 0), "mop_bucket": (14, 7, 0), "wet_sign": (8, 5, 0), "pingpong": (54, 18, 0),
    "barricade_a": (50, 16, 1), "stack_fallen": (60, 18, 0), "chair_fallen": (14, 7, 0), "beanbag": (16, 8, 0), "bleacher": (64, 22, 0), "cone": (8, 6, 0), "trolley_fallen": (26, 12, 0),
    # the fair
    "food_stall": (48, 13, 0), "drink_stall": (48, 13, 0), "game_stall": (48, 13, 0), "craft_stall": (48, 13, 0), "food_truck": (84, 18, 1), "car_c": (32, 42, 0),
    "car_d": (32, 42, 0), "ring_toss": (52, 18, 0), "dart_wall": (42, 6, 1), "parasol_a": (30, 10, 0), "parasol_b": (30, 10, 0), "stand_deck": (112, 26, 0),
    "fair_pole": (6, 4, 0), "queue_rope": (32, 4, 0), "fair_sign_a": (20, 7, 0), "fair_sign_b": (14, 6, 0), "gas_bottle": (10, 6, 0), "stage_drum": (20, 9, 0),
    "flag_stand": (8, 5, 0),
    # from the old quad
    "bench": (30, 7, 0), "bins": (28, 7, 0), "water_cooler": (14, 8, 1), "bookshelf": (30, 10, 1), "cabinet": (26, 10, 1), "shelf_low": (34, 9, 0),
    "shelf_mid": (36, 10, 1), "shelf_tools": (34, 10, 1), "vending": (22, 9, 1), "crates": (30, 16, 1), "crate_stack": (40, 14, 1), "amp": (20, 10, 0),
    "drum_kit": (34, 14, 0), "mic_stand": (4, 4, 0), "chairs_stack": (26, 12, 1), "audience_chairs": (58, 8, 0), "screen": (22, 6, 1),
    "bedroll": (32, 10, 0), "info_board": (34, 6, 1), "road_case": (34, 14, 1), "scooter": (14, 20, 0), "bikes": (40, 12, 0), "bins_big": (36, 12, 1),
    "mats": (40, 12, 0), "desk": (24, 12, 0), "tent_folded": (44, 12, 0), "curtain": (4, 34, 1), "rack": (22, 9, 1), "gas_tanks": (20, 9, 1),
    "ball_cage": (28, 14, 1), "clinic_desk": (34, 14, 0), "counter": (62, 10, 0), "palm": (8, 8, 1), "crate": (30, 16, 1),
}
# Hang on a wall (y = first floor row below it) or lie flat: no box.
LOOSE = {"projector_screen", "stock_board", "menu_board", "switch_panel", "scoreboard", "fire_box", "extinguisher", "chair_u", "chair_d", "lotus_a", "lotus_b",
         "bread_tray", "bread_bag", "phone0", "papers_a", "papers_b", "bag_lost", "fan0", "poster0", "poster1", "poster2", "hand_print", "bike_fallen"}


# --------------------------------------------------------------------------
# What has to stay free
# --------------------------------------------------------------------------
LEFT: list[str] = []                         # what soft pieces were left out, for whoever wonders
KEEP: list[tuple] = []                       # (x0, y0, x1, y1, why) in px


def keep(x0, y0, x1, y1, why):
    KEEP.append((x0 * T, y0 * T, x1 * T, y1 * T, why))


for _d in C.DOORS:
    if _d["x"] < C.M.W and _d["y"] < C.M.H and _d["id"] != "gate_s":
        continue
    _x, _y, _n = _d["x"], _d["y"], _d["size"]
    if _d["kind"] == "curtain":                   # it hangs in the room, and a bed stands right behind it
        keep(_x, _y + 2, _x + _n, _y + 5, "curtain " + _d["id"])
        continue
    if _d["axis"] == "h":
        keep(_x, _y - 2, _x + _n, _y + 5, "door " + _d["id"])
    else:
        keep(_x - 2, _y, _x + 3, _y + _n, "door " + _d["id"])
    _r = _d["rect"]
    KEEP.append((_r[0] - 19.2, _r[1] - 19.2, _r[0] + _r[2] + 19.2, _r[1] + _r[3] + 19.2, "leaf of " + _d["id"]))
for _s in C.STAIRS:
    for _e in ("a", "b"):
        KEEP.append((_s[_e][0] - 26, _s[_e][1] - 12, _s[_e][0] + 26, _s[_e][1] + 40, f"stairs {_s['id']}"))
for _k, _s in C.SPOTS.items():
    KEEP.append((_s["x"] - 14, _s["y"] + 1, _s["x"] + 14, _s["y"] + 32, "spot " + _k))
for _q in C.LOOKS:
    KEEP.append((_q["x"] - 16, _q["y"] - 30, _q["x"] + 16, _q["y"] + 12, "look-out " + _q["id"]))
for _k, (_x, _y) in C.ANCHORS.items():
    if not _k.startswith("cut_") and not (_x < C.M.W * T and _y < C.M.H * T):
        KEEP.append((_x - 12, _y - 12, _x + 12, _y + 12, "anchor " + _k))
for _x, _y in C.ROAM:
    keep(_x, _y, _x + 1, _y + 1, "post")
for _x, _y, _f in C.CROWD_STAND:
    KEEP.append((_x * T - 9, _y * T - 9, _x * T + 9, _y * T + 9, "standing visitor"))
for _p in C.CROWD_PATHS + [[(40.0, 53.0), (11.0, 90.0), (200.0, 53.0)]]:
    for _x, _y in _p:
        KEEP.append((_x * T - 13, _y * T - 13, _x * T + 13, _y * T + 13, "way of visitors"))
# 0.4: a hundred people run down here at once, and three places where they leave the campus
keep(7, 50, 25, 55, "north road, where they run")
keep(7, 50, 10, 93, "west side, where they run")
keep(1, 84, 6, 95, "way out: main gate")
keep(194, 50, 205, 56, "way out: north road")
keep(196, 111, 205, 117, "way out: south-east")
BOXES = [(p["x"] - p["bw"] / 2, p["y"] - p["bh"], p["x"] + p["bw"] / 2, p["y"], p["s"]) for p in C.PROPS if p["bw"]]


def refusal(x: float, y: float, bw: int, bh: int, own: str = "") -> str:
    a = (x * T - bw / 2, y * T - bh, x * T + bw / 2, y * T)
    for k in KEEP:
        if a[0] < k[2] and a[2] > k[0] and a[1] < k[3] and a[3] > k[1] and not (own and own in k[4]):
            return k[4]
    for b in BOXES:
        if a[0] < b[2] and a[2] > b[0] and a[1] < b[3] and a[3] > b[1]:
            return "a " + b[4]
    for yy in range(int(a[1]) // T, int(a[3] - 1) // T + 1):
        for xx in range(int(a[0]) // T, int(math.ceil(a[2]) - 1) // T + 1):
            if not (0 <= xx < C.W and 0 <= yy < C.H) or C.grid[yy][xx] != C.FREE:
                return "a wall"
    return ""


def put(name: str, x: float, y: float, soft: bool = False, own: str = "", **kw) -> bool:
    """One piece of furniture. soft = leave it out without a word when the place is taken (rows of desks);
    own = the anchor that belongs to this very thing."""
    if name in LOOSE:
        C.prop(name, x, y, 0, 0, False, **kw)
        return True
    bw, bh, tall = FOOT[name]
    why = refusal(x, y, bw, bh, own)
    if why:
        if soft:
            LEFT.append(f"{name} ({x:.1f}, {y:.1f}): {why}")
        else:
            CLASHES.append(f"{name} at ({x}, {y}): {why}")
        return False
    C.prop(name, x, y, bw, bh, bool(tall), **kw)
    BOXES.append((x * T - bw / 2, y * T - bh, x * T + bw / 2, y * T, name))
    return True


def row(name: str, xs, y: float, soft: bool = True, **kw) -> int:
    return sum(put(name, x, y, soft, **kw) for x in xs)


def grid(name: str, xs, ys, soft: bool = True) -> int:
    return sum(row(name, xs, y, soft) for y in ys)


def flo(kind, x, y, *a):
    FLOORART.append((kind, x, y, *a))


def wal(kind, x, y, *a):
    WALLART.append((kind, x, y, *a))


def words(text, x, y, big=False, size=12, painted=True):
    C.sign(text, x, y, big)
    C.SIGNS[-1].update(size=size, painted=painted)


def tube(kind, x, y, hw=40, r=130, core=60, color=(0.90, 1.0, 0.96), power=0.62):
    C.lamp(kind, x, y, hw, 1, r, core, color, power)


WARM, NEUTRAL, COOL, GOLD, GREEN = (1.0, 0.95, 0.80), (0.94, 1.0, 0.94), (0.86, 0.96, 1.0), (1.0, 0.84, 0.58), (0.82, 1.0, 0.92)


# --------------------------------------------------------------------------
# Paved ways over the lawns. The letter goes into the floor plan, so steps sound right and rain films over.
# --------------------------------------------------------------------------
def pave(x, y, w, h, letter="c"):
    C.fill(x, y, w, h, None, letter)


pave(42, 80, 3, 3)            # 教學大樓 main door to the avenue
pave(7, 74, 3, 3)             # its side door, round to the avenue
pave(7, 77, 2, 6)
pave(92, 80, 3, 3)            # 活動中心
pave(73, 66, 4, 3)
pave(66, 114, 2, 3)           # 商學院
pave(41, 120, 3, 2)
pave(73, 114, 4, 3)           # 電學大樓
pave(100, 120, 3, 2)
pave(184, 108, 3, 14)         # back door of the library
pave(171, 41, 5, 3, "i")      # into the stadium
pave(68 + 71, 98, 2, 21, "i")  # round the pond
pave(141, 101, 11, 2, "i")
pave(201, 112, 4, 4, "a")     # the road that leaves in the south-east
pave(154, 110, 15, 12, "a")   # car park, open to the south road
pave(141, 117, 11, 2, "i")
pave(139, 63, 56, 2, "i")     # garden north of the library
pave(166, 58, 3, 5, "i")
pave(144, 65, 2, 20, "i")
pave(161, 60, 13, 3, "i")
pave(42, 89, 3, 2, "c")       # openings in the palm green where people cross
pave(92, 89, 3, 2, "c")
# the oval of the track: corners of its rectangle are lawn, corners of the pitch are track
for _y in range(9, 41):
    for _x in range(150, 202):
        _cx = 167 if _x + 0.5 < 167 else (185 if _x + 0.5 > 185 else _x + 0.5)
        _r = math.hypot(_x + 0.5 - _cx, _y + 0.5 - 25)
        C.floor[_y][_x] = "g" if _r < 9 or _r > 16.1 else "r"


# --------------------------------------------------------------------------
# 教學大樓
# --------------------------------------------------------------------------
def classroom(x, w, y, cols, rows, door_side="r", note=""):
    """Front with blackboard and teacher's desk, rows of desks facing it. y = first floor row."""
    wal("blackboard", x + 2, y - 2, (w - 4) * T, note)


def corridor(kind, x0, x1, y, color):
    n = max(1, round((x1 - x0) / 9))
    for i in range(n):
        tube(kind, x0 + (i + 0.5) * (x1 - x0) / n, y + 1.4, 44, 118, 54, color, 0.56)


# 101: where the stalls kept their things and had their lunch
wal("blackboard", 13, 60, 8 * T, "校慶加油")
wal("aircon", 22, 60)
put("teacher_desk", 18.6, 63.9)
put("crate_stack", 22.6, 63.0)
put("crates", 12.2, 63.1)
for _x, _y in ((12.5, 65.9), (13.7, 65.9), (18.5, 66.9), (19.7, 66.9), (12.5, 68.9), (13.7, 68.9), (16.5, 68.9), (17.7, 68.9), (22.5, 66.9)):
    put("school_desk", _x, _y, True)
put("chairs_stack", 23.1, 69.6, True)
flo("papers", 16, 66.4, 7, 34, "a")
flo("spill", 14.9, 66.6, "#8a4a34", 5)
flo("confetti", 11, 63, 12 * T, 6 * T, 70)
put("bread_bag", 13.1, 65.45)
put("bread_tray", 19.1, 66.4)
put("bag_lost", 21.4, 65.3)
# 102: an ordinary classroom, chairs still pushed back
wal("blackboard", 27, 60, 9 * T, "期中考範圍")
wal("clock", 26, 60)
wal("aircon", 36, 60)
put("teacher_desk", 33.0, 63.9)
put("podium", 28.5, 63.9)
grid("school_desk", (25.6, 27.5, 29.5, 31.5, 33.5, 36.5), (65.9, 67.9, 69.9))
flo("papers", 31, 65.6, 6, 30, "b")
put("bag_lost", 36.3, 64.9)
# 103: the film club shows its year
wal("curtain_wall", 49.2, 60, 20, "#39445c")
wal("curtain_wall", 56.4, 60, 14, "#39445c")
put("projector_screen", 53.0, 62.0)
put("osc_cart", 53.5, 68.6)
for _y in (65.6, 67.1):
    row("audience_chairs", (51.1, 56.0), _y)
flo("cable", 53.5, 68.6, ((0, 1.0), (4.6, 0)))
# washroom
wal("mirror", 61.2, 60, 38)
put("basin_row", 62.5, 63.0)
put("toilet_stall", 64.8, 63.2)
put("toilet_stall", 66.25, 63.2)
put("mop_bucket", 61.7, 69.7)
put("wet_sign", 66.2, 67.4)
flo("grating", 63.5, 66.2, 18)
# hall
put("trophy_case", 46.2, 63.0)
put("plant_tall", 47.4, 63.9)
put("sofa", 40.6, 68.6)
put("coffee_table", 40.6, 70.2)
wal("bunting", 11.2, 71, 8 * T, 1)
wal("bunting", 23, 71, 10 * T, 1)
wal("bunting", 53, 71, 9 * T, 1)
for _x in (15.0, 24.4, 30.6, 37.0, 57.0):
    wal("inner_window", _x, 71, 40 if _x != 37.0 else 26)
for _x, _n in ((22.4, 2), (36.2, 1), (48.6, 1), (60.2, 2)):
    for _i in range(_n):
        wal("poster", _x + _i * 0.8, 71, _i)
row("bench", (17.5, 24.5, 57.5), 73.9, False)
put("water_cooler", 31.6, 73.9)
put("plant_pot", 37.6, 73.9)
put("plant_pot", 61.2, 73.9)
wal("exit_plate", 38.0, 71, "r")
put("fire_box", 26.0, 73.05)
flo("papers", 41, 75, 5, 40, "hall")
flo("floor_arrow", 40.9, 74.6, "r")
for _t, _x in (("101", 19.0), ("102", 32.9), ("103", 48.7), ("洗手間", 61.3)):
    words(_t, _x, 71)
words("教學大樓", 37.9, 78, True, 24)
words("教務處→", 47.1, 78, False)
corridor("teach", 11, 67, 73, WARM)
for _x, _y in ((14.5, 64), (20.5, 64), (28, 64), (34.5, 64), (43.5, 64.4), (52, 64), (57.5, 64), (64, 64.6)):
    tube("teach", _x, _y, 40, 126, 58, NEUTRAL)

# second floor. 201: the haunted house of the photography club, black plastic and piled desks
wal("curtain_wall", 3.2, 132, 60, "#2f2838")
wal("curtain_wall", 11.0, 132, 76, "#2f2838")
wal("blackboard", 7.2, 132, 3.6 * T, "鬼屋")
put("barricade_a", 5.0, 136.9)
put("stack_fallen", 13.6, 139.0)
put("hand_print", 5.2, 134.0)
put("hand_print", 14.4, 134.0)
put("barricade_a", 13.9, 136.9)
put("screen", 11.0, 135.4)
put("bust", 6.5, 139.6)
put("bust", 15.2, 135.0)
put("school_desk", 3.7, 140.9)
flo("rug", 11.4, 138.6, 40, 44, "#3a2a34", "#8a3a3a")
flo("confetti", 3, 136, 12 * T, 5 * T, 26)
flo("footprints", 12.8, 141.2, -9, -10, 9, "#4c3a66")
# 202: computers
wal("whitewall", 21, 132, 5 * T, "pc")
wal("aircon", 28, 132)
wal("fusebox", 18.0, 132)
grid("pc_desk", (18.4, 22.5), (136.9, 139.6))
put("pc_desk", 26.4, 136.9, True)
for _x, _y in ((18.0, 138.0), (19.4, 140.7), (22.4, 138.0), (22.9, 140.7), (26.2, 138.0)):
    put("office_chair", _x, _y)
put("photocopier", 29.0, 135.0)
flo("cable", 18, 137, ((0, 3.8),))
# hall
put("bench", 32.3, 139.2)
put("bench", 38.0, 139.2)
wal("map_plate", 35.0, 132)
# 203
wal("blackboard", 42.4, 132, 8 * T, "社團徵新")
wal("clock", 41.3, 132)
put("teacher_desk", 49.0, 135.9)
put("globe", 51.2, 135.0)
grid("school_desk", (41.6, 43.5, 45.5, 47.5, 49.5, 51.4), (137.9, 139.9, 141.9))
flo("papers", 47, 138.8, 5, 24, "203")
put("bag_lost", 48.6, 139.2)
# staff room
wal("shelf_wall", 56.4, 132, 2.4 * T)
put("office_desk", 54.2, 137.95)
put("office_desk", 54.2, 139.9)
put("office_chair", 53.8, 138.75)
put("office_chair", 57.6, 138.2)
put("photocopier", 58.0, 135.0)
flo("papers", 56, 139.2, 6, 18, "office")
# corridor
for _x in (4.0, 14.6, 21.0, 45.0, 50.6):
    wal("inner_window", _x, 143, 40)
wal("bunting", 14.4, 143, 11 * T, 1)
wal("poster", 10.3, 143, 5, True)
wal("poster", 47.6, 143, 6)
wal("poster", 57.6, 143, 7)
row("bench", (17.5, 22.5, 52.5), 145.9, False)
put("water_cooler", 30.5, 145.9)
flo("papers", 30, 147.5, 6, 60, "2f")
for _t, _x in (("201", 11.0), ("202", 25.0), ("203", 40.9), ("辦公室", 53.3)):
    words(_t, _x, 143)
corridor("teach", 3, 59, 145, NEUTRAL)
for _x, _y in ((6.5, 136.4), (12.5, 136.4), (20.5, 136.4), (26.5, 136.4), (35.5, 136.6), (44, 136.4), (49, 136.4), (56, 136.6)):
    tube("teach", _x, _y, 40, 126, 58, NEUTRAL if _x != 6.5 and _x != 12.5 else (1.0, 0.62, 0.56), 0.62 if _x > 13 else 0.34)

# third floor. 301: rehearsal
wal("whitewall", 68.4, 132, 3.6 * T, "notes")
put("piano", 69.4, 137.6)
put("chair_u", 68.8, 138.8)
put("drum_kit", 75.4, 135.5)
put("amp", 73.4, 135.0)
for _x, _y in ((66.4, 139.4), (68.0, 140.6), (72.4, 140.7), (66.0, 141.4)):
    put("music_stand", _x, _y)
for _x, _y in ((65.8, 140.0), (67.4, 141.2), (72.0, 139.9)):
    put("chair_u", _x, _y, True)
put("guitar_stand", 68.0, 135.0)
put("guitar_stand", 72.0, 135.0)
put("mic_stand", 73.5, 137.4)
flo("rug", 72.6, 134.9, 62, 38, "#6e3340", "#d6a870")
flo("cable", 73.4, 135.2, ((0.6, 1.5), (-1.1, 0.8)))
flo("papers", 67, 140.4, 7, 20, "score")
# 302: drawing from life
wal("whitewall", 82, 132, 3 * T, "art")
wal("photo_row", 78.4, 132, 3)
put("bust", 84.5, 137.6)
for _x, _y in ((82.4, 136.4), (86.6, 136.4), (82.0, 138.9), (87.4, 138.9), (83.4, 140.8), (85.6, 140.8)):
    put("easel", _x, _y)
put("canvas_stack", 79.4, 135.0)
put("canvas_stack", 90.0, 137.0)
put("plant_pot", 90.4, 141.4)
flo("splats", 79, 136, 11 * T, 5 * T + 8, 60)
flo("papers", 84.5, 139.0, 5, 40, "sketch")
# hall and corridor
put("sofa", 94.4, 135.2)
put("coffee_table", 94.4, 136.8)
put("plant_tall", 92.6, 134.95)
wal("photo_row", 93.0, 132, 4)
put("easel", 97.0, 139.4)
put("easel", 93.4, 140.4)
for _x in (65.6, 84.0):
    wal("inner_window", _x, 143, 44)
wal("bunting", 82.4, 143, 9 * T, 1)
wal("poster", 77.3, 143, 9, True)
wal("photo_row", 87.6, 143, 4)
row("bench", (67.6, 86.2), 145.9, False)
put("plant_pot", 64.6, 145.9)
put("bins", 90.0, 145.9)
flo("papers", 76, 147.4, 5, 50, "3f")
for _t, _x in (("301 音樂", 70.6), ("302 美術", 88.0)):
    words(_t, _x - 0.2 if _x > 80 else _x, 143)
corridor("teach", 64, 103, 145, NEUTRAL)
for _x, _y in ((67.5, 136.4), (73.5, 136.4), (81, 136.4), (87.5, 136.4), (97.5, 136.6)):
    tube("teach", _x, _y, 40, 126, 58, WARM)
# terrace: tanks, machines, and the corner where a few people used to sit
put("water_tank", 106.4, 136.2)
put("water_tank", 109.4, 136.2)
row("ac_unit", (112.8, 115.2, 117.6), 135.4, False)
put("ac_unit", 112.8, 137.1)
put("vent", 105.4, 139.6)
put("vent", 114.6, 144.6)
put("vent", 107.5, 144.0)
put("antenna_dish", 118.6, 137.4, True)
put("clothes_line", 108.6, 140.6)
put("sofa", 115.6, 139.4)
put("beanbag", 114.4, 141.3)
put("plant_pot", 118.6, 139.0, True)
put("crates", 107.4, 148.6)
flo("papers", 115.4, 141.6, 4, 16, "roof")
flo("leaves", 104, 134, 16 * T, 15 * T, 50)
C.lamp("teach", 104.4, 144.6, 4, 1, 90, 30, WARM, 0.5)

# --------------------------------------------------------------------------
# 學生活動中心
# --------------------------------------------------------------------------
wal("hatch", 84.0, 60, 6 * T)
wal("hatch", 91.5, 60, 6 * T)
wal("hatch", 99.0, 60, 6 * T)
for _x in (87.0, 94.5, 102.0):
    put("menu_board", _x, 62.0)
wal("clock", 90.4, 60)
wal("bunting", 78.4, 60, 5 * T, 1)
row("canteen_counter", (86, 90, 94, 98, 102), 64.9, False)
put("rice_pot", 105.2, 64.9)
put("tray_rack", 83.0, 64.9)
row("canteen_table", (82, 87, 97, 102), 68.9)
row("canteen_table", (82, 87, 98, 103), 71.9)
row("canteen_table", (82, 87, 98, 103), 74.9)
put("bins", 107.0, 63.0)
put("water_cooler", 78.6, 63.0)
put("plant_tall", 79.0, 71.0)
put("plant_tall", 107.4, 71.0)
put("plant_pot", 91.0, 76.6, True)
put("plant_pot", 96.0, 76.6, True)
put("wet_sign", 89.6, 70.4)
put("banner_a", 106.6, 68.4)
flo("tactile", 93, 73, 1, 4)
flo("spill", 89.4, 70.2, "#9a5a3a", 7)
flo("papers", 95, 69.6, 6, 50, "canteen")
flo("confetti", 90, 66, 8 * T, 9 * T, 60)
for _y in (64, 68.6, 73.2):
    for _x in (83, 94, 105):
        tube("union", _x, _y, 48, 140, 64, WARM, 0.60)
# kitchen
wal("pipes", 111, 60, 19 * T)
wal("hooks", 119.6, 60, 40)
put("stove", 116.4, 63.0)
put("stove", 119.0, 63.0)
put("kitchen_sink", 122.4, 63.0)
put("tray_rack", 128.9, 63.0)
put("canteen_counter", 117.0, 65.9)
put("canteen_counter", 121.0, 66.0, True)
put("rice_pot", 125.4, 65.9)
put("rice_pot", 127.0, 65.9)
put("mop_bucket", 129.2, 67.6)
flo("grating", 114, 64.4, 9 * T, 6)
flo("spill", 118.4, 64.3, "#8a6a4a", 5)
for _x in (115.5, 125):
    tube("union", _x, 64.6, 44, 128, 60, COOL)
# club room: banners were painted here until this morning
wal("shelf_wall", 117.6, 69, 3 * T)
wal("corkboard", 121.0, 69, 4 * T)
wal("bunting", 111.4, 69, 3.6 * T, 2)
put("whiteboard", 124.0, 72.3)
put("meeting_table", 119.6, 74.4)
put("beanbag", 114.5, 75.9)
put("beanbag", 116.0, 76.7)
put("guitar_stand", 112.6, 72.0)
put("sofa", 124.0, 76.8)
put("chair_fallen", 117.5, 75.9)
put("guitar_stand", 129.4, 73.4)
put("road_case", 128.6, 72.2, True)
flo("splats", 116, 73, 7 * T, 3 * T, 26)
flo("papers", 119, 75.2, 7, 30, "club")
for _x in (115, 125):
    tube("union", _x, 73.4, 44, 126, 58, WARM)
words("廚房", 108.6, 60)
words("學生活動中心", 88.9, 78, True)
words("校慶美食區", 97.4, 78, False)

# --------------------------------------------------------------------------
# 商學院
# --------------------------------------------------------------------------
# lecture hall in tiers
wal("curtain_wall", 11.2, 100, 60, "#6e2f3c")
wal("curtain_wall", 31.2, 100, 60, "#6e2f3c")
wal("blackboard", 16, 100, 4.6 * T, "")
wal("blackboard", 26, 100, 4.6 * T, "")
put("projector_screen", 23.4, 102.0)
put("podium", 26.4, 103.9)
put("teacher_desk", 21.4, 103.9)
row("lecture_row", (14, 18), 105.9)
row("lecture_row", (24, 28, 33), 105.9)
row("lecture_row", (14, 18), 107.9)
row("lecture_row", (24, 33), 107.9)
row("lecture_row", (14, 18), 109.8)
row("lecture_row", (24, 33), 109.8)
flo("papers", 21, 106.8, 8, 40, "lecture")
for _x in (15.5, 23, 30.5):
    tube("biz", _x, 104, 50, 140, 62, WARM, 0.56)
# hall
put("reception", 44.6, 105.0)
put("office_chair", 44.6, 103.6)
put("trophy_case", 43.4, 103.0)
put("plant_tall", 48.5, 103.0)
put("sofa", 40.4, 108.4)
put("coffee_table", 40.4, 110.2)
put("armchair", 38.0, 109.2)
flo("rug", 37.0, 107.0, 5.4 * T, 3.6 * T, "#35405c", "#cfa858")
put("magazine_rack", 47.4, 109.0)
wal("photo_row", 45.0, 100, 3, "#cfa858")
tube("biz", 42.5, 104.4, 50, 136, 62, GOLD, 0.60)
tube("biz", 42.5, 109.6, 50, 126, 56, GOLD, 0.52)
# lounge: coffee bar and soft corners
wal("photo_row", 57.4, 100, 3, "#cfa858")
wal("shelf_wall", 61.0, 100, 3.6 * T)
put("counter", 62.0, 104.9)
put("rice_pot", 58.5, 103.0)
put("sofa", 58.0, 105.9)
put("coffee_table", 57.5, 107.9)
put("sofa", 62.6, 108.9)
put("coffee_table", 62.6, 109.95, True)
put("beanbag", 58.5, 109.8)
put("plant_tall", 64.4, 106.0)
put("plant_pot", 50.5, 109.7)
put("magazine_rack", 54.6, 103.0)
flo("rug", 55.2, 104.9, 6 * T, 3.4 * T, "#7a5a3c", "#e4c48a")
flo("papers", 58.4, 107.6, 4, 24, "lounge")
for _x in (54, 61):
    tube("biz", _x, 105, 40, 124, 56, GOLD, 0.60)
# corridor
wal("photo_row", 20.4, 111, 5, "#cfa858")
wal("inner_window", 12.0, 111, 40)
wal("inner_window", 56.2, 111, 40)
row("bench", (13.5, 21.5), 113.9, False)
put("plant_pot", 34.6, 113.9)
put("plant_pot", 50.4, 113.9)
put("bins", 62.0, 113.9, True)
put("fire_box", 26.6, 113.05)
words("階梯講堂", 33.4, 111)
words("交誼廳", 50.4, 111)
words("商學院", 39.4, 118, True)
corridor("biz", 11, 65, 113, GOLD)

# second floor. Case room
wal("whitewall", 12.4, 155, 5 * T, "case")
put("projector_screen", 8.4, 157.0)
row("meeting_table", (7, 11, 15), 159.9, False)
row("meeting_table", (7, 11), 163.9, False)
put("whiteboard", 18.5, 158.9)
for _x, _y in ((5.5, 160.9), (8.5, 160.9), (12.5, 160.9), (16.5, 160.9), (10.5, 164.9)):
    put("office_chair", _x, _y)
put("plant_tall", 25.9, 158.0)
put("cabinet", 23.6, 158.0)
put("sofa", 25.0, 163.9)
flo("papers", 12, 161.9, 7, 46, "case")
wal("shelf_wall", 19.4, 155, 4.2 * T)
for _x in (7, 15, 23):
    tube("biz", _x, 159, 46, 132, 60, NEUTRAL)
# hall
put("sofa", 35.0, 158.0)
put("armchair", 37.5, 159.9)
put("coffee_table", 34.5, 159.9)
put("photocopier", 39.4, 158.0)
put("magazine_rack", 38.6, 163.4)
flo("rug", 32.6, 156.9 + 0.3, 5.6 * T, 3.4 * T, "#35405c", "#cfa858")
wal("photo_row", 34.8, 155, 4, "#cfa858")
tube("biz", 34.5, 159.4, 50, 134, 60, GOLD, 0.58)
# investment club: the tape stopped at half past one
put("stock_board", 46.4, 157.0)
put("stock_board", 50.6, 157.0)
put("stock_board", 54.8, 157.0)
grid("pc_desk", (51.5, 55.5), (159.9, 162.9))
put("pc_desk", 44.5, 159.9)
for _x, _y in ((51.0, 160.9), (55.8, 160.9), (51.6, 163.9), (44.5, 160.9)):
    put("office_chair", _x, _y)
put("whiteboard", 48.5, 158.9)
put("globe", 42.6, 158.0)
put("plant_pot", 56.4, 158.0)
flo("papers", 48.5, 162.6, 9, 30, "stock")
for _x in (45, 53):
    tube("biz", _x, 159, 40, 126, 58, NEUTRAL)
# corridor
wal("photo_row", 8.0, 166, 5, "#cfa858")
wal("inner_window", 14.0, 166, 44)
wal("inner_window", 48.6, 166, 44)
wal("poster", 25.4, 166, 4, True)
row("bench", (9.0, 16.0, 51.0), 168.9, False)
put("plant_pot", 5.0, 168.9)
put("plant_pot", 55.9, 168.9)
put("bins", 41.4, 168.9)
words("個案教室", 5.6, 166)
words("投資社", 42.6, 166)
corridor("biz", 3, 57, 168, GOLD)

# --------------------------------------------------------------------------
# 電學大樓
# --------------------------------------------------------------------------
wal("whitewall", 86, 100, 5 * T, "ohm")
wal("fusebox", 92.4, 100)
wal("poster", 82.4, 100, 11)
grid("lab_bench", (81, 86, 91), (105.9,))
grid("lab_bench", (81, 86), (108.9,))
put("osc_cart", 94.0, 103.0)
put("osc_cart", 83.6, 103.0)
put("shelf_metal", 91.2, 103.0, True)
put("office_chair", 80.6, 107.0)
put("office_chair", 86.6, 107.0)
put("office_chair", 91.4, 107.0, True)
flo("cable", 81, 106, ((2.6, 0), (0, 3)))
flo("papers", 88, 107.2, 5, 30, "lab")
for _x in (82, 90):
    tube("ee", _x, 104.6, 44, 130, 60, COOL)
# hall: what the machine shop is proud of
put("trophy_case", 103.6, 103.0)
put("motor_rig", 104.6, 107.4)
flo("tape", 103.0, 106.1, 52, 28)
put("plant_tall", 106.4, 103.9)
put("info_board", 97.4, 108.4)
tube("ee", 101.5, 104.4, 46, 134, 60, COOL)
# workshop
wal("pipes", 108, 100, 13 * T)
put("switch_panel", 123.4, 102.0)
put("switch_panel", 125.0, 102.0)
put("drill_press", 116.2, 103.2)
put("drill_press", 121.8, 103.2)
put("solder_bench", 116.0, 106.3)
put("solder_bench", 121.0, 106.3, True)
put("transformer", 129.0, 106.2)
put("motor_rig", 124.8, 106.4)
put("cable_reel", 128.6, 109.6)
put("cable_reel", 127.2, 109.7)
put("cable_reel", 109.0, 105.2)
put("workbench", 118.0, 109.6)
put("gas_tanks", 109.0, 103.2)
flo("spill", 124.4, 108.2, "#3a3440", 7)
flo("spill", 114.8, 107.6, "#3a3440", 5)
flo("cable", 121.4, 106.4, ((0, 1.8), (3.4, 0), (0, -0.9)), "#c94c28")
for _x in (112.5, 119, 126):
    tube("ee", _x, 104.8, 44, 130, 60, NEUTRAL)
# corridor
wal("inner_window", 80.4, 111, 44)
wal("inner_window", 114.2, 111, 44)
wal("inner_window", 124.6, 111, 44)
wal("corkboard", 84.6, 111, 3 * T)
wal("fusebox", 95.0, 111)
wal("poster", 107.6, 111, 8, True)
wal("poster", 119.6, 111, 9, True)
row("bench", (87.0, 117.0), 113.9, False)
put("plant_pot", 95.4, 113.9)
put("plant_pot", 108.0, 113.9, True)
put("bins", 126.4, 113.9)
put("water_cooler", 119.6, 113.9)
put("fire_box", 121.0, 113.05, True)
words("E101", 88.9, 111)
words("E102", 109.0 - 0.2, 111)
words("電學大樓", 105.4, 118, True)
corridor("ee", 78, 130, 113, COOL)

# second floor. 201: somebody has been living in this laboratory for a while
wal("whitewall", 129.4, 132, 4 * T, "radio")
wal("fusebox", 127.0, 132)
wal("map_plate", 134.6, 132)
wal("shelf_wall", 137.0, 132, 4.4 * T)
put("lab_bench", 133.4, 136.6)
put("solder_bench", 137.6, 137.0)
put("antenna_dish", 126.0, 135.2)
put("osc_cart", 135.8, 135.2)
put("server_rack", 141.2, 135.0)
put("server_rack", 139.6, 135.0)
put("lab_bench", 128.4, 141.6, True)
put("bedroll", 134.0, 141.7)
put("bread_bag", 132.4, 141.4)
put("office_chair", 133.0, 137.8, True)
put("cable_reel", 125.8, 137.4)
flo("cable", 126, 135.6, ((0, 1.6), (4.8, 0), (0, -0.9)), "#c94c28")
flo("cable", 135.8, 135.6, ((0, 3.2), (4.0, 0)))
flo("papers", 130, 137.4, 8, 24, "zhe")
for _x in (129.5, 137):
    tube("ee", _x, 136.2, 44, 130, 60, COOL)
# hall
put("sofa", 150.0, 135.2)
put("plant_tall", 153.0, 135.0)
put("whiteboard", 151.0, 140.4)
tube("ee", 148.5, 136.4, 46, 134, 60, COOL)
# server room
put("switch_panel", 160.4, 134.0)
put("switch_panel", 162.0, 134.0)
wal("aircon", 165, 132)
wal("aircon", 170, 132)
row("server_rack", (165.8, 167.1, 168.4, 171.5), 135.0)
row("server_rack", (163.8, 165.1, 169.5, 170.8, 172.1), 138.0)
row("server_rack", (163.8, 165.1, 169.5, 170.8, 172.1), 140.9)
put("ac_unit", 175.6, 141.6)
put("office_desk", 156.6, 138.4)
put("office_chair", 156.6, 139.6)
flo("cable", 162, 138.6, ((5.2, 0), (0, 2.6), (6, 0)), "#345f8a")
for _x in (160, 167, 173.5):
    tube("ee", _x, 136.6, 44, 128, 58, COOL)
# corridor
wal("inner_window", 126.4, 143, 44)
wal("inner_window", 164.0, 143, 44)
wal("inner_window", 171.0, 143, 44)
wal("corkboard", 131.0, 143, 3 * T)
wal("poster", 161.4, 143, 13, True)
row("bench", (127.8, 166.0), 145.9, False)
put("bins", 134.6, 145.9)
put("plant_pot", 154.6, 145.9)
put("plant_pot", 176.4, 145.9)
put("book_cart", 173.6, 145.9)
words("E201", 135.7 - 0.2, 143)
words("機房", 155.7, 143)
corridor("ee", 125, 177, 145, COOL)

# --------------------------------------------------------------------------
# 總圖書館
# --------------------------------------------------------------------------
row("stack", (155, 159, 163), 74.0, False)
row("stack", (170, 174, 178, 182), 74.0, False)
put("stack", 190.4, 74.0)
row("stack", (156, 160, 164), 77.9)
row("stack", (170, 174, 178), 77.9)
row("stack", (184, 188), 77.9)
row("stack", (156, 160), 81.9)
row("stack", (170, 174, 178), 81.9)
row("stack", (184, 188), 81.9)
put("study_table", 191.0 - 0.4, 84.4, True)
put("book_cart", 167.0, 79.9)
put("book_cart", 180.6, 76.0)
put("globe", 154.0, 84.4)
put("shelf_low", 182.0, 84.6, True)
wal("clock", 167.0, 71)
flo("border", 153, 73, 40 * T, 12 * T)
flo("papers", 169, 79.8, 5, 30, "stacks")
for _x in (158, 166.5, 175, 184.5):
    for _y in (75.4, 80):
        tube("lib", _x, _y, 40, 126, 58, GOLD, 0.54)
words("書庫", 162.4, 86)
# hall
wal("photo_row", 154.6, 86, 4)
wal("photo_row", 168.4, 86, 2)
put("reception", 169.0, 91.4)
put("office_chair", 169.0, 90.0, True)
row("card_gate", (161.4, 169.6), 91.0)
put("return_box", 156.4, 88.95)
put("magazine_rack", 159.2, 88.95)
put("book_cart", 171.6, 89.0, True)
put("plant_tall", 177.9, 94.9)
put("plant_tall", 153.6, 94.9)
put("sofa", 172.6, 94.9)
put("armchair", 175.4, 94.6)
put("globe", 170.0, 94.9, True)
put("info_board", 164.4, 95.0)
flo("rug", 153.2, 89.2, 34, 44, "#6e3a30", "#d6a870")
for _x in (157, 165, 174):
    tube("lib", _x, 90.4, 44, 130, 60, WARM)
# office
wal("shelf_wall", 185.0, 86, 7 * T)
put("office_desk", 185.4, 91.4)
put("office_desk", 189.2, 91.4)
put("book_cart", 191.6, 92.6)
put("office_chair", 185.4, 92.5)
put("office_chair", 189.4, 92.5)
put("photocopier", 191.6, 89.0)
put("book_cart", 184.0, 94.8)
put("shelf_metal", 181.6, 95.6, True)
flo("papers", 187, 93.4, 6, 26, "libdesk")
tube("lib", 186.5, 90.6, 44, 128, 60, WARM)
# study room
row("stack", (163.4, 167.4, 171.4, 175.4, 179.4), 100.0)
row("study_table", (155, 163, 168, 173, 179.4, 190), 102.9)
put("plant_tall", 192.4, 100.0)
put("plant_pot", 182.6, 100.0)
flo("border", 153, 99, 40 * T, 6 * T)
flo("papers", 170, 103.8, 6, 60, "study")
for _x in (157, 166, 176, 187):
    tube("lib", _x, 101.4, 44, 126, 58, GOLD, 0.56)
words("自習室", 162.6, 97)
words("總圖書館", 182.0, 106, True)

# second floor: reading room under high shelves
row("stack", (64, 68, 72, 76), 158.0)
row("stack", (88, 92, 96, 100), 158.0)
row("stack", (65, 69), 161.9)
row("stack", (95, 99), 161.9)
grid("study_table", (75, 80), (162.9, 166.9))
grid("study_table", (86, 91), (162.9, 166.9))
flo("rug", 72.0, 169.7, 6.4 * T, 1.6 * T, "#6e3a30", "#d6a870")
flo("rug", 88.0, 169.7, 4.6 * T, 1.6 * T, "#6e3a30", "#d6a870")
row("study_table", (66,), 166.9)
row("study_table", (98,), 166.9)
put("sofa", 72.6, 170.7)
put("coffee_table", 75.0, 170.8)
put("armchair", 77.0, 170.6)
put("sofa", 88.6, 170.7)
put("coffee_table", 91.0, 170.8)
put("globe", 78.6, 158.0)
put("book_cart", 83.0, 164.6)
put("plant_tall", 62.6, 170.9)
put("plant_tall", 101.3, 170.9)
flo("border", 62, 157, 40 * T, 15 * T, "#d8c27a")
flo("papers", 84, 167.6, 8, 60, "read")
wal("clock", 79.2, 155)
for _x in (66, 74, 82, 90, 98):
    for _y in (160.4, 166):
        tube("lib", _x, _y, 40, 128, 58, GOLD, 0.54)

# --------------------------------------------------------------------------
# 體育中心
# --------------------------------------------------------------------------
# fitness
wal("mirror", 103.4, 4, 13 * T)
row("treadmill", (106.5, 108.5, 110.5, 114.5), 9.3)
row("exercise_bike", (112.6, 116.5), 8.0)
put("bench_press", 99.2, 10.6)
put("bench_press", 99.2, 13.6)
put("bench_press", 106.0, 13.2)
put("punch_bag", 109.6, 13.6)
put("punch_bag", 111.6, 16.4)
put("yoga_mats", 116.0, 16.4)
put("yoga_mats", 114.2, 16.6)
put("gym_bench", 106.4, 16.6)
put("water_cooler", 97.7, 7.0)
for _x in (101, 108, 115):
    tube("sport", _x, 8.6, 46, 134, 62, COOL)
tube("sport", 108, 13.6, 46, 126, 56, COOL)
# lockers and showers
put("gym_bench", 99.4, 24.8)
put("gym_bench", 103.6, 24.8)
put("bins", 97.9 + 0.4, 29.6)
put("mop_bucket", 106.6, 29.7)
flo("grating", 103, 26.2, 30, 7)
flo("grating", 111.4, 22.3, 6.4 * T, 6)
flo("spill", 115.0, 24.4, "#8fb7b2", 14)
flo("footprints", 113.6, 24.4, -12, 3, 9, "#7aa49e")
put("basin_row", 117.2, 29.7, True)
put("wet_sign", 111.6, 27.6)
put("yoga_mats", 98.0, 23.0, True)
tube("sport", 102.5, 23.6, 44, 124, 58, COOL)
tube("sport", 114, 24.6, 36, 118, 52, GREEN)
# court
wal("flags", 122.4, 4, 5)
wal("flags", 135.0, 4, 5)
put("scoreboard", 132.0, 6.0)
put("hoop_l", 121.0, 18.4)
put("hoop_r", 143.0, 18.4)
row("bleacher", (125, 129, 135, 139), 8.4, False)
put("net_post", 123.4, 27.8)
put("net_post", 124.4, 27.8)
row("gym_bench", (126.2, 136.4, 139.6), 28.6, False)
put("ball_cage", 121.4, 28.4)
put("mats", 142.4, 28.9)
for _x in (126, 138):
    for _y in (10, 17, 25):
        tube("sport", _x, _y, 60, 160, 74, NEUTRAL, 0.58)
# hall
put("reception", 113.6, 36.4)
put("office_chair", 113.6, 35.0)
row("trophy_case", (107.6, 110.2, 122.6, 125.2), 34.0, False)
put("vending", 99.8 + 1.2, 34.0, True)
put("sofa", 138.0, 35.9)
put("coffee_table", 138.0, 37.9)
put("armchair", 140.5, 36.9)
put("pingpong", 127.0, 38.2)
put("info_map", 116.6, 34.2)
put("plant_tall", 143.0, 34.0)
put("plant_tall", 97.8, 39.6)
put("plant_tall", 116.4, 40.2, True)
put("plant_tall", 122.6, 40.2, True)
put("bench", 101.6, 39.9)
put("bench", 104.4, 39.9)
put("bench", 136.0, 39.9)
put("ball_rack", 134.4, 34.0, True)
put("banner_a", 118.9 - 1.2, 36.6, True)
wal("photo_row", 110.8, 31, 4)
wal("flags", 135.4, 31, 6)
wal("clock", 119.4, 31)
wal("poster", 106.2, 31, 4, True)
flo("confetti", 112, 34, 16 * T, 6 * T, 70)
for _x in (102, 111.5, 121, 130.5, 139):
    tube("sport", _x, 36.4, 48, 134, 62, COOL)
words("更衣室", 100.2, 31)
words("體育館", 128.2, 31)
words("體育中心", 115.7, 42, True)


# --------------------------------------------------------------------------
# Out of doors
# --------------------------------------------------------------------------
def street_lamp(x, y):
    if put("street_lamp", x, y, True):
        C.lamp("street", x, y - 3.4, 2, 1, 112, 34, (1.0, 0.86, 0.60), 0.62)


# the stone with the name stands where the green begins
put("stone_sign", 18.6, 89.9)
words("洛克大學", 18.6, 88.65, painted=False)      # cut into the stone: the view writes it on the sprite
# palms: two rows on the green in the middle of the avenue, set off against each other
for _i in range(16):
    for _x, _y in ((18.5 + _i * 7.5, 89.7), (22.2 + _i * 7.5, 90.9)):
        if _x < 133 and not (40.6 < _x < 46.6 or 90.6 < _x < 96.6 or 66 < _x < 75):
            put("royal_palm", _x, _y, True)
put("royal_palm", 141.4, 89.9, True)
put("royal_palm", 143.2, 90.8, True)
# street lamps
for _x in (12.5, 26.2, 45.4, 52.0, 70.6, 90.4, 97.2, 110.6, 126.4):
    street_lamp(_x, 83.6)
for _x in (15.5, 28.5, 43.2, 54.5, 67.5, 80.5, 93.4, 104.5, 117.5, 130.5):
    street_lamp(_x, 96.7)
for _x in (13.5, 35.5, 54.5, 75.5, 97.5, 118.5, 141.5, 170.5):
    street_lamp(_x, 56.8)
for _x in (12.5, 34.5, 56.5, 79.5, 97.5, 118.5, 143.5, 178.0):
    street_lamp(_x, 121.6)
for _x in (74.6, 140.6):
    for _y in (62.6, 74.6, 104.6, 112.6):
        street_lamp(_x - (7.2 if _y in (62.6, 104.6) else 0), _y)
for _y in (67.6, 86.6, 104.6):
    street_lamp(195.4, _y)
for _x in (97.5, 109.5, 128.5, 141.5, 153.5, 166.0, 184.0):
    street_lamp(_x, 44.9)
# main gate
put("ticket_booth", 12.0, 97.0)
for _y in (87.0, 92.0):
    put("bollard", 10.7, _y, True)
put("info_map", 12.0, 84.0)
# festival booths along the front of both halls: groups of three with gaps to run through
_row = iter("booth_tent_a food_stall stall1 drink_stall game_stall booth_tent_b craft_stall food_stall stall2 drink_stall craft_stall booth_tent_a game_stall "
            "food_stall booth_tent_b craft_stall game_stall food_stall drink_stall craft_stall".split())
for _x0, _n in ((14.8, 3), (28.6, 3), (50.6, 1), (55.0, 3), (77.4, 3), (100.8, 3), (114.4, 3), (128.6, 1)):
    for _i in range(_n):
        put(next(_row), _x0 + _i * 4.0, 82.6, True)
for _x in (11.4, 47.2, 73.4):
    put("banner_a", _x, 82.8, True)
flo("confetti", 12, 80, 118 * T, 5 * T, 900)
for _x in (13.5, 25, 51, 60, 80, 104, 116, 126):
    flo("papers", _x, 83.6, 5, 44, "booth")
for _x in (18.2, 30.2, 51, 61, 80, 104.2, 116.2, 125.4):
    C.lamp("street", _x, 81.6, 60, 1, 74, 26, GOLD, 0.50)
# south side of the avenue: tables under the trees, bicycles
for _x in (21.0, 27.6, 54.0, 60.6, 81.0, 87.6, 106.4, 119.6):
    put("picnic_table", _x, 98.6, True)
for _x in (34.0, 47.6, 100.6, 126.4):
    put("bike_row", _x, 98.5, True)
for _x in (37.8, 64.4, 97.6, 130.0):
    put("flower_bed", _x, 98.4, True)
for _x in (18.2, 58.0, 116.4):
    put("bench", _x, 96.7, True)
for _x in (30.6, 66.0, 110.0):
    put("bins", _x, 96.6, True)
# trees behind the halls, along the north road
for _x in (9.0, 20.6, 29.2, 39.8, 50.4, 58.4, 84.4, 91.2, 103.0, 113.8, 121.6):
    put("camphor", _x, 58.8, True)
for _x in (15.0, 24.6, 44.6, 65.0, 79.4, 97.0, 108.0, 127.0):
    put("hedge_block", _x, 58.8, True)
# side yards
for _x, _ys in ((8.4, (62.6, 68.0)), (74.6, (64.4, 72.0, 78.4)), (132.2, (62.6, 68.6, 74.6, 80.2)), (8.4, (102.6, 108.4, 114.4, 119.6)),
                (67.0, (102.6, 108.6)), (74.6, (101.6, 108.0, 119.4)), (132.2, (101.6, 108.0, 114.4))):
    for _y in _ys:
        put("pine" if _y % 1 > 0.5 else "camphor", _x, _y, True)
for _x, _y in ((132.6, 65.6), (75.4, 75.0), (8.0, 105.4)):
    put("bench", _x, _y, True)
# fronts on the south road
for _x in (14.0, 23.6, 48.6, 58.0, 81.6, 91.8, 117.6, 125.6):
    put("flower_bed", _x, 121.0, True)
for _x in (19.0, 87.0, 113.0):
    put("bike_row", _x, 121.2, True)
for _x in (39.2,):
    put("bench", _x, 120.9, True)
# north road: parked cars, the bus stop with the shuttle bus nobody drives any more
_cars = iter("abaabbabaababbaabab")
for _x0, _on in ((29, (0, 1, 4)), (78, (0, 2, 3, 5)), (143, (1, 2, 4))):
    for _i in _on:
        put("car_" + next(_cars), _x0 + 2.2 + _i * 4.4, 55.92, True)
put("bus_stop", 62.6, 57.7)
put("bus", 62.0, 55.7)
put("bench", 58.0, 57.4)
for _x in (45.0, 100.0):
    put("bins", _x, 57.6, True)
# the street outside the east gate. The bus was not there in the afternoon (late).
put("bus", 87.7, 5.0, late=True)
put("car_v", 90.6, 11.4)
put("car_v", 90.6, 18.6)
put("barricade_a", 84.2, 26.8, True)
put("bins", 90.9, 24.6, True)
# south road
for _x0, _on in ((14, (0, 4)), (108, (1, 2, 4)), (152, (4,))):
    for _i in _on:
        put("car_" + next(_cars), _x0 + 2.2 + _i * 4.4, 123.3, True)
# cross streets
for _x, _y in ((68.9, 66.0), (72.0, 108.4), (134.9, 113.0), (138.0, 62.4)):
    put("car_v", _x + 0.1, _y, True)
# forecourt of the sports centre and the stadium
for _x in (100.6, 106.0, 131.4, 157.0, 191.0):
    put("flower_bed", _x, 45.0, True)
for _x in (103.3, 134.4, 160.6, 188.5):
    put("bench", _x, 44.9, True)
for _x in (116.4, 123.4, 170.4, 176.8):
    put("bollard", _x, 49.4, True)
put("ticket_booth", 168.6, 45.6)
put("info_map", 112.6, 45.6)
put("banner_a", 178.4, 45.4)
put("banner_a", 124.0, 47.2, True)
put("booth_tent_a", 143.6, 45.6)
for _x in (145.4, 194.4):
    put("camphor", _x, 45.4, True)
put("bike_row", 107.0, 48.9)
put("bike_row", 134.6, 48.9)
put("bike_row", 192.0, 48.9)
flo("confetti", 164, 44, 16 * T, 5 * T, 160)
flo("papers", 173, 47, 8, 60, "stadium gate")
flo("leaves", 94, 44, 111 * T, 6 * T, 160)
C.sign("操場", 90.6, 48)
C.SIGNS[-1].update(size=12, painted=True)
# stadium
for _x in (169, 183):                       # two small pitches side by side, their goals face the viewer
    put("goal_big", _x, 18.3)
    put("goal_big", _x, 33.4)
for _y in (20.4, 29.2):                     # put away on the grass: today they run on the track
    row("hurdle", (187.6, 188.8, 190.0, 191.2), _y, True)
for _x, _y in ((149.2, 8.6), (202.8, 8.6), (149.2, 42.2), (202.8, 42.2)):
    put("floodlight", _x, _y, False)
    C.lamp("stadium", _x + (3 if _x < 170 else -3), _y + 3, 40, 20, 230, 90, (0.92, 0.98, 1.0), 0.62)
row("bleacher", (156, 160, 164, 181, 185, 189, 193, 197), 42.8)
for _x, _y in ((152.4, 10.6), (199.6, 10.6)):
    put("booth_tent_a", _x, _y, True)
put("picnic_table", 199.6, 39.9)
put("bench", 152.0, 39.6)
flo("confetti", 164, 34, 26 * T, 7 * T, 220)
flo("papers", 176, 26, 6, 80, "pitch")
for _x in (166, 176, 186):
    C.lamp("stadium", _x, 25, 60, 30, 200, 90, (0.92, 0.98, 1.0), 0.40)
# library square and garden
put("bell_pavilion", 149.2, 86.96)
put("info_map", 145.4, 96.7, True)
put("bench", 149.6, 96.5, True)
put("bench", 142.0, 96.6, True)
for _x, _y in ((140.6, 85.0), (143.0, 85.0), (147.6, 98.0), (150.2, 98.0)):
    put("flower_bed", _x, _y, True)
put("stone_sign", 164.5, 62.4)
words("洛克大學", 164.5, 61.15, painted=False)
put("camphor", 171.6, 61.9)
put("bench", 162.4, 60.9)
for _x, _y in ((142.0, 60.6), (150.0, 61.4), (157.4, 60.2), (178.6, 61.2), (186.6, 60.4), (193.0, 61.8), (148.4, 68.4), (156.6, 68.8), (174.4, 68.6), (183.0, 68.8),
               (191.4, 68.6), (141.4, 69.6), (141.6, 78.4), (149.0, 74.6), (149.4, 81.4)):
    put("camphor", _x, _y, True)
for _x, _y in ((146.4, 61.8), (182.6, 61.8), (153.0, 67.4), (178.6, 67.6), (187.4, 67.4), (141.6, 74.0)):
    put("picnic_table", _x, _y, True)
for _x, _y in ((147.8, 78.4), (165.4, 68.6), (170.2, 68.6)):
    put("pine", _x, _y, True)
for _x, _y in ((143.0, 67.2), (147.2, 70.4), (143.0, 80.4)):
    put("bench", _x, _y, True)
for _x in (143.6, 157.6, 175.6, 189.6):
    put("flower_bed", _x, 62.8, True)
    put("hedge_block", _x + 3.2, 66.0, True)
flo("flowers", 160, 66, 90, 40, 1)
flo("flowers", 152, 59, 80, 34, 0)
flo("flowers", 180, 65.6, 110, 36, 2)
flo("flowers", 146.4, 71, 60, 44, 0)
flo("leaves", 139, 58, 56 * T, 12 * T, 420)
# pond
row("rail_h", (143, 145, 147, 149), 103.9, False)
row("rail_h", (142, 144, 146, 148, 150), 116.96, False)
for _n, _x, _y in (("lotus_a", 147.4, 112.0), ("lotus_b", 148.6, 111.2), ("lotus_a", 146.0, 113.0), ("lotus_b", 143.6, 105.8), ("lotus_a", 148.8, 113.2), ("lotus_b", 147.2, 110.2)):
    put(_n, _x, _y)
put("bench", 143.4, 100.6)
put("bench", 147.8, 100.6)
put("bench", 145.6, 119.7)
put("bike_fallen", 177.4, 121.0)
put("bike_fallen", 56.6, 121.2)
put("pine", 150.6, 100.4, True)
put("camphor", 142.0, 120.6, True)
put("pine", 149.6, 120.4)
put("info_board", 141.6, 118.6, True)
# lawn south of the library
for _x, _y in ((171.6, 118.4), (180.6, 119.4), (192.4, 115.2), (190.4, 120.4)):
    put("camphor", _x, _y, True)
for _x, _y in ((172.6, 113.6), (177.0, 113.4)):
    put("picnic_table", _x, _y, True)
for _x in (156.4, 160.4, 164.4, 174.2):
    put("flower_bed", _x, 109.2, True)
for _x in (172.0, 176.6):
    put("bike_row", _x, 121.2, True)
for _x, _y in ((182.6, 111.0), (188.6, 116.6)):
    put("bench", _x, _y, True)
flo("leaves", 170, 108, 25 * T, 14 * T, 170)
flo("flowers", 174, 116, 90, 40, 0)
flo("flowers", 188, 113.6, 40, 40, 1)
# along the eastern wall
for _i, _y in enumerate((62.6, 71.4, 80.4, 88.4, 97.4, 106.4, 115.4)):
    put("pine" if _i % 2 else "camphor", 203.2, _y, True)
for _y in (64.4, 92.2):
    put("bench", 203.0, _y, True)
# strip beside the sports centre
for _y in range(6, 42, 7):
    flo("flowers", 94, _y, 14, 50, (_y // 7) % 3)
for _y in range(9, 42, 9):
    flo("leaves", 94, _y, 14, 80, 12)

# paths worn across the lawns by people who did not use the pavement
TRODDEN += [
    ([(24.6, 82.9), (27.5, 81.4), (35, 81.0), (41.8, 81.0)], 6), ([(45.4, 81.2), (56, 81.6), (67.6, 80.6)], 6),
    ([(73.4, 70.0), (74.6, 76), (76.4, 81.6), (91.6, 81.4)], 6), ([(95.4, 81.4), (110, 81.0), (133.6, 79.0)], 6),
    ([(140, 100.6), (145, 99.8), (150.6, 96.8)], 7), ([(151.4, 103), (151.4, 116)], 6), ([(170, 117), (176, 113.4), (183.6, 109.6)], 8),
    ([(187.4, 112), (195.6, 116)], 7), ([(146.4, 82.6), (150.4, 84.6)], 6), ([(174.4, 63), (184, 59.6), (195.4, 58.2)], 7), ([(146, 66), (153, 69.4), (151, 84)], 7),
    ([(139.4, 60), (150, 62.8)], 7), ([(24, 97.4), (30, 98.2), (36, 97.2)], 6), ([(68, 118), (66.4, 119.4), (45, 120.8)], 6), ([(200.8, 90), (203.6, 97), (201, 104)], 7),
    ([(178.0, 41.6), (190, 40.6), (201.4, 36)], 7), ([(170.8, 41.6), (160, 40.4), (151.4, 34)], 7), ([(148.6, 12), (148.8, 25), (149.4, 38)], 6),
]
for _x0 in (12, 78):
    flo("leaves", _x0, 56, 56 * T, 3 * T, 170)
flo("leaves", 7, 96, 126 * T, 4 * T, 380)
flo("leaves", 7, 120, 126 * T, 5 * T, 300)
flo("leaves", 7, 83, 126 * T, 13 * T, 300)


# --------------------------------------------------------------------------
# 0.4: the anniversary. Stalls, games, the programme on the field, cars, where people stand
# --------------------------------------------------------------------------
import fair_dress  # noqa: E402

# 0.5: the dormitory
import dormdress  # noqa: E402

dormdress.dress(sys.modules[__name__])

# 0.7: the new campus
import eastdress  # noqa: E402

eastdress.dress(sys.modules[__name__])


def fair_keys() -> dict:
    return {**fair_dress.keys(), "lives": dormdress.PLACES, "lives_cast": dormdress.CAST}
