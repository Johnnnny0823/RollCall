"""Furniture, trees, vehicles and traces of the big campus, packed into game/assets/art/place.png.

  python tools/art/place.py                 build place.png and place.json
  python tools/art/place.py check           build twice, compare, test every record against the table below
  python tools/art/place.py review DIR      contact sheets per group and the mock rooms

With RC_OUT=folder everything goes there instead of game/ (fair_out.py).

A record is [x, y, w, h, pivot_x, pivot_y]. The pivot is the first row below the foot, in the middle of the object.
Things that lie flat (FLAT) have it in their middle row, things on a wall (WALL) on the floor line under them.
"""
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fair_out  # noqa: E402,F401  before anything that asks px.py where to write
import place_kit as K  # noqa: E402
from px import Img, write_json  # noqa: E402

# name -> size asked for in CONTRACT 7.6
TABLE: dict[str, dict[str, tuple[int, int]]] = {
    "lockers": {"locker": (48, 44), "locker_open": (48, 44), "stash_box": (30, 20), "stash_box_open": (30, 20), "shelf_metal": (36, 44),
                "server_rack": (22, 46), "server_rack_on": (22, 46)},
    "teaching": {"school_desk": (20, 22), "school_desk_fallen": (20, 22), "teacher_desk": (40, 26), "pc_desk": (44, 34), "lecture_row": (64, 24),
                 "podium": (24, 30), "easel": (20, 32), "bust": (16, 26), "piano": (54, 44), "music_stand": (12, 26)},
    "offices": {"office_desk": (40, 32), "sofa": (44, 24), "armchair": (24, 24), "coffee_table": (30, 16), "plant_pot": (16, 26), "plant_tall": (20, 40),
                "reception": (64, 30), "photocopier": (26, 34), "trophy_case": (40, 42)},
    "canteen": {"canteen_table": (54, 30), "canteen_table_fallen": (54, 30), "canteen_counter": (64, 32), "stove": (40, 36), "kitchen_sink": (36, 34),
                "tray_rack": (26, 38)},
    "library": {"stack": (64, 46), "stack_end": (32, 46), "stack_fallen": (64, 34), "study_table": (56, 30), "book_cart": (24, 28), "card_gate": (30, 22)},
    "labs": {"lab_bench": (60, 34), "solder_bench": (48, 34), "cable_reel": (22, 20), "transformer": (34, 40), "osc_cart": (24, 34), "osc_cart_on": (24, 34)},
    "sports": {"treadmill": (24, 36), "exercise_bike": (22, 30), "bench_press": (36, 26), "weight_rack": (44, 34), "ball_rack": (40, 30), "punch_bag": (16, 46),
               "yoga_mats": (26, 20), "hoop_l": (26, 60), "hoop_r": (26, 60), "net_post": (10, 34), "gym_bench": (44, 14), "scoreboard": (48, 30),
               "shower_stall": (28, 44), "shower_stall_open": (28, 44), "basin_row": (44, 30), "toilet_stall": (22, 44), "toilet_stall_open": (22, 44)},
    "outdoors": {"royal_palm": (44, 150), "royal_palm_top": (44, 150), "camphor": (80, 90), "camphor_top": (80, 90), "pine": (40, 80), "pine_top": (40, 80),
                 "hedge_block": (32, 24), "flower_bed": (40, 16), "street_lamp": (14, 64), "street_lamp_on": (14, 64), "bike_row": (54, 26), "bus": (110, 64),
                 "bus_stop": (54, 50), "car_a": (58, 36), "car_b": (58, 36), "car_v": (34, 56), "bollard": (8, 14), "info_map": (40, 36), "stone_sign": (60, 34),
                 "bell_pavilion": (60, 74), "rail_h": (32, 18), "lotus_a": (18, 10), "lotus_b": (18, 10), "picnic_table": (44, 26), "booth_tent_a": (52, 50),
                 "booth_tent_b": (52, 50), "banner_a": (40, 50), "goal_big": (54, 34), "hurdle": (20, 16), "floodlight": (22, 110), "ticket_booth": (34, 46)},
    "roof": {"water_tank": (44, 52), "ac_unit": (34, 26), "vent": (16, 20), "clothes_line": (52, 34)},
    "after": {"blood_a": (24, 16), "blood_b": (32, 18), "blood_c": (40, 20), "drag_mark": (60, 14), "papers_a": (26, 14), "papers_b": (34, 18),
              "glass_bits": (28, 14), "bag_lost": (18, 14), "shoe_lost": (11, 7), "phone_lost": (8, 6), "phone_lost_on": (8, 6), "barricade_a": (54, 34),
              "barricade_b": (54, 34), "trolley_fallen": (30, 24), "cone": (12, 16), "fire_box": (14, 18), "fire_box_on": (14, 18)},
    "things": {"item_pick": (24, 24), "item_plate": (24, 24), "thing_pick": (14, 10), "thing_plate": (14, 12), "item_stash": (24, 24)},
    # contract 9.5: the day of the fair
    "fire": {**{f"fire_{c}": (24, 32) for c in "abcdef"}, **{f"fire_low_{c}": (24, 16) for c in "abcd"}, "scorch_a": (40, 20), "scorch_b": (40, 20),
             "stall_burnt": (62, 30), "tent_burnt": (50, 46), "ext_box": (14, 18), "ext_box_open": (14, 18), "thing_ext": (12, 18), "item_ext": (24, 24)},
    "cars": {"car_v_open": (34, 56), "car_a_on": (58, 36), "car_b_on": (58, 36), "car_crash": (58, 40), "skid": (96, 24)},
    "pram": {"pram": (24, 26), "pram_empty": (24, 26), "baby_held": (12, 10), "item_baby": (24, 24)},
    "fair": {"balloon_a": (10, 26), "balloon_b": (10, 26), "balloon_c": (10, 26), "bunting_h": (64, 14), "queue_rope": (32, 18), "fair_sign_a": (24, 30),
             "fair_sign_b": (24, 30), "game_stall": (52, 48), "food_stall": (52, 48), "drink_stall": (52, 48), "gas_bottle": (12, 20), "stage_drum": (24, 24),
             "flag_stand": (20, 60)},
    "lost": {"body_cover": (34, 16), "balloon_pop": (12, 9), "lost_hat": (14, 9), "lost_cane": (24, 9), "lost_balloon": (18, 9), "lost_sash": (26, 9)},
}
# Not in the contract; the set dresser may use them. Described in D:\AI-Workspace\scratch\RollCall\props\extra_names.md
EXTRA: dict[str, tuple[int, int]] = {
    "workbench": (60, 34),        # workshop: vice, tools, a job left half done
    "drill_press": (18, 40),      # workshop, stands on the floor
    "motor_rig": (36, 26),        # workshop: electric motor bolted to a test frame
    "switch_panel": (24, 27),     # WALL  grey cabinet with breakers, for electrical rooms and the server room
    "antenna_dish": (32, 40),     # communication laboratory, also good on the roof
    "whiteboard": (42, 40),       # on wheels
    "projector_screen": (56, 30), # WALL  lecture hall
    "stock_board": (60, 18),      # WALL  investment club: rows of prices
    "meeting_table": (64, 34),    # business school case room, lounge
    "office_chair": (16, 24),
    "guitar_stand": (14, 28),     # music room, club room
    "canvas_stack": (28, 28),     # art room: canvases leaning against each other
    "magazine_rack": (36, 34),    # library, lounge
    "globe": (16, 26),            # library, classroom
    "return_box": (20, 30),       # library: book return
    "rice_pot": (24, 26),         # canteen: free soup and rice
    "menu_board": (54, 18),       # WALL  over the canteen counter
    "mop_bucket": (18, 26),       # washrooms, corridors
    "wet_sign": (10, 16),
    "pingpong": (56, 30),
    "beanbag": (22, 16),          # club room
    "bleacher": (64, 34),         # stands, joins seamlessly left and right
    "chair_fallen": (18, 14),
    "bike_fallen": (30, 16),
    "hand_print": (14, 18),       # WALL  after the outbreak
    # 0.4
    "car_crash_on": (58, 40),     # the same with its lights flashing
    "car_c": (34, 56), "car_c_open": (34, 56), "car_d": (34, 56), "car_d_open": (34, 56),    # car_v in blue and in red
    "craft_stall": (52, 48),      # clubs, handmade things; empty board like the others
    "food_truck": (88, 52),       # empty board like the stalls, 38 px over the foot
    "ring_toss": (52, 26), "dart_wall": (46, 44), "parasol_a": (44, 46), "parasol_b": (44, 46),
    "stand_deck": (112, 56),      # little stage on the main field
    "fair_pole": (10, 64),        # bamboo, carries bunting
    "bunting_w": (96, 14),
    "bunting_v": (14, 64),        # like bunting_h, but the string runs away from us; pieces join
}
import place_dorm  # noqa: E402  0.5: 洛克齋; it brings the sizes of its own things along
import place_east  # noqa: E402,F401  0.7: the new campus, through the same register
EXTRA.update(place_dorm.SIZES)

FAMILIES = ["_open", "_on"]                    # states: same record size and pivot as the piece without the ending

LOOPS = {**{f"fire_{c}": "fire_a" for c in "bcdef"}, **{f"fire_low_{c}": "fire_low_a" for c in "bcd"}}          # pictures of one loop, cut alike
HANGS = {"bunting_h": 42, "bunting_w": 42, "bunting_v": 60}     # px between the foot line and the lower edge

PAINTERS = ["place_rooms", "place_halls", "place_sport", "place_out", "place_green", "place_bits", "place_more", "fair_cars", "fair_fire", "fair_bits", "fair_stalls", "place_dorm"]


def wanted() -> dict[str, tuple[int, int]]:
    out = {n: s for g in TABLE.values() for n, s in g.items()}
    out.update(EXTRA)
    return out


# --------------------------------------------------------------------------
# Building
# --------------------------------------------------------------------------
def paint() -> list[str]:
    """Runs all painters; returns the names that only have a stand-in so far."""
    K.PIECES.clear()
    for m in PAINTERS:
        if m in sys.modules or os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), m + ".py")):
            __import__(m)
            sys.modules[m].draw()
    missing = [n for n in wanted() if n not in K.PIECES]
    for n in missing:
        stand_in(n, *wanted()[n])
    return missing


def stand_in(n: str, w: int, h: int) -> None:
    s = K.Cv(w, h)
    c = [K.STEEL[3], K.WOOD[3], K.TILE[3], K.SKY[3]][len(n) % 4]
    d = min(12, h // 3)
    K.box(s, 0, h, w, d, h - d, K.shade(c, 0.2), c)
    flat = n.startswith(("blood", "drag", "papers", "glass", "lotus"))
    K.add(n, s, kind="flat" if flat else "stand")


def crop(names: list[str]) -> dict[str, tuple[Img, int, int]]:
    """Cuts each canvas down to its drawing plus one clear pixel; states of one thing are cut alike."""
    out, group = {}, {}
    for n in names:
        base = LOOPS.get(n) or next((n[:-len(e)] for e in FAMILIES if n.endswith(e) and n[:-len(e)] in K.PIECES), n)
        group.setdefault(base, []).append(n)
    for g in group.values():
        if K.PIECES[g[0]][3] == "icon":                    # bag icons keep their 24 x 24 like those in extra.png
            im = K.PIECES[g[0]][0]
            out[g[0]] = (Img.crop(im, im.p, im.p, 24, 24), 12, 24)
            continue
        assert len({(K.PIECES[n][0].w, K.PIECES[n][0].h, *K.PIECES[n][1:3]) for n in g}) == 1, f"{g}: canvases differ"
        x0, y0, x1, y1 = 1 << 20, 1 << 20, 0, 0
        for n in g:
            ys, xs = K.np.nonzero(K.PIECES[n][0].a[:, :, 3])
            x0, y0, x1, y1 = min(x0, xs.min()), min(y0, ys.min()), max(x1, xs.max() + 1), max(y1, ys.max() + 1)
        x0, y0, x1, y1 = int(x0) - 1, int(y0) - 1, int(x1) + 1, int(y1) + 1
        for n in g:
            im, px_, py_, _ = K.PIECES[n]
            out[n] = (Img.crop(im, x0, y0, x1 - x0, y1 - y0), px_ - x0, py_ - y0)
    return out


def pack(sprites: dict, width: int = 1024) -> tuple[Img, dict]:
    """Shelves, tallest first, one clear pixel between records."""
    names = sorted(sprites, key=lambda n: (-sprites[n][0].h, n))
    x = y = shelf = 0
    pos = {}
    for n in names:
        im = sprites[n][0]
        if x + im.w > width:
            x, y, shelf = 0, y + shelf + 1, 0
        pos[n] = (x, y)
        x += im.w + 1
        shelf = max(shelf, im.h)
    out, meta = Img(width, y + shelf), {}
    for n in names:
        im, px_, py_ = sprites[n]
        ox, oy = pos[n]
        out.a[oy:oy + im.h, ox:ox + im.w] = im.a
        meta[n] = [ox, oy, im.w, im.h, px_, py_]
    return out, meta


def build() -> tuple[dict, list[str]]:
    missing = paint()
    sprites = crop(list(K.PIECES))
    sheet, meta = pack(sprites)
    sheet.save("place.png")
    write_json("place.json", meta)
    return sprites, missing


def fair_rules(chk) -> None:
    """What place_check.py has to know about the sprites of 0.4: which lie flat, which hang, where a state may differ."""
    chk.FLAT |= {"scorch_a", "scorch_b", "skid", "balloon_pop"} | set(TABLE["lost"])
    chk.WALL |= ({"ext_box", "ext_box_open"} | place_dorm.WALL) - {"string_lights"}   # those are strung up high: see HANGS
    chk.FLAT |= place_dorm.FLAT
    chk.CHANGES.update({n: (0, 0, 80, 60) for n in place_dorm.SIZES if n.endswith("_on")})
    chk.CHANGES.update(car_a_on=(1, 17, 60, 11), car_b_on=(1, 20, 62, 11), car_v_open=(1, 40, 38, 12), car_c_open=(1, 40, 38, 12), car_d_open=(1, 40, 38, 12), car_crash_on=(1, 20, 60, 12), ext_box_open=(0, 0, 18, 24))
    old, hangs = chk.problems, {**HANGS, "string_lights": 22}

    def problems(im, rec, colours, say=lambda s: None):
        out = [b for b in old(im, rec, colours, say) if not any(b.startswith(n + ": foot is") for n in hangs)]
        for n, up in hangs.items():
            foot = chk.extent(chk.cut(im, rec[n]), rec[n])[3]
            if abs(foot + up) > 4:
                out.append(f"{n}: hangs {-foot} px over the floor, not {up}")
        return out
    chk.problems = problems


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "build"
    if mode == "check":
        import place_check
        fair_rules(place_check)
        place_check.run()
    elif mode == "review":
        import place_review
        place_review.run(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else "")
    else:
        done, left = build()
        print(f"place: {len(done)} sprites, {len(left)} of them stand-ins")
        if left:
            print("  still to paint:", " ".join(left))
