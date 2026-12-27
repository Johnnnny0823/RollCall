"""Portraits of the afternoon: the presidents of the clubs, the captain of the yellow team, number seven, the cheerleader
and the voice of the sports day. Colours come from the walking figures, so nobody changes clothes when they start to speak.
"""
from __future__ import annotations

from people_cast import FAIR
from people_sport import NAMED
from people_students import LOOKS
from portraits_cast import AMBER, BLACKISH, BROWN, GREEN, keys, show, zip_line
from portraits_kit import AWN, INKR, PLASTER, RED, WOOD, art, new, spans
from portraits_plate import FIST, PALM, PAPER, PAPER_D, POINT, THUMB, VEE, area, cloth, features, hair, hand, paint, skull, throat, trunk
from px import Img, lerp_c, rgb, shade

OWN = ["#d9a441", "#a9553f", "#f6f2e6", "#efb52c", "#5c4a86", "#f4cf5a", "#50585f", "#9fd0b8", "#6f9f8c", "#2b2f38", "#d8a86a", "#a87440", "#c8384c", "#c23a48", "#f4f0e4", "#e0433f", "#2b2b38", "#f0b428",
       "#8a9a5b", "#6b7a45", "#aebd7a", "#4d5834", "#c9b184", "#9c8460", "#2f2a38", "#3f4a63", "#1c1a24", "#f4efe2", "#17151f"]
PALETTE = {rgb(h) for h in OWN}
TURN = lambda rows: [r[::-1] for r in rows]                 # noqa: E731


def dance_head(mood: str) -> Img:
    """She: a black bob, a checked shirt open over white, big golden rings in her ears. Never stands still."""
    k = keys(LOOKS[25], AMBER, rgb("#5a4a6e"))
    V, N, white = rgb("#d9a441"), rgb("#a9553f"), rgb("#f6f2e6")
    body, head, back, gold = new(), new(), new(), new()
    throat(body, k, 20, 27)
    m = trunk(body, V)
    paint(body, m & area(("p", 17, 36, 31, 36, 30, 48, 18, 48)), white)
    paint(body, m & area(("p", 27, 36, 31, 36, 30, 48, 27, 48)), shade(white, -0.12))
    side = m & ~area(("p", 15, 36, 33, 36, 32, 48, 16, 48))
    for x in (5, 10, 37, 42):
        paint(body, side & area(("p", x, 36, x + 2, 36, x + 2, 48, x, 48)), N)
    for y in (40, 44):
        paint(body, side & area(("p", 0, y, 48, y, 48, y + 1, 0, y + 1)), shade(N, -0.2) if y == 44 else N)
    spans(body, 37, [(20, 27), (21, 26), (22, 25)], k["s"])
    hair(back, k, area(("p", 8, 13, 40, 13, 41.6, 29, 40, 34, 34, 35.4, 14, 35.4, 8, 34, 6.4, 29)), None, [[(10, 18), (9, 33)], [(38, 18), (39, 33)]], gloss=0)
    face, skin = skull(k, "soft", 0)
    head.blit(face, 0, 0)
    hm = area(("e", 7.6, 3, 40.4, 33)) & ~area(("p", 13.4, 48, 13.4, 19, 16, 17.4, 24, 16.8, 32, 17.4, 34.6, 19, 34.6, 48)) | area(("p", 7.4, 15, 14, 15, 13.6, 31, 10, 34, 7, 31), ("p", 34, 15, 40.6, 15, 41, 31, 38, 34, 34.4, 31))
    hair(head, k, hm, skin, [[(24, 4), (17, 9), (15, 17)], [(24, 4), (21, 17)], [(24, 4), (27, 17)], [(24, 4), (32, 9), (33, 17)], [(11, 16), (10, 31)], [(37, 16), (38, 31)]], glow=(24, 18, 16, 15))
    for x in (11, 34):                                    # rings
        art(gold, [".GG.", "G..g", "G..g", ".gg."], {"G": rgb("#efb52c"), "g": shade(rgb("#efb52c"), -0.3)}, x, 28)
    look = {"calm": dict(eyes="lash", brows="soft", mouth="smirk"), "tense": dict(eyes="wide", brows="worry", mouth="talk"),
            "glad": dict(eyes="smile", brows="up", mouth="big", blush=1)}[mood]
    features(head, k, **look)
    layers = [("body", back), ("body", body), ("head", head), ("head", gold)]
    if mood == "glad":                                    # both hands in the air
        layers += [("hand", hand(k, VEE, 0, 24, V, 14)), ("hand", hand(k, TURN(VEE), 39, 27, V, 11))]
    elif mood == "tense":
        layers += [("hand", hand(k, PALM, 1, 31, V, 6))]
    return show(mood, layers, "r", {"calm": (1, 0), "tense": (0, 0), "glad": (1, 0)}[mood])


def go_head(mood: str) -> Img:
    """She: long brown hair parted in the middle, an aubergine shirt, a white stone between two fingers."""
    k = keys(LOOKS[27], BROWN)
    T_ = rgb("#5c4a86")
    body, head, back = new(), new(), new()
    throat(body, k, 20, 27)
    trunk(body, T_, "slim")
    spans(body, 37, [(18, 29), (19, 28), (20, 27), (21, 26), (22, 25)], k["s"])
    for i in range(5):
        body.put(17 + i, 37 + i, shade(T_, -0.3)), body.put(30 - i, 37 + i, shade(T_, -0.3))
    spans(body, 41, [(23, 24), (23, 24)], rgb("#f4cf5a"))
    hair(back, k, area(("p", 9, 13, 39, 13, 41, 30, 41, 47, 32, 47, 16, 47, 7, 47, 7, 30)), None, [[(10, 22), (9, 46)], [(13, 30), (12, 46)], [(38, 22), (39, 46)], [(35, 30), (36, 46)]], gloss=0)
    face, skin = skull(k, "narrow", 0)
    head.blit(face, 0, 0)
    hm = area(("e", 8.6, 3.6, 39.4, 34)) & ~area(("p", 13.6, 48, 13.2, 24, 16, 17, 21, 12, 24, 9.4, 27, 12, 32, 17, 34.8, 24, 34.4, 48)) | area(
        ("p", 8.4, 16, 14, 16, 13.6, 30, 11.6, 42, 8, 43, 7.4, 30), ("p", 34, 16, 39.6, 16, 40.6, 30, 40, 43, 36.4, 42, 34.4, 30))
    hair(head, k, hm, skin, [[(24, 4), (17, 9), (13, 18), (12, 40)], [(24, 4), (31, 9), (35, 18), (36, 40)], [(24, 4), (24, 9)], [(22, 5), (12, 14), (10, 34)], [(26, 5), (36, 14), (38, 34)]], glow=(24, 18, 16, 15))
    look = {"calm": dict(eyes="calm", brows="thin", mouth="line"), "tense": dict(eyes="aside", brows="worry", mouth="down"),
            "glad": dict(eyes="gentle", brows="thin", mouth="curve", blush=2)}[mood]
    features(head, k, **look, nose="long", my=29)
    layers, stone = [("body", back), ("body", body), ("head", head)], new()
    white = ([".WWW.", "WWWWv", "WWWWv", "Wvvvv", ".vvv."], {"W": PAPER, "v": PAPER_D})
    if mood == "tense":                                   # a black one, held too tightly
        layers.append(("hand", hand(k, FIST, 10, 40)))
    else:
        y = 31 if mood == "calm" else 27
        art(stone, *white, 36, y - 4)
        layers += [("thing", stone), ("hand", hand(k, TURN(POINT), 35, y, T_, 47 - y - 10))]
    return show(mood, layers, "l", {"calm": (0, 1), "tense": (-1, 1), "glad": (0, 0)}[mood])


def chess_head(mood: str) -> Img:
    """He: copper hair combed to one side, a grey tracksuit with a mint stripe, never without a round wooden piece."""
    k = keys(LOOKS[24], GREEN)
    T_, mint, md = rgb("#50585f"), rgb("#9fd0b8"), rgb("#6f9f8c")
    body, head = new(), new()
    throat(body, k)
    m = trunk(body, T_)
    spans(body, 35, [(17, 30), (16, 31), (15, 32), (17, 30)], T_)                 # a collar that stands up
    spans(body, 35, [(17, 19), (16, 18), (15, 17)], shade(T_, 0.26))
    spans(body, 35, [(20, 27), (20, 27), (21, 26), (22, 25)], k["s"])
    paint(body, m & area(("p", 0, 42, 48, 42, 48, 44, 0, 44)), mint)
    paint(body, m & area(("p", 38, 42, 48, 42, 48, 44, 38, 44)), md)
    zip_line(body, 24, 39, rgb("#2b2f38"))
    body.put(24, 41, PLASTER[4])
    face, skin = skull(k, "square")
    head.blit(face, 0, 0)
    hm = area(("e", 9.4, 4, 38.6, 32), ("p", 12, 9, 17, 2.4, 30, 1.6, 39, 6, 42.4, 12, 38, 17)) & ~area(
        ("p", 12.6, 40, 12.6, 20, 15, 18.6, 20, 17.6, 27, 14.6, 33.4, 13.4, 35.4, 18, 35.4, 40)) & ~area(("p", 0, 25, 48, 25, 48, 48, 0, 48))
    hair(head, k, hm, skin, [[(14, 9), (24, 5), (36, 7)], [(13, 13), (22, 9), (34, 9)], [(12, 17), (20, 14), (29, 12)], [(36, 8), (37, 15)]], glow=(25, 18, 15, 15))
    look = {"calm": dict(eyes="open", brows="flat", mouth="calm"), "tense": dict(eyes="wide", brows="worry", mouth="wave"),
            "glad": dict(eyes="smile", brows="soft", mouth="grin", blush=1)}[mood]
    features(head, k, **look)
    layers, piece = [("body", body), ("head", head)], new()
    x, y = {"calm": (32, 32), "tense": (8, 34), "glad": (34, 26)}[mood]
    W1, W2 = rgb("#d8a86a"), rgb("#a87440")
    paint(piece, area(("e", x, y, x + 10, y + 10)), W2)
    paint(piece, area(("e", x, y, x + 9.4, y + 9)), W1)
    art(piece, ["..R..", "RRRRR", "R.R.R", "R.R.R", "..R.."], {"R": RED[2]}, x + 2, y + 2)
    layers += [("thing", piece), ("hand", hand(k, FIST if mood == "tense" else TURN(FIST), x + 1, y + 8, T_, max(0, 47 - y - 15)))]
    return show(mood, layers, "r", {"calm": (-1, 0), "tense": (1, 1), "glad": (-2, 0)}[mood])


def runner_head(mood: str) -> Img:
    """She leads the yellow team in a red vest of last year: high ponytail, white band, a whistle that is never far."""
    k = keys(FAIR[14], BROWN)
    A, white = rgb("#c23a48"), rgb("#f4f0e4")
    body, head, tail = new(), new(), new()
    trunk(body, k["S"], "slim")                           # bare shoulders
    throat(body, k, 20, 27)
    vest = area(("p", 12, 36, 17, 36, 19, 41, 28, 41, 30, 36, 35, 36, 36, 41, 38, 48, 9, 48, 11, 41))
    m = area(("p", 6, 36, 41, 36, 43, 48, 4, 48)) & vest
    paint(body, m, A)
    paint(body, m & area(("p", 32, 36, 48, 36, 48, 48, 32, 48)), shade(A, -0.26))
    paint(body, m & area(("p", 0, 36, 14, 36, 13, 48, 0, 48)), shade(A, 0.22))
    body.rect(17, 43, 13, 4, white)
    body.rect(20, 44, 7, 2, INKR[2])
    for i in range(6):                                    # the cord of the whistle
        body.put(18 + i, 36 + i, AWN[3]), body.put(29 - i, 36 + i, AWN[2])
    art(body, ["GGGG", "GgKG", ".GG."], {"G": rgb("#efb52c"), "g": AWN[2], "K": INKR[1]}, 22, 41)
    hair(tail, k, area(("p", 25, 6, 34, 1, 42, 4, 45, 13, 45.4, 25, 42, 33, 39, 26, 39, 16, 34, 9)), None, [[(33, 4), (40, 9), (43, 26)], [(31, 6), (38, 12), (41, 28)]], gloss=0)
    face, skin = skull(k, "narrow")
    head.blit(face, 0, 0)
    hm = area(("e", 10, 4, 38, 31)) & ~area(("p", 13, 40, 13, 20, 15, 15.6, 33, 15.6, 35, 20, 35, 40)) & ~area(("p", 0, 23, 48, 23, 48, 48, 0, 48))
    hair(head, k, hm, skin, [[(33, 6), (22, 8), (14, 13)], [(33, 6), (26, 10), (19, 15)], [(33, 6), (32, 14)]], glow=(24, 17, 14, 14))
    spans(head, 13, [(12, 35), (11, 36), (12, 35)], white)
    spans(head, 13, [(30, 35), (30, 36), (30, 35)], PLASTER[3])
    look = {"calm": dict(eyes="open", brows="flat", mouth="smirk"), "tense": dict(eyes="sharp", brows="frown", mouth="talk"),
            "glad": dict(eyes="smile", brows="up", mouth="big", blush=2)}[mood]
    features(head, k, **look, by=17, ey=21, my=29)
    layers = [("head", tail), ("body", body), ("head", head)]
    if mood == "tense":                                   # over there, now
        layers.append(("hand", hand(k, POINT, 2, 26, None, 12)))
    elif mood == "glad":
        layers.append(("hand", hand(k, TURN(THUMB), 0, 31, None, 8)))
    return show(mood, layers, "r", {"calm": (0, 0), "tense": (1, 0), "glad": (1, -1)}[mood])


def seven(mood: str) -> Img:
    """Number seven: short black hair, a yellow vest and the white bib. Few words."""
    k = keys(NAMED["seven"], BLACKISH, rgb("#5a5ea8"))
    A, white = rgb("#f0b428"), rgb("#f4f0e4")
    body, head = new(), new()
    trunk(body, k["S"])
    throat(body, k)
    m = area(("p", 11, 36, 16, 36, 18, 41, 29, 41, 31, 36, 36, 36, 38, 41, 40, 48, 7, 48, 9, 41))
    paint(body, m, A)
    paint(body, m & area(("p", 33, 36, 48, 36, 48, 48, 33, 48)), shade(A, -0.24))
    paint(body, m & area(("p", 0, 36, 13, 36, 11, 48, 0, 48)), shade(A, 0.26))
    body.rect(15, 42, 18, 5, white)
    body.vl(32, 42, 5, PLASTER[3])
    art(body, ["KKKKK", "...KK", "..KK.", "..KK.", "..KK."], {"K": rgb("#2b2b38")}, 21, 42)
    face, skin = skull(k, "long")
    head.blit(face, 0, 0)
    hm = area(("e", 10, 4.4, 38, 31), ("p", 13, 8, 19, 2.6, 24, 6), ("p", 21, 6, 28, 1.8, 32, 6), ("p", 30, 5, 38, 4, 38, 11), ("p", 35, 9, 42, 12, 37.6, 17)) & ~area(
        ("p", 13, 40, 13, 20, 14.6, 17, 18, 18, 21, 14.6, 25, 17.4, 29, 14, 33, 16, 35, 20, 35, 40)) & ~area(("p", 0, 23, 48, 23, 48, 48, 0, 48))
    hair(head, k, hm, skin, [[(17, 6), (15, 13)], [(23, 5), (21, 13)], [(29, 5), (29, 12)], [(35, 8), (35, 15)]], glow=(24, 18, 14, 14))
    look = {"calm": dict(eyes="narrow", brows="flat", mouth="line"), "tense": dict(eyes="sharp", brows="knit", mouth="grit"),
            "glad": dict(eyes="gentle", brows="soft", mouth="curve", blush=2)}[mood]
    features(head, k, **look, nose="long")
    layers, stick = [("body", body), ("head", head)], new()
    x, y = {"calm": (36, 26), "tense": (38, 20), "glad": (36, 22)}[mood]                # the baton
    stick.rect(x, y, 4, 22, rgb("#e0433f"))
    stick.vl(x, y, 22, shade(rgb("#e0433f"), 0.3)), stick.vl(x + 3, y, 22, shade(rgb("#e0433f"), -0.3))
    stick.rect(x, y + 3, 4, 2, white)
    layers += [("thing", stick), ("hand", hand(k, TURN(FIST), x - 2, y + 11, None, max(0, 47 - y - 18)))]
    return show(mood, layers, "l", {"calm": (-1, 0), "tense": (-2, 0), "glad": (-1, 0)}[mood])


def cheer(mood: str) -> Img:
    """The one with the megaphone: brown hair tied up on one side with a red band, white and red."""
    k = keys(NAMED["cheer"], AMBER)
    white, R = rgb("#f4f0e4"), rgb("#e0433f")
    body, head, tail, tie = new(), new(), new(), new()
    trunk(body, k["S"], "slim")
    throat(body, k, 20, 27)
    m = area(("p", 13, 36, 17, 36, 19, 40, 28, 40, 30, 36, 34, 36, 37, 48, 10, 48))
    paint(body, m, white)
    paint(body, m & area(("p", 31, 36, 48, 36, 48, 48, 31, 48)), PLASTER[3])
    paint(body, m & area(("p", 0, 42.6, 24, 45.6, 48, 42.6, 48, 45.4, 24, 48.4, 0, 45.4)), R)
    for i in range(4):
        body.put(18 + i // 2, 37 + i, R), body.put(29 - i // 2, 37 + i, R)
    hair(tail, k, area(("p", 31, 7, 38, 2, 45, 5, 46, 14, 44.6, 24, 40, 28, 39, 18, 35, 11)), None, [[(37, 5), (43, 12), (43, 23)], [(35, 8), (40, 14), (41, 25)]], gloss=0)
    face, skin = skull(k, "round")
    head.blit(face, 0, 0)
    hm = area(("e", 9, 4, 39, 34)) & ~area(("p", 12.4, 40, 12.4, 21, 14, 18.6, 18, 20, 21, 16.6, 25, 19, 29, 16.6, 33, 19, 35.6, 21, 35.6, 40)) & ~area(("p", 0, 26, 48, 26, 48, 48, 0, 48))
    hair(head, k, hm, skin, [[(33, 7), (22, 8), (14, 15)], [(33, 7), (24, 11), (19, 18)], [(33, 7), (29, 12), (27, 17)], [(33, 7), (34, 15)]], glow=(24, 19, 15, 15))
    art(tie, [".RRR.", "RPRRr", "RRRrr", ".rrr."], {"R": R, "r": shade(R, -0.3), "P": RED[4]}, 31, 6)
    look = {"calm": dict(eyes="lash", brows="soft", mouth="curve"), "tense": dict(eyes="wide", brows="worry", mouth="o"),
            "glad": dict(eyes="smile", brows="up", mouth="big", blush=2)}[mood]
    features(head, k, **look, my=29)
    layers = [("head", tail), ("body", body), ("head", head), ("head", tie)]
    if mood != "tense":
        horn = new()
        x, y = (28, 34) if mood == "calm" else (31, 25)
        for i in range(13):                               # a cone that opens to the right
            h = 2 + i // 3
            horn.vl(x + i, y + 4 - h, 2 * h + 1, R if i > 9 else white)
            horn.put(x + i, y + 4 + h, shade(R, -0.3) if i > 9 else PLASTER[2])
        horn.rect(x - 2, y + 2, 2, 5, INKR[2])
        layers += [("thing", horn), ("hand", hand(k, FIST, x + 1, y + 7, None, max(0, 47 - y - 14)))]
    else:
        layers += [("hand", hand(k, PALM, 0, 30, None, 6))]
    return show(mood, layers, "l", {"calm": (-1, 0), "tense": (1, 1), "glad": (-3, 0)}[mood])


def caller(mood: str) -> Img:
    """The voice of the sports day: bucket hat, a waistcoat full of pockets, a microphone he does not put down."""
    k = keys(FAIR[17], BROWN)
    olive, od, ol = cloth(rgb("#8a9a5b"))
    kh, kd = rgb("#c9b184"), rgb("#9c8460")
    body, head, hat = new(), new(), new()
    throat(body, k)
    m = trunk(body, rgb("#2f2a38"), "broad")
    paint(body, m & area(("p", 8, 36, 18, 36, 20, 48, 7, 48), ("p", 30, 36, 40, 36, 41, 48, 28, 48)), kh)
    paint(body, m & area(("p", 36, 36, 40, 36, 41, 48, 36, 48)), kd)
    for x in (9, 31):
        body.frame(x, 42, 8, 6, kd)
        body.hl(x, 43, 8, kd)
    spans(body, 37, [(19, 28), (20, 27), (22, 25)], k["s"])
    face, skin = skull(k, "wide")
    head.blit(face, 0, 0)
    hm = (area(("e", 9, 8, 39, 36)) & ~area(("p", 12.4, 40, 12.4, 18, 35.6, 18, 35.6, 40)) & ~area(("p", 0, 25, 48, 25, 48, 48, 0, 48)))
    hair(head, k, hm, skin, gloss=0)
    look = {"calm": dict(eyes="open", brows="thick", mouth="curve"), "tense": dict(eyes="wide", brows="worry", mouth="talk"),
            "glad": dict(eyes="smile", brows="up", mouth="big", blush=1)}[mood]
    features(head, k, **look, nose="round")
    for x, y in ((18, 32), (20, 33), (23, 33), (26, 33), (29, 32), (16, 30), (31, 30)):         # not shaved for the festival
        if skin[y, x]:
            head.put(x, y, k["s"])
    spans(hat, 2, [(15, 32), (13, 34), (12, 35), (12, 35), (11, 36), (11, 36), (11, 36)], olive)
    spans(hat, 2, [(29, 32), (30, 34), (31, 35), (31, 35), (31, 36), (31, 36), (31, 36)], od)
    spans(hat, 3, [(15, 20), (14, 18), (13, 16)], ol)
    spans(hat, 9, [(10, 37), (10, 37)], shade(olive, -0.5))
    spans(hat, 11, [(8, 39), (6, 41), (4, 43), (5, 42), (9, 38)], olive)
    spans(hat, 11, [(9, 20), (7, 16)], ol)
    spans(hat, 13, [(30, 43), (26, 42), (12, 38)], od)
    layers, mic = [("body", body), ("head", head), ("head", hat)], new()
    x, y = {"calm": (31, 31), "tense": (30, 30), "glad": (33, 29)}[mood]
    paint(mic, area(("e", x, y, x + 7, y + 7)), INKR[3])
    paint(mic, area(("e", x + 0.6, y + 0.6, x + 5, y + 5)), INKR[4])
    mic.hl(x, y + 6, 7, rgb("#17151f"))
    mic.rect(x + 2, y + 7, 4, 10, rgb("#1c1a24"))
    layers += [("thing", mic), ("hand", hand(k, TURN(FIST), x + 1, y + 9, rgb("#2f2a38"), max(0, 47 - y - 16)))]
    if mood == "tense":
        layers.append(("hand", hand(k, PALM, 0, 31, rgb("#2f2a38"), 6)))
    return show(mood, layers, "l", {"calm": (-1, 0), "tense": (-1, 1), "glad": (-2, 0)}[mood])


CLUB6 = {"dance_head": dance_head, "go_head": go_head, "chess_head": chess_head, "runner_head": runner_head, "seven": seven, "cheer": cheer, "caller": caller}
