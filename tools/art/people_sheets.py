"""Puts the people of 0.4 on sheets: the visitors of the fair, what becomes of them, Mr. Hsu, the mutants.

  python tools/art/people_sheets.py               all new sheets (chars.py calls build() as well)
  python tools/art/people_sheets.py review DIR    contact sheet and night test, drawn afresh

ROLLCALL_ART_OUT=<folder> sends pictures to <folder>/art and tables to <folder>/data instead of game/.
"""
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import px  # noqa: E402

if os.environ.get("ROLLCALL_ART_OUT"):
    px.ART = os.path.join(os.environ["ROLLCALL_ART_OUT"], "art")
    px.DATA = os.path.join(os.environ["ROLLCALL_ART_OUT"], "data")

import people_rig as rig  # noqa: E402
from people_cast import AFTER, FAIR, SUIT  # noqa: E402
from people_friends import CAST5, TURNED  # noqa: E402
from people_sport import NAMED, TEAM  # noqa: E402
from people_students import LOOKS  # noqa: E402
from people_mutants import MUTANTS  # noqa: E402
from px import Img  # noqa: E402

FW, FH = rig.FW, rig.FH
NEVER_SICK = (10, 11)                   # children: neither infected nor dead, see docs/CONTRACT.md 9


def cast() -> dict:
    """{sheet name: (table, function that draws one frame)}"""
    out = {}

    def person(b):
        return lambda a, d, i, n: rig.draw(b, a, d, i, n)
    for look, b in FAIR.items():
        out[f"crowd_c{look}"] = ("crowd", person(b))
        if look not in NEVER_SICK:
            out[f"sick_c{look}"] = ("sick", person(b.infected(**AFTER.get(look, {}))))
    out.update({f"crowd_{n}": ("crowd", person(b)) for n, b in CAST5.items()})
    out.update({f"sick_{n}": ("sick", person(b)) for n, b in TURNED.items()})
    out.update({f"crowd_c{n}": ("crowd", person(b)) for n, b in LOOKS.items()})
    for look, b in TEAM.items():
        out[f"crowd_c{look}"], out[f"sick_c{look}"] = ("crowd", person(b)), ("sick", person(b.infected(keep=0.8)))
    out.update({f"crowd_{n}": ("crowd", person(b)) for n, b in NAMED.items()})
    out["sick_cheer"] = ("sick", person(NAMED["cheer"].infected(keep=0.8)))
    out["crowd_suit"] = ("crowd", person(SUIT))
    out["sick_suit"] = ("sick", person(SUIT.infected()))
    out.update({f"sick_{n}": ("sick", f) for n, f in MUTANTS.items()})
    return out


def sheet(draw, anims: dict, one_way) -> Img:
    rows = sum(1 if a in one_way else 3 for a in anims)
    out, r = Img(FW * 8, FH * rows), 0
    for a, n in anims.items():
        for d in (["r"] if a in one_way else ["d", "u", "r"]):
            for i in range(n):
                out.a[r * FH:(r + 1) * FH, i * FW:(i + 1) * FW] = draw(a, d, i, n).a
            r += 1
    return out


def build(only=None) -> list[str]:
    from chars import CROWD_ANIMS, SICK_ANIMS
    from chars_acts import ONE_WAY
    done = []
    for name, (table, draw) in cast().items():
        if only and name not in only:
            continue
        sheet(draw, CROWD_ANIMS if table == "crowd" else SICK_ANIMS, ONE_WAY).save(f"{name}.png")
        done.append(name)
    return done


# --------------------------------------------------------------------------
# For the eye
# --------------------------------------------------------------------------
def table(people, picks, path: str, scale: int, bg=(96, 120, 112), dark: float = 1.0) -> None:
    """people: rows of [(drawer, picks)]; picks: (animation, direction, frame, frames)."""
    from PIL import Image
    w = max(len(cells) for cells in people)
    out = Img(w * FW, len(people) * FH, bg)
    for y, cells in enumerate(people):
        for x, cell in enumerate(cells):
            if cell:
                draw, a, d, i, n = cell
                out.blit(draw(a, d, i, n), x * FW, y * FH)
    im = Image.fromarray(out.a[:, :, :3])
    if dark < 1.0:
        import numpy as np
        a = np.asarray(im).astype(np.float32) * dark
        a *= np.array([0.86, 0.96, 1.18], np.float32)      # the lamp is out: a cold rest of light
        im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.resize((im.width * scale, im.height * scale), Image.NEAREST).save(path)


def review(folder: str, names=None) -> None:
    import chars as C
    who = cast()
    look = [("idle", "d", 0, 4), ("idle", "u", 0, 4), ("idle", "r", 0, 4), ("walk", "d", 1, 8), ("walk", "r", 2, 8)]
    ill = [("idle", "d", 0, 6), ("idle", "u", 0, 6), ("idle", "r", 0, 6), ("walk", "d", 1, 8), ("walk", "r", 2, 8)]
    old = {f"crowd_{n}": (lambda c: lambda a, d, i, n: C.draw(c, a, d, i, n))(C.crowd_char(s, False)) for n, s in C.CROWD.items()}
    old.update({f"sick_{n}": (lambda c: lambda a, d, i, n: C.draw(c, a, d, i, n))(C.crowd_char(s, True)) for n, s in C.CROWD.items()})
    draws = {**old, **{n: f for n, (_, f) in who.items()}}
    order = [f"c{i}" for i in range(6, 18)] + ["suit"]
    mutants = ["runner", "wailer", "breaker"]
    rows = []
    for a in range(0, len(order), 4):
        group = order[a:a + 4]
        rows.append([(draws[f"crowd_{n}"], *q) for n in group for q in look])
        rows.append([(draws[f"sick_{n}"], *q) if f"sick_{n}" in draws else None for n in group for q in ill])
    own = {"runner": ("run", 0, 8), "wailer": ("wail", 1, 4), "breaker": ("bang", 1, 4)}
    rows.append([(draws[f"sick_{n}"], *q) for n in mutants for q in ill] + [(draws[f"sick_{n}"], own[n][0], "d", *own[n][1:]) for n in mutants])
    table(rows, None, os.path.join(folder, "contact.png"), 4)
    names = [f"c{i}" for i in (0, 1, 3)] + order + mutants
    night = [[(draws[f"crowd_{n}"], "idle", "d", 0, 4) if f"crowd_{n}" in draws else None for n in names], [(draws[f"sick_{n}"], "idle", "d", 0, 6) if f"sick_{n}" in draws else None for n in names],
             [(draws[f"crowd_{n}"], "walk", "r", 2, 8) if f"crowd_{n}" in draws else None for n in names], [(draws[f"sick_{n}"], "walk", "r", 2, 8) if f"sick_{n}" in draws else None for n in names]]
    table(night, None, os.path.join(folder, "night.png"), 2, dark=0.25)
    table(night, None, os.path.join(folder, "line_up.png"), 3)


def strip(names, folder: str, per_row: int = 24) -> None:
    """Every frame of a sheet."""
    from chars import CROWD_ANIMS, SICK_ANIMS
    from chars_acts import ONE_WAY
    who = cast()
    for name in names:
        t, draw = who[name]
        rows, line = [], []
        for a, n in (CROWD_ANIMS if t == "crowd" else SICK_ANIMS).items():
            for d in (["r"] if a in ONE_WAY else ["d", "u", "r"]):
                if len(line) + n > per_row:
                    rows.append(line)
                    line = []
                line += [(draw, a, d, i, n) for i in range(n)]
        rows.append(line)
        table(rows, None, os.path.join(folder, f"strip_{name}.png"), 3)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "review":
        review(sys.argv[2])
    elif len(sys.argv) > 3 and sys.argv[1] == "strip":
        strip(sys.argv[3:], sys.argv[2])
    else:
        print("\n".join(build(set(sys.argv[1:]) or None)))
