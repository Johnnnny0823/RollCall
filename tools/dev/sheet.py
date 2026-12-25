"""One picture out of many, for looking over a whole run at once.

  python tools/dev/sheet.py OUT.png [--cols N] [--width PX] PICTURE_OR_FOLDER ...
"""
import glob
import os
import sys

from PIL import Image, ImageDraw


def main() -> None:
    args = sys.argv[1:]
    cols, wide = 2, 640
    for key in ("--cols", "--width"):
        if key in args:
            i = args.index(key)
            if key == "--cols":
                cols = int(args[i + 1])
            else:
                wide = int(args[i + 1])
            del args[i:i + 2]
    out, files = args[0], []
    for a in args[1:]:
        files += sorted(glob.glob(os.path.join(a, "*.png"))) if os.path.isdir(a) else sorted(glob.glob(a))
    ims = []
    for f in files:
        im = Image.open(f).convert("RGB")
        im = im.resize((wide, round(im.height * wide / im.width)), Image.LANCZOS if im.width > wide else Image.NEAREST)
        ImageDraw.Draw(im).text((4, im.height - 13), os.path.basename(f), fill=(255, 255, 90), stroke_width=1, stroke_fill=(0, 0, 0))
        ims.append(im)
    tall = max(i.height for i in ims)
    rows = (len(ims) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * wide, rows * tall))
    for i, im in enumerate(ims):
        sheet.paste(im, (i % cols * wide, i // cols * tall))
    sheet.save(out)
    print(out, sheet.size, len(ims))


main()
