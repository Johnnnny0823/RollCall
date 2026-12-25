"""Night 2 in the classroom under different preparations (game/tests/sim_siege.gd), four at a time.

  python tools/dev/siege.py HOME:PREP:SEED ...
"""
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

BOXES = ["main", "main2", "main3", "main4"]
todo = sys.argv[1:] or ["3:none:1", "3:idle:1", "3:board:1", "1:none:1", "0:none:1", "0:idle:1", "0:both:1", "0:board:1"]


def lane(box):
    subprocess.run([sys.executable, "tools/dev/sbx.py", box], capture_output=True)
    while todo:
        job = todo.pop(0)
        out = subprocess.run([sys.executable, "tools/dev/sbx.py", box, "--no-import", "--timeout", "100", "--", "--headless", "-s", "res://tests/sim_siege.gd", "++", job], capture_output=True)
        text = out.stdout.decode("utf-8", "replace")
        print("\n".join(t for t in text.splitlines() if t.startswith("home") or "ERROR" in t) or text[-400:], flush=True)


sys.stdout.reconfigure(encoding="utf-8")
with ThreadPoolExecutor(4) as pool:
    list(pool.map(lane, BOXES))
