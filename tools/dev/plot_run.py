"""Paints bot routes or infected positions on the campus picture, for reading a test run.

  python tools/dev/plot_run.py OUT.png RUN.json [RUN.json ...]
"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
COL = [(255, 214, 90), (120, 220, 255), (255, 130, 110), (170, 255, 150)]


def main() -> None:
    im = Image.open(os.path.join(ROOT, "game/assets/art/ground.png")).convert("RGB")
    im = Image.eval(im, lambda v: int(v * 0.55))
    d = ImageDraw.Draw(im)
    font = ImageFont.truetype(os.path.join(ROOT, "game/assets/fonts/Cubic11.ttf"), 12)
    for k, path in enumerate(sys.argv[2:]):
        run = json.load(open(path, encoding="utf-8"))
        c = COL[k % len(COL)]
        pts = [(p[1], p[2]) for p in run.get("trail", [])]
        if len(pts) > 1:
            d.line(pts, fill=c, width=2)
        for m in run.get("marks", []):
            d.ellipse((m[1] - 3, m[2] - 3, m[1] + 3, m[2] + 3), fill=c)
            d.text((m[1] + 5, m[2] - 6), f"{m[0]:.0f} {m[3][:26]}", font=font, fill=(255, 255, 255))
        for t, frame in enumerate(run.get("sick", [])):
            for x, y in frame["at"]:
                d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=COL[t % len(COL)])
    im.save(sys.argv[1])


main()
