"""Who is in 洛克齋 on the evening before the fair, and what each of them is busy with.

ROOMS: room -> (what one sees there first, [(act, thing, n), ...]). act = what the body does, thing = the sprite that belongs to
this person and stays behind when they are gone, n = how many do it together. Whoever dresses the rooms gives each one a place.
Named people are listed in CAST; they are not counted in ROOMS.
"""
ROOMS: dict[str, tuple[str, list[tuple[str, str, int]]]] = {
    # ground floor: guests, night owls, the ones who run the house
    "d101": ("行李還沒打開的轉學生，和三個教他怎麼搶洗衣機的學長", [("talk", "suitcase", 1), ("talk", "", 3), ("sleep", "eye_mask", 1), ("phone", "desk_fan", 1)]),
    "d102": ("校慶的戲服，趕工縫到半夜", [("sew", "costume_rack", 3), ("try_on", "mirror_tall", 1), ("sleep", "cloth_pile", 1), ("phone", "", 1)]),
    "d103": ("四個人圍著一鍋火鍋，窗戶全開怕被聞到", [("eat", "hotpot", 4), ("watch_door", "", 1), ("study", "lamp_desk", 1)]),
    "d104": ("用紙箱做運動會的加油看板", [("paint", "cheer_board", 3), ("cut", "cardboard", 1), ("dance", "speaker_small", 2)]),
    "d_lounge": ("電視新聞和泡麵", [("tv", "", 5), ("eat", "cup_noodle", 2), ("sleep", "mattress", 3), ("cards", "card_table", 4)]),
    "d_study": ("期中考沒過的人", [("study", "book_pile", 7), ("sleep_desk", "book_pile", 2)]),
    "d_shop": ("賣到十二點", [("keeper", "", 1), ("queue", "", 3)]),
    "d_mail": ("找包裹", [("look", "parcel", 2)]),
    "d_porter": ("登記簿和值班電話", []),
    "dorm_lobby": ("進進出出", [("walk", "", 5), ("couple", "", 2)]),
    # first sleeping floor
    "d201": ("吉他，三個人聽，有一個音一直彈錯", [("guitar", "guitar", 1), ("listen", "", 3), ("sleep", "earplugs", 1), ("phone", "", 1)]),
    "d202": ("魔術社的房間：撲克牌、一隻兔子布偶、鎖著的箱子", [("magic", "magic_box", 1), ("listen", "", 2), ("cards", "card_table", 2), ("read", "", 1)]),
    "d203": ("牆上全是漫畫，漫畫通在講十條守則", [("listen", "", 2), ("read", "manga_wall", 2), ("sleep", "", 1)]),
    "d204": ("算塔羅。桌上那張是高塔", [("tarot", "tarot_table", 1), ("listen", "", 2), ("face_mask", "vanity", 1), ("phone", "string_lights", 1)]),
    "d205": ("體育系：床底全是啞鈴", [("pushup", "dumbbells", 2), ("count", "", 1), ("eat", "protein_tub", 1), ("sleep", "", 1)]),
    "d206": ("門關著，裡面沒開燈。五個室友都被趕去樓下睡了", [("fever", "", 1)]),
    "d207": ("熱舞社對著落地鏡練校慶的舞", [("dance", "speaker_small", 4), ("film", "phone_tripod", 1), ("stretch", "", 1)]),
    "d208": ("啦啦隊縫彩球，有人在哭，旁邊的人陪著", [("sew", "pompoms", 3), ("cry", "", 1), ("comfort", "", 1), ("phone", "", 1)]),
    "d2bath_m": ("蒸氣、水聲、有人在唱歌", [("shower", "", 3), ("brush", "", 2), ("towel", "wash_basin", 1)]),
    "d2bath_f": ("排隊等吹風機", [("shower", "", 3), ("dry_hair", "", 2), ("towel", "wash_basin", 1)]),
    "d2dry": ("曬衣服，兩個人在說悄悄話", [("hang_clothes", "drying_rack", 1), ("couple", "", 2)]),
    "d2tea": ("泡麵、洗水果", [("cook", "kettle", 2)]),
    # second sleeping floor
    "d301": ("四台螢幕連線，喊得整層都聽得到", [("game", "pc_desk", 4), ("sleep", "earplugs", 1), ("eat", "cup_noodle", 1)]),
    "d302": ("圍棋社和象棋社住同一間，中間貼了膠帶", [("chess", "go_board", 2), ("chess", "xiangqi_board", 2), ("listen", "", 2)]),
    "d303": ("樂儀隊擦樂器，不准吹", [("polish", "tuba", 2), ("polish", "drum_case", 1), ("read", "", 2)]),
    "d304": ("養了一整排盆栽，還有一隻不該在這裡的貓", [("water", "plant_shelf", 1), ("pet", "cat_bed", 2), ("study", "lamp_desk", 1)]),
    "d305": ("空的。大家都去樓下看電視了，燈沒關", [("sleep", "", 1)]),
    "d306": ("主角的房間", [("pack", "backpack_open", 1), ("phone", "", 1)]),
    "d307": ("情侶吵架，另外三個人假裝在讀書", [("argue", "", 2), ("study", "lamp_desk", 3)]),
    "d308": ("打電話回家的人。每天這個時間", [("phone", "photo_wall", 1), ("sew", "", 1), ("sleep", "", 2), ("study", "lamp_desk", 1)]),
    "d3bath_m": ("有人在鏡子前練習耍帥", [("shower", "", 2), ("brush", "", 1)]),
    "d3bath_f": ("水聲", [("shower", "", 2), ("brush", "", 2)]),
    "d3dry": ("收衣服，看得到遠處的救護車燈", [("look", "drying_rack", 2)]),
    "d3tea": ("微波爐", [("cook", "kettle", 1), ("walk", "", 1)]),
    # basement
    "db_laundry": ("六台洗衣機，一台在轉沒有人來拿的外套", [("wash_clothes", "laundry_basket", 3), ("read", "", 1)]),
    "db_games": ("桌球和撞球", [("pingpong", "pingpong_table", 2), ("billiards", "billiard_table", 2), ("listen", "", 2)]),
    "db_gym": ("啞鈴和一台會響的跑步機", [("lift", "dumbbells", 3), ("run_belt", "treadmill", 1)]),
    "db_copy": ("影印機，點名簿放在上面", [("copy", "copier", 1)]),
    "db_bikes": ("修腳踏車", [("repair", "bike_stand", 1)]),
    "db_net": ("資訊社：六個人、八台機器、一堆線", [("game", "pc_desk", 2), ("type", "server_rack", 3), ("sleep_desk", "", 1)]),
    "db_clubs": ("搬校慶的東西", [("carry", "crates", 3)]),
    "db_tables": ("自動販賣機前面", [("talk", "", 3)]),
    "dorm_court": ("三對三，燈亮到十一點", [("shoot", "basketball", 6), ("listen", "", 3)]),
}
# who, where they are at ten in the evening
CAST = {
    "you": "d306", "jiahao": "d3bath_m", "manga": "d203", "believer": "dorm_yard", "yandere": "d3tea", "teacher": "d_porter", "warden": "d_porter", "washer": "d2bath_m",
    "net_head": "db_net", "go_head": "d302", "chess_head": "d302", "magician": "d202", "dance_head": "d207", "cheer_head": "d208", "runner_head": "dorm_court",
}

if __name__ == "__main__":
    n = sum(k for _, a in ROOMS.values() for _, _, k in a)
    print(n, "people and", len(CAST), "with a name;", len({a for _, r in ROOMS.values() for a, _, _ in r}), "things to do;", len({t for _, r in ROOMS.values() for _, t, _ in r if t}), "belongings")
