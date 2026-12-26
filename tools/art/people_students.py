"""Twelve more students (looks 18..29): the corridor in the evening, the festival in the morning.

About half men, half women, nobody a type. Heads they share with the first six looks are recoloured; seven are new.
28 and 29 wear pyjamas and stay in the house.
"""
from __future__ import annotations

from heads import HEADS
from people_cast import cut, trio
from people_faces import FRIENDS, STUDENTS as S
from people_rig import Body
from px import rgb

LOOKS: dict[int, Body] = {}
WHITE = {"W": rgb("#f4f0e4"), "w": rgb("#c4bdb8")}


def add(look: int, head: dict, clothes: dict, skin, hair, cols, pants, shoes, sleeve, **kw) -> None:
    b = Body(f"c{look}", {"up": 0, **head}, clothes, skin, hair, cols, pants, shoes, sleeve, **{"low": (0, 2 + head.get("up", 0)), **kw})
    b.margin = 2
    LOOKS[look] = b


def tee(front=None, broad: bool = False, neck: str = "SS") -> dict:
    """A T-shirt; front: three rows of six for the print."""
    if broad:
        f = front or ["TTTTTT"] * 3
        return cut(["...TT" + neck + "TT...", ".TLTTTTTTTt.", "TLLTTTTTTTTt"] + ["TLT" + r + "TTt" for r in f] + ["TTtTTTTTTTtt", "TTTTTTTTTTtt", ".TTTTTTTTtt."],
                   ["...TTTTTT...", ".TLLTTTTTTt.", "TLLTTTTTTTTt", "TLTTTTTTTTTt", "TTTTTTTTTTTt", "TTTTTTTTTTTt", "TTtTTTTTTTtt", "TTTTTTTTTTtt", ".TTTTTTTTtt."],
                   ["...TTTTS..", "..TLTTTTT.", ".TLLTTTTT.", ".TLTTTTT" + f[0][2] + "T", ".TTTTTTT" + f[1][2] + "T", ".TTTTTTT" + f[2][2] + "t", ".tTTTTTTTt", ".tTTTTTTtt", "..TTTTTTt."],
                   (6, 9), (5, 9))
    f = front or ["TTTTTT"] * 3
    return cut(["..TT" + neck + "TT..", ".TLTTTTTt.", "TL" + f[0] + "Tt", "TL" + f[1] + "Tt", "TT" + f[2] + "Tt", "TTTTTTTTTt", "TTTTTTTTtt", "tTTTTTTTtt", ".TTTTTTTt."],
               ["..TTTTTT..", ".TLLTTTTt.", "TLTTTTTTTt", "TLTTTTTTTt", "TTTTTTTTTt", "TTTTTTTTtt", "TTTTTTTTtt", "tTTTTTTttt", ".TTTTTTTt."],
               ["..TTTTS.", ".TLLTTTT", ".TLTTTT" + f[0][2], "TLTTTTT" + f[1][2], "TTTTTTT" + f[2][2], "TTTTTTTt", "tTTTTTTt", "tTTTTTtt", ".TTTTTTt"], (5, 9), (4, 9))


HOOD = cut([".tTTttTTt.", ".TLTttTTt.", "TLTWTTWTTt", "TLTWTTWTTt", "TTTTTTTTTt", "TTttttttTt", "TTtTTTTtTt", "tTTTTTTTtt", ".ttttttttt"],
           [".ttTTTTtt.", ".TttttttT.", "TLTttttTTt", "TLTTttTTTt", "TTTTTTTTTt", "TTTTTTTTTt", "TTTTTTTTtt", "tTTTTTTttt", ".ttttttttt"],
           [".ttTTTT.", ".tTTLTTT", ".TTLTTTT", "TTLTTTTT", "TTTTTTTT", "TTTTTttt", "TTTTtTTt", "tTTTTTtt", ".ttttttt"], (5, 9), (4, 9))
TRACK = cut(["..TWKKWT..", ".TLTKTTTt.", "WLTTKTTTTw", "WLTTKTTTTw", "WWWWKWWWWw", "TTTTKTTTTt", "TTTTKTTTtt", "tTTTKTTTtt", ".ttttttttt"],
            ["..TWWWWT..", ".TLLTTTTt.", "WLTTTTTTTw", "WLTTTTTTTw", "WWWWWWWWWw", "TTTTTTTTTt", "TTTTTTTTtt", "tTTTTTTttt", ".ttttttttt"],
            ["..TTTWK.", ".TLWWTTK", ".TLWTTTK", "TLTWTTTK", "WWWWWWWK", "TTTTTTTK", "tTTTTTtK", "tTTTTTtK", ".ttttttt"], (5, 9), (4, 9))
STRIPES = cut(["..TTSSTT..", ".TLTTTTTt.", "WWWWWWWWWw", "TLTTTTTTTt", "WWWWWWWWWw", "TTTTTTTTTt", "WWWWWWWWww", "tTTTTTTTtt", ".TTTTTTTt."],
              ["..TTTTTT..", ".TLLTTTTt.", "WWWWWWWWWw", "TLTTTTTTTt", "WWWWWWWWWw", "TTTTTTTTTt", "WWWWWWWWww", "tTTTTTTttt", ".TTTTTTTt."],
              ["..TTTTS.", ".TLLTTTT", ".WWWWWWW", "TLTTTTTT", "WWWWWWWW", "TTTTTTTt", "wWWWWWWw", "tTTTTTtt", ".TTTTTTt"], (5, 9), (4, 9))
OPEN = cut(["..VWSSWV..", ".VLWWWWVv.", "VLVWWWWVVv", "NNNWWWWNNn", "VVVWWWWVVv", "VVVWWWWVVv", "NNNWWWWNNn", "vVVWWWWVvv", ".VvWWWWvv."],
           ["..VVVVVV..", ".VLLVVVVv.", "VLVVVVVVVv", "NNNNNNNNNn", "VVVVVVVVVv", "VVVVVVVVvv", "NNNNNNNNNn", "vVVVVVVvvv", ".VVVVVVvv."],
           ["..VVVVW.", ".VLLVVVW", ".VLVVVVW", "NNNNNNNW", "VVVVVVVW", "VVVVVVvW", "NNNNNNNW", "vVVVVvvW", ".vVVVvvW"], (5, 9), (4, 9))
# buttons, a collar, small stars or moons
PYJAMA = cut(["..WTSSTW..", ".TWTTTTWt.", "TLTTbTTYTt", "TYTTbTTTTt", "TTTTbTTTTt", "TTYTbTYTTt", "TTTTbTTTtt", "tTTYbTTYtt", ".TTTbTTTt.", ".tttttttt."],
             ["..WWWWWW..", ".TWWWWWWt.", "TLTTTTTYTt", "TYTTYTTTTt", "TTTTTTTTTt", "TTYTTTYTTt", "TTTTTTTTtt", "tTTYTTTYtt", ".TTTTTTTt.", ".tttttttt."],
             ["..WWTTS.", ".TTWWTTT", ".TLTTTTb", "TLTYTTTb", "TTTTTTTb", "TYTTTYTb", "tTTTTTTb", "tTTYTTtb", ".TTTTTTt", ".ttttttt"], (5, 9), (4, 9))

add(18, HEADS["crop"], tee(["TWWWWT", "TTWWTT", "TWWWWT"]), ["#c98a64", "#955b46"], "#2b2430", {**trio("TtL", "#5f9a63"), **WHITE},
    "#c9b184", "#4a3140", "#5f9a63", sl=3, shorts=4, sock="#f4f0e4")                                       # he: green T-shirt, sand shorts
add(19, S["bun"], tee(broad=False), ["#f6cda8", "#d2966f"], "#6a3f34", {**trio("TtL", "#f1e4c8"), **WHITE},
    "#c2607c", "#f4f0e4", "#f1e4c8", accents={"A": "#4aa0a8"}, sl=3, shorts=3, lw=3, tw=10)                  # she: hair up, cream shirt, berry shorts
add(20, S["dyed"], HOOD, ["#ffdcbc", "#dfa07e"], "#8fb3d9", {**trio("TtL", "#3f4668"), "W": rgb("#cfd6e6")},
    "#3a3a48", "#f4f0e4", "#3f4668", sl=6)                                                                  # she: hair the colour of washed-out sky, navy hooded top
add(21, S["curly"], tee(["TTTTTT", "NNNNNN", "TTTTTT"], True), ["#a9694c", "#784636"], "#241d26", {**trio("TtL", "#e07a3c"), "N": rgb("#fff0d0")},
    "#4b5a7c", "#33343f", "#e07a3c", accents={"L": "#443844"}, tw=12, sw=9, aw=4, lw=5, sl=4, shorts=4, stride=0.85)                   # he: heavy, orange with a cream band
add(22, S["specs"], STRIPES, ["#eebb92", "#c47f60"], "#33293a", {**trio("TtL", "#3f5f9c"), **WHITE},
    "#8a93a8", "#c94c4c", "#3f5f9c", accents={"F": "#7a3f4c", "W": "#e6f3f2"}, tw=8, sw=7, sl=4, aw=2, lw=3, leg=9, arm=1.05)                       # he: thin, striped, red-rimmed glasses
CUT8 = {k: ([r[1:9] if k != "r" else r[1:] for r in STRIPES[k]] if k != "at" else {"d": (4, 9), "u": (4, 9), "r": (3, 9)}) for k in STRIPES}
LOOKS[22].cut = CUT8
add(23, S["tail"], TRACK, ["#e3ab80", "#b57558"], "#2f2430", {**trio("TtL", "#c04a58"), **WHITE, "K": rgb("#33293a")},
    "#4a3448", "#f4f0e4", "#c04a58", accents={"A": "#f4f0e4"}, sl=6)                                         # she: ponytail, brick-red tracksuit
add(24, S["sweep"], TRACK, ["#f3c29c", "#cf8f6d"], "#a8683a", {**trio("TtL", "#50585f"), "W": rgb("#9fd0b8"), "w": rgb("#6f9f8c"), "K": rgb("#2b2f38")},
    "#50585f", "#9fd0b8", "#50585f", sl=6, leg=9)                                                           # he: copper hair, grey tracksuit with mint stripes
add(25, HEADS["bob"], OPEN, ["#8f5a42", "#67392f"], "#1f1a24", {**trio("VvL", "#d9a441"), **trio("Nn", "#a9553f"), **WHITE},
    "#4f7a8c", "#8a4a3a", "#d9a441", sl=4)                                                                  # she: checked shirt over white
add(26, HEADS["pixie"], tee(["TTRRTT", "TRRRRT", "TTRRTT"], True), ["#f8d3b2", "#d99c7e"], "#7a3a3c", {**trio("TtL", "#8fb8c9"), "R": rgb("#f4f0e4")},
    "#3a4260", "#e0a93c", "#8fb8c9", accents={"A": "#7a3a3c"}, tw=12, sw=9, aw=3, lw=5, sl=4, leg=7, stride=0.85)                          # she: short and round, pale blue
add(27, HEADS["long"], tee(["TTTTTT", "TTYTTT", "TTTTTT"]), ["#d99a72", "#a9674e"], "#4a2f2b", {**trio("TtL", "#5c4a86"), "Y": rgb("#f4cf5a")},
    "#b9a98c", "#f4f0e4", "#5c4a86", sl=3)                                                                  # she: long hair, aubergine shirt
add(28, S["sleepy"], PYJAMA, ["#eab38b", "#c17d5e"], "#3a2b2d", {**trio("TtL", "#7fa3cc"), "W": rgb("#eef3f6"), "Y": rgb("#fbeeb0"), "b": rgb("#4f6d94")},
    "#7fa3cc", "#8a8494", "#7fa3cc", sl=6)                                                                  # he: pale blue with moons
add(29, S["plaits"], PYJAMA, ["#fbe0cc", "#dca690"], "#8a5a3c", {**trio("TtL", "#e8a29c"), "W": rgb("#fff4ea"), "Y": rgb("#fff4ea"), "b": rgb("#b0606a")},
    "#e8a29c", "#fff4ea", "#e8a29c", accents={"A": "#c8505c"}, sl=6)                                         # she: rose with stars, two plaits
