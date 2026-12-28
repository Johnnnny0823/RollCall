"""Doors, small marks, things to carry, interface pieces, title lettering and the program icon.

  python tools/art/extras.py                build extra.png, extras.json, icon.png and icon.ico
  python tools/art/extras.py check          build again, compare with the files that were there, test every name
  python tools/art/extras.py review DIR     contact sheets and the door mock

Each record in extras.json is [x, y, w, h, pivot_x, pivot_y]. The pivot is the first row below
the object, centred, the same convention as props.json.
"""
from __future__ import annotations

import io
import os
import struct
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import extras_bits  # noqa: E402
import extras_check  # noqa: E402
import extras_doors  # noqa: E402
import extras_items  # noqa: E402
import extras_logo  # noqa: E402
import extras_ui  # noqa: E402
from px import ART, DATA, Img, write_json  # noqa: E402

SPRITES: dict[str, tuple[Img, int, int]] = {}
FLUSH: set[str] = set()               # pieces that meet a wall or a neighbour, so they fill their record


def add(name: str, im: Img, px: int | None = None, py: int | None = None, flush: bool = False) -> None:
    assert name not in SPRITES, name
    SPRITES[name] = (im, im.w // 2 if px is None else px, im.h if py is None else py)
    if flush:
        FLUSH.add(name)


def build_sprites() -> None:
    SPRITES.clear()
    FLUSH.clear()
    for name, im in extras_doors.all_doors().items():
        add(name, im, flush=True)
    for name, im in extras_bits.marks().items():
        add(name, im, py=im.h - 1)
    for name, im in extras_bits.bits().items():
        add(name, im, py=im.h // 2)
    for name, (im, flush) in extras_ui.pieces().items():
        add(name, im, flush=flush)
    for name, (im, px_, py_, flush) in extras_items.pieces().items():
        add(name, im, px_, py_, flush)
    add("logo", extras_logo.logo())
    add("logo_small", extras_logo.logo_small())


# --------------------------------------------------------------------------
# Atlas
# --------------------------------------------------------------------------
def pack(sprites: dict, width: int) -> tuple[Img, dict]:
    names = sorted(sprites, key=lambda n: (-sprites[n][0].h, n))
    x = y = shelf = 0
    pos = {}
    for n in names:
        im = sprites[n][0]
        if x + im.w > width:
            x, y, shelf = 0, y + shelf + 1, 0
        pos[n] = (x, y)
        x += im.w + 1
        shelf = max(shelf, im.h)
    out, meta = Img(width, y + shelf), {}
    for n in names:
        im, px_, py_ = sprites[n]
        ox, oy = pos[n]
        out.a[oy:oy + im.h, ox:ox + im.w] = im.a
        meta[n] = [ox, oy, im.w, im.h, px_, py_]
    return out, meta


# --------------------------------------------------------------------------
# Icon files
# --------------------------------------------------------------------------
def ico_frame(im: Img) -> bytes:
    """Plain bitmap up to 128 px, which every Windows dialog reads; PNG for the big one."""
    if im.w >= 256:
        buf = io.BytesIO()
        im.pil().save(buf, "PNG", optimize=True)
        return buf.getvalue()
    head = struct.pack("<IiiHHIIiiII", 40, im.w, im.h * 2, 1, 32, 0, 0, 0, 0, 0, 0)
    colour = im.a[::-1, :, [2, 1, 0, 3]].tobytes()
    bits = np.packbits(im.a[::-1, :, 3] == 0, axis=1)
    mask = np.zeros((im.h, (im.w + 31) // 32 * 4), np.uint8)
    mask[:, :bits.shape[1]] = bits
    return head + colour + mask.tobytes()


def save_icon() -> None:
    sizes = extras_logo.icon_sizes()
    sizes[256].save("icon.png")
    frames = [(k, ico_frame(im)) for k, im in sorted(sizes.items())]
    at = 6 + 16 * len(frames)
    out = struct.pack("<HHH", 0, 1, len(frames))
    for k, data in frames:
        out += struct.pack("<BBBBHHII", k % 256, k % 256, 0, 0, 1, 32, len(data), at)
        at += len(data)
    with open(os.path.join(ART, "icon.ico"), "wb") as f:
        f.write(out + b"".join(d for _, d in frames))


# --------------------------------------------------------------------------
# Build, check, review
# --------------------------------------------------------------------------
FILES = [os.path.join(ART, "extra.png"), os.path.join(DATA, "extras.json"), os.path.join(ART, "icon.png"), os.path.join(ART, "icon.ico")]
DOORS = ["door_slide_h", "door_slide_h2", "door_metal_h", "door_shutter_h", "door_gate_v", "door_slide_v"]
MODULES = ["extras_bits", "extras_doors", "extras_ui", "extras_logo", "extras_items"]
FOUND = ["mop", "bat", "spike", "spear", "sleeve", "pad", "pack", "cloth", "tape", "wood", "scrap", "bandage", "ring", "bread", "boom", "mega", "flash", "pole", "yam", "alcohol"]


def wanted() -> list[str]:
    n = [d + s for d in DOORS for s in ("", "_crack1", "_crack2", "_broken")] + ["door_roller_h", "lintel_h3", "lintel_h2", "lintel_v3"]
    n += ["mark_hear", "mark_seen", "mark_ask"]
    for stem, k in (("note", 4), ("confetti", 4), ("leaf", 4), ("splinter", 4), ("glass", 4), ("spark", 4), ("drop", 3), ("moth", 2)):
        n += [f"{stem}{i}" for i in range(k)]
    n += ["ui_key", "ui_mouse_l", "ui_mouse_r", "ui_wheel", "ui_paper", "ui_book", "ui_board", "ui_blackboard"]
    n += [f"ui_tape{i}" for i in range(3)] + [f"ui_magnet{i}" for i in range(3)]
    n += ["ui_tick", "ui_cross", "ui_circle", "ui_bandage", "ui_radio"] + [f"ui_battery{i}" for i in range(5)] + ["ui_ear", "ui_eye", "ui_arrow"]
    n += [f"ui_snd_{s}" for s in ("step", "door", "bang", "can", "song", "voice", "cart", "horn")]
    n += ["ui_bag", "ui_ration", "ui_phone0", "ui_phone1", "logo", "logo_small"]
    n += ["thing_notes"] + [f"thing_{s}" for s in FOUND] + [f"item_{s}" for s in FOUND + ["can", "kit", "battery", "crate", "mend", "board"]]
    n += [f"held_{s}" for s in FOUND[:4] + ["pole"]] + ["plank_h", "plank_v"]
    return n + ["ui_shield", "ui_fist", "ui_star", "ui_down", "ui_food", "mark_search"]


def build() -> None:
    build_sprites()
    sheet, meta = pack(SPRITES, 512)
    sheet.save("extra.png")
    write_json("extras.json", meta)
    save_icon()


def check() -> None:
    before = [extras_check.sha(p) for p in FILES]
    build()
    bad = [f"{os.path.basename(p)} changed when built again" for p, b in zip(FILES, before) if extras_check.sha(p) != b]
    for p, b in zip(FILES, before):
        print(f"  {b[:16]}  {os.path.basename(p)}")
    colours = extras_check.ledger(MODULES, build_sprites)
    colours |= {extras_doors.CAP_TOP, extras_doors.CAP_HI, extras_doors.CAP_LO}      # wall caps as painted on the map
    build_sprites()
    bad += extras_check.records("extra.png", "extras.json", wanted(), FLUSH, ("_crack1", "_crack2"), colours)
    for p, d in (("plank_h", "door_slide_h"), ("plank_v", "door_slide_v")):
        if (SPRITES[p][0].w, SPRITES[p][0].h, *SPRITES[p][1:]) != (SPRITES[d][0].w, SPRITES[d][0].h, *SPRITES[d][1:]):
            bad.append(f"{p}: does not lie on {d}")
    for n in SPRITES:
        if n.startswith("item_") and (SPRITES[n][0].w, SPRITES[n][0].h) != (24, 24):
            bad.append(f"{n}: not 24 x 24")
    for d in DOORS:
        sizes = {(SPRITES[d + s][0].w, SPRITES[d + s][0].h, *SPRITES[d + s][1:]) for s in ("", "_crack1", "_crack2", "_broken")}
        if len(sizes) != 1:
            bad.append(f"{d}: overlays differ in size or pivot {sizes}")
    ico = Image.open(FILES[3])
    if sorted(ico.info["sizes"]) != [(k, k) for k in (16, 32, 48, 64, 128, 256)]:
        bad.append(f"icon.ico sizes {ico.info['sizes']}")
    big = np.asarray(Image.open(FILES[2]).convert("RGBA"))
    if big.shape != (256, 256, 4) or not (big == big[::8, ::8].repeat(8, 0).repeat(8, 1)).all():
        bad.append("icon.png is not 32 x 32 drawn eight times larger")
    print(f"  icon.ico {sorted(k for k, _ in ico.info['sizes'])}, icon.png {big.shape[1]} x {big.shape[0]}")
    extras_check.verdict("extras", bad)


def review(folder: str) -> None:
    import extras_review as R
    build_sprites()
    shown = {}
    for d in DOORS:
        base = SPRITES[d][0]
        shown[d] = (base, 0, 0)
        for s in ("_crack1", "_crack2"):
            im = base.copy()
            im.blit(SPRITES[d + s][0], 0, 0)
            shown[d + s] = (im, 0, 0)
        shown[d + "_broken"] = SPRITES[d + "_broken"]
    names = wanted()
    lint = [n for n in names if n.startswith("lintel")]
    shown.update({n: SPRITES[n] for n in lint})
    flat = [d + s for d in DOORS[:4] for s in ("", "_crack1", "_crack2", "_broken")]
    tall = [d + s for d in DOORS[4:] for s in ("", "_crack1", "_crack2", "_broken")]
    out = lambda n: os.path.join(folder, n)
    R.contact(shown, flat + tall + lint, out("sheet_doors.png"), 5, 270, 5, True)
    R.contact(SPRITES, [n for n in names if n[:4] in ("mark", "note", "conf", "leaf", "spli", "glas", "spar", "drop", "moth")], out("sheet_bits.png"), 7, 170, 5)
    R.contact(SPRITES, [n for n in names if n.startswith("thing_")], out("sheet_things.png"), 6, 150, 5, True)
    R.contact(SPRITES, [n for n in names if n.startswith("held_")], out("sheet_held.png"), 6, 100, 5)
    R.paper(SPRITES, [n for n in names if n.startswith("item_")], out("sheet_items.png"), 6, 150, 5)
    R.boarded(SPRITES, out("map_planks.png"), 4)
    small = [n for n in names if n.startswith("ui_") and SPRITES[n][0].w < 70]
    R.contact(SPRITES, small, out("sheet_ui.png"), 6, 236, 5, True)
    R.contact(SPRITES, ["ui_book", "ui_blackboard", "ui_board"], out("sheet_panels.png"), 4, 312, 4, True)
    R.contact(SPRITES, ["logo", "logo_small"], out("sheet_logo.png"), 6, 238, 4)
    icons = {f"i{k}": (extras_logo.icon_art(r), 0, 0) for k, r in ((32, extras_logo.ICON32), (24, extras_logo.ICON24), (16, extras_logo.ICON16))}
    R.contact(icons, list(icons), out("sheet_icon.png"), 8, 90, 4)
    ids = [d["id"] for d in R.M.DOORS]
    for part, some in (("a", ids[:5]), ("b", ids[5:])):   # two files, so nothing is shrunk when looked at
        R.doors_mock(SPRITES, out(f"map_doors_day_{part}.png"), 3, ("closed", "half", "broken"), ids=some)
        R.doors_mock(SPRITES, out(f"map_doors_night_{part}.png"), 3, ("closed", "crack1", "crack2", "broken"), k=R.NIGHT * 1.5, ids=some)
    R.doors_mock(SPRITES, out("map_lintel_v.png"), 3, ("closed", "open", "broken"), ids=[d["id"] for d in R.M.DOORS if d["axis"] == "v"], lintel_v=True)


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "build"
    if mode == "check":
        check()
    elif mode == "review":
        review(sys.argv[2])
    else:
        build()
