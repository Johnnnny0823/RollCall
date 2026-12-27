"""The sports day of 0.6: vests of three teams, number seven, the cheerleaders.

  c30 blue vest    c31 yellow vest    (red is look 14)      seven: yellow, a big white bib with a 7, short hair
  cheer: red and white, a short pleated skirt over dark shorts

Number seven comes back on the evening of the second day (sick_seven, drawn by the runner of people_mutants.py): the bib and
the yellow must be enough to know them again.
"""
from __future__ import annotations

from heads import HEADS
from people_cast import cut, trio
from people_faces import STUDENTS as S
from people_rig import Body
from px import rgb

WHITE = {"W": rgb("#f8f1de"), "w": rgb("#c5b9ab"), "K": rgb("#2b2433")}
TEAM: dict[int, Body] = {}
NAMED: dict[str, Body] = {}


def vest(front: list[str]) -> dict:
    """A running vest; front: five rows of six for the bib."""
    return cut(["..TSST..", "STTSSTTs"] + ["S" + front[0] + "s"] + ["." + r + "." for r in front[1:]] + [".TTTTTt.", ".tTTTTt."],
               ["..TSST..", "STTSSTTs"] + ["S" + front[0] + "s"] + ["." + r + "." for r in front[1:]] + [".TTTTTt.", ".tTTTTt."],
               ["..TTS.", ".STTTS", "sSTLTT", "TTTTTT", "TTTTTT", "TTTTTt", "TTTTTt", "tTTTTt", "tTTTtt"], (4, 9), (3, 9))


PLAIN = vest(["LTTTTT", "TWWWWt", "TWKKWt", "TWWWWt", "TTTTTt"])
SEVEN = vest(["WWWWWW", "WKKKWt", "WWWKWt", "WWKWWt", "WWKWWt"])
KW = dict(tw=8, sw=6, leg=10, aw=2, lw=3, arm=1.05, shorts=3, sl=0)


def one(name: str, head: dict, clothes: dict, skin, hair: str, colour: str, pants: str, shoes: str, **kw) -> Body:
    b = Body(name, {"up": 0, **head}, clothes, skin, hair, {**trio("TtL", colour), **WHITE}, pants, shoes, skin[0], **{**KW, "low": (0, 2 + head.get("up", 0)), **kw})
    b.margin = 2
    return b


TEAM[30] = one("c30", HEADS["crop"], PLAIN, ["#c98a64", "#955b46"], "#2b2430", "#3f78c9", "#22304e", "#f4f0e4")
TEAM[31] = one("c31", S["tail"], PLAIN, ["#eebb92", "#c47f60"], "#4a332f", "#f0b428", "#2b2b38", "#f4f0e4", accents={"A": "#f4f0e4"})
NAMED["seven"] = one("seven", S["sweep"], SEVEN, ["#dca27c", "#ad7056"], "#2a2230", "#f0b428", "#2b2b38", "#e0433f")
NAMED["cheer"] = Body("cheer", {"up": 0, **S["tail"]}, cut(
    ["..WTSSTW..", ".WTTSSTTw.", "SWTTTTTTws", "SWWWWWWWws", ".TWWWWWWt.", ".TTTTTTTt.", ".TTTTTTTt.", ".WWWWWWWw.", "WTWTWTWTWw"],
    ["..WTTTTW..", ".WTTTTTTw.", "SWTTTTTTws", "SWWWWWWWws", ".TTTTTTTt.", ".TTTTTTTt.", ".TTTTTTTt.", ".WWWWWWWw.", "WTWTWTWTWw"],
    ["..WTTS.", ".WTTTTS", ".SWTTTT", ".SWWWWW", ".TTTWWW", ".TTTTTT", ".TTTTTt", ".WWWWWw", "WTWTWTW"], (5, 9), (4, 9)),
    ["#f3c29c", "#cf8f6d"], "#5a3a30", {**trio("TtL", "#d8384a"), **WHITE}, "#33293a", "#f4f0e4", "#f3c29c", accents={"A": "#d8384a"},
    tw=10, sl=0, shorts=3, lw=3, aw=2, leg=9, skirt=("#d8384a", 3, 6), low=(0, 2))
NAMED["cheer"].margin = 2
