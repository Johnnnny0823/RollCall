"""Forty-eight pixel portraits of the player and the three friends, three moods each.

  python tools/art/portraits.py             build portraits.png and portraits.json
  python tools/art/portraits.py check       build again, compare with the files that were there, test every name
  python tools/art/portraits.py review DIR  sheets beside the walking sprites

Each figure is a stack of layers. Every layer gets its own dark tinted outline before it is laid
over the one behind, so a jaw, a collar and a ponytail stay apart at double size. Colours come
from the cast table of chars.py, so a portrait cannot drift away from the walking sprite.
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from chars import CAST  # noqa: E402
from px import ART, DATA, INK, Img, from_pil, lerp_c, ramp, shade, write_json  # noqa: E402

SIZE = 48
MOODS = ("calm", "tense", "glad")
PLASTER, INKR, RED, AWN, WOOD = (ramp(n) for n in ("plaster", "ink", "red", "awning", "wood"))
SKY, TILE, ORG = ramp("sky"), ramp("tile"), ramp("orange")


# --------------------------------------------------------------------------
# Drawing helpers
# --------------------------------------------------------------------------
def new() -> Img:
    return Img(SIZE, SIZE)


def spans(im: Img, y: int, rows, c) -> None:
    """One (first, last) column pair per line, or a list of pairs."""
    for i, r in enumerate(rows):
        for a, b in (r if isinstance(r, list) else [r]):
            im.hl(a, y + i, b - a + 1, c)


def stack(layers) -> Img:
    """(layer, outline darkness or None) from back to front."""
    out = new()
    for im, dark in layers:
        if dark is not None:
            im.outline(dark)
        out.blit(im, 0, 0)
    return out


def hair_key(ch, sheen=None) -> dict:
    """H base, h shade, k strand line, N sheen, L light, M glint."""
    h = ch.key
    return {"H": h["H"], "h": lerp_c(h["H"], INK, 0.30), "k": lerp_c(h["H"], INK, 0.62), "N": lerp_c(h["H"], sheen or h["L"], 0.34),
            "L": h["L"], "M": shade(h["L"], 0.32)}


def skin_key(ch) -> dict:
    s, d = ch.key["S"], ch.key["s"]
    return {"S": s, "s": d, "T": shade(s, 0.55), "u": lerp_c(s, d, 0.5), "t": shade(d, -0.32), "b": lerp_c(s, RED[3], 0.42),
            "K": ch.key["e"], "W": PLASTER[4], "w": lerp_c(PLASTER[3], SKY[4], 0.35), "m": ch.key["m"], "n": shade(ch.key["m"], -0.45), "v": PLASTER[2]}


def sweat(x: int, y: int, flip: bool = False) -> tuple:
    """Two drops flying off the brow, as a layer of their own."""
    rows = [
        "..d...",
        ".dD...",
        ".DDd..",
        "dDWD.d",
        "dDDD.D",
        ".dd..d",
    ]
    im = new()
    im.ascii([r[::-1] for r in rows] if flip else rows, {"d": SKY[4], "D": SKY[5], "W": PLASTER[4]}, x, y)
    return im, .30


def shrug(im: Img) -> Img:
    """The same layer one pixel higher, bottom row kept."""
    out = im.copy()
    out.a[:-1] = im.a[1:]
    last = int(np.nonzero(im.a[:, :, 3].any(axis=1))[0].max())
    out.a[last] = im.a[last]
    return out


# --------------------------------------------------------------------------
# A-Cen
# --------------------------------------------------------------------------
CEN_TAIL = [
    # from x 33, y 3
    ".....HHHHH...",
    "...HHNNHHHH..",
    "..HHNLLNHHHH.",
    ".HHNLLNHHHHHh",
    ".HHNLNHHHHHHh",
    ".HHHNHHHHHHHh",
    ".HHHHHHHkHHHh",
    "..HHHHHHkHHHh",
    "...HNHHHHkHHh",
    "...HNNHHHkHHh",
    "...HNLHHHkHHh",
    "...HNLHHHkHHh",
    "...HNLNHHkHHh",
    "...HHNNHHkHHh",
    "...HHNHHHkHhh",
    "...kHHHHHkHhh",
    "...hHkHHHkHh.",
    "....HkHHHkHh.",
    "....HHkHHkHh.",
    "....hHkHHkhh.",
    ".....HkHHHkh.",
    ".....hHkHHkhh",
    ".....hHkHHHkh",
    "......hHkHHHh",
    "......hhkHHhh",
    ".......h.hHhh",
    "..........hhh",
    "...........hh",
]
CEN_HEAD = [
    # from x 8, y 4
    ".........HHHHHHHHHH.........",
    "......HHHHHHHHHHHHHHHH......",
    "....HHHHHNNNNNNHHHHHHHHH....",
    "...HHHNNLLLLLLNNHHHHHHHHH...",
    "..HHHNLLLLNNHHHHHHHHHHHHHH..",
    "..HHNLLLNHHHHHHHHHHHHHHHHHh.",
    ".HHNLLNHHHHHkHHHHHHkHHHHHhh.",
    ".HHNLNHHHHHHkHHHHHHkHHHkHhhh",
    "HHHNNHHHHHHHkHHHHHHkHHHkHhhh",
    "HHHNHHHkHHHHkHHHHHHkHHHkHkhh",
    "HHHHHHHkHHHkhHHHHHhkhHHkHkhh",
    "HHkHHHhuhhhkhhhhhhhuhhhkHkhh",
    "HHkhhhuSuhhuSSSSSSSSuhhkHkhh",
    "HHkhuSSSSSSSSSSSSSSSSuhukkhh",
    "HHkuSSSSSSSSSSSSSSSSSSSuhkhh",
    "HHkSSSSSSSSSSSSSSSSSSSSuhkhh",
    "HHkSSSSSSSSSSSSSSSSSSSSuhkhh",
    "HHkSSSSSSSSSSSSSSSSSSSSuhkhh",
    "HHkSTSSSSSSSSSSSSSSSSSSuhkhh",
    "HHkSTSSSSSSSSSSSSSSSSSSuhkh.",
    "HHkSTTSSSSSSSSSSSSSSSSSuhkh.",
    "hHkSTTSSSSSSSSSSSSSSSSushkh.",
    ".HHkSTSSSSSSSSSSSSSSSSushkh.",
    ".hHkSSSSSSSSSSSSSSSSSushHkh.",
    "..hHkSSSSSSSSSSSSSSSushHHh..",
    "...hkSSSSSSSSSSSSSSuushHh...",
    ".....sSSSSSSSSSSSSuss.......",
    "......sSSSSSSSSSSuuss.......",
    "........sSSSSuuss...........",
    "..........ssss..............",
]
CEN_CUP = [
    ".kqqqq..",
    "kqQQQQq.",
    "kQqqqqQq",
    "kQqRRrqq",
    "kQqRRrqq",
    "kQqrrrqq",
    "kqqqqqqq",
    ".kqqqqq.",
    "..kkkk..",
]


def cen_body(ch, k) -> list:
    o = ch.okey
    den, dend, denl, denk = o["J"], o["j"], o["L"], shade(o["j"], -0.35)
    body, neck, phones = new(), new(), new()
    spans(neck, 31, [(19, 26)] * 7, k["u"])
    spans(neck, 31, [(19, 26), (19, 26), (19, 26), (20, 26), (22, 26), (24, 26), (25, 26)], k["s"])
    spans(body, 37, [(14, 32), (9, 36), (7, 38), (5, 40), (4, 41), (3, 42), (3, 42), (2, 43), (2, 43)], den)
    spans(body, 38, [(34, 36), (35, 38), (36, 40), (36, 41), (36, 42), (36, 42), (36, 43), (36, 43)], dend)
    spans(body, 38, [(9, 13), (7, 10), (5, 8), (4, 6), (3, 4)], denl)
    spans(body, 37, [(17, 28), (17, 28), (17, 28), (17, 28), (18, 27), (18, 27), (18, 27), (18, 27), (18, 27)], o["T"])
    # collar flaps lie open over the shoulders
    spans(body, 40, [(12, 17), (12, 17), (13, 17), (14, 17), (15, 17), (16, 17)], denl)
    spans(body, 40, [(28, 33), (28, 33), (28, 32), (28, 31), (28, 30), (28, 29)], den)
    for x, y in ((12, 42), (13, 43), (14, 44), (15, 45), (33, 42), (32, 43), (31, 44), (30, 45), (11, 40), (11, 41), (34, 40), (34, 41)):
        body.put(x, y, denk)
    body.ascii(["..PP", ".PP.", "PPPP", ".PP.", "PP.."], {"P": o["W"]}, 21, 40)
    pk = {"k": INKR[0], "q": INKR[2], "Q": INKR[4], "R": k["R"], "r": k["r"]}
    spans(phones, 32, [[(16, 18), (27, 29)]] * 5, INKR[2])
    phones.ascii(CEN_CUP, pk, 10, 34)
    phones.ascii([r[::-1] for r in CEN_CUP], {**pk, "Q": INKR[3]}, 27, 34)
    return [(neck, .34), (body, .34), (phones, .30)]


def cen(mood: str) -> Img:
    ch = CAST["cen"]
    k = {**hair_key(ch, ramp("violet")[3]), **skin_key(ch)}
    k.update(R=ch.key["A"], r=ch.key["a"], P=ch.key["B"], I=SKY[3], i=SKY[4])
    tail, tie, head = new(), new(), new()
    tail.ascii(CEN_TAIL, k, 33, 3)
    tie.ascii([".PR.", "PRRr", "RRRr", ".Rr."], k, 33, 8)
    head.ascii(CEN_HEAD, k, 8, 4)
    if mood == "calm":
        head.ascii([
            "..........HHHHh.",
            ".........hH...hh",
            ".hHHH...........",
            ".tttt....ttttt..",
            "KKKKKK..KKKKKKKK",
            ".WKKKW...WKKKKW.",
            ".wIKI....wIKKIw.",
            "..ii......iiii..",
        ], k, 12, 18)
        head.ascii(["..u", ".su"], k, 16, 26)
        head.ascii([".......m", "....mmm.", "mmmm....", ".uuu...."], k, 16, 28)
    elif mood == "tense":
        head.ascii([
            "HHh......hHH....",
            ".HHHHh.HHHHh....",
            "...HHh.HH.......",
            "................",
        ], k, 12, 17)
        head.ascii([
            ".KKKKK..KKKKKKK.",
            "KWWKKW.KKWWKKKWK",
            ".wWKKW..wWWKKKW.",
            ".wwIIw..wwwIIIw.",
            "..uuu.....uuuu..",
        ], k, 12, 21)
        head.ascii(["..u", ".su"], k, 16, 26)
        head.ascii([".nnnn.", "n.uu.n"], k, 17, 29)
    else:
        head.ascii([
            "..........hHHHh.",
            "..HHH...hh.....h",
            ".h...h..........",
            "................",
            ".KKKK....KKKKKK.",
            "KKKKKK..KKKKKKKK",
            ".wKWK....wKWKKw.",
            ".sIIs....sIIIIs.",
            "..uu......uuuu..",
        ], k, 12, 17)
        head.ascii(["..u", ".su"], k, 16, 26)
        head.ascii([".......n", "nnnnnnnn", "nWWWWWn.", ".nnnnn.."], k, 16, 28)
        head.ascii(["bb", "bb"], k, 13, 27)
        head.ascii(["bbbb", "bbb."], k, 24, 27)
    body = cen_body(ch, k)
    if mood == "tense":
        body = [(shrug(im), d) for im, d in body]
    return stack([(tail, .34)] + body + [(head, .34), (tie, .34)] + ([sweat(2, 13)] if mood == "tense" else []))


# --------------------------------------------------------------------------
# A-You
# --------------------------------------------------------------------------
YOU_HEAD = [
    # from x 10, y 4
    "........HHHHHHHHHHHH........",
    ".....HHHHHHHHHHHHHHHHHH.....",
    "...HHHHNNNNNNHHHHHHHHHHH....",
    "..HHHNNLLLLLLNNHHHHHHHHHHH..",
    "..HHNLLLLNNHHHHHHHHHHHHHHh..",
    ".HHNLLLNHHHHHHHHHHHHHHHHHhh.",
    ".HHNLLNkHHHHHNNNHHHHHHHHHhh.",
    ".HHNNHkHHHHHHHHNNHHHHHHHhhh.",
    ".HHHHkHHHHkHHHHHHHHHHHHHhhh.",
    ".HHHhkhhHHHkHHHHHHHHHHHhhhh.",
    ".HHhhuSuhhHHkkHHHHHHHhhhhhh.",
    ".HHhuSSSSuuhhhkkhhhhhhhuhhh.",
    ".HhhSSSSSSSSuuuuuuuuuuSukhh.",
    ".HhkSSSSSSSSSSSSSSSSSSSukhh.",
    ".hhkSSSSSSSSSSSSSSSSSSSukhh.",
    ".hhkSSSSSSSSSSSSSSSSSSSukhh.",
    "..hkSSSSSSSSSSSSSSSSSSSukh..",
    ".SsuSSSSSSSSSSSSSSSSSSSSuss.",
    "SSssSSSSSSSSSSSSSSSSSSSSussu",
    "SstsSSSSSSSSSSSSSSSSSSSSustu",
    "SsssSSSSSSSSSSSSSSSSSSSSussu",
    ".SssTSSSSSSSSSSSSSSSSSSSuss.",
    "..ssTSSSSSSSSSSSSSSSSSSSus..",
    "....TSSSSSSSSSSSSSSSSSSuu...",
    ".....TSSSSSSSSSSSSSSSSuu....",
    ".....SSSSSSSSSSSSSSSSSuu....",
    "......SSSSSSSSSSSSSSSuu.....",
    ".......SSSSSSSSSSSSSuu......",
    "........uSSSSSSSSSSuu.......",
    ".........uuSSSSSSuuu........",
    "...........ssssss...........",
]
GLASSES = [
    # from x 12, y 19
    ".....FFF........FFF.....",
    "...FF...FF....FF...FF...",
    "FFFF.....F....F.....FFFF",
    "..F.......FFFF.......F..",
    "..F.......F..F.......F..",
    "..F.......F..F.......F..",
    "...F.....F....F.....F...",
    "...FF...FF....FF...FF...",
    ".....FFF........FFF.....",
]
LENS = [
    "...GGG...",
    ".GGGgggg.",
    ".GGggggg.",
    "GGggggggg",
    "GggggggGg",
    "ggggggGGg",
    ".ggggGGg.",
    ".ggggGgg.",
    "...ggg...",
]
CRANE = [
    # neck and beak, near wing with its fold, tail
    ".......W......",
    ".......WW.....",
    ".WW....WWw....",
    "WWWW...WWww..W",
    "W..WW..WWww.Ww",
    "....WW.WWwwwWw",
    "....WWWWwwwWw.",
    ".....WWWwwwWw.",
    ".....WWwwwWw..",
    "......Wwwww...",
]


def you_body(ch, k) -> list:
    o = ch.okey
    T, t, L = o["T"], o["t"], o["L"]
    strap = lerp_c(WOOD[1], RED[1], 0.45)
    body, bird, pocket = new(), new(), new()
    spans(body, 31, [(19, 28)] * 6, k["u"])
    spans(body, 37, [(13, 34), (9, 38), (7, 40), (5, 42), (4, 43), (3, 44), (3, 44), (2, 45), (2, 45)], T)
    spans(body, 38, [(37, 38), (38, 40), (39, 42), (40, 43), (40, 44), (40, 44), (40, 45), (40, 45)], t)
    spans(body, 38, [(9, 13), (7, 11), (5, 8), (4, 6), (3, 4)], L)
    spans(body, 37, [(17, 30), (18, 29), (19, 28), (20, 27), (21, 26), (22, 25), (23, 24)], o["W"])      # undershirt
    spans(body, 37, [(19, 28), (20, 27), (21, 26), (22, 25)], k["u"])
    spans(body, 31, [(19, 28)] * 4 + [(20, 28), (22, 28), (24, 28), (26, 27)], k["s"])
    for i in range(8):
        for x, c in ((16 + i, L), (31 - i, t)):
            body.put(x, 37 + i, c)
            body.put(x + (-1 if x < 24 else 1), 37 + i, c)
    for i in range(18):                                   # bag strap
        body.hl(8 + i, 37 + i // 2, 2, strap)
        if i % 2 == 0:
            body.put(9 + i, 37 + i // 2, shade(strap, 0.18))
    spans(pocket, 42, [(31, 40)] * 4, T)
    pocket.hl(31, 42, 10, L)
    pocket.vl(40, 43, 3, t)
    bird.ascii(CRANE, {"W": PLASTER[4], "w": lerp_c(PLASTER[1], SKY[4], 0.55)}, 30, 32)
    return [(body, .34), (bird, .30), (pocket, .40)]


def you(mood: str) -> Img:
    ch = CAST["you"]
    k = {**hair_key(ch, WOOD[4]), **skin_key(ch)}
    lens = ch.key["W"]
    k.update(F=ch.key["B"], G=lens, g=lerp_c(k["S"], lens, 0.45), I=WOOD[2], i=WOOD[3])
    head = new()
    head.ascii(YOU_HEAD, k, 10, 4)
    head.ascii(LENS, k, 14, 19)
    head.ascii(LENS, k, 25, 19)
    if mood == "calm":
        head.ascii([".HHHHh", "Hh...."], k, 14, 17)
        head.ascii(["HHHHh.", "....hh"], k, 28, 17)
        head.ascii([".KKKK.", "KWKKKW", ".WKIIW", "..iii."], k, 15, 21)
        head.ascii([".KKKK.", "WKKKWK", "WKIIW.", ".iii.."], k, 27, 21)
        head.ascii([".u", ".s", "ss"], k, 23, 25)
        head.ascii(["m......m", ".mmmmmm.", "..uuuu.."], k, 20, 30)
        head.ascii(["bbb", ".bb"], k, 15, 28)
        head.ascii(["bbb", "bb."], k, 30, 28)
    elif mood == "tense":
        head.ascii(["HHH....", "..HHHHh", ".....hh"], k, 14, 16)
        head.ascii(["....HHH", "hHHHH..", "hh....."], k, 27, 16)
        head.ascii(["KKKKKK", "KWKKKW", ".WKKKW", "..II.."], k, 15, 21)
        head.ascii(["KKKKKK", "WKKKWK", "WKKKW.", "..II.."], k, 27, 21)
        head.ascii([".u", ".s", "ss"], k, 23, 25)
        head.ascii(["mmmmmmm", ".uuuu.m"], k, 20, 30)
    else:
        head.ascii(["..HHHh", "HHh..."], k, 14, 16)
        head.ascii(["hHHH..", "...hHH"], k, 28, 16)
        head.ascii([".......", "..KKK..", ".KKKKK.", "KK...KK"], k, 15, 21)
        head.ascii([".......", "..KKK..", ".KKKKK.", "KK...KK"], k, 26, 21)
        head.ascii([".u", ".s", "ss"], k, 23, 25)
        head.ascii(["nnnnnnnn", "nWWWWWWn", ".nRRRRn.", "..nnnn.."], {**k, "R": RED[3]}, 20, 29)
        head.ascii(["bbbb", ".bbb"], k, 15, 28)
        head.ascii(["bbbb", "bbb."], k, 29, 28)
    head.ascii(GLASSES, k, 12, 19)
    body = you_body(ch, k)
    if mood == "tense":
        body = [(shrug(im), d) for im, d in body]
    return stack(body + [(head, .34)] + ([sweat(39, 12, True)] if mood == "tense" else []))


# --------------------------------------------------------------------------
# Hsiao-Man
# --------------------------------------------------------------------------
MAN_HEAD = [
    # from x 10, y 4
    "........BBBBBBBBBBBB........",
    ".....BBBBBBBBBBBBBBBBBB.....",
    "...BBBBWWWWWWBBBBBBBBBBB....",
    "..BBBWWWWWWWWWBBBBBBBaBBBB..",
    ".BBBWWWWWWBBBBBBBBBBBBaaBBa.",
    ".BBWWWWWBBBBBBBBBBBaBBBBaaa.",
    "BBBWWWWBBBBBBBBBBBBBaaBBBaaa",
    "BBBWWWBBBBBBBBBBBBBBBBaaBaaa",
    "BBBBBBBBRRRRRRRRRRRRRRraaaaa",
    "BBBBRRRRaaaaaaaaaaaaArrrBaaa",
    "BBRRaaaaHHHHHHHHHHHHAAAArraa",
    "RRaaHHHHHHHHHHHHHHHHHHHhAArr",
    "aaHHLLHHHhHHuuhHHHhHHHHHhhAA",
    "HHHLLHhhuuuSSSSuuuuuhhHHHHhh",
    "HHLLHhuSSSSSSSSSSSSSSuhHkHhh",
    "HHLHHuSSSSSSSSSSSSSSSSuhkHhh",
    "HHkHuSSSSSSSSSSSSSSSSSSukHhh",
    "HHkSSSSSSSSSSSSSSSSSSSSukhhh",
    ".HkSSSSSSSSSSSSSSSSSSSSukhh.",
    ".hkSSSSSSSSSSSSSSSSSSSSukhh.",
    "..kSSSSSSSSSSSSSSSSSSSSuk...",
    "..kTSSSSSSSSSSSSSSSSSSSuk...",
    "...TSSSSSSSSSSSSSSSSSSSu....",
    "...TTSSSSSSSSSSSSSSSSSuu....",
    "...STSSSSSSSSSSSSSSSSSuu....",
    "....SSSSSSSSSSSSSSSSSuu.....",
    ".....SSSSSSSSSSSSSSSuu......",
    ".......uSSSSSSSSSSuu........",
    ".........ssssssss...........",
]
FIST = [
    ".SSSSS.",
    "TSSSSSu",
    "TSuuuus",
    "SSSSSSu",
    "SSuuuus",
    "uSSSSuu",
    ".uuuuu.",
]
MAN_BUN = [
    "..HHHHH..",
    ".HNLLNHH.",
    "HNLLNHHkH",
    "HNLNHHkHH",
    "HHNHHkHHh",
    "HHHHkHHHh",
    "HHkkHHHhh",
    ".hHHHHhh.",
    "..hhhhh..",
]


def gingham(x: int, y: int, C, c, L):
    a, b = (x // 2) % 2, (y // 2) % 2
    return c if a and b else C if a or b else L


def tickets(im: Img, x: int, ys) -> None:
    """A strip of meal tickets, 7 x 7 each, one per entry of ys, torn along the perforation."""
    for i, y in enumerate(ys):
        x0 = x + i * 7
        im.rect(x0, y, 7, 7, AWN[3])
        im.hl(x0, y, 7, AWN[4])
        im.hl(x0, y + 6, 7, AWN[2])
        im.hl(x0 + 1, y + 2, 5, RED[2])
        im.hl(x0 + 1, y + 4, 3, AWN[1])
        im.put(x0 + 5, y + 4, AWN[1])
        for j in (0, 2, 4, 6):
            if i:
                im.put(x0, y + j, AWN[1])


def man_body(ch, k, mood: str) -> list:
    o = ch.okey
    C, c, L, W, w = o["C"], o["c"], o["l"], o["W"], o["w"]
    neck, body, strip, fists = new(), new(), new(), new()
    spans(neck, 30, [(19, 28)] * 8, k["s"])
    rows = [(14, 33), (10, 37), (8, 39), (6, 41), (5, 42), (4, 43), (4, 43), (3, 44), (3, 44), (3, 44)]
    for j, (a, b) in enumerate(rows):
        for x in range(a, b + 1):
            body.put(x, 36 + j, gingham(x, 36 + j, C, c, L))
    # white collar and apron bib
    spans(body, 36, [[(15, 20), (27, 32)], [(15, 20), (27, 32)], [(16, 21), (26, 31)], [(17, 22), (25, 30)]], W)
    spans(body, 36, [(21, 26), (21, 26), (22, 25), (23, 24)], k["u"])
    spans(body, 40, [(14, 33)] * 6, W)
    body.vl(33, 40, 6, w)
    if mood == "calm":
        tickets(strip, 10, (38, 38, 38, 38))
        at = (12, 38, 29, 38)
    elif mood == "tense":                                 # hugged to the chest
        tickets(strip, 10, (39, 37, 37, 39))
        at = (16, 37, 25, 37)
    else:                                                 # look, a whole week of breakfasts
        tickets(strip, 3, (33, 36, 38, 38, 36, 33))
        at = (10, 37, 31, 37)
    fists.ascii(FIST, k, at[0], at[1])
    fists.ascii([r[::-1] for r in FIST], {**k, "T": k["S"]}, at[2], at[3])
    return [(neck, .34), (body, .34), (strip, .34), (fists, .34)]


def man(mood: str) -> Img:
    ch = CAST["man"]
    k = {**hair_key(ch, WOOD[4]), **skin_key(ch)}
    k.update(B=ch.key["B"], a=ch.key["a"], A=shade(ch.key["a"], -0.35), R=ch.okey["C"], r=ch.okey["c"], I=WOOD[2], i=WOOD[3])
    kw = {**k, "W": ch.key["W"]}
    buns, head = new(), new()
    buns.ascii(MAN_BUN, k, 3, 22)
    buns.ascii(MAN_BUN, {**k, "L": k["N"], "N": k["H"]}, 36, 22)
    head.ascii(MAN_HEAD, kw, 10, 4)
    if mood == "calm":
        head.ascii(["HHH..", ".hHHH"], k, 16, 18)
        head.ascii(["..HHH", "HHHh."], k, 27, 18)
        head.ascii([".KKKK.", "KWWKKK", "KWWKKK", "KKKKIK", "KKIIIK", ".iiii."], k, 15, 21)
        head.ascii([".KKKK.", "KWWKKK", "KWWKKK", "KKKKIK", "KKIIIK", ".iiii."], k, 27, 21)
        head.ascii(["us"], k, 23, 26)
        head.ascii(["n.......n", ".nWWWWWn.", "..nWWWn..", "...mmm..."], k, 19, 27)
        head.ascii(["bbbb", ".bbb"], k, 13, 27)
        head.ascii(["bbbb", "bbb."], k, 30, 27)
    elif mood == "tense":
        head.ascii(["HHh...", ".HHHHh", "...HHH"], k, 16, 18)
        head.ascii(["...hHH", "hHHHH.", "HHH..."], k, 26, 18)
        head.ascii([".KKKK.", "KWWKKK", "WWKKKW", "WKKKKW", ".IIIIW", "..uu.."], k, 15, 21)
        head.ascii([".KKKK.", "KWWKKK", "WWKKKW", "WKKKKW", ".IIIIW", "..uu.."], k, 27, 21)
        head.ascii(["us"], k, 23, 26)
        head.ascii([".nnnnnn.", "nWvWvWvn", "nWvWvWvn", ".nnnnnn."], k, 20, 27)
        head.ascii(["bbbbb", "bbbbb", ".bbb."], k, 13, 27)
        head.ascii(["bbbbb", "bbbbb", ".bbb."], k, 29, 27)
    else:
        head.ascii(["HHHHh"], k, 15, 18)
        head.ascii(["hHHHH"], k, 28, 18)
        head.ascii([".KKKK.", "KWWKKK", "KWWKKK", "KKKKWK", "KIIKKK", ".iiii."], k, 15, 20)
        head.ascii([".KKKK.", "KWWKKK", "KWWKKK", "KKKKWK", "KIIKKK", ".iiii."], k, 27, 20)
        head.ascii(["us"], k, 23, 25)
        head.ascii(["nnnnnnnnnn", "nWWWWWWWWn", "nWRRRRRRWn", ".nRRPPRRn.", "..nnnnnn.."], {**k, "R": RED[2], "P": RED[4]}, 19, 26)
        head.ascii(["bbbb", "bbbb"], k, 13, 26)
        head.ascii(["bbbb", "bbbb"], k, 30, 26)
    body = man_body(ch, k, mood)
    if mood == "tense":
        body = [(shrug(im), d) for im, d in body]
    return stack([(buns, .34)] + body[:2] + [(head, .34)] + body[2:] + ([sweat(2, 10)] if mood == "tense" else []))


# --------------------------------------------------------------------------
# The stage manager
# --------------------------------------------------------------------------
PLAYER_HEAD = [
    # from x 9, y 3
    "..............HHHHH.............",
    ".........HHHHHHHHHHHHH..........",
    ".......HHHHHNNNNHHHHHHHH..HH....",
    ".....HHHHNNLLLLNNHHHHHHHHHHH....",
    "....HHHNNLLLLNNHHHHHHHHHHHHH....",
    "...HHHNLLLNNHHHHHHHHHHHHHHHHHHH.",
    "...HHNLLNHHHHHHkHHHHHHHkHHHHHHHh",
    "..HHHNLNHHHHHHkHHHHHHHkHHHHHhhh.",
    "..HHHHNHHHHHHHkHHHHHHHkHHHHHHh..",
    ".HHHHHHHHkHHHkHHHHHHkHHHkHHHHhh.",
    ".HHHHHHHkHHHHkhHHHHHkHHHkhHHHhhh",
    ".HHHHHHHkHHHkhuHHHHkhHHkuuHHhh..",
    ".HHHHHHkHHHhkuShHHhkuHhkuSuHhh..",
    ".hHHHHhkHHhkuSSuhhkuSuhuSSSuhh..",
    ".hhHHhhkHhkuSSSSuhuSSSSSSSSSuh..",
    ".hhHHhkhhkuSSSSSSSSSSSSSSSSSu...",
    "..hhHhkhkuSSSSSSSSSSSSSSSSSSu...",
    "..hhhhkhkSSSSSSSSSSSSSSSSSSSu...",
    "..khhhkhuSSSSSSSSSSSSSSSSSSSu...",
    "...khhkkuSSSSSSSSSSSSSSSSSSSu...",
    "....khksuSSSSSSSSSSSSSSSSSSSu...",
    ".....kksuTSSSSSSSSSSSSSSSSSSu...",
    "......ksuTSSSSSSSSSSSSSSSSSu....",
    ".......ssTTSSSSSSSSSSSSSSSSu....",
    ".......ssuTSSSSSSSSSSSSSSSu.....",
    "........suSSSSSSSSSSSSSSSSu.....",
    "........ssuSSSSSSSSSSSSSSu......",
    ".........ssuSSSSSSSSSSSSu.......",
    "...........ssuSSSSSSSSuu........",
    ".............sssuuuuus..........",
]
EAR_CUP = [
    "..aAAAA..",
    ".AAAAAAa.",
    "AABBBAAAa",
    "ABBAAAAAa",
    "ABAAAAAAa",
    "AAAAAAAAa",
    "AAAAAAAaa",
    "AAAAAAaaa",
    ".AAAAaaa.",
    "..aaaaa..",
]


def player_body(ch, k) -> list:
    o = ch.okey
    V, v, T, t, R, r = o["V"], o["v"], o["T"], o["t"], o["R"], o["r"]
    Vl = lerp_c(V, ORG[4], 0.4)
    body, card = new(), new()
    spans(body, 31, [(20, 28)] * 6, k["u"])
    spans(body, 31, [(20, 28)] * 4 + [(20, 26), (20, 24)], k["s"])
    spans(body, 37, [(14, 34), (9, 38), (7, 40), (5, 42), (4, 43), (3, 44), (3, 44), (2, 45), (2, 45)], T)
    spans(body, 38, [(37, 38), (38, 40), (40, 42), (41, 43), (42, 44), (42, 44), (42, 45), (42, 45)], t)
    spans(body, 37, [(14, 34), (10, 38), (8, 40), (7, 41), (7, 41), (7, 41), (7, 41), (7, 41), (7, 41)], V)
    spans(body, 38, [(10, 13), (8, 11), (7, 10), (7, 8), (7, 7)], Vl)
    spans(body, 39, [(38, 40), (38, 41), (38, 41), (38, 41), (38, 41), (38, 41), (38, 41)], v)
    spans(body, 37, [(18, 30), (18, 30), (19, 29), (19, 29), (20, 28), (20, 28), (21, 27), (21, 27), (22, 26)], T)
    spans(body, 37, [(20, 28), (21, 27), (22, 26), (23, 25)], k["u"])
    for x in (12, 34):                                    # reflective tape over both shoulders
        body.rect(x, 38, 2, 8, R)
        body.vl(x + 2, 38, 8, r)
    for i in range(6):                                    # lanyard
        body.hl(17 + i, 37 + i, 2, SKY[2])
        body.hl(30 - i, 37 + i, 2, SKY[1])
    card.rect(20, 41, 9, 5, PLASTER[4])
    card.hl(20, 41, 9, SKY[3])
    card.rect(21, 43, 3, 3, k["S"])
    card.hl(21, 43, 3, k["H"])
    card.hl(25, 43, 3, INKR[4])
    card.hl(25, 45, 2, PLASTER[1])
    return [(body, .34), (card, .34)]


def player(mood: str) -> Img:
    ch = CAST["player"]
    k = {**hair_key(ch, WOOD[4]), **skin_key(ch)}
    k.update(A=ch.key["A"], a=ch.key["a"], B=ch.key["B"], I=TILE[2], i=TILE[3])
    head, gear = new(), new()
    head.ascii(PLAYER_HEAD, k, 9, 3)
    if mood == "calm":
        head.ascii([".HHHHH", "HH...."], k, 19, 18)
        head.ascii(["HHHH.", "...HH"], k, 30, 18)
        head.ascii([".KKKKK.", "KKKKKKK", ".wKWKKw", ".wKKIIw", "..iIIi."], k, 19, 21)
        head.ascii([".KKKK.", "KKKKKK", "wKWKK.", "wKKII.", ".iIIi."], k, 30, 21)
        head.ascii(["u.", "us"], k, 28, 26)
        head.ascii(["......m", "mmmmmm.", ".uuuu.."], k, 24, 29)
    elif mood == "tense":
        head.ascii(["....Hh", "..HHH.", "HHH..."], k, 19, 17)
        head.ascii(["hH....", ".HHH..", "...HHH"], k, 29, 17)
        head.ascii([".KKKKK.", "KWWWWWK", "WWKKKWK", "WWKKKWW", ".WWIWW.", "..www.."], k, 19, 21)
        head.ascii([".KKKK.", "KWWWWK", "WKKKWK", "WKKKW.", "WWIWW.", ".www.."], k, 30, 21)
        head.ascii(["u.", "us"], k, 28, 27)
        head.ascii([".nnnnnn", "nWvWvWn", "nWvWvWn", ".nnnnnn"], k, 23, 28)
    else:
        head.ascii(["..HHHH", "HHh..."], k, 19, 17)
        head.ascii(["HHHH..", "...hHH"], k, 30, 17)
        head.ascii([".KKKKK.", "KKKKKKK", ".wKWKKw", ".sIIIIs", "..uuuu."], k, 19, 21)
        head.ascii([".KKKK.", "KKKKKK", "wKWKK.", "sIIII.", ".uuuu."], k, 30, 21)
        head.ascii(["u.", "us"], k, 28, 25)
        head.ascii(["nnnnnnnn", "nWWWWWWn", ".nRRRRn.", "..nnnn.."], {**k, "R": RED[3]}, 24, 28)
        head.ascii(["bbb", ".bb"], k, 19, 27)
        head.ascii(["bb", "b."], k, 33, 27)
    far = new()
    spans(far, 18, [(35, 37), (35, 38), (35, 38), (35, 38), (35, 38), (35, 38), (35, 37), (35, 36)], k["a"])
    band = [(12, 18), (11, 15), (11, 12), (13, 9), (16, 6), (20, 4), (23, 3)]
    for (xa, ya), (xb, yb) in zip(band, band[1:]):
        gear.line(xa, ya, xb, yb, INKR[3])
        gear.line(xa + 1, ya, xb + 1, yb, INKR[2])
    gear.ascii(EAR_CUP, k, 9, 18)
    for x, y in ((15, 28), (16, 29), (17, 30), (18, 31), (19, 31)):
        gear.put(x, y, INKR[2])
    gear.rect(20, 30, 3, 3, INKR[1])
    gear.put(20, 30, INKR[4])
    body = player_body(ch, k)
    if mood == "tense":
        body = [(shrug(im), d) for im, d in body]
    return stack(body + [(far, .34), (head, .34), (gear, .34)] + ([sweat(39, 16, True)] if mood == "tense" else []))


PEOPLE = {"player": player, "cen": cen, "you": you, "man": man}


# --------------------------------------------------------------------------
# Sheet
# --------------------------------------------------------------------------
def names() -> list[str]:
    return [f"{who}_{mood}" for who in PEOPLE for mood in MOODS]


def draw_all() -> dict[str, Img]:
    return {f"{who}_{mood}": PEOPLE[who](mood) for who in PEOPLE for mood in MOODS}


def build() -> None:
    sheet, meta = Img(SIZE * len(MOODS), SIZE * len(PEOPLE)), {}
    for i, (name, im) in enumerate(draw_all().items()):
        x, y = i % len(MOODS) * SIZE, i // len(MOODS) * SIZE
        sheet.blit(im, x, y)
        meta[name] = [x, y, SIZE, SIZE, SIZE // 2, SIZE - 1]
    sheet.save("portraits.png")
    write_json("portraits.json", meta)


def check() -> None:
    import extras_check as C
    import portraits as P                                 # by name, so the ledger can load it afresh
    files = [os.path.join(ART, "portraits.png"), os.path.join(DATA, "portraits.json")]
    before = [C.sha(p) for p in files]
    build()
    bad = [f"{os.path.basename(p)} changed when built again" for p, b in zip(files, before) if C.sha(p) != b]
    for p, b in zip(files, before):
        print(f"  {b[:16]}  {os.path.basename(p)}")
    cast = {c for ch in CAST.values() for t in (ch.key, ch.okey) for c in t.values()}
    colours = cast | C.ledger(["chars", "portraits"], lambda: P.draw_all())
    bad += C.records("portraits.png", "portraits.json", names(), set(), (), colours)
    C.verdict("portraits", bad)


def review(folder: str) -> None:
    """Every face big on three backdrops, then at game size beside the walking sprite."""
    import extras_review as R
    faces = {n: (im, 0, 0) for n, im in draw_all().items()}
    for who in PEOPLE:
        R.contact(faces, [f"{who}_{m}" for m in MOODS], os.path.join(folder, f"sheet_portrait_{who}.png"), 8, 156, 3)
    walk = {}
    for who in PEOPLE:
        im = Image.open(os.path.join(ART, f"char_{who}.png")).convert("RGBA").crop((0, 0, 32, 42))
        walk[who] = (from_pil(im), 0, 0)
    both = {**faces, **walk}
    order = [n for who in PEOPLE for n in (who, *(f"{who}_{m}" for m in MOODS))]
    R.contact(both, order, os.path.join(folder, "sheet_portraits_with_sprites.png"), 5, 194, 3, True)


if __name__ == "__main__":
    mode_ = sys.argv[1] if len(sys.argv) > 1 else "build"
    if mode_ == "check":
        check()
    elif mode_ == "review":
        review(sys.argv[2])
    else:
        build()
