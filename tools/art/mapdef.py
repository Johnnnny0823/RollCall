"""Campus layout: the single source for collision, sight, zones, doors and paint.

Units are 16 px tiles. Horizontal walls are three rows: one cap row plus two face rows.
Run directly to print the ASCII plan and route lengths.
"""
from __future__ import annotations

import heapq
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

W, H, T = 88, 50, 16

# Cell codes used by the game (first letter = meaning)
FREE, CAP, FACE, GLASS, LOW, TALL, VOID = ".", "#", "=", "w", "l", "t", "x"

grid = [[VOID for _ in range(W)] for _ in range(H)]
floor = [["x" for _ in range(W)] for _ in range(H)]
roof = [[0 for _ in range(W)] for _ in range(H)]  # 1 = sheltered from rain


def fill(x, y, w, h, code=None, fl=None, rf=None):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            if 0 <= xx < W and 0 <= yy < H:
                if code is not None:
                    grid[yy][xx] = code
                if fl is not None:
                    floor[yy][xx] = fl
                if rf is not None:
                    roof[yy][xx] = rf


# --------------------------------------------------------------------------
# Floors.  t terrazzo  y courtyard tile  c concrete  r track  g grass  w stage wood
#          k classroom  n clinic  p co-op  e storeroom  s street  b backstage
# --------------------------------------------------------------------------
fill(2, 17, 22, 17, FREE, "c")        # yard + west lane
fill(2, 33, 17, 6, FREE, "c")         # service passage
fill(24, 15, 36, 11, FREE, "y")       # courtyard
fill(24, 25, 36, 9, FREE, "b")        # pavement around the stage
fill(60, 17, 21, 7, FREE, "c")        # canopy
fill(60, 21, 8, 13, FREE, "c")        # east lane
fill(19, 34, 48, 5, FREE, "r")        # track, north straight
fill(19, 39, 5, 7, FREE, "r")
fill(62, 39, 5, 7, FREE, "r")
fill(24, 39, 38, 7, FREE, "g")        # infield
fill(67, 39, 15, 7, FREE, "g")
fill(82, 14, 6, 14, FREE, "s")        # street outside the gate


def room(ix, iy, iw, ih, fl):
    """Building shell with caps on every side and faces under horizontal caps."""
    fill(ix - 1, iy - 3, iw + 2, 1, CAP, "x", 1)
    fill(ix - 1, iy - 2, iw + 2, 2, FACE, "x", 1)
    fill(ix - 1, iy - 3, 1, ih + 4, CAP, "x", 1)
    fill(ix + iw, iy - 3, 1, ih + 4, CAP, "x", 1)
    fill(ix - 1, iy + ih, iw + 2, 1, CAP, "x", 1)
    fill(ix - 1, iy + ih + 1, iw + 2, 2, FACE, "x", 0)
    fill(ix, iy, iw, ih, FREE, fl, 1)


room(2, 3, 19, 11, "k")               # home base classroom
room(3, 24, 14, 6, "p")               # co-op
room(69, 28, 12, 8, "e")              # storeroom
room(62, 3, 19, 11, "n")              # clinic

# North wing above the corridor: locked classroom, broadcast booth, stairs, locked classroom
fill(22, 0, 39, 1, CAP, "x", 1)
fill(22, 1, 39, 2, FACE, "x", 1)
fill(22, 3, 39, 3, FREE, "k", 1)
fill(22, 6, 39, 1, CAP, "x", 1)
fill(22, 7, 39, 2, FACE, "x", 1)
for cx in (33, 46, 51):
    fill(cx, 0, 1, 7, CAP, "x", 1)
fill(34, 3, 12, 3, FREE, "w", 1)      # broadcast booth floor
fill(22, 3, 11, 3, VOID, "k", 1)      # locked rooms: visible, never entered
fill(52, 3, 9, 3, VOID, "k", 1)
fill(47, 3, 4, 6, VOID, "t", 1)       # stairwell

# Covered corridor
fill(22, 9, 39, 5, FREE, "t", 1)
fill(22, 14, 39, 1, LOW, "x", 1)      # parapet
fill(38, 14, 6, 1, FREE, "t", 1)      # gap to the courtyard
fill(22, 15, 2, 2, LOW, "x", 0)       # planter that closes the corner

# Exterior boundary walls
fill(1, 15, 1, 25, CAP, "x")
fill(1, 39, 18, 1, LOW, "x")
fill(18, 39, 1, 8, LOW, "x")
fill(18, 46, 65, 1, LOW, "x")
fill(82, 38, 1, 9, LOW, "x")
fill(81, 14, 1, 12, CAP, "x")
fill(82, 24, 6, 1, CAP, "x")
fill(82, 13, 6, 1, CAP, "x")
fill(67, 24, 15, 1, LOW, "x")         # hedge between canopy and storeroom

# Courtyard hedges with a gap on each side
for hx in (24, 58):
    fill(hx, 15, 2, 11, LOW, "x")
    fill(hx, 17, 2, 4, FREE, "y")

# Stall row: fixed counters and planters, one opening blocked only by movable tables
fill(26, 23, 5, 1, LOW)
fill(31, 23, 8, 1, LOW)
fill(43, 23, 8, 1, LOW)
fill(51, 23, 7, 1, LOW)
OPENING = (39, 23, 4, 1)

# Stage
fill(34, 28, 14, 5, FREE, "w")
fill(34, 33, 14, 1, LOW, "x")
fill(33, 30, 1, 2, FREE, "w")
fill(48, 30, 1, 2, FREE, "w")
for sx in (34, 47):                   # side rails: the deck is entered by the steps only
    fill(sx, 28, 1, 2, LOW)
    fill(sx, 32, 1, 1, LOW)
fill(34, 28, 14, 1, TALL)             # banner row: blocks bodies and sight to backstage

# Trees and planters (trunks are tall, planters are low)
fill(29, 17, 3, 2, LOW, "x")
fill(50, 17, 4, 3, LOW, "x")

# --------------------------------------------------------------------------
# Doors.  axis h = in a horizontal wall (walk north/south), v = vertical wall
# --------------------------------------------------------------------------
DOORS = []


def door(did, name, axis, x, y, size, state, latch="", kind="slide", hp=100):
    if axis == "h":
        fill(x, y, size, 3, FREE, None, 1)
        for yy in range(y, y + 3):
            for xx in range(x, x + size):
                floor[yy][xx] = "d"
        rect = [x * T, (y + 2) * T, size * T, 8]
    else:
        fill(x, y, 1, size, FREE, None, 1)
        fill(x, y - 2, 1, 2, FACE, None, 1)
        for yy in range(y, y + size):
            floor[yy][x] = "d"
        rect = [x * T + 4, y * T, 8, size * T]
    DOORS.append(dict(id=did, name=name, axis=axis, x=x, y=y, size=size, open=state == "open",
                      latch=latch, kind=kind, hp=hp, rect=rect))


door("base_e", "教室前門", "v", 21, 10, 3, "open")
door("base_s", "教室後門", "h", 9, 14, 3, "closed")
door("clinic_w", "保健室門", "v", 61, 10, 3, "closed")
door("clinic_s", "雨棚側門", "h", 70, 14, 3, "closed", latch="clinic", kind="metal", hp=140)
door("booth", "廣播台門", "h", 43, 6, 2, "closed")
door("coop_n", "合作社側門", "h", 8, 21, 3, "closed", latch="key", kind="metal", hp=140)
door("coop_s", "合作社門", "h", 5, 30, 3, "closed", kind="shutter")
door("store_w", "器材庫門", "v", 68, 31, 3, "open")
door("gate", "雨棚外鐵門", "v", 81, 18, 3, "closed", latch="chain", kind="gate", hp=260)

# Windows: glass keeps bodies out but lets sight through
WINDOWS = [("h", 35, 6, 7), ("h", 24, 6, 7), ("h", 53, 6, 7), ("h", 3, 14, 5), ("h", 13, 14, 6),
           ("h", 64, 14, 5), ("h", 74, 14, 5), ("h", 11, 30, 4), ("v", 21, 5, 2)]
for ax, wx, wy, n in WINDOWS:
    if ax == "h":
        fill(wx, wy, n, 3, GLASS)
    else:
        fill(wx, wy, 1, n, GLASS)

# --------------------------------------------------------------------------
# Static furniture: (id, sprite, x px, y px of base centre, w, h, block, tall, opts)
# block rect is centred on x and ends at y.  h = ground depth.
# --------------------------------------------------------------------------
PROPS: list[dict] = []


def prop(sprite, x, y, bw=0, bh=0, tall=False, **kw):
    PROPS.append(dict(s=sprite, x=int(x), y=int(y), bw=bw, bh=bh, tall=tall, **kw))


# corridor pillars and fittings
for px in (25, 31, 37, 44, 50, 56):
    prop("pillar", px * T + 8, 15 * T - 1, 10, 10, True)
prop("water_cooler", 33 * T + 8, 9 * T + 6, 14, 8, True)
prop("bins", 45 * T + 12, 9 * T + 6, 28, 7)
prop("bench", 28 * T, 9 * T + 6, 30, 7)
prop("bench", 56 * T, 9 * T + 6, 30, 7)
prop("extinguisher", 51 * T + 8, 9 * T + 2, 0, 0)

# base classroom
prop("lectern", 11 * T + 8, 5 * T + 6, 18, 8, False, id="lectern")
prop("bookshelf", 3 * T + 8, 4 * T, 30, 10, True)
prop("cabinet", 19 * T + 4, 4 * T, 26, 10, True)
prop("shelf_low", 18 * T + 12, 13 * T + 12, 34, 9)

# clinic
prop("clinic_bed", 65 * T, 6 * T, 22, 36, False, id="bed_a")
prop("clinic_bed", 68 * T, 6 * T, 22, 36, False, id="bed_b")
prop("curtain", 66 * T + 8, 6 * T + 2, 4, 34, True)
prop("med_cabinet", 74 * T, 4 * T, 38, 10, True)
prop("clinic_desk", 78 * T, 6 * T, 34, 14, False)
prop("scale", 71 * T + 4, 4 * T + 2, 10, 8)
prop("screen", 63 * T + 4, 13 * T + 8, 22, 6, True)

# broadcast booth
prop("console", 38 * T + 8, 5 * T + 14, 70, 9, False, id="console")
prop("rack", 35 * T, 4 * T, 22, 9, True)

# co-op
prop("fridge", 4 * T + 6, 25 * T, 28, 10, True)
prop("snack_shelf", 13 * T, 25 * T, 60, 10, True)
prop("counter", 12 * T + 8, 29 * T + 8, 62, 10, False)
prop("shelf_mid", 6 * T + 8, 27 * T + 8, 36, 10, True)

# storeroom
prop("ball_cage", 79 * T, 30 * T, 28, 14, True)
prop("mats", 71 * T + 8, 29 * T, 40, 12)
prop("shelf_tools", 76 * T, 29 * T, 34, 10, True)
prop("crates", 79 * T, 35 * T, 30, 16, True)

# yard and lane
prop("sinks", 14 * T, 18 * T + 2, 78, 10, False)
prop("bikes", 21 * T + 8, 30 * T, 40, 12, False)
prop("bins_big", 4 * T, 34 * T + 4, 36, 12, True)
prop("crate_stack", 11 * T, 38 * T + 8, 40, 14, True)
prop("crate_stack", 3 * T + 8, 38 * T + 8, 34, 14, True)
prop("gas_tanks", 17 * T, 34 * T + 2, 20, 9, True)

# courtyard and stalls
prop("banyan", 52 * T, 19 * T + 6, 20, 12, True, id="banyan")
prop("flame_tree", 30 * T + 8, 18 * T + 8, 14, 10, True, id="flame")
prop("power_post", 43 * T + 8, 19 * T, 8, 6, True, id="post_b")
prop("info_board", 27 * T + 8, 22 * T, 34, 6, True)
for sx, kind in ((33, 0), (37, 1), (45, 2), (49, 3)):
    prop("stall%d" % kind, sx * T, 24 * T - 2, 0, 0, False)

# stage
prop("backdrop", 41 * T, 28 * T + 3, 14 * T, 6, True, id="backdrop")
prop("mic_stand", 43 * T + 8, 31 * T + 4, 4, 4, False, id="mic")
prop("drum_kit", 38 * T, 30 * T, 34, 14, False)
prop("amp", 45 * T + 8, 29 * T + 10, 20, 10, False)
prop("truss_leg", 34 * T + 4, 33 * T - 2, 6, 6, True)
prop("truss_leg", 48 * T - 4, 33 * T - 2, 6, 6, True)
prop("duty_board", 31 * T, 29 * T, 28, 6, True, id="duty_board")
prop("road_case", 51 * T, 28 * T, 34, 14, True)
prop("chairs_stack", 54 * T + 8, 31 * T, 26, 12, True)

# canopy
for i in range(5):
    prop("scooter", (69 + i * 2.2) * T, 23 * T + 10, 14, 20, False, v=i)
prop("vending", 62 * T + 8, 18 * T - 4, 22, 9, True)
prop("sandbags", 79 * T, 22 * T + 4, 34, 12, False)

# field
for i in range(4):
    for j in range(2):
        prop("audience_chairs", (31 + i * 6) * T, (41 + j * 2) * T, 58, 8, False)
prop("goal", 27 * T, 45 * T, 60, 6, False)
prop("palm", 21 * T, 47 * T + 4, 8, 8, True)
prop("palm", 65 * T, 47 * T + 4, 8, 8, True)
prop("palm", 74 * T, 47 * T + 4, 8, 8, True)
prop("tent_folded", 70 * T, 41 * T, 44, 12, False)

# --------------------------------------------------------------------------
# Named points and zones
# --------------------------------------------------------------------------
P = lambda x, y: [int(x * T), int(y * T)]
ANCHORS = {
    "player_start": P(65.6, 32.6), "speaker_start": P(64.0, 32.7), "cart_start": P(71.5, 33.6),
    "battery_spare": P(75.4, 30.2), "socket_a": P(38.5, 34.75), "socket_b": P(41.5, 18.6),
    "socket_clinic": P(72.6, 5.0), "socket_base": P(15.2, 5.0), "clinic_lamp": P(66.5, 8.4),
    "cen_a": P(42.5, 31.6), "cen_b": P(39.8, 19.6), "cen_hide_a": P(36.0, 26.2), "cen_hide_b": P(33.5, 20.6),
    "cen_start": P(62.6, 33.6), "you_clinic": P(69.4, 8.2), "man_stall": P(41.0, 22.3),
    "man_bed": P(68.0, 7.4), "duty_board": P(31.0, 29.8), "blackboard": P(11.5, 4.2),
    "clinic_flee": P(72.0, 33.4), "roster": P(17.4, 4.4), "intercom": P(5.8, 4.4),
    "seat_player": P(8.5, 9.0), "seat_cen": P(11.5, 9.0), "seat_you": P(14.5, 9.0), "seat_man": P(11.5, 11.6),
    "breakfast": P(11.5, 7.4), "bedroll": P(5.0, 11.6), "coop_supplies": P(13.0, 26.0),
    "bus_exit": P(22.625, 45.0), "gate_out": P(84.5, 19.5),
    "base_center": P(11.5, 9.5), "base_e_in": P(19.6, 11.5), "base_s_in": P(10.5, 13.2),
    "cooker": P(13.7, 5.1), "base_lamp": P(16.6, 5.1),
    "hide_store": P(77.4, 33.4), "hide_bikes": P(22.6, 28.4), "hide_tent": P(70.0, 42.0), "hide_service": P(7.6, 37.0),
    "horn_yard": P(37.0, 15.4), "horn_stage": P(48.4, 29.0), "horn_canopy": P(62.0, 17.6),
}
TABLES = [
    dict(id="table_1", x=int(40 * T), y=int(23.5 * T), v=0, home="stall"),
    dict(id="table_2", x=int(42 * T), y=int(23.5 * T), v=0, home="stall"),
    dict(id="table_3", x=int(17.0 * T), y=int(7.5 * T), v=0, home="base"),
    dict(id="table_4", x=int(5.0 * T), y=int(7.5 * T), v=0, home="base"),
    dict(id="table_5", x=int(54.0 * T), y=int(26.4 * T), v=0, home="stage"),
]
ITEMS = [
    dict(id="can_1", t="can", x=int(65.2 * T), y=int(18.6 * T)), dict(id="can_2", t="can", x=int(6.4 * T), y=int(34.8 * T)),
    dict(id="can_3", t="can", x=int(46.6 * T), y=int(24.6 * T)), dict(id="can_4", t="can", x=int(73.6 * T), y=int(29.6 * T)),
    dict(id="can_5", t="can", x=int(34.4 * T), y=int(10.0 * T)), dict(id="kit_1", t="kit", x=int(75.2 * T), y=int(4.9 * T)),
]
ZONES = [
    ("base", "基地教室", 2, 3, 19, 11), ("booth", "廣播台", 34, 3, 12, 3), ("corridor", "走廊", 21, 7, 40, 8),
    ("clinic", "保健室", 61, 3, 20, 11), ("coop", "合作社", 3, 21, 14, 9), ("stage", "舞台", 33, 25, 16, 11),
    ("canopy", "雨棚", 60, 14, 22, 10), ("courtyard", "中庭", 24, 15, 36, 10), ("service", "後勤通道", 2, 30, 17, 9),
    ("store", "器材庫", 68, 25, 13, 11), ("yard", "教室後院", 2, 14, 17, 7), ("lane_w", "合作社旁的巷子", 19, 15, 5, 19),
    ("lane_e", "雨棚邊的車道", 60, 24, 8, 10), ("field", "操場", 19, 25, 64, 21),
]
# doorways in thick walls belong to the room as far as the leaf
ZONES = [("base", "基地教室", 9, 14, 3, 2), ("clinic", "保健室", 70, 14, 3, 2), ("coop", "合作社", 5, 30, 3, 2)] + ZONES
SICK_SPAWNS = {
    "corridor": [(47.6, 11), (49.2, 12.6), (51, 10.4), (52.6, 12.2), (54.4, 11), (55.8, 12.9), (57.2, 10.3), (58.2, 12.0), (59.2, 11.0)],
    "courtyard": [(45.6, 16.4), (36.2, 21.4)],
    "field": [(52.5, 41.8), (57.4, 43.6), (33.6, 44.6)],
    "service": [(11.6, 33.9), (13.2, 34.1), (14.9, 34.0)],
    # both ends of the quiet way round: without the song somebody has to be dealt with here
    "lane": [(21.4, 26.6), (19.8, 30.4), (22.4, 33.0), (55.6, 25.8)],
    "street": [(82.8, 18.6), (82.8, 19.6), (82.9, 20.5), (84.0, 19.0), (84.1, 20.1), (85.4, 19.5)],
}
CROWD_PATHS = [
    [(24, 44), (21, 36), (30, 36), (50, 36), (61, 30), (62, 20), (59.5, 18.6), (47, 21)],
    [(47, 26), (52, 33), (58, 36), (64, 41), (72, 43)],
    [(30, 26), (30, 33), (36, 36), (24, 36.6), (20.6, 44)],
    [(35, 21.6), (40.6, 16.6), (40.6, 12), (30, 12), (24, 11)],
    [(57, 12), (44, 11.6), (41, 16), (28, 19.6), (22, 19), (21, 34), (20.6, 44)],
]
CROWD_STAND = [(32.4, 21.8, "d"), (36.4, 22.0, "d"), (38.0, 21.4, "r"), (44.6, 22.0, "d"), (48.6, 21.8, "d"), (46.8, 21.4, "l"),
               (35.4, 36.0, "u"), (45.6, 36.4, "u"), (44.0, 38.0, "u"), (30.5, 11.6, "d"), (54.6, 11.4, "l")]


# --------------------------------------------------------------------------
# Checks
# --------------------------------------------------------------------------
def walkable(x, y, tables=True, doors_open=True):
    if not (0 <= x < W and 0 <= y < H) or grid[y][x] != FREE:
        return False
    cx, cy = x * T + 8, y * T + 8
    for p in PROPS:
        if p["bw"] and p["bh"]:
            if abs(cx - p["x"]) < p["bw"] / 2 + 5 and p["y"] - p["bh"] - 5 < cy < p["y"] + 5:
                return False
    if tables:
        for t in TABLES:
            if abs(cx - t["x"]) < 15 + 5 and abs(cy - t["y"]) < 7 + 5:
                return False
    return True


def route(a, b, tables=True, avoid=()):
    s, g = (int(a[0] // T), int(a[1] // T)), (int(b[0] // T), int(b[1] // T))
    dist, pq = {s: 0.0}, [(0.0, s)]
    while pq:
        d, (x, y) = heapq.heappop(pq)
        if (x, y) == g:
            return d
        if d > dist[(x, y)]:
            continue
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if not dx and not dy:
                    continue
                nx, ny = x + dx, y + dy
                if any(ax <= nx < ax + aw and ay <= ny < ay + ah for ax, ay, aw, ah in avoid):
                    continue
                if not walkable(nx, ny, tables):
                    continue
                if dx and dy and not (walkable(x + dx, y, tables) and walkable(x, y + dy, tables)):
                    continue
                nd = d + (1.4142 if dx and dy else 1.0)
                if nd < dist.get((nx, ny), 1e9):
                    dist[(nx, ny)] = nd
                    heapq.heappush(pq, (nd, (nx, ny)))
    return None


def ascii_plan() -> str:
    out = [[grid[y][x] for x in range(W)] for y in range(H)]
    for d in DOORS:
        if d["axis"] == "h":
            for i in range(d["size"]):
                out[d["y"] + 2][d["x"] + i] = "D"
        else:
            for i in range(d["size"]):
                out[d["y"] + i][d["x"]] = "D"
    for y in range(H):
        for x in range(W):
            if out[y][x] == FREE and not walkable(x, y):
                out[y][x] = "o"
    for k, (x, y) in ANCHORS.items():
        c = {"socket_a": "A", "socket_b": "B", "player_start": "P", "cart_start": "C"}.get(k)
        if c:
            out[y // T][x // T] = c
    head = "    " + "".join(str((x // 10) % 10) for x in range(W)) + "\n    " + "".join(str(x % 10) for x in range(W))
    return head + "\n" + "\n".join(f"{y:3d} " + "".join(r) for y, r in enumerate(out))


if __name__ == "__main__":
    print(ascii_plan())
    A = ANCHORS
    corridor = [(23, 9, 37, 5)]
    court = [(24, 15, 36, 10)]
    rows = [
        ("clinic -> base, upper corridor", route(A["you_clinic"], A["base_center"], avoid=court)),
        ("clinic -> base, courtyard", route(A["you_clinic"], A["base_center"], avoid=corridor)),
        ("clinic -> base, lower track", route(A["you_clinic"], A["base_center"], avoid=corridor + court)),
        ("corridor crowd -> A, stalls closed", route(P(54, 11), A["socket_a"])),
        ("corridor crowd -> A, stalls cleared", route(P(54, 11), A["socket_a"], tables=False)),
        ("corridor crowd -> B", route(P(54, 11), A["socket_b"])),
        ("start -> A", route(A["player_start"], A["socket_a"])),
        ("start -> B", route(A["player_start"], A["socket_b"])),
        ("A -> base", route(A["socket_a"], A["base_center"])),
        ("B -> base", route(A["socket_b"], A["base_center"])),
        ("storeroom battery -> clinic socket", route(A["battery_spare"], A["socket_clinic"])),
        ("base -> co-op by key door", route(A["base_center"], A["coop_supplies"])),
        ("base -> co-op by service passage", route(A["base_center"], A["coop_supplies"], avoid=[(8, 21, 3, 3)])),
    ]
    for n, v in rows:
        print(f"{n:40s} {'BLOCKED' if v is None else f'{v:6.1f} tiles'}")
    for k, v in A.items():
        if k not in ("gate_out",) and not walkable(v[0] // T, v[1] // T):
            print("anchor not standable:", k, v[0] / T, v[1] / T)
