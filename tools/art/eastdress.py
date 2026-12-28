"""The new campus furnished: colours of its houses, what stands in their rooms, trees, lamps, benches.

campusdress.py runs dress(itself) after the dormitory. Rooms are filled like in dormdress.py: tiles from the upper left floor
tile, top() along the upper wall, foot() along the lower one, side() along the walls left and right.
"""
from __future__ import annotations

import dormdress
import eastdef as E
import place_east  # noqa: F401  its furniture

WARM, GOLD, COOL, WHITE, GREEN = (1.0, 0.92, 0.74), (1.0, 0.82, 0.54), (0.78, 0.90, 1.0), (0.94, 1.0, 0.98), (0.80, 1.0, 0.86)
AQUA = (0.62, 0.92, 1.0)

FLOORS = {
    "pool_hall": ("tiles", "#c4d8d6", "#b3cbca", 16, "#8fb0b2", "random"), "pool_lobby": ("inlay", "#c2ccd0", "#d3dadb", "#3f86a0"),
    "pool_men": ("tiles", "#b4ccd8", "#a1bccb", 8, "#7f9fb2", "random"), "pool_women": ("tiles", "#dcc9c0", "#ccb6ac", 8, "#b0968c", "random"),
    "pool_guard": ("vinyl", "#b9c4b2"), "pool_pump": ("concrete", "#7c7a7c", "#8d8a8a", 48),
    "n_big": ("carpet", "#4a5568", "#6b7a92", 32, "loom"), "n_hall": ("terrazzo", "#a9adb0", "#bcc0c0"), "n_1f": ("terrazzo", "#a9adb0", "#bcc0c0"), "n_2f": ("terrazzo", "#a7aeb2", "#b9c0c2"), "n2_hall": ("terrazzo", "#a7aeb2", "#b9c0c2"),
    "n_3f": ("terrazzo", "#aaaea6", "#bdc1b6"), "n3_hall": ("terrazzo", "#aaaea6", "#bdc1b6"), "n101": ("tiles", "#c3c4b8", "#b5b6aa"), "n201": ("tiles", "#bdc2c4", "#aeb4b8"),
    "n202": ("carpet", "#57706e", "#7a9690"), "n_proj": ("carpet", "#4b3f4e", "#665670"), "n301": ("tiles", "#c6bfae", "#b8b09f"), "n302": ("carpet", "#5b6a4c", "#7f9068", 32, "loom"), "n303": ("carpet", "#6a3f4a", "#8d5a64"),
    "skyway": ("rubber", "#5a6272"),
    "s101": ("vinyl", "#b3c4ba"), "s_hall": ("marble", "#b4bab4", "#8b948e", "#3f5a52"), "s_1f": ("terrazzo", "#a3b0a8", "#b5c1b7"), "s_2f": ("terrazzo", "#a3b0a8", "#b5c1b7"), "s2_hall": ("terrazzo", "#a3b0a8", "#b5c1b7"),
    "s_spec": ("planks", "#6f5140"), "s201": ("vinyl", "#c0ccca"), "s_cold": ("tiles", "#b8c8d2", "#a6b8c4", 8, "#8398a8", "random"), "s_office": ("carpet", "#6f6a55", "#8c866c"),
    "h_wait": ("vinyl", "#b8cfc6"), "h_1f": ("vinyl", "#b8cfc6"), "h_exam": ("vinyl", "#c6cfc0"), "h_ward": ("vinyl", "#c3c9d2"), "h_pharm": ("tiles", "#ccd6d0", "#bcc8c2", 16, "#98a8a2"),
    "c_hall": ("slabs", "#a49c92", "#b9afa2", 32, 16, "#7f776f"), "c101": ("tiles", "#c2ad8a", "#b39f7e"),
    "k_noodle": ("tiles", "#c58a62", "#b47a55", 16, "#8a5a40"), "k_drink": ("tiles", "#d6d2b0", "#a9c0a0", 16), "k_lunch": ("tiles", "#c9c3b4", "#b9b2a4", 8, "#968f84", "random"),
    "l_porch": ("planks", "#7a5a44"), "l_read": ("planks", "#6d4d3a"), "l_sem": ("planks", "#7e6048"), "l_prof": ("planks", "#694a38"), "l_tea": ("planks", "#86684c"),
    "ducks": ("planks", "#8c7658"), "nteach.t": ("terrazzo", "#a7aeb2", "#b9c0c2"), "sci.t": ("terrazzo", "#a3b0a8", "#b5c1b7"), "health.u": ("vinyl", "#b8cfc6"), "common.t": ("slabs", "#a49c92", "#b9afa2", 32, 16, "#7f776f"),
}
WALLS = {
    "pool": ("#d5e0e0", "#4f97ac", "tile8", 16, "#eef6f4"), "pool_hall": ("#dbe7e6", "#58a4b8", "full", 14), "pool_men": ("#dce8ec", "#6d9fc0", "full", 14), "pool_women": ("#eee2dc", "#cf9a8a", "full", 14),
    "pool_guard": ("#e6e2c8", "#c9583f", "plain", 13), "pool_pump": ("#a7a4a2", "#7d7a7a", "block"),
    "nteach": ("#e4e3da", "#6f8794", "plain", 13, "#d8a83f"), "n_big": ("#8f7a68", "#4f4a58", "acoustic", 16, "#d6a870"), "n_proj": ("#6a6070", "#443c4c", "plain", 14), "n201": ("#e2e4de", "#7a94a0", "tile4"),
    "n202": ("#dbe3da", "#5f8a80", "acoustic", 14), "n302": ("#e4e2cc", "#6f8358", "panel", 14, "#d6a870"), "n303": ("#a8747c", "#6d3f4a", "acoustic", 14), "skyway": ("#c6ced2", "#7d8b96", "plain", 13, "#e0b23f"),
    "sci": ("#dfe6dc", "#5e8a74", "tile8", 14, "#eef3ec"), "s_spec": ("#cdb892", "#5a4030", "panel", 16, "#b08a50"), "s_cold": ("#d3dee4", "#9fb6c2", "rib", 16, "#5b88a6"), "s201": ("#e4ebe6", "#8fb4a8", "tile8", 14),
    "s_office": ("#e2dcc4", "#7d7350", "panel", 14),
    "health": ("#e6ece6", "#8fc0b0", "plain", 13, "#f4f7f0"), "h_ward": ("#e4e8ee", "#9fb4cc", "plain", 13, "#f4f7f0"), "h_pharm": ("#ebeee6", "#6faa8e", "tile8", 14),
    "common": ("#dccfb2", "#9a6a4c", "tile4", 14), "c101": ("#e4dcc2", "#7a9a7c", "tile4", 14),
    "snack": ("#ecd6a4", "#c45c3c", "tile8", 14), "k_drink": ("#e2ecd0", "#6fae7c", "tile8", 14), "k_lunch": ("#e9e4d4", "#a8b4ae", "full", 14),
    "lit": ("#d8c39a", "#6a4434", "panel", 16, "#c9a86a"), "l_read": ("#cfb88e", "#5f3b30", "panel", 16, "#c9a86a"), "l_tea": ("#e0d0a8", "#7d8a5c", "panel", 14, "#c9a86a"),
    "glass": ("#cfe0d2", "#8fb09c", "plain", 12), "ducks": ("#b89c74", "#8a6c4c", "slats", 14),
}
OUT = {                                             # fronts seen from outside
    "pool": ("#cfdcdc", "#3f8aa4", "tile8", 15, "#eef6f4"), "nteach": ("#dedcd2", "#5f7888", "board", 14, "#d8a83f"), "sci": ("#d6ddd0", "#4f7d68", "tile8", 14, "#eef3ec"),
    "health": ("#e9eee8", "#6fb09a", "tile8", 13, "#f4f7f0"), "common": ("#c98f64", "#8f5138", "brick", 14, "#ecdfc0"), "snack": ("#e6c78c", "#b94f34", "tile8", 14, "#f6ecd0"),
    "lit": ("#9c5a44", "#74402f", "brick", 15, "#dcc89c"), "glass": ("#c4d8cc", "#7fa392", "plain", 12), "ducks": ("#a98c64", "#7a5e42", "slats", 14),
}
WINDOW = {"pool": "win_sport", "nteach": "win_ee", "sci": "win_union", "health": "win_teach", "common": "win_teach", "snack": "win_union", "lit": "win_lib", "glass": "win_sport", "ducks": "win_teach"}
TALLS = {"pool": 52, "nteach": 70, "sci": 60, "health": 34, "common": 34, "snack": 30, "lit": 36, "glass": 26, "ducks": 20}
PLATE = {"pool": ("#24708c", "#f2faf8"), "nteach": ("#3f5566", "#f6efd8"), "sci": ("#2f6650", "#f2f7ec"), "health": ("#f2f7f0", "#2f7a62"), "common": ("#7d4632", "#f8efd8"),
         "snack": ("#b8402c", "#fbeec4"), "lit": ("#4e2c26", "#ecd9a6"), "glass": ("#4b7a62", "#f2f7ec"), "ducks": ("#5a4230", "#f0e2c0")}
for _q in (WALLS, OUT, WINDOW, TALLS, PLATE):
    _q["glass1"] = _q["glass2"] = _q["glass"]
    _q["shed"] = _q["ducks"]


def floors(F) -> dict:
    return {k: (lambda p, v=v: getattr(F, v[0])(p, *v[1:])) for k, v in FLOORS.items()}


def walls(style) -> dict:
    return {k: style(*v) for k, v in WALLS.items()}


def fronts(style) -> dict:
    return {k: style(*v) for k, v in OUT.items()}


class Room(dormdress.Room):
    kind = "east"

    def lamp(self, x, y, color=WHITE, power=0.62, r=126, core=52, hw=34):
        self.C.lamp(self.kind, self.x + x, self.y + y, hw, 1, r, core, color, power)

    def grid(self, name, xs, ys):
        for y in ys:
            for x in xs:
                self.D.put(name, self.x + x, self.y + y, True)


def dress(D) -> None:
    global R
    R = type("Room", (Room,), {"D": D, "C": D.C})
    D.FOOT.update(dormdress.place_dorm.FOOT)       # the ones of place_east.py came in after the dormitory was furnished
    D.LOOSE.update(dormdress.place_dorm.LOOSE)
    names(D)
    swimming()
    lecture()
    upstairs()
    science()
    health()
    common()
    literature()
    greenhouses()
    park(D)
    streets(D)


def names(D) -> None:
    for text, x, y in (("游泳館", 484.6, 45), ("新教學樓", 372.5, 78), ("生命科學館", 429.4, 78), ("健康中心", 474.4, 78), ("共同大樓", 340.4, 100), ("文學院", 339.6, 117)):
        D.words(text, x, y, True, 24 if len(text) < 5 and text not in ("共同大樓",) else 12)
    for text, x, y in (("麵", 374.0, 100), ("飲料", 381.0, 100), ("自助餐", 389.4, 100), ("鴨寮", 353.4, 14), ("溫室 1", 424.4, 98), ("溫室 2", 449.4, 98),
                       ("101", 387.4, 71), ("201", 357.4, 143), ("202", 379.4, 143), ("放映室", 340.0, 143), ("301", 344.4, 167), ("自學中心", 357.0, 167), ("廣播社", 380.0, 167),
                       ("生物實驗室", 418.4, 71), ("標本室", 448.4, 71), ("培養室", 412.8, 143), ("冷藏室", 442.9, 143), ("系辦", 450.4, 143), ("診間", 483.6, 71), ("病房", 495.0, 71), ("藥房", 505.6, 71),
                       ("男", 455.0, 30), ("女", 469.0, 30), ("救生員", 495.0, 30)):
        D.words(text, x, y)


def swimming() -> None:
    r = R("pool_hall")
    for x in (6, 18, 30, 42, 54):
        r.lamp(x, 2.4, AQUA, 0.50, 170, 80, 60), r.lamp(x, 19.6, AQUA, 0.42, 170, 80, 60)
    r.grid("bleacher", (8, 13, 18, 23, 28, 33, 38, 43, 48), (2.6,))
    for x in (3.0, 57.4):
        r.put("bench", x, 21.6)
    r.grid("start_block", (6.0,), (9.6, 11.6, 13.6, 15.6, 17.6, 19.6)), r.put("guard_chair", 30.4, 21.6), r.put("board_rack", 3.0, 7.4), r.hang(("ring_hook", 2.4), ("ring_hook", 28.0), ("ring_hook", 57.6)), r.put("whiteboard", 52.6, 1.6), r.put("yoga_mats", 55.6, 2.4), r.put("bins", 2.4, 1.2), r.put("floodlight", 1.6, 5.0), r.put("floodlight", 58.4, 5.0), r.put("wet_sign", 35.6, 21.0), r.put("bag_lost", 26.2, 21.8)
    for rid in ("pool_men", "pool_women"):
        r = R(rid, (6.4, 3.0, WHITE, 0.56, 130))
        r.lamp(6.4, 9.0, WHITE, 0.48)
        r.grid("shower_stall", (0.95, 2.9, 9.9, 11.9), (1.2,))
        r.put("gym_bench", 4.4, 6.4), r.put("gym_bench", 7.6, 6.4), r.put("basin_row", 6.4 if rid == "pool_men" else 5.8, 11.6), r.put("wet_sign", 8.4, 3.4)
    r = R("pool_lobby", (6, 3.4, WHITE, 0.60, 150))
    r.put("reception", 2.4, 5.6), r.put("vending", 11.2, 1.0), r.put("trophy_case", 1.4, 1.0), r.put("bench", 10.4, 6.4), r.put("plant_tall", 9.0, 11.6), r.put("shoe_rack", 2.4, 11.7), r.hang(("notice_board", 8.6))
    r = R("pool_guard", (4.4, 3.0, WARM, 0.56, 120))
    r.put("office_desk", 4.2, 5.4), r.put("office_chair", 4.2, 4.4), r.put("bench", 5.4, 11.7)
    r = R("pool_pump", (4.4, 4.0, COOL, 0.42, 116))
    r.put("boiler", 2.0, 1.4), r.put("water_tank", 4.7, 1.6), r.put("motor_rig", 3.4, 7.0), r.put("motor_rig", 6.8, 9.2), r.put("gas_bottle", 0.7, 11.6), r.put("gas_bottle", 1.5, 11.6)


def lecture() -> None:
    r = R("n_big")
    for x in (5, 15, 25):
        r.lamp(x, 4.0, WARM, 0.52, 160, 70, 52), r.lamp(x, 11.0, WARM, 0.46, 160, 70, 52)
    r.put("projector_screen", 15.0, 0.02), r.put("podium", 9.4, 2.2), r.put("teacher_desk", 20.4, 2.0), r.put("speaker_small", 7.0, 1.0), r.put("speaker_small", 23.6, 1.0)
    for y in (5.1, 7.1, 9.1, 11.1, 13.1):                    # so that the middle of a tile is free between two rows, and a way can be found there
        r.grid("lecture_row", (4.9, 8.95, 13.9, 17.95, 22.9, 26.95), (y,))
    r = R("n_hall", (6, 4.0, WHITE, 0.60, 150))
    r.lamp(6, 12.0, WHITE, 0.52, 140)
    r.put("info_map", 9.0, 0.9)
    r.put("bench", 10.0, 14.6), r.put("plant_tall", 11.2, 6.4), r.put("bins", 1.4, 14.7), r.put("notice_board", 6.4, 0.02), r.put("vending", 11.0, 1.0)
    r = R("n101", (8, 4.0, WHITE, 0.58, 150))
    r.wal("blackboard", 4.4, 112, "")
    r.put("teacher_desk", 3.4, 1.9), r.grid("school_desk", (2, 4.2, 6.4, 11.4, 13.6), (3.6, 5.2, 6.8))
    r = R("n_1f", (5, 1.4, WHITE, 0.46, 120))
    r.lamp(13, 1.4, WHITE, 0.46, 120), r.put("water_cooler", 1.0, 0.95)


def upstairs() -> None:
    r = R("n_proj", (7, 5.0, GOLD, 0.44, 110))
    r.put("office_desk", 9.6, 1.4), r.put("projector", 5.4, 1.6), r.put("projector", 7.0, 1.6), r.put("shelf_metal", 10.6, 7.9), r.put("chairs_stack", 1.4, 7.9), r.put("cable_reel", 5.0, 7.8)
    r = R("n201", (8, 4.0, WHITE, 0.58, 150))
    r.wal("blackboard", 5, 112, "")
    r.put("teacher_desk", 3.6, 1.9), r.grid("school_desk", (2, 4.2, 6.4, 8.6, 14.8), (3.6, 5.2, 6.8))
    r = R("n202", (8, 4.0, COOL, 0.52, 150))
    r.grid("pc_desk", (2.0, 5.2, 9.2, 12.4), (3.0, 5.2)), r.put("whiteboard", 7.6, 1.0)
    r = R("n2_hall", (6, 5.4, WHITE, 0.56, 130))
    r.put("vending", 11.1, 7.6), r.put("bench", 10.6, 5.4)
    r = R("n_2f")
    for i in range(6):
        r.lamp(5 + i * 10, 1.4, WHITE, 0.44, 124)
    r.put("bench", 3.0, 0.95), r.put("plant_pot", 21.6, 0.95), r.put("info_board", 53.2, 0.95), r.put("bench", 57.0, 0.95), r.put("bag_lost", 30.0, 3.4)
    r = R("skyway")
    r.lamp(4, 1.4, COOL, 0.40, 120), r.lamp(12, 1.4, COOL, 0.40, 120)
    r.put("plant_pot", 3.4, 0.95), r.put("plant_pot", 12.6, 0.95), r.put("bench", 8.0, 0.95)
    r = R("n301", (9, 4.0, WHITE, 0.54, 150))
    r.wal("blackboard", 6, 112, "")
    r.put("teacher_desk", 4.6, 1.9), r.grid("school_desk", (2, 4.2, 6.4, 8.6, 10.8, 16.4), (3.6, 5.2, 6.8))
    r = R("n302", (5, 4.0, WARM, 0.52, 120))
    r.put("study_table", 2.6, 4.6), r.put("study_table", 7.4, 4.6), r.put("bookshelf", 8.8, 1.0), r.put("beanbag", 8.6, 7.4)
    r = R("n303", (8, 4.0, GOLD, 0.50, 130))
    r.put("mixer_desk", 3.0, 1.8), r.put("office_chair", 3.0, 3.0), r.put("mic_stand", 7.4, 2.0), r.put("osc_cart", 5.6, 1.4), r.put("sofa", 13.0, 5.0), r.put("speaker_small", 0.8, 7.8), r.put("coffee_table", 13.0, 6.6)
    r = R("n3_hall", (6, 5.4, WHITE, 0.52, 130))
    r.put("bench", 10.6, 5.4), r.put("plant_tall", 0.7, 5.4)
    r = R("n_3f")
    for i in range(6):
        r.lamp(5 + i * 10, 1.4, WHITE, 0.40, 120)
    r.put("chairs_stack", 3.0, 0.95), r.put("bench", 20.4, 0.95), r.put("notice_board", 42.0, 0.02), r.put("plant_pot", 58.8, 0.95)


def science() -> None:
    r = R("s101", (6, 4.0, WHITE, 0.62, 150))
    r.lamp(15, 4.0, WHITE, 0.62, 150)
    r.grid("bio_bench", (3.0, 7.4, 11.8, 17.0), (3.6, 6.2)), r.put("whiteboard", 6.0, 1.0), r.put("jar_shelf", 18.4, 0.9), r.put("skeleton", 9.4, 1.0), r.put("fridge_small", 11.6, 1.0)
    r = R("s_hall", (5, 5.0, WHITE, 0.58, 130))
    r.put("bust", 0.9, 5.4), r.put("plant_tall", 9.2, 5.4)
    r = R("s_spec", (8, 4.0, GOLD, 0.46, 140))
    r.top(0.2, "jar_shelf", 0.1, "jar_shelf", 1.0, "jar_shelf", 0.1, "jar_shelf", 0.1, "jar_shelf"), r.grid("jar_shelf", (3.0, 6.6, 10.2, 13.8), (4.9,)), r.put("skeleton", 0.7, 7.8), r.put("globe", 15.2, 7.8)
    r = R("s_1f")
    for i in range(5):
        r.lamp(5 + i * 9.6, 1.4, WHITE, 0.44, 124)
    r.put("bench", 5.0, 0.95), r.put("info_board", 32.0, 0.95), r.put("water_cooler", 46.6, 0.95), r.put("plant_pot", 11.0, 0.95)
    r = R("s201", (7, 4.0, WHITE, 0.60, 140))
    r.grid("bio_bench", (3.0, 8.2), (3.6, 6.4)), r.put("incubator", 13.0, 1.0), r.put("incubator", 11.0, 1.0), r.put("shelf_metal", 1.4, 1.0), r.put("fridge_small", 3.4, 1.0)
    r = R("s_cold", (4.5, 3.0, COOL, 0.46, 110))
    r.put("cold_box", 3.7, 1.0), r.hang(("sheet_log", 5.6)), r.put("shelf_metal", 7.7, 4.4), r.put("gas_bottle", 0.7, 7.8)
    r = R("s_office", (5, 4.0, WARM, 0.52, 120))
    r.put("office_desk", 2.4, 3.0), r.put("office_chair", 2.4, 4.2), r.put("office_desk", 7.4, 3.0), r.put("office_chair", 7.4, 4.2), r.put("cabinet", 1.0, 1.0), r.hang(("duty_board", 5.0)), r.put("shelf_mid", 8.8, 1.0)
    r = R("s2_hall", (6, 5.4, WHITE, 0.54, 130))
    r.put("bench", 10.6, 5.4), r.put("plant_tall", 11.2, 1.2)
    r = R("s_2f")
    for i in range(5):
        r.lamp(5 + i * 9.6, 1.4, WHITE, 0.42, 124)
    r.put("bench", 24.0, 0.95), r.put("cardboard", 46.0, 0.95), r.put("bins", 14.6, 0.95)


def health() -> None:
    r = R("h_wait", (7, 4.0, WHITE, 0.62, 150))
    r.put("reception", 11.0, 2.6), r.put("office_chair", 11.0, 1.6), r.put("water_cooler", 0.8, 1.0), r.put("plant_tall", 13.2, 7.0)
    r.grid("bench", (2.4, 5.0), (3.6, 5.4, 7.2)), r.hang(("notice_board", 4.6), ("queue_board", 11.0)), r.put("wheelchair", 7.6, 7.4)
    r = R("h_exam", (4, 3.6, WHITE, 0.60, 116))
    r.put("office_desk", 5.8, 3.4), r.put("office_chair", 5.8, 4.6), r.put("ward_bed", 0.9, 5.2), r.hang(("eye_chart", 3.0))
    r = R("h_ward", (6, 4.0, COOL, 0.46, 130))
    for i in range(4):                              # one bed to a bay; the curtains are doors (eastdef.py)
        r.put("ward_bed_b" if i == 1 else "ward_bed", 1.0 + 3 * i, 2.0)
    r.put("ward_bed", 0.9, 7.95), r.put("iv_stand", 2.6, 7.4), r.put("stretcher", 9.6, 7.6)
    r = R("h_pharm", (4, 3.6, WHITE, 0.58, 116))
    r.put("med_shelf", 1.3, 7.6), r.put("reception", 2.4, 4.6)
    r = R("h_1f")
    for i in range(4):
        r.lamp(6 + i * 11, 1.4, WHITE, 0.50, 130)
    r.put("bench", 24.6, 0.95), r.put("stretcher", 35.6, 0.95), r.put("wheelchair", 22.2, 0.95), r.put("plant_pot", 16.4, 0.95)


def common() -> None:
    r = R("c_hall", (4.5, 3.4, WARM, 0.50, 120))
    r.put("bikes", 1.4, 6.0), r.put("bench", 7.6, 8.8), r.put("notice_board", 7.4, 0.02)
    r = R("c101", (6, 4.0, WHITE, 0.56, 150))
    r.lamp(18, 4.0, WHITE, 0.56, 150)
    r.wal("blackboard", 8, 112, "")
    r.put("teacher_desk", 6.0, 1.9), r.grid("school_desk", (4.0, 6.2, 8.4, 12.0, 14.2, 16.4, 21.0, 23.0), (3.6, 5.2, 6.8))
    r = R("k_noodle", (3, 3.0, GOLD, 0.56, 104))
    r.put("rice_pot", 1.0, 1.2), r.put("canteen_counter", 2.1, 3.9)
    r = R("k_drink", (3, 3.0, WHITE, 0.56, 104))
    r.put("canteen_counter", 3.6, 5.6)
    r = R("k_lunch", (3.5, 3.0, WARM, 0.56, 104))
    r.put("stove", 2.9, 1.0), r.put("canteen_counter", 4.9, 5.0), r.put("tray_rack", 0.9, 5.2)


def literature() -> None:
    r = R("l_porch", (4.5, 4.0, GOLD, 0.48, 110))
    r.put("shoe_rack", 1.4, 1.0), r.put("bust", 7.8, 1.2), r.put("umbrellas", 0.8, 8.8)
    r = R("l_read", (7, 4.0, GOLD, 0.50, 130))
    r.top(0.1, "bookshelf", 0.05, "bookshelf", 0.05, "bookshelf", 0.05, "bookshelf", 0.05, "bookshelf", 0.05, "bookshelf"), r.put("study_table", 5.0, 5.0), r.put("study_table", 10.4, 5.0), r.put("book_cart", 13.6, 8.6)
    r = R("l_sem", (5, 4.0, GOLD, 0.48, 120))
    r.put("meeting_table", 5.4, 5.0), r.put("whiteboard", 5.4, 1.0), r.put("plant_pot", 10.2, 1.0)
    r = R("l_prof", (5, 4.0, GOLD, 0.44, 110))
    r.put("office_desk", 5.6, 3.6, own="prof_phone"), r.put("office_chair", 5.6, 2.4), r.put("bookshelf", 1.1, 1.0), r.put("bookshelf", 3.1, 1.0), r.put("book_pile", 8.2, 6.0), r.put("armchair", 3.4, 5.4)
    r = R("l_tea", (4.5, 4.0, GOLD, 0.50, 110))
    r.put("tea_counter", 4.6, 1.0), r.put("coffee_table", 4.6, 5.0), r.put("sofa", 4.6, 3.2)


def greenhouses() -> None:
    for rid in ("glass1", "glass2"):
        r = R(rid)
        r.lamp(10.5, 3.0, GREEN, 0.34, 150, 70, 60)
        r.grid("plant_shelf", (1.6, 4.0, 6.4, 14.6, 17.0, 19.4), (1.0,)), r.grid("seed_table", (3.2, 17.8), (3.8, 6.4))
    R("glass2").put("scarecrow", 9.0, 1.2), R("glass2").put("crates", 11.6, 1.2)
    r = R("ducks", (5, 2.0, GOLD, 0.30, 90))
    r.put("cardboard", 1.4, 1.2), r.put("cat_bowl", 6.6, 2.6)


def lantern(D, x, y) -> None:
    if D.put("street_lamp", x, y, True):
        D.C.lamp("street", x, y - 3.4, 2, 1, 112, 34, (1.0, 0.86, 0.60), 0.62)


def pavilion(D) -> None:
    """The house on the isle: four posts have boxes, the roof is drawn over whoever stands in it."""
    x0, x1, y0, y1 = 378.7, 385.3, 23.6, 27.6
    for x, y in ((x0, y0), (x1, y0)):
        D.put("lake_post", x, y, True)
    D.put("lake_pavilion", (x0 + x1) / 2, y1, True)


def park(D) -> None:
    put, flo = D.put, D.flo
    for x in (334, 352, 370, 392, 410, 428):
        lantern(D, x, 47.4), lantern(D, x + 6, 3.8)
    for x, y in ((332.4, 9.4), (333.0, 24.0), (334.6, 34.0), (342.0, 41.6), (336, 41.0), (361, 7.4), (372, 7.2), (398, 7.0), (410, 7.6), (422, 9.0), (433, 8.4), (437.6, 15.6), (436.4, 21.6), (420.6, 43.4), (412, 42.6),
                 (426.0, 13.4), (353.0, 43.2), (364.6, 43.6), (398.6, 43.4), (331.9, 30.4), (437.9, 29.0)):
        put("camphor" if (int(x) + int(y)) % 3 else "pine", x, y, True)
    for x, y in ((346, 44.6), (358, 44.4), (373, 44.5), (393, 44.5), (405, 44.6), (331.9, 20.0), (331.9, 38.0), (439.6, 12.0), (439.6, 34.0), (380, 7.0), (416, 7.0)):
        put("bench", x, y, True)
    for x, y in ((365, 6.8), (427, 18.6), (430.6, 21.4)):
        put("picnic_table", x, y, True)
    put("info_map", 388.4, 47.0), put("bins", 386, 44.4, True), put("bins", 437.8, 44.6, True)
    for x, y in ((340, 28), (347, 38), (415, 10), (424, 22), (401, 7)):
        flo("flowers", x, y, 80, 36, int(x) % 3)
    flo("leaves", 329, 5, 112 * 16, 5 * 16, 260), flo("leaves", 329, 41, 112 * 16, 6 * 16, 320), flo("leaves", 329, 10, 12 * 16, 32 * 16, 160), flo("leaves", 420, 10, 20 * 16, 32 * 16, 220)
    for x, y in ((378.0, 24.4), (385.6, 24.4)):
        put("bench", x, y, True)
    pavilion(D)
    for x, y, n in ((350.4, 29.4, "duck_a"), (352.4, 30.6, "duck_b"), (362.6, 36.4, "duck_a"), (404.8, 18.0, "duck_b"), (336.6, 10.6, "duck_a"), (432.0, 35.4, "duck_a"), (411.4, 32.0, "duck_b")):
        put(n, x, y)
    put("rowboat", 386.6, 40.6)


def streets(D) -> None:
    put, flo = D.put, D.flo
    for y in (62.6, 68.6, 74.6, 101.6, 107.6, 113.6):
        for x in (398.5, 402.5):
            put("royal_palm", x, y, True)
    for y in (60.4, 71.6, 78.8, 99.4, 110.6, 118.8):
        lantern(D, 396.6, y), lantern(D, 404.4, y)
    for x, y in ((394.0, 86.6), (407.0, 86.6), (394.0, 95.4), (407.0, 95.4)):
        put("bench", x, y, True)
    for x in (333, 349, 379, 412, 424, 445, 458, 480, 492, 506):          # none of them in front of a name
        lantern(D, x, 81.9)
    for x in (346, 356, 377, 384, 415, 421, 441, 449, 477, 485, 503):
        put("flower_bed", x, 81.7, True)
    for x in (335, 344, 353, 372, 381, 390, 412, 425, 438, 447, 456, 466, 480, 494, 505):
        put("camphor" if x % 3 else "pine", x, 58.9 if x % 2 else 58.7, True)
    for x in (337.6, 341.8, 346.0, 416.0, 420.2, 474.0, 478.2):
        put("bike_row", x, 85.6, True)
    put("scooter", 386.4, 86.0, True, v=0), put("scooter", 388.0, 86.0, True, v=2), put("scooter", 389.6, 86.0, True, v=4), put("bins_big", 393.0, 101.2, True)
    for x in (344.0, 354.0, 364.0):
        put("bench", x, 103.0, True)
    for y in (64.0, 78.0, 92.0, 106.0):
        lantern(D, 328.6, y), put("camphor", 330.0, y + 6, True)
    for x, n in ((338, "car_a"), (351, "car_b"), (420, "car_a"), (436, "car_b"), (468, "car_a"), (487, "car_b")):
        put(n, x, 55.9, True)
    for x, n in ((345, "car_b"), (428, "car_a"), (474, "car_b")):
        put(n, x, 123.3, True)
    for x in (336, 352, 372, 412, 440, 462, 482, 502):
        lantern(D, x, 57.0)
    # and what was left on the way to the new campus: the shuttle bus, a half closed lane, bicycles somebody ran into
    put("road_sign_e", 213.6, 57.4, True), put("road_sign_e", 284.6, 57.4, True)
    put("bus", 239.0, 55.7, True), put("bus_stop", 234.8, 57.6, True)
    put("barricade_a", 264.4, 51.4, True), put("cone", 261.4, 51.8, True), put("cone", 267.6, 52.2, True), put("cone", 268.6, 54.0, True), put("tent_folded", 263.4, 57.7, True)
    put("suitcase", 244.6, 57.2, True, late=True), put("bag_lost", 236.6, 53.6, late=True), put("bag_lost", 304.6, 52.2, late=True)
    put("bike_fallen", 303.0, 53.8, late=True), put("bike_fallen", 306.4, 52.8, late=True), put("bike_fallen", 308.8, 54.4, late=True)
    put("road_sign_w", 325.4, 57.4, True), put("road_sign_w", 408.4, 119.2, True)
    put("roll_bell", E.BELL[0], E.BELL[1], own="roll_bell", id="roll_bell")
    lantern(D, 395.0, 91.6), lantern(D, 406.0, 91.6)
    for n in E.CORN:                                # rows of corn: nobody bumps into them, a crouching person cannot be seen in them
        x, y, w, h = E.FIELDS[n]
        for j in range(1, h):
            for i in range(w // 2):
                if D.C.floor[y + j][x + 2 * i] == "Y" and D.C.floor[y + j][x + 2 * i + 1] == "Y" and (i * 7 + j * 5) % 13:
                    put("corn_a" if (i + j) % 2 else "corn_b", x + 2 * i + 1 + (0.3 if j % 2 else 0), y + j + 0.9, True)
    # the farm: a shed's worth of tools at the head of the road
    for x, y in ((409.8, 104.0), (410.4, 112.6), (424.0, 104.6), (431.6, 102.0), (437.6, 101.4), (506.8, 92.0), (507.0, 111.0), (446.0, 119.4), (466.6, 119.6)):
        put("camphor" if int(x) % 2 else "pine", x, y, True)
    put("crates", 449.0, 113.0, True), put("water_tank", 449.4, 117.4, True), put("bench", 483.4, 101.0, True)
    flo("leaves", 409, 101, 40 * 16, 18 * 16, 160)
