"""Lockers and storage, teaching rooms, offices and lounge."""
from __future__ import annotations

from place_kit import (AWN, DENIM, INKR, LEAF, LED, ORG, PLASTER, RED, SKIN, SKY, STEEL, STONE, TILE, TRACK, VIO, WHITE, WOOD, Cv, add, bar, books, box,
                       leaves, leg, lerp_c, mug, pit, plate, ring, screen, shade, sheet, tube)

LOCK = lerp_c(SKY[3], STEEL[2], 0.45)                      # painted steel of the lockers
LAMI = lerp_c(PLASTER[3], WOOD[4], 0.25)                   # pale laminate of office furniture


# --------------------------------------------------------------------------
# Lockers, storage
# --------------------------------------------------------------------------
def locker_doors(s: Cv, skip: int = -1) -> None:
    for i in range(3):
        x = 1 + i * 16
        if i == skip:
            continue
        plate(s, x, 9, 14, 33, LOCK, 0.22, -0.3)
        for j in range(3):
            s.hl(x + 4, 12 + j * 2, 6, shade(LOCK, -0.42))
        for j in range(2):
            s.hl(x + 4, 36 + j * 2, 6, shade(LOCK, -0.42))
        s.rect(x + 5, 19, 5, 3, WHITE)                     # number card
        s.hl(x + 6, 20, 1 + i, INKR[2])
        s.rect(x + 11, 24, 2, 5, STEEL[4])                 # handle
        s.vl(x + 12, 24, 5, STEEL[2])
    if skip != 0:
        s.rect(12, 28, 3, 3, AWN[2])                       # brass padlock
        s.put(12, 27, STEEL[4])
        s.put(14, 27, STEEL[4])
        s.hl(2, 24, 8, AWN[4])                             # a strip of tape with a name
        s.hl(3, 25, 5, AWN[2])
    # third door: kicked in at the bottom, rust from the vents
    s.rect(36, 32, 6, 3, shade(LOCK, -0.16))
    s.hl(37, 35, 6, shade(LOCK, 0.3))
    s.vl(38, 40, 2, ORG[0])
    s.vl(41, 41, 1, ORG[0])
    s.rect(35, 23, 4, 4, RED[3])                           # sticker
    s.put(36, 24, AWN[4])
    s.put(37, 25, AWN[4])


def lockers() -> None:
    for name, skip in (("locker", -1), ("locker_open", 1)):
        s = Cv(48, 44)
        box(s, 0, 44, 48, 7, 37, shade(LOCK, 0.28), shade(LOCK, -0.12))
        s.hl(0, 42, 48, INKR[2])
        s.hl(0, 43, 48, INKR[1])
        for i in range(2):
            s.rect(15 + i * 16, 9, 2, 33, shade(LOCK, -0.55))
        s.hl(1, 8, 46, shade(LOCK, -0.4))
        locker_doors(s, skip)
        shoes = Cv(48, 44)                                 # a shoe box nobody has fetched
        box(shoes, 29, 6, 13, 3, 4, WOOD[4], WOOD[3])
        shoes.rect(33, 3, 5, 2, WHITE)
        s.lay(shoes)
        if skip == 1:
            pit(s, 17, 9, 14, 33, INKR[1])
            s.hl(17, 17, 14, shade(LOCK, -0.1))            # hat shelf
            s.hl(17, 18, 14, INKR[0])
            s.rect(21, 13, 5, 4, SKY[4])                   # lunch box
            s.hl(21, 13, 5, SKY[5])
            s.rect(27, 12, 2, 5, RED[2])
            s.vl(24, 19, 2, STEEL[4])                      # jersey on a hook
            s.poly([(20, 22), (28, 22), (28, 33), (21, 32)], VIO[2])
            s.vl(21, 22, 10, VIO[3])
            s.rect(23, 25, 3, 4, VIO[4])
            s.rect(22, 38, 7, 3, WHITE)                    # trainers
            s.hl(22, 40, 7, RED[2])
            s.poly([(12, 9), (17, 9), (17, 41), (12, 43)], shade(LOCK, -0.18))   # the leaf stands towards us
            s.vl(12, 10, 33, shade(LOCK, 0.2))
            s.vl(17, 9, 33, INKR[1])
            for j in range(3):
                s.hl(14, 13 + j * 2, 2, shade(LOCK, -0.5))
            s.rect(13, 22, 3, 5, AWN[4])                   # timetable taped inside
            s.hl(13, 24, 3, RED[3])
            s.rect(13, 30, 2, 2, SKIN[3])
        add(name, s)


def stash() -> None:
    c, lid = lerp_c(SKY[2], STEEL[1], 0.4), ORG[2]         # a grey-blue tote with an orange lid: findable in the dark
    for name in ("stash_box", "stash_box_open"):
        s = Cv(30, 30)
        if name.endswith("open"):
            s.rect(1, 6, 28, 8, lid)                       # lid leaning against the wall
            s.frame(1, 6, 28, 8, shade(lid, 0.3))
            s.vl(28, 7, 7, shade(lid, -0.25))
            s.hl(4, 8, 22, shade(lid, -0.25))
            box(s, 0, 30, 30, 8, 11, INKR[1], c)
            s.rect(1, 12, 28, 7, INKR[1])
            s.rect(2, 13, 9, 5, WOOD[4])                   # plank ends, cloth, tape, a can
            s.hl(2, 13, 9, WOOD[5])
            s.hl(2, 15, 9, WOOD[2])
            s.disc(15, 15.5, 3.4, 3, STEEL[3])
            s.disc(15, 15.5, 1.3, 1.2, WOOD[2])
            s.rect(19, 13, 6, 5, SKY[4])
            s.hl(19, 15, 6, SKY[3])
            s.hl(19, 13, 6, SKY[5])
            s.rect(26, 12, 3, 6, RED[3])
            s.hl(26, 12, 3, STEEL[4])
            s.hl(0, 19, 30, shade(c, 0.4))
        else:
            box(s, 0, 30, 30, 8, 11, shade(lid, 0.12), c)
            s.rect(0, 19, 30, 3, lid)                      # rim of the lid
            s.hl(0, 19, 30, shade(lid, 0.4))
            s.hl(0, 21, 30, shade(lid, -0.3))
            s.hl(0, 22, 30, shade(c, -0.45))
            s.frame(4, 13, 22, 4, shade(lid, -0.16))
            s.rect(18, 12, 6, 4, WHITE)                    # a list of what is in it
            s.hl(19, 13, 4, SKY[3])
            s.hl(19, 14, 3, SKY[3])
        for x in (4, 23):
            s.rect(x, 20, 3, 4, STEEL[3])                  # clamps
            s.hl(x, 20, 3, STEEL[5])
            s.hl(x, 23, 3, STEEL[1])
        s.rect(9, 24, 12, 4, AWN[4])                       # tape with writing
        s.hl(10, 26, 8, INKR[3])
        for x in (2, 27):
            s.vl(x, 24, 5, shade(c, -0.25))
            s.vl(x + 1, 24, 5, shade(c, 0.15))
        add(name, s)


def shelf_metal() -> None:
    s = Cv(36, 44)
    for x in (1, 33):                                      # rear posts
        s.vl(x, 0, 36, STEEL[1])
    s.line(3, 28, 32, 12, STEEL[1])                        # brace
    boards = (5, 17, 29, 41)
    for y in boards:
        s.rect(0, y - 4, 36, 4, STEEL[3])
        s.hl(0, y - 4, 36, STEEL[4])
        s.hl(0, y - 1, 36, STEEL[1])
        s.hl(0, y, 36, STEEL[2])
    for x in (0, 34):
        s.rect(x, 0, 2, 44, STEEL[3])
        s.vl(x, 0, 44, STEEL[4])
        for j in range(2, 42, 4):
            s.put(x + 1, j, STEEL[1])
    t = Cv(36, 44)
    box(t, 4, 16, 12, 3, 6, WOOD[4], WOOD[3])              # cartons
    t.vl(10, 7, 9, WOOD[5])
    box(t, 19, 16, 11, 3, 4, WOOD[4], WOOD[3])
    t.rect(21, 13, 5, 2, WHITE)
    for i, k in enumerate((RED[2], SKY[3], SKY[3], TILE[2])):          # ring binders
        t.rect(4 + i * 4, 20, 3, 8, k)
        t.vl(4 + i * 4, 20, 8, shade(k, 0.3))
        t.rect(5 + i * 4, 22, 1, 3, WHITE)
    t.rect(23, 23, 8, 5, STEEL[4])                         # paint tin with a run down its side
    t.hl(23, 23, 8, STEEL[5])
    t.rect(25, 23, 2, 4, RED[3])
    box(t, 3, 40, 15, 3, 7, shade(SKY[2], 0.1), SKY[2])    # crate
    t.hl(5, 35, 11, SKY[1])
    t.hl(5, 37, 11, SKY[1])
    box(t, 21, 40, 11, 3, 5, WOOD[4], WOOD[2])
    s.lay(t)
    add("shelf_metal", s)


def server_rack() -> None:
    body = INKR[2]
    for name in ("server_rack", "server_rack_on"):
        on = name.endswith("_on")
        s = Cv(22, 46)
        box(s, 0, 45, 22, 7, 38, INKR[3], body)
        s.rect(2, 45, 4, 1, INKR[0])
        s.rect(16, 45, 4, 1, INKR[0])
        for i in range(3):
            s.hl(5, 2 + i * 2, 12, INKR[1])                # air slots on top
        s.rect(2, 9, 18, 34, INKR[0])
        for j, kind in enumerate("ssdndsnds"):
            y = 10 + j * 4 - (j // 3)
            if y > 40:
                break
            s.rect(3, y, 16, 3, STEEL[0] if kind != "n" else STEEL[1])
            s.hl(3, y, 16, STEEL[1] if kind != "n" else STEEL[2])
            if kind == "s":
                for i in range(5):
                    s.put(4 + i * 2, y + 1, INKR[0])
                s.put(16, y + 1, LED if on else TILE[1])
                s.put(17, y + 1, AWN[3] if on and j % 2 else INKR[2])
            elif kind == "d":
                for i in range(4):
                    s.rect(4 + i * 3, y + 1, 2, 1, STEEL[2])
                    s.put(4 + i * 3, y + 2, (SKY[5] if (i + j) % 3 else SKY[3]) if on else INKR[1])
                s.put(17, y + 1, LED if on else INKR[2])
            else:
                for i in range(6):
                    s.put(5 + i * 2, y + 1, (AWN[3] if i % 4 == 1 else LED) if on else INKR[1])
        s.line(4, 21, 4, 27, SKY[3])                       # patch cable hanging out
        s.line(4, 27, 7, 30, SKY[3])
        s.vl(1, 9, 34, STEEL[1])                           # door frame, ajar by a finger
        s.vl(20, 9, 34, INKR[1])
        s.rect(19, 24, 1, 4, STEEL[4])
        s.rect(9, 41, 9, 2, AWN[4])                        # name tape
        s.hl(10, 42, 6, AWN[1])
        add(name, s)


# --------------------------------------------------------------------------
# Teaching rooms
# --------------------------------------------------------------------------
GREEN = lerp_c(TILE[1], STEEL[1], 0.4)                     # tube steel of school furniture


def desk_chair(s: Cv, x: int, y: int) -> None:
    """Back of a school chair, foot row y."""
    leg(s, x, y, 8, GREEN)
    leg(s, x + 10, y, 8, GREEN)
    s.rect(x, y - 9, 12, 3, WOOD[3])
    s.hl(x, y - 7, 12, WOOD[1])
    s.vl(x + 1, y - 12, 4, GREEN)
    s.vl(x + 10, y - 12, 4, GREEN)
    s.rect(x, y - 16, 12, 5, WOOD[3])
    s.hl(x, y - 16, 12, WOOD[5])
    s.hl(x, y - 12, 12, WOOD[2])


def school() -> None:
    s = Cv(20, 22)
    leg(s, 0, 17, 8, GREEN)
    leg(s, 18, 17, 8, GREEN)
    s.rect(0, 0, 20, 8, WOOD[4])
    s.hl(0, 0, 20, WOOD[5])
    s.vl(0, 0, 8, WOOD[5])
    s.hl(3, 2, 14, shade(WOOD[4], -0.14))                  # pencil groove
    s.rect(0, 8, 20, 3, WOOD[2])
    s.hl(0, 10, 20, WOOD[1])
    sheet(s, 11, 1, 6, 5, WHITE, SKY[3], "sd")
    s.hl(3, 4, 4, AWN[2])                                  # pencil
    s.put(7, 4, INKR[2])
    c = Cv(20, 22)
    desk_chair(c, 4, 22)
    s.lay(c)
    add("school_desk", s)

    s = Cv(24, 18)                                         # on its side, the chair thrown over it
    s.poly([(2, 3), (7, 0), (7, 12), (2, 16)], WOOD[4])
    s.line(2, 3, 7, 0, WOOD[5])
    s.vl(2, 3, 13, WOOD[5])
    s.poly([(8, 1), (10, 1), (10, 12), (8, 13)], WOOD[2])
    for y in (2, 11):
        s.hl(10, y, 11, shade(GREEN, 0.3))
        s.hl(10, y + 1, 11, GREEN)
    s.vl(20, 2, 11, GREEN)
    c = Cv(24, 18)
    c.poly([(8, 9), (19, 7), (20, 11), (9, 13)], WOOD[3])
    c.line(8, 9, 19, 7, WOOD[5])
    c.line(9, 13, 6, 17, GREEN)
    c.line(10, 13, 7, 17, shade(GREEN, 0.3))
    c.line(18, 12, 20, 17, GREEN)
    c.line(19, 12, 21, 17, shade(GREEN, 0.3))
    s.lay(c)
    add("school_desk_fallen", s, 12)


def teacher_desk() -> None:
    s = Cv(40, 27)
    box(s, 0, 27, 40, 12, 12, WOOD[4], WOOD[3])
    s.rect(2, 18, 24, 7, shade(WOOD[3], -0.12))            # front panel, scuffed where feet reach it
    s.hl(2, 18, 24, WOOD[2])
    s.hl(6, 23, 9, shade(WOOD[3], 0.18))
    s.hl(11, 24, 6, shade(WOOD[3], 0.18))
    for j in range(2):
        plate(s, 28, 17 + j * 4, 10, 4, WOOD[3], 0.2, -0.3)
        s.hl(32, 18 + j * 4, 2, AWN[3])
    t = Cv(40, 27)
    for j in range(4):                                     # test papers, not quite square
        t.rect(4 + j % 2, 6 - j, 9, 5, WHITE if j % 2 else PLASTER[3])
        t.hl(4 + j % 2, 10 - j, 9, PLASTER[1])
    t.hl(6, 4, 5, RED[3])
    t.hl(6, 6, 4, SKY[3])
    t.rect(17, 5, 8, 6, RED[1])                            # the class register
    t.rect(18, 5, 7, 5, RED[2])
    t.rect(20, 7, 3, 2, AWN[4])
    mug(t, 30, 7, SKY[3], 4, 5)
    t.vl(31, -1, 3, RED[3])
    t.vl(33, 0, 2, SKY[2])
    s.lay(t)
    s.hl(28, 12, 5, WHITE)                                 # chalk
    s.put(34, 11, RED[4])
    add("teacher_desk", s)


def pc_desk() -> None:
    s = Cv(44, 34)
    box(s, 0, 34, 44, 12, 12, LAMI, shade(LAMI, -0.22))
    s.rect(3, 25, 38, 8, INKR[2])                          # knee room with a computer under it
    s.rect(18, 24, 8, 9, STEEL[1])
    s.vl(18, 24, 9, STEEL[3])
    s.rect(20, 26, 4, 1, INKR[0])
    s.put(24, 31, STEEL[4])
    s.rect(0, 22, 44, 3, shade(LAMI, -0.1))
    s.hl(0, 22, 44, shade(LAMI, 0.3))
    for i in range(2):
        x = 3 + i * 22
        t = Cv(44, 34)
        t.rect(x + 5, 12, 5, 3, STEEL[2])
        t.hl(x + 3, 14, 9, STEEL[3])
        screen(t, x, 1, 15, 11, SKY[1], INKR[2])
        t.line(x + 3, 8, x + 9, 2, SKY[2])
        t.line(x + 4, 8, x + 10, 2, SKY[2])
        t.put(x + 13, 11, LED if i else INKR[4])
        s.lay(t)
        s.rect(x, 17, 11, 4, PLASTER[3] if i else STEEL[3])  # keyboards, one replaced
        for j in range(2):
            for k in range(5):
                s.put(x + 1 + k * 2, 18 + j * 2 - (1 if j else 0), PLASTER[1] if i else STEEL[1])
        s.rect(x + 14, 18, 2, 3, INKR[3])
        s.put(x + 14, 18, STEEL[4])
    s.rect(17, 2, 4, 4, AWN[3])                            # note stuck on the frame
    s.hl(18, 4, 2, AWN[1])
    add("pc_desk", s)


def lecture_row() -> None:
    s = Cv(64, 25)
    s.rect(0, 0, 64, 6, WOOD[4])                           # writing shelf of the row
    s.hl(0, 0, 64, WOOD[5])
    s.hl(0, 5, 64, WOOD[2])
    s.rect(0, 6, 64, 14, INKR[1])
    s.hl(5, 2, 11, shade(WOOD[4], -0.12))
    s.hl(37, 3, 16, shade(WOOD[4], -0.12))
    for i in range(4):
        x = 1 + i * 16
        c = TRACK[2] if i != 2 else shade(TRACK[2], -0.1)
        s.rect(x + 1, 7, 13, 12, c)                        # upholstered backs seen from behind
        s.hl(x + 2, 6, 11, shade(c, 0.35))
        s.vl(x, 8, 10, shade(c, 0.18))
        s.vl(x + 14, 8, 11, shade(c, -0.35))
        s.hl(x, 18, 15, shade(c, -0.4))
        s.rect(x + 4, 11, 7, 1, shade(c, -0.22))
        s.rect(x + 5, 9, 4, 2, WOOD[4])                    # seat number
        s.hl(x + 6, 10, 2, WOOD[1])
    s.rect(0, 20, 64, 5, WOOD[2])                          # the step the row stands on
    s.hl(0, 20, 64, WOOD[4])
    s.hl(0, 24, 64, WOOD[1])
    for x in (21, 47):
        s.vl(x, 21, 3, WOOD[1])
    s.line(37, 13, 41, 16, shade(TRACK[2], -0.45))         # a tear, stuffing showing
    s.put(39, 15, PLASTER[3])
    sheet(s, 21, 1, 7, 4, AWN[4], RED[3], "lr")
    s.rect(56, 0, 3, 3, SKY[4])                            # paper cup
    s.hl(56, 0, 3, WHITE)
    add("lecture_row", s)


def podium() -> None:
    s = Cv(24, 31)
    s.rect(3, 29, 18, 2, INKR[2])
    s.rect(3, 13, 18, 16, WOOD[2])
    s.vl(3, 13, 16, WOOD[3])
    s.vl(20, 13, 16, WOOD[1])
    s.rect(5, 15, 14, 12, WOOD[3])
    s.hl(5, 26, 14, WOOD[1])
    s.disc(12, 20.5, 4.6, 4.6, AWN[3])                     # the mark of the school: sun over the cape
    s.disc(12, 20.5, 3.6, 3.6, SKY[2])
    s.disc(12, 20, 1.8, 1.8, AWN[4])
    s.rect(9, 22, 7, 2, TILE[3])
    s.rect(10, 24, 4, 1, TILE[2])
    s.poly([(1, 6), (22, 6), (23, 12), (0, 12)], WOOD[4])  # slanted desk
    s.hl(1, 6, 22, WOOD[5])
    s.rect(0, 12, 24, 2, STEEL[3])
    s.hl(0, 12, 24, STEEL[5])
    s.hl(0, 13, 24, STEEL[1])
    sheet(s, 6, 7, 9, 5, WHITE, SKY[2], "pod")
    s.rect(18, 5, 3, 6, SKY[4])                            # bottle, half empty
    s.rect(18, 8, 3, 3, SKY[5])
    s.hl(18, 4, 3, RED[3])
    for x0, x1 in ((4, 7), (16, 13)):                      # two microphones
        s.line(x0, 7, x0, 4, STEEL[2])
        s.line(x0, 4, x1, 1, STEEL[2])
        s.rect(min(x1, x1 + 1) - 1, 0, 3, 2, INKR[1])
        s.put(x1 - 1, 0, STEEL[4])
    add("podium", s)


def easel() -> None:
    s = Cv(20, 32)
    s.line(10, 1, 10, 26, WOOD[1])                         # rear leg
    for x0, x1 in ((7, 2), (12, 17)):
        s.line(x0, 0, x1, 31, WOOD[3])
        s.line(x0 + 1, 0, x1 + 1, 31, WOOD[2])
    s.rect(1, 23, 18, 2, WOOD[4])
    s.hl(1, 24, 18, WOOD[1])
    t = Cv(20, 32)
    t.rect(1, 4, 18, 19, WHITE)                            # the sea from the cape, sky done, land still a sketch
    t.vl(18, 4, 19, PLASTER[1])
    t.hl(1, 22, 18, PLASTER[1])
    t.rect(2, 5, 16, 7, SKY[4])
    t.rect(2, 10, 16, 2, SKY[5])
    t.disc(14, 8, 1.8, 1.8, AWN[4])
    t.rect(2, 12, 16, 4, SKY[3])
    t.hl(4, 13, 5, SKY[4])
    t.hl(10, 14, 6, SKY[4])
    t.poly([(2, 12), (6, 8), (9, 12)], TILE[2])
    t.poly([(2, 16), (8, 15), (6, 19), (2, 20)], TILE[3])
    t.line(8, 16, 13, 20, STEEL[3])
    t.line(9, 19, 17, 17, STEEL[3])
    s.lay(t)
    s.rect(8, 1, 4, 3, WOOD[4])                            # clamp
    s.rect(3, 22, 2, 1, RED[3])
    s.rect(6, 22, 3, 1, SKY[2])
    s.put(15, 25, TILE[3])                                 # drips
    s.put(15, 26, TILE[3])
    s.put(11, 25, RED[3])
    add("easel", s)


def bust() -> None:
    s = Cv(16, 27)
    box(s, 2, 27, 12, 4, 7, STONE[4], STONE[3])
    s.rect(4, 22, 8, 3, STONE[4])
    s.hl(5, 23, 5, STONE[1])
    p, q, r = PLASTER[4], PLASTER[2], PLASTER[1]
    s.poly([(1, 18), (5, 14), (11, 14), (14, 18), (13, 19), (2, 19)], PLASTER[3])     # shoulders
    s.hl(4, 14, 5, p)
    s.line(2, 17, 5, 14, p)
    s.rect(11, 16, 3, 3, q)
    s.rect(6, 11, 4, 4, q)                                 # neck
    s.disc(8, 7.5, 4.4, 5.2, PLASTER[3])
    s.rect(4, 5, 2, 5, p)
    s.rect(10, 5, 2, 6, q)
    s.hl(5, 3, 6, p)                                       # hair
    s.put(4, 4, r)
    s.put(6, 4, r)
    s.put(9, 4, r)
    s.put(11, 4, r)
    s.hl(5, 7, 2, r)
    s.hl(9, 7, 2, r)
    s.vl(8, 7, 2, p)
    s.put(8, 9, r)
    s.hl(7, 11, 3, r)
    h = Cv(16, 27)                                         # paper hat left over from the festival
    h.poly([(5, 2), (12, 2), (9, -3), (8, -3)], RED[3])
    h.line(6, 1, 8, -2, RED[4])
    h.hl(6, 0, 6, AWN[4])
    h.put(8, -4, AWN[3])
    s.lay(h)
    add("bust", s)


def piano() -> None:
    k = lerp_c(INKR[1], SKY[1], 0.18)                      # black lacquer
    s = Cv(54, 45)
    s.rect(4, 32, 4, 12, INKR[1])                          # legs
    s.vl(4, 32, 12, INKR[3])
    s.rect(46, 32, 4, 12, INKR[1])
    s.vl(46, 32, 12, INKR[3])
    for x in (4, 46):
        s.rect(x, 43, 4, 2, AWN[1])
        s.put(x + 1, 43, AWN[3])
    s.rect(25, 32, 4, 7, INKR[2])                          # pedals
    s.rect(23, 39, 8, 2, INKR[1])
    for i in range(3):
        s.hl(23 + i * 3, 41, 2, AWN[2])
    s.poly([(1, 24), (1, 3), (4, 0), (20, 0), (27, 3), (32, 9), (40, 12), (49, 14), (52, 18), (52, 24)], k)        # the lid, closed
    s.vl(1, 4, 20, shade(k, 0.3))
    s.line(4, 0, 20, 0, shade(k, 0.4))
    s.line(20, 0, 27, 3, shade(k, 0.4))
    s.line(27, 3, 32, 9, shade(k, 0.3))
    s.line(32, 9, 40, 12, shade(k, 0.3))
    s.line(40, 12, 49, 14, shade(k, 0.3))
    s.poly([(6, 14), (18, 3), (22, 4), (8, 17)], shade(k, 0.14))           # light from the window lying on it
    s.poly([(10, 17), (24, 5), (25, 6), (12, 17)], shade(k, 0.14))
    s.hl(1, 18, 52, INKR[0])
    s.rect(1, 19, 52, 13, INKR[1])
    s.hl(1, 19, 52, shade(k, 0.3))
    s.rect(4, 23, 46, 5, WHITE)                            # keys
    s.hl(4, 27, 46, PLASTER[2])
    for i in range(1, 46, 3):
        s.vl(4 + i + 1, 23, 5, PLASTER[1])
        if (i // 3) % 7 not in (2, 6):
            s.rect(4 + i + 1, 23, 1, 3, INKR[0])
            s.rect(4 + i, 23, 1, 3, INKR[1])
    s.rect(1, 23, 3, 6, INKR[2])
    s.rect(50, 23, 3, 6, INKR[2])
    s.rect(1, 28, 52, 4, INKR[2])
    s.hl(1, 28, 52, INKR[4])
    s.hl(1, 31, 52, INKR[0])
    t = Cv(54, 45)
    sheet(t, 19, 13, 8, 8, WHITE, INKR[4], "sc1")          # score left open
    sheet(t, 27, 13, 8, 8, PLASTER[3], INKR[4], "sc2")
    s.lay(t)
    s.hl(18, 21, 18, INKR[4])
    m = Cv(54, 45)
    m.poly([(41, 21), (47, 21), (45, 13), (43, 13)], WOOD[3])               # metronome
    m.line(42, 20, 43, 13, WOOD[5])
    m.line(44, 19, 46, 14, STEEL[5])
    s.lay(m)
    add("piano", s)


def music_stand() -> None:
    s = Cv(14, 27)
    s.vl(6, 9, 15, STEEL[3])
    s.vl(7, 9, 15, STEEL[1])
    s.line(6, 21, 1, 26, STEEL[2])
    s.line(7, 21, 12, 26, STEEL[2])
    s.vl(7, 23, 3, STEEL[1])
    s.poly([(0, 2), (12, 0), (12, 8), (0, 10)], INKR[2])
    s.line(0, 10, 12, 8, INKR[4])
    t = Cv(14, 27)
    t.poly([(1, 1), (6, 0), (6, 8), (1, 9)], WHITE)
    t.poly([(7, 0), (11, -1), (11, 6), (7, 7)], PLASTER[3])
    for y in (2, 4, 6):
        t.line(2, y + 1, 5, y, INKR[4])
        t.line(8, y - 1, 10, y - 2, INKR[4])
    s.lay(t)
    s.put(3, 4, RED[3])
    s.hl(2, 5, 3, RED[3])
    add("music_stand", s)


# --------------------------------------------------------------------------
# Offices and lounge
# --------------------------------------------------------------------------
def office_desk() -> None:
    s = Cv(40, 33)
    cloth = lerp_c(TILE[2], STEEL[2], 0.3)
    s.rect(1, 1, 38, 13, cloth)                            # partition behind it
    s.hl(1, 1, 38, STEEL[4])
    s.vl(20, 2, 11, shade(cloth, -0.2))
    s.rect(3, 4, 5, 5, AWN[4])
    s.rect(9, 3, 4, 4, RED[4])
    s.rect(33, 4, 4, 6, WHITE)
    s.rect(34, 5, 2, 2, SKY[3])
    box(s, 0, 33, 40, 11, 12, PLASTER[3], PLASTER[2])
    s.rect(3, 23, 22, 10, INKR[2])
    s.hl(0, 23, 40, shade(PLASTER[2], -0.15))
    for j in range(3):                                     # drawers, one not shut
        plate(s, 27 - (j == 1), 24 + j * 3, 11 + (j == 1), 3, STEEL[3] if j != 1 else STEEL[4], 0.25, -0.35)
    t = Cv(40, 33)
    t.rect(17, 14, 4, 2, STEEL[2])
    t.hl(15, 15, 8, STEEL[3])
    screen(t, 11, 3, 16, 11, SKY[2], INKR[2])
    t.rect(13, 5, 8, 1, SKY[3])
    t.rect(13, 7, 5, 1, SKY[3])
    s.lay(t)
    s.rect(12, 18, 12, 3, PLASTER[1])                      # keyboard
    s.hl(12, 18, 12, PLASTER[4])
    t = Cv(40, 33)
    for j in range(5):                                     # files, uneven
        t.rect(29 + (j * 2) % 3, 17 - j * 2, 9 - j % 2, 2, [SKY[3], PLASTER[3], AWN[3], PLASTER[4], RED[3]][j])
        t.hl(29 + (j * 2) % 3, 18 - j * 2, 9 - j % 2, INKR[4])
    s.lay(t)
    s.rect(3, 15, 6, 5, INKR[3])                           # telephone
    s.hl(2, 14, 8, INKR[1])
    s.rect(5, 17, 3, 2, STEEL[4])
    add("office_desk", s)


def sofa() -> None:
    c = lerp_c(TILE[1], SKY[1], 0.35)
    s = Cv(46, 25)
    s.rect(3, 23, 3, 2, WOOD[1])
    s.rect(40, 23, 3, 2, WOOD[1])
    s.rect(4, 0, 38, 12, c)                                # back
    s.hl(5, 0, 36, shade(c, 0.4))
    s.hl(4, 1, 38, shade(c, 0.18))
    s.vl(22, 2, 10, shade(c, -0.25))
    s.vl(23, 2, 10, shade(c, 0.14))
    s.rect(4, 11, 38, 7, shade(c, 0.16))                   # seat cushions
    s.hl(4, 11, 38, shade(c, -0.35))
    s.hl(5, 12, 17, shade(c, 0.32))
    s.hl(24, 12, 17, shade(c, 0.32))
    s.vl(22, 12, 6, shade(c, -0.25))
    s.rect(4, 18, 38, 5, shade(c, -0.14))
    s.hl(4, 18, 38, shade(c, -0.4))
    for x in (0, 40):                                      # arms
        s.rect(x, 6, 6, 17, c)
        s.hl(x + 1, 5, 4, shade(c, 0.4))
        s.hl(x, 6, 6, shade(c, 0.28))
        s.vl(x, 7, 15, shade(c, 0.12))
        s.vl(x + 5, 8, 15, shade(c, -0.3))
        s.hl(x, 22, 6, shade(c, -0.35))
    t = Cv(46, 25)
    t.poly([(7, 5), (15, 4), (16, 12), (8, 13)], AWN[3])   # cushion that does not match
    t.line(7, 5, 15, 4, AWN[4])
    t.line(8, 12, 16, 11, AWN[2])
    t.put(11, 8, AWN[1])
    s.lay(t)
    s.line(31, 15, 34, 13, STEEL[4])                       # tape over a tear
    s.line(32, 15, 35, 13, STEEL[3])
    add("sofa", s)


def armchair() -> None:
    c = ORG[1]
    s = Cv(24, 25)
    s.line(4, 22, 3, 24, WOOD[2])
    s.line(5, 22, 4, 24, WOOD[1])
    s.line(19, 22, 20, 24, WOOD[1])
    s.line(18, 22, 19, 24, WOOD[2])
    s.disc(12, 7, 9, 7.2, c)                               # round back
    s.rect(3, 7, 18, 7, c)
    s.hl(8, 0, 7, shade(c, 0.4))
    s.hl(6, 1, 12, shade(c, 0.22))
    s.vl(9, 4, 6, shade(c, -0.18))
    s.vl(14, 4, 6, shade(c, -0.18))
    s.put(9, 6, ORG[0])
    s.put(14, 6, ORG[0])
    s.rect(4, 13, 16, 5, shade(c, 0.2))
    s.hl(4, 12, 16, shade(c, -0.35))
    s.hl(5, 13, 14, shade(c, 0.4))
    s.rect(3, 18, 18, 4, shade(c, -0.16))
    s.hl(3, 18, 18, shade(c, -0.42))
    for x, d in ((0, 0.12), (19, -0.05)):
        s.rect(x, 9, 5, 12, shade(c, d))
        s.disc(x + 2.5, 10, 2.6, 2.6, shade(c, d + 0.14))
        s.hl(x + 1, 8, 3, shade(c, 0.45))
        s.vl(x + 4, 11, 10, shade(c, -0.3))
        s.hl(x, 21, 5, shade(c, -0.4))
    add("armchair", s)


def coffee_table() -> None:
    s = Cv(30, 17)
    for x in (2, 26):
        leg(s, x, 17, 7, INKR[3])
    leg(s, 5, 14, 4, INKR[2], 1)
    leg(s, 24, 14, 4, INKR[2], 1)
    s.rect(1, 1, 28, 9, WOOD[3])
    s.hl(1, 1, 28, WOOD[5])
    s.vl(1, 1, 9, WOOD[4])
    s.hl(4, 4, 18, shade(WOOD[3], -0.12))
    s.hl(9, 7, 16, shade(WOOD[3], -0.12))
    s.rect(1, 10, 28, 2, WOOD[1])
    s.hl(1, 10, 28, WOOD[2])
    s.rect(5, 3, 8, 5, SKY[3])                             # magazines
    s.rect(7, 2, 8, 5, RED[3])
    s.hl(8, 3, 5, WHITE)
    s.rect(8, 5, 3, 1, AWN[4])
    ring(s, 24, 7, 2.1, WOOD[1], 0.8)                      # where a cup has stood
    mug(s, 19, 5, WHITE, 4, 6)
    add("coffee_table", s)


def plants() -> None:
    s = Cv(16, 27)
    p = ORG[1]
    s.poly([(3, 18), (13, 18), (11, 27), (4, 27)], p)
    s.vl(4, 19, 7, shade(p, 0.3))
    s.vl(11, 19, 6, shade(p, -0.3))
    s.rect(2, 16, 12, 3, shade(p, 0.12))
    s.hl(2, 16, 12, WOOD[0])
    s.hl(2, 18, 12, shade(p, -0.3))
    for x0, x1, y1, c in ((7, 2, 6, 2), (8, 5, 1, 3), (8, 9, 0, 4), (9, 13, 4, 3), (8, 15, 9, 2), (7, 0, 11, 2)):   # snake plant
        s.line(x0, 16, x1, y1, LEAF[c])
        s.line(x0 + 1, 16, x1 + 1, y1 + 2, LEAF[c - 1])
        s.line(x0 - 1, 16, x1, y1 + 3, LEAF[min(5, c + 1)])
    s.rect(6, 21, 4, 3, WHITE)                             # "please water"
    s.hl(7, 22, 2, INKR[3])
    add("plant_pot", s, 8)

    s = Cv(24, 41)
    box(s, 5, 41, 14, 4, 9, WOOD[0], PLASTER[3])
    s.hl(5, 32, 14, PLASTER[4])
    s.hl(5, 36, 14, PLASTER[2])
    s.vl(11, 15, 15, WOOD[2])
    s.vl(12, 13, 17, WOOD[3])
    s.line(12, 24, 16, 15, WOOD[2])
    s.line(11, 26, 7, 18, WOOD[2])
    blades = ((6, 5, 6, 4, "a"), (16, 4, 6, 4.4, "b"), (3.5, 13, 4, 5, "c"), (12, 10, 5, 4, "d"), (19.5, 13, 4.4, 5, "e"), (6, 20, 4.4, 3.4, "f"), (17, 21, 4.6, 3.4, "g"))
    for x, y, rx, ry, _ in blades:                         # big split leaves, one going yellow
        lay = Cv(24, 41)
        c = LEAF[3] if (x + y) % 3 < 2 else LEAF[2]
        if _ == "f":
            c = AWN[2]
        lay.disc(x, y, rx, ry, c)
        lay.hl(int(x - rx * 0.6), int(y - ry * 0.6), int(rx), shade(c, 0.35))
        lay.line(int(x - rx * 0.7), int(y + ry * 0.4), int(x + rx * 0.5), int(y - ry * 0.3), shade(c, -0.32))
        for k in (-1, 1):
            lay.a[int(y + ry * 0.5) + lay.p, int(x + k * rx * 0.55) + lay.p] = 0
        s.lay(lay)
    add("plant_tall", s, 12)


def reception() -> None:
    s = Cv(64, 32)
    box(s, 0, 32, 64, 12, 17, STONE[5], WOOD[3])
    s.rect(0, 15, 64, 3, STONE[4])
    s.hl(0, 15, 64, STONE[5])
    s.hl(0, 17, 64, STONE[2])
    for i in range(1, 64, 4):                              # slats
        s.vl(i, 18, 12, WOOD[2])
        s.vl(i + 1, 18, 12, shade(WOOD[3], 0.16))
    s.rect(0, 29, 64, 3, INKR[3])
    s.hl(0, 31, 64, INKR[1])
    s.rect(22, 20, 20, 7, STEEL[4])                        # blank name plate
    s.hl(22, 20, 20, STEEL[5])
    s.hl(22, 26, 20, STEEL[2])
    s.hl(25, 23, 14, STEEL[2])
    t = Cv(64, 32)
    t.rect(8, 9, 5, 3, STEEL[2])
    t.rect(4, -1, 14, 10, INKR[3])                         # back of a monitor
    t.hl(4, -1, 14, INKR[4])
    t.rect(9, 2, 4, 4, INKR[2])
    s.lay(t)
    t = Cv(64, 32)
    t.rect(24, 5, 15, 7, STEEL[3])                         # leaflets
    for i, c in enumerate((RED[3], AWN[3], TILE[3])):
        t.rect(25 + i * 5, 2 + (i == 1), 4, 9, c)
        t.hl(25 + i * 5, 2 + (i == 1), 4, WHITE)
        t.hl(26 + i * 5, 6, 2, WHITE)
    s.lay(t)
    s.disc(47, 11, 2.6, 2, AWN[2])                         # bell
    s.hl(45, 10, 3, AWN[4])
    s.put(47, 8, STEEL[3])
    v = Cv(64, 32)
    v.rect(55, 5, 4, 8, SKY[3])                            # vase
    v.vl(55, 5, 8, SKY[5])
    leaves(v, 57, 1, 5, 4, "rec", LEAF[1:5], [RED[4], WHITE], 0.2)
    s.lay(v)
    add("reception", s)


def photocopier() -> None:
    s = Cv(28, 35)
    box(s, 0, 34, 24, 9, 21, PLASTER[4], PLASTER[2])
    s.rect(1, 34, 3, 1, INKR[1])
    s.rect(20, 34, 3, 1, INKR[1])
    s.rect(0, 2, 24, 4, PLASTER[3])                        # feeder on top
    s.hl(0, 2, 24, WHITE)
    s.hl(0, 5, 24, PLASTER[1])
    s.rect(2, 0, 11, 3, WHITE)                             # originals still in it
    s.hl(2, 2, 11, PLASTER[1])
    s.rect(15, 7, 8, 5, INKR[2])                           # panel
    s.rect(16, 8, 4, 2, SKY[3])
    s.put(21, 8, RED[3])
    s.put(21, 10, LED)
    s.rect(1, 15, 22, 5, INKR[1])                          # output slot
    s.rect(4, 17, 12, 4, WHITE)
    s.hl(4, 20, 12, PLASTER[1])
    s.hl(6, 18, 7, SKY[3])
    for j in range(2):
        plate(s, 1, 22 + j * 5, 22, 5, PLASTER[3], 0.3, -0.3)
        s.hl(8, 24 + j * 5, 8, INKR[4])
    s.rect(24, 17, 4, 2, PLASTER[1])                       # side tray
    s.hl(24, 16, 4, PLASTER[4])
    s.rect(3, 7, 6, 5, AWN[3])                             # note: out of order again
    s.line(4, 8, 7, 10, RED[2])
    s.line(7, 8, 4, 10, RED[2])
    add("photocopier", s, 12)


def cup(s: Cv, x: int, y: int, big: bool = True, c=AWN) -> None:
    """Trophy, y = row below its foot."""
    s.rect(x + 1, y - 2, 4, 2, WOOD[1])
    s.vl(x + 2, y - 4, 2, c[2])
    s.vl(x + 3, y - 4, 2, c[1])
    h = 5 if big else 4
    s.rect(x + 1, y - 3 - h, 4, h - 1, c[3])
    s.vl(x + 1, y - 3 - h, h - 1, c[4])
    s.vl(x + 4, y - 3 - h, h - 1, c[2])
    s.put(x, y - 2 - h, c[2])
    s.put(x + 5, y - 2 - h, c[1])


def trophy_case() -> None:
    s = Cv(40, 43)
    box(s, 0, 43, 40, 6, 37, WOOD[3], WOOD[2])
    s.rect(2, 8, 36, 26, INKR[1])
    s.rect(3, 9, 34, 24, lerp_c(TRACK[1], INKR[1], 0.35))  # velvet
    for y in (17, 25, 33):
        s.hl(2, y, 36, SKY[4])
        s.hl(2, y + 1, 36, SKY[2])
    cup(s, 5, 17)
    cup(s, 13, 17, False, STEEL[1:])
    s.rect(22, 10, 9, 6, WHITE)                            # team photograph
    s.rect(23, 11, 7, 3, SKY[4])
    s.hl(23, 14, 7, TILE[2])
    s.disc(6.5, 22.5, 2, 2, ORG[2])                        # a ball with signatures
    s.put(5, 21, ORG[4])
    cup(s, 11, 25)
    s.rect(22, 22, 6, 3, AWN[2])                           # empty stand, one is missing
    s.hl(23, 23, 4, AWN[4])
    cup(s, 30, 25, True)
    s.poly([(4, 27), (12, 27), (4, 32)], RED[3])           # pennant
    s.hl(5, 28, 4, WHITE)
    cup(s, 13, 33, False, ORG)
    s.poly([(24, 27), (30, 27), (29, 31), (27, 33), (25, 31)], TILE[3])
    s.rect(26, 28, 2, 3, AWN[4])
    s.vl(20, 7, 27, WOOD[3])                               # sliding panes
    s.vl(19, 7, 27, WOOD[1])
    for x in (6, 24):
        s.line(x, 32, x + 9, 9, lerp_c(TRACK[1], SKY[5], 0.45))
    s.rect(17, 20, 1, 3, STEEL[5])
    s.rect(2, 36, 36, 5, WOOD[3])                          # plinth
    s.hl(2, 36, 36, WOOD[4])
    s.rect(13, 37, 14, 3, AWN[3])
    s.hl(15, 38, 10, AWN[1])
    add("trophy_case", s)


def draw() -> None:
    for f in (lockers, stash, shelf_metal, server_rack, school, teacher_desk, pc_desk, lecture_row, podium, easel, bust, piano, music_stand,
              office_desk, sofa, armchair, coffee_table, plants, reception, photocopier, trophy_case):
        f()
