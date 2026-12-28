"""The new campus, east of the dormitory: a lake with an island, a swimming hall, an avenue with a bell in the middle, five
houses, a health centre, and the fields behind them that a slanting road cuts in two.

build() is called by campusdef.py before walls(), after the dormitory. Nothing west of column 325 moves, so the first night,
its balance and every old save stay as they were. The upper storeys lie below row 131, in columns nobody used before.

  row    2..49   lake and swimming hall
        50..57   north road
        59..79   新教學樓 | 鐘大道 | 生命科學館, 健康中心
        81..85   the lane between the houses
        87..121  共同大樓, 小吃部, 文學院 | 鐘大道 | greenhouses, 斜坡路, 實驗田
       122..125  south road
"""
from __future__ import annotations

import math

X0, X1 = 325, 509                                   # first column of the new ground, first one behind it
BELL = (400.5, 91.0)                                # foot of the bell tower
LAKE = (382.0, 25.0, 35.0, 16.0)                    # middle and half axes, tiles
SMALL = [(338.5, 13.0, 7.5, 6.0), (433.0, 37.0, 8.0, 6.5)]
ISLE = (382.0, 25.0, 6.5, 4.5)
POOL = (452, 13, 50, 12)                            # the basin
SLOPE = (414.0, 122.0, 504.0, 86.0)                 # the slanting road, from the south road up to the lane
FIELDS = [(452, 110, 14, 10), (469, 104, 14, 16), (486, 98, 20, 10), (486, 111, 20, 9)]      # below the road
CORN = {1, 2}                                       # which of them stand high: their soil is "Y", and nobody sees far in it
BAYS = [486, 489, 492, 495]                         # the ward: four beds, each two tiles wide behind a curtain


def build(C) -> None:
    grounds(C)
    lake(C)
    pool(C)
    teaching(C)
    science(C)
    health(C)
    common(C)
    letters(C)
    farm(C)
    zones(C)


def inside(x, y, e, grow=0.0) -> bool:
    return ((x + 0.5 - e[0]) / (e[2] + grow)) ** 2 + ((y + 0.5 - e[1]) / (e[3] + grow)) ** 2 < 1.0


def grounds(C) -> None:
    C.fill(X0, 0, X1 - X0, C.GROUND + 4, C.VOID, "x", 0)
    C.carve(X0, 50, X1 - X0, 6, "a", 0)             # both roads run on
    C.carve(X0, 56, X1 - X0, 2, "i", 0)
    C.carve(X0, 58, X1 - X0, 64, "g", 0)
    C.carve(X0, 122, X1 - X0, 4, "a", 0)
    C.carve(327, 2, 117, 46, "g", 0)                # the park round the lake
    C.carve(442, 4, 4, 44, "c", 0)                  # between the park and the swimming hall
    C.carve(327, 47, 182, 3, "i", 0)
    C.carve(325, 58, 4, 64, "i", 0)                 # path behind the dormitory
    C.carve(329, 81, 180, 5, "i", 0)                # the lane between the houses
    C.carve(396, 56, 9, 66, "i", 0)                 # 鐘大道: two pavements, two strips of green, the way in the middle
    for x in (398, 402):
        C.carve(x, 60, 1, 19, "g", 0)
        C.carve(x, 98, 1, 21, "g", 0)
    C.carve(392, 84, 17, 13, "i", 0)                # the square with the bell
    C.carve(329, 102, 67, 2, "i", 0)                # between 共同大樓 and 文學院
    C.carve(329, 119, 67, 3, "i", 0)


def lake(C) -> None:
    """Shallow water (z) along the bank can be waded, slowly; the deep (q) cannot be walked on."""
    C.carve(329, 4, 113, 2, "c", 0)                 # the walk round it
    C.carve(329, 4, 2, 44, "c", 0)
    C.carve(440, 4, 2, 44, "c", 0)
    C.carve(329, 45, 113, 2, "c", 0)
    for e, rim in [(LAKE, 2.6)] + [(s, 1.6) for s in SMALL]:
        for y in range(2, 48):
            for x in range(327, 444):
                if inside(x, y, e):
                    if inside(x, y, e, -rim):
                        C.fill(x, y, 1, 1, C.LOW, "q", 0)
                    else:
                        C.fill(x, y, 1, 1, C.FREE, "z", 0)
    for y in range(2, 48):                          # the island, with a rim one can wade along
        for x in range(327, 444):
            if inside(x, y, ISLE, 1.4):
                C.fill(x, y, 1, 1, C.FREE, "z", 0)
            if inside(x, y, ISLE):
                C.fill(x, y, 1, 1, C.FREE, "g", 0)
    C.carve(377, 23, 11, 5, "c", 0)                 # floor of the pavilion
    C.carve(381, 27, 3, 18, "w", 0)                 # south bridge, from the walk to the island
    C.carve(387, 24, 31, 3, "w", 0)                 # east bridge, on to the swimming hall
    C.carve(418, 24, 22, 3, "c", 0)
    C.building("ducks", "鴨寮", 345, 6, 12, 10, "shed")
    C.chamber("ducks", "鴨寮", 346, 9, 10, 4, "w")
    C.door("ducks", "鴨寮門", "h", 350, 13, 2)


def pool(C) -> None:
    C.building("pool", "游泳館", 446, 3, 62, 44, "pool")
    C.chamber("pool_hall", "游泳池", 447, 6, 60, 23, "u")
    x, y, w, h = POOL
    C.fill(x, y, w, h, C.FREE, "z", 1)
    C.chamber("pool_men", "男更衣室", 447, 32, 13, 12, "u")
    C.chamber("pool_women", "女更衣室", 461, 32, 13, 12, "u")
    C.chamber("pool_lobby", "游泳館大廳", 475, 32, 12, 12, "t")
    C.chamber("pool_guard", "救生員室", 488, 32, 9, 12, "o")
    C.chamber("pool_pump", "泳池機房", 498, 32, 9, 12, "e")
    C.door("pool_men", "男更衣室北門", "h", 452, 29, 2)
    C.door("pool_women", "女更衣室北門", "h", 466, 29, 2)
    C.door("pool_in", "泳池門", "h", 479, 29, 3, "open")
    C.door("pool_guard_n", "救生員室北門", "h", 491, 29, 2)
    C.door("pool_men_e", "男更衣室門", "v", 460, 40, 3)
    C.door("pool_women_e", "女更衣室門", "v", 474, 40, 3)
    C.door("pool_guard", "救生員室門", "v", 487, 40, 3)
    C.door("pool_pump", "泳池機房門", "v", 497, 36, 3, latch="lock", kind="metal", hp=140)
    C.door("pool_s", "游泳館大門", "h", 479, 44, 3, "open", kind="metal", hp=140)
    C.door("pool_w", "游泳館西門", "v", 446, 24, 3, kind="metal", hp=140)
    for wx in (450, 463, 490, 499):
        C.window("h", wx, 44, 6)


def teaching(C) -> None:
    """新教學樓: the big lecture hall fills one end of the ground floor. Its projection room is upstairs, with a stair of its own."""
    C.building("nteach", "新教學樓", 330, 59, 62, 21, "nteach")
    C.chamber("n_big", "大教室", 331, 62, 30, 15, "o")
    C.chamber("n_hall", "新教學樓大廳", 362, 62, 12, 15, "t")
    C.chamber("n101", "新 101 教室", 375, 62, 16, 8, "k")
    C.chamber("n_1f", "新教學樓一樓走廊", 374, 73, 17, 4, "t")
    C.door("n_big_e", "大教室前門", "v", 361, 65, 3)
    C.door("n_big_e2", "大教室後門", "v", 361, 72, 3)
    C.door("n_big_s", "大教室側門", "h", 334, 77, 3, kind="metal", hp=140)
    C.door("n101", "新 101 教室門", "h", 384, 70, 2)
    C.door("n_s", "新教學樓大門", "h", 366, 77, 3, "open", kind="metal", hp=140)
    C.door("n_e", "新教學樓東門", "v", 391, 73, 3, kind="metal", hp=140)
    for wx in (342, 351, 376, 383):
        C.window("h", wx, 77, 6)
    # one storey for two houses: the way across the avenue is indoors
    C.storey("up2", "新校區二樓", "nteach", 2, 328, 131, 128, 21, "nteach")
    C.chamber("n_proj", "放映室", 329, 134, 12, 8, "o")
    C.chamber("n201", "新 201 教室", 342, 134, 17, 8, "k")
    C.chamber("n2_hall", "新教學樓 2 樓樓梯間", 360, 134, 12, 8, "t")
    C.chamber("n202", "新 202 語言教室", 373, 134, 16, 8, "o")
    C.chamber("n_2f", "新教學樓 2 樓走廊", 329, 145, 60, 4, "t")
    C.carve(360, 142, 12, 3, "t")
    C.door("n_proj", "放映室門", "h", 336, 142, 2)
    C.door("n201", "新 201 教室門", "h", 354, 142, 2)
    C.door("n202", "新 202 教室門", "h", 376, 142, 2)
    C.chamber("skyway", "空橋", 390, 145, 16, 4, "t")
    C.fill(390, 131, 16, 10, C.VOID, "x")           # no storey behind the bridge: one looks into the crowns of the trees
    C.door("sky_w", "空橋西門", "v", 389, 145, 3, "open", kind="metal", hp=140)
    C.door("sky_e", "空橋東門", "v", 406, 145, 3, kind="metal", hp=140)
    for wx in (331, 340, 349, 361, 371, 380, 391, 398):
        C.window("h", wx, 149, 6)
    C.storey("nteach3", "新教學樓 3 樓", "nteach", 3, 328, 155, 62, 21, "nteach")
    C.chamber("n301", "新 301 教室", 329, 158, 19, 8, "k")
    C.chamber("n302", "自學中心", 349, 158, 10, 8, "l")
    C.chamber("n3_hall", "新教學樓 3 樓樓梯間", 360, 158, 12, 8, "t")
    C.chamber("n303", "廣播社", 373, 158, 16, 8, "o")
    C.chamber("n_3f", "新教學樓 3 樓走廊", 329, 169, 60, 4, "t")
    C.carve(360, 166, 12, 3, "t")
    C.door("n301", "新 301 教室門", "h", 341, 166, 2)
    C.door("n302", "自學中心門", "h", 353, 166, 2)
    C.door("n303", "廣播社門", "h", 376, 166, 2, latch="lock")
    for wx in (331, 340, 349, 361, 371, 380):
        C.window("h", wx, 173, 6)
    C.stairs("n_a", 364.5, 62.7, 362.5, 134.7, "上 2 樓", "回 1 樓")
    C.stairs("n_b", 369.5, 134.7, 365.5, 158.7, "上 3 樓", "回 2 樓")
    C.stairs("n_p", 333.0, 62.7, 331.5, 134.7, "上 2 樓放映室", "下 1 樓大教室")
    C.look("sky_look", 398, 148, 400.5, 100, "看向鐘大道")
    C.look("n3_look", 385, 172, 400.5, 92, "看向點名鐘")


def science(C) -> None:
    C.building("sci", "生命科學館", 408, 59, 50, 21, "sci")
    C.chamber("s101", "生物實驗室", 409, 62, 20, 8, "f")
    C.chamber("s_hall", "生命科學館大廳", 430, 62, 10, 8, "t")
    C.chamber("s_spec", "標本室", 441, 62, 16, 8, "l")
    C.chamber("s_1f", "生命科學館走廊", 409, 73, 48, 4, "t")
    C.carve(430, 70, 10, 3, "t")
    C.door("s101", "生物實驗室門", "h", 422, 70, 3)
    C.door("s_spec", "標本室門", "h", 444, 70, 2)
    C.door("s_s", "生命科學館大門", "h", 433, 77, 3, "open", kind="metal", hp=140)
    C.door("s_w", "生命科學館西門", "v", 408, 73, 3, kind="metal", hp=140)
    for wx in (411, 419, 439, 448):
        C.window("h", wx, 77, 7)
    C.chamber("s201", "培養室", 407, 134, 14, 8, "f")
    C.chamber("s2_hall", "生科館 2 樓樓梯間", 422, 134, 12, 8, "t")
    C.chamber("s_cold", "冷藏室", 435, 134, 9, 8, "u")
    C.chamber("s_office", "生科系辦公室", 445, 134, 10, 8, "o")
    C.chamber("s_2f", "生科館 2 樓走廊", 407, 145, 48, 4, "t")
    C.carve(422, 142, 12, 3, "t")
    C.door("s201", "培養室門", "h", 416, 142, 2)
    C.door("s_cold", "冷藏室門", "h", 438, 142, 3, latch="card", kind="metal", hp=180)
    C.door("s_office", "生科系辦公室門", "h", 447, 142, 2, latch="lock")
    for wx in (409, 418, 427, 436, 445):
        C.window("h", wx, 149, 7)
    C.stairs("s_a", 433.0, 62.7, 425.0, 134.7, "上 2 樓", "回 1 樓")


def health(C) -> None:
    C.building("health", "健康中心", 461, 59, 47, 21, "health")
    C.chamber("h_wait", "候診區", 462, 62, 14, 8, "u")
    C.carve(462, 70, 14, 3, "u")                    # open to the corridor
    C.chamber("h_exam", "診間", 477, 62, 8, 8, "u")
    C.chamber("h_ward", "病房", 486, 62, 12, 8, "u")
    for x in BAYS[1:]:                              # partitions between the beds
        C.fill(x - 1, 62, 1, 4, C.NEW, "x", 1)
    C.fill(497, 62, 1, 4, C.NEW, "x", 1)
    C.chamber("h_pharm", "藥房", 499, 62, 8, 8, "u")
    C.chamber("h_1f", "健康中心走廊", 462, 73, 45, 4, "u")
    C.door("h_exam", "診間門", "h", 480, 70, 2)
    C.door("h_ward", "病房門", "h", 490, 70, 3)
    C.door("h_pharm", "藥房門", "h", 502, 70, 2, latch="lock", kind="metal", hp=160)
    for i, x in enumerate(BAYS):                    # curtains are doors that a single blow tears down
        C.DOORS.append(dict(id=f"drape{i}", name="布簾", axis="h", x=x, y=63, size=2, open=i == 1, latch="", kind="curtain", hp=6, rect=[x * C.T, 65 * C.T + 6, 2 * C.T, 6]))
    C.door("h_s", "健康中心大門", "h", 467, 77, 3, "open", kind="metal", hp=140)
    C.door("h_e", "健康中心側門", "h", 498, 77, 3, kind="metal", hp=140)
    for wx in (474, 482, 490):
        C.window("h", wx, 77, 6)


def common(C) -> None:
    """One room deep: every room has its own way out to the lane, and the shops a shutter."""
    C.building("common", "共同大樓", 330, 87, 36, 15, "common")
    C.chamber("c_hall", "共同大樓川堂", 331, 90, 9, 9, "t")
    C.chamber("c101", "共同教室", 341, 90, 24, 9, "k")
    C.door("c_n", "川堂北門", "h", 334, 87, 3, "open", kind="metal", hp=140)
    C.door("c_s", "川堂南門", "h", 334, 99, 3, "open", kind="metal", hp=140)
    C.door("c101", "共同教室門", "v", 340, 93, 3)
    C.door("c101_s", "共同教室南門", "h", 360, 99, 2)
    for wx in (343, 350):
        C.window("h", wx, 99, 7)
    C.building("snack", "小吃部", 368, 87, 23, 15, "snack")
    C.chamber("k_noodle", "麵店", 369, 90, 6, 9, "p")
    C.chamber("k_drink", "飲料店", 376, 90, 6, 9, "p")
    C.chamber("k_lunch", "自助餐", 383, 90, 7, 9, "p")
    C.door("k_noodle", "麵店鐵捲門", "h", 370, 99, 3, "open", kind="shutter", hp=220)
    C.door("k_drink", "飲料店鐵捲門", "h", 377, 99, 3, "open", kind="shutter", hp=220)
    C.door("k_lunch", "自助餐鐵捲門", "h", 385, 99, 3, "open", kind="shutter", hp=220)
    C.door("k_back", "廚房通道", "v", 375, 91, 2)
    C.door("k_back2", "廚房通道", "v", 382, 91, 2)


def _loose(x: int, y: int) -> bool:
    h = (x * 374761393 + y * 668265263) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return (h ^ (h >> 16)) % 6 == 0


def letters(C) -> None:
    """文學院: no corridor at all. One room opens into the next, over old boards."""
    C.building("lit", "文學院", 330, 104, 61, 15, "lit")
    rooms = [("l_porch", "文學院玄關", 9), ("l_read", "系圖書室", 15), ("l_sem", "討論室", 11), ("l_prof", "教授研究室", 11), ("l_tea", "茶室", 9)]
    x = 331
    for i, (rid, name, w) in enumerate(rooms):
        C.chamber(rid, name, x, 107, w, 9, "w")
        x += w + 1
        if i < len(rooms) - 1:
            C.door(rid + "_e", name + "東側門", "v", x - 1, 108 if i % 2 else 112, 3)
    C.door("lit_s", "文學院大門", "h", 334, 116, 3, "open", kind="metal", hp=120)
    C.door("lit_e", "文學院後門", "h", 384, 116, 2, kind="metal", hp=120)
    for wx in (342, 349, 358, 370):
        C.window("h", wx, 116, 6)
    for y in range(107, 116):                       # every seventh board or so has come loose: "W"
        for cx in range(331, 390):
            if C.floor[y][cx] == "w" and _loose(cx, y):
                C.floor[y][cx] = "W"


def slope_y(x: float) -> float:
    x0, y0, x1, y1 = SLOPE
    return y0 + (y1 - y0) * (x - x0) / (x1 - x0)


def farm(C) -> None:
    for i, x in enumerate((411, 436)):
        C.building(f"glass{i + 1}", "溫室", x, 87, 23, 13, "glass")
        C.chamber(f"glass{i + 1}", "溫室", x + 1, 90, 21, 7, "m")
        C.door(f"glass{i + 1}", "溫室門", "h", x + 10, 97, 2, "open" if i else "closed")
        for wx in (x + 2, x + 14):                  # a house of glass: whoever is inside sees out of it
            C.window("h", wx, 97, 7)
    x0, _, x1, _ = SLOPE
    for x in range(int(x0) - 6, int(x1) + 5):       # five rows of road, wherever it is not a house or the lane
        m = slope_y(x + 0.5)
        for y in range(int(math.floor(m - 2.4)), int(math.floor(m + 2.6))):
            if 86 <= y < 122 and C.grid[y][x] == C.FREE:
                C.fill(x, y, 1, 1, C.FREE, "a", 0)
    for n, (x, y, w, h) in enumerate(FIELDS):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                if yy > slope_y(xx + 0.5) + 4.0:
                    C.fill(xx, yy, 1, 1, C.FREE, "Y" if n in CORN else "m", 0)


def zones(C) -> None:
    for z in (("lake", "鴨母池", 325, 0, 119, 50), ("pool_front", "游泳館前", 444, 0, 67, 50), ("east_road_n", "環校北路", 325, 47, 186, 11),
              ("bell_way", "鐘大道", 392, 56, 17, 66), ("n_yard", "新教學樓前", 325, 56, 67, 30), ("sci_yard", "生命科學館前", 409, 56, 50, 30), ("health_yard", "健康中心前", 459, 56, 52, 30),
              ("common_yard", "小吃部前", 325, 86, 67, 36), ("farm", "實驗田", 409, 86, 102, 36), ("east_road_s", "環校南路", 325, 119, 186, 8),
              ("east_road_n", "環校北路", 205, 47, 120, 9)):              # behind the dormitory, where nothing had a name yet
        C.zone(*z)


# --------------------------------------------------------------------------
# What the game itself has to know: cupboards, places with a name, who stands where
# --------------------------------------------------------------------------
def fixtures(C) -> None:
    """Called after the cupboards of the old campus, so that nothing there changes its number."""
    C.locker("lk_pool1", 448.8, 37.4, ["cloth", "plate", "tape", "bandage"], 1)
    C.locker("lk_pool2", 462.8, 37.4, ["plate", "cloth", "bread", "cloth"], 2)
    C.locker("lk_new1", 379.4, 74, ["cloth", "tape", "bread", "wood"], 1)
    C.locker("lk_new2", 346.6, 146, ["tape", "scrap", "bandage", "bread"], 2)
    C.locker("lk_sci1", 452.4, 74, ["plate", "alcohol", "cloth", "tape"], 2)
    c = C.cupboard
    c("pool_kit", "cabinet", 490.0, 33, 26, 10, ["bandage", "kit", "cloth", "tape"])
    c("pool_tools", "shelf_tools", 505.6, 33, 34, 10, ["scrap", "wood", "tape", "battery"])
    c("n_desk", "cabinet", 388.4, 63, 26, 10, ["tape", "cloth", "wood", "scrap"])
    c("n_club", "cabinet", 387.2, 159, 26, 10, ["battery", "tape", "scrap", "ring"])
    c("n_study", "vending", 350.6, 159, 22, 9, ["bread", "can", "bread", "can"], lock=2)
    c("sci_lab", "shelf_mid", 411, 63, 36, 10, ["alcohol", "cloth", "alcohol", "tape"])
    c("sci_cold", "cold_box", 436.4, 135, 32, 11, ["kit", "alcohol", "bandage", "kit"])
    c("sci_cold2", "cold_box", 442.8, 135, 32, 11, ["bandage", "cloth", "alcohol", "bandage"])
    c("med1", "med_shelf", 500.6, 63, 36, 10, ["bandage", "kit", "alcohol", "bandage"])
    c("med2", "med_shelf", 503.0, 63, 36, 10, ["kit", "bandage", "bandage", "alcohol"])
    c("med3", "med_shelf", 505.6, 63, 36, 10, ["bandage", "alcohol", "bandage", "cloth"])
    c("exam", "cabinet", 478.2, 63, 26, 10, ["bandage", "cloth", "tape", "alcohol"])
    c("noodle", "fridge", 372.0, 91, 28, 10, ["bread", "can", "bread", "can"])
    c("drink", "fridge", 379.0, 91, 28, 10, ["can", "can", "bread", "can"])
    c("lunch", "shelf_mid", 388.4, 91, 36, 10, ["bread", "bread", "can", "yam"])
    c("lit_tea", "cabinet", 388.6, 108, 26, 10, ["bread", "tape", "bread", "cloth"])
    c("lit_desk", "cabinet", 377.6, 108, 26, 10, ["tape", "tape", "cloth", "bandage"])
    c("ducks", "crates", 354.4, 10.2, 30, 16, ["cloth", "tape", "cloth", "wood"], False)
    c("glass", "tool_rack", 422.4, 91, 32, 8, ["scrap", "tape", "wood", "scrap"])
    for k, x, y in (("roll_bell", BELL[0], BELL[1] + 0.4), ("exam_desk", 482.75, 65.3), ("cold_log", 440.6, 134.7), ("duty_torn", 450.0, 134.7), ("pharm_in", 503.6, 68.2),
                    ("pharm_out", 503.0, 73.5), ("pool_pole", 475.0, 6.8), ("h_queue", 473.0, 66.4), ("yam_a", 459.4, 114.6), ("yam_b", 496.6, 115.4), ("yam_c", 462.4, 117.6), ("prof_phone", 374.6, 110.8)):
        C.anchor(k, x, y)


ROAM = [(334, 46), (356, 46), (392, 46), (422, 46), (330, 24), (440, 20), (372, 4), (410, 5), (383, 25), (436, 8), (444, 30), (335, 53), (372, 53), (418, 53), (470, 53), (498, 53),
        (400, 64), (400, 76), (396, 92), (404, 108), (340, 83), (376, 83), (430, 83), (468, 83), (498, 83), (346, 103), (380, 103), (350, 120), (386, 120), (327, 70), (327, 100),
        (458, 26), (482, 27), (498, 27), (480, 38), (452, 36), (492, 40), (346, 75), (355, 64), (366, 70), (368, 75), (382, 75), (382, 68), (420, 68), (436, 66), (450, 68), (418, 75), (446, 75),
        (466, 66), (470, 75), (488, 75), (491, 68), (346, 97), (356, 97), (372, 96), (386, 96), (338, 112), (346, 114), (360, 112), (374, 114), (387, 113),
        (420, 94), (446, 94), (430, 112), (455, 104), (476, 112), (498, 103), (500, 116), (438, 119), (350, 140), (352, 147), (376, 146), (366, 140), (398, 147), (418, 147), (412, 140), (428, 140), (446, 147),
        (338, 163), (352, 164), (366, 164), (380, 163), (350, 171), (376, 171)]
PATHS = [[(334, 47), (380, 46.4), (386, 47.4), (420, 46.4), (440.8, 46), (440.8, 26), (420, 25), (392, 25), (382.4, 30), (382.4, 45)],
         [(332, 83), (366, 82), (398, 83), (400.5, 100), (400.5, 118), (378, 120), (336, 120.4), (327, 110), (327, 86)],
         [(400.5, 60), (404, 82), (434, 82), (434, 75), (420, 75), (434, 75), (434, 83), (468, 83), (468, 75), (470, 83), (498, 83), (440, 84)],
         [(480, 48), (480, 39), (480, 27), (460, 27), (496, 27), (480, 27), (480, 48), (442, 48)]]
STAND = [(349.6, 34.6, "u"), (351.2, 34.8, "u"), (346.4, 45.0, "u"), (374.0, 41.8, "u"), (392.0, 41.8, "u"), (383.4, 24.6, "l"), (380.6, 26.0, "r"),            # the lake: bread for the ducks, sketchbooks
         (371.4, 101.4, "u"), (371.6, 102.7, "u"), (370.8, 103.6, "u"), (378.4, 101.4, "u"), (378.8, 102.8, "u"), (386.0, 101.4, "u"), (386.6, 102.6, "u"), (386.2, 103.8, "u"),       # in front of the shops
         (473.0, 65.6, "u"), (472.0, 66.6, "u"), (472.6, 67.8, "u"), (471.4, 68.6, "u"), (465.6, 64.4, "r"), (468.6, 71.6, "u"), (469.8, 72.4, "u"), (480.6, 74.2, "u"), (491.0, 74.4, "u"),       # three times as many as on other days
         (447.8, 21.0, "r"), (448.0, 14.4, "r"), (478.0, 26.4, "u"), (486.0, 26.6, "u"), (503.6, 18.4, "l"),                                                   # the team trains
         (342.4, 65.2, "u"), (346.0, 65.0, "u"), (344.2, 73.0, "u"), (356.6, 75.6, "u"), (443.6, 67.8, "u"), (420.4, 67.6, "u")]
