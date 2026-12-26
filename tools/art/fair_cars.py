"""Cars with their hazard lights on, the taxi that did not stop, and the extinguisher with its box."""
from __future__ import annotations

from place_kit import AWN, INKR, ORG, PIECES, PLASTER, RED, SKY, STEEL, STONE, TILE, TRACK, WHITE, Cv, add, lerp_c, np, plate, shade

GLASS = SKY[1]


def lit(name: str, base: str, lamps) -> None:
    """The same car, flashing. Only pixels of the car itself change, so that both pictures have one size. (x, y, w, h) each."""
    s = PIECES[base][0].twin()
    for x, y, w, h in lamps:
        for j in range(-1, h + 1):                         # the paint around it catches the light
            for i in range(-2, w + 2):
                if s.at(x + i, y + j)[3] and not s.ink[y + j + s.p, x + i + s.p, 3]:
                    s.put(x + i, y + j, ORG[2] if (i + j) % 2 else ORG[3])
        s.rect(x, y, w, h, AWN[3])
        s.rect(x, y, max(1, w - 1), max(1, h - 1), AWN[4])
        s.put(x, y, WHITE)
    PIECES[name] = (s, *PIECES[base][1:])


def sprayed(name: str, tones) -> None:
    """The saloon seen from behind in another colour. Paint only: glass, lamps, plate and leaves stay as they are."""
    s = PIECES["car_v"][0].twin()
    rgbs = s.a[:, :, :3].astype(np.int32)
    lum = rgbs.sum(2) / 3
    paint = (s.a[:, :, 3] > 0) & (lum > 105) & (np.abs(rgbs[:, :, 0] - rgbs[:, :, 2]) < 52) & (rgbs[:, :, 0] >= rgbs[:, :, 2])
    paint[42 + s.p:49 + s.p, 11 + s.p:23 + s.p] = False    # number plate
    n = len(tones)
    for i, (lo, hi) in enumerate(zip((105, 150, 185, 212, 228, 240), (150, 185, 212, 228, 240, 256))):
        s.a[paint & (lum >= lo) & (lum < hi), :3] = tones[min(i, n - 1)]
    PIECES[name] = (s, *PIECES["car_v"][1:])


def crash() -> None:
    """A taxi with its bonnet folded up against a wall that lost some bricks. Drawn nose to the right, then turned: the wall is on the left."""
    c = AWN[2]
    s = Cv(58, 41)
    s.poly([(2, 20), (5, 17), (10, 6), (14, 3), (34, 3), (42, 15), (46, 17), (48, 32), (2, 32)], c)
    s.poly([(13, 5), (15, 1), (33, 1), (35, 5)], shade(c, 0.35))
    s.hl(15, 1, 18, AWN[4])
    s.poly([(9, 16), (13, 7), (22, 7), (22, 16)], GLASS)
    s.poly([(25, 7), (33, 7), (40, 16), (25, 16)], GLASS)
    s.line(11, 15, 15, 8, SKY[3])
    for x, y in ((29, 8), (27, 12), (31, 15), (37, 14), (35, 9)):          # the screen has cracked from one point
        s.line(33, 12, x, y, SKY[4])
    s.put(33, 12, WHITE)
    s.hl(3, 18, 40, shade(c, 0.45))
    s.hl(3, 25, 42, shade(c, -0.18))
    s.rect(2, 29, 46, 3, shade(c, -0.35))
    s.vl(23, 6, 24, shade(c, -0.35))
    s.hl(26, 20, 4, INKR[2])
    s.rect(9, 20, 11, 5, WHITE)                            # telephone number of the taxi company
    s.hl(10, 22, 9, RED[2])
    s.rect(2, 20, 3, 5, RED[2])
    s.put(2, 20, RED[4])
    s.rect(0, 28, 5, 3, INKR[2])
    for x in (13, 43):
        s.disc(x, 32, 7, 6.6, INKR[1])
        s.clear(x - 7, 33, 14, 7)
    w = Cv(58, 41)
    for x, ry in ((13, 5.4), (43, 4.4)):                   # the front wheel stands askew
        w.disc(x, 33 + (5.4 - ry), 5.4, ry, INKR[1])
        w.disc(x, 33 + (5.4 - ry), 3, ry * 0.55, STEEL[3])
        w.put(x - 1, 32, STEEL[5])
    s.lay(w)
    lamp = Cv(58, 41)                                      # sign on the roof, it slid forward
    lamp.poly([(24, 1), (25, -3), (32, -3), (33, 1)], WHITE)
    lamp.hl(26, -1, 5, RED[2])
    s.lay(lamp)
    b = Cv(58, 41)                                         # the bonnet, up like a tent
    b.poly([(40, 18), (46, 7), (53, 17), (54, 30), (44, 31)], shade(c, -0.12))
    b.poly([(40, 18), (46, 7), (48, 18), (44, 24)], shade(c, 0.22))
    b.line(46, 7, 48, 18, AWN[4])
    b.line(48, 18, 46, 29, shade(c, -0.45))
    b.line(51, 15, 50, 28, shade(c, -0.40))
    b.rect(50, 21, 3, 4, STEEL[4])                         # a lamp without glass
    b.put(51, 22, INKR[1])
    b.line(41, 30, 53, 33, STEEL[2])                       # bumper
    s.lay(b)
    r = Cv(58, 41)
    for x, y, k in ((50, 38, 0), (54, 34, 1), (46, 40, 1), (53, 41, 2), (52, 30, 2), (54, 26, 0)):
        r.rect(x, y - 3, 4, 3, (TRACK[2], TRACK[3], STONE[3])[k])
        r.hl(x, y - 3, 4, (TRACK[3], TRACK[4], STONE[4])[k])
    s.lay(r)
    for x, y in ((39, 40), (42, 39), (36, 39), (31, 40)):  # glass
        s.put(x, y, SKY[5])
    s.a, s.ink = s.a[:, ::-1].copy(), s.ink[:, ::-1].copy()
    add("car_crash", s)
    lit("car_crash_on", "car_crash", ((53, 20, 3, 5), (5, 21, 3, 4)))


def bottle(s: Cv, x: int, y: int, h: int = 17) -> None:
    """An extinguisher standing on row y; x = left edge of its body, which is 7 px wide."""
    s.rect(x, y - h + 5, 7, h - 5, RED[2])
    s.vl(x + 1, y - h + 5, h - 6, RED[3])
    s.vl(x + 2, y - h + 6, h - 9, RED[4])
    s.vl(x + 6, y - h + 6, h - 6, RED[1])
    s.hl(x, y - 1, 7, RED[0])
    s.hl(x + 1, y - h + 4, 5, RED[3])
    s.rect(x + 1, y - h + 9, 5, 4, PLASTER[4])             # label
    s.hl(x + 2, y - h + 10, 3, RED[2])
    s.rect(x + 2, y - h + 2, 3, 2, STEEL[3])               # valve, levers
    s.hl(x + 1, y - h + 1, 6, INKR[2])
    s.hl(x + 1, y - h, 4, STEEL[2])
    s.put(x + 6, y - h + 2, AWN[3])                        # the pin


def extinguisher() -> None:
    for name in ("ext_box", "ext_box_open"):
        s = Cv(14, 19)
        plate(s, 0, 0, 14, 19, RED[2], 0.3, -0.35)
        s.rect(2, 2, 10, 15, INKR[1])
        s.hl(2, 2, 10, INKR[0])
        if name == "ext_box":
            s.rect(5, 6, 5, 10, RED[3])                    # the bottle behind the pane
            s.vl(5, 6, 10, RED[4])
            s.vl(9, 7, 9, RED[1])
            s.rect(6, 9, 3, 3, PLASTER[4])
            s.rect(6, 4, 3, 2, STEEL[4])
            s.line(3, 8, 7, 3, SKY[4])
            s.line(3, 9, 8, 3, SKY[4])
            s.put(11, 10, STEEL[5])
        else:
            s.rect(3, 15, 8, 1, STEEL[2])                  # an empty hook, and the door that hangs open
            s.rect(6, 4, 3, 1, STEEL[3])
            d = Cv(14, 19)
            d.poly([(0, 1), (3, 3), (3, 19), (0, 18)], RED[3])
            d.vl(1, 5, 10, SKY[4])
            s.lay(d)
        add(name, s, kind="wall", up=8)
    s = Cv(12, 18)
    bottle(s, 1, 18)
    s.line(8, 4, 10, 7, INKR[2])                           # hose with its horn
    s.vl(10, 7, 6, INKR[2])
    s.rect(9, 12, 3, 4, INKR[3])
    add("thing_ext", s)
    s = Cv(24, 24)
    bottle(s, 7, 22, 19)
    s.line(14, 5, 17, 9, INKR[2])
    s.line(15, 5, 18, 9, INKR[2])
    s.rect(17, 9, 2, 6, INKR[2])
    s.rect(16, 15, 4, 5, INKR[3])
    s.hl(16, 15, 4, INKR[4])
    add("item_ext", s, 12, 24, "icon")


def draw() -> None:
    lit("car_a_on", "car_a", ((54, 20, 3, 4), (2, 19, 3, 5), (45, 20, 2, 2)))
    lit("car_b_on", "car_b", ((56, 21, 3, 4), (0, 25, 3, 3), (54, 25, 2, 2)))
    lit("car_v_open", "car_v", ((1, 42, 7, 5), (26, 42, 7, 5)))
    sprayed("car_c", (SKY[1], SKY[1], SKY[2], SKY[2], SKY[3], SKY[4]))
    sprayed("car_d", (RED[1], RED[1], TRACK[2], TRACK[2], TRACK[3], TRACK[4]))
    for n in ("car_c", "car_d"):
        lit(n + "_open", n, ((1, 42, 7, 5), (26, 42, 7, 5)))
    crash()
    extinguisher()
