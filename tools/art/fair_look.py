"""Pictures of the furnished campus as the game shows it in the afternoon: ground, sun, props, crowns, visitors. For review only.

  python tools/art/fair_look.py DIR                     the spots of SPOTS below, 640 x 360 px each, twice as large
  python tools/art/fair_look.py DIR NAME X Y [W H K]    one crop: tile of its middle, size in px, scale
  python tools/art/fair_look.py DIR NAME X Y W H K empty|plan      without visitors | with every post and loop marked
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fair_out import find  # noqa: E402
from px import Img, rgb, rng, text, text_width  # noqa: E402

T = 16
FLAT = ("blood_", "papers_", "lotus_", "lost_", "scorch_", "skid", "drag_mark", "glass_bits", "body_cover")
SPOTS = {"courtyard": (41, 21), "stage": (41, 34), "quad_field": (52, 41), "main_gate": (18, 89), "avenue_w": (38, 88), "avenue_teach": (55, 84), "avenue_mid": (84, 88),
         "avenue_union": (108, 87), "avenue_e": (130, 90), "library": (150, 90), "field": (176, 27), "field_n": (164, 14), "field_gate": (172, 43), "forecourt": (122, 46),
         "biz_front": (38, 119), "south_road": (100, 120), "car_park": (164, 116), "east_street": (86, 13)}


class World:
    def __init__(self) -> None:
        self.map = json.load(open(find("map.json"), encoding="utf-8"))
        self.ground = Image.open(find("ground.png")).convert("RGBA")
        self.sun = Image.open(find("sun_day.png"))
        self.sheets = {}
        for f, png in (("props", "props"), ("place", "place"), ("extras", "extra")):
            sheet = Image.open(find(png + ".png")).convert("RGBA")
            for k, r in json.load(open(find(f + ".json"), encoding="utf-8")).items():
                if isinstance(r, list) and len(r) >= 6 and k not in self.sheets:
                    self.sheets[k] = sheet.crop((r[0], r[1], r[0] + r[2], r[1] + r[3])), r[4], r[5]
        self.crowd = [Image.open(find(f"crowd_c{i}.png")).convert("RGBA") for i in range(6)]
        self.roof = np.array([[c == "1" for c in row] for row in self.map["roof"]])

    def people(self) -> list[tuple]:
        r, out = rng("visitors"), []
        for e in self.map.get("fair_stand", self.map["crowd_stand"] + self.map["far_stand"]):
            row = {"d": 0, "u": 1, "r": 2, "l": 2}[e[2]]
            kind = e[3] if len(e) > 3 else "any"
            im = self.crowd[int(r.integers(0, 6))].crop((0, row * 42, 32, row * 42 + 42))
            if kind == "child":
                im = im.resize((26, 30), Image.NEAREST)
            if e[2] == "l":
                im = im.transpose(Image.FLIP_LEFT_RIGHT)
            out.append((round(e[1] * T), im, round(e[0] * T), im.width // 2, round(im.height * 38 / 42)))
        for lane in self.map.get("fair_paths", []):           # five on every loop
            for k in range(5):
                x, y = lane[(k * len(lane)) // 5]
                row = int(r.integers(0, 3))
                col = int(r.integers(0, 8))
                im = self.crowd[int(r.integers(0, 6))].crop((col * 32, (3 + row) * 42, col * 32 + 32, (3 + row) * 42 + 42))
                out.append((round(y * T), im, round(x * T), 16, 38))
        return out

    def draw(self, x: float, y: float, w: int = 640, h: int = 360, who: str = "people") -> Image.Image:
        X, Y = int(x * T - w / 2), int(y * T - h / 2)
        X, Y = max(0, min(X, self.ground.width - w)), max(0, min(Y, 127 * T - h))
        g = self.ground.crop((X, Y, X + w, Y + h))
        flat, stage, over = [], [], []
        for p in self.map["props"]:
            if p.get("late"):
                continue
            n = p["s"] if p["s"] in self.sheets else f"{p['s']}{p.get('v', 0)}"
            if n not in self.sheets:
                print("no picture for", n)
                continue
            im, a, b = self.sheets[n]
            (flat if n.startswith(FLAT) else stage).append((p["y"], im, p["x"], a, b))
            if n + "_top" in self.sheets:
                im, a, b = self.sheets[n + "_top"]
                over.append((p["y"], im, p["x"], a, b))
        for q in self.map["awnings"]:
            im, a, b = self.sheets["awning_bake" if q[2] else "awning"]
            over.append((q[1], im, q[0], a, b))
        for d in self.map["doors"]:
            r = d["rect"]
            n = f"door_{d['kind']}_{d['axis']}" + ("2" if d["axis"] == "h" and d["size"] == 2 else "")
            if not d["open"] and n in self.sheets:
                stage.append((r[1] + r[3], self.sheets[n][0], r[0] + r[2] // 2, *self.sheets[n][1:]))
            n = f"lintel_h{d['size']}"
            if d["axis"] == "h" and n in self.sheets:
                stage.append(((d["y"] + 3) * T, self.sheets[n][0], r[0] + r[2] // 2, self.sheets[n][1], self.sheets[n][2] + 32))
        for q in self.map["signs"]:                            # lettering the view lays over a sprite, sorted with it
            if not q["painted"]:
                t = Img(text_width(q["text"], 12, 0) + 6, 16)
                text(t, q["text"], 3, 2, rgb("#332b30"), 12, 0)
                foot = max([p["y"] for p in self.map["props"] if abs(p["x"] - q["x"]) < 34 and 0 <= p["y"] - q["y"] + 2 < 42] + [q["y"]])
                stage.append((foot + 0.2, Image.fromarray(t.a, "RGBA"), q["x"], t.w // 2, 8 - (q["y"] - foot)))
        if who == "people":
            stage += self.people()
        for group in (flat, sorted(stage, key=lambda q: q[0]), sorted(over, key=lambda q: q[0])):
            for f, im, px_, a, b in group:
                q = (round(px_ - a) - X, round(int(f) - b) - Y)
                if q[0] < w and q[1] < h and q[0] + im.width > 0 and q[1] + im.height > 0:
                    g.alpha_composite(im, (max(0, q[0]), max(0, q[1])), (max(0, -q[0]), max(0, -q[1])))
        a = np.asarray(g.convert("RGB"), np.float32)
        sun = np.asarray(self.sun.crop((X, Y, X + w, Y + h)), np.float32)[..., None] / 255
        roof = np.repeat(np.repeat(self.roof[Y // T:(Y + h) // T + 1, X // T:(X + w) // T + 1], T, 0), T, 1)[Y % T:Y % T + h, X % T:X % T + w][..., None]
        sky = np.where(roof, np.array([0.80, 0.79, 0.82]), np.array([0.62, 0.62, 0.78]))
        o = Image.fromarray(np.clip(a * (sky + np.array([0.48, 0.42, 0.20]) * sun), 0, 255).astype(np.uint8), "RGB")
        if who == "plan":
            self.plan(ImageDraw.Draw(o), X, Y)
        return o

    def plan(self, d, X: int, Y: int) -> None:
        m = self.map
        for p in m["props"]:
            if p["bw"]:
                d.rectangle((p["x"] - p["bw"] // 2 - X, p["y"] - p["bh"] - Y, p["x"] + p["bw"] // 2 - X, p["y"] - Y), outline=(255, 90, 90))
        for q in m.get("burn", []):
            d.rectangle((q["x"] - q["w"] // 2 - X, q["y"] - q["h"] - Y, q["x"] + q["w"] // 2 - X, q["y"] - Y), outline=(255, 190, 0), width=2)
        for i, lane in enumerate(m.get("fair_paths", [])):
            pts = [(a * T - X, b * T - Y) for a, b in lane + lane[:1]]
            d.line(pts, fill=[(80, 220, 255), (255, 120, 255), (160, 255, 120)][i % 3], width=1)
        for e in m.get("fair_stand", []):
            a, b = e[0] * T - X, e[1] * T - Y
            c = {"child": (255, 255, 0), "parent": (0, 255, 255), "vendor": (255, 128, 0)}.get(e[3], (255, 255, 255))
            d.ellipse((a - 3, b - 3, a + 3, b + 3), fill=c, outline=(0, 0, 0))
        for q in m.get("ext", []):
            d.ellipse((q["x"] - X - 5, q["y"] - Y - 5, q["x"] - X + 5, q["y"] - Y + 5), outline=(255, 0, 0), width=2)


if __name__ == "__main__":
    out, a = sys.argv[1], sys.argv[2:]
    os.makedirs(out, exist_ok=True)
    world = World()
    jobs = {k: (*v, 640, 360, 2, "people") for k, v in SPOTS.items() if not a or k in a}
    if len(a) >= 3 and a[0] not in SPOTS:
        jobs = {a[0]: (float(a[1]), float(a[2]), *[int(v) for v in (a[3:6] + ["640", "360", "2"][len(a[3:6]):])], a[6] if len(a) > 6 else "people")}
    for name, (x, y, w, h, k, who) in jobs.items():
        im = world.draw(x, y, w, h, who)
        im.resize((w * k, h * k), Image.NEAREST).save(os.path.join(out, name + ".png"))
    print("written:", " ".join(jobs))
