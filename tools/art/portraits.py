"""Forty-eight pixel portraits, three moods each: the player is drawn here, the companions and
the friends in portraits_cast.py, the people of the scenes in portraits_scene.py. The dialogue box shows them at two or three times their size.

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

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from chars import CAST, ROLES, role_char  # noqa: E402
from people_friends import CAST5  # noqa: E402
from portraits_cast import FRIENDS5, MATES, PALETTE  # noqa: E402
from portraits_club import CLUB6, FAIR, LOOKS, NAMED  # noqa: E402
from portraits_club import PALETTE as PALETTE6  # noqa: E402
from portraits_kit import INKR, ORG, PLASTER, RED, SIZE, SKY, TILE, WOOD, hair_key, moved, new, shrug, skin_key, spans, stack, sweat  # noqa: E402
from portraits_scene import SCENE  # noqa: E402
from portraits_suit import SUIT, suit  # noqa: E402
import px  # noqa: E402
from px import ART, DATA, Img, from_pil, lerp_c, write_json  # noqa: E402

if os.environ.get("ROLLCALL_ART_OUT"):                     # write somewhere else than into game/
    px.ART = os.path.join(os.environ["ROLLCALL_ART_OUT"], "art")
    px.DATA = os.path.join(os.environ["ROLLCALL_ART_OUT"], "data")

MOODS = ("calm", "tense", "glad")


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
        head.ascii([".HHHHH", "HH...."], k, 19, 17)
        head.ascii(["HHHH.", "...HH"], k, 30, 17)
        head.ascii([".KKKKK.", "KKKKKKK", "wWKWKKW", "wWKKKIW", ".wKIIw.", "..uuu.."], k, 19, 20)
        head.ascii([".KKKK.", "KKKKKK", "WKWKKW", "WKKKIW", ".KIIw.", "..uu.."], k, 30, 20)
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
        head.ascii(["..HHHH", ".Hh..."], k, 19, 16)
        head.ascii(["HHHH..", "...hH."], k, 30, 16)
        head.ascii([".......", "..KKKK.", ".KKKKKK", "KK...KK", "K......"], k, 19, 20)
        head.ascii(["......", ".KKKK.", "KKKKKK", "KK..KK", ".....K"], k, 30, 20)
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
    if mood == "glad":                                    # chin up
        far, head, gear = (moved(im, 1, -1) for im in (far, head, gear))
    return stack(body + [(far, .34), (head, .34), (gear, .34)] + ([sweat(39, 16, True)] if mood == "tense" else []))


# rows of the sheet; new people come after the old ones
PEOPLE = {"player": player, **{n: MATES[n] for n in ("cen", "you", "man")}, **SCENE, "suit": suit, "yang": MATES["yang"], **FRIENDS5, **CLUB6}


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
    figures = [*CAST.values(), *(role_char(n, False) for n in ROLES), SUIT, *CAST5.values(), FAIR[14], FAIR[17], LOOKS[24], LOOKS[25], LOOKS[27], NAMED["seven"], NAMED["cheer"]]
    cast = {c for ch in figures for t in (ch.key, ch.okey) for c in t.values()}
    colours = cast | PALETTE | PALETTE6 | C.ledger(["chars", "people_friends", "portraits_kit", "portraits_plate", "portraits_scene", "portraits_suit", "portraits_cast", "portraits_club", "portraits"], lambda: P.draw_all())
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
        sprite = os.path.join(ART, f"char_{who}.png" if who in CAST else f"crowd_{who}.png")
        if not os.path.exists(sprite):                    # the voice behind the door has no body
            walk[who] = (Img(32, 42), 0, 0)
            continue
        im = Image.open(sprite).convert("RGBA").crop((0, 0, 32, 42))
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
