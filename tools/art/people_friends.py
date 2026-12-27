"""The people of 0.5 (docs/M3.md, five): friends in the dormitory, three from another school, and the ones one remembers.

Clothes as in people_cast.py: hand-placed at the size of the wearer, `at` = (column of the middle, row of the hip line).
Every one of them has one colour nobody else wears and one shape that survives at 1x:

  huang yellow, spiky crown    qian magenta, round hair, drumsticks     wei sky blue, long and thin
  su coral, bowl and pack      zhan wine red, broad, slippers              liao/ke/niao lime and charcoal, the same jacket
  jiahao black, hood, mask     manga slate, glasses, notebook           believer sand, long coat, leaflets
  warden moss, keys            teacher white and grey, folder           yandere pale pink, long hair, lunch box
  magician black and white, top hat, cards
"""
from __future__ import annotations

import copy

from people_cast import cut, trio
from people_faces import FRIENDS as F
from people_rig import Body
from px import rgb

BELT = {"K": rgb("#3a3144"), "k": rgb("#231c2e")}
CAST5: dict[str, Body] = {}


def add(b: Body, bare: str | None = None) -> Body:
    """bare: name in heads.HEADS or FRIENDS for bed and bathroom, when hat or hood come off."""
    b.bare, b.margin, b.covered = bare, 2, b.name == "jiahao"
    if b.low == (0, 0):
        b.low = (0, 2 + b.up)
    CAST5[b.name] = b
    return b


# --- Huang: a yellow hooded sweater with a cream band ------------------------------------------------
add(Body("huang", F["huang"], cut(
    [".tTTttTTt.", ".TLTttTTt.", "TLTWTTWTTt", "TLTWTTWTTt", "CCCCCCCCCc", "CCCCCCCCCc", "TTTttttTTt", "tTtTTTTtTt", ".ttttttttt"],
    [".ttTTTTtt.", ".TttttttT.", "TLTttttTTt", "TLTTttTTTt", "CCCCCCCCCc", "CCCCCCCCCc", "TTTTTTTTtt", "tTTTTTTttt", ".ttttttttt"],
    [".ttTTTT.", ".tTTLTTT", ".TTLTTTT", "TTLTTTTT", "CCCCCCCC", "CCCCCCCc", "TTTTtTTt", "tTTTTTtt", ".ttttttt"], (5, 9), (4, 9)),
    ["#eebb92", "#c47f60"], "#4a332f", {**trio("TtL", "#efb52c"), "C": "#f8f1de", "c": "#cbbda4", "W": "#fff6dc"},
    "#4b5a7c", "#8a4a3a", "#efb52c", sl=6))

# --- Qian: magenta T-shirt with a drum on it, two sticks in the back pocket ---------------------------
STICKS_U = ["y.....y", ".y...y.", ".Y...Y.", "..Y.Y..", "..Y.Y..", "...Y...", "...Y..."]
STICKS_R = ["yy......", ".Yy.....", "..YY....", "...YY...", "....YY..", "........"]
add(Body("qian", F["qian"], cut(
    ["..TTSSTT..", ".TLTTTTTt.", "TLTTCCTTTt", "TLTCttCTTt", "TTTCttCTTt", "TTTTCCTTTt", "TTTTTTTTtt", "tTTTTTTTtt", ".TTTTTTTt."],
    ["..TTTTTT..", ".TLLTTTTt.", "TLTTTTTTTt", "TLTTTTTTTt", "TTTTTTTTTt", "TTTTTTTTtt", "TTTTTTTTtt", "tTTTTTTttt", ".TTTTTTTt."],
    ["..TTTTS.", ".TLLTTTT", ".TLTTTTC", "TLTTTTTC", "TTTTTTTC", "TTTTTTTC", "tTTTTTTt", "tTTTTTtt", ".TTTTTTt"], (5, 9), (4, 9)),
    ["#c98a64", "#955b46"], "#38262d", {**trio("TtL", "#d63f86"), "C": "#fbe9d2", "Y": "#e2b06a", "y": "#fbe3b0"},
    "#3a3f5f", "#f1ead6", "#d63f86", accents={"R": "#f4cf5a", "r": "#c08a36", "L": "#6a4a50"}, sl=4, crown=4,
    over={"u": STICKS_U, "r": STICKS_R, "at": {"u": (3, 6), "r": (7, 4)}}))

# --- Wei: tall; a sky blue basketball vest over white, shorts to the knee ------------------------------
add(Body("wei", F["wei"], cut(
    ["..WWSSWW..", ".WTWWWWTw.", "WWTTWWTTww", "WTLTTTTTtw", "WTLTWWTTtw", "WTTTTWTTtw", "wTTTWWTTtw", ".TTTTTTTt.", ".TTTTTTTt."],
    ["..WWWWWW..", ".WTTWWTTw.", "WWTTTTTTww", "WTLTWWTTtw", "WTLTTWTTtw", "WTTTWWTTtw", "wTTTTTTTtw", ".TTTTTTTt.", ".TTTTTTTt."],
    ["..WWWWS.", ".WWTWWWW", ".WTTTTWW", "WWTTTTTT", "WWTTTTTT", "WTTTTTTt", "wTTTTTTt", ".TTTTTtt", ".TTTTTTt"], (5, 9), (4, 9)),
    ["#dca27c", "#ad7056"], "#2e2734", {**trio("TtL", "#4fb0e4"), "W": "#f4f1e6", "w": "#c3bfc4"},
    "#2f5f9c", "#f4f1e6", "#f4f1e6", leg=10, lw=4, arm=1.1, sl=3, shorts=5, sock="#f4f1e6"))

# --- Su: coral knitted vest over a white shirt, a brown pack on both shoulders --------------------------
add(Body("su", F["su"], cut(
    ["..WWSSWW..", ".PTWWWWTP.", "WPTTWWTTPw", "WPLTTTTTPw", "WPTTTTTTPw", "WTTTTTTTtw", "wTTTTTTttw", ".tTTTTTtt.", ".KKKKKKKk."],
    ["..WWWWWW..", ".QPPPPPPp.", "WPQPPPPPpw", "WPQPPPPPpw", "WPPPPPPPpw", "WPPYYYYPpw", "wPQPPPPPpw", ".PPPPPPpp.", ".KppppppK."],
    ["....WWWS.", "..QPTWWWW", ".QPPPTTWW", "PQPPPTTTT", "PQPPPLTTT", "PPPPPTTTT", "PPPPpTTTt", ".pppptTtt", "...KKKKKk"], (5, 9), (5, 9)),
    ["#f8d3b2", "#d99c7e"], "#2f2a3c", {**trio("TtL", "#ee7b62"), "W": "#f6f2e6", "w": "#c2bdc6", **trio("PpQ", "#8a5a3c"), "Y": "#e0b45c", **BELT},
    "#59617c", "#4a3140", "#f6f2e6", accents={"F": "#4a3a52", "W": "#e2f1f2"}, leg=7, arm=0.92, sl=6))

# --- Zhan: broad, a washed-out brown T-shirt, checked shorts, blue and white slippers --------------------
add(Body("zhan", F["zhan"], cut(
    ["...TTSSTT...", ".TLTTSSTTTt.", "TLLTTTTTTTTt", "TLTTTTTTTTTt", "TTTTTTTtTTTt", "TTTTTTTTTTTt", "TTtTTTTTTTtt", "TTTTTTTTTTtt", ".TTTTTTTTTt.", ".tTTTTTTTtt."],
    ["...TTTTTT...", ".TLLTTTTTTt.", "TLLTTTTTTTTt", "TLTTTTTTTTTt", "TTTTTTTTTTTt", "TTTTTTTTTTTt", "TTtTTTTTTTtt", "TTTTTTTTTTtt", ".TTTTTTTTTt.", ".tTTTTTTTtt."],
    ["...TTTTS..", "..TLTTTTT.", ".TLLTTTTT.", ".TLTTTTTTT", ".TTTTTTTTT", ".TTTTTTTTt", ".tTTTTTTTt", ".tTTTTTTtt", "..TTTTTTt.", "..tTTTTtt."], (6, 9), (5, 9)),
    ["#d99a72", "#a9674e"], "#3b2e33", {**trio("TtL", "#8a4152")},
    "#6f8a9c", "#3f74c4", "#8a4152", accents={"A": "#4a90c8", "a": "#2f5a86"}, tw=12, sw=9, aw=4, lw=4, sl=4, shorts=4, stride=0.85, hunch=1))


# --- The three from another school: lime jackets with charcoal sleeves, white band, a white arrow on the back --
JACKET = {**trio("TtL", "#b7cf37"), "W": "#f8f5e2", "w": "#c6c7b4", "K": "#33343f", "k": "#22222c", "D": "#3f414e"}
TEAM = dict(pants="#3a3d4c", sleeve="#4b4e60")
add(Body("liao", F["liao"], cut(
    ["...KKDDKK...", ".TLTTKKTTTt.", "TLTTTKTTTTTt", "TLTTTKTTTTTt", "WWWWWKWWWWWw", "WWWWWKWWWWWw", "TTTTTKTTTTtt", "TTTTTKTTTTtt", ".KKKKKKKKKk."],
    ["...KKKKKK...", ".TLLTTTTTTt.", "TLTTTTTTTTTt", "TLTTWTTTWTTt", "TTTTTWTWTTTt", "TTTTTTWTTTTt", "TTTTTTTTTTtt", "TTTTTTTTTTtt", ".KKKKKKKKKk."],
    ["...TTTKK..", "..TLTTTTK.", ".TLLTTTTK.", ".TLTTTTTTK", ".WWWWWWWWK", ".WWWWWWWWK", ".TTTTTTTtK", ".tTTTTTTtK", "..KKKKKKKk"], (6, 9), (5, 9)),
    ["#d2906a", "#9f6249"], "#2b2530", JACKET, TEAM["pants"], "#f4f1e6", TEAM["sleeve"], tw=12, sw=9, aw=4, lw=5, sl=6))
add(Body("ke", F["ke"], cut(
    ["..KDDDDK..", ".TKDDDDKt.", "TLTDDDDTTt", "TLTDDDDTTt", "WWWDDDDWWw", "WWWDDDDWWw", "TTTDDDDTtt", "tTTDDDDTtt", ".KKDDDDKk."],
    ["..KKKKKK..", ".TLLTTTTt.", "TLTTTTTTTt", "TLTWTTWTTt", "TTTTWWTTTt", "TTTTTTTTTt", "TTTTTTTTtt", "tTTTTTTttt", ".KKKKKKKk."],
    ["..TTTKD.", ".TLTTTKD", ".TLTTTTD", "TLTTTTTD", "WWWWWWWD", "WWWWWWWD", "TTTTTTtD", "tTTTTTtD", ".KKKKKkD"], (5, 9), (4, 9)),
    ["#f3c8a4", "#cc8c6c"], "#5a4038", JACKET, TEAM["pants"], "#33343f", TEAM["sleeve"], accents={"W": "#f8f5e2"}, leg=10, arm=1.05, sl=6))
add(Body("niao", F["niao"], cut(
    ["..TKKKKT..", ".TLTKTTTt.", "TLTTKTTTTt", "TLTTKTTTTt", "WWWWKWWWWw", "WWWWKWWWWw", "TTTTKTTTtt", "tTTTKTTTtt", ".KKKKKKKk."],
    ["..TKKKKT..", ".TLLTTTTt.", "TLTTTTTTTt", "TLTWTTWTTt", "TTTTWWTTTt", "TTTTTTTTTt", "TTTTTTTTtt", "tTTTTTTttt", ".KKKKKKKk."],
    ["..TTTKK.", ".TLLTTTK", ".TLTTTTK", "TLTTTTTK", "WWWWWWWK", "WWWWWWWK", "TTTTTTtK", "tTTTTTtK", ".KKKKKKk"], (5, 9), (4, 9)),
    ["#eab38b", "#c17d5e"], "#7a4a34", JACKET, TEAM["pants"], "#d8503f", TEAM["sleeve"], leg=7, sl=6))

# --- Jia-Hao: everything black, everything a size too large --------------------------------------------
BLACK = trio("TtL", "#34323f", 0.22, 0.42)
add(Body("jiahao", F["jiahao"], cut(
    ["..tTTTTTTt..", ".TLTtttTTTt.", "TLLTlTTlTTTt", "TLTTlTTlTTTt", "TLTTTTTTTTTt", "TTTttttttTTt", "TTtTTTTTTtTt", "TTTTTTTTTTtt", "tTTTTTTTTttt", ".tttttttttt."],
    ["..tTTTTTTt..", ".TLTTTTTTTt.", "TLLTTTTTTTTt", "TLTTTTTTTTTt", "TLTTTTTTTTTt", "TTTTTTTTTTTt", "TTTTTTTTTTtt", "TTTTTTTTTTtt", "tTTTTTTTTttt", ".tttttttttt."],
    ["..tTTTTt..", ".tTLTTTTT.", ".TLLTTTTT.", ".TLTTTTTlT", ".TLTTTTTTT", ".TTTTTtttt", ".TTTTTtTTt", ".TTTTTTTTt", "..tTTTTTt.", "..ttttttt."], (6, 9), (5, 9)),
    ["#f0c4a0", "#c78a6c"], "#201c28", {**BLACK, "l": "#8d8a9c"}, "#2a2833", "#f1ead6", "#34323f",
    accents={**dict(zip("AaB", (BLACK["T"], BLACK["t"], rgb("#565368")))), "Q": "#1d1b26", "q": "#3f3d4c", "eye": "#2a1c2a"},
    tw=12, sw=9, aw=4, lw=5, sl=7), "crop")

CAST5["jiahao"].rim = rgb("#8a88a8")

# --- Manga: slate shirt open over a T-shirt with a burst on it, the notebook always in hand ---------------
NOTE_D = ["YYYYYYy", "YCCCCYy", "YCRRCYy", "YYYYYYy", "yyyyyyy"]
NOTE_R = ["YY...", "PYY..", "PPYYy", ".PPYy", "..PPy"]
add(Body("manga", F["manga"], cut(
    ["..VWWWWV..", ".VLWWWWVv.", "VLVWRWWVVv", "VLVRRRWVVv", "VVVWRRRVVv", "VVVWWRWVVv", "VVVWWWWVvv", "vVVWWWWVvv", ".VvWWWWvv."],
    ["..VVVVVV..", ".VLLVVVVv.", "VLVVVVVVVv", "VLVVVVVVVv", "VVVVVVVVVv", "VVVVvVVVvv", "VVVVvVVVvv", "vVVVvVVvvv", ".VVVvVVvv."],
    ["..VVVVW.", ".VLLVVVW", ".VLVVVWR", "VLVVVVRR", "VVVVVVWR", "VVVVVVWW", "vVVVVVvW", "vVVVVvvW", ".vVVVvvW"], (5, 9), (4, 9)),
    ["#f3cba8", "#cf906f"], "#3a2f3a", {**trio("VvL", "#6b7fae"), "W": "#f4ecd8", "R": "#d8493f", **trio("Yy", "#e8a83a"), "C": "#fff3cc", "P": "#fbf6e6"},
    "#7a6a58", "#c94c4c", "#6b7fae", accents={"F": "#2b2736", "W": "#ffffff", "w": "#a9cdd8"}, hunch=2, sl=4, hold=True,
    over=cut(NOTE_D, None, NOTE_R, (3, 4), (-3, 4))))
CAST5["manga"].over.pop("u")

# --- The believer: a plain sand-coloured coat to the knees, white leaflets ---------------------------------
LEAF_D = ["..WWWWW", ".WWwwWW", "WWWWWWw", "WwwwWWw", "WWWWWw.", "WwwWWw.", "WWWWW.."]
LEAF_R = ["..WWw", ".WWWw", "WWWw.", "WWww.", "Ww..."]
add(Body("believer", F["believer"], cut(
    ["..CCWWCC..", ".TCCWWCCt.", "TLTCCCCTTt", "TLTTCCTTTt", "TLTTbTTTTt", "TTTTbTTTTt", "TTTTbTTTtt", "TtTTbTTtTt", "TTTTbTTTTt", "TTTTbTTTTt", "TTTTbTTTTt", "TTTT.TTTTt", "TTTt.TTTtt", "tttt.ttttt"],
    ["..CCCCCC..", ".TCCCCCCt.", "TLTTTTTTTt", "TLTTTTTTTt", "TLTTTTTTTt", "TTTTTTTTTt", "tttttttttt", "TTTTTTTTTt", "TTTTtTTTTt", "TTTTtTTTTt", "TTTTtTTTTt", "TTTTtTTTTt", "TTTTtTTTtt", "ttttttttt."],
    ["..CCCCW.", ".TCCCCCC", ".TLTTTTC", "TLTTTTTb", "TLTTTTTb", "TTTTTTTb", "TTTTTTTb", "tTTtTTTb", "TTTTTTTb", "TTTTTTTb", "TTTTTTTT", "TTTTTTTT", "TTTTTTTt", "tttttttt"], (5, 9), (4, 9)),
    ["#ecc4a2", "#b98468"], "#5a4a48", {**trio("TtL", "#c9b184"), "C": "#9d8660", "b": "#7d6848", "W": "#f8f5ea", "w": "#b9b4b0"},
    "#5a5058", "#3a3144", "#c9b184", accents={"W": "#ffffff"}, th=9, leg=9, sl=6, stride=0.8, hold=True,
    over=cut(LEAF_D, None, LEAF_R, (3, 5), (-3, 4))))
CAST5["believer"].over.pop("u")

# --- The warden: moss green cardigan, a ring of keys at the hip that is heard before she or he is seen ---------
KEYS_D = [".yYy...", ".Y.Y...", ".yYy...", "YY.YY..", "Y..Y.Y.", "YY.Y.YY"]
KEYS_R = [".yYy.", ".Y.Y.", ".yYy.", "YY.Y.", "Y..YY", "YY.Y."]
add(Body("warden", F["warden"], cut(
    ["...VWWWWV...", ".VLVWWWWVVv.", "VLLVWWwWVVVv", "VLVVWWWWVVVv", "VVVVVWwVVVVv", "VVVVVBVVVVVv", "VvvvVVVvvvVv", "VvVVVBVvVVvv", ".VVVVVVVVvv.", ".vvvvvvvvvv."],
    ["...VVVVVV...", ".VLLVVVVVVv.", "VLLVVVVVVVVv", "VLVVVVVVVVVv", "VVVVVVVVVVVv", "VVVVVVVVVVVv", "VVvVVVVVVvVv", "VVvVVVVVVvvv", ".VVVVVVVVvv.", ".vvvvvvvvvv."],
    ["...VVVWW..", "..VLVVVWW.", ".VLLVVVVW.", ".VLVVVVVVW", ".VVVVVVVVW", ".VVVVVVVVB", ".VVVVvvvVv", ".vVVVvVVvv", "..VVVVVVv.", "..vvvvvvv."], (6, 9), (5, 9)),
    ["#e6b48e", "#b57f61"], "#5b4a4c", {**trio("VvL", "#5f8a62"), "W": "#f4ecd8", "w": "#c6b9a6", "B": "#e8c25a", "Y": "#f7d469", "y": "#b9822e"},
    "#5d4a5e", "#3a2f38", "#5f8a62", accents={"F": "#7d4a4a", "W": "#e2f1f2", "G": "#c9c5cc", "Y": "#f0c65a"}, tw=12, sw=9, leg=7, lw=4, sl=6, stride=0.85,
    over=cut(KEYS_D, [r[::-1] for r in KEYS_D], KEYS_R, (-2, 1), (4, 1), (9, 1))))

# --- The teacher: a shirt slept in, the tie hangs open, a green folder under the arm ---------------------------
FOLD_D = ["GGGGGGg", "GMMMMGg", "GMmmMGg", "GGGGGGg", "GGGGGGg", "ggggggg"]
FOLD_R = ["GMg..", "GMMg.", "GGMMg", "GGGGg", ".GGGg", "..ggg"]
add(Body("teacher", F["teacher"], cut(
    ["..WWSSWW..", ".TTNWWNTt.", "TTTTNNTTTt", "TTTTNnTTTt", "TTtTNnTTTt", "TTTTTNnTTt", "TTTTTNntTt", "tTTTTNnttt", ".KKKYYKKk."],
    ["..WWWWWW..", ".TTTTTTTt.", "TTTTTTTTTt", "TTTTtTTTTt", "TTtTtTTTTt", "TTTTTTtTTt", "TTTtTTTTtt", "tTTTTTtttt", ".KKKKKKKk."],
    ["..WWWWS.", ".TTTTTWN", ".TTTTTTN", "TTTTTTTN", "TTTtTTTN", "TTTTTTTN", "tTTTTTtN", "tTTTTttt", ".KKKKKKY"], (5, 9), (4, 9)),
    ["#e8b894", "#b57d60"], "#3f3840", {**trio("Tt", "#dfe2e2", 0, 0.26), "W": "#ffffff", **trio("Nn", "#3d5a8c"), **trio("Gg", "#3f9a84"), "M": "#f8f1de", "m": "#b0a89c",
                                     "Y": "#d9b25a", **BELT},
    "#70707e", "#3a2f33", "#dfe2e2", accents={"z": "#a8776c"}, leg=9, sl=4, hunch=2, hold=True, over=cut(FOLD_D, None, FOLD_R, (3, 4), (-3, 4))))
CAST5["teacher"].over.pop("u")

# --- The gentle one: pale pink cardigan, long navy skirt, a lunch box tied into a red cloth ------------------------
BOX_D = [".RR.RR.", "..RrR..", "RRRrRRr", "RWRRRWr", "RRRWRRr", "rrrrrrr"]
BOX_R = ["RR.R..", ".RrRR.", "RRrRRr", "RWRRWr", "rrrrrr"]
add(Body("yandere", F["yandere"], cut(
    ["..PWWWWP..", ".PQWNNWPp.", "PQPWNNWPPp", "PQPPWWPPPp", "PPPPbPPPPp", "PPPPPPPPPp", "PPPPbPPPpp", "pPPPPPPPpp", ".ppppppppp"],
    ["..PPPPPP..", ".PQQPPPPp.", "PQPPPPPPPp", "PQPPPPPPPp", "PPPPPPPPPp", "PPPPPPPPpp", "PPPPPPPPpp", "pPPPPPPppp", ".ppppppppp"],
    ["..PPPWW.", ".PQQPPWN", ".PQPPPPN", "PQPPPPPW", "PPPPPPPb", "PPPPPPPP", "pPPPPPPb", "pPPPPPpp", ".ppppppp"], (5, 9), (4, 9)),
    ["#fbe0cc", "#dca690"], "#2c2338", {**trio("PpQ", "#efb6c0"), "W": "#fbf6ee", "R": "#c8384c", "N": "#3f4672", "r": "#8c2540", "b": "#b9788a"},
    "#f0dccf", "#4a2f3a", "#efb6c0", accents={"R": "#c8384c"}, sl=6, skirt=("#3f4672", 5, 7), stride=0.8, hold=True,
    over=dict(cut(BOX_D, None, BOX_R, (3, 4), (-3, 3)))))
CAST5["yandere"].over.pop("u")
CAST5["yandere"].okey.update(P=rgb("#efb6c0"))

# --- The magician: waistcoat, white sleeves, red bow, a fan of cards -----------------------------------------------
CARD_D = ["..C..C..", ".CCcCCc.", "CRCcCKCc", "CCCcCCCc", ".CCcCCc.", "..CcCc.."]
CARD_R = [".C.C..", "CRcCc.", "CCcKCc", ".CcCCc", "..CCc."]
add(Body("magician", F["magician"], cut(
    ["..WWWWWW..", ".VRRrRRVw.", "WVLWrWVVvw", "WVLWWWVVvw", "WVVVWVVVvw", "WVVVYVVVvw", "wVVVYVVvvw", ".VVvYvVvv.", ".vKKKKKKv."],
    ["..WWWWWW..", ".VLLVVVVw.", "WVLVVVVVvw", "WVLVVVVVvw", "WVVPPPPVvw", "WVVVYYVVvw", "wVVVVVVvvw", ".VVVVVVvv.", ".vKKKKKKv."],
    ["..WWWWW.", ".WVVVWRR", ".WLVVVWr", "WWLVVVVW", "WVLVVVVV", "WVVPVVVY", "wVVVPVVY", ".vVVVVvv", ".KKKKKKk"], (5, 9), (4, 9)),
    ["#f0bf98", "#c5866a"], "#6a3f34", {**trio("VvL", "#3b3550", 0.24, 0.42), "W": "#f8f5ea", "w": "#c4bfca", **trio("Rr", "#d23548"), "Y": "#f0c65a", "P": "#8a5ab8",
                                     "C": "#fffaf0", "c": "#a59fb0", **BELT},
    "#3a3448", "#231c2e", "#f8f5ea", accents={**trio("AaB", "#3b3550", 0.3, 0.42), "R": "#d23548", "r": "#8f2440"}, leg=9, sl=6, hold=True, low=(1, 4),
    over=cut(CARD_D, None, CARD_R, (3, 5), (-3, 5))), "crop")
CAST5["magician"].over.pop("u")
CAST5["magician"].okey["R"], CAST5["magician"].okey["K"] = rgb("#d23548"), rgb("#2b2436")

# --- Brown Bear, the hacker of the info club: a brown hooded sweater with a cream pocket, slippers -----------------
add(Body("net_head", F["net_head"], cut(
    ["..tTTttTTt..", ".TLTCttCTTt.", "TLLTCTTCTTTt", "TLTTCTTcTTTt", "TLTTTTTTTTTt", "TTTCCCCCCTTt", "TTCCCCCCCcTt", "TTCccccccctt", "tTTTTTTTTttt", ".tttttttttt."],
    ["..tTTTTTTt..", ".TLttttttTt.", "TLLTttttTTTt", "TLTTTttTTTTt", "TLTTTTTTTTTt", "TTTTTTTTTTTt", "TTTTTTTTTTtt", "TTTTTTTTTTtt", "tTTTTTTTTttt", ".tttttttttt."],
    ["..ttTTTt..", ".ttTLTTCT.", ".TtLTTTCT.", ".TLTTTTTTT", ".TLTTTTTTT", ".TTTTTCCCC", ".TTTTCCCCc", ".TTTTTcccc", "..tTTTTTt.", "..ttttttt."], (6, 9), (5, 9)),
    ["#f0c4a0", "#c78a6c"], "#6e4128", {**trio("TtL", "#a8703f"), "C": "#f0dfc0", "c": "#c4a883"}, "#4a4d63", "#e9e4da", "#a8703f",
    accents={"F": "#2b2736", "W": "#ffffff", "w": "#a9cdd8", "A": "#f0c4a0", "a": "#c78a6c"}, tw=12, sw=9, aw=4, lw=5, sl=7))
CAST5["net_red"] = copy.copy(CAST5["net_head"])           # the same person with company
CAST5["net_red"].key = {**CAST5["net_head"].key, "A": rgb("#ee4a3c"), "a": rgb("#b92f34"), "b": rgb("#e8756a")}

# --------------------------------------------------------------------------
# The three who can be infected. What they carried is gone; the clothes say who it was
# --------------------------------------------------------------------------
TURNED: dict[str, Body] = {n: CAST5[n].infected(over={}) for n in ("jiahao", "manga", "believer")}
TURNED["jiahao"].rim = rgb("#8b98a4")
TURNED["jiahao"].key["S"] = TURNED["jiahao"].key["s"]    # the strip of face in shadow, so that the eyes stand out
# two leaflets still stick out of the pocket
TURNED["believer"].over = dict(cut([".WWW", "WWwW", "WwWW", "bbbb"], None, [".WWW", "WWwW", "WwWW", "bbbb"], (-1, 4), (1, 4)))
TURNED["believer"].over.pop("u")
