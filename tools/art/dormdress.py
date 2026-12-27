"""洛克齋 furnished: every room of dormdef.py, its corridors, the ground around it, and where everybody is on the evening before.

campusdress.py runs dress(itself) at its end. Coordinates inside a room are tiles from its upper left floor tile; a room is
17 x 10, an end room 10 x 10. top() lines things up along the upper wall, foot() along the lower one, side() along the walls
left and right. FLOORS and WALLS give rooms their own colours, campuspaint.py mixes them in.

  PLACES   room -> [{act, thing, x, y, face}, ...] one per person of dormlives.ROOMS, in tiles of the map. Who lies in bed also has
           `bed` (its sprite) and `lift` (px above the foot line of the bed): x, y is on the foot line, so that they sort in front.
           Who takes a shower stands behind the curtain (`in`).
  CAST     the same for the people with a name.
"""
from __future__ import annotations

import dormdef
import dormlives
import place_dorm

PLACES: dict[str, list[dict]] = {}
CAST: dict[str, dict] = {}
MISSING: list[str] = []
# what a thing of dormlives.py is called in the atlas
SPRITE = {"pingpong_table": "pingpong", "copier": "photocopier", "kettle": "tea_counter", "washer": "washer_left"}
WARM, GOLD, COOL, VIOLET, WHITE, GREEN = (1.0, 0.90, 0.70), (1.0, 0.80, 0.52), (0.72, 0.86, 1.0), (0.84, 0.70, 1.0), (0.94, 1.0, 0.96), (0.84, 1.0, 0.84)

# kind of floor, colours (campusfloors.py)
FLOORS = {
    "d101": ("planks", "#a67a52"), "d102": ("carpet", "#6d4f63"), "d103": ("planks", "#8f5f45"), "d104": ("vinyl", "#b9a98a"),
    "d201": ("planks", "#b0855a"), "d202": ("carpet", "#4a3f63", "#6f6290", 32, "loom"), "d203": ("planks", "#96704f"), "d204": ("carpet", "#6a4a6e"),
    "d205": ("rubber",), "d206": ("planks", "#6f5a50"), "d207": ("planks", "#c29662"), "d208": ("carpet", "#a86a6a"),
    "d301": ("carpet", "#39415c"), "d302": ("planks", "#9d7a4c"), "d303": ("carpet", "#70403d", "#955f50", 32, "loom"), "d304": ("planks", "#a88b62"),
    "d305": ("planks", "#8a6a56"), "d306": ("planks", "#a5744c"), "d307": ("carpet", "#5d6b74"), "d308": ("planks", "#b58a68"),
}
WALLS = {
    "d101": ("#e9e2cc", "#7fae9c"), "d102": ("#e6d6d2", "#94708c", "plain"), "d103": ("#efdcb8", "#a9603f", "panel"), "d104": ("#f0e6c2", "#d99a4a", "plain"),
    "d201": ("#e3dcc0", "#8a6a48", "panel"), "d202": ("#cfc6dc", "#5a4a80", "panel"), "d203": ("#e8dfc4", "#5d8a78", "plain"), "d204": ("#e4d0dc", "#8c5f88", "plain"),
    "d205": ("#cdd4d4", "#4f6f86", "block"), "d206": ("#c9c6b8", "#6f7f7a", "plain"), "d207": ("#f0e0c4", "#c97b52", "plain"), "d208": ("#f2d9cf", "#c9706a", "plain"),
    "d301": ("#b9c2d2", "#3f4a6e", "plain"), "d302": ("#ead9b2", "#84603c", "slats"), "d303": ("#e6d4b8", "#7a3b3b", "panel"), "d304": ("#dfe8cc", "#6f9a62", "plain"),
    "d305": ("#e4dccb", "#8f8a78", "plain"), "d306": ("#ecdfc0", "#4f7f8c", "panel"), "d307": ("#d6dee0", "#6d8796", "plain"), "d308": ("#f1e2cc", "#b98a78", "plain"),
    "d_lounge": ("#ecd9b4", "#8a4a3c", "panel"), "d_study": ("#dfe3d6", "#4f6f78", "panel"), "d_shop": ("#f4e2b8", "#cf6a3c", "tile8"), "db_gym": ("#a9b0b8", "#4d5a70", "plain"),
    "db_net": ("#aab6c4", "#3d4c68", "rib"), "db_plant": ("#a39d98", "#7d7472", "block"), "db_store": ("#aca59c", "#857a72", "block"), "db_clubs": ("#b9b09f", "#8a7a66", "block"),
    "db_bikes": ("#b4afa8", "#8f8783", "block"), "db_esc": ("#b0aaa4", "#8a817c", "block"), "db_games": ("#d8d0b0", "#4d7a62", "panel"), "db_laundry": ("#dfeae4", "#7fb4c0", "full"),
}
for _r in ("d1wc", "d2bath_m", "d2bath_f", "d3bath_m", "d3bath_f"):
    WALLS[_r] = ("#e3ece6", "#86bcb8" if _r.endswith("m") else "#d3a49c", "full")


def floors(F) -> dict:
    return {k: (F.rubber if v[0] == "rubber" else lambda p, v=v: getattr(F, v[0])(p, *v[1:])) for k, v in FLOORS.items()}


def walls(style) -> dict:
    return {k: style(*v) for k, v in WALLS.items()}


def dress(D) -> None:
    global R
    D.FOOT.update(place_dorm.FOOT)
    D.LOOSE.update(place_dorm.LOOSE | {"photo_row"})
    R = type("Room", (Room,), {"D": D, "C": D.C})
    ground_floor()
    second()
    third()
    wet_rooms()
    cellar()
    halls()
    outside(D)
    for r, (_, acts) in dormlives.ROOMS.items():
        want = sorted((a, t) for a, t, n in acts for _ in range(n))
        have = sorted((p["act"], p["was"]) for p in PLACES.get(r, []))
        if want != have:
            MISSING.append(f"{r}: wanted {want}, placed {have}")
    for k in dormlives.CAST:
        if k not in CAST:
            MISSING.append(f"{k} has no place")
    for p in [q for v in PLACES.values() for q in v]:
        del p["was"]


def width(name) -> float:
    """Tiles a thing takes along a wall, two pixels of air included."""
    if name.startswith(("shower_busy", "shower_cub")):
        return 2.0                                         # wall to wall
    return (max(place_dorm.SIZES.get(name, (0, 0))[0], R.D.FOOT.get(name, (0,))[0]) + 2) / 16


class Room:
    """One room; at[name] = where its things ended up."""

    def __init__(self, rid, lamp=None):
        z = next(q for q in self.C.ZONES if q["id"] == rid)
        self.id, self.x, self.y, self.w, self.h, self.at = rid, z["x"], z["y"], z["w"], z["h"], {}
        PLACES.setdefault(rid, [])
        if lamp:
            self.lamp(*lamp)

    def lamp(self, x, y, color=WARM, power=0.62, r=126, core=50):
        self.C.lamp("dorm", self.x + x, self.y + y, 14, 1, r, core, color, power)

    def put(self, name, x, y, **kw):
        n, i = name, 2
        while n in self.at:
            n, i = f"{name}#{i}", i + 1
        self.at[n] = (x, y)
        return self.D.put(name, self.x + x, self.y + y, **kw)

    def line(self, y, x, *things):
        """Side by side from x on; a number leaves a gap."""
        for t in things:
            if isinstance(t, str):
                self.put(t, x + width(t) / 2, y)
                x += width(t)
            else:
                x += t
        return x

    def top(self, x, *things):
        return self.line(0.95, x, *things)

    def foot(self, x, *things):
        return self.line(9.95, x, *things)

    def side(self, where, *things):
        """(name, y) along the left or the right wall."""
        for n, y in things:
            w = width(n) / 2 - 0.02
            self.put(n, w if where == "l" else self.w - w, y)

    def hang(self, *things):
        """Sprites on the upper wall."""
        for n, x in things:
            self.put(n, x, 0.02)

    def wal(self, kind, x, *a):
        self.D.wal(kind, self.x + x, self.y - 2, *a)

    def flo(self, kind, x, y, *a):
        self.D.flo(kind, self.x + x, self.y + y, *a)

    def rug(self, x, y, w, h, c, c2):
        """Middle in tiles, size in tiles."""
        self.flo("rug", x - w / 2, y - h / 2, int(w * 16), int(h * 16), c, c2)

    def spot(self, pos):
        if isinstance(pos[0], str):
            x, y = self.at[pos[0]]
            return x + pos[1], y + pos[2]
        return pos

    def who(self, *people):
        """(act, thing, (x, y) or (name of a thing here, dx, dy), face)"""
        for act, thing, pos, face in people:
            x, y = self.spot(pos)
            PLACES[self.id].append(dict(act=act, thing=SPRITE.get(thing, thing), x=round(self.x + x, 2), y=round(self.y + y, 2), face=face, was=thing))

    def bed(self, thing, name, level=0):
        x, y = self.at[name]
        n = name.split("#")[0]
        PLACES[self.id].append(dict(act="sleep", thing=n if thing == "mattress" else thing, x=round(self.x + x, 2), y=round(self.y + y, 2), face="l", bed=n, lift=place_dorm.LIE[n][level], was=thing))

    def wash(self, name):
        x, y = self.at[name]
        PLACES[self.id].append(dict(act="shower", thing="", x=round(self.x + x, 2), y=round(self.y + y - 0.4, 2), face="d", **{"in": name.split("#")[0]}, was=""))

    def cast(self, who, pos, face):
        x, y = self.spot(pos)
        CAST[who] = dict(room=self.id, x=round(self.x + x, 2), y=round(self.y + y, 2), face=face)


# --------------------------------------------------------------------------
# Ground floor
# --------------------------------------------------------------------------
def ground_floor() -> None:
    r = R("d101", (10.6, 4.4))                             # the one who arrived today
    r.top(0, "wardrobe_e", "bunk_a", 1.7, "lamp_desk_d", 0.2, "bunk_h", 1.6, "bunk_d")
    r.hang(("poster_race", 5.6), ("poster_sea", 12.2))
    r.side("r", ("bedv_a", 5.0))
    r.foot(7.2, "drawers", "bed_b", 0.6, "umbrellas")
    r.foot(0.1, "shoe_rack")
    r.rug(10.4, 5.4, 5.6, 3.6, "#6b7f7c", "#cbb68a")
    r.put("suitcase", 10.6, 5.9), r.put("suitcase_up", 12.6, 5.2), r.put("parcel", 13.2, 9.0), r.put("desk_fan", 1.0, 4.4), r.put("skateboard", 3.0, 7.0), r.put("eye_mask", 3.3, 1.7)
    r.flo("papers", 11.4, 6.6, 3, 14, "forms")
    r.who(("talk", "suitcase", ("suitcase", 0, 0.7), "u"), ("talk", "", (8.8, 5.2), "r"), ("talk", "", (9.9, 4.2), "d"), ("talk", "", (11.6, 4.2), "d"), ("phone", "desk_fan", ("desk_fan", 0.2, 0.7), "u"))
    r.bed("eye_mask", "bunk_a")

    r = R("d102", (10.4, 4.0, WARM, 0.66))                  # costumes
    r.top(0, "bunk_f", "costume_rack", 0.2, "mirror_tall", 0.9, "costume_rack", 0.2, "wardrobe_c", "bunk_c")
    r.side("l", ("bunkv_d", 4.7))
    r.side("r", ("bedv_b", 5.0))
    r.put("sew_table", 10.8, 4.9), r.put("sew_table", 13.8, 4.9), r.put("cloth_pile", 12.3, 6.9)
    r.foot(7.6, "cardboard", 0.2, "mattress_c", 0.3, "laundry_basket", 0.3, "drawers")
    r.flo("confetti", 8.6, 4.8, 7 * 16, 3 * 16, 46), r.flo("cable", 11.0, 4.7, ((1.0, 0.5), (2.0, -0.4)))
    r.who(("sew", "costume_rack", ("sew_table", 0, 0.45), "u"), ("sew", "costume_rack", ("sew_table#2", 0, 0.45), "u"), ("sew", "costume_rack", ("cloth_pile", 0, 0.6), "u"),
          ("try_on", "mirror_tall", ("mirror_tall", 0.1, 0.8), "u"), ("phone", "", (3.0, 4.4), "r"))
    r.bed("cloth_pile", "mattress_c")

    r = R("d103", (8.4, 4.2, GOLD, 0.68))                  # hot pot, windows wide open
    r.top(0, "bunk_b", "wardrobe_b", "noodle_shelf", "fridge_small", 2.8, "lamp_desk", "bunk_e")
    r.hang(("sign_nofire", 10.0),)
    r.side("r", ("bunkv_b", 4.7))
    r.side("l", ("bedv_c", 4.9))
    r.put("hotpot", 9.4, 5.4), r.put("fruit_bowl", 6.8, 6.7), r.put("cup_noodle", 12.0, 6.8)
    for n, x, y in (("cushion_a", 7.3, 5.0), ("cushion_b", 11.5, 5.0), ("cushion_c", 8.6, 6.2), ("cushion_d", 10.2, 6.2)):
        r.put(n, x, y)
    r.foot(7.0, "bed_d", 0.4, "drawers", 0.3, "desk_fan", 0.5, "shoe_rack")
    r.who(("eat", "hotpot", (7.3, 5.0), "r"), ("eat", "hotpot", (11.5, 5.0), "l"), ("eat", "hotpot", (8.6, 6.2), "u"), ("eat", "hotpot", (10.2, 6.2), "u"),
          ("watch_door", "", (3.4, 7.6), "d"), ("study", "lamp_desk", ("lamp_desk", 0, 0.45), "u"))

    r = R("d104", (9.4, 4.0, WHITE, 0.62))                 # the board for the sports day
    r.top(0, "bunk_c", "lamp_desk_c", 1.5, "cheer_board", 1.5, "wardrobe_c", "bunk_f")
    r.hang(("poster_stars", 6.1), ("poster_race", 11.4))
    r.side("l", ("bedv_b", 5.0))
    r.side("r", ("bunkv_c", 4.7))
    r.foot(7.6, "cardboard", 0.6, "bed_c", 0.4, "sash_box")
    r.put("cardboard", 3.4, 5.4), r.put("speaker_small", 14.4, 5.4), r.put("cushion_a", 2.6, 6.8)
    r.flo("splats", 7.0, 1.4, 6 * 16, 3 * 16, 70), r.flo("papers", 9.4, 4.4, 5, 20, "sketch")
    r.who(("paint", "cheer_board", ("cheer_board", -1.2, 0.75), "u"), ("paint", "cheer_board", ("cheer_board", 0.1, 0.95), "u"), ("paint", "cheer_board", ("cheer_board", 1.3, 0.75), "u"),
          ("cut", "cardboard", ("cardboard#2", 0.1, 0.7), "u"), ("dance", "speaker_small", (11.0, 6.2), "r"), ("dance", "speaker_small", (12.9, 6.6), "l"))

    r = R("d_guest", (5.0, 4.4, GOLD, 0.5, 104))
    r.top(0, "wardrobe_b", "bed_c", 0.5, "coffee_table", 0.4, "plant_tall")
    r.hang(("poster_sea", 6.0))
    r.side("r", ("armchair", 4.0)), r.put("sofa", 1.5, 5.9), r.put("coffee_table", 1.6, 7.4)
    r.rug(4.6, 4.8, 3.8, 3.0, "#5c7a74", "#d6b878"), r.wal("clock", 7.6)

    r = R("d_lounge", (8.2, 3.6, COOL, 0.6, 124))          # the news, noodles, and five people who were sent out of 206
    r.lamp(28.6, 4.0, GOLD, 0.62, 128)
    r.top(0.2, "plant_tall", 0.3, "bookshelf", 1.0, "sofa", 0.3, "tv_big", 0.3, "sofa", 0.5, "noodle_shelf", 0.2, "vending", 0.3, "water_cooler")
    r.top(26.3, "tea_counter", 0.3, "aquarium", 0.3, "plant_tall")
    r.wal("clock", 13.4), r.wal("aircon", 5.8)
    for i, (x, y) in enumerate(((6.4, 3.6), (8.2, 3.3), (10.0, 3.6), (7.3, 4.8), (9.3, 4.9))):
        r.put("cushion_" + "abcda"[i], x, y)
        r.who(("tv", "", (x, y), "u"))
    r.rug(8.2, 4.2, 7.0, 3.6, "#7a4438", "#d8ac6c")
    r.side("l", ("armchair", 3.6)), r.put("beanbag", 12.3, 3.9), r.put("coffee_table", 2.0, 5.6)
    r.put("canteen_table", 19.4, 5.2), r.put("cup_noodle", 17.2, 5.9)
    r.who(("eat", "cup_noodle", (18.4, 5.85), "u"), ("eat", "cup_noodle", (20.6, 5.85), "u"))
    r.put("card_table", 28.8, 5.0)
    for n, x, y, f in (("cushion_a", 27.0, 4.6, "r"), ("cushion_b", 30.6, 4.6, "l"), ("cushion_c", 28.1, 5.8, "u"), ("cushion_d", 29.5, 5.8, "u")):
        r.put(n, x, y), r.who(("cards", "card_table", (x, y), f))
    r.foot(1.0, "mattress_a", 0.6, "mattress_b", 0.6, "mattress_c", 0.5, "backpack_open", 0.4, "laundry_basket")
    for n in "abc":
        r.bed("mattress", "mattress_" + n)
    r.put("mattress_a", 15.9, 9.95), r.put("partition_a", 12.6, 8.0)
    r.foot(26.4, "sofa", 0.4, "magazine_rack", 0.3, "plant_pot")
    r.flo("papers", 29, 7, 4, 26, "news")

    r = R("d_study", (8.5, 4.6, WHITE, 0.58, 134))         # who failed the mid-term
    r.top(0, "bookshelf", 0.1, "bookshelf", 0.2, "globe")
    r.top(10.4, "whiteboard", 0.2, "bookshelf", 0.1, "water_cooler")
    r.hang(("sign_quiet", 6.2)), r.wal("clock", 12.6)
    for j, y in enumerate((4.2, 7.2)):
        for i, x in enumerate((2.9, 8.3, 13.7)):
            r.put("study_table", x, y)
    for x, y in ((0.7, 6.9), (5.4, 4.1), (11.0, 7.0), (16.2, 4.0)):
        r.put("book_pile", x, y)
    for i, (n, dx) in enumerate((("study_table", -0.9), ("study_table", 0.9), ("study_table#2", 0), ("study_table#3", -0.8), ("study_table#4", 0.8), ("study_table#5", -0.9), ("study_table#6", 0.9))):
        r.who(("study", "book_pile", (n, dx, 0.45), "u"))
    r.who(("sleep_desk", "book_pile", ("study_table#3", 0.9, 0.45), "u"), ("sleep_desk", "book_pile", ("study_table#5", 0.9, 0.45), "u"))
    r.foot(0.6, "bookshelf", 0.4, "beanbag", 7.8, "plant_pot", 0.4, "return_box")
    r.flo("papers", 8, 8.2, 6, 60, "study")

    r = R("d_shop", (4.6, 5.0, GOLD, 0.64, 104))
    r.top(0, "noodle_shelf"), r.put("vending", 9.2, 7.0)
    r.put("snack_counter", 2.4, 5.0), r.hang(("snack_sign", 8.4))
    r.side("r", ("fridge_small", 4.4)), r.put("canteen_table", 6.6, 9.6), r.put("parcel", 0.95, 9.9)
    r.who(("keeper", "", (2.4, 3.9), "d"), ("queue", "", (2.6, 5.7), "u"), ("queue", "", (3.3, 6.8), "u"), ("queue", "", (4.2, 7.9), "l"))

    r = R("d_mail", (5.0, 4.4, WARM, 0.5, 100))
    r.put("mailboxes", 1.97, 1.6), r.top(7.5, "shelf_metal")
    r.side("r", ("parcel", 4.4), ("boxes_corr", 6.4)), r.put("crate_stack", 1.4, 6.6), r.put("parcel", 3.7, 9.95), r.put("bench", 7.4, 9.9), r.put("notice_board", 8.6, 0.0)
    r.flo("papers", 5, 5.4, 5, 24, "post")
    r.who(("look", "parcel", ("parcel#2", 0.1, -1.1), "d"), ("look", "parcel", ("parcel", -1.4, 0.2), "r"))

    r = R("d_porter", (8.6, 4.0, GOLD, 0.6, 112))          # register and night telephone
    r.top(6.6, "shelf_mix", "game_tv", 2.4, "bed_a")
    r.top(0, "cabinet")
    r.hang(("key_wall", 12.8)), r.wal("clock", 5.9)
    r.put("porter_desk", 8.4, 5.4), r.put("office_chair", 10.0, 3.7), r.put("umbrellas", 1.0, 4.4), r.put("bins", 1.2, 9.9), r.side("r", ("armchair", 5.0)), r.put("coffee_table", 13.4, 5.0)
    r.foot(6.0, "sofa", 0.5, "plant_tall", 0.4, "boxes_corr", 1.6, "plant_pot"), r.rug(8.4, 4.0, 6.0, 2.4, "#5a6a58", "#c9b27a")
    r.cast("teacher", (8.3, 3.9), "d"), r.cast("warden", (6.7, 6.4), "r")

    r = R("dorm_lobby", (6.0, 5.6, WARM, 0.6, 118))
    r.top(0.2, "plant_tall"), r.put("bench", 1.2, 3.8), r.put("bench", 1.2, 6.0), r.put("umbrellas", 0.7, 9.9), r.put("shoe_rack", 1.2, 8.6)
    r.put("info_board", 10.7, 2.2), r.put("vending", 11.1, 5.0), r.put("plant_tall", 11.2, 6.9), r.put("suitcase_up", 1.75, 9.9), r.put("bins", 10.9, 8.6)
    r.flo("footprints", 5.4, 8.8, 2, -9, 10, "#6b5f5a")
    r.who(("walk", "", (5.6, 6.4), "u"), ("walk", "", (7.2, 8.0), "u"), ("walk", "", (4.4, 4.0), "d"), ("walk", "", (8.4, 3.2), "l"), ("walk", "", (6.6, 1.6), "u"), ("couple", "", (2.8, 5.4), "r"), ("couple", "", (3.7, 5.4), "l"))


# --------------------------------------------------------------------------
# Second floor
# --------------------------------------------------------------------------
def second() -> None:
    r = R("d201", (9.4, 4.2, GOLD, 0.62))                  # the guitar, one note wrong every time
    r.top(0, "bunk_d", "wardrobe_a", 0.4, "keyboard", 1.5, "amp", 0.3, "bunk_a", "bunk_b")
    r.hang(("poster_band", 8.5))
    r.side("l", ("bedv_c", 5.0))
    r.rug(10.2, 5.4, 6.4, 3.6, "#7c3340", "#d6a870")
    r.put("guitar", 11.9, 5.0), r.put("beanbag", 7.8, 5.2), r.put("cushion_b", 9.0, 6.6), r.put("cushion_c", 11.2, 6.8), r.put("earplugs", 1.9, 1.8)
    r.foot(7.4, "bed_d", 0.4, "road_case", 0.3, "drawers")
    r.flo("papers", 9.9, 5.8, 5, 16, "chords")
    r.who(("guitar", "guitar", (10.3, 4.6), "d"), ("listen", "", (8.9, 5.0), "r"), ("listen", "", (9.0, 6.6), "u"), ("listen", "", (11.2, 6.8), "u"), ("phone", "", (2.6, 6.2), "r"))
    r.bed("earplugs", "bunk_d")

    r = R("d202", (8.8, 4.0, VIOLET, 0.60))                # magic
    r.top(0, "bunk_c", "bunk_g", 1.5, "magic_box", 1.6, "shelf_mix", "bunk_g")
    r.hang(("poster_stars", 6.8), ("string_lights", 8.6))
    r.side("r", ("bunkv_d", 4.7))
    r.put("card_table", 11.6, 5.6), r.put("cushion_a", 10.0, 5.4), r.put("cushion_d", 13.3, 5.4), r.put("partition_b", 1.4, 5.0)
    r.foot(7.2, "bookshelf", 0.4, "bed_b", 0.4, "costume_rack"), r.put("beanbag", 1.0, 7.0)
    r.flo("rug", 6.0, 1.3, 90, 34, "#3f2f5c", "#d8b45a"), r.flo("confetti", 5.6, 1.4, 100, 40, 40)
    r.who(("magic", "magic_box", ("magic_box", -1.5, 0.5), "r"), ("listen", "", (7.2, 3.9), "u"), ("listen", "", (9.0, 3.9), "u"), ("cards", "card_table", (10.0, 5.4), "r"), ("cards", "card_table", (13.3, 5.4), "l"), ("read", "", (2.3, 7.0), "r"))
    r.cast("magician", ("magic_box", 1.5, 0.6), "l")

    r = R("d203", (8.6, 4.4, WARM, 0.6))                   # comics up to the ceiling
    r.top(0, "manga_wall", "manga_wall", "manga_wall", 0.1, "suitcase_up", "bunk_h")
    r.side("l", ("bunkv_a", 5.0)), r.side("r", ("bunkv_b", 5.0))
    r.foot(7.4, "bookshelf", "bookshelf", 0.3, "bed_c", 0.4, "drawers")
    r.rug(9.0, 5.0, 6.0, 3.4, "#4f6a80", "#e0c27a"), r.put("beanbag", 3.2, 4.4), r.put("book_pile", 14.4, 6.2), r.put("book_pile", 2.9, 6.8), r.put("cushion_c", 8.2, 5.8), r.put("cushion_a", 9.8, 5.8), r.put("book_pile", 1.2, 7.0)
    r.who(("listen", "", (8.2, 5.8), "u"), ("listen", "", (9.8, 5.8), "u"), ("read", "manga_wall", ("manga_wall", 0.4, 0.8), "u"), ("read", "manga_wall", ("beanbag", 0.1, 0.55), "d"))
    r.bed("", "bunk_h"), r.cast("manga", (9.0, 4.1), "d")

    r = R("d204", (9.6, 4.4, GOLD, 0.58, 116))             # the tower
    r.top(0, "bunk_f", "vanity", 0.3, "wardrobe_b", 5.0, "wardrobe_c", 0.2, "bunk_e")
    r.hang(("string_lights", 9.0), ("photo_wall", 9.0))
    r.side("l", ("bunkv_c", 4.7)), r.side("r", ("bedv_b", 5.0))
    r.rug(9.8, 5.2, 6.0, 4.0, "#46356a", "#d8b45a"), r.put("tarot_table", 9.8, 5.2), r.put("cushion_a", 8.8, 6.3), r.put("cushion_b", 10.9, 6.3)
    r.foot(7.0, "plant_pot", 0.3, "drawers", 0.2, "bed_c", 0.4, "mirror_tall", 0.5, "plant_tall")
    r.who(("tarot", "tarot_table", ("tarot_table", 0, -1.3), "d"), ("listen", "", (8.8, 6.3), "u"), ("listen", "", (10.9, 6.3), "u"), ("face_mask", "vanity", ("vanity", 0, 0.7), "u"), ("phone", "string_lights", (14.6, 2.0), "l"))

    r = R("d205", (6.8, 4.6, WHITE, 0.6))                  # sports students. Door in the upper wall: from here on the lower row
    r.top(0, "bunk_h", "wardrobe_e", 0.2, "bunk_a", 1.0), r.top(13.3, "weight_rack")
    r.hang(("poster_body", 8.0))
    r.side("l", ("bunkv_a", 4.7)), r.put("bench_press", 4.2, 9.9), r.put("ball_rack", 7.6, 9.9), r.put("bed_a", 11.0, 9.95)
    for x, y in ((3.6, 6.6), (13.6, 4.4), (8.8, 4.0), (13.3, 9.8)):
        r.put("dumbbells", x, y)
    r.put("yoga_mat", 6.0, 5.2), r.put("yoga_mat", 9.6, 6.6), r.put("basketball", 2.4, 8.4), r.put("laundry_basket", 0.8, 6.4), r.put("protein_tub", 15.9, 4.4)
    r.who(("pushup", "dumbbells", (6.0, 5.2), "l"), ("pushup", "dumbbells", (9.6, 6.6), "l"), ("count", "", (7.8, 5.4), "d"), ("eat", "protein_tub", (14.9, 4.8), "r"))
    r.bed("", "bunk_a")

    r = R("d206")                                          # dark, shut, one bed that is used, five that have been stripped in a hurry
    r.top(0, "wardrobe_a", "bunk_d", 0.3, "wardrobe_d"), r.top(13.3, "bunk_a")
    r.side("r", ("bunkv_a", 4.7), ("bedv_c", 9.9)), r.put("partition_c", 4.4, 6.6), r.put("partition_c", 7.0, 6.6)
    r.put("bed_b", 5.6, 9.9), r.put("fever_basin", 7.9, 9.7), r.put("chair_fallen", 10.4, 7.2), r.put("lamp_desk_d", 1.2, 4.0), r.put("cloth_pile", 14.4, 9.9), r.put("bag_lost", 9.6, 3.4)
    r.put("drawers", 11.8, 9.95), r.flo("spill", 9.2, 9.0, "#4f6a78", 7), r.flo("footprints", 9.0, 8.8, 5, -8, 8, "#3f4650")
    PLACES["d206"].append(dict(act="fever", thing="", x=r.x + 5.6, y=r.y + 9.9, face="l", bed="bed_b", lift=12, was=""))

    r = R("d207", (8.0, 3.6, GOLD, 0.68))                  # dancers
    r.top(5.9, "speaker_small"), r.top(13.3, "bunk_f")
    r.hang(("mirror_wall", 2.0), ("mirror_wall", 6.0)), r.put("speaker_small", 0.6, 0.95)
    r.side("r", ("bunkv_c", 4.7)), r.side("l", ("bunkv_b", 9.3)), r.put("wardrobe_b", 14.6, 9.95)
    r.foot(2.2, "bed_c", 0.3, "drawers", 0.2, "costume_rack", 0.3, "bed_d")
    r.put("phone_tripod", 9.2, 5.6), r.put("skateboard", 13.4, 6.0), r.put("yoga_mat", 12.4, 3.6)
    r.flo("tape", 2.0, 1.6, 6 * 16, 5 * 16), r.flo("footprints", 3.0, 4.6, 11, 3, 8, "#7a5236")
    r.who(("dance", "speaker_small", (3.0, 3.0), "u"), ("dance", "speaker_small", (5.4, 3.0), "u"), ("dance", "speaker_small", (3.0, 5.0), "u"), ("dance", "speaker_small", (5.4, 5.0), "u"),
          ("film", "phone_tripod", ("phone_tripod", 0.9, 0.2), "l"), ("stretch", "", (12.4, 3.6), "l"))
    r.cast("dance_head", (4.2, 1.9), "d")

    r = R("d208", (5.6, 4.2, WARM, 0.62))                  # pompoms, and somebody is crying
    r.top(0, "bunk_e", "vanity", 0.2, "bunk_c", 0.3), r.top(13.6, "lamp_desk_c")
    r.side("r", ("bunkv_c", 4.7)), r.side("r", ("bedv_b", 8.6))
    r.rug(4.8, 4.8, 5.4, 3.4, "#c98a7e", "#fbe3b4"), r.put("sash_box", 4.7, 4.6), r.put("pompoms", 3.1, 6.4), r.put("pompoms", 6.5, 4.0), r.put("pompoms", 2.4, 3.6)
    r.put("cushion_a", 3.1, 4.8), r.put("cushion_c", 6.4, 5.2), r.put("cushion_b", 4.7, 5.8)
    r.foot(3.0, "bed_c", 0.4, "drawers", 0.2, "sofa", 0.4, "plant_pot")
    r.who(("sew", "pompoms", (3.1, 4.8), "r"), ("sew", "pompoms", (6.4, 5.2), "l"), ("sew", "pompoms", (4.7, 5.8), "u"), ("cry", "", (9.8, 8.6), "d"), ("comfort", "", (10.7, 8.6), "l"), ("phone", "", (13.6, 4.4), "u"))
    r.cast("cheer_head", (9.2, 5.2), "l")


# --------------------------------------------------------------------------
# Third floor
# --------------------------------------------------------------------------
def third() -> None:
    r = R("d301", (8.6, 4.4, VIOLET, 0.58, 118))           # four screens, one team
    r.top(0, "bunk_g", 0.2, "pc_game", "pc_game_b", "pc_game_c", "pc_game_d", 0.2, "bunk_g")
    r.side("l", ("bunkv_d", 4.7)), r.side("r", ("bunkv_a", 4.7))
    r.foot(7.4, "bed_b", 0.3, "noodle_shelf", 0.2, "fridge_small", 0.3, "crates"), r.put("beanbag", 3.0, 5.6), r.put("cup_noodle", 11.9, 5.3), r.put("cup_noodle", 6.0, 2.3), r.put("earplugs", 1.8, 1.8)
    r.flo("cable", 5.4, 1.6, ((1.4, 0.9), (3.2, 0.2), (3.0, -0.9))), r.flo("rug", 5.2, 1.2, 9 * 16, 34, "#2f2c48", "#6d78b0")
    for n in ("pc_game", "pc_game_b", "pc_game_c", "pc_game_d"):
        r.who(("game", "pc_desk", (n, -0.1, 0.5), "u")), PLACES["d301"][-1].update(thing=n)
    r.who(("eat", "cup_noodle", (11.6, 5.9), "u"))
    r.put("bed_d", 13.6, 7.4), r.bed("earplugs", "bed_d")

    r = R("d302", (8.8, 5.6, WARM, 0.62))                  # go on one side, xiangqi on the other, tape in between
    r.top(0, "bunk_b", "shelf_mix", 6.4, "shelf_mix", "bunk_d")
    r.hang(("poster_sea", 6.6), ("poster_race", 10.4)), r.wal("clock", 8.2)
    r.side("l", ("bunkv_c", 4.7)), r.side("r", ("bunkv_b", 4.7))
    r.flo("tape", 9.0, 1.2, 2, int(8.2 * 16), "#e0b23f")
    r.put("go_board", 5.4, 7.0), r.put("xiangqi_board", 12.6, 7.0)
    for n, x, y in (("cushion_b", 3.8, 6.8), ("cushion_b", 7.0, 6.8), ("cushion_a", 11.0, 6.8), ("cushion_a", 14.2, 6.8)):
        r.put(n, x, y)
    r.who(("chess", "go_board", (3.8, 6.8), "r"), ("chess", "go_board", (7.0, 6.8), "l"), ("chess", "xiangqi_board", (11.0, 6.8), "r"), ("chess", "xiangqi_board", (14.2, 6.8), "l"), ("listen", "", (5.4, 7.7), "u"), ("listen", "", (12.6, 7.7), "u"))
    r.foot(0.2, "drawers"), r.foot(7.0, "bookshelf", 1.0, "bed_a", 0.4, "bookshelf")
    r.cast("go_head", (7.9, 5.4), "l"), r.cast("chess_head", (10.1, 5.4), "r")

    r = R("d303", (8.6, 4.4, GOLD, 0.62))                  # brass, polished, silent
    r.top(0, "bunk_a", 0.2, "tuba", 0.2, "drum_case", 3.4, "wardrobe_b", "bunk_f")
    r.hang(("horn_wall", 9.2))
    r.side("l", ("bunkv_b", 4.7)), r.side("r", ("bedv_a", 5.0))
    r.rug(9.0, 5.2, 7.0, 3.6, "#5c2f33", "#d8ac52"), r.put("tuba", 7.4, 5.0), r.put("drum_case", 11.0, 5.2), r.put("music_stand", 4.2, 5.0), r.put("music_stand", 13.8, 4.4)
    r.foot(7.2, "road_case", 0.2, "drum_case", 0.3, "bed_a")
    r.who(("polish", "tuba", (6.2, 5.2), "r"), ("polish", "tuba", (8.6, 5.2), "l"), ("polish", "drum_case", (11.0, 5.95), "u"), ("read", "", (2.6, 6.4), "r"), ("read", "", (14.2, 6.2), "l"))

    r = R("d304", (8.8, 4.8, GREEN, 0.56))                 # a jungle and a cat that is not allowed
    r.top(0, "bunk_f", "plant_shelf", "plant_shelf", 0.2, "lamp_desk_c", 0.3, "wardrobe_c", "bunk_c")
    r.side("l", ("bedv_c", 4.7)), r.side("r", ("bunkv_c", 4.7))
    r.rug(9.4, 6.6, 5.0, 3.2, "#59764e", "#e0cf8a"), r.put("cat_bed", 9.4, 6.8), r.put("cat_bowl", 11.2, 7.6), r.put("beanbag", 3.0, 6.2)
    r.foot(7.0, "plant_pot", "plant_pot", 0.2, "bed_a", 0.2, "plant_tall", 0.1, "aquarium", 0.2, "plant_pot"), r.put("plant_pot", 0.6, 9.9), r.put("plant_tall", 0.7, 7.6), r.put("plant_pot", 15.0, 7.2)
    r.flo("leaves", 5, 1.2, 8 * 16, 5 * 16, 40)
    r.who(("water", "plant_shelf", ("plant_shelf", 0.4, 0.8), "u"), ("pet", "cat_bed", (8.1, 6.9), "r"), ("pet", "cat_bed", (9.4, 7.6), "u"), ("study", "lamp_desk", ("lamp_desk_c", 0, 0.45), "u"))
    PLACES["d304"][-1].update(thing="lamp_desk_c")

    r = R("d305", (6.8, 4.2, WARM, 0.62))                  # everybody is downstairs, the lamp is on, the game is paused
    r.top(0, "bunk_h", "game_tv", 0.3, "wardrobe_d"), r.top(13.3, "bunk_d")
    r.side("l", ("bunkv_d", 5.0)), r.put("bed_b", 4.4, 9.95), r.put("lamp_desk_b", 7.6, 9.9), r.put("laundry_basket", 9.6, 9.9), r.put("drawers", 11.6, 9.95), r.put("suitcase_up", 13.2, 9.9)
    r.rug(5.0, 4.4, 5.0, 3.0, "#6a5048", "#c9a878")
    for n, x, y in (("cushion_a", 3.6, 4.2), ("cushion_c", 5.0, 3.9), ("cushion_b", 6.4, 4.3)):
        r.put(n, x, y)
    r.put("cup_noodle", 5.2, 5.4), r.put("cup_noodle", 7.2, 5.6), r.put("chair_fallen", 9.0, 7.0), r.put("basketball", 14.0, 6.6), r.put("chair_u", 12.4, 7.2), r.flo("papers", 8, 6.6, 5, 26, "gone")
    r.bed("", "bunk_d")

    r = R("d306", (6.2, 4.0, GOLD, 0.64))                  # yours: two bunks for the four of them (Eve.BUNKS) and your bed, the open bag, the map of the campus
    r.top(0, "bunk_a", 1.7, "shelf_mix", "wardrobe_a"), r.top(13.3, "bunk_f")
    r.wal("map_plate", 3.25)
    r.side("r", ("bunkv_a", 4.7)), r.side("r", ("shoe_rack", 6.6)), r.put("telescope", 3.4, 9.6), r.put("bed_a", 6.6, 9.95), r.put("lamp_desk", 10.0, 9.9), r.put("drawers", 14.4, 9.95)
    r.rug(6.2, 4.8, 5.4, 3.2, "#4f7f8c", "#ecd9a0"), r.put("backpack_open", 5.6, 4.9), r.put("skateboard", 2.8, 6.2), r.put("book_pile", 7.4, 4.4), r.put("guitar_stand", 12.4, 9.8), r.put("basketball", 13.8, 6.8)
    r.who(("pack", "backpack_open", (5.6, 5.6), "u"), ("phone", "", (13.4, 4.4), "l"))
    r.cast("you", (8.8, 5.4), "l")

    r = R("d307", (8.8, 4.2, COOL, 0.56))                  # two shout, three have been on the same page for ten minutes
    r.top(0, "lamp_desk", 0.05, "lamp_desk_b", 0.05, "lamp_desk_d"), r.top(13.3, "bunk_f")
    r.side("l", ("bunkv_c", 6.2)), r.put("bunk_e", 1.6, 9.95), r.put("bed_c", 4.8, 9.95), r.put("wardrobe_b", 7.3, 9.95), r.put("vanity", 9.8, 9.95), r.put("plant_pot", 11.9, 9.9)
    r.rug(11.6, 5.4, 4.6, 3.0, "#8a5a62", "#e6c79a"), r.put("bag_lost", 9.6, 6.4), r.put("papers_a", 13.0, 6.6), r.put("suitcase_up", 14.6, 4.6)
    for n, x in (("lamp_desk", 0), ("lamp_desk_b", 0), ("lamp_desk_d", 0)):
        r.who(("study", "lamp_desk", (n, x, 0.45), "u")), PLACES["d307"][-1].update(thing=n)
    r.who(("argue", "", (10.8, 5.2), "r"), ("argue", "", (12.5, 5.2), "l"))

    r = R("d308", (6.4, 4.4, GOLD, 0.6))                   # everybody rings home at this hour
    r.top(0, "bunk_e", 3.4, "wardrobe_c"), r.top(13.3, "bunk_c")
    r.hang(("photo_wall", 4.6), ("string_lights", 4.8))
    r.side("r", ("bedv_b", 5.0)), r.side("l", ("bunkv_c", 4.7)), r.put("sofa", 4.6, 4.4), r.put("coffee_table", 5.0, 6.0), r.put("lamp_desk_d", 8.6, 9.9), r.put("bed_c", 5.4, 9.95), r.put("bed_d", 12.0, 9.95), r.put("drawers", 14.4, 9.95)
    r.put("sew_table", 12.6, 3.6), r.rug(4.9, 5.6, 5.0, 3.0, "#a8685c", "#f0d8a4"), r.put("plant_tall", 6.8, 4.2)
    r.who(("phone", "photo_wall", (4.6, 1.5), "u"), ("sew", "", ("sew_table", 0, 0.45), "u"), ("study", "lamp_desk", ("lamp_desk_d", 0, -1.3), "d"))
    PLACES["d308"][-1].update(thing="lamp_desk_d")
    r.bed("", "bed_c"), r.bed("", "bed_d")


# --------------------------------------------------------------------------
# Wash rooms, balconies, kitchens of the storeys, fire stairs
# --------------------------------------------------------------------------
def wet_rooms() -> None:
    r = R("d1wc", (5.0, 4.4, WHITE, 0.56, 104))
    for i in range(4):
        r.put("toilet_stall", 0.75 + i * 1.45, 1.0)
    r.put("wash_counter", 7.9, 0.95), r.put("mop_bucket", 0.7, 9.8), r.put("wet_sign", 3.2, 5.6), r.put("bins", 8.8, 9.9), r.put("basin_row", 8.5, 6.4), r.flo("grating", 4.4, 6.4, 20), r.flo("spill", 3.8, 5.8, "#7fa6ac", 9)

    r = R("d2bath_m", (4.6, 4.2, WHITE, 0.58, 108))
    r.line(0.95, 0, "shower_busy", "shower_busy_b", "shower_busy"), r.put("wash_counter", 8.0, 0.95)
    r.side("l", ("shower_bench", 4.6)), r.side("r", ("basin_row", 5.6)), r.put("wash_basin", 6.0, 4.6), r.put("laundry_basket", 0.8, 6.6), r.put("shower_cub_c", 1.05, 9.9), r.put("mop_bucket", 9.3, 9.8)
    r.flo("spill", 2.6, 2.6, "#7fa6ac", 11), r.flo("grating", 1.8, 2.0, 24), r.flo("footprints", 4.0, 3.0, 5, 11, 9, "#6d9aa0")
    r.wash("shower_busy"), r.wash("shower_busy_b"), r.wash("shower_busy#2")
    r.who(("brush", "", (6.6, 1.65), "u"), ("brush", "", (8.0, 1.65), "u"), ("towel", "wash_basin", (5.9, 5.3), "u"))
    r.cast("washer", (9.3, 1.65), "u")

    r = R("d2bath_f", (5.4, 4.2, WARM, 0.58, 108))
    r.put("wash_counter", 2.0, 0.95), r.top(4, "shower_busy_b", "shower_busy", "shower_cub_c")
    r.side("r", ("shower_busy_b", 5.0)), r.side("l", ("shower_bench", 5.2)), r.put("wash_basin", 4.6, 5.4), r.put("laundry_basket", 8.9, 9.8), r.put("plant_pot", 0.6, 9.8), r.put("basin_row", 1.5, 8.0)
    r.flo("spill", 6.0, 2.8, "#7fa6ac", 11), r.flo("grating", 5.0, 2.0, 24)
    r.wash("shower_busy_b"), r.wash("shower_busy"), r.wash("shower_busy_b#2")
    r.who(("dry_hair", "", (1.3, 1.65), "u"), ("dry_hair", "", (2.8, 1.65), "u"), ("towel", "wash_basin", (4.6, 6.1), "u"))

    r = R("d3bath_m", (5.4, 4.4, COOL, 0.52, 104))
    r.put("wash_counter", 2.0, 0.95), r.top(4, "shower_cub", "shower_busy", "shower_busy_b")
    r.side("l", ("basin_row", 4.8)), r.side("r", ("shower_cub_b", 5.0)), r.put("shower_bench", 7.8, 8.4), r.put("mop_bucket", 0.7, 9.8), r.put("wet_sign", 4.6, 4.0), r.flo("spill", 5.0, 4.4, "#7fa6ac", 12), r.flo("grating", 6.0, 2.0, 24)
    r.wash("shower_busy"), r.wash("shower_busy_b"), r.who(("brush", "", (0.9, 1.65), "u")), r.cast("jiahao", (2.7, 1.65), "u")

    r = R("d3bath_f", (4.8, 4.4, WARM, 0.54, 104))
    r.top(0, "shower_busy", "shower_cub_b", "shower_busy_b"), r.put("wash_counter", 8.0, 0.95)
    r.side("l", ("shower_cub", 5.0)), r.side("r", ("shower_bench", 5.0)), r.put("laundry_basket", 9.2, 6.6), r.put("wash_basin", 0.9, 6.6), r.put("plant_tall", 9.3, 9.8), r.put("wash_basin", 7.2, 6.4), r.flo("spill", 3.0, 3.0, "#7fa6ac", 9)
    r.wash("shower_busy"), r.wash("shower_busy_b"), r.who(("brush", "", (7.2, 1.65), "u"), ("brush", "", (8.7, 1.65), "u"))

    r = R("d2dry", (5.0, 5.0, COOL, 0.38, 96))             # washing on the balcony
    r.put("drying_rack", 1.5, 3.0), r.put("sheets_line", 7.6, 4.0), r.put("drying_rack_b", 1.6, 5.4), r.put("sheets_line", 2.2, 8.0), r.put("laundry_basket", 3.9, 9.8), r.put("ac_unit", 8.9, 9.9), r.put("plant_pot", 0.6, 9.9), r.put("mop_bucket", 9.3, 1.4)
    r.who(("hang_clothes", "drying_rack", ("drying_rack", 0.6, 0.75), "u"), ("couple", "", (6.8, 7.4), "r"), ("couple", "", (7.7, 7.4), "l"))

    r = R("d3dry", (5.0, 5.0, COOL, 0.38, 96))
    r.put("sheets_line", 2.3, 3.6), r.put("drying_rack_b", 8.3, 3.2), r.put("drying_rack", 8.3, 5.8), r.put("bench", 2.0, 6.6), r.put("washer", 0.9, 9.9), r.put("laundry_basket", 2.4, 9.8), r.put("telescope", 5.4, 9.4), r.put("plant_pot", 9.4, 9.9), r.put("bins", 8.0, 9.9)
    r.who(("look", "drying_rack", (6.8, 8.6), "d"), ("look", "drying_rack", (3.9, 8.4), "d"))

    for n, k in (("d2tea", 2), ("d3tea", 3)):
        r = R(n, (6.0, 4.4, WARM, 0.56, 112))
        s = 1 if k == 2 else -1
        X = (lambda x: x) if k == 2 else (lambda x: 12 - x)
        r.put("tea_counter", X(2.1), 1.6), r.put("fridge_small", X(4.9), 1.5), r.put("canteen_table", X(2.2), 6.0), r.put("vending", X(11.1), 1.7), r.put("water_cooler", X(9.4), 1.7)
        r.put("bins", X(1.0), 9.9), r.put("plant_tall", X(11.2), 9.8)
        if k == 2:
            r.put("fruit_bowl", 4.4, 6.3), r.put("sofa", 9.8, 6.2), r.put("coffee_table", 9.8, 7.8), r.put("bench", 5.4, 9.9)
            r.who(("cook", "kettle", (1.4, 2.35), "u"), ("cook", "kettle", (3.0, 2.35), "u"))
        else:
            r.put("beanbag", 1.4, 6.4), r.put("magazine_rack", 2.9, 9.9), r.put("shelf_low", 1.6, 4.4), r.put("bench", 6.0, 9.9)
            r.who(("cook", "kettle", (9.4, 2.35), "u"), ("walk", "", (5.6, 5.6), "d"))
            r.cast("yandere", (7.2, 3.2), "r")

    for n in ("d2esc", "d3esc", "db_esc"):                  # fire stairs: nobody tidies here
        r = R(n, (5.0, 5.0, GREEN, 0.34, 92))
        r.put("bins", 1.2, 9.9), r.put("boxes_corr", 8.9, 9.9)
        if n == "d2esc":
            r.put("bikes", 1.7, 5.2), r.put("chair_fallen", 8.4, 6.6), r.put("papers_b", 5.0, 8.0)
        elif n == "d3esc":
            r.put("chairs_stack", 1.0, 5.4), r.put("shelf_metal", 8.8, 5.4), r.put("plant_pot", 4.8, 9.8), r.put("skateboard", 3.4, 7.8)
        else:
            r.put("cardboard", 1.4, 6.0), r.put("bins_big", 8.6, 6.6)


# --------------------------------------------------------------------------
# Cellar
# --------------------------------------------------------------------------
def cellar() -> None:
    r = R("db_plant", (5.0, 4.6, GOLD, 0.40, 92))
    r.top(0, "boiler", "boiler", 0.1), r.put("transformer", 8.9, 1.0), r.hang(("switch_panel", 6.5)), r.wal("pipes", 0, 160)
    r.put("shelf_tools", 1.2, 9.9), r.put("cable_reel", 8.8, 6.4), r.put("mop_bucket", 9.2, 9.8), r.put("workbench", 2.0, 6.0), r.flo("tape", 6.8, 1.4, 48, 30, "#e0b23f"), r.flo("spill", 3.0, 2.6, "#4a3a34", 8), r.put("cone", 6.6, 3.6)

    r = R("db_laundry", (8.0, 4.0, WHITE, 0.64, 130))
    r.top(0, "washer", "washer_ajar", "washer", "washer", "washer_ajar", "washer", 0.3, "dryer", "dryer", 0.2, "kitchen_sink")
    r.put("gym_bench", 7.0, 5.0), r.put("laundry_basket", 4.4, 3.4), r.put("laundry_basket", 9.2, 5.0), r.put("laundry_basket", 12.0, 3.0), r.put("cloth_pile", 9.8, 2.2)
    r.side("l", ("drying_rack", 4.6)), r.put("drying_rack_b", 1.5, 7.2), r.put("sheets_line", 14.6, 6.0), r.put("crates", 1.2, 9.95)
    r.foot(10.1, "shelf_low", 0.1, "magazine_rack", 0.1, "bins")
    r.flo("spill", 4.4, 2.2, "#7fa6ac", 9), r.flo("grating", 6.6, 2.4, 40), r.wal("pipes", 0.4, 256)
    r.who(("wash_clothes", "laundry_basket", (3.3, 2.6), "u"), ("wash_clothes", "laundry_basket", (6.4, 1.8), "u"), ("wash_clothes", "laundry_basket", (12.0, 1.8), "u"), ("read", "", (7.0, 5.6), "d"))

    r = R("db_games", (8.6, 4.4, GOLD, 0.66, 130))
    r.top(0.2, "vending", 0.4, "sofa", 3.6, "bookshelf", 0.4, "sofa", 0.4, "plant_tall")
    r.hang(("cue_rack", 6.2)), r.put("poster_race", 7.75, 0.0)
    r.put("pingpong", 4.2, 5.2), r.put("billiard_table", 12.6, 5.6), r.put("bins", 1.2, 9.9), r.put("bench", 14.6, 9.9), r.put("bench", 11.6, 9.9)
    r.who(("pingpong", "pingpong_table", (1.9, 5.0), "r"), ("pingpong", "pingpong_table", (6.5, 5.0), "l"), ("billiards", "billiard_table", (9.9, 5.2), "r"), ("billiards", "billiard_table", (13.4, 6.2), "u"), ("listen", "", (11.6, 7.2), "u"), ("listen", "", (14.4, 7.4), "u"))

    r = R("db_gym", (8.2, 4.4, WHITE, 0.58))
    r.hang(("mirror_wall", 6.0), ("mirror_wall", 10.0)), r.top(0, "weight_rack", 9.6, "ball_rack")
    r.put("treadmill", 13.0, 3.4), r.put("treadmill", 15.0, 3.4), r.put("exercise_bike", 15.6, 6.0), r.put("bench_press", 5.0, 4.4), r.put("bench_press", 9.0, 4.4), r.put("punch_bag", 1.4, 5.0), r.put("yoga_mats", 1.2, 9.9)
    for x, y in ((6.9, 1.0), (3.0, 6.2), (7.2, 6.4), (11.0, 6.2)):
        r.put("dumbbells", x, y)
    r.put("water_cooler", 16.2, 9.9), r.put("gym_bench", 12.4, 9.8)
    r.who(("lift", "dumbbells", (5.0, 5.1), "u"), ("lift", "dumbbells", (7.2, 3.0), "u"), ("lift", "dumbbells", (9.0, 5.1), "u"), ("run_belt", "treadmill", ("treadmill", 0, 0.45), "u"))

    r = R("db_copy", (8.0, 4.0, WHITE, 0.54, 112))         # the roll-call book is still on the copier
    r.top(0.2, "shelf_metal", "shelf_metal", 0.4, "photocopier", 0.5, "office_desk", 0.6, "photocopier", 0.4, "cabinet", 0.1, "cabinet")
    r.wal("clock", 6.7)
    r.side("l", ("boxes_corr", 4.0), ("crates", 6.4)), r.put("meeting_table", 12.0, 6.0), r.put("office_chair", 9.2, 5.8), r.put("crate_stack", 15.4, 9.9), r.put("bins", 11.8, 9.9)
    r.flo("papers", 6.4, 2.6, 9, 26, "copies"), r.flo("papers", 12, 7.6, 4, 24, "c2")
    r.who(("copy", "copier", ("photocopier", 0, 0.6), "u"))

    r = R("db_store", (5.0, 5.0, GOLD, 0.30, 84))
    r.top(0, "shelf_metal", "shelf_metal", 0.2, "stack_end", 0.1, "wardrobe_a")
    r.put("chairs_stack", 0.95, 4.6), r.put("chairs_stack", 0.95, 6.6), r.put("tent_folded", 8.4, 4.4), r.put("mattress_c", 8.6, 6.6), r.put("crates", 1.1, 9.9), r.put("boxes_corr", 8.9, 9.9)

    r = R("db_bikes", (10.0, 4.6, WARM, 0.50, 126))        # three bays wide
    r.lamp(26.0, 4.6, COOL, 0.46, 126), r.lamp(39.5, 4.6, WARM, 0.46, 118)
    for y in (4.4, 7.4):
        for x in (3.0, 7.0, 22.8, 26.8, 34.6, 38.6):
            r.put("bike_row", x, y)
    for x in (2.0, 5.0, 24.0, 27.0, 33.0, 36.0):
        r.put("bikes", x, 9.95)
    r.put("bike_stand", 11.8, 4.6), r.put("workbench", 11.8, 1.1), r.put("shelf_tools", 8.2, 1.0), r.put("bike_fallen", 14.6, 6.4), r.put("crates", 44.6, 1.2), r.put("scooter", 42.2, 9.6, v=1), r.put("scooter", 44.0, 9.6, v=3), r.put("bins_big", 1.2, 1.1)
    r.wal("pipes", 1, 200), r.wal("pipes", 24, 300), r.flo("spill", 12.8, 5.0, "#3f3634", 8), r.flo("cable", 11.8, 1.4, ((0.6, 1.4), (-0.4, 1.4)))
    for x in (1, 5, 21, 25, 33, 37):
        r.flo("tape", x, 3.4, 60, 66, "#c9a24a")
    r.who(("repair", "bike_stand", ("bike_stand", 0, 0.65), "u"))

    r = R("db_net", (8.4, 4.4, COOL, 0.58))                # six people, eight machines, one heap of cables
    r.top(0, "server_rack", "server_rack", "server_rack"), r.top(10.3, "pc_desk", 0.1, "cabinet", 0.1, "server_rack")
    r.put("pc_game", 3.4, 5.4), r.put("pc_desk", 6.4, 5.4), r.put("pc_game_d", 9.4, 5.4), r.put("osc_cart", 15.8, 4.6), r.put("cup_noodle", 11.6, 6.6), r.put("beanbag", 13.4, 6.2), r.put("cable_reel", 15.6, 7.4)
    r.put("sofa", 2.0, 9.95), r.foot(4.2, "crates", 0.2, "whiteboard", 0.3, "noodle_shelf", 0.4, "boxes_corr", 0.4, "road_case")
    for pts in (((0.5, 0.9), (5.0, 0.6), (4.0, -0.2)), ((1.4, 1.6), (4.0, 1.4), (2.0, 0.2)), ((3.4, 0.6), (2.0, 1.4))):
        r.flo("cable", 1.4, 1.4, pts, "#345783" if len(pts) == 2 else "#372f40")
    r.who(("game", "pc_desk", ("pc_game", -0.1, 0.5), "u"), ("game", "pc_desk", ("pc_game_d", -0.1, 0.5), "u"), ("type", "server_rack", ("server_rack", 0, 0.8), "u"), ("type", "server_rack", ("server_rack#3", 0, 0.8), "u"),
          ("type", "server_rack", (11.4, 1.6), "u"), ("sleep_desk", "", ("pc_desk#2", 0, 0.5), "u"))
    PLACES["db_net"][0].update(thing="pc_game"), PLACES["db_net"][1].update(thing="pc_game_d")
    r.cast("net_head", (12.6, 3.6), "l")

    r = R("db_clubs", (8.4, 5.0, WARM, 0.50))
    r.top(0, "costume_rack", 0.1, "shelf_metal"), r.top(10.2, "canvas_stack", 0.1, "shelf_metal", "chairs_stack")
    r.side("l", ("crate_stack", 4.2), ("stage_drum", 6.0)), r.side("r", ("ball_cage", 4.4), ("tent_folded", 6.4)), r.put("easel", 4.6, 9.8), r.put("crates", 6.0, 4.8), r.put("banner_a", 1.6, 9.9), r.put("cheer_board", 13.6, 9.95), r.put("flag_stand", 10.8, 9.8), r.put("gas_bottle", 8.6, 9.8)
    r.flo("confetti", 5, 4, 7 * 16, 4 * 16, 60)
    r.who(("carry", "crates", (6.0, 5.6), "u"), ("carry", "crates", (8.4, 4.0), "u"), ("carry", "crates", (9.0, 6.6), "l"))

    r = R("db_tables", (6.0, 4.6, COOL, 0.54, 112))
    r.put("vending", 1.0, 1.7), r.put("vending", 2.6, 1.7), r.put("water_cooler", 11.2, 1.7), r.put("canteen_table", 2.4, 6.2), r.put("canteen_table", 9.8, 6.2), r.put("bins", 1.1, 9.9), r.put("plant_tall", 11.2, 9.8), r.put("bench", 6.2, 9.9)
    r.who(("talk", "", (1.2, 2.7), "r"), ("talk", "", (2.6, 2.5), "l"), ("talk", "", (3.6, 3.2), "l"))


# --------------------------------------------------------------------------
# Corridors and stairs
# --------------------------------------------------------------------------
UPDOOR = {0: 5, 1: 16, 2: 34, 4: 65, 5: 83, 6: 101}
LOWDOOR = {0: 5, 1: 22, 2: 40, 4: 71, 5: 89, 6: 101}


def halls() -> None:
    D, C = R.D, R.C
    plates = {"dorm1": ("洗手間", "101", "102", "103", "104", "訪客"), "dorm2": ("男浴室", "201", "202", "203", "204", "女浴室"), "dorm3": ("男浴室", "301", "302", "303", "304", "女浴室"),
              "dorm_b": ("機房", "洗衣間", "桌球間", "健身", "影印室", "儲藏室")}
    for rid, names in plates.items():
        x0, y0 = (dormdef.X, dormdef.Y) if rid == "dorm1" else dormdef.UNDER[rid]
        r = R(rid + "_cor")
        ox = r.x - x0                                      # doors are counted from the wall of the house
        lv = {"dorm1": 1, "dorm2": 2, "dorm3": 3, "dorm_b": 0}[rid]
        for i, b in enumerate((0, 1, 2, 4, 5, 6)):
            wide = 3 if lv == 0 and b in (1, 2, 4) else 2
            dx = {(0, 1): 19, (0, 2): 37, (0, 4): 68}.get((lv, b), int(dormdef.BAYS[b][0] + (dormdef.BAYS[b][1] - wide) * 0.5) if lv == 0 else UPDOOR[b])
            off = 0.95 + 0.4 * (len(names[i]) - 2)
            D.words(names[i], x0 + dx + wide + off + 0.4, y0 + 14)
        for i in range(12):                                # weak lamps, every third one is out
            if (i + lv) % 3 != 2:
                r.lamp(4.4 + i * 8.9, 1.2, WARM if lv in (1, 2) else COOL, 0.34, 92, 40)
        # what stands along the upper wall (y 0.9) and what hangs over it, never the same twice
        rows = {
            1: [("shoe_rack", 11.4), ("umbrellas", 13.2), ("bench", 27), ("water_cooler", 30.6), ("shoe_rack", 42.6), ("info_board", 62), ("umbrellas", 73.4), ("shoe_rack", 75.4), ("shoe_rack", 93.0), ("bench", 96)],
            2: [("shoe_rack", 11.6), ("boxes_corr", 22.6), ("shoe_rack", 30.4), ("umbrellas", 44), ("shoe_rack", 61.8), ("suitcase_up", 59.6), ("laundry_basket", 78), ("shoe_rack", 80.4), ("bench", 91.4), ("umbrellas", 95.0)],
            3: [("umbrellas", 11.4), ("shoe_rack", 23.0), ("guitar_stand", 25), ("shoe_rack", 41.6), ("boxes_corr", 45), ("shoe_rack", 60.6), ("bikes", 74.4), ("plant_tall", 78.6), ("shoe_rack", 92.0), ("plant_pot", 94.2)],
            0: [("crate_stack", 10.6), ("bins", 27.4), ("laundry_basket", 25.2), ("bench", 44.0), ("shelf_metal", 62.6), ("washer_left", 74.6), ("mop_bucket", 76.4), ("boxes_corr", 78.4), ("boxes_corr", 94.0)],
        }[lv]
        for n, x in rows:
            r.put(n, x - ox, 0.95)
        low = {
            1: [("shoe_rack", 9.0), ("boxes_corr", 14.0), ("plant_pot", 46.0), ("umbrellas", 67.6), ("bench", 80.0), ("plant_tall", 95.4)],
            2: [("bikes", 11.6), ("shoe_rack", 19.4), ("umbrellas", 26.0), ("shoe_rack", 43.8), ("cardboard", 64.0), ("shoe_rack", 74.9), ("shoe_rack", 86.0), ("speaker_small", 94)],
            3: [("shoe_rack", 18.6), ("skateboard", 27.4), ("suitcase_up", 37.0), ("shoe_rack", 44.0), ("umbrellas", 68.4), ("shoe_rack", 75.0), ("laundry_basket", 86.2), ("shoe_rack", 93.2)],
            0: [("bikes", 9.4), ("tent_folded", 14.6), ("bikes", 36.0), ("chairs_stack", 45.0), ("crates", 65.0), ("cable_reel", 77.4), ("cone", 97.0)],
        }[lv]
        for n, x in low:
            r.put(n, x - ox, 3.97)
        for x, n in {1: ((23.5, "notice_board"), (40.6, "poster_sea"), (71.6, "sign_fair"), (90.0, "poster_race")), 2: ((26.4, "poster_band"), (42.0, "notice_board"), (71.4, "sign_lights"), (90.0, "photo_wall")),
                     3: ((21.8, "sign_lights"), (43.6, "poster_stars"), (71.6, "sign_noblow"), (75.4, "notice_board"), (89.6, "sign_fair")), 0: ((31.0, "notice_board"), (92.2, "poster_body"))}[lv]:
            r.put(n, x - ox, 0.0)
        for x in ((8.6, 29.4, 46, 76, 97.6) if lv else ()):
            r.wal("inner_window", x - 1.2 - ox, 36)
        if lv == 0:
            r.wal("pipes", 25 - ox, 18 * 16), r.wal("pipes", 85 - ox, 12 * 16)
        r.wal("exit_plate", 98.4 - ox, "r")
        r.flo("papers", (18, 50, 66, 30)[lv], 2.4, 4, 40, "cor" + rid)
        h = R(rid + "_hall", (6.0, 5.4, WARM if lv else COOL, 0.52, 110))
        h.put("plant_tall", 0.7, 5.4), h.put("bench", 1.3, 7.4 if lv != 2 else 8.4), h.put("bins", 10.8, 9.9)
        if lv == 1:
            h.put("sofa", 10.4, 6.4), h.put("coffee_table", 10.4, 8.0)
        elif lv == 2:
            h.put("canvas_stack", 11.0, 6.0), h.put("vending", 11.1, 8.4)
        elif lv == 3:
            h.put("bookshelf", 10.9, 6.2), h.put("armchair", 11.1, 8.2)
        else:
            h.put("locker", 10.4, 6.6), h.put("stage_drum", 11.0, 8.4)
            h.put("cat_bowl", 3.8, 9.1), h.put("cat_bowl", 5.0, 9.7), h.put("cardboard", 2.0, 9.9)          # the food has not been touched


# --------------------------------------------------------------------------
# Out of doors: court, forecourt, garden, the lane behind the house, a hedge where the map ends
# --------------------------------------------------------------------------
def outside(D) -> None:
    C, put, flo = D.C, D.put, D.flo
    D.words("洛克齋", 261.0, 94, True, 24)

    def lantern(x, y):
        if put("street_lamp", x, y, True):
            C.lamp("street", x, y - 3.4, 2, 1, 112, 34, (1.0, 0.86, 0.60), 0.62)
    r = R("dorm_court")                                    # tiles from (212, 100)
    X, Y = 214, 102
    flo("ball_court", X + 1, Y + 1, 28 * 16, 15 * 16)
    put("hoop_l", X + 1.0, Y + 9.0), put("hoop_r", X + 29.0, Y + 9.0)
    put("floodlight", 213.0, 101.4), put("floodlight", 245.0, 101.4)
    C.lamp("street", 222, 109, 50, 20, 190, 80, (0.92, 0.98, 1.0), 0.60), C.lamp("street", 236, 109, 50, 20, 190, 80, (0.92, 0.98, 1.0), 0.52)
    for x in (218.0, 224.0, 230.0, 236.0):
        put("bench", x, 101.6)
    put("ball_rack", 241.4, 101.6), put("bins", 212.9, 119.8), put("bag_lost", 225.8, 101.8), put("basketball", 220.6, 112.4), put("water_cooler", 243.6, 120.2, True)
    r.who(("shoot", "basketball", (7.4, 11.0), "l"), ("shoot", "basketball", (9.2, 9.0), "l"), ("shoot", "basketball", (8.8, 13.6), "l"), ("shoot", "basketball", (5.4, 9.2), "r"), ("shoot", "basketball", (5.6, 13.0), "r"), ("shoot", "basketball", (11.4, 11.4), "l"),
          ("listen", "", (12.2, 2.4), "d"), ("listen", "", (6.4, 2.5), "d"), ("listen", "", (13.6, 2.4), "d"))
    r.cast("runner_head", (15.6, 6.4), "l")
    R("dorm_yard").cast("believer", (284.5 - 205, 103.4 - 94), "d")
    # forecourt
    for x in (247.0, 251.2, 255.4):
        put("bike_row", x, 98.0, True)
    for x in (274.0, 278.2, 282.4, 306.0):
        put("bike_row", x, 97.6, True)
    for x in (215, 226, 240, 258.6, 272, 291, 303, 316):
        lantern(x, 100.9)
    put("info_board", 257.6, 101.6), put("bins", 271.6, 98.2), put("bench", 260.0, 97.2), put("scooter", 287.0, 98.4, v=0), put("scooter", 288.6, 98.4, v=2), put("scooter", 290.2, 98.4, v=4)
    for x in (222.0, 233.0, 296.0, 311.0):
        put("flower_bed", x, 97.0, True)
    # avenue to the south road
    for i, y in enumerate((104.0, 109.4, 114.8, 119.8)):
        put("camphor", 259.4, y, True), put("camphor", 272.6, y, True)
        if i in (1, 2):
            put("bench", 256.6, y, True), put("bench", 275.6, y - 1.6, True)
    lantern(261.2, 112.0), lantern(270.8, 112.0), lantern(261.2, 121.4), lantern(270.8, 121.4)
    put("stone_sign", 255.0, 105.0), D.words("洛克齋", 255.0, 103.75, painted=False)
    # garden in the east
    for x, y in ((279.0, 105.0), (285.0, 111.0), (293.0, 106.0), (300.0, 113.4), (307.0, 107.4), (314.0, 112.0), (281.0, 119.0), (296.0, 120.0), (310.0, 119.4), (319.0, 104.6), (318.6, 118.6), (248.0, 105.0), (252.4, 112.6), (247.4, 118.6)):
        put("camphor" if (int(x) + int(y)) % 3 else "pine", x, y, True)
    for x, y in ((289.0, 114.6), (303.6, 118.4), (312.4, 104.0), (249.6, 109.0)):
        put("picnic_table", x, y, True)
    put("clothes_line", 299.0, 104.4, True), put("clothes_line", 303.0, 104.4, True), put("bike_fallen", 290.6, 119.6), put("bench", 284.5, 102.8, True)
    for x, y in ((282, 104, ), (298, 108), (312, 114), (246, 111)):
        flo("flowers", x, y, 70, 34, int(x) % 3)
    flo("leaves", 245, 101, 78 * 16, 20 * 16, 300), flo("leaves", 206, 101, 7 * 16, 20 * 16, 40)
    flo("slab_path", 276, 107, [(i * 1.5, (i * 7 % 5) * 0.12) for i in range(14)])
    D.TRODDEN += [([(244, 106), (250, 107.4), (262, 105)], 7), ([(270, 101), (280, 107), (292, 112), (306, 111), (318, 108)], 7)]
    # lane behind the house: what the kitchen and the cleaners put there
    for x, n in ((214, "bins_big"), (217.4, "bins_big"), (222, "gas_tanks"), (228, "ac_unit"), (231, "ac_unit"), (240, "crates"), (246, "bikes"), (252, "bins"), (268, "ac_unit"), (271, "ac_unit"), (279, "bikes"), (286, "chairs_stack"), (294, "bins_big"), (302, "ac_unit"), (311, "crate_stack")):
        put(n, x, 59.4, True)
    for x in (219, 236, 258, 276, 298, 316):
        lantern(x, 57.0)
    for x, n in ((218, "car_a"), (227, "car_b"), (250, "car_a"), (281, "car_b"), (290, "car_a")):
        put(n, x, 55.9, True)
    for x in (226.0, 293.0):
        put(("car_a", "car_b")[x > 260], x, 123.3, True)
    # west path
    for y in (66.0, 84.0):
        lantern(209.6, y), put("camphor", 210.9, y + 8, True)
    put("bench", 210.8, 79.4, True), put("bikes", 210.6, 71.0, True)
    # the hedge along the edge, and where the roads are shut
    y = 60.9
    while y < 122:
        put("hedge_block", 324.0, y, True)
        y += 1.0
    for y in range(51, 57):
        put("bollard", 324.4, y - 0.1, True)
    for y in range(123, 127):
        put("bollard", 324.4, y - 0.1, True)
    for x, y in ((322.4, 70.0), (321.4, 79.6), (321.8, 100.4)):
        put("pine", x, y, True)
    put("bench", 321.6, 74.6, True), put("bins", 321.4, 92.4, True)
