"""Run several test scripts at once, each in its own box, and show only what is not ok.

  python tools/dev/multi.py [--fresh] SCRIPT[:PART,PART] ...
  python tools/dev/multi.py sim_rules sim_story:gate,scenes sim_story:days

At most four at a time. The full text of each is in test-output/RollCall/multi/.
"""
import os
import re
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

OUT = r"D:\AI-Workspace\test-output\RollCall\multi"
BOXES = ("main", "main2", "main3", "main4")


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    fresh = "--fresh" in sys.argv
    os.makedirs(OUT, exist_ok=True)
    todo = list(args)
    bad = 0

    def lane(box: str) -> None:
        nonlocal bad
        first = fresh
        while todo:
            job = todo.pop(0)
            name, _, parts = job.partition(":")
            cmd = [sys.executable, "tools/dev/sbx.py", box, *([] if first else ["--no-import"]), "--timeout", "170", "--", "--headless", "-s", f"res://tests/{name}.gd"]
            if parts:
                cmd += ["++", *parts.split(",")]
            first = False
            at = time.time()
            text = subprocess.run(cmd, capture_output=True).stdout.decode("utf-8", "replace")
            with open(os.path.join(OUT, re.sub(r"[^\w.-]", "_", job) + ".txt"), "w", encoding="utf-8") as f:
                f.write(text)
            rows = [t for t in text.splitlines() if t.strip() and not t.startswith(("ok", "PASS", "import finished", "--"))]
            good = rows[-1:] == ["exit 0"] and not any("ERROR" in t or "FAIL" in t for t in rows)
            bad += 0 if good else 1
            fine = sum(t.startswith(("ok", "PASS")) for t in text.splitlines())
            print(f"== {job}: {'ok' if good else 'NOT OK'}  {time.time() - at:.0f} s, {fine} ok\n" + ("" if good else "\n".join(rows[:40])), flush=True)

    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lane, BOXES))
    return bad


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
