"""Portraits of the people in the scenes: the gate guard, the girl he lets in, three students, A-Zhe,
and the voice behind a door. Same frame, light (from the upper left) and layering as portraits.py.

A mood is more than a mouth: brows, eyes, colour of the cheeks, how the head sits on the shoulders
and what the hands do all change with it.
"""
from __future__ import annotations

from chars import role_char
from portraits_kit import AWN, INKR, ORG, PLASTER, RED, SIZE, SKY, TILE, WOOD, art, hair_key, mirror, moved, new, shrug, skin_key, spans, stack, sweat, trimmed
from px import INK, Img, lerp_c, shade

SHOULDERS = [(14, 33), (9, 38), (7, 40), (5, 42), (4, 43), (3, 44), (3, 44), (2, 45), (2, 45)]


def coat(im: Img, col, cold, light, top: int = 37) -> None:
    """Both shoulders with light on the left one and shadow on the right one."""
    rows = SHOULDERS[:46 - top]
    spans(im, top, rows, col)
    spans(im, top + 1, [(37, 38), (38, 40), (39, 42), (40, 43), (40, 44), (40, 44), (40, 45), (40, 45)][:45 - top], cold)
    spans(im, top + 1, [(9, 13), (7, 11), (5, 8), (4, 6), (3, 4)], light)


def neck(im: Img, k, a: int, b: int, top: int = 30, n: int = 8) -> None:
    """Lit on the left below the jaw, the rest in the shadow of the head."""
    spans(im, top, [(a, b)] * n, k["u"])
    for i in range(n):
        x = a + max(0, (i - 2)) * 2
        if x <= b:
            im.hl(x, top + i, b - x + 1, k["s"])


# --------------------------------------------------------------------------
# Lin-Bo, the guard
# --------------------------------------------------------------------------
GUARD_CAP = [
    # from x 7, y 1
    "............AAAAAAAAAAA...........",
    ".......AAAAAAAAAAAAAAAAAAAAA......",
    "....AAAAAANNNNNNAAAAAAAAAAAAAA....",
    "..AAAANNNNNLLLNNAAAAAAAAAAAAAAAA..",
    ".AAANNNLLLLNNNAAAAAAAAAAAAAAAAAaa.",
    "AAANNNLNNNAAAAAAYYYYYAAAAAAAAAaaaa",
    "AAANNNAAAAAAAAAAYGGGyAAAAAAAAaaaaa",
    ".AAAAAAAAAAAAAAAYGRGyAAAAAAaaaaaa.",
    "..aaAAAAAAAAAAAAYGGyyAAAAaaaaaaa..",
    "...qqqqqqqqqqqqqqYyyqqqqqqqqqqqq..",
    "...qQQQQQQqqqqqqqqyqqqqqqqqqqqqq..",
    "...KKKKKKKKKKKKKKKKKKKKKKKKKKKKK..",
    "..KKkWWWWkkkkkkkkkkkkkkkkkkkkkKK..",
    "...KKkkkkkkkkkkkkkkkkkkkkkkkkKK...",
    ".....KKKKKKKKKKKKKKKKKKKKKKKK.....",
]
GUARD_HEAD = [
    # from x 9, y 14
    "..HHhssssssssssssssssssssshhh.",
    ".HHHhsssssssssssssssssssschhh.".replace("c", "s"),
    ".HNHhuuuuuuuuuuuuuuuuuuuuuhhh.",
    ".HNHhSSSSSSSSSSSSSSSSSSSSuhhh.",
    "SHHhuSSSSSSSSSSSSSSSSSSSSuhhs.",
    "SSuhuSSSSSSSSSSSSSSSSSSSSuhuss",
    "SstuuSSSSSSSSSSSSSSSSSSSSuustu",
    "SstsuSSSSSSSSSSSSSSSSSSSSuustu",
    "SSssuSSSSSSSSSSSSSSSSSSSSuusu.",
    ".SssuSSSSSSSSSSSSSSSSSSSSuuss.",
    "..ssuSSSSSSSSSSSSSSSSSSSSuus..",
    "....uTSSSSSSSSSSSSSSSSSSuuu...",
    "....uTTSSSSSSSSSSSSSSSSSuuu...",
    "....uSTSSSSSSSSSSSSSSSSuuuu...",
    ".....uSSSSSSSSSSSSSSSSSuuu....",
    ".....uuSSSSSSSSSSSSSSSuuus....",
    "......usSSSSSSSSSSSSSuusu.....",
    ".......ussSSSSSSSSSuussu......",
    "........sssuuuuuuussss........",
    "...........ssssssss...........",
]


def guard_body(ch, k, mood: str) -> list:
    o = ch.okey
    T, t, L, V, v = o["T"], o["t"], o["L"], o["V"], o["v"]
    body, straps, radio, hand = new(), new(), new(), new()
    neck(body, k, 18, 29, 31, 7)
    coat(body, T, t, L)
    for x in (16, 32):                                    # button line and pocket flaps
        body.hl(x - 5, 44, 8, t)
    # open collar with the knot of the tie
    spans(body, 37, [(16, 31), (17, 30), (18, 29), (19, 28), (21, 26), (22, 25), (22, 25), (22, 25), (22, 25)], o["W"])
    spans(body, 36, [(18, 29), (19, 28), (20, 27), (21, 26)], k["s"])
    spans(body, 39, [(21, 26), (21, 26), (22, 25), (22, 25), (21, 26), (21, 26), (21, 26)], V)
    spans(body, 39, [(25, 26), (25, 26), (25, 25), (25, 25), (25, 26), (25, 26), (25, 26)], v)
    body.put(22, 40, shade(V, 0.3))
    body.put(22, 43, shade(V, 0.3))
    for x, y in ((16, 38), (17, 39), (18, 40), (19, 41), (31, 38), (30, 39), (29, 40), (28, 41)):
        body.put(x, y, t)
    for x0, w in ((6, 8), (34, 7)):                       # shoulder straps with a silver bar
        straps.rect(x0, 39, w, 3, V)
        straps.hl(x0, 41, w, v)
        straps.vl(x0 + 2, 39, 2, PLASTER[3])
        straps.vl(x0 + 4, 39, 2, PLASTER[3])
    layers = [(body, .34), (straps, .34)]
    if mood == "tense":                                   # the radio is already at his mouth
        radio.rect(33, 27, 7, 13, INKR[1])
        radio.vl(33, 28, 11, INKR[3])
        radio.vl(38, 22, 6, INKR[1])
        radio.put(38, 22, RED[3])
        for y in (29, 31, 33):
            radio.hl(35, y, 4, INKR[3])
        radio.put(35, 36, TILE[4])
        art(hand, ["..SSSSS.", ".TSSSSSu", "TSSuuuus", "SSSSSSSu", "SSSuuuus", "uSSSSSSu", ".SSuuuu.", ".uSSSSu.", ".xxXxx.."], {**k, "x": T, "X": L}, 33, 33)
        layers += [(radio, .30), (hand, .34)]
    elif mood == "glad":                                  # two fingers to the peak of the cap
        art(hand, [
            "TSSSSSS.....",
            ".TSSSSSSS...",
            "..uuSSSSSu..",
            "....TSSSSSu.",
            "...TSuSSSSu.",
            "....uuSSSSu.",
            "......SSSSu.",
            "......TSSSSu",
        ], k, 33, 11)
        spans(hand, 19, [(40, 44)] * 3 + [(41, 45)] * 5, k["S"])      # bare forearm, short sleeve
        spans(hand, 19, [(43, 44)] * 3 + [(44, 45)] * 5, k["u"])
        spans(hand, 19, [(40, 40)] * 2, k["T"])
        arm = new()
        spans(arm, 27, [(38, 45), (38, 45), (37, 45), (37, 45), (36, 45), (36, 45), (35, 45), (35, 45), (34, 45), (34, 45), (34, 45), (34, 45), (34, 45), (34, 45)], T)
        spans(arm, 28, [(43, 45), (42, 45), (42, 45), (41, 45), (41, 45), (41, 45), (41, 45), (41, 45), (41, 45), (41, 45), (41, 45), (41, 45), (41, 45)], t)
        arm.hl(38, 27, 8, L)
        layers = [(hand, .34), (arm, .34)] + layers
        layers.append((hand.crop(0, 0, SIZE, 27), .34))   # the fingers lie over the peak of the cap, the arm behind it
    return layers


def guard(mood: str) -> Img:
    ch = role_char("guard", False)
    k = {**hair_key(ch, PLASTER[4]), **skin_key(ch)}
    A = ch.key["A"]
    cap_k = {"A": A, "a": shade(A, -0.34), "N": shade(A, 0.14), "L": shade(A, 0.34), "q": shade(A, -0.52), "Q": shade(A, -0.2),
             "K": INKR[0], "k": INKR[1], "W": INKR[4], "Y": AWN[2], "G": AWN[4], "y": AWN[1], "R": RED[2]}
    k.update(G=PLASTER[3], g=lerp_c(PLASTER[1], INK, 0.10), I=WOOD[1], i=WOOD[2])
    face, cap = new(), new()
    art(face, GUARD_HEAD, k, 9, 14)
    art(cap, GUARD_CAP, cap_k, 7, 1)
    # what sixty years leave: folds from nose to mouth, the soft line of the jaw
    for x, y in ((18, 26), (17, 27), (17, 28), (16, 29), (29, 26), (30, 27), (30, 28), (31, 29), (18, 31), (29, 31)):
        face.put(x, y, k["s"])
    for x, y in ((17, 28), (30, 28), (13, 21), (13, 23), (33, 21), (33, 23)):
        face.put(x, y, k["t"])
    for x in range(17, 31):                               # a crease across the brow, just below the visor
        if x not in (23, 24):
            face.put(x, 16, k["t"])
    nose = ["..uu", "..us", ".Sus", "TSSu", "TSSs", "usts"]
    if mood == "calm":
        art(face, [".GGGGG.", "GGGgGGg", "g......"], k, 14, 18)
        art(face, ["GGGGG..", "gGGgGG.", "......g"], k, 26, 18)
        art(face, [".ttttt.", "tKKKKK.", ".WKKIWt", "..uuu.t", ".ssss.."], k, 14, 20)
        art(face, ["ttttt..", "KKKKKt.", "WKKIWt.", ".uuu.t.", ".ssss.."], k, 26, 20)
        art(face, nose, k, 21, 21)
        art(face, ["m........m", ".mmmmmmmm.", "...ssss..."], k, 19, 28)
    elif mood == "tense":
        art(face, ["......GG", "...GGGGg", ".GGGGg..", "GGg....."], k, 13, 16)
        art(face, ["GG......", "gGGGG...", "..gGGGG.", ".....gGG"], k, 25, 16)
        art(face, [".KKKKK.", "KWWKKWt", "KWWKKWt", ".wWIWw.", "..sss.."], k, 14, 20)
        art(face, [".KKKKK.", "tWKKWWK", "tWKKWWK", ".wWIWw.", "..sss.."], k, 25, 20)
        art(face, nose, k, 21, 22)
        art(face, ["..nnnnnn..", ".nWvWvWvn.", ".nnRRRRnn.", "s.nnnnnn.s"], {**k, "R": RED[1]}, 19, 28)
    else:
        art(face, [".GGGGGg", "GGg...."], k, 14, 17)
        art(face, ["gGGGGG.", "....gGG"], k, 26, 17)
        art(face, [".......", "..KKK..", ".KsssK.", "tK...Kt", "t......"], k, 13, 20)
        art(face, [".......", "..KKK..", ".KsssK.", "tK...Kt", "......t"], k, 26, 20)
        art(face, nose, k, 21, 21)
        art(face, ["n........n", "nWWWWWWWWn", ".nWWWWWWn.", "..nRRRRn..", "...nnnn..."], {**k, "R": RED[3]}, 19, 27)
        art(face, ["bbbb", "bbb."], k, 14, 25)
        art(face, ["bbbb", ".bbb"], k, 29, 25)
    body = guard_body(ch, k, mood)
    dx, dy = {"calm": (0, 0), "tense": (-1, 1), "glad": (-2, 0)}[mood]
    face, cap = moved(face, dx, dy), moved(cap, dx, dy)
    if mood == "tense":
        body = [(shrug(im) if n < 2 else im, d) for n, (im, d) in enumerate(body)]
        return trimmed(stack(body[:2] + [(face, .34), (cap, .34)] + body[2:] + [sweat(1, 17)]))
    if mood == "glad":
        return trimmed(stack(body[:-1] + [(face, .34), (cap, .34), body[-1]]))
    return trimmed(stack(body + [(face, .34), (cap, .34)]))


# --------------------------------------------------------------------------
# The girl at the gate
# --------------------------------------------------------------------------
GIRL_HAIR = [
    # from x 8, y 3; the locks fall over the shoulders to the lower edge
    "...........HHHHHHHHHH...........",
    "........HHHHHHHHHHHHHHHH........",
    "......HHHHHNNNNNHHHHHHHHHH......",
    "....HHHHNNNLLLLNNHHHHHHHHHHH....",
    "...HHHNNNLLLLNNNHHkHHHHHHHHHH...",
    "..HHHNNLLLNNNHHHHHkHHHHHHHHHHh..",
    "..HHNNLLNNHHHHHHHkhkHHHHHHHHHh..",
    ".HHHNLLNNHHHHHHHkhuhkHHHHHHHHhh.",
    ".HHNNLNHHHHHHHHkhuSuhkHHHHHHHhh.",
    ".HHNNNHHHHHHHHkhuSSSuhkHHHHHHhh.",
    "HHHNNHHHHHHHkkhuSSSSSuhkHHHHHhhh",
    "HHHNHHHHHHkkhhuSSSSSSSuhkHHHHhhh",
    "HHHNHHHHkkhhuuSSSSSSSSSuhkkHHhhh",
    "HHHHHHkkhhuuSSSSSSSSSSSSuhhkHhhh",
    "HHHHHkhhuuSSSSSSSSSSSSSSSuuhkhhh",
    "HHHHkhhuSSSSSSSSSSSSSSSSSSSuhkhh",
    "HHHHkhuSSSSSSSSSSSSSSSSSSSSuhkhh",
    "HHHHkhuSSSSSSSSSSSSSSSSSSSSuhkhh",
    "HHHkHkSSSSSSSSSSSSSSSSSSSSSuhkhh",
    "HHHkHkSSSSSSSSSSSSSSSSSSSSSukhhh",
    "HHHkHkTSSSSSSSSSSSSSSSSSSSSukhhh",
    "HHHkHkTSSSSSSSSSSSSSSSSSSSuukhhh",
    "HHHkHkTTSSSSSSSSSSSSSSSSSSuskhhh",
    "HHHkHHkTSSSSSSSSSSSSSSSSSuuskhhh",
    "HHHkHHkkSSSSSSSSSSSSSSSSSuskkhhh",
    "HHHHkHHk.SSSSSSSSSSSSSSSuuskHhhh",
    "HHHHkHHHk.SSSSSSSSSSSSSuus.kHhhh",
    "HNHHkHHHk...uSSSSSSSSuuu...kHHhh",
    "HNHHHkHHk.....uuSSSuuu.....kHHhh",
    "HNNHHkHHHk.......sss......kHHhhh",
    "HHNHHkHHHk................kHHhhh",
    ".HNHHHkHHk................kHHhhh",
    ".HHHHHkHHHk..............kHHHhh.",
    ".hHHHHkHHHk..............kHHHhh.",
    "..HHHHHkHHk..............kHHhhh.",
    "..hHHHHkHHk.............kHHHhh..",
    "..hHHHHkHHk.............kHHhhh..",
    "...hHHHkHHk.............kHHhh...",
    "...hHHHHkHk.............kHHhh...",
    "....hHHHkHk.............kHhh....",
    "....hHHHkHh.............kHhh....",
    ".....hHHkHh.............khh.....",
    ".....hhHkh..............khh.....",
]
BOW = [
    ".RR...RR.",
    "RPRR.RRPr",
    "RRRRrRRRr",
    ".rRrRrRr.",
    "..rR.Rr..",
    ".RRr.rRr.",
    ".Rr...rr.",
]


def girl(mood: str) -> Img:
    ch = role_char("girl", False)
    o = ch.okey
    k = {**hair_key(ch, WOOD[4]), **skin_key(ch)}
    k.update(R=ch.key["R"], r=ch.key["r"], P=RED[4], I=WOOD[2], i=WOOD[3], z=lerp_c(k["s"], SKY[2], 0.42), j=lerp_c(k["S"], SKY[3], 0.24))
    V, v, VL, W, w = o["V"], o["v"], o["L"], lerp_c(o["W"], PLASTER[4], 0.35), o["w"]
    body, hair, tie, hand = new(), new(), new(), new()
    neck(body, k, 20, 28, 30, 8)
    coat(body, V, v, VL)
    spans(body, 37, [(17, 31), (17, 31), (17, 31), (17, 31), (18, 30), (18, 30), (18, 30), (18, 30), (18, 30)], W)
    spans(body, 37, [(20, 28), (21, 27), (22, 26), (23, 25)], k["u"])
    for x, y in ((19, 38), (20, 39), (21, 40), (22, 41), (29, 38), (28, 39), (27, 40), (26, 41)):
        body.put(x, y, w)
    for y in (43, 45):
        body.put(24, y, w)
    for i, (a, b) in enumerate([(16, 32), (16, 32), (16, 32), (16, 32), (17, 31), (17, 31), (17, 31), (17, 31), (17, 31)]):
        body.put(a, 37 + i, v)                            # knitted edge
        body.put(b, 37 + i, v)
        if i % 2:
            body.put(a - 1, 37 + i, VL)
            body.put(b + 1, 37 + i, v)
    art(hair, GIRL_HAIR, k, 8, 3)
    art(tie, BOW, k, 32, 10)
    face = new()
    lidded = ["ttttttt", "KKKKKKK", ".WKKIWK", ".wKKIw.", "..iii..", ".zzzz.."]
    if mood == "calm":                                    # says she is fine; it does not look like it
        art(face, [".HHHH.", "h....H"], k, 14, 17)
        art(face, [".HHHH.", "H....h"], k, 27, 17)
        art(face, mirror(lidded), k, 14, 19)
        art(face, lidded, k, 26, 19)
        art(face, ["u.", "us"], k, 23, 25)
        art(face, [".mmmmm.", "m.uuu.."], k, 20, 29)
    elif mood == "tense":
        art(face, ["....HH", "..HHh.", "hHh..."], k, 14, 16)
        art(face, ["HH....", ".hHH..", "...hHh"], k, 27, 16)
        art(face, ["KKKKK..", "..KKKKK", "KKKKK..", ".zzzz.."], k, 14, 20)      # eyes screwed up
        art(face, ["..KKKKK", "KKKKK..", "..KKKKK", "..zzzz."], k, 26, 20)
        art(face, ["u.", "us"], k, 23, 25)
        art(face, [".nnnnnn.", "nWvWvWvn", "n.nnnn.n"], k, 20, 28)
    else:
        art(face, ["..HHH.", "HH...H"], k, 14, 16)
        art(face, [".HHH..", "H...HH"], k, 27, 16)
        art(face, ["ttttttt", "KKKKKKK", "KIIKKW.", ".IIKKw.", ".iiii..", "..zzz.."], k, 14, 19)
        art(face, ["ttttttt", "KKKKKKK", ".WKKIIK", ".wKKII.", "..iiii.", "..zzz.."], k, 26, 19)
        art(face, ["u.", "us"], k, 23, 25)
        art(face, ["n......n", ".nWWWWn.", "..nnnn.."], k, 20, 28)
        art(face, ["bbbb", ".bbb"], k, 14, 26)
        art(face, ["bbbb", "bbb."], k, 30, 26)
    hair.blit(face, 0, 0)
    layers = [(body, .34)]
    if mood == "calm":                                    # the head is too heavy for her
        return trimmed(stack(layers + [(moved(hair, -1, 1), .34), (moved(tie, -1, 1), .34)]))
    if mood == "tense":                                   # one hand holds the cardigan shut
        art(hand, [
            "..SSS........",
            ".TSSSSSu.....",
            "TSuSuSuSuVV..",
            "SSuSuSuSsVVVV",
            "SSSSSSSSsVVVV",
            "uSSSSSSusVVVV",
            ".uuuuuu..vvvv",
        ], {**k, "V": V, "v": v}, 17, 38)
        body = shrug(body)
        return trimmed(stack([(body, .34), (moved(hair, 1, 2), .34), (moved(tie, 1, 2), .34), (hand, .34), sweat(2, 12)]))
    return trimmed(stack(layers + [(moved(hair, 1, 0), .34), (moved(tie, 1, 0), .34)]))


# --------------------------------------------------------------------------
# stu_a: short hair, club jacket
# --------------------------------------------------------------------------
STU_A_HEAD = [
    # from x 9, y 3
    "..........HHHHHHHHHH..........",
    "......HHHHHHHHHHHHHHHHH.......",
    "....HHHHHNNNNNNNHHHHHHHHHH....",
    "...HHHNNNLLLLLLNNHHHHHHHHHH...",
    "..HHHNNLLLLNNNHHHHHHHHHHHHHH..",
    ".HHHNNLLNNHHHHHHHHHHHHHHHHHHh.",
    ".HHHNLNNHHHHHHHHHHHHkHHHHHHHh.",
    "HHHNNNHHHHHHHHHHHHHkHHHHHHHHhh",
    "HHHHNHHHHHHHHHHHHHkHHHkHHHHHhh",
    "HHHHHHHHHHHkHHHHHkHHHhkHHHHHhh",
    "HHHHHHHHHkHHHHHkkHHhhuhkHHHHhh",
    "HHHHHHkHHkHHHkkHHhuuSSukHHHHhh",
    "HHHHHkHHkhhkkhhuuSSSSSSukHHHhh",
    "HHHHkHHkhhhuuuuSSSSSSSSSuhkHhh",
    "HHHkhHkhuuuSSSSSSSSSSSSSSuhkhh",
    "HHHkhkhuSSSSSSSSSSSSSSSSSuhkhh",
    "HHHkhkuSSSSSSSSSSSSSSSSSSuhkhh",
    "HHhkkuSSSSSSSSSSSSSSSSSSSuhkhh",
    "HHhkkSSSSSSSSSSSSSSSSSSSSuhkhh",
    "HHhkkSSSSSSSSSSSSSSSSSSSSuhkh.",
    "HHhkkTSSSSSSSSSSSSSSSSSSSukkh.",
    ".HhhkTSSSSSSSSSSSSSSSSSSSukhh.",
    ".HHhkTTSSSSSSSSSSSSSSSSSuukhh.",
    "..HhkkTSSSSSSSSSSSSSSSSSuskh..",
    "..hHhk.SSSSSSSSSSSSSSSSuuskh..",
    "...hh...SSSSSSSSSSSSSSuus.h...",
    ".........SSSSSSSSSSSSuus......",
    "..........uSSSSSSSSSuus.......",
    "............uuSSSSuus.........",
    "..............ssss............",
]


def stu_a(mood: str) -> Img:
    ch = role_char("stu_a", False)
    o = ch.okey
    k = {**hair_key(ch, WOOD[4]), **skin_key(ch)}
    k.update(I=WOOD[2], i=WOOD[3], Y=ch.key["A"], y=AWN[1])
    T, t, L, W, w = o["T"], o["t"], o["L"], o["W"], o["w"]
    body, head, clip, fist = new(), new(), new(), new()
    neck(body, k, 19, 27, 30, 8)
    coat(body, T, t, L)
    spans(body, 37, [(18, 29), (18, 29), (19, 28), (20, 27), (21, 26), (22, 25), (23, 24)], W)      # shirt
    spans(body, 37, [(20, 27), (21, 26), (22, 25)], k["u"])
    for i in range(7):                                    # striped rib collar
        for x, s in ((16 + i, 1), (31 - i, -1)):
            body.put(x, 37 + i, W)
            body.put(x - s, 37 + i, T if i % 2 else W)
            body.put(x - 2 * s, 37 + i, t)
    body.vl(23, 44, 2, INKR[2])
    body.vl(24, 44, 2, AWN[3])
    for x in (6, 7, 9):                                   # sleeve seam
        body.put(x, 45, t)
    art(body, ["YYYYY", "YWYWY", "YYWYY", ".YYY."], {"Y": AWN[2], "W": W}, 33, 41)
    art(head, STU_A_HEAD, k, 9, 3)
    art(clip, ["YYYYY.", ".yYYYY"], k, 29, 13)
    if mood == "calm":
        art(head, ["..HHHH.", "HHh...."], k, 14, 17)
        art(head, [".HHHHh", "....hH"], k, 26, 17)
        art(head, [".KKKKK.", "KKKKKKK", "WWKWKKW", "WWKKKIW", ".WKIIw.", "..iii.."], k, 14, 19)
        art(head, [".KKKKK.", "KKKKKKK", "WKKWKWW", "WKKKIWW", ".wKIIW.", "..iii.."], k, 25, 19)
        art(head, [".u", "us"], k, 21, 25)
        art(head, ["m......", ".mmmmmm", "..uuu.."], k, 19, 28)
        art(head, ["bbb", ".bb"], k, 14, 26)
        art(head, ["bbb", "bb."], k, 30, 26)
    elif mood == "tense":
        art(head, ["HHH....", ".HHHHH.", "...hHHh"], k, 13, 16)
        art(head, ["....HHH", ".HHHHH.", "hHHh..."], k, 25, 16)
        art(head, ["KKKKKK.", "KWWWKKK", "KWWKKWK", ".WWKKW.", ".wWIIw.", "..uuu.."], k, 14, 19)
        art(head, [".KKKKKK", "KKKWWWK", "KWKKWWK", ".WKKWW.", ".wIIWw.", "..uuu.."], k, 25, 19)
        art(head, [".u", "us"], k, 21, 25)
        art(head, [".nnnnnn", "nWWWWWn", "nnRRRnn", ".nnnnn."], {**k, "R": RED[1]}, 18, 27)
    else:
        art(head, ["..HHHH.", ".Hh...h"], k, 14, 16)
        art(head, [".HHHH..", "h...hH."], k, 26, 16)
        art(head, [".......", "..KKKK.", ".KKKKKK", "KK...KK", "K......"], k, 14, 19)
        art(head, [".......", ".KKKK..", "KKKKKK.", "KK...KK", "......K"], k, 25, 19)
        art(head, [".u", "us"], k, 21, 24)
        art(head, ["nnnnnnnnnn", "nWWWWWWWWn", ".nRRRRRRn.", ".nRPPPRn..", "..nnnnn..."], {**k, "R": RED[2], "P": RED[4]}, 17, 26)
        art(head, ["bbb.", "bbbb"], k, 13, 25)
        art(head, [".bbb", "bbbb"], k, 29, 25)
    if mood == "tense":
        return trimmed(stack([(shrug(body), .34), (moved(head, 0, 1), .34), (moved(clip, 0, 1), .34), sweat(40, 11, True)]))
    if mood == "glad":                                    # a fist in the air
        art(fist, ["..SSSSS.", ".TSSSSSu", ".SuSuSuu", ".TSSSSSu", ".SSuuSuu", "..uSSuu.", "..WWWWw.", "..WwWww.", ".LXXXXx.", ".LXXXXx.", ".LXXXXx.",
                   "LXXXXxx.", "LXXXXxx.", "LXXXXxx.", "LXXXXXx.", "LXXXXXxx", "LXXXXXXx", "LXXXXXXX", "LXXXXXXX", "LXXXXXXX", "LXXXXXXX", "LXXXXXXX"],
            {**k, "X": T, "x": t, "L": L, "W": W, "w": w}, 2, 24)
        return trimmed(stack([(body, .34), (moved(head, 2, 0), .34), (moved(clip, 2, 0), .34), (fist, .34)]))
    return trimmed(stack([(body, .34), (head, .34), (clip, .34)]))


# --------------------------------------------------------------------------
# stu_b: the tall one
# --------------------------------------------------------------------------
STU_B_HEAD = [
    # from x 10, y 2
    "........HHHHHHHHHHHH........",
    ".....HHHHHHHHHHHHHHHHHH.....",
    "....HHHNNNNNHHHHNNNHHHHH....",
    "...HHNNLLLLNNHHNLLNNHHHHH...",
    "..HHNNLLLNNHHHHHNNNHHHHHHh..",
    "..HHNLLNNHHHHkHHHHNHHHHHHh..",
    ".HHNNLNHHHHHkhkHHHHHHHHHHhh.",
    ".HHNNHHHHHHkhuhkHHHHHHHHHhh.",
    ".HHNHHHHHHkhuSuhkHHHHHHHHhh.",
    ".HHHHHHHHkhuSSSuhkHHHHHHhhh.",
    ".HHHHHHHkhuSSSSSuhkkHHHHhhh.",
    ".HHHHHkkhuSSSSSSSuhhkkHHhhh.",
    ".HHHkkhhuSSSSSSSSSuuhhkkhhh.",
    ".HHkhhuuSSSSSSSSSSSSuuhhkhh.",
    ".hHkhuSSSSSSSSSSSSSSSSSuhkh.",
    "..hkuSSSSSSSSSSSSSSSSSSSukh.",
    "..hkuSSSSSSSSSSSSSSSSSSSukh.",
    ".SsuSSSSSSSSSSSSSSSSSSSSuss.",
    "SSssSSSSSSSSSSSSSSSSSSSSussu",
    "SstsSSSSSSSSSSSSSSSSSSSSustu",
    "SsssSSSSSSSSSSSSSSSSSSSSussu",
    ".SssTSSSSSSSSSSSSSSSSSSSuss.",
    "..ssTSSSSSSSSSSSSSSSSSSSus..",
    "....TSSSSSSSSSSSSSSSSSSuu...",
    "....TSSSSSSSSSSSSSSSSSSuu...",
    ".....TSSSSSSSSSSSSSSSSuu....",
    ".....SSSSSSSSSSSSSSSSSuu....",
    "......SSSSSSSSSSSSSSSuu.....",
    ".......SSSSSSSSSSSSSuu......",
    "........SSSSSSSSSSSuu.......",
    ".........uuSSSSSSuus........",
    "...........ssssss...........",
]
SQUARES = [
    # from x 12, y 18
    "..FFFFFFFF..FFFFFFFF....",
    "FF........FF........FFFF",
    "..F......F..F......F....",
    "..F......F..F......F....",
    "..F......F..F......F....",
    "..F......F..F......F....",
    "...FFFFFF....FFFFFF.....",
]


def stu_b(mood: str) -> Img:
    ch = role_char("stu_b", False)
    o = ch.okey
    k = {**hair_key(ch, SKY[4]), **skin_key(ch)}
    lens = ch.key["W"]
    k.update(F=shade(ch.key["B"], -0.25), g=lerp_c(k["S"], lens, 0.34), G=lens, I=WOOD[1], i=WOOD[2])
    T, t = o["T"], o["t"]
    white, cold = PLASTER[4], lerp_c(PLASTER[2], SKY[4], 0.25)
    body, head, hand = new(), new(), new()
    neck(body, k, 18, 28, 31, 8)
    coat(body, T, cold, white, 38)
    spans(body, 38, [(16, 31), (17, 30), (19, 28)], t)
    spans(body, 38, [(17, 30), (19, 28)], k["u"])
    art(body, ["NNNNNNNNNN", "N........N", "N.NN.NNN.N"], {"N": lerp_c(o["N"], T, 0.20)}, 19, 43)
    for x, y in ((9, 43), (10, 44), (10, 45), (37, 43), (36, 44), (36, 45)):
        body.put(x, y, t)
    art(head, STU_B_HEAD, k, 10, 2)
    if mood != "glad":
        for x in (15, 25):                                # lenses catch the light
            head.rect(x, 19, 6, 5, k["g"])
    nose = [".uS", ".uS", ".us", "ssu"]
    if mood == "calm":
        art(head, [".HHHHH", "HH...."], k, 14, 15)
        art(head, ["HHHHH.", "....HH"], k, 26, 15)
        art(head, ["KKKKK", "WKKKW", "WKWKW", "WKIKW", ".iii."], k, 15, 19)
        art(head, ["KKKKK", "WKKKW", "WKWKW", "WKIKW", ".iii."], k, 26, 19)
        art(head, nose, k, 21, 23)
        art(head, ["mmmmmmm.", "..uuu..m"], k, 19, 29)
    elif mood == "tense":
        art(head, ["....HHh", ".HHHH..", "Hh....."], k, 13, 13)
        art(head, ["hHH....", "..HHHH.", ".....hH"], k, 26, 13)
        art(head, ["WWWWW", "WWKKW", "WWKKW", "WWWWW", ".www."], k, 15, 19)
        art(head, ["WWWWW", "WKKWW", "WKKWW", "WWWWW", ".www."], k, 26, 19)
        art(head, nose, k, 21, 23)
        art(head, ["..nnnn..", ".nRRRRn.", ".nRRRRn.", "..nnnn.."], {**k, "R": RED[0]}, 19, 28)
    else:
        art(head, ["..HHHH", "HHh..."], k, 14, 14)
        art(head, ["HHHH..", "...hHH"], k, 26, 14)
        for x in (15, 25):
            head.rect(x, 19, 6, 5, k["g"])
            head.rect(x, 19, 2, 2, k["G"])
        art(head, [".KKK.", "KKKKK", "K...K"], k, 15, 20)
        art(head, [".KKK.", "KKKKK", "K...K"], k, 26, 20)
        art(head, nose, k, 21, 23)
        art(head, ["nnnnnnnn", "nWWWWWWn", ".nRRRRn.", "..nnnn.."], {**k, "R": RED[3]}, 19, 28)
        art(head, ["bbb", "bb."], k, 14, 26)
        art(head, ["bbb", ".bb"], k, 29, 26)
    art(head, SQUARES, k, 12, 18)
    if mood == "tense":                                   # draws back from the door
        art(hand, [
            ".....SS....",
            ".SS..SS.SS.",
            ".TS..TS.TS.",
            ".TSu.TSuTSu",
            ".TSu.TSuTSu",
            ".TSSuTSSTSu",
            "..TSSSSSSSu",
            "SSuSSSSSSSu",
            "TSSSSSSuSSu",
            ".uSSSSuSSu.",
            "...SSSSSSu.",
            "...uSSSSu..",
            "...uSSSSu..",
        ], k, 34, 32)
        return trimmed(stack([(shrug(body), .34), (moved(head, -2, 1), .34), (hand, .34), sweat(2, 10)]))
    if mood == "glad":
        art(hand, ["..SS...", "..SS...", ".TSSSS.", "TSSSSSu", "SSSuuuu", "SSSSSSu", "SSSuuuu", ".uSSSu.", ".uSSSu."], k, 36, 34)      # thumb up
        return trimmed(stack([(body, .34), (moved(head, -1, 0), .34), (hand, .34)]))
    return trimmed(stack([(body, .34), (head, .34)]))


# --------------------------------------------------------------------------
# stu_c: braid and hoodie
# --------------------------------------------------------------------------
STU_C_HEAD = [
    # from x 10, y 4
    ".........HHHHHHHHHH.........",
    "......HHHHHHHHHHHHHHHH......",
    "....HHHHNNNNHHHHHNNHHHHH....",
    "...HHHNNLLLNNHHHNLLNHHHHH...",
    "..HHHNLLLNNHHHkHHNNLNHHHHh..",
    "..HHNLLNNHHHHkhkHHHNNHHHHh..",
    ".HHNNLNHHHHHkhuhkHHHHHHHHhh.",
    ".HHNNHHHHHkkhuSuhkkHHHHHHhh.",
    ".HHNHHHHkkhhuSSSuhhkkHHHHhh.",
    ".HHHHHkkhhuuSSSSSuuhhkkHHhh.",
    ".HHHkkhhuuSSSSSSSSSuuhhkHhh.",
    ".HHkhhuuSSSSSSSSSSSSSuuhkhh.",
    ".HHkhuSSSSSSSSSSSSSSSSSuhkh.",
    ".HkhuSSSSSSSSSSSSSSSSSSSuhh.",
    ".HkhSSSSSSSSSSSSSSSSSSSSuhh.",
    ".hkuSSSSSSSSSSSSSSSSSSSSukh.",
    ".hkuSSSSSSSSSSSSSSSSSSSSukh.",
    "..SsSSSSSSSSSSSSSSSSSSSSuss.",
    ".SSsSSSSSSSSSSSSSSSSSSSSussu",
    ".SssSSSSSSSSSSSSSSSSSSSSusu.",
    "..SsTSSSSSSSSSSSSSSSSSSSus..",
    "...sTSSSSSSSSSSSSSSSSSuu....",
    "....TTSSSSSSSSSSSSSSSSuu....",
    ".....TSSSSSSSSSSSSSSSuu.....",
    "......SSSSSSSSSSSSSSuu......",
    ".......SSSSSSSSSSSSuu.......",
    ".........uSSSSSSSuuu........",
    "...........ssssss...........",
]
PLAIT = [
    # from x 30, y 24
    "....HHHh.",
    "...HHNHHh",
    "..HHNLHkh",
    "..HNLHkHh",
    ".kHHHkHNh",
    ".HkkkHNLh",
    "HNHHkHNHh",
    "HLNHHkHkh",
    "HNLNHHkHh",
    "kHNHHkHNh",
    ".kkkkHNLh",
    ".HNHkHNHh",
    "HNLNHkHkh",
    "HLNHHHkh.",
    "kHHHHkHh.",
    ".kkkkHNh.",
    ".QQQQQq..",
    ".QPPQQq..",
    ".HNHHHh..",
    ".HNHkHh..",
    "..HHkh...",
    "...kh....",
]


def stu_c(mood: str) -> Img:
    ch = role_char("stu_c", False)
    o = ch.okey
    k = {**hair_key(ch, WOOD[4]), **skin_key(ch)}
    k.update(I=TILE[1], i=TILE[2], Q=ch.key["A"], q=shade(ch.key["A"], -0.35), P=TILE[5])
    T, t, L, W = o["T"], o["t"], o["L"], o["W"]
    deep = shade(t, -0.35)
    body, hood, head, braid, hands = new(), new(), new(), new(), new()
    neck(body, k, 20, 27, 30, 8)
    coat(body, T, t, L)
    # the hood lies like a thick collar around the neck
    spans(hood, 34, [[(12, 16), (31, 35)], [(11, 18), (29, 36)], [(11, 19), (28, 36)], [(12, 21), (26, 35)], [(13, 34)], [(15, 32)], [(17, 30)], [(20, 27)]], T)
    spans(hood, 34, [(12, 15), (11, 14), (11, 14), (12, 15), (13, 16)], L)
    spans(hood, 35, [(34, 36), (33, 36), (31, 35), (29, 34), (27, 32), (25, 30), (24, 27)], t)
    spans(hood, 36, [(18, 19), (19, 21)], deep)
    spans(hood, 36, [(28, 29), (26, 28)], deep)
    for x in (20, 27):                                    # draw strings
        body.vl(x, 40, 5, W)
        body.put(x, 45, k["q"])
    art(head, STU_C_HEAD, k, 10, 4)
    art(braid, PLAIT, k, 32, 24)
    big = [".KKKKK.", "KKKKKKK", "KWWKKKK", "KWWKKKW", "WKKKIIW", ".KIIII.", "..iii.."]
    for x, y in ((17, 25), (19, 26), (15, 26), (29, 25), (31, 26), (28, 27)):
        head.put(x, y, k["s"])                            # freckles
    if mood == "calm":
        art(head, ["...HHH", ".HHh..", "h....."], k, 15, 17)
        art(head, ["HHH...", "..hHH.", ".....h"], k, 27, 17)
        art(head, big, k, 15, 18)
        art(head, big, k, 26, 18)
        art(head, ["us"], k, 22, 26)
        art(head, ["m....m", ".mmmm."], k, 20, 28)
        art(head, ["bbb"], k, 14, 27)
        art(head, ["bbb"], k, 30, 27)
    elif mood == "tense":
        art(head, ["....HH", "..HHH.", "HHh..."], k, 14, 15)
        art(head, ["HH....", ".HHH..", "...hHH"], k, 28, 15)
        art(head, [".KKKKK.", "KWWWWWK", "WWKKKWW", "WWKWKWW", "WWKKKWW", ".WWWWW.", "SKyyyS."], {**k, "y": SKY[4]}, 14, 18)
        art(head, [".KKKKK.", "KWWWWWK", "WWKKKWW", "WWKWKWW", "WWKKKWW", ".WWWWW.", ".SyyyKS"], {**k, "y": SKY[4]}, 26, 18)
        art(head, ["us"], k, 22, 26)
        art(head, ["bbb"], k, 14, 27)
        art(head, ["bbb"], k, 30, 27)
        art(head, ["DD", "Dd", ".d"], {"D": SKY[5], "d": SKY[4]}, 31, 25)          # a tear
    else:
        art(head, ["..HHH.", ".H...h"], k, 15, 16)
        art(head, [".HHH..", "h...H."], k, 27, 16)
        art(head, [".......", "..KKK..", ".KKKKK.", "KKi.iKK", "K.....K"], k, 15, 19)
        art(head, [".......", "..KKK..", ".KKKKK.", "KKi.iKK", "K.....K"], k, 26, 19)
        art(head, ["us"], k, 22, 25)
        art(head, ["nnnnnnnn", "nWWWWWWn", ".nRRRRn.", "..nnnn.."], {**k, "R": RED[3]}, 19, 27)
        art(head, ["bbbb", "bbb."], k, 13, 25)
        art(head, ["bbbb", ".bbb"], k, 31, 25)
    if mood == "tense":                                   # both sleeves pulled up in front of the mouth
        art(hands, [".SSSSS..SSSSS.", "TSuSuSuTSuSuSu", "SSSSSSsSSSSSSs", "LLXXXXxLXXXXXx", "LXXXXXxLXXXXXx", "LXXXXXxXXXXXXx", "LXXXXxXXXXXXXx", "LXXXXxXXXXXXx."],
            {**k, "X": T, "x": t, "L": L}, 16, 31)
        return trimmed(stack([(shrug(shrug(body)), .34), (moved(hood, 0, -1), .34), (moved(head, 0, 2), .34), (moved(braid, 0, 1), .34), (hands, .34)]))
    if mood == "glad":
        return trimmed(stack([(body, .34), (hood, .34), (moved(head, -1, -1), .34), (braid, .34)]))
    return trimmed(stack([(body, .34), (hood, .34), (head, .34), (braid, .34)]))


# --------------------------------------------------------------------------
# A-Zhe
# --------------------------------------------------------------------------
ZHE_HEAD = [
    # from x 8, y 2
    ".........HH...HHH....H..........",
    "......H.HHHHHHHHHHH.HHH.........",
    ".....HHHHHHHHHHHHHHHHHHHH.H.....",
    "....HHHHHNNNNNHHHHHHHHHHHHHH....",
    "..HHHHHNNLLLNNNHHHHHHHHHHHHHH...",
    ".HHHHHNNLLNNHHHHHHHHkHHHHHHHHh..",
    "...HHNNLNNHHHHHkHHHHHkHHHHHHHhh.",
    "..HHHNNNHHHHHHkHHHHHHkHHHHHHHHh.",
    ".HHHHNHHHHkHHHkHHHkHHkHHHkHHHHhh",
    "HHHHHHHHHkHHHHkHHHkHHhkHHHkHHHhh",
    ".HHHHHHHkHHHkhkHHkhHHhhkHHkHHhh.",
    "..HHHHHkHHkhuhkHkhhHkuhkHHkHHhh.",
    ".HHHHHkHHHkhuSuhkhuuhkuSuhkkHHhh",
    "..hHHHkHHhkuSSSuhhuSuhuSSSuhkhh.",
    "...hHHkHhkuSSSSSuuSSSuSSSSSuhkh.",
    "...hHhkhhkSSSSSSSSSSSSSSSSSuhkh.",
    "...hhhkhkuSSSSSSSSSSSSSSSSSSukh.",
    "....hhkkuSSSSSSSSSSSSSSSSSSSukh.",
    "....SskuSSSSSSSSSSSSSSSSSSSSuss.",
    "...SSssuSSSSSSSSSSSSSSSSSSSSussu",
    "...SstsSSSSSSSSSSSSSSSSSSSSSustu",
    "...SsssSSSSSSSSSSSSSSSSSSSSSussu",
    "....SssTSSSSSSSSSSSSSSSSSSSSuss.",
    ".....ssTSSSSSSSSSSSSSSSSSSSuus..",
    ".......TSSSSSSSSSSSSSSSSSSSuu...",
    "........SSSSSSSSSSSSSSSSSSuu....",
    "........vSSSSSSSSSSSSSSSSvu.....",
    ".........vvSSSSSSSSSSSSvvu......",
    "..........vvvSSSSSSSSvvvu.......",
    "...........vvvvvvvvvvvvu........",
    ".............ssssssss...........",
]
HEAVY = [
    # from x 13, y 18
    "FFFFFFFFFF.FFFFFFFFFFF.",
    "FFFFFFFFFFFFFFFFFFFFFFF",
    ".FF......FFF......FF...",
    ".FF......F.F......FF...",
    ".FF......F.F......FF...",
    ".FF......F.F......FF...",
    "..FFFFFFF...FFFFFFF....",
]


def zhe(mood: str) -> Img:
    ch = role_char("zhe", False)
    o = ch.okey
    k = {**hair_key(ch, SKY[4]), **skin_key(ch)}
    lens = ch.key["W"]
    k.update(F=INKR[1], g=lerp_c(k["S"], lens, 0.40), G=lens, v=lerp_c(lerp_c(k["S"], k["s"], 0.55), INKR[3], 0.30), z=lerp_c(k["s"], SKY[2], 0.38), I=WOOD[1], i=WOOD[2])
    V, v, W = o["V"], o["v"], o["W"]
    line, light = shade(v, -0.3), shade(V, 0.30)
    body, card, head, hand = new(), new(), new(), new()
    neck(body, k, 20, 28, 31, 7)
    for j, (a, b) in enumerate(SHOULDERS):                # checked cotton: wide bands both ways, a pale thread between them
        for x in range(a, b + 1):
            across, down = (x + 40) % 7, (j + 1) % 6
            c = line if across < 2 and down < 2 else v if across < 2 or down < 2 else light if across == 4 or down == 3 else V
            body.put(x, 37 + j, c)
    spans(body, 37, [(18, 30), (18, 30), (19, 29), (19, 29), (20, 28), (20, 28), (20, 28), (20, 28), (20, 28)], INKR[2])
    spans(body, 37, [(20, 28), (21, 27), (22, 26)], k["u"])
    for i, (x0, x1) in enumerate(((14, 18), (14, 18), (15, 18), (16, 19), (17, 19))):      # collar points
        body.hl(x0, 37 + i, x1 - x0 + 1, light)
        body.hl(48 - x1, 37 + i, x1 - x0 + 1, V)
    for i in range(6):                                    # lanyard
        body.hl(18 + i // 2 * 1, 37 + i, 2, SKY[3])
        body.hl(29 - i // 2 * 1, 37 + i, 2, SKY[2])
    card.rect(20, 41, 9, 5, PLASTER[4])
    card.hl(20, 41, 9, TILE[2])
    card.rect(21, 43, 3, 3, k["S"])
    card.hl(21, 43, 3, k["H"])
    card.hl(25, 43, 3, INKR[4])
    card.hl(25, 45, 2, RED[2])
    art(head, ZHE_HEAD, k, 8, 2)
    if mood != "tense":
        for x in (16, 25):
            head.rect(x, 20, 6, 4, k["g"])
    nose = [".uS", ".us", "ssu"]
    if mood == "calm":                                    # has not slept since the day before yesterday
        art(head, ["HHHHHH", "h....."], k, 15, 16)
        art(head, ["HHHHHH", ".....h"], k, 26, 16)
        art(head, ["ttttt", "KKKKK", "WKKIW", ".wKw."], k, 16, 20)
        art(head, ["ttttt", "KKKKK", "WKKIW", ".wKw."], k, 26, 20)
        art(head, ["zzzzz", ".zzz."], k, 16, 25)
        art(head, ["zzzzz", ".zzz."], k, 26, 25)
        art(head, nose, k, 22, 24)
        art(head, ["mmmmmmm", "..uuu.."], k, 20, 29)
    elif mood == "tense":
        art(head, ["....HH", "..HHH.", "HHh..."], k, 14, 15)
        art(head, ["HH....", ".HHH..", "...hHH"], k, 27, 15)
        art(head, ["WWWWWW", "WWKKWW", "WWKKWW", "wWWWWw"], k, 16, 20)
        art(head, ["WWWWWW", "WWKKWW", "WWKKWW", "wWWWWw"], k, 25, 20)
        art(head, [".zzz."], k, 16, 25)
        art(head, [".zzz."], k, 26, 25)
        art(head, nose, k, 22, 24)
        art(head, ["..nnnn.", ".nRRRRn", ".nnnnnn"], {**k, "R": RED[0]}, 20, 28)
    else:
        art(head, [".HHHHH", "Hh...."], k, 15, 15)
        art(head, ["HHHHH.", "....hH"], k, 26, 15)
        art(head, [".....", ".KKK.", "KKKKK", "K...K"], k, 16, 20)
        art(head, [".....", ".KKK.", "KKKKK", "K...K"], k, 26, 20)
        art(head, [".zzz."], k, 16, 25)
        art(head, [".zzz."], k, 26, 25)
        art(head, nose, k, 22, 24)
        art(head, [".......n", "n.....nn", ".nWWWWn.", "..nnnn.."], k, 20, 27)
        art(head, ["bbb"], k, 15, 27)
        art(head, ["bbb"], k, 29, 27)
    art(head, HEAVY, k, 13, 18)
    if mood == "tense":                                   # a finger to the lips
        art(hand, ["..SS...", "..SS...", "..Su...", "..SS...", ".TSSSS.", "TSSSuSu", "SSuSSSu", "SSSSuSu", "uSuSSSu", ".uSSSu.", ".jVVVj.", "jVlVVv.", "jVlVVv."],
            {**k, "V": V, "v": v, "j": line, "l": light}, 25, 28)
        return trimmed(stack([(shrug(body), .34), (shrug(card), .34), (moved(head, 1, 1), .34), (hand, .34), sweat(2, 14)]))
    if mood == "glad":                                    # scratches the back of his head
        arm = new()
        spans(arm, 17, [(41, 44), (40, 45), (40, 45), (40, 45), (40, 45), (40, 45), (40, 45), (40, 45), (40, 45), (39, 45), (39, 45), (39, 45), (38, 45), (38, 45), (37, 45), (37, 45), (36, 45), (36, 45), (36, 45), (36, 45), (36, 45), (36, 45)], V)
        for y in range(17, 39):
            for x in range(36, 46):
                if arm.a[y, x, 3]:
                    across, down = (x + 40) % 7, (y - 36) % 6
                    arm.put(x, y, line if across < 2 and down < 2 else v if across < 2 or down < 2 or x > 43 else V)
        art(hand, [".SSSS.", "SSSSSu", "TSuSuu", "SSSSSu", "SSSSuu", ".uuuu."], k, 38, 12)
        return trimmed(stack([(arm, .34), (body, .34), (card, .34), (hand, .34), (moved(head, -1, 0), .34)]))
    return trimmed(stack([(body, .34), (card, .34), (moved(head, 0, 1), .34)]))


# --------------------------------------------------------------------------
# A voice: nobody to be seen, only a door and the light under it
# --------------------------------------------------------------------------
def voice(mood: str) -> Img:
    im = new()
    wall, wall_d = lerp_c(INKR[1], SKY[1], 0.35), lerp_c(INKR[0], SKY[0], 0.45)
    frame, frame_l = lerp_c(INKR[3], SKY[1], 0.35), lerp_c(INKR[4], SKY[3], 0.25)
    leaf, leaf_d, leaf_l = lerp_c(TILE[0], INKR[1], 0.45), lerp_c(TILE[0], INKR[0], 0.65), lerp_c(TILE[1], INKR[2], 0.45)
    im.rect(1, 1, 46, 46, wall)
    for y in range(4, 38, 6):                             # tiled wall, almost dark
        im.hl(1, y, 46, wall_d)
    im.rect(8, 2, 32, 38, frame)
    im.hl(8, 2, 32, frame_l)
    im.vl(8, 2, 38, frame_l)
    im.rect(11, 5, 26, 35, leaf)
    im.vl(11, 5, 35, leaf_d)
    im.hl(11, 5, 26, leaf_d)
    im.vl(36, 5, 35, leaf_l)
    im.rect(15, 9, 18, 10, wall_d)                        # pane with paper stuck on the inside
    im.frame(15, 9, 18, 10, leaf_d)
    im.rect(16, 10, 16, 8, lerp_c(INKR[1], SKY[1], 0.6))
    im.frame(15, 23, 18, 12, leaf_d)
    im.hl(16, 34, 17, leaf_l)
    im.vl(32, 24, 11, leaf_l)
    im.rect(31, 21, 4, 2, PLASTER[1])                     # handle
    im.hl(31, 22, 4, INKR[2])
    im.put(33, 24, INKR[0])
    glow, core, spill = {"calm": (AWN[1], AWN[3], 0.34), "tense": (WOOD[0], WOOD[2], 0.20), "glad": (AWN[2], AWN[4], 0.52)}[mood]
    im.rect(1, 40, 46, 7, wall_d)
    im.hl(11, 39, 26, glow)
    im.hl(11, 40, 26, core)
    for j in range(6):                                    # the light runs out over the floor in steps
        a = spill * (1 - j / 6.5)
        im.hl(max(1, 11 - j * 2), 41 + j, min(46, 26 + j * 4), lerp_c(wall_d, glow, a))
    if mood == "calm":                                    # somebody stands well back from the door
        im.rect(21, 39, 6, 1, lerp_c(glow, INK, 0.45))
    elif mood == "tense":                                 # two feet right behind it, the light nearly gone
        for x in (16, 26):
            im.rect(x, 39, 6, 2, INKR[0])
            for j in range(6):
                im.hl(x - j // 2, 41 + j, 6 + j, wall_d)
        im.hl(33, 40, 4, AWN[1])
    else:                                                 # the paper glows, the key has been turned
        im.rect(16, 10, 16, 8, lerp_c(AWN[1], INKR[1], 0.42))
        im.rect(17, 11, 14, 6, lerp_c(AWN[2], INKR[1], 0.30))
        im.vl(24, 10, 8, lerp_c(AWN[1], INKR[1], 0.60))
        im.put(33, 24, AWN[4])
        im.vl(36, 6, 34, lerp_c(AWN[2], INKR[1], 0.35))
    return trimmed(im)


SCENE = {"guard": guard, "girl": girl, "stu_a": stu_a, "stu_b": stu_b, "stu_c": stu_c, "zhe": zhe, "voice": voice}
