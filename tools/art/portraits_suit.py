"""Portrait of Mr. Hsu, the man who pushed the pram: a good suit, a name tag, and sweat that does not dry.

Every mood keeps something back: the polite one smiles too thinly, the frightened one looks past you,
the friendly one wipes his forehead while he talks. Same layers as portraits_scene.py.
"""
from __future__ import annotations

from people_cast import SUIT
from portraits_kit import PLASTER, RED, SKY, WOOD, art, hair_key, moved, new, shrug, skin_key, spans, stack, sweat, trimmed
from portraits_scene import coat, neck
from px import Img, lerp_c, shade

HEAD = [
    # from x 10, y 2: three strands over a high forehead
    "............................",
    ".........HHHHHHHHHH.........",
    "......HHHNNNNHHHHHHHHH......",
    "....HHHNNLLLNNHHHHHHHHHH....",
    "...HHNNLLNNNHHHHHHHHHHHHh...",
    "..HHNNLNHHHuSSuHHSuHHHHHHh..",
    "..HHNNHHHuSSSSSuuSSuuHHHHh..",
    ".HHNNHHHuSSTTTSSSSSSSuHHHhh.",
    ".HHNHHHuSSTTTSSSSSSSSSuHHhh.",
    ".HHHHHhuSSTTSSSSSSSSSSuHhhh.",
    ".HHHHkuSSSSSSSSSSSSSSSSuhhh.",
    ".HHHhkuSSSSSSSSSSSSSSSSukhh.",
    ".HHHkuSSSSSSSSSSSSSSSSSSuhh.",
    ".hHHkuSSSSSSSSSSSSSSSSSSuhh.",
    "..HhuSSSSSSSSSSSSSSSSSSSuh..",
    "..hhuSSSSSSSSSSSSSSSSSSSuh..",
    "..hkuSSSSSSSSSSSSSSSSSSSuk..",
    ".SsuSSSSSSSSSSSSSSSSSSSSuss.",
    "SSssSSSSSSSSSSSSSSSSSSSSussu",
    "SstsSSSSSSSSSSSSSSSSSSSSustu",
    "SsssSSSSSSSSSSSSSSSSSSSSussu",
    ".SssTSSSSSSSSSSSSSSSSSSSuss.",
    "..ssTSSSSSSSSSSSSSSSSSSSus..",
    "....TSSSSSSSSSSSSSSSSSSuu...",
    "....TSSSSSSSSSSSSSSSSSSuu...",
    "....uTSSSSSSSSSSSSSSSSuuu...",
    "....uSSSSSSSSSSSSSSSSSuu....",
    ".....uSSSSSSSSSSSSSSSuuu....",
    "......uSSSSSSSSSSSSSuuu.....",
    ".......uuSSSSSSSSSuuu.......",
    ".........uuuuuuuuuss........",
    "...........ssssss...........",
]


def suit_body(k, loose: bool) -> Img:
    o, body = SUIT.okey, new()
    J, j, L, W, R, r = (o[n] for n in "JjLWRr")
    neck(body, k, 18, 28, 31, 8)
    coat(body, J, j, L)
    spans(body, 37, [(16, 31), (17, 30), (18, 30), (18, 29), (19, 29), (20, 28), (20, 28), (21, 27), (21, 27)], W)
    spans(body, 36, [(18, 28), (19, 27), (20, 26)], k["s"])
    x = 1 if loose else 0
    spans(body, 38 + x, [(22, 26), (22, 26), (23, 25), (22, 26), (22, 26), (22, 26), (21, 27)][:7 - x], R)
    spans(body, 38 + x, [(25, 26), (25, 26), (25, 25), (25, 26), (25, 26), (25, 26), (26, 27)][:7 - x], r)
    for n, (a, z) in enumerate([(14, 33), (15, 32), (16, 31), (17, 31), (18, 30), (19, 29)]):      # lapels
        body.hl(a, 38 + n, 2, L)
        body.hl(z - 1, 38 + n, 2, j)
    body.rect(33, 41, 9, 5, PLASTER[4])                    # HELLO, my name is
    body.rect(33, 41, 9, 2, o["N"])
    body.hl(35, 44, 5, lerp_c(PLASTER[1], J, 0.4))
    return body


def suit(mood: str) -> Img:
    k = {**hair_key(SUIT, SKY[4]), **skin_key(SUIT)}
    k.update(I=WOOD[1], D=SKY[5], d=SKY[4])
    body, head, hand = suit_body(k, mood == "tense"), new(), new()
    art(head, HEAD, k, 10, 2)
    nose = [".uS", ".uS", ".us", "ssu"]
    if mood == "calm":
        art(head, [".HHHHH", "HHh..."], k, 14, 16)
        art(head, ["HHHHH.", "...hHH"], k, 26, 16)
        art(head, [".KKKK.", "KKKKKK", "wWKIKw", ".sssss", "..uuu."], k, 14, 19)
        art(head, [".KKKK.", "KKKKKK", "wKIKWw", "sssss.", ".uuu.."], k, 26, 19)
        art(head, nose, k, 21, 23)
        art(head, ["m.........", ".mmmmmmmmm", "...uuuu..."], k, 18, 29)
        art(head, ["d", "D", "D"], k, 31, 12)
        art(head, ["d", "D"], k, 14, 24)
        return trimmed(stack([(body, .34), (head, .34)]))
    if mood == "tense":                                    # looks past whoever is asking, a finger in the collar
        art(head, ["....HHh", ".HHHH..", "HHh...."], k, 13, 14)
        art(head, ["hHH....", "..HHHH.", "....hHH"], k, 26, 14)
        for x in (14, 25):
            art(head, ["KKKKKKK", "WWWWKKW", "WWWWKKW", ".WWWWW.", ".sssss."], k, x, 19)
        art(head, nose, k, 22, 23)
        art(head, ["..nnnnnn..", ".nWvWvWvn.", "..nRRRRn..", "...nnnn..."], {**k, "R": RED[1]}, 18, 28)
        for x, y in ((16, 10), (30, 12), (32, 25), (14, 26)):
            art(head, ["d", "D", "D"], k, x, y)
        art(hand, ["SS.......", "TSSu.....", ".TSSSSu..", ".TSuuuuu.", ".SSSSSSSu", ".uSuuuuSu", ".uSSSSSSu", "..xxxxxxx", "..JJJJJJJ", "..JJJJJJj"],
            {**k, "x": PLASTER[4], "J": SUIT.okey["L"], "j": SUIT.okey["J"]}, 28, 36)
        return trimmed(stack([(shrug(body), .34), (moved(head, -1, 1), .34), (hand, .34), sweat(1, 12)]))
    art(head, ["..HHHH", "HHh..."], k, 14, 15)              # all teeth, and the handkerchief already out
    art(head, ["HHHH..", "...hHH"], k, 26, 15)
    art(head, [".KKK..", "KKKKK.", "K...KK", ".sss.."], k, 14, 20)
    art(head, ["..KKK.", ".KKKKK", "KK...K", "..sss."], k, 26, 20)
    art(head, nose, k, 21, 23)
    art(head, ["n..........n", "nWWWvWWvWWWn", ".nWWvWWvWWn.", "..nnnnnnnn..", "....uuuu...."], k, 17, 27)
    art(head, ["bbb", "bb."], k, 13, 25)
    art(head, ["bbb", ".bb"], k, 30, 25)
    art(head, ["d", "D"], k, 15, 12)
    cloth = {**k, "C": PLASTER[4], "c": lerp_c(PLASTER[2], SKY[4], 0.4), "x": PLASTER[4], "J": SUIT.okey["J"], "j": SUIT.okey["j"]}
    art(hand, [
        ".CCCCc......",
        "CCCCCCSSu...",
        "CCCcCSSSSu..",
        "CCcCCSuuuu..",
        ".CCcTSSSSSu.",
        ".cCCuSuuuuu.",
        "..CcTSSSSSu.",
        "..c..SSSSSu.",
        ".....xxxxxx.",
        ".....JJJJJJj",
        ".....JJJJJJj",
        "......JJJJJj",
    ], cloth, 32, 7)
    arm = new()
    spans(arm, 19, [(38, 43), (38, 43), (38, 44), (39, 44), (39, 44), (39, 45), (39, 45), (40, 45), (40, 45), (39, 45), (39, 45), (38, 45), (38, 45), (37, 45),
                    (37, 45), (36, 45), (35, 45), (35, 45), (34, 45), (34, 45), (34, 45)], SUIT.okey["J"])
    spans(arm, 19, [(42, 43), (42, 43), (43, 44), (43, 44), (43, 44), (44, 45), (44, 45), (44, 45), (43, 45), (43, 45), (43, 45), (42, 45), (42, 45), (42, 45),
                    (42, 45), (41, 45), (41, 45), (41, 45), (41, 45), (41, 45), (41, 45)], SUIT.okey["j"])
    return trimmed(stack([(arm, .34), (body, .34), (moved(head, -2, 0), .34), (hand, .34)]))
