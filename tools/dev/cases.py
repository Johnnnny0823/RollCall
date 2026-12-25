"""Plays the acceptance cases of game/tests/play_cases.gd through the real program, four at a time.

  python tools/dev/cases.py [--fresh] [CASE ...]

Cases that begin at night or at dawn load the saves of a whole game that was played with the
same key presses (test-output/RollCall/cases/_played); --fresh plays that game again.
Prints one line per case and every failed check; the full text is in cases/CASE.txt.
"""
import os
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

OUT = r"D:\AI-Workspace\test-output\RollCall\cases"
START = {
    "save_push": "day", "save_cart": "crisis", "save_song": "crisis", "save_dawn": "dawn", "replay_keeps": "dawn", "down_retry": "crisis",
    "pause_focus": "day", "rebind": "day", "hold_toggle": "day", "cart_jam": "crisis", "table_wall": "crisis", "hands": "day",
    "flat_battery": "crisis", "with_nothing": "day", "left_alone": "crisis", "hurry": "day",
    "bag_page": "day", "fight": "crisis", "shelter": "crisis",
}


def run(box: str, plan: str, start: str, saves: str, no_import=True) -> str:
    begin = ["--play", "--seed", "1"] if start == "day" else ["--load", start]
    cmd = [sys.executable, "tools/dev/sbx.py", box, *(["--no-import"] if no_import else []), "--timeout", "100", "--", "--headless", "--fixed-fps", "60",
           "-s", "res://tests/play_keys.gd", "++", plan, *begin, "--saves", saves.replace("\\", "/"), "--unattended"]
    return subprocess.run(cmd, capture_output=True).stdout.decode("utf-8", "replace")


def main() -> int:
    args = [a for a in sys.argv[1:] if a != "--fresh"]
    played = os.path.join(OUT, "_played")
    os.makedirs(OUT, exist_ok=True)
    boxes = ("main", "main2", "main3", "main4")
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda b: subprocess.run([sys.executable, "tools/dev/sbx.py", b], capture_output=True), boxes))
    if "--fresh" in sys.argv or not os.path.exists(os.path.join(played, "dawn.json")):
        shutil.rmtree(played, ignore_errors=True)
        text = run("main", "a_all_home", "day", played)
        print([t for t in text.splitlines() if "with keys" in t] or text[-800:], flush=True)
    names = args or list(START)
    todo = list(names)
    bad = 0

    def lane(box: str) -> None:
        nonlocal bad
        while todo:
            name = todo.pop(0)
            folder = os.path.join(OUT, name)
            shutil.rmtree(folder, ignore_errors=True)
            shutil.copytree(played, folder) if START[name] != "day" else os.makedirs(folder)
            text = run(box, name, START[name], folder)
            with open(os.path.join(OUT, name + ".txt"), "w", encoding="utf-8") as f:
                f.write(text)
            rows = text.splitlines()
            head = [t for t in rows if t.startswith("CASE")] or [f"CASE {name}: NO  {rows[-1] if rows else 'nothing'}"]
            bad += 0 if " OK " in head[0] else 1
            print("\n".join(head + ["    " + t for t in rows if "FAIL" in t or "SCRIPT ERROR" in t][:12]), flush=True)

    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lane, boxes))
    print("cases not OK:", bad)
    return bad


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
