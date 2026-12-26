"""The visitors of the fair (looks 6..17) and Mr. Hsu: proportions, clothes, colours, bags.

Clothes are hand-placed like the outfits of chars.py, but each at the size of its wearer. `at` names the
column of the body's middle and the row of the hip line; rows below it hang over the legs, columns beside
it are bags and packs, and all of it turns with the body when somebody bends, falls or gets up again.
"""
from __future__ import annotations

from people_heads import FACES
from people_rig import Body
from px import rgb, shade


def trio(a: str, colour: str, light: float = 0.28, dark: float = 0.34) -> dict:
    """Three tones under three letters, e.g. "TtL": base, shade, light."""
    c = rgb(colour)
    return dict(zip(a, (c, shade(c, -dark), shade(c, light))))


def cut(d, u, r, at_d, at_r, at_u=None) -> dict:
    out = {"d": d, "u": u, "r": r, "at": {"d": at_d, "u": at_u or at_d, "r": at_r}}
    for k in "dur":
        if out[k]:
            assert len({len(x) for x in out[k]}) == 1, (k, [(i, len(x)) for i, x in enumerate(out[k])])
    return out


BAG = {"K": rgb("#3a3144"), "k": rgb("#231c2e"), "l": rgb("#6d6678")}
FAIR: dict[int, tuple[str, Body]] = {}


def add(look: int, b: Body) -> None:
    FAIR[look] = b


# --- 6 mother: lilac knit, cream skirt to the ankles, a big canvas bag -------------------------------
TOTE = [".BB..BB.", ".B....B.", "OOOOOOOo", "OOPPOOOo", "OPPPPOOo", "OOPPOOOo", "OOOOOOoo", ".oooooo."]
add(6, Body("mother", FACES["mother"], cut(
    ["..TTSSTT..", ".TLTSSTTt.", "TLTTTTTTTB", "TLTTTTTTTB", "TTTTTTTTtB", "TTTTTTTTtB", "TTtTTTTTtt", "tTTTTTTTtt", ".rrrrrrrr."],
    ["..TTTTTT..", ".TLLTTTTt.", "BLTTTTTTTt", "BLTTTTTTTt", "BTTTTTTTTt", "BTTTTTTTtt", "TTtTTTTTtt", "tTTTTTTttt", ".rrrrrrrr."],
    ["..TTTTS.", ".TLLTTTS", ".TLBTTTT", "TLTBTTTT", "TTTBTTTT", "TTBTTTTt", "tTBTTTTt", "tBTTTTtt", ".rrrrrrr"], (5, 9), (4, 9)),
    ["#f8cfab", "#d8987a"], "#4b2f33", {**trio("TtL", "#9d7fc0"), "B": "#b0774a", "r": "#6b5494"},
    "#ecdfc0", "#a85a48", "#9d7fc0", accents={"R": "#d8604e", "Y": "#f0c04c"}, sl=6, skirt=("#ecdfc0", 6, 7),
    over=cut(TOTE, [r[::-1] for r in TOTE], TOTE, (-3, 4), (7, 3), (11, 4)), stride=0.85))
FAIR[6].okey.update(**{k: v for k, v in trio("Oo", "#d9a65e").items()}, P=rgb("#c9503f"))

# --- 7 father: broad, green polo with a cream band, shorts ------------------------------------------
add(7, Body("father", FACES["father"], cut(
    ["...CCSSSSCC...", ".TTTCCSSCCTTt.", "TLLTTTCCTTTTtt", "TLTTTTCCTTTTTt", "TLTTTTTTTTTTTt", "CCCCCCCCCCCCCc", "CCCCCCCCCCCCCc", "TTTTTTTTTTTTtt",
     "tTTTTTTTTTTttt", ".KKKKKYYKKKKk."],
    ["...CCCCCCCC...", ".TTTTTTTTTTTt.", "TLLTTTTTTTTTtt", "TLTTTTTTTTTTTt", "TLTTTTTTTTTTTt", "CCCCCCCCCCCCCc", "CCCCCCCCCCCCCc", "TTTTTTTTTTTTtt",
     "tTTTTTTTTTTttt", ".KKKKKKKKKKKk."],
    ["...TTTTCC...", "..TLLTTTCC..", ".TLLTTTTTTC.", ".TLTTTTTTTT.", ".TTTTTTTTTTT", ".CCCCCCCCCCC", ".CCCCCCCCCCc", ".TTTTTTTTTTt",
     ".tTTTTTTTTt.", "..KKKKKKKKk."], (7, 10), (6, 10)),
    ["#dca27c", "#ad7056"], "#33293a", {**trio("TtL", "#3f8f5c"), "C": "#f3ead2", "c": "#c8bba6", "Y": "#d9b25a", **BAG},
    "#38446a", "#eee6d6", "#3f8f5c", accents={"g": "#a98672"}, tw=14, th=10, sw=10, leg=8, aw=4, lw=5, shorts=3, sock="#d8d2c8", sl=3))

# --- 8 grandmother: short and round, a perm like a cloud, flowered blouse, handbag ------------------
PURSE = [".KKK.", "K...K", "KKKKK", "KlYlk", "KKKkk"]
add(8, Body("grandma", FACES["grandma"], cut(
    ["...TTSSTT...", ".TLTTTTTTTt.", "TLFTTvTTFTTt", "TTTTFvTTTTTt", "TFTTTvTFTTTt", "TTTTTvTTTTFt", "tTTFTvFTTTtt", ".tTTTTTTTTt."],
    ["...TTTTTT...", ".TLTTTTTTTt.", "TLFTTTTTFTTt", "TTTTFTTTTTTt", "TFTTTTTFTTTt", "TTTTTFTTTTFt", "tTTFTTTTTTtt", ".tTTTTTTTTt."],
    ["...TTTSS..", "..TLTTTTT.", ".TLFTTTTT.", ".TTTTFTTTT", ".TFTTTTFTT", ".TTTFTTTTt", ".tTTTTFTtt", "..tTTTTtt."], (6, 8), (5, 8)),
    ["#eab993", "#bd8266"], "#b8adc0", {**trio("TtL", "#c2487c"), "F": "#ffd9c0", "v": "#8c2f5c", "Y": "#f0c04c", **BAG},
    "#584878", "#3a3144", "#c2487c", accents={"K": "#7a3f58"}, tw=12, th=8, sw=9, leg=5, lw=4, arm=0.85, sl=5, stride=0.8, hunch=1,
    over=cut(PURSE, [r[::-1] for r in PURSE], PURSE, (-4, 3), (3, 2), (9, 3))))

# --- 9 grandfather: flat cap, knitted waistcoat over a shirt, walking stick, bent -------------------
add(9, Body("grandpa", FACES["grandpa"], cut(
    ["..VWWWWV..", ".VLWRRWVv.", "WVLVRRVVvW", "WVLVVVVVvW", "WVVvVVvVvw", "WVVVvvVVvw", "wVVVVVVVvw", ".KKKKKKKk."],
    ["..WWWWWW..", ".VLLVVVVv.", "WVLVVVVVvW", "WVVVVVVVvW", "WVVvVVvVvw", "WVVVvvVVvw", "wVVVVVVVvw", ".KKKKKKKk."],
    ["..WVVWW.", ".VLVVVWR", ".VLVVVVR", "VLVVVVVV", "VVvVVvVV", "VVVvvVVv", "vVVVVVvv", ".KKKKKk."], (5, 8), (4, 8)),
    ["#e3ae88", "#b57a5e"], "#e6e2dc", {**trio("VvL", "#8a5a3c"), "W": "#e9e2cf", "w": "#bdb2a4", "R": "#7c2f3c", **BAG},
    "#7d7a86", "#4a3140", "#e9e2cf", accents={"A": "#6f6a52", "a": "#454338", "B": "#97917a"}, th=8, leg=7, arm=0.95, sl=6, stride=0.75, hunch=2, cane=True))

# --- 10 boy, 11 girl: a head shorter than everybody, large eyes ------------------------------------
PACK = ["........", ".RRRRRR.", "RLRRRRRr", "RRRRRRRr", "RWWWWWRr", "RRRRRRrr", ".rrrrrr."]
add(10, Body("boy", FACES["boy"], cut(
    ["..TSST..", "TRTTTTRt", "TRLYYTRt", "TTTYYTTt", "TTTTTTTt", ".TTTTTt."], PACK,
    ["...TTTT..", ".RRTLTTT.", "RLRTLTTT.", "RRRTTTTTt", "RrrTTTTTt", ".rrtTTTt."], (4, 6), (6, 6), (4, 6)),
    ["#f6c79f", "#d08f6e"], "#3a2b2d", {**trio("TtL", "#5fa3cf"), **trio("Rr", "#d23f43"), "Y": "#fad676", "W": "#f7a38a"},
    "#33426b", "#e8ddc7", "#5fa3cf", accents={"A": "#f4c53f", "a": "#c98236", "B": "#fff0b4", "R": "#c94c28"}, tw=8, th=6, sw=6, leg=5, aw=2, lw=3,
    arm=0.68, hand=2, shorts=2, sl=2, child=True))
FAIR[10].okey["L"] = rgb("#8fc4e2")

add(11, Body("girl11", FACES["girl"], cut(
    ["..WSSW..", ".TWWWWt.", "TLTTTTTt", "TLTTTTTt", ".TTTTTt.", ".WWWWWW."],
    ["..WWWW..", ".TWWWWt.", "TLTTTTTt", "TTTTTTTt", ".TTTTTt.", ".WWWWWW."],
    [".TWWS.", "TLWWWT", "TLTTTT", "TTTTTT", "tTTTTt", "WWWWWW"], (4, 6), (3, 6)),
    ["#ffdcbc", "#dfa07e"], "#5a3730", {**trio("TtL", "#e8799a"), "W": "#fbf0e2"},
    "#fbf0e2", "#c43c40", "#e8799a", accents={"R": "#f05f86"}, tw=8, th=6, sw=6, leg=5, aw=2, lw=3, arm=0.68, hand=2,
    shorts=1, sock="#fbf0e2", sl=2, skirt=("#e8799a", 3, 6), child=True))

# --- 12 stall keeper: towel round the head, indigo apron to the knees, thick bare arms ---------------
add(12, Body("keeper", FACES["keeper"], cut(
    ["...WWSSWW...", ".WWAWSSWAWw.", "WWWAWWWWAWWw", "WWWAAAAAAWWw", "WWAALAAAAAww", "WAALAAAAAAAw", "AAAAAAAAAAAa", "AAPPPPPPPPAa", "AAPYPPPPPPAa",
     ".APPPPPPPPa.", ".AAAAAAAAAa.", ".AAAAAAAAaa.", ".aaaaaaaaaa."],
    ["...WWWWWW...", ".WWAWWWWAWw.", "WWWWAWWAWWWw", "WWWWWAAWWWWw", "WWWWAWWAWWWw", "WWWAWWWWAWWw", "AAAAAYYAAAAa", "AWWWYAAYWWWa", "AWWWWYYWWWWa",
     "A.........a.", "A.........a.", "A.........a.", "............"],
    ["...WWWWS..", "..WWWWWWA.", ".WWWWWAAA.", ".WWWWWWAAA", ".WWWWWAAAA", ".WWWAAAAAA", ".AAAAAAAAA", ".YWWAAPPPA", ".WYWAAPPPA",
     "....AAPPPA", "....AAAAAA", "....AAAAAa", "....aaaaaa"], (6, 9), (5, 9)),
    ["#d2906a", "#9f6249"], "#2b2736", {"W": "#f1ead6", "w": "#c5b9ab", **trio("AaL", "#39568f"), "P": "#2c4272", "Y": "#fad676"},
    "#5b4a4a", "#e0c25a", "#f1ead6", accents={"w": "#c9bda6"}, tw=12, sw=9, aw=4, sl=2, shoe=3, crown=3))

# --- 13 marching band: tall white shako, royal blue with gold, white sash and trousers, boots --------
add(13, Body("band", FACES["band"], cut(
    [".YYTYYTYY.", "YYWTYYTTYY", "TLWWYYTTTt", "TLTWWYTYYt", "TTYYWWYTTt", "TTTTYWWTTt", "TTYYYYWWtt", "TTTTYYTWWt", ".KKKYYKKk."],
    [".YYTTTTYY.", "YYTLTTTTYY", "TLTTTTTWWt", "TLTTTTWWTt", "TTTTTWWTTt", "TTTTWWTTTt", "TTTWWTTTtt", "TTWWTTTttt", ".KKKKKKKk."],
    [".YYYTYY.", ".YYYTTTY", ".LLTTWWY", "TLTTWWTY", "TTTWWTTY", "TTWWTTYY", "tWWTTTTY", "tWTTTTtY", ".KKKKKKY"], (5, 9), (4, 9)),
    ["#f3c29c", "#cf8f6d"], "#3a2a35", {**trio("TtL", "#3f62bf"), "Y": "#f4c94c", "W": "#f8f1de", **BAG},
    "#f1ead6", "#2b2433", "#3f62bf", accents={"A": "#f8f1de", "a": "#c5b9ab", "B": "#ffffff", "R": "#e0433f", "r": "#9c2a38", "Y": "#f4c94c", "y": "#b9822e",
                                              "K": "#2b2433"}, sl=6, shoe=3, leg=9, crown=4, low=(3, 3), nod=0.6))

# --- 14 track athlete: slender, crimson vest with a number, white shorts, high ponytail --------------
add(14, Body("athlete", FACES["athlete"], cut(
    ["..TSST..", "STTSSTTs", "STLTTTTs", ".TTTTTt.", ".TWWWWt.", ".TWKKWt.", ".TWWWWt.", ".TTTTTt.", ".tTTTTt."],
    ["..TSST..", "STTSSTTs", "SsTTTTss", ".LTTTTt.", ".TWWWWt.", ".TWKKWt.", ".TWWWWt.", ".TTTTTt.", ".tTTTTt."],
    ["..TTS.", ".STTTS", "sSTLTT", "TTTTTT", "TTTTTT", "TTTTTt", "TTTTTt", "tTTTTt", "tTTTtt"], (4, 9), (3, 9)),
    ["#e0a57e", "#b06f55"], "#2f2430", {**trio("TtL", "#cf3650"), "W": "#f8f1de", "K": "#2b2433"},
    "#f1ead6", "#f0c23c", "#e0a57e", accents={"W": "#f8f1de", "w": "#c5b9ab"}, tw=8, sw=6, leg=10, aw=2, lw=3, arm=1.05, shorts=3, sl=0, crown=5))

# --- 15 the mascot: an ochre wild cat of the hills, washed too often ---------------------------------
FUR = {**trio("FfL", "#e0a040"), "C": "#f7e7c4", "c": "#d2b48c", "N": "#93522f", "R": "#d2433f", "r": "#8c2536", "Y": "#fad676", "K": "#6e4424"}
add(15, Body("mascot", FACES["mascot"], cut(
    ["..RRRRRRRRRRrr..", ".FFRRRRRRRRrFFf.", ".FFFFCRRrCCFFFf.", "FFFCCCRCrCCCFFFf", "FNFCCCCCCCCCcFNf", "FFFCCCCCCCCCcFFf", "FNFCCCCCCCCCcFNf", "FFFCCCCCCCCCcFFf",
     ".FFFCCCCCCCcFFf.", "..ffFFFFFFFFff.."],
    ["..RRRRRRRRRRrr..", ".FFFFFFKFFFFFFf.", ".FFFNFFKFFNFFFf.", "FFFFNNFKFNNFFFff", "FNFFFFFKFFFFFFNf", "FFNFFNFKFNFFFNFf", "FFFFFNNFNNFFFFff", "FFFFFFFFFFFFFFff",
     ".FFFFFNNNFFFFff.", "..ffFFFFFFFFff.."],
    ["....RRRRRRR...", "...FFRRRRRRr..", "..FFFFFFRRCC..", "..FNFFFFFCCCC.", "N.FNFFNFFCCCCC", "FNFFFFNFFCCCCC", "FFFFNFFFFCCCCC", ".NFFNFFNFCCCCc", "..FFFFFFFFCCc.",
     "...ffFFFFFff.."], (8, 10), (7, 10)),
    ["#e0a040", "#a86f30"], "#e0a040", FUR, "#e0a040", "#c98236", "#e0a040",
    accents={**FUR, "l": "#f6c877", "f": "#a86f30", "D": "#33202a", "G": "#ffffff", "O": "#e8877a", "P": "#5287ad", "B": "#c6e3e6"},
    tw=16, th=10, sw=13, leg=5, aw=5, lw=6, arm=0.8, hand=5, sl=6, stride=0.8, mask=True, headw=24, spots=False, keep=0.75, low=(3, 4), nod=0.6))

# --- 16 alumnus: pale suit over a comfortable belly, the red sash of the guests of honour -------------
add(16, Body("alumnus", FACES["alumnus"], cut(
    ["..JJWWWWJJ..", ".JLJWWWWJYRj", "JLJJJWWJYRRj", "JLJJJWJYRRYj", "JJJJJWYRRYJj", "JJjJJYRRYJJj", "JJJJYRRYjJjj", "JJJYRRYJKJjj", ".JYRRYjJjjj.",
     "..RRY.......", "..RRY.......", "..YYY......."],
    ["..JJJJJJJJ..", ".JYLJJJJJJj.", "JYRYJJJJJJJj", "JYRRYJJJJJJj", "JJYRRYJJJJJj", "JJJYRRYJJJjj", "JJJJYRRYJJjj", "JJJJjYRRYjjj", ".JJJjjYRRYj.",
     "............", "............", "............"],
    ["...JJJWWJ.", "..JLJJJWJ.", ".JLJJJYRWJ", ".JLJJYRRYW", ".JJJYRRYJJ", ".JJYRRYJJJ", ".JYRRYJJJj", ".JRRYJJJJj", ".jRYJJJjj.",
     ".RRY......", ".RRY......", ".YYY......"], (6, 9), (5, 9)),
    ["#f0bd98", "#c98a6c"], "#dcd8d6", {**trio("JjL", "#b3a998"), "W": "#f8f1de", "R": "#d8323c", "Y": "#f4c94c", "K": "#4a4350"},
    "#968b7e", "#5e3a39", "#b3a998", accents={"K": "#b9822e"}, tw=12, sw=9, sl=6, stride=0.9))

# --- 17 photographer: khaki waistcoat full of pockets over black, bucket hat, camera with a long lens -
CAM = ["..gggg....", "ggggggggg.", "KKWOOOWKK.", "KKOOwOOKK.", "KKOOOOOKK.", ".KWOOOWk.."]
CAM_R = [".ggg....", "gggggWW.", "KlKKOWOO", "KKKKOWOO", "kKKKkWW."]
add(17, Body("photo", FACES["photo"], cut(
    ["..VVBBBBVV..", ".VLVBBBBVVv.", "VLVVBBBBVVVv", "VPPVBBBBVPPv", "VPpVBBBBVPpv", "VVVVBBBBVVVv", "VPPPVBBVPPPv", "VPppVBBVPppv", ".vvvvkkvvvv."],
    ["..VVVVVVVV..", ".VLLVVVVVVv.", "VLVVVVVVVVVv", "VVVVVVVVVVVv", "VPPPPPPPPPPv", "VPpppppppppv", "VPPPPPPPPPPv", "VPPPPPPPPppv", ".vvvvvvvvvv."],
    ["...VVVBB..", "..VLVVVBB.", ".VLVVVVVB.", ".VLVVPPPVB", ".VVVVPppVB", ".VVVVVVVVB", ".VVPPPVVVb", ".vVPppVVv.", "..vvvvvvk."], (6, 9), (5, 9)),
    ["#dba27a", "#aa6f54"], "#4a3230", {**trio("VvL", "#b8a878"), "P": "#cbbd90", "p": "#8f8260", "B": "#34303f", "b": "#231c2e", "O": "#4b5a78", "o": "#2f3a54",
                                     "w": "#c6e3e6", "W": "#d8dfe0", "g": "#9aa9b1", **BAG},
    "#3f4a5c", "#8a5a44", "#34303f", accents={**trio("AaB", "#8f9a5a"), "R": "#4a4f38", "r": "#33372a"}, tw=12, sw=9, sl=6, hold=True,
    over=cut(CAM, None, CAM_R, (5, 6), (-2, 7))))
FAIR[17].over.pop("u")

# --- Mr. Hsu, the man who pushed the pram ------------------------------------------------------------
SUIT = Body("suit", FACES["suit"], cut(
    ["..JWRRWJ..", ".JLWRRWJj.", "JLJWRrWJJj", "JLJJRrNNNj", "JLJJRrQQQj", "JJJjWWjJJj", "JJJJKjJJjj", "JjJJjJJJjj", ".JJJjJJjj."],
    ["..JJJJJJ..", ".JLLJJJJj.", "JLJJJJJJJj", "JLJJjJJJJj", "JJJJjJJJJj", "JJJJjJJJjj", "JJJJjJJJjj", "jJJJkJJjjj", ".JJJkJJjj."],
    ["..JJJWR.", ".JLJJJWR", ".JLJJJWR", "JLJJNNJr", "JJJJQQJW", "JJJJJJJK", "jJJJJJJj", "jJJJJJjj", ".JJJJJjj"], (5, 9), (4, 9)),
    ["#f0bf9a", "#c78668"], "#2a2430", {**trio("JjL", "#434866", 0.2, 0.42), "W": "#f8f1de", **trio("Rr", "#a8323f"), "N": "#e2574c", "Q": "#ffffff", "K": "#1f2030", "k": "#1f2030"},
    "#343850", "#241d2d", "#434866", accents={"D": "#c6eef2", "T": "#ffe9d2"}, sl=6, leg=9)

# What the infection changes beyond colour and posture
FAIR[15].key["X"] = rgb("#241d2d")
AFTER = {15: {"heads": FACES["mascot_sick"]}}
