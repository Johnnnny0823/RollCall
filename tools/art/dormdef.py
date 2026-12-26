"""洛克齋, the dormitory: one very large house with a basement, three storeys of it open, and the ground around it.

build() is called by campusdef.py before walls(). Every storey has the same plan: an upper row of rooms, a corridor of four
rows over the whole width, a lower row of rooms, a hall with the stairs in the middle. West wing men, east wing women.
Two ways lead off every storey: the stairs in the hall and the ones at the east end, which come out behind the house.
"""
from __future__ import annotations

X, Y = 212, 60                  # the house on the open ground
W, H = 108, 36
UP, MID, LOW = 3, 16, 23        # first floor row of the upper rooms, of the corridor, of the lower rooms
ROOM, CORR = 10, 4              # rows of a room, of the corridor
# column and width of everything along one row: end room, two rooms, hall, two rooms, end room
BAYS = [(1, 10), (12, 17), (30, 17), (48, 12), (61, 17), (79, 17), (97, 10)]
UNDER = {"dorm_b": (0, 177), "dorm2": (109, 177), "dorm3": (218, 177)}
LIVES: list[dict] = []


def build(C) -> None:
    grounds(C)
    C.building("dorm", "洛克齋", X, Y, W, H, "dorm")
    ground_floor(C)
    for level, rid in ((0, "dorm_b"), (2, "dorm2"), (3, "dorm3")):
        x, y = UNDER[rid]
        C.storey(rid, "洛克齋地下室" if level == 0 else f"洛克齋 {level} 樓", "dorm", level, x, y, W, H, "dorm")
        corridor(C, rid, "洛克齋地下室走廊" if level == 0 else f"洛克齋{'一二三'[level - 1]}樓走廊", x, y)
    for level, rid in ((2, "dorm2"), (3, "dorm3")):
        sleeping_floor(C, level, *UNDER[rid])
    basement(C, *UNDER["dorm_b"])
    up_and_down(C)


def grounds(C) -> None:
    C.carve(205, 50, 120, 6, "a", 0)            # both roads run on past the house
    C.carve(205, 56, 120, 2, "i", 0)
    C.carve(205, 58, 120, 64, "g", 0)
    C.carve(205, 122, 120, 4, "a", 0)
    C.carve(205, 58, 5, 64, "i", 0)             # path between the library and the house
    C.carve(210, 96, 115, 4, "i", 0)            # forecourt
    C.carve(262, 100, 8, 22, "i", 0)            # way to the south road
    C.carve(214, 102, 30, 17, "h", 0)           # basketball, out of doors
    C.zone("dorm_court", "宿舍籃球場", 212, 100, 34, 21)
    C.zone("dorm_yard", "洛克齋前", 205, 94, 120, 28)
    C.zone("dorm_back", "洛克齋後巷", 205, 56, 120, 4)


def corridor(C, rid, name, x, y) -> None:
    C.chamber(rid + "_hall", name.replace("走廊", "梯廳"), x + 48, y + UP, 12, ROOM, "t")
    C.chamber(rid + "_cor", name, x + 1, y + MID, W - 2, CORR, "t")
    C.carve(x + 48, y + UP + ROOM, 12, 3, "t")  # the hall is open to the corridor


def room(C, rid, name, x, y, row, bay, fl, size=2, at=0.5, span=1, **kw) -> None:
    """One room of a storey; its door leads to the corridor. span = how many bays it takes."""
    bx, bw = BAYS[bay]
    if span > 1:
        lx, lw = BAYS[bay + span - 1]
        bw = lx + lw - bx
    top = y + (UP if row == "up" else LOW)
    C.chamber(rid, name, x + bx, top, bw, ROOM, fl)
    C.door(rid, name + "門", "h", x + bx + int((bw - size) * at), y + (UP + ROOM if row == "up" else MID + CORR), size, **kw)


def ground_floor(C) -> None:
    x, y = X, Y
    corridor(C, "dorm1", "洛克齋一樓走廊", x, y)
    room(C, "d1wc", "一樓洗手間", x, y, "up", 0, "u")
    for i, bay in enumerate((1, 2, 4, 5)):
        room(C, f"d10{i + 1}", f"10{i + 1} 寢室", x, y, "up", bay, "w", at=0.3)
    room(C, "d_guest", "訪客室", x, y, "up", 6, "o")
    room(C, "d_lounge", "交誼廳", x, y, "low", 1, "o", 3, 0.7, 2, state="open")
    room(C, "d_study", "自習室", x, y, "low", 5, "l", 2)
    room(C, "d_shop", "小吃部", x, y, "low", 0, "p")
    room(C, "d_mail", "信箱間", x, y, "low", 6, "t")
    room(C, "d_porter", "傳達室", x, y, "low", 4, "o", 2, 0.2)
    C.chamber("dorm_lobby", "洛克齋大門內", x + 48, y + LOW, 12, ROOM, "t")
    C.carve(x + 48, y + MID + CORR, 12, 3, "t")
    C.door("dorm_s", "洛克齋大門", "h", x + 52, y + H - 3, 4, "open", kind="metal", hp=180)
    C.door("dorm_w", "洛克齋側門", "v", x, y + MID, 3, kind="metal", hp=140)
    for wx in (3, 14, 22, 32, 40, 64, 71, 81, 89, 99):
        C.window("h", x + wx, y + H - 3, 6)


def sleeping_floor(C, level, x, y) -> None:
    n = str(level)
    room(C, f"d{n}bath_m", f"{level} 樓男浴室", x, y, "up", 0, "u")
    room(C, f"d{n}bath_f", f"{level} 樓女浴室", x, y, "up", 6, "u")
    for i, (row, bay) in enumerate((("up", 1), ("up", 2), ("up", 4), ("up", 5), ("low", 1), ("low", 2), ("low", 4), ("low", 5))):
        room(C, f"d{n}0{i + 1}", f"{n}0{i + 1} 寢室", x, y, row, bay, "w", at=0.3 if row == "up" else 0.7)
    room(C, f"d{n}dry", "曬衣陽台", x, y, "low", 0, "c")
    room(C, f"d{n}esc", "逃生梯間", x, y, "low", 6, "c", kind="metal", hp=140)
    C.chamber(f"d{n}tea", "茶水間", x + 48, y + LOW, 12, ROOM, "t")
    C.carve(x + 48, y + MID + CORR, 12, 3, "t")
    for a, b, bay in (("05", "06", 1), ("07", "08", 4)):     # the third way: over the balcony next door
        C.door(f"d{n}{a}_{b}", "陽台隔門", "v", x + BAYS[bay][0] + BAYS[bay][1], y + LOW + 6, 3, latch="lock")
    for wx in (3, 14, 22, 32, 40, 50, 64, 71, 81, 89, 99):
        C.window("h", x + wx, y + H - 3, 6)


def basement(C, x, y) -> None:
    room(C, "db_plant", "機房", x, y, "up", 0, "e", kind="metal", hp=140, latch="lock")
    room(C, "db_laundry", "洗衣間", x, y, "up", 1, "u", 3, state="open")
    room(C, "db_games", "桌球間", x, y, "up", 2, "j", 3, state="open")
    room(C, "db_gym", "健身角落", x, y, "up", 4, "j", 3, state="open")
    room(C, "db_copy", "影印室", x, y, "up", 5, "t", 2)
    room(C, "db_store", "儲藏室", x, y, "up", 6, "e", latch="lock")
    room(C, "db_bikes", "地下腳踏車場", x, y, "low", 0, "c", 3, 0.4, 3, state="open")
    room(C, "db_net", "資訊社", x, y, "low", 4, "f", 2)
    room(C, "db_clubs", "社團倉庫", x, y, "low", 5, "e", 2)
    room(C, "db_esc", "地下室後門", x, y, "low", 6, "c", kind="metal", hp=140)
    C.chamber("db_tables", "地下室休息區", x + 48, y + LOW, 12, ROOM, "t")
    C.carve(x + 48, y + MID + CORR, 12, 3, "t")


def up_and_down(C) -> None:
    b, two, three = UNDER["dorm_b"], UNDER["dorm2"], UNDER["dorm3"]
    row = UP + 0.7
    C.stairs("dorm_ab", b[0] + 57.5, b[1] + row, X + 57.5, Y + row, "上 1 樓", "下地下室")
    C.stairs("dorm_12", X + 50.5, Y + row, two[0] + 50.5, two[1] + row, "上 2 樓", "回 1 樓")
    C.stairs("dorm_23", two[0] + 57.5, two[1] + row, three[0] + 57.5, three[1] + row, "上 3 樓", "回 2 樓")
    low = LOW + 0.7
    C.stairs("dorm_e_b1", b[0] + 105.0, b[1] + low, X + W + 1.0, Y + 26.7, "到屋外", "下地下室")
    C.stairs("dorm_e_12", X + W + 3.8, Y + 26.7, two[0] + 100.0, two[1] + low, "上 2 樓逃生梯", "到屋外")
    C.stairs("dorm_e_23", two[0] + 105.0, two[1] + low, three[0] + 105.0, three[1] + low, "上 3 樓", "下 2 樓")
