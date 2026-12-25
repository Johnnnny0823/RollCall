"""Marks that float over heads and the small things that fly through the air."""
from __future__ import annotations

from px import Img, ramp

PLASTER, TILE, AWN, LEAF, SKY = ramp("plaster"), ramp("tile"), ramp("awning"), ramp("leaf"), ramp("sky")
WOOD, STEEL, RED, ORG, SKIN = ramp("wood"), ramp("steel"), ramp("red"), ramp("orange"), ramp("skin")


def art(rows, key: dict, outline: bool = True, pad: int = 1) -> Img:
    """Hand-written rows -> sprite with a transparent margin and, if wanted, the house outline."""
    m = pad + (1 if outline else 0)
    w = max(len(r) for r in rows)
    im = Img(w + 2 * m, len(rows) + 2 * m)
    im.ascii(rows, key, m, m)
    if outline:
        im.outline()
    return im


# --------------------------------------------------------------------------
# Marks over heads: shape first, colour second
# --------------------------------------------------------------------------
SEEN = [
    ".WYYO.",
    ".WYYO.",
    ".WYYO.",
    ".WYYO.",
    "..YYO.",
    "..YO..",
    "..YO..",
    "......",
    "..WO..",
    ".WYYO.",
    "..OO..",
]
ASK = [
    "..WWWC..",
    ".WCCCCB.",
    "WCC..CCB",
    "WCB..CCB",
    ".....CCB",
    "....CCB.",
    "...CCB..",
    "...CB...",
    "........",
    "...WC...",
    "...CB...",
]
HEAR = [
    "......EEEE.",
    ".....EFFFFf",
    "..Y.EFxxxFf",
    "...YFFxFFxf",
    "Y..Y.F.FxFf",
    "Y..Y...FxFf",
    "Y..Y..FxFf.",
    "...Y.FFFxf.",
    "..Y..FxFf..",
    ".....FFf...",
    "......f....",
]


def marks() -> dict[str, Img]:
    return {
        "mark_seen": art(SEEN, {"W": AWN[4], "Y": ORG[2], "O": RED[2]}),
        "mark_ask": art(ASK, {"W": PLASTER[4], "C": AWN[3], "B": AWN[1]}),
        "mark_hear": art(HEAR, {"E": SKIN[4], "F": SKIN[3], "f": SKIN[2], "x": SKIN[0], "Y": AWN[3]}),
    }


# --------------------------------------------------------------------------
# Particles.  Pivot is the middle, they spin and drift.
# --------------------------------------------------------------------------
NOTES = [
    ["....AA.", "....AAA", "....A.A", "....A.B", "....A..", ".LAAA..", "LAAAA..", "AAAAB..", ".BBB..."],
    ["...LAAAA", "...AAAAA", "...A...A", "...A...A", "...A...A", ".LAA.LAA", "LAAALAAA", "AAABAAAB", ".BB..BB."],
    ["....A", "....A", "....A", "....A", "....A", ".LAAA", "LAAAA", "AAAAB", ".BBB."],
    ["....AA.", "....AAA", "....A.B", "....AA.", "....AAA", ".LAAA.B", "LAAAA..", "AAAAB..", ".BBB..."],
]
CONFETTI = [
    ["LAA", "AAA", "ABB"],
    [".LA.", "LAAB", ".AB."],
    ["LAAA", ".BBB"],
    ["LA", "AA", "AB", ".B"],
]
LEAVES = [
    ["....LL", "..LLAA", ".LAABA", "LABBA.", "ABAA..", "B....."],
    ["..LA.", ".LAAB", "LAABB", "LABA.", ".AB..", ".B..."],
    [".LL..", "LAAA.", "LAABB", ".ABB.", "..B.."],
    ["..LAA.", ".LAAAB", "LAABB.", ".BB..."],
]
SPLINTERS = [
    ["....LA", "..LAB.", "LAB...", "B....."],
    ["LA...", ".LAB.", "..LAB", "...AB"],
    ["LAAAAB", ".BBB.."],
    [".L.", "LA.", "LAB", ".AB", ".AB", "..B"],
]
SHARDS = [
    ["L...", "LA..", "LAA.", "LAAB"],
    ["..LL", ".LAB", "LAB.", "AB.."],
    ["LLLAA", ".AAB.", "..B.."],
    [".L.", "LAB", ".AB", ".B."],
]
SPARKS = [
    ["..W..", "..Y..", "WYWYW", "..Y..", "..W.."],
    ["Y.O", ".W.", "O.Y"],
    ["YWO", ".O."],
    ["O.", ".Y"],
]
DROPS = [
    [".L.", ".A.", "LAA", "AAB", ".B."],
    ["L...L", ".A.A.", "..L..", ".AAA."],
    ["..AAA..", ".L...A.", "..BBB.."],
]
MOTHS = [
    ["LA...AL", "LAA.AAL", ".AABAA.", "..ABA..", ".AABAA.", ".L...L."],
    ["..LAA..", ".LAAB..", "..ABA..", "...B..."],
]


def bits() -> dict[str, Img]:
    out = {}
    warm = [(AWN[4], AWN[3], AWN[2]), (PLASTER[4], AWN[4], AWN[2]), (AWN[4], ORG[3], ORG[2]), (AWN[4], AWN[3], AWN[2])]
    for i, rows in enumerate(NOTES):
        l, a, b = warm[i]
        out[f"note{i}"] = art(rows, {"L": l, "A": a, "B": b})
    for i, (rows, r) in enumerate(zip(CONFETTI, ((RED[4], RED[3], RED[2]), (AWN[4], AWN[3], AWN[2]), (TILE[5], TILE[4], TILE[3]), (SKY[5], SKY[4], SKY[3])))):
        out[f"confetti{i}"] = art(rows, dict(zip("LAB", r)), False)
    for i, rows in enumerate(LEAVES):                     # 0, 1 banyan leaves; 2, 3 flame tree petals
        r = (LEAF[4], LEAF[3], LEAF[1]) if i < 2 else (ORG[3], RED[3], RED[1])
        out[f"leaf{i}"] = art(rows, dict(zip("LAB", r)), False)
    for i, rows in enumerate(SPLINTERS):
        out[f"splinter{i}"] = art(rows, dict(zip("LAB", (WOOD[5], WOOD[3], WOOD[1]))), False)
    for i, rows in enumerate(SHARDS):
        out[f"glass{i}"] = art(rows, dict(zip("LAB", (STEEL[5], SKY[5], SKY[3]))), False)
    for i, rows in enumerate(SPARKS):
        out[f"spark{i}"] = art(rows, {"W": PLASTER[4], "Y": AWN[3], "O": ORG[2]}, False)
    for i, rows in enumerate(DROPS):
        out[f"drop{i}"] = art(rows, dict(zip("LAB", (SKY[5], SKY[4], SKY[3]))), False)
    for i, rows in enumerate(MOTHS):
        out[f"moth{i}"] = art(rows, dict(zip("LAB", (AWN[4], WOOD[4], WOOD[1]))), False)
    return out
