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

BOX = os.environ.get("RC_BOX", "main")          # another checkout takes boxes and results of its own
OUT = r"D:\AI-Workspace\test-output\RollCall\cases" + ("" if BOX == "main" else "_" + BOX)
START = {
    "save_push": "day", "save_cart": "crisis", "save_song": "crisis", "save_dawn": "dawn", "replay_keeps": "dawn", "down_retry": "crisis",
    "pause_focus": "day", "rebind": "day", "hold_toggle": "day", "cart_jam": "crisis", "table_wall": "day", "hands": "day",
    "flat_battery": "crisis", "with_nothing": "day", "left_alone": "crisis", "hurry": "day", "run_in": "day",
    "bag_page": "day", "fight": "dawn", "shelter": "day",
    # the days after, game/tests/play_days.gd
    "talk_box": "day", "pages": "day", "scene_gate": "day", "scene_safe": "day", "lockers": "dawn", "stash_box": "dawn", "stairs": "dawn",
    "sports_day": "day", "club_row": "day", "info_club": "dawn", "info_call": "dusk", "fan_book": "day", "bring_back": "dawn",
    "evening": "eve", "doze": "dawn", "night_two": "dusk", "down_later": "dusk", "third_morning": "third",
    # the new campus, game/tests/play_east.gd
    "east_lake": "dawn", "east_bell": "dawn", "east_pool": "dawn", "east_pharm": "dawn", "east_sci": "dawn",
}
SEED = os.environ.get("RC_SEED", "3")      # of the played run the later cases start from: another one is another morning
# start -> the saves the played run had made by then (steps/SLOT_DAY.json), the first is loaded
FROM = {"crisis": ["crisis_1"], "dawn": ["dawn_2", "crisis_1"], "dusk": ["crisis_2", "dawn_2"], "third": ["dawn_3", "crisis_2"]}


def run(box: str, plan: str, start: str, saves: str, no_import=True, limit=450) -> str:
    begin = ["--eve", "--seed", "1"] if start == "eve" else ["--play", "--seed", SEED if plan == "a_all_home" else "1"] if start == "day" else ["--load", FROM[start][0].split("_")[0]]
    cmd = [sys.executable, "tools/dev/sbx.py", box, *(["--no-import"] if no_import else []), "--timeout", str(limit), "--", "--headless", "--fixed-fps", "60",
           "-s", "res://tests/play_keys.gd", "++", plan, *begin, "--saves", saves.replace("\\", "/"), "--unattended"]
    return subprocess.run(cmd, capture_output=True).stdout.decode("utf-8", "replace")


def main() -> int:
    args = [a for a in sys.argv[1:] if a != "--fresh"]
    played = os.path.join(OUT, "_played" + ("" if SEED == "3" else SEED))
    os.makedirs(OUT, exist_ok=True)
    boxes = (BOX, BOX + "2", BOX + "3", BOX + "4")
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda b: subprocess.run([sys.executable, "tools/dev/sbx.py", b], capture_output=True), boxes))
    if "--fresh" in sys.argv or not os.path.exists(os.path.join(played, "steps", "dawn_3.json")):
        shutil.rmtree(played, ignore_errors=True)
        text = run(BOX, "a_all_home", "day", played, limit=900)      # two nights in one go
        with open(os.path.join(OUT, "_played.txt"), "w", encoding="utf-8") as f:
            f.write(text)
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
            os.makedirs(folder)
            for step in FROM.get(START[name], []):
                shutil.copy(os.path.join(played, "steps", step + ".json"), os.path.join(folder, step.split("_")[0] + ".json"))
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
