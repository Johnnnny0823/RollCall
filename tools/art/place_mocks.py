"""One mock room per building: new sprites among the old props and a person, on floors of the old quad. Written by `place.py review`."""
from __future__ import annotations

import os

from place_review import FLOOR, mock

# pieces of the painted ground of the old quad (px)
TERRAZZO, YARD, GRASS, TRACK, WOODEN = (("tile", x * 16, y * 16, w * 16, h * 16) for x, y, w, h in
                                        ((48, 10, 5, 3), (45, 17, 6, 5), (40, 40, 8, 5), (30, 35, 8, 3), (35, 29, 6, 3)))
A, B = "who:crowd_c0:0:0", "who:crowd_c0:1:0"


def rooms() -> dict:
    out = {}
    out["teaching"] = (330, 180, TERRAZZO, ("#372f40", "#8fb0a4", "#5d7f78", 48), [
        ("locker", 34, 50), ("locker_open", 84, 50), ("fire_box", 124, 50), ("old:info_board", 160, 52), ("old:poster0", 200, 50), ("piano", 290, 66),
        ("music_stand", 252, 74), ("podium", 170, 82), ("teacher_desk", 206, 84), ("bust", 24, 84),
        ("school_desk", 40, 112), ("school_desk", 74, 112), ("school_desk", 108, 112), ("school_desk_fallen", 146, 116), (A, 178, 116),
        ("pc_desk", 230, 116), ("office_chair", 230, 130), ("pc_desk", 286, 116), ("easel", 308, 160), ("canvas_stack", 280, 158),
        ("lecture_row", 46, 150), ("lecture_row", 46, 172), ("old:desk", 104, 150), ("old:chair_u", 104, 168), ("chair_fallen", 140, 168), ("papers_a", 160, 146),
        ("shoe_lost", 196, 160), ("globe", 238, 160)])
    out["offices"] = (330, 170, FLOOR["carpet"], ("#372f40", "#d9c7ae", "#a5714c", 48), [
        ("stock_board", 60, 50), ("projector_screen", 140, 50), ("trophy_case", 204, 52), ("photocopier", 246, 56), ("old:water_cooler", 272, 54), ("plant_tall", 306, 56),
        ("reception", 56, 92), (A, 40, 74), ("meeting_table", 160, 98), ("office_chair", 142, 112), ("office_chair", 178, 112), ("whiteboard", 226, 100),
        ("office_desk", 288, 104), ("office_chair", 290, 118), ("sofa", 60, 142), ("coffee_table", 62, 162), ("armchair", 102, 156), ("plant_pot", 22, 146),
        (B, 130, 156), ("office_desk", 220, 154), ("old:cabinet", 304, 154), ("beanbag", 176, 158), ("papers_b", 258, 150)])
    out["labs"] = (330, 170, FLOOR["lab"], ("#372f40", "#a9bdb6", "#5f6f78", 48), [
        ("server_rack", 20, 52), ("server_rack_on", 46, 52), ("server_rack", 72, 52), ("switch_panel", 98, 50), ("shelf_metal", 132, 52), ("old:shelf_tools", 178, 52),
        ("transformer", 232, 56), ("cable_reel", 264, 60), ("drill_press", 306, 58), ("lab_bench", 44, 96), ("lab_bench", 116, 96), (A, 160, 100), ("osc_cart_on", 186, 100),
        ("solder_bench", 238, 98), ("old:scale", 278, 100), ("motor_rig", 302, 104), ("workbench", 52, 146), ("osc_cart", 104, 150), ("antenna_dish", 134, 150),
        ("glass_bits", 162, 140), ("trolley_fallen", 204, 152), ("old:gas_tanks", 252, 150), ("cable_reel", 288, 152)])
    out["library"] = (330, 180, FLOOR["books"], ("#372f40", "#c9a57c", "#7a4a3c", 48), [
        ("stack", 38, 52), ("stack", 102, 52), ("old:bookshelf", 156, 52), ("magazine_rack", 200, 52), ("return_box", 232, 56), ("card_gate", 270, 58), ("card_gate", 302, 58),
        ("stack", 38, 112), ("stack_end", 88, 112), (A, 114, 108), ("stack_fallen", 160, 116), ("papers_b", 158, 128), ("book_cart", 212, 106), ("plant_tall", 306, 112),
        ("study_table", 250, 150), ("study_table", 180, 166), ("old:chair_u", 250, 166), (B, 292, 158), ("globe", 220, 134), ("stack", 38, 168), ("armchair", 96, 166),
        ("bag_lost", 122, 160)])
    out["canteen"] = (330, 180, FLOOR["canteen"], ("#372f40", "#e2c08a", "#a5503c", 48), [
        ("menu_board", 60, 50), ("stove", 130, 52), ("kitchen_sink", 172, 52), ("old:fridge", 212, 52), ("tray_rack", 246, 52), ("fire_box_on", 270, 50), ("old:vending", 302, 54),
        ("canteen_counter", 40, 84), ("canteen_counter", 102, 84), ("old:counter", 172, 84), ("rice_pot", 222, 86), (A, 252, 92),
        ("canteen_table", 44, 126), ("canteen_table", 112, 126), ("canteen_table_fallen", 186, 130), ("old:table_h", 242, 126), ("old:bins", 300, 122),
        ("blood_a", 150, 146), ("drag_mark", 200, 154), ("canteen_table", 60, 166), ("mop_bucket", 272, 160), ("wet_sign", 294, 164), (B, 116, 166)])
    out["sports"] = (330, 190, FLOOR["wood"], ("#372f40", "#b9c6cc", "#4a6f8a", 48), [
        ("scoreboard", 48, 50), ("ball_rack", 104, 52), ("weight_rack", 152, 52), ("yoga_mats", 194, 54), ("old:ball_cage", 232, 54), ("old:mats", 286, 54),
        ("hoop_l", 14, 116), ("hoop_r", 316, 116), ("treadmill", 60, 104), ("treadmill", 88, 104), ("exercise_bike", 120, 100), ("exercise_bike", 146, 100), (A, 176, 104),
        ("bench_press", 212, 102), ("punch_bag", 250, 104), ("pingpong", 60, 150), ("net_post", 116, 152), ("gym_bench", 156, 146), ("bleacher", 220, 170), ("bleacher", 284, 170),
        ("bag_lost", 160, 168), ("beanbag", 100, 176)])
    out["showers"] = (300, 130, FLOOR["wet"], ("#372f40", "#e8efe9", "#74b392", 48), [
        ("shower_stall", 24, 56), ("shower_stall_open", 54, 56), ("shower_stall", 84, 56), ("toilet_stall", 124, 58), ("toilet_stall_open", 148, 58), ("toilet_stall", 172, 58),
        ("basin_row", 216, 54), ("basin_row", 262, 54), ("locker", 40, 112), ("locker", 90, 112), ("gym_bench", 152, 112), (A, 192, 108), ("old:bench", 232, 112), ("mop_bucket", 272, 110),
        ("wet_sign", 172, 90), ("hand_print", 240, 98)])
    out["avenue"] = (420, 250, YARD, None, [
        ("royal_palm", 40, 176), ("royal_palm_top", 40, 176), ("royal_palm", 380, 176), ("royal_palm_top", 380, 176), ("camphor", 116, 120), ("camphor_top", 116, 120),
        ("old:palm", 330, 132), ("street_lamp_on", 180, 110), ("bus_stop", 236, 100), ("bus", 262, 170), ("car_a", 120, 170), ("car_v", 330, 236), ("car_b", 230, 236),
        ("info_map", 170, 170), ("bollard", 70, 180), ("bollard", 90, 180), ("stone_sign", 40, 214), ("flower_bed", 100, 212), ("hedge_block", 140, 212), ("hedge_block", 172, 212),
        (A, 190, 190), (B, 290, 210), ("bike_row", 44, 242), ("old:bikes", 104, 242), ("cone", 368, 240), ("bike_fallen", 160, 238), ("old:bench", 390, 214)])
    out["festival"] = (400, 230, GRASS, None, [
        ("bell_pavilion", 50, 110), ("booth_tent_a", 118, 90), ("booth_tent_b", 176, 90), ("old:awning", 246, 90), ("ticket_booth", 310, 96), ("banner_a", 360, 96),
        ("pine", 24, 200), ("pine_top", 24, 200), ("picnic_table", 100, 150), ("picnic_table", 160, 156), (A, 206, 140), (B, 226, 146), ("lotus_a", 262, 132), ("lotus_b", 290, 140),
        ("goal_big", 340, 176), ("hurdle", 230, 200), ("hurdle", 256, 200), ("floodlight", 380, 200), ("old:sandbags", 80, 200), ("rail_h", 130, 210), ("rail_h", 162, 210)])
    out["roof"] = (300, 160, FLOOR["concrete"], None, [
        ("water_tank", 36, 76), ("water_tank", 86, 76), ("ac_unit", 134, 66), ("ac_unit", 172, 66), ("vent", 204, 60), ("clothes_line", 250, 74), ("antenna_dish", 30, 112),
        (A, 150, 100), ("old:crates", 200, 118), ("vent", 120, 124), ("rail_h", 46, 146), ("rail_h", 78, 146), ("rail_h", 110, 146), ("old:crate_stack", 262, 132),
        ("phone_lost_on", 170, 120)])
    out["outbreak"] = (330, 170, TERRAZZO, ("#372f40", "#d9c7ae", "#7d6e78", 48), [
        ("barricade_a", 50, 60), ("barricade_b", 130, 60), ("fire_box_on", 186, 50), ("hand_print", 212, 50), ("locker_open", 262, 52), ("blood_b", 200, 74), ("blood_c", 60, 96),
        ("drag_mark", 128, 100), ("blood_a", 176, 104), (A, 210, 110), ("trolley_fallen", 254, 104), ("papers_a", 288, 124), ("papers_b", 100, 130), ("glass_bits", 40, 130),
        ("bag_lost", 140, 136), ("shoe_lost", 162, 142), ("phone_lost", 184, 146), ("phone_lost_on", 200, 150), ("stash_box", 236, 148), ("stash_box_open", 278, 152),
        ("thing_pick", 70, 156), ("thing_plate", 94, 156), ("old:kit", 118, 158), ("old:can", 138, 158), ("cone", 310, 156), ("item_pick", 26, 164), ("item_plate", 150, 166)])
    return out


def run(folder: str) -> None:
    for name, (w, h, floor, wall, items) in rooms().items():
        mock(os.path.join(folder, f"mock_{name}.png"), w, h, floor, items, 3, wall)
