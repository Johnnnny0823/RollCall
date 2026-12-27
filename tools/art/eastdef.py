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
CORN = {1, 2}                                       # which of them stand high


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
    C.chamber("n_2f", "新教學樓二樓走廊", 329, 145, 60, 4, "t")
    C.carve(360, 142, 12, 3, "t")
    C.door("n_proj", "放映室門", "h", 336, 142, 2)
    C.door("n201", "新 201 教室門", "h", 354, 142, 2)
    C.door("n202", "新 202 教室門", "h", 376, 142, 2)
    C.chamber("skyway", "空橋", 390, 145, 16, 4, "t")
    C.door("sky_w", "空橋西門", "v", 389, 145, 3, "open", kind="metal", hp=140)
    C.door("sky_e", "空橋東門", "v", 406, 145, 3, kind="metal", hp=140)
    for wx in (331, 340, 349, 361, 371, 380, 391, 398):
        C.window("h", wx, 149, 6)
    C.storey("nteach3", "新教學樓 3 樓", "nteach", 3, 328, 155, 62, 21, "nteach")
    C.chamber("n301", "新 301 教室", 329, 158, 19, 8, "k")
    C.chamber("n302", "自學中心", 349, 158, 10, 8, "l")
    C.chamber("n3_hall", "新教學樓 3 樓樓梯間", 360, 158, 12, 8, "t")
    C.chamber("n303", "廣播社", 373, 158, 16, 8, "o")
    C.chamber("n_3f", "新教學樓三樓走廊", 329, 169, 60, 4, "t")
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
    C.chamber("s2_hall", "生命科學館 2 樓樓梯間", 422, 134, 12, 8, "t")
    C.chamber("s_cold", "冷藏室", 435, 134, 9, 8, "u")
    C.chamber("s_office", "生科系辦公室", 445, 134, 10, 8, "o")
    C.chamber("s_2f", "生命科學館二樓走廊", 407, 145, 48, 4, "t")
    C.carve(422, 142, 12, 3, "t")
    C.door("s201", "培養室門", "h", 416, 142, 2)
    C.door("s_cold", "冷藏室門", "h", 438, 142, 3, latch="lock", kind="metal", hp=180)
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
    C.chamber("h_pharm", "藥房", 499, 62, 8, 8, "u")
    C.chamber("h_1f", "健康中心走廊", 462, 73, 45, 4, "u")
    C.door("h_exam", "診間門", "h", 480, 70, 2)
    C.door("h_ward", "病房門", "h", 490, 70, 3)
    C.door("h_pharm", "藥房門", "h", 502, 70, 2, latch="lock", kind="metal", hp=160)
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


def slope_y(x: float) -> float:
    x0, y0, x1, y1 = SLOPE
    return y0 + (y1 - y0) * (x - x0) / (x1 - x0)


def farm(C) -> None:
    for i, x in enumerate((411, 436)):
        C.building(f"glass{i + 1}", "溫室", x, 87, 23, 13, "glass")
        C.chamber(f"glass{i + 1}", "溫室", x + 1, 90, 21, 7, "m")
        C.door(f"glass{i + 1}", "溫室門", "h", x + 10, 97, 2, "open" if i else "closed")
    x0, _, x1, _ = SLOPE
    for x in range(int(x0) - 6, int(x1) + 5):       # five rows of road, wherever it is not a house or the lane
        m = slope_y(x + 0.5)
        for y in range(int(math.floor(m - 2.4)), int(math.floor(m + 2.6))):
            if 86 <= y < 122 and C.grid[y][x] == C.FREE:
                C.fill(x, y, 1, 1, C.FREE, "a", 0)
    for x, y, w, h in FIELDS:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                if yy > slope_y(xx + 0.5) + 4.0:
                    C.fill(xx, yy, 1, 1, C.FREE, "m", 0)


def zones(C) -> None:
    for z in (("lake", "鴨母池", 325, 0, 119, 50), ("pool_front", "游泳館前", 444, 0, 67, 50), ("east_road_n", "環校北路", 325, 47, 186, 11),
              ("bell_way", "鐘大道", 392, 56, 17, 66), ("n_yard", "新教學樓前", 325, 56, 67, 30), ("sci_yard", "生命科學館前", 409, 56, 102, 30),
              ("common_yard", "小吃部前", 325, 86, 67, 36), ("farm", "實驗田", 409, 86, 102, 36), ("east_road_s", "環校南路", 325, 119, 186, 8)):
        C.zone(*z)
