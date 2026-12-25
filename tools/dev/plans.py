"""Play several whole games on the bare simulation, four engines at a time.

  python tools/dev/plans.py PLAN[:SEED,SEED] ...      default seeds 1,2,3

Prints one line per game. The full story of each is in test-output/RollCall/sim/PLAN_SEED.txt.
"""
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

ALL = ["a_all_home", "b_cen_early", "b_short_way", "alone", "chased", "on_foot", "ayou_pushes", "too_late"]


def play(job):
    box, plan, seeds = job
    out = subprocess.run([sys.executable, "tools/dev/sbx.py", box, "--no-import", "--timeout", "100", "--",
                          "--headless", "-s", "res://tests/sim_play.gd", "++", plan, *seeds, "--quiet"], capture_output=True)
    text = out.stdout.decode("utf-8", "replace")
    rows = [t for t in text.splitlines() if t.startswith(plan) or "ERROR" in t or "TIMEOUT" in t]
    return "\n".join(rows) or text[-600:]


def main():
    args = sys.argv[1:] or ALL
    boxes = ["main", "main2", "main3", "main4"]
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda box: subprocess.run([sys.executable, "tools/dev/sbx.py", box], capture_output=True), boxes))
    lanes = [[] for _ in boxes]
    for i, a in enumerate(args):
        plan, _, seeds = a.partition(":")
        lanes[i % 4].append((boxes[i % 4], plan, seeds.split(",") if seeds else ["1", "2", "3"]))
    with ThreadPoolExecutor(4) as pool:
        for rows in pool.map(lambda jobs: [print(play(j), flush=True) for j in jobs], lanes):
            pass


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
