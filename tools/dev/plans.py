"""Play several whole games on the bare simulation, four engines at a time.

  python tools/dev/plans.py [--two] PLAN[:SEED,SEED] ...      default seeds 1,2,3; --two leaves two engines to others

Prints one line per game. The full story of each is in test-output/RollCall/sim/PLAN_SEED.txt.
"""
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

BOX = os.environ.get("RC_BOX", "main")          # another checkout takes boxes of its own
ALL = ["a_all_home", "b_cen_early", "b_short_way", "alone", "chased", "on_foot", "ayou_pushes", "too_late"]


def play(job):
    box, plan, seeds = job
    out = subprocess.run([sys.executable, "tools/dev/sbx.py", box, "--no-import", "--timeout", "300", "--",
                          "--headless", "-s", "res://tests/sim_play.gd", "++", plan, *seeds, "--quiet"], capture_output=True)
    text = out.stdout.decode("utf-8", "replace")
    rows = [t for t in text.splitlines() if t.startswith(plan) or "ERROR" in t or "TIMEOUT" in t]
    return "\n".join(rows) or text[-600:]


def main():
    args = [a for a in sys.argv[1:] if a != "--two"] or ALL
    boxes = [BOX, BOX + "2", BOX + "3", BOX + "4"][:2 if "--two" in sys.argv else 4]
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda box: subprocess.run([sys.executable, "tools/dev/sbx.py", box], capture_output=True), boxes))
    todo = []
    for a in args:
        plan, _, seeds = a.partition(":")
        todo += [(plan, s) for s in (seeds.split(",") if seeds else ["1", "2", "3"])]
    won = {}

    def lane(box):
        while todo:
            plan, seed = todo.pop(0)
            text = play((box, plan, [seed]))
            won.setdefault(plan, []).append(": OK " in text)
            print(text, flush=True)

    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lane, boxes))
    print("  ".join(f"{k} {sum(v)}/{len(v)}" for k, v in won.items()))


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
