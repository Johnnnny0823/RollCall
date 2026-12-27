"""Portraits of 0.5: the friends in the dormitory, the three from the other school and the rest of the house.

Colours come from the tables of the walking figures (people_friends.py, chars.py), so nobody changes clothes when they
start to speak. Every mood changes brows, eyes, mouth, the angle of the head and what the hands do.
"""
from __future__ import annotations

from chars import CAST
from people_friends import CAST5
from portraits_kit import AWN, INKR, PLASTER, RED, SKY, TILE, WOOD, art, hair_key, moved, new, shrug, skin_key, spans, stack, sweat, trimmed
from portraits_plate import (FIST, PALM, PAPER, PAPER_D, POINT, THUMB, VEE, area, cloth, curls, features, flip, hair, hand, off, paint, skull, throat, trunk)
from px import Img, lerp_c, rgb, shade

DROP = {"l": (2, 11, False), "r": (40, 11, True)}


def keys(b, iris, sheen=None) -> dict:
    k = {**hair_key(b, sheen), **skin_key(b)}
    k.update(I=iris[0], i=iris[1], z=lerp_c(k["s"], SKY[2], 0.38))
    return k


BROWN, BLACKISH, GREEN, BLUE, VIOLET, AMBER = ((rgb(a), rgb(b)) for a, b in (("#8a5538", "#b98358"), ("#5d4048", "#8a6660"), ("#3f8a6a", "#7cc49a"), ("#3f76b0", "#7fb8e0"),
                                                                               ("#7a5cae", "#ab92d8"), ("#b5742c", "#e2ab58")))


# picked by hand for these pictures: hair of round heads, cloth the figures have in one tone only, things in the hands
OWN = ["#ee4a3c", "#f7867a", "#b92f34", "#d23c38", "#24222e", "#17151f", "#33313f", "#454354", "#291c25", "#1d141c", "#543a40", "#785458", "#2a2536", "#4b4e60", "#d8503f", "#8c2f36", "#b9ae9d", "#f6f0e2",
       "#e6f7fa", "#f6dfb8", "#e8b48a", "#b9805f", "#e0813a", "#f3a55e", "#7a3a2e", "#3f7fb8", "#7fb4dc", "#2c5a86", "#a23a5a", "#d87a90"]
PALETTE = {rgb(h) for h in OWN} | {c for pair in (BROWN, BLACKISH, GREEN, BLUE, VIOLET, AMBER) for c in pair}


def show(mood: str, layers, drop: str = "l", tilt=(0, 0)) -> Img:
    """layers: (part, image), part "body" shrugs in fright, "head" moves by tilt, "hand" stays."""
    out = []
    for part, im in layers:
        if part == "body" and mood == "tense":
            im = shrug(im)
        if part == "head":
            im = moved(im, *tilt)
        out.append((im, .30 if part == "thing" else .34))
    if mood == "tense" and drop:
        out.append(sweat(*DROP[drop]))
    return trimmed(stack(out))


def zip_line(im: Img, x: int, y0: int, c) -> None:
    im.vl(x, y0, 47 - y0, c)


# --------------------------------------------------------------------------
# The four who walk with Snow
# --------------------------------------------------------------------------
def cen(mood: str) -> Img:
    """Cables and speakers: hair in a knot, big headphones round the neck, denim over a pale shirt."""
    c = CAST["cen"]
    k = keys(c, BLUE, rgb("#5a5ea8"))
    red, denim = c.key["A"], rgb("#3f6fc0")
    body, head, knot, cups = new(), new(), new(), new()
    throat(body, k)
    m = trunk(body, denim)
    spans(body, 37, [(17, 30)] * 3 + [(18, 29)] * 7, rgb("#e3dccb"))
    spans(body, 37, [(28, 30)] * 3 + [(27, 29)] * 7, rgb("#b9ae9d"))
    spans(body, 37, [(20, 27), (21, 26), (22, 25)], k["s"])
    D, d, l = cloth(denim)
    for i in range(9):                                    # collar and edges of the jacket
        body.hl(14 + i // 3, 38 + i, 2, l)
        body.hl(32 - i // 3, 38 + i, 2, d)
    art(body, ["RR..", ".RR.", "RRRR", ".RR.", "..RR"], {"R": red}, 22, 41)
    body.rect(35, 42, 6, 1, l)
    body.rect(36, 43, 4, 4, d)
    cup = [".kqqqq..", "kqQQQQq.", "kQqqqqQq", "kQqRRrqq", "kQqRRrqq", "kQqrrrqq", "kqqqqqqq", ".kqqqqq.", "..kkkk.."]
    pk = {"k": INKR[0], "q": INKR[2], "Q": INKR[4], "R": red, "r": shade(red, -0.35)}
    spans(cups, 32, [[(15, 17), (30, 32)]] * 4, INKR[2])
    art(cups, cup, pk, 9, 34)
    art(cups, [r[::-1] for r in cup], {**pk, "Q": INKR[3]}, 31, 34)
    face, skin = skull(k, "soft")
    head.blit(face, 0, 0)
    knot_m = area(("e", 19, 0.8, 31, 10))
    hair(knot, k, knot_m, None, [[(24, 2), (27, 5), (26, 8)], [(21, 4), (22, 7)]], glow=(25, 6, 7, 6))
    hm = area(("e", 10, 6, 38, 34)) & ~area(("p", 12.6, 40, 12.6, 21, 15, 17, 18, 15, 21, 16.6, 24, 14.6, 28, 16.5, 31, 14.5, 34, 18, 35.4, 21, 35.4, 40)) | area(
        ("p", 11, 18, 14, 18, 13.4, 25, 12, 27), ("p", 34, 18, 37, 18, 36, 27, 34.6, 25))
    hair(head, k, hm, skin, [[(24, 8), (18, 13)], [(26, 8), (31, 13)], [(33, 12), (35, 17)], [(15, 12), (13, 17)]], glow=(24, 20, 15, 15))
    art(knot, ["RRRRRRR", "rrRrrrr"], {"R": red, "r": shade(red, -0.35)}, 21, 8)
    look = {"calm": dict(eyes="calm", brows="flat", one="up", mouth="smirk"), "tense": dict(eyes="wide", brows="frown", mouth="down"),
            "glad": dict(eyes="open", brows="up", mouth="grin", blush=2)}[mood]
    features(head, k, **look, dx=-1)
    layers = [("body", body), ("body", cups), ("head", knot), ("head", head)]
    if mood == "tense":                                   # one cup against the ear
        ear = new()
        art(ear, [r[::-1] for r in cup], {**pk, "Q": INKR[3]}, 34, 18)
        layers += [("hand", ear), ("hand", hand(k, [r[::-1] for r in FIST], 38, 22, denim, 18))]
    if mood == "glad":                                    # thumb up from behind the desk
        layers.append(("hand", hand(k, THUMB, 37, 32, denim, 6)))
    return show(mood, layers, "l", {"calm": (0, 0), "tense": (0, 1), "glad": (-1, 0)}[mood])


def you(mood: str) -> Img:
    """First aid and a joke: brown curls, mint waistcoat over white, the red bag on its strap."""
    c = CAST["you"]
    k = keys(c, BROWN)
    body, head, bag = new(), new(), new()
    throat(body, k)
    m = trunk(body, rgb("#f4f1e6"))
    mint, md, ml = cloth(rgb("#58bd9c"))
    vest = m & area(("p", 9, 36, 39, 36, 39, 48, 9, 48))
    paint(body, vest, mint)
    paint(body, vest & area(("p", 34, 36, 40, 36, 40, 48, 34, 48)), md)
    paint(body, vest & area(("p", 9, 36, 12, 36, 12, 48, 9, 48)), ml)
    spans(body, 37, [(17, 30), (18, 29), (19, 28), (20, 27), (21, 26), (22, 25), (23, 24)], rgb("#f4f1e6"))
    spans(body, 37, [(20, 27), (21, 26), (22, 25)], k["s"])
    for x in (13, 34):
        body.rect(x, 38, 2, 9, rgb("#d8f0c0"))
    for i in range(20):                                   # strap
        body.hl(10 + i, 37 + i // 2, 3, rgb("#8c2f36"))
    red = rgb("#d8503f")
    bag.rect(32, 40, 12, 7, red)
    bag.hl(32, 40, 12, shade(red, 0.3))
    bag.rect(42, 41, 2, 6, shade(red, -0.3))
    bag.rect(36, 41, 2, 6, PAPER)
    bag.rect(34, 43, 6, 2, PAPER)
    face, skin = skull(k, "square")
    head.blit(face, 0, 0)
    hm = area(("e", 8, 2.5, 25, 18), ("e", 17, 1.5, 34, 17), ("e", 25, 3, 40, 19), ("e", 7, 8, 17, 22), ("e", 31.5, 8, 41, 22), ("e", 12, 9, 22, 17.5), ("e", 21, 9, 30, 16.5), ("e", 28, 9, 36, 18)) & ~area(
        ("p", 13, 40, 13, 21, 15, 18.4, 33, 18.4, 35, 21, 35, 40))
    curls(head, k, hm, skin)
    look = {"calm": dict(eyes="open", brows="soft", mouth="curve", blush=1), "tense": dict(eyes="wide", brows="worry", mouth="grit"),
            "glad": dict(eyes="smile", brows="up", mouth="big", blush=2)}[mood]
    features(head, k, **look, nose="wide")
    layers = [("body", body), ("head", head), ("thing", bag)]
    if mood == "tense":                                   # a plaster ready to go
        strip = new()
        art(strip, ["CCCCCCC", "CCwwwCC", "ccccccc"], {"C": rgb("#e8b48a"), "c": rgb("#b9805f"), "w": PAPER}, 4, 33)
        layers += [("hand", strip), ("hand", hand(k, FIST, 5, 35, rgb("#f4f1e6"), 6))]
    if mood == "glad":
        layers.append(("hand", hand(k, VEE, 3, 27, rgb("#f4f1e6"), 9)))
    return show(mood, layers, "l", {"calm": (0, 0), "tense": (1, 0), "glad": (1, -1)}[mood])


def man(mood: str) -> Img:
    """Watermelon: green jacket, red shirt, round cheeks, one lock that never lies down. Rides the cart and hates it."""
    c = CAST["man"]
    k = keys(c, BLACKISH, WOOD[4])
    G, g, gl = cloth(rgb("#4fae52"))
    dark = rgb("#2b6b3c")
    body, head, shirt = new(), new(), new()
    throat(body, k, 18, 29)
    m = trunk(body, G, "broad")
    for x0 in (4, 9, 14, 32, 37, 42):                     # stripes that waver a little, like on the rind
        for y in range(37, 47):
            x = x0 + (1 if (y // 2) % 2 else 0) + (y - 37) // 5 * (1 if x0 > 24 else -1)
            for q in (x, x + 1):
                if m[y, q]:
                    body.put(q, y, dark if x0 < 40 else shade(dark, -0.2))
    red = rgb("#d8433f")
    spans(body, 37, [(17, 30)] * 2 + [(18, 29)] * 8, red)
    spans(body, 37, [(28, 30)] * 2 + [(27, 29)] * 8, shade(red, -0.25))
    spans(body, 37, [(20, 27), (21, 26), (22, 25)], k["s"])
    for i in range(10):
        body.put(16 + (i > 1), 37 + i, gl)
        body.put(31 - (i > 1), 37 + i, g)
    for y in (41, 44):
        body.rect(23, y, 2, 2, rgb("#3a1f2a"))
    face, skin = skull(k, "round", ear_y=21)
    head.blit(face, 0, 0)
    hm = area(("e", 9.5, 4, 38.5, 33)) & ~area(("p", 11.6, 40, 11.6, 22, 13, 17, 16, 15, 19, 16.8, 22, 14, 26, 16.6, 30, 14.2, 33, 16.4, 35.4, 17.5, 36.4, 22, 36.4, 40)) | area(
        ("p", 22, 6, 21, 2.6, 24, 0.8, 28, 1.6, 26, 2.6, 25, 4, 27, 6))
    hair(head, k, hm, skin, [[(23, 5), (20, 11)], [(26, 5), (31, 11)], [(32, 9), (35, 15)]], glow=(24, 19, 15, 15))
    look = {"calm": dict(eyes="soft", brows="thick", mouth="line", blush=2), "tense": dict(eyes="wide", brows="knit", mouth="wave", blush=2),
            "glad": dict(eyes="smile", brows="up", mouth="grin", blush=2)}[mood]
    features(head, k, **look, nose="round")
    layers = [("body", body), ("head", head)]
    if mood == "glad":                                    # both fists up: somebody pushes, off we go
        layers += [("hand", hand(k, FIST, 2, 30, G, 12)), ("hand", hand(k, [r[::-1] for r in FIST], 39, 30, G, 12))]
    if mood == "tense":                                   # a hand on the railing of the cart
        rail = new()
        rail.rect(1, 43, 46, 2, INKR[4])
        rail.hl(1, 45, 46, INKR[2])
        layers += [("thing", rail), ("hand", hand(k, FIST, 9, 39)), ("hand", hand(k, [r[::-1] for r in FIST], 32, 39))]
    return show(mood, layers, "l", {"calm": (0, 0), "tense": (0, 1), "glad": (0, -1)}[mood])


def yang(mood: str) -> Img:
    """Deaf, and the first to see where a crowd is looking. Hair behind the ear, the hearing aid is simply there. The hands speak."""
    c = CAST["yang"]
    k = keys(c, VIOLET)
    V, v, vl = cloth(rgb("#9478c8"))
    body, head, back = new(), new(), new()
    throat(body, k)
    trunk(body, V, "slim")
    cream = rgb("#fbf3df")
    spans(body, 37, [(17, 30)] * 3 + [(18, 29)] * 7, cream)
    spans(body, 37, [(28, 30)] * 3 + [(27, 29)] * 7, rgb("#cbbfae"))
    spans(body, 37, [(20, 27), (21, 26), (22, 25), (23, 24)], k["s"])
    for i in range(10):
        body.put(16 + i // 4, 37 + i, vl)
        body.put(31 - i // 4, 37 + i, v)
        if i % 3 == 1:                                    # knitted edge
            body.put(15 + i // 4, 37 + i, v)
            body.put(32 - i // 4, 37 + i, shade(v, -0.2))
    hair(back, k, area(("e", 9, 6, 39, 34), ("p", 10, 20, 38, 20, 39.5, 31, 37, 36, 32, 37, 16, 37, 11, 35, 9, 30)), None, gloss=0)
    face, skin = skull(k, "narrow", 1)
    head.blit(face, 0, 0)
    hm = area(("e", 9.5, 3.5, 38.5, 32)) & ~area(("p", 9, 40, 9, 22.4, 12, 20, 14, 18, 19, 15, 24, 11.5, 27, 15, 31, 17.6, 34, 20, 34, 40)) | area(
        ("p", 33.5, 15, 38.5, 16, 39, 30, 37, 34, 33, 34.6, 34.4, 28))
    hair(head, k, hm, skin, [[(24, 5), (23, 11)], [(24, 5), (31, 10), (35, 17), (36, 30)], [(20, 6), (14, 12), (11, 18)], [(17, 7), (12, 13)]], glow=(24, 18, 15, 15))
    # the aid sits behind the ear, a clear tube goes over the top into it
    teal = c.key["A"]
    art(head, ["..qqqS..", ".TTSSqS.", "TWTSSSqu", "TTTSttqu", "TTTStssq", "TTtSSssu", ".TtSSsu.", "..tuSu..", "...uu..."],
        {**k, "T": teal, "W": PAPER, "t": k["t"], "q": lerp_c(teal, PAPER, 0.6)}, 8, 18)
    art(head, ["T.", "Tt", "tt", ".t"], {"T": teal, "t": shade(teal, -0.35)}, 9, 22)
    look = {"calm": dict(eyes="aside", brows="flat", mouth="calm"), "tense": dict(eyes="aside", brows="knit", mouth="small"),
            "glad": dict(eyes="soft", brows="up", mouth="curve", blush=2)}[mood]
    features(head, k, **look)
    layers = [("body", back), ("body", body), ("head", head)]
    if mood == "tense":                                   # there, that way
        layers.append(("hand", hand(k, ["....S...SS", ".SSSSSSSSS", "TSSSSuuuu.", "SSuSSSu...", "SSSSuSu...", "uSuSSSu...", ".uSSSu...."], 33, 33, V, 8)))
    if mood == "calm":
        layers.append(("hand", hand(k, [".SSSSSS.", "TSuSuSuS", "SSSSSSSu", ".SSSSSu.", ".SSSSSu."], 20, 41)))
    if mood == "glad":                                    # both hands turn in the air: applause one can see
        layers += [("hand", hand(k, PALM, 1, 26, V, 11)), ("hand", hand(k, [r[::-1] for r in PALM], 36, 26, V, 11))]
    return show(mood, layers, "", {"calm": (0, 0), "tense": (-1, 0), "glad": (0, -1)}[mood])


# --------------------------------------------------------------------------
# Friends in the dormitory
# --------------------------------------------------------------------------
def huang(mood: str) -> Img:
    c = CAST5["huang"]
    k = keys(c, AMBER, AWN[3])
    Y, y_, yl = cloth(c.okey["T"])
    body, head, hood = new(), new(), new()
    throat(body, k)
    m = trunk(body, Y)
    spans(hood, 34, [(14, 33), (12, 35), (11, 36), (11, 36), (13, 34), (15, 32)], y_)
    spans(hood, 34, [(14, 18), (12, 17), (11, 17), (11, 18), (13, 19), (15, 21)], Y)
    paint(body, m & area(("p", 0, 42, 48, 42, 48, 46, 0, 46)), c.okey["C"])
    paint(body, m & area(("p", 40, 42, 48, 42, 48, 46, 40, 46)), c.okey["c"])
    spans(body, 37, [(18, 29), (19, 28), (21, 26), (22, 25)], y_)
    spans(body, 36, [(20, 27), (21, 26), (22, 25)], k["s"])
    for x in (20, 27):
        body.vl(x, 39, 5, c.okey["W"])
        body.put(x, 44, AWN[1])
    face, skin = skull(k, "soft")
    head.blit(face, 0, 0)
    hm = area(("e", 9.5, 4.5, 38.5, 33), ("p", 10, 13, 8.5, 6, 14, 8), ("p", 13, 9, 14, 2, 20, 7), ("p", 18, 7, 21.5, 1, 25, 6), ("p", 24, 6, 29.5, 1.4, 31, 8), ("p", 30, 8, 36, 4, 36, 12), ("p", 35, 12, 40.5, 10, 38, 18)) & ~area(
        ("p", 12.6, 40, 12.6, 22, 14, 16, 16, 19, 19, 14.6, 21, 18.6, 25, 14, 27, 18.4, 30, 14.6, 32, 18.6, 34, 16, 35.4, 22, 35.4, 40))
    hair(head, k, hm, skin, [[(20, 7), (16, 13)], [(24, 6), (22, 14)], [(28, 7), (29, 14)], [(33, 9), (34, 16)], [(13, 10), (12, 18)]], glow=(24, 19, 15, 15))
    look = {"calm": dict(eyes="open", brows="up", mouth="curve"), "tense": dict(eyes="wide", brows="worry", mouth="talk"),
            "glad": dict(eyes="smile", brows="up", mouth="big", blush=2)}[mood]
    features(head, k, **look)
    head.rect(30, 25, 3, 1, k["W"])                       # a small plaster on the cheek
    head.rect(29, 26, 5, 1, rgb("#f6dfb8"))
    layers = [("body", body), ("body", hood), ("head", head)]
    if mood == "glad":
        layers.append(("hand", hand(k, VEE, 38, 26, Y, 10)))
    if mood == "tense":
        layers.append(("hand", hand(k, PALM, 1, 31, Y, 6)))
    return show(mood, layers, "r", {"calm": (0, 0), "tense": (1, 1), "glad": (-1, 0)}[mood])


def sticks(im: Img, k: dict, a, b) -> None:
    """One drumstick from the grip a to the tip b."""
    wood = rgb("#e2b06a")
    im.line(*a, *b, wood)
    im.line(a[0] + 1, a[1], b[0] + 1, b[1], shade(wood, -0.3))
    im.rect(b[0] - (b[0] < a[0]), b[1] - 1, 3, 3, rgb("#fbe3b0"))


def qian(mood: str) -> Img:
    c = CAST5["qian"]
    k = {**keys(c, BROWN), "H": rgb("#38262d"), "h": rgb("#291c25"), "k": rgb("#1d141c"), "N": rgb("#543a40"), "L": rgb("#785458"), "M": rgb("#9a7470")}
    body, head = new(), new()
    throat(body, k)
    trunk(body, c.okey["T"], "slim")
    spans(body, 37, [(18, 29), (19, 28), (21, 26), (22, 25)], c.okey["t"])
    spans(body, 36, [(18, 29), (19, 28), (20, 27), (22, 25)], k["s"])
    cream = c.okey["C"]
    spans(body, 42, [(21, 26), (19, 28), (18, 29), (18, 29), (18, 29)], cream)
    spans(body, 43, [(21, 26), (20, 27), (20, 27), (20, 27)], c.okey["t"])
    face, skin = skull(k, "soft")
    head.blit(face, 0, 0)
    hm = area(("e", 4, 1.5, 44, 33)) & ~area(("p", 13, 40, 13, 20, 15, 16.5, 33, 16.5, 35, 20, 35, 40)) & ~area(("p", 0, 29, 48, 29, 48, 48, 0, 48))
    curls(head, k, hm, skin, True)
    band = rgb("#f4cf5a")
    for x in range(9, 39):
        y = 12 + round(((x - 23.5) / 15) ** 2 * 1.6)
        head.put(x, y, shade(band, 0.35) if 13 < x < 21 else band)
        head.put(x, y + 1, band if x < 33 else shade(band, -0.25))
        head.put(x, y + 2, shade(band, -0.32))
    look = {"calm": dict(eyes="lash", brows="soft", mouth="smirk"), "tense": dict(eyes="sharp", brows="frown", mouth="grit"),
            "glad": dict(eyes="smile", brows="up", mouth="big", blush=2)}[mood]
    features(head, k, **look, nose="wide")
    layers, st = [("body", body), ("head", head)], new()
    if mood == "calm":                                    # sticks over the shoulder
        sticks(st, k, (38, 44), (43, 27))
        layers += [("thing", st), ("hand", hand(k, [r[::-1] for r in FIST], 35, 39))]
    elif mood == "tense":                                 # held crosswise, ready
        sticks(st, k, (12, 44), (30, 33))
        sticks(st, k, (35, 44), (17, 33))
        layers += [("thing", st), ("hand", hand(k, FIST, 8, 40)), ("hand", hand(k, [r[::-1] for r in FIST], 33, 40))]
    else:                                                 # one, two, three, four
        sticks(st, k, (6, 34), (14, 18))
        sticks(st, k, (41, 34), (33, 18))
        st2 = new()
        sticks(st2, k, (5, 34), (2, 19))
        sticks(st2, k, (41, 34), (44, 19))
        layers += [("thing", st2), ("hand", hand(k, FIST, 2, 31, None, 9)), ("hand", hand(k, [r[::-1] for r in FIST], 39, 31, None, 9))]
    return show(mood, layers, "l", {"calm": (-1, 0), "tense": (0, 0), "glad": (0, -1)}[mood])


def wei(mood: str) -> Img:
    c = CAST5["wei"]
    k = keys(c, BLACKISH)
    body, head = new(), new()
    throat(body, k, 19, 28, 31)
    white = c.okey["W"]
    m = trunk(body, white, "plain")
    B, b, bl = cloth(c.okey["T"])
    vest = m & area(("p", 11, 36, 17, 36, 19, 41, 29, 41, 31, 36, 37, 36, 38, 48, 10, 48))
    paint(body, vest, B)
    paint(body, vest & area(("p", 33, 30, 48, 30, 48, 48, 33, 48)), b)
    spans(body, 37, [(17, 30), (18, 29), (19, 28), (20, 27)], white)
    spans(body, 37, [(19, 28), (20, 27), (22, 25)], k["s"])
    art(body, ["WWWW.", "...WW", ".WWW.", "...WW", "WWWW."], {"W": PAPER}, 22, 42)
    face, skin = skull(k, "long", ear_y=20)
    head.blit(face, 0, 0)
    hm = area(("e", 10.5, 2.4, 37.5, 31), ("p", 14, 5, 15, 2.2, 18, 4), ("p", 18, 4, 20, 1, 23, 3), ("p", 23, 3, 26, 1, 28, 3), ("p", 28, 3, 32, 1.6, 33, 6)) & ~area(
        ("p", 13, 40, 13, 18.4, 14.4, 14.4, 17, 13.4, 31, 13.4, 33.6, 14.4, 35, 18.4, 35, 40)) & ~area(("p", 0, 21, 48, 21, 48, 48, 0, 48))
    hair(head, k, hm, skin, [[(18, 4), (17, 9)], [(23, 3), (22, 9)], [(28, 3), (28, 9)], [(32, 6), (33, 11)]], glow=(24, 17, 13.5, 14.5))
    look = {"calm": dict(eyes="calm", brows="thick", mouth="firm"), "tense": dict(eyes="wide", brows="knit", mouth="o"),
            "glad": dict(eyes="smile", brows="up", mouth="grin", blush=1)}[mood]
    features(head, k, **look, nose="long", by=15)
    layers = [("body", body), ("head", head)]
    if mood == "tense":
        layers.append(("hand", hand(k, PALM, 36, 30, None, 7)))
    if mood == "glad":                                    # the ball, spinning
        ball = new()
        paint(ball, area(("e", 34, 13, 46.6, 25.6)), rgb("#e0813a"))
        paint(ball, area(("e", 36, 14.6, 41, 18.6)), rgb("#f3a55e"))
        for p in ([(40, 13), (39, 19), (41, 25)], [(34, 18), (40, 20), (46, 18)]):
            for (xa, ya), (xb, yb) in zip(p, p[1:]):
                ball.line(xa, ya, xb, yb, rgb("#7a3a2e"))
        layers += [("thing", ball), ("hand", hand(k, POINT, 37, 25, None, 12))]
    return show(mood, layers, "l", {"calm": (0, 0), "tense": (-2, 0), "glad": (-3, 0)}[mood])


def frames(im: Img, c, lens, x: int = 12, y: int = 19, w: int = 10, h: int = 8, thick: bool = False, gap: int = 4) -> None:
    """Glasses: two rounded frames, a bridge, a thin glare in each lens."""
    for n in range(2):
        x0 = x + n * (w + gap)
        for i in range(w):
            for j in range(h):
                edge = i in (0, w - 1) or j in (0, h - 1)
                corner = i in (0, w - 1) and j in (0, h - 1)
                if corner:
                    continue
                if edge or (thick and i in (1, w - 2) and j in (1, h - 2)):
                    im.put(x0 + i, y + j, c)
        if thick:
            im.hl(x0, y, w, c)
        for i in range(3):
            im.put(x0 + w - 3 - i // 2 - 1, y + 1 + i, lens)
    im.hl(x + w, y + 3, gap, c)


def su(mood: str) -> Img:
    c = CAST5["su"]
    k = keys(c, GREEN)
    body, head = new(), new()
    throat(body, k)
    m = trunk(body, rgb("#f6f0e2"), "slim")
    C, cd, cl = cloth(c.okey["V"] if "V" in c.okey else c.okey["T"])
    vest = m & area(("p", 12, 36, 36, 36, 37, 48, 11, 48))
    paint(body, vest, C)
    paint(body, vest & area(("p", 32, 30, 48, 30, 48, 48, 32, 48)), cd)
    for y in range(39, 47, 2):                            # knitwear
        for x in range(12 + (y // 2) % 2, 36, 3):
            if vest[y, x]:
                body.put(x, y, cd)
    spans(body, 37, [(17, 30), (17, 30), (18, 29), (19, 28), (20, 27), (21, 26), (22, 25)], PAPER)
    spans(body, 36, [(20, 27), (21, 26), (22, 25), (23, 24)], k["s"])
    for i in range(5):
        body.put(18 + i, 38 + i, PAPER_D)
        body.put(29 - i, 38 + i, PAPER_D)
    face, skin = skull(k, "soft")
    head.blit(face, 0, 0)
    hm = area(("e", 8, 3, 40, 32)) & ~area(("p", 12.6, 40, 12.6, 21, 13.5, 17.6, 24, 18.6, 34.5, 17.6, 35.4, 21, 35.4, 40)) & ~area(("p", 0, 22, 48, 22, 48, 48, 0, 48))
    hair(head, k, hm, skin, [[(24, 4), (18, 10), (16, 17)], [(24, 4), (24, 17)], [(24, 4), (31, 10), (32, 17)], [(14, 9), (11, 18)], [(35, 10), (37, 18)]], glow=(24, 17, 16, 14))
    look = {"calm": dict(eyes="open", brows="none", mouth="small"), "tense": dict(eyes="wide", brows="none", mouth="wave"),
            "glad": dict(eyes="smile", brows="none", mouth="smile", blush=2)}[mood]
    features(head, k, **look)
    frames(head, rgb("#2a2536"), PAPER, thick=True)
    layers = [("body", body), ("head", head)]
    if mood == "tense":                                   # pushes them up
        layers.append(("hand", hand(k, ["SSS....", ".uSSSS.", "..TSSSu", "..SSuuu", "..uSSSu", "..SSuuu", "...SSSu"], 35, 23, rgb("#f6f0e2"), 14)))
    if mood == "glad":                                    # a book against the chest
        bk = new()
        bk.rect(14, 38, 15, 9, rgb("#3f7fb8"))
        bk.hl(14, 38, 15, rgb("#7fb4dc"))
        bk.vl(14, 38, 9, rgb("#2c5a86"))
        bk.rect(18, 41, 8, 3, PAPER)
        layers += [("thing", bk), ("hand", hand(k, [r[::-1] for r in FIST], 27, 40))]
    return show(mood, layers, "l", {"calm": (0, 0), "tense": (0, 1), "glad": (0, 0)}[mood])


def zhan(mood: str) -> Img:
    c = CAST5["zhan"]
    k = keys(c, BLACKISH)
    body, head, tuft = new(), new(), new()
    throat(body, k, 17, 30)
    T, t, tl = cloth(c.okey["T"])
    trunk(body, T, "broad")
    spans(body, 37, [(17, 30), (18, 29), (20, 27), (22, 25)], t)
    spans(body, 36, [(17, 30), (18, 29), (19, 28), (21, 26)], k["s"])
    for x, y in ((9, 43), (10, 44), (35, 42), (36, 43), (37, 44), (14, 45)):      # it has been slept in
        body.put(x, y, t)
    face, skin = skull(k, "wide", ear_y=21)
    head.blit(face, 0, 0)
    tm = area(("p", 21, 9, 17.5, 3.5, 21, 4.5, 21.5, 0.8, 24, 3.6, 27, 0.8, 27, 4.4, 31, 3, 27.6, 9))
    hair(tuft, k, tm, None, [[(23, 4), (23, 8)], [(26, 4), (25, 8)]], gloss=0)
    art(tuft, ["BBBBBBB", "bbbbbbb"], {"B": c.key["A"], "b": c.key["a"]}, 21, 7)
    hm = area(("e", 10, 6.5, 38, 34)) & ~area(("p", 11.6, 40, 11.6, 22, 13, 17.6, 17, 14.6, 24, 13, 31, 14.6, 35, 17.6, 36.4, 22, 36.4, 40))
    hair(head, k, hm, skin, [[(24, 7), (15, 14)], [(24, 7), (20, 12)], [(24, 7), (28, 12)], [(24, 7), (33, 14)]], glow=(24, 20, 14.5, 14.5))
    look = {"calm": dict(eyes="narrow", brows="thick", mouth="line"), "tense": dict(eyes="open", brows="heavy", mouth="down"),
            "glad": dict(eyes="gentle", brows="soft", mouth="curve", blush=2)}[mood]
    features(head, k, **look, nose="round")
    for x, y in ((21, 32), (24, 32), (27, 32), (22, 31), (26, 31)):               # did not shave today
        head.put(x, y, k["s"])
    layers = [("body", body), ("head", tuft), ("head", head)]
    if mood != "tense":                                   # tea in the big enamel mug
        mug = new()
        mug.rect(15, 38, 12, 9, PAPER)
        mug.rect(24, 38, 3, 9, PAPER_D)
        mug.hl(15, 38, 12, SKY[2])
        mug.rect(17, 41, 5, 3, RED[2])
        for y in (31, 34):
            mug.put(19 + (y == 34), y + 1, lerp_c(PAPER, SKY[4], .3))
            mug.put(20 + (y == 34), y, lerp_c(PAPER, SKY[4], .3))
        layers += [("thing", mug), ("hand", hand(k, [r[::-1] for r in FIST], 25, 39)), ("hand", hand(k, FIST, 10, 40))]
    else:                                                 # chin in hand
        layers.append(("hand", hand(k, ["..SSS...", ".TSSSSu.", "TSSSuuuu", "SSSSSSSu", "SSSuuuuu", "uSSSSSu.", ".uSSSSu."], 27, 33, None, 7)))
    return show(mood, layers, "l", {"calm": (0, 0), "tense": (-1, 0), "glad": (0, 0)}[mood])


# --------------------------------------------------------------------------
# Three from another school
# --------------------------------------------------------------------------
def jacket(im: Img, k: dict, c, build: str, open_: bool) -> None:
    o = c.okey
    m = trunk(im, o["K"], build)
    L, l, ll = cloth(o["T"])
    vest = m & area(("p", 10, 36, 38, 36, 39, 48, 9, 48))
    paint(im, vest, L)
    paint(im, vest & area(("p", 9, 36, 12.5, 36, 12, 48, 8, 48)), ll)
    paint(im, vest & area(("p", 35, 36, 40, 36, 40, 48, 35, 48)), l)
    paint(im, vest & area(("p", 0, 43, 48, 43, 48, 46, 0, 46)), o["W"])
    paint(im, vest & area(("p", 35, 43, 48, 43, 48, 46, 35, 46)), o["w"])
    if open_:
        spans(im, 37, [(17, 30)] * 2 + [(18, 29)] * 8, o["D"])
        spans(im, 37, [(19, 28), (20, 27), (22, 25)], k["s"])
        spans(im, 37, [[(15, 17), (30, 32)]] * 3, o["K"])
    else:                                                 # collar up, zip closed
        spans(im, 35, [(16, 31), (15, 32), (15, 32), (15, 32), (16, 31)], o["K"])
        spans(im, 35, [(20, 27), (21, 26), (22, 25)], k["s"])
        spans(im, 35, [(16, 18), (15, 17), (15, 17), (15, 17)], o["D"])
        zip_line(im, 23, 38, PLASTER[3])
        zip_line(im, 24, 38, o["K"])


def liao(mood: str) -> Img:
    c = CAST5["liao"]
    k = keys(c, AMBER)
    body, head = new(), new()
    throat(body, k, 17, 30)
    jacket(body, k, c, "broad", False)
    face, skin = skull(k, "square", ear_y=19)
    head.blit(face, 0, 0)
    hm = area(("p", 11, 20, 11, 9, 13.5, 4.4, 17, 3, 31, 3, 34.5, 4.4, 37, 9, 37, 20)) & ~area(("p", 13, 40, 13, 17, 14, 13.6, 34, 13.6, 35, 17, 35, 40))
    hair(head, k, hm, skin, [[(17, 4), (16, 9)], [(22, 3), (22, 8)], [(27, 3), (27, 8)], [(32, 4), (32, 9)]], glow=(24, 16, 14.5, 13.5))
    look = {"calm": dict(eyes="calm", brows="low", mouth="firm"), "tense": dict(eyes="sharp", brows="knit", mouth="grit"),
            "glad": dict(eyes="calm", brows="thick", one="up", mouth="smirk")}[mood]
    features(head, k, **look, nose="wide", by=15)
    head.vl(17 if mood == "tense" else 16, 15, 3, k["S"])   # a notch in one brow
    layers = [("body", body), ("head", head)]
    if mood == "glad":                                    # a fist to bump
        layers.append(("hand", hand(k, [".SSSSSSS.", "TSuSuSuSu", "SSSSSSSSu", "SSuSuSuSu", "TSSSSSSSu", "SSSSSSuuu", ".uuuuuu.."], 33, 34, c.sleeve, 6)))
    if mood == "tense":
        layers.append(("hand", hand(k, PALM, 1, 30, c.sleeve, 7)))
    return show(mood, layers, "r", {"calm": (0, 0), "tense": (1, 0), "glad": (0, -1)}[mood])


def ke(mood: str) -> Img:
    c = CAST5["ke"]
    k = keys(c, GREEN)
    body, head, back = new(), new(), new()
    throat(body, k)
    jacket(body, k, c, "slim", True)
    hair(back, k, area(("p", 10, 16, 38, 16, 39, 30, 37, 38, 31, 40, 17, 40, 11, 38, 9, 30)), None, [[(12, 26), (13, 37)], [(36, 26), (35, 37)]], gloss=0)
    face, skin = skull(k, "narrow", 0)
    head.blit(face, 0, 0)
    hm = area(("e", 9.5, 3, 38.5, 33)) & ~area(("p", 14, 40, 14, 22, 16, 17, 20, 12.5, 21.5, 11, 23, 15, 27, 18, 31, 19.4, 33.6, 22, 33.6, 40)) | area(
        ("p", 10, 16, 14.6, 16, 14, 30, 12, 35, 9.6, 30), ("p", 33.4, 17, 38, 16, 38.6, 30, 36.4, 35, 33.8, 30))
    hair(head, k, hm, skin, [[(21, 4), (15, 12), (13, 28)], [(21, 4), (29, 11), (35, 20), (36, 32)], [(21, 4), (22, 10)]], glow=(24, 18, 15, 15.5))
    look = {"calm": dict(eyes="soft", brows="flat", mouth="small"), "tense": dict(eyes="calm", brows="frown", mouth="down"),
            "glad": dict(eyes="soft", brows="soft", mouth="curve", blush=1)}[mood]
    features(head, k, **look)
    layers = [("body", back), ("body", body), ("head", head)]
    if mood == "tense":                                   # quiet
        layers.append(("hand", hand(k, POINT, 21, 29, c.sleeve, 9)))
    if mood == "glad":                                    # a small wave
        layers.append(("hand", hand(k, PALM, 36, 29, c.sleeve, 8)))
    return show(mood, layers, "l", {"calm": (0, 0), "tense": (0, 0), "glad": (-1, 0)}[mood])


def niao(mood: str) -> Img:
    c = CAST5["niao"]
    k = keys(c, BROWN, AWN[2])
    body, head = new(), new()
    throat(body, k)
    jacket(body, k, c, "plain", False)
    face, skin = skull(k, "round", 1, 21)
    head.blit(face, 0, 0)
    # everything blows to the right
    hm = area(("e", 9.5, 4, 38, 33), ("p", 26, 4, 36, 3.4, 42, 6, 36, 8), ("p", 32, 7, 43, 9.4, 46.4, 13, 37, 13), ("p", 35, 12, 44, 16, 46, 20.4, 37, 18), ("p", 35, 17, 42, 22, 43, 27, 35.6, 24)) & ~area(
        ("p", 11.6, 40, 11.6, 21, 13, 17, 17, 14.4, 19, 18, 22, 13.6, 25, 17.6, 28, 13.8, 31, 18, 33, 16, 35.6, 22, 35.6, 40))
    hair(head, k, hm, skin, [[(16, 7), (26, 6), (38, 7)], [(18, 11), (30, 9), (42, 12)], [(28, 14), (36, 14), (43, 18)], [(12, 14), (16, 10)]], glow=(23, 19, 15, 15))
    look = {"calm": dict(eyes="open", brows="thick", mouth="cat"), "tense": dict(eyes="wide", brows="knit", mouth="grit"),
            "glad": dict(eyes="smile", brows="up", mouth="big", blush=2)}[mood]
    features(head, k, **look, dx=-1)
    layers = [("body", body), ("head", head)]
    if mood == "glad":
        layers.append(("hand", hand(k, FIST, 2, 27, c.sleeve, 14)))
    if mood == "tense":                                   # sleeves up
        layers += [("hand", hand(k, FIST, 14, 38, None, 2)), ("hand", hand(k, [r[::-1] for r in FIST], 27, 38, None, 2))]
    return show(mood, layers, "l", {"calm": (0, 0), "tense": (0, 0), "glad": (1, -1)}[mood])


# --------------------------------------------------------------------------
# Everybody else in the house
# --------------------------------------------------------------------------
def jiahao(mood: str) -> Img:
    """Hood, mask, two eyes. The eyes have to do all the work."""
    c = CAST5["jiahao"]
    k = keys(c, BLUE)
    T, t, tl = c.okey["T"], c.okey["t"], c.okey["L"]
    body, head, hood = new(), new(), new()
    trunk(body, T, "broad")
    for x, n in ((19, 6), (28, 5)):
        body.vl(x, 40, n, c.okey["l"])
        body.put(x, 40 + n, PLASTER[1])
    spans(body, 37, [(14, 33), (16, 31), (18, 29)], t)
    face, skin = skull(k, "soft", 0)
    head.blit(face, 0, 0)
    fringe = area(("p", 12, 12, 36, 12, 36, 19, 33, 16.6, 30, 20, 27, 16.4, 24, 20, 20, 16.4, 17, 19.6, 15, 17, 12, 20))
    hair(head, k, fringe & skin, skin, gloss=0)
    mask_c, md, ml = rgb("#24222e"), rgb("#17151f"), rgb("#454354")
    mm = skin & area(("p", 11, 25.4, 18, 25.4, 24, 24, 30, 25.4, 37, 25.4, 37, 40, 11, 40))
    paint(head, mm, mask_c)
    paint(head, mm & area(("p", 30, 24, 40, 24, 40, 40, 26, 40)), md)
    for y, a, b in ((28, 15, 22), (31, 17, 22)):          # folds
        head.hl(a, y, b - a, ml)
        head.hl(26, y, 5, rgb("#33313f"))
    paint(head, area(("e", 11, 9, 37, 39)) & ~skin, shade(t, -0.35))      # the inside of the hood
    ring = area(("e", 6, 1.4, 42, 38), ("p", 8, 24, 40, 24, 38, 38, 10, 38)) & ~area(("e", 12, 9.6, 36, 39), ("p", 13.4, 22, 34.6, 22, 33, 40, 15, 40))
    paint(hood, ring, T)
    paint(hood, ring & ~off(ring, 1, 1) & area(("p", 0, 0, 26, 0, 14, 40, 0, 40)), tl)
    paint(hood, ring & area(("p", 33, 0, 48, 0, 48, 48, 33, 48)), t)
    paint(hood, area(("e", 11, 8.4, 37, 39)) & ring, shade(t, -0.25))
    for x, y in ((24, 3), (24, 4), (24, 5), (25, 6)):
        hood.put(x, y, t)
    look = {"calm": dict(eyes="calm", brows="none"), "tense": dict(eyes="wide", brows="none"), "glad": dict(eyes="smile", brows="none")}[mood]
    features(head, k, **look, mouth="none", nose="none", ey=19)
    layers = [("body", body), ("head", head), ("head", hood)]
    if mood == "tense":                                   # not me, the other one
        layers += [("hand", hand(k, PALM, 1, 32, T, 5)), ("hand", hand(k, [r[::-1] for r in PALM], 36, 32, T, 5))]
    if mood == "glad":
        layers.append(("hand", hand(k, THUMB, 37, 31, T, 8)))
    return show(mood, layers, "", {"calm": (0, 0), "tense": (0, 1), "glad": (-1, 0)}[mood])


def manga(mood: str) -> Img:
    c = CAST5["manga"]
    k = keys(c, BLUE)
    o = c.okey
    body, head = new(), new()
    throat(body, k)
    trunk(body, o["V"], "slim")
    spans(body, 37, [(16, 31)] * 3 + [(17, 30)] * 7, o["W"])
    spans(body, 37, [(19, 28), (20, 27), (22, 25)], k["s"])
    art(body, ["..R..R..", "R.RRRR.R", ".RRYYRR.", "RRYYYYRR", ".RRYYRR.", "R.RRRR.R"], {"R": o["R"], "Y": o["Y"]}, 20, 41)
    for i in range(10):
        body.put(15 + i // 5, 37 + i, o["L"])
        body.put(32 - i // 5, 37 + i, o["v"])
    face, skin = skull(k, "narrow")
    head.blit(face, 0, 0)
    hm = area(("e", 9, 5, 39, 33), ("p", 10, 15, 6.4, 10, 13, 9), ("p", 12, 9, 11, 3, 18, 6), ("p", 18, 6, 20, 1, 24, 5), ("p", 24, 5, 30, 1.6, 30, 7), ("p", 30, 7, 37, 4.6, 36, 11), ("p", 36, 11, 42, 12, 38, 17),
              ("p", 9, 17, 6.6, 20, 12, 22), ("p", 37, 17, 41.4, 21, 35, 23)) & ~area(
        ("p", 13, 40, 13, 22, 14, 17, 17, 19.4, 19, 14.6, 23, 19, 25, 15, 28, 18.6, 31, 14.8, 33, 19, 35, 22, 35, 40))
    hair(head, k, hm, skin, [[(18, 7), (15, 13)], [(23, 6), (21, 13)], [(28, 7), (29, 13)], [(33, 9), (35, 16)], [(12, 12), (11, 19)]], glow=(24, 19, 15, 15))
    look = {"calm": dict(eyes="open", brows="none", mouth="small"), "tense": dict(eyes="wide", brows="none", mouth="o", my=29),
            "glad": dict(eyes="open", brows="none", mouth="big", blush=2)}[mood]
    features(head, k, **look)
    lens, ld = rgb("#e6f7fa"), rgb("#a9cdd8")
    for x0 in (12, 26):                                   # thick as the bottom of a bottle
        if mood == "glad":                                # nothing but glare
            head.rect(x0 + 1, 20, 8, 7, lens)
            for i in range(6):
                head.put(x0 + 2 + i, 26 - i, ld)
        else:
            head.vl(x0 + 1, 21, 5, lens)
            head.vl(x0 + 8, 21, 5, ld)
    frames(head, c.key["F"], PAPER, 12, 19, 10, 9, thick=True)
    layers = [("body", body), ("head", head)]
    book = new()
    x, y = {"calm": (14, 38), "tense": (13, 33), "glad": (28, 30)}[mood]
    book.rect(x, y, 14, 47 - y, o["Y"])
    book.hl(x, y, 14, shade(o["Y"], 0.35))
    book.vl(x + 13, y, 47 - y, o["y"])
    book.rect(x + 3, y + 3, 8, 5, o["C"])
    book.hl(x + 4, y + 5, 6, o["R"])
    if mood == "tense":                                   # hides behind it
        layers += [("thing", book), ("hand", hand(k, FIST, 9, 38)), ("hand", hand(k, [r[::-1] for r in FIST], 24, 38))]
    elif mood == "glad":
        layers += [("thing", book), ("hand", hand(k, [r[::-1] for r in FIST], 38, 37, o["V"], 5))]
    else:
        layers += [("thing", book), ("hand", hand(k, FIST, 10, 40))]
    return show(mood, layers, "r", {"calm": (0, 0), "tense": (0, -1), "glad": (-2, 0)}[mood])


def leaflet(im: Img, x: int, y: int, n: int = 1) -> None:
    for i in range(n):
        im.rect(x + i * 2, y - i, 11, 14, PAPER_D if i < n - 1 else PAPER)
    x, y = x + (n - 1) * 2, y - n + 1
    im.vl(x + 10, y, 14, PAPER_D)
    art(im, ["..aa..", ".abba.", "abbbba", "abbbba", ".abba.", "..aa.."], {"a": AWN[2], "b": AWN[4]}, x + 2, y + 1)      # their round sign: a yellow lamp
    im.hl(x + 2, y + 9, 7, PLASTER[1])
    im.hl(x + 2, y + 11, 5, PLASTER[1])


def believer(mood: str) -> Img:
    c = CAST5["believer"]
    k = keys(c, BROWN)
    o = c.okey
    body, head = new(), new()
    throat(body, k, 20, 27)
    trunk(body, o["T"], "slim")
    spans(body, 37, [(19, 28), (20, 27), (21, 26), (22, 25), (23, 24)], o["W"])
    spans(body, 37, [(21, 26), (22, 25)], k["s"])
    for i in range(7):                                    # lapels
        body.hl(15 + i, 37 + i, 4, o["C"])
        body.hl(29 - i, 37 + i, 4, shade(o["C"], -0.12))
        body.put(18 + i, 37 + i, o["b"])
        body.put(29 - i, 37 + i, o["b"])
    zip_line(body, 24, 43, o["b"])
    face, skin = skull(k, "long")
    head.blit(face, 0, 0)
    hm = area(("e", 11, 4, 37, 31)) & ~area(("p", 13, 40, 13, 19, 14, 15.4, 17, 13.6, 21, 14.6, 28, 16.6, 33, 15, 35, 19, 35, 40)) & ~area(("p", 0, 22, 48, 22, 48, 48, 0, 48))
    hair(head, k, hm, skin, [[(17, 5), (16, 12)], [(17, 5), (25, 10), (33, 13)], [(20, 5), (29, 9), (35, 15)]], glow=(25, 17, 13, 13))
    look = {"calm": dict(eyes="wide", brows="soft", mouth="curve"), "tense": dict(eyes="wide", brows="heavy", mouth="talk"),
            "glad": dict(eyes="gentle", brows="soft", mouth="smile", blush=1)}[mood]
    features(head, k, **look, nose="long")
    layers, li = [("body", body), ("head", head)], new()
    if mood == "calm":
        leaflet(li, 27, 34, 2)
        layers += [("thing", li), ("hand", hand(k, FIST, 25, 40, o["T"], 1))]
    elif mood == "tense":
        leaflet(li, 34, 26)
        layers += [("thing", li), ("hand", hand(k, [r[::-1] for r in FIST], 37, 36, o["T"], 5))]
    else:                                                 # hands folded over them
        leaflet(li, 18, 33)
        layers += [("thing", li), ("hand", hand(k, [".SSSSSSSSS.", "TSSuSSuSSuS", "SSuSSuSSuSu", ".uSSuSSuSu."], 18, 42))]
    return show(mood, layers, "l", {"calm": (0, 0), "tense": (-2, 0), "glad": (0, 1)}[mood])


def warden(mood: str) -> Img:
    c = CAST5["warden"]
    k = keys(c, GREEN)
    o = c.okey
    body, head, back = new(), new(), new()
    throat(body, k, 18, 29)
    trunk(body, o["V"], "broad")
    spans(body, 37, [(15, 32), (16, 31), (17, 30), (18, 29), (19, 28), (20, 27), (21, 26), (22, 25), (22, 25), (22, 25)], o["W"])
    spans(body, 37, [(19, 28), (20, 27), (22, 25)], k["s"])
    for i in range(9):
        body.put(14 + i, 37 + i, o["v"])
        body.put(33 - i, 37 + i, o["v"])
    body.rect(23, 44, 2, 2, o["B"])
    hair(back, k, area(("e", 15, 1, 33, 13)), None, [[(18, 4), (24, 7), (30, 4)]], glow=(24, 8, 10, 7))      # bun on top from the front
    face, skin = skull(k, "square", ear_y=21)
    head.blit(face, 0, 0)
    hm = area(("e", 9.5, 5, 38.5, 34)) & ~area(("p", 12.4, 40, 12.4, 22, 14, 17.6, 18, 14.6, 23, 13, 29, 15, 33.6, 18, 35.6, 22, 35.6, 40)) & ~area(("p", 0, 26, 48, 26, 48, 48, 0, 48))
    hair(head, k, hm, skin, [[(23, 6), (15, 13), (12, 19)], [(23, 6), (32, 12), (36, 19)], [(23, 6), (27, 11)]], glow=(24, 19, 15, 15))
    silver = c.key["G"]
    for p in ([(23, 6), (28, 9), (33, 14)], [(23, 7), (28, 10), (33, 15)]):       # one strand has gone white
        for (xa, ya), (xb, yb) in zip(p, p[1:]):
            head.line(xa, ya, xb, yb, silver)
    look = {"calm": dict(eyes="calm", brows="flat", mouth="firm"), "tense": dict(eyes="sharp", brows="knit", mouth="talk"),
            "glad": dict(eyes="gentle", brows="soft", mouth="curve", blush=2)}[mood]
    features(head, k, **look, nose="wide", my=29)
    for x, y in ((17, 28), (16, 29), (30, 28), (31, 29)):
        head.put(x, y, k["s"])
    frames(head, c.key["F"], PAPER, 13, 20, 9, 6)
    gold = c.key["Y"]
    for i in range(12):                                   # the chain of the glasses
        head.put(11 - (i in (3, 4, 5, 6, 7)), 23 + i, gold if i % 2 else shade(gold, -0.3))
        head.put(36 + (i in (3, 4, 5, 6, 7)), 23 + i, gold if i % 2 else shade(gold, -0.3))
    layers = [("body", body), ("head", back), ("head", head)]
    Y, y_ = o["Y"], o["y"]
    ring = ["..yYYy..", ".Y....Y.", ".Y....Y.", ".yY..Yy.", "YY.YY.YY", "Yy.Yy.Yy", "YY.YY..Y", "Y..Yy.YY", "YY.Y...Y"]
    kk = new()
    if mood == "tense":                                   # keys up: out, all of you
        art(kk, ring, {"Y": Y, "y": y_}, 37, 24)
        layers += [("hand", hand(k, [r[::-1] for r in FIST], 37, 19, o["V"], 21)), ("thing", kk)]
    else:
        art(kk, ring, {"Y": Y, "y": y_}, 35, 38)
        layers += [("thing", kk)]
        if mood == "glad":
            layers.append(("hand", hand(k, FIST, 33, 33, o["V"], 1)))
    return show(mood, layers, "l", {"calm": (0, 0), "tense": (-2, 0), "glad": (0, 0)}[mood])


def teacher(mood: str) -> Img:
    c = CAST5["teacher"]
    k = keys(c, BLACKISH)
    k["z"] = rgb("#a8776c")
    o = c.okey
    body, head = new(), new()
    throat(body, k)
    trunk(body, o["T"])
    spans(body, 37, [(16, 31), (17, 30), (18, 29), (19, 28), (20, 27), (21, 26)], o["W"])
    spans(body, 36, [(19, 28), (20, 27), (21, 26), (22, 25)], k["s"])
    for i in range(6):
        body.put(17 + i, 38 + i, o["t"])
        body.put(30 - i, 38 + i, o["t"])
    spans(body, 40, [(23, 26), (23, 26), (24, 26), (24, 27), (24, 27), (25, 28), (25, 28)], o["N"])        # the knot hangs too low
    spans(body, 40, [(26, 26), (26, 26), (26, 26), (27, 27), (27, 27), (28, 28), (28, 28)], o["n"])
    for x, y in ((9, 42), (10, 43), (11, 44), (36, 42), (35, 43), (37, 45)):
        body.put(x, y, o["t"])
    face, skin = skull(k, "narrow")
    head.blit(face, 0, 0)
    hm = area(("e", 10, 4, 38, 32), ("p", 26, 5, 31, 1.6, 31, 7), ("p", 31, 6, 37, 5, 35, 10), ("p", 13, 8, 12, 4.4, 18, 6)) & ~area(
        ("p", 13, 40, 13, 20, 14.4, 16, 18, 13, 20, 17.4, 22, 13.4, 26, 13, 28, 18.6, 30, 14, 33.4, 16, 35, 20, 35, 40)) & ~area(("p", 0, 23, 48, 23, 48, 48, 0, 48))
    hair(head, k, hm, skin, [[(19, 6), (17, 12)], [(25, 5), (24, 12)], [(30, 7), (32, 13)]], glow=(24, 18, 14, 14))
    look = {"calm": dict(eyes="tired", brows="worry", mouth="line"), "tense": dict(eyes="wide", brows="worry", mouth="wave"),
            "glad": dict(eyes="gentle", brows="worry", mouth="curve", blush=1)}[mood]
    features(head, k, **look, nose="long")
    if mood != "calm":
        for x in (15, 28):
            head.hl(x, 26, 5, k["z"])
    for x, y in ((20, 32), (23, 32), (26, 32), (21, 33), (25, 33)):
        head.put(x, y, k["s"])
    layers, fo = [("body", body), ("head", head)], new()
    G, g = o["G"], o["g"]
    x, y = {"calm": (31, 36), "tense": (13, 36), "glad": (31, 34)}[mood]
    fo.rect(x, y, 14, 47 - y, G)
    fo.rect(x + 1, y - 1, 11, 1, o["M"])
    fo.hl(x, y, 14, shade(G, 0.3))
    fo.vl(x + 13, y, 47 - y, g)
    fo.rect(x + 3, y + 3, 7, 4, o["M"])
    fo.hl(x + 4, y + 5, 5, o["m"])
    layers.append(("thing", fo))
    if mood == "tense":
        layers += [("hand", hand(k, FIST, 9, 39)), ("hand", hand(k, [r[::-1] for r in FIST], 25, 39))]
    else:
        layers.append(("hand", hand(k, FIST, 28, 40)))
    if mood == "glad":                                    # everybody is here. Everybody!
        layers.append(("hand", hand(k, [r[::-1] for r in THUMB], 2, 32, o["T"], 7)))
    return show(mood, layers, "l", {"calm": (0, 1), "tense": (0, 0), "glad": (0, 0)}[mood])


def yandere(mood: str) -> Img:
    """So kind. The smile never goes away; in the second picture only the light in the eyes does."""
    c = CAST5["yandere"]
    k = keys(c, (rgb("#a23a5a"), rgb("#d87a90")))
    o = c.okey
    body, head, back, bow = new(), new(), new(), new()
    throat(body, k, 20, 27)
    trunk(body, o["P"], "slim")
    spans(body, 37, [(17, 30), (17, 30), (18, 29), (18, 29), (19, 28), (20, 27), (21, 26), (22, 25), (22, 25), (22, 25)], o["W"])
    spans(body, 37, [(20, 27), (21, 26), (22, 25)], k["s"])
    art(body, ["NN..NN", "NNNNNN", "NNnnNN", ".NnnN.", ".N..N."], {"N": o["N"], "n": shade(o["N"], -0.3)}, 21, 40)
    hair(back, k, area(("p", 8, 14, 40, 14, 41, 30, 40, 47, 31, 47, 17, 47, 8, 47, 7, 30)), None, [[(10, 24), (10, 46)], [(13, 30), (13, 46)], [(37, 24), (37, 46)], [(34, 30), (35, 46)]], gloss=0)
    face, skin = skull(k, "narrow", 0)
    head.blit(face, 0, 0)
    hm = area(("e", 8, 3, 40, 34)) & ~area(("p", 14, 48, 14, 18.4, 34, 18.4, 34, 48)) | area(
        ("p", 8, 16, 14.4, 16, 14.4, 31, 13, 44, 9, 44, 7.4, 30), ("p", 33.6, 16, 40, 16, 40.6, 30, 39, 44, 35, 44, 33.6, 31))
    hair(head, k, hm, skin, [[(24, 4), (18, 10), (17, 17)], [(24, 4), (22, 17)], [(24, 4), (27, 17)], [(24, 4), (31, 10), (31, 17)], [(11, 14), (10, 42)], [(37, 14), (37, 42)], [(14, 19), (13, 40)]], glow=(24, 18, 16, 15))
    art(bow, ["..RR..", ".RRRR.", "RRPRRr", "RRRRrr", ".RRrr.", "..Rr.."], {"R": o["R"], "r": o["r"], "P": RED[4]}, 33, 11)
    look = {"calm": dict(eyes="lash", brows="thin", mouth="curve", blush=2), "tense": dict(eyes="blank", brows="none", mouth="curve"),
            "glad": dict(eyes="gentle", brows="thin", mouth="smile", blush=2)}[mood]
    features(head, k, **look, my=29)
    if mood == "tense":                                   # a shadow over the eyes
        for y in range(18, 21):
            for x in range(14, 34):
                if skin[y, x] and head.get(x, y)[:3] == tuple(k["S"])[:3]:
                    head.put(x, y, k["s"])
    layers = [("body", back), ("body", body), ("head", head), ("head", bow)]
    box = new()
    R, r = o["R"], o["r"]
    x, y = {"calm": (16, 40), "tense": (16, 40), "glad": (15, 35)}[mood]
    box.rect(x, y, 16, 47 - y, R)
    box.rect(x + 13, y, 3, 47 - y, r)
    box.hl(x, y, 15, shade(R, 0.25))
    for i, j in ((2, 2), (6, 4), (10, 2), (3, 6), (11, 6), (7, 8)):
        if y + j < 47:
            box.put(x + i, y + j, PAPER)
    art(box, [".RR.RR..", "RRRRRRR.", ".RRrRRr.", "RR.r.RRr"], {"R": R, "r": r}, x + 4, y - 3)
    layers += [("thing", box), ("hand", hand(k, FIST, x - 4, y + 2, o["P"], 6)), ("hand", hand(k, [r_[::-1] for r_ in FIST], x + 13, y + 2, o["P"], 6))]
    return show("still" if mood == "tense" else mood, layers, "", {"calm": (0, 0), "tense": (0, 1), "glad": (0, -1)}[mood])


def magician(mood: str) -> Img:
    c = CAST5["magician"]
    k = keys(c, VIOLET)
    o = c.okey
    body, head, hat = new(), new(), new()
    throat(body, k, 20, 27)
    m = trunk(body, o["W"], "slim")
    vest = m & area(("p", 12, 36, 36, 36, 37, 48, 11, 48))
    paint(body, vest, o["V"])
    paint(body, vest & area(("p", 32, 30, 48, 30, 48, 48, 32, 48)), o["v"])
    spans(body, 37, [(17, 30), (18, 29), (18, 29), (19, 28), (20, 27), (20, 27), (21, 26), (21, 26), (22, 25), (22, 25)], o["W"])
    for i in range(9):
        body.put(16 + i // 2, 37 + i, o["L"])
        body.put(31 - i // 2, 37 + i, o["v"])
    art(body, ["RR....RR", "RRRrrRRr", "RRRrrRrr", "RR....rr"], {"R": o["R"], "r": o["r"]}, 20, 37)
    for y in (42, 45):
        body.put(24, y, INKR[2])
    face, skin = skull(k, "narrow")
    head.blit(face, 0, 0)
    hm = area(("e", 10, 8, 38, 34)) & ~area(("p", 13, 40, 13, 21, 15, 18, 20, 16, 26, 16, 33, 18, 35, 21, 35, 40)) & ~area(("p", 0, 25, 48, 25, 48, 48, 0, 48))
    hair(head, k, hm, skin, [[(13, 15), (11, 22)], [(35, 15), (36, 22)]], gloss=0)
    felt, fd, fl = o["V"], o["v"], o["L"]
    spans(hat, 1, [(15, 32)] * 9 + [(16, 31)] * 2, felt)
    spans(hat, 1, [(28, 32)] * 9 + [(28, 31)] * 2, fd)
    spans(hat, 2, [(17, 18)] * 7, fl)
    spans(hat, 9, [(15, 32)] * 3, o["R"])
    spans(hat, 9, [(28, 32)] * 3, o["r"])
    spans(hat, 12, [(9, 38), (7, 40), (8, 39), (12, 35)], felt)
    spans(hat, 12, [(11, 22), (9, 16)], fl)
    spans(hat, 13, [(33, 40), (30, 39), (12, 35)], fd)
    look = {"calm": dict(eyes="soft", brows="none", mouth="smirk"), "tense": dict(eyes="wide", brows="none", mouth="wave"),
            "glad": dict(eyes="smile", brows="none", mouth="big", blush=2)}[mood]
    features(head, k, **look, ey=19)
    layers = [("body", body), ("head", head), ("head", hat)]
    fan = new()

    def card(x: int, y: int, mark: str, red: bool, lean: int) -> None:
        for j in range(11):
            q = x + round(lean * (10 - j) / 5)
            fan.hl(q, y + j, 7, PAPER)
            fan.put(q + 6, y + j, PAPER_D)
            fan.put(q - 1, y + j, PAPER_D)
        fan.hl(x + round(lean * 2), y, 7, PLASTER[3])
        art(fan, {"h": ["R.R", "RRR", ".R."], "s": [".R.", "RRR", ".R."]}[mark], {"R": RED[2] if red else INKR[1]}, x + round(lean * 1.5) + 1, y + 2)
    if mood == "tense":                                   # wrong card, and they are falling
        card(3, 34, "h", True, -1)
        card(38, 29, "s", False, 1)
        layers += [("thing", fan), ("hand", hand(k, PALM, 32, 36, o["W"], 1))]
    else:
        x0, y0 = (33, 30) if mood == "calm" else (35, 31)
        card(x0 - 3, y0 + 2, "s", False, -2)
        card(x0 + 1, y0, "h", True, 0)
        card(x0 + 5, y0 + 2, "s", False, 2)
        layers += [("thing", fan), ("hand", hand(k, [r[::-1] for r in FIST], x0 + 1, y0 + 9, o["W"], 7))]
    return show(mood, layers, "", {"calm": (-2, 0), "tense": (0, 0), "glad": (-2, 0)}[mood])


def net_head(mood: str) -> Img:
    """Brown Bear: more hair than face, glasses, a hood round the neck. When he is nervous his ears go red, and all he has is the curling iron."""
    c = CAST5["net_head"]
    k = keys(c, BROWN)
    o = c.okey
    body, head = new(), new()
    trunk(body, o["T"], "broad")
    spans(body, 34, [(14, 33), (11, 36), (10, 37), (12, 35), (15, 32)], o["t"])      # the hood, lying on the shoulders
    spans(body, 34, [(14, 20), (11, 15), (10, 13)], o["T"])
    throat(body, k, 19, 28, 32)
    spans(body, 38, [(18, 29), (20, 27), (22, 25)], o["t"])
    for x, n in ((18, 6), (29, 5)):
        body.vl(x, 39, n, o["C"])
        body.put(x, 39 + n, o["c"])
    face, skin = skull(k, "round", 0)
    head.blit(face, 0, 0)
    hm = area(("e", 4, 5, 20, 21), ("e", 9, 1.4, 25, 15), ("e", 20, 1.2, 36, 15), ("e", 28, 4.4, 44, 20), ("e", 2.4, 13, 14.4, 27), ("e", 33.4, 13, 45.6, 27), ("e", 5, 21, 13.4, 31), ("e", 34.6, 21, 43, 31),
              ("e", 10, 9, 21, 19.4), ("e", 18, 8, 28, 17.6), ("e", 26, 9, 37, 19.8)) & ~area(("p", 13, 40, 12.4, 23, 14, 19.6, 34, 19.6, 35.6, 23, 35, 40))
    curls(head, k, hm, skin)
    red = mood == "tense"
    lobe = {"S": rgb("#ee4a3c"), "T": rgb("#f7867a"), "s": rgb("#b92f34"), "t": rgb("#b92f34"), "u": rgb("#d23c38")} if red else k
    ear = [".SSS", "SSSS", "TSts", "Ssts", "SSss", "SSSs", ".SSs", "..ss"]
    art(head, ear, lobe, 8, 21)
    art(head, [r[::-1] for r in ear], lobe, 36, 21)
    look = {"calm": dict(eyes="soft", brows="none", mouth="small"), "tense": dict(eyes="wide", brows="none", mouth="wave", blush=2),
            "glad": dict(eyes="smile", brows="none", mouth="big", blush=2)}[mood]
    features(head, k, **look, nose="wide", ey=21, my=29)
    for x0 in (12, 26):                                   # a screen is always in front of him
        head.put(x0 + 7, 21, PAPER)
        head.put(x0 + 6, 22, PAPER)
    frames(head, c.key["F"], PAPER, 12, 19, 10, 9, thick=True)
    layers = [("body", body), ("head", head)]
    if mood == "tense":
        iron = new()                                      # tip, barrel with its clamp, grip
        for i in range(30):
            x, y = 35 + i // 5, 43 - i
            grip = i < 11 or i > 27
            iron.hl(x, y, 4, rgb("#33313f") if grip else rgb("#e8b48a"))
            iron.put(x + 3, y, rgb("#17151f") if grip else rgb("#b9805f"))
            if 12 < i < 25:
                iron.put(x, y, rgb("#f6dfb8"))
            elif i < 11:
                iron.put(x, y, rgb("#454354"))
        iron.hl(36, 32, 6, rgb("#17151f"))
        iron.put(38, 34, RED[2])
        layers = [("body", body), ("head", moved(head, -2, 0)), ("thing", iron), ("hand", hand(k, [r[::-1] for r in FIST], 33, 36, o["T"], 4))]
    elif mood == "glad":
        layers.append(("hand", hand(k, THUMB, 38, 32, o["T"], 7)))
    return show(mood, layers, "l", {"calm": (0, 0), "tense": (0, 1), "glad": (0, 0)}[mood])


MATES = {"cen": cen, "you": you, "man": man, "yang": yang}
FRIENDS5 = {"huang": huang, "qian": qian, "wei": wei, "su": su, "zhan": zhan, "liao": liao, "ke": ke, "niao": niao, "jiahao": jiahao, "manga": manga,
            "believer": believer, "warden": warden, "teacher": teacher, "yandere": yandere, "magician": magician, "net_head": net_head}
