"""Measures frame times of the real program at 1920x1080 while the key-driven player plays.

  python tools/dev/frames.py [WIDTHxHEIGHT] [eve] [day] [night] [dawn] [walk] [siege]
walk is the way across the big campus on the second day, siege the second night in the classroom.
Run it alone: anything else that uses the computer spoils the numbers. The window is off screen,
vertical sync is off, and sound goes to the Dummy driver. One part after the other: about ten minutes in all, the siege alone takes four.
"""
import os
import re
import shutil
import subprocess
import sys
import threading
import time

CASES = r"D:\AI-Workspace\test-output\RollCall\cases"
PARTS = [("eve", "", ["evening", "--eve", "--seed", "1"]), ("day", "", ["a_all_home", "--play", "--seed", "1", "--until", "24"]), ("night", "crisis_1", ["night_walk", "--load", "crisis"]),
    ("dawn", "dawn_2", ["save_dawn", "--load", "dawn"]), ("walk", "dawn_2", ["lockers", "--load", "dawn"]), ("siege", "crisis_2", ["night_two", "--load", "crisis"])]


def engines() -> int:
    out = subprocess.run(["tasklist", "/fi", "imagename eq Godot_v4.8-stable_win64.exe", "/nh"], capture_output=True).stdout
    return out.decode("ascii", "replace").count("Godot_v4.8")


def main() -> int:
    a = sys.argv[1:]
    size = next((x for x in a if "x" in x), "1920x1080")
    only = [x for x in a if "x" not in x]
    text = []
    for name, step, args in PARTS:
        if only and name not in only:
            continue
        most = [0]
        going = [True]

        def watch() -> None:
            while going[0]:
                most[0] = max(most[0], engines())
                time.sleep(2.0)

        threading.Thread(target=watch, daemon=True).start()
        saves = os.path.join(CASES, "times_" + name)
        shutil.rmtree(saves, ignore_errors=True)
        shutil.copytree(os.path.join(CASES, "_played"), saves)
        if step:
            shutil.copy(os.path.join(saves, "steps", step + ".json"), os.path.join(saves, step.split("_")[0] + ".json"))
        r = subprocess.run([sys.executable, "tools/dev/sbx.py", "main", *([] if name == "day" else ["--no-import"]), "--timeout", "330" if name == "siege" else "150", "--", "--resolution", size, "--disable-vsync", "--audio-driver", "Dummy",
                            "-s", "res://tests/play_keys.gd", "++", *args, "--saves", saves.replace("\\", "/"), "--unattended", "--times"], capture_output=True)
        going[0] = False
        out = r.stdout.decode("utf-8", "replace")
        with open(r"D:\AI-Workspace\scratch\RollCall\sbx\main.out", encoding="utf-8", errors="replace") as f:
            device = re.findall(r"Using Device: (.*)", f.read())
        rows = [f"{name}: {device[0] if device else 'unknown device'}, {size}, engines running at once: {most[0]}"] + [t for t in out.splitlines() if t.startswith(("TIMES", "CASE", "stopped")) or "FAIL" in t or "ERROR" in t]
        print("\n".join(rows), flush=True)
        text += rows
    os.makedirs(r"D:\AI-Workspace\test-output\RollCall\frames", exist_ok=True)
    with open(rf"D:\AI-Workspace\test-output\RollCall\frames\{size}{'_' + '_'.join(only) if only else ''}.txt", "w", encoding="utf-8") as f:
        f.write("\n".join(text) + "\n")
    return 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
