"""Runs the game from a private copy, so several people (or agents) can work at once
without sharing one .godot cache. Sources are always edited in game/, never in the copy.

  python tools/dev/sbx.py NAME [--no-import] [--timeout S] -- GODOT ARGS...
  python tools/dev/sbx.py view -- --headless -s res://tests/smoke.gd
  python tools/dev/sbx.py view            (copy and import only: reports script errors)
Windows open off screen without focus; add --show before -- to see them.
Each NAME has its own user:// folder, so tests never touch a player's settings or saves.
"""
from __future__ import annotations

import msvcrt
import os
import re
import shutil
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GODOT = r"D:\AI-Workspace\tools\godot\4.8\Godot_v4.8-stable_win64_console.exe"
BOX = r"D:\AI-Workspace\scratch\RollCall\sbx"
NOISE = re.compile(r"^\s*$|^Godot Engine|^OpenGL API|^Using |^WARNING: ObjectDB|at: cleanup")


def slot():
    """At most four engines run at once on this machine; the lock dies with the process."""
    os.makedirs(BOX, exist_ok=True)
    files = [open(os.path.join(BOX, f"slot{i}.lock"), "a+") for i in range(4)]
    while True:
        for f in files:
            try:
                f.seek(0)
                msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
                return f
            except OSError:
                pass
        time.sleep(0.4)


def squash(lines: list[str]) -> list[str]:
    """Print each distinct engine error once, with a count, instead of thousands of times."""
    out: list[str] = []
    seen: dict[str, int] = {}
    where: dict[str, int] = {}
    i = 0
    while i < len(lines):
        t = lines[i]
        if re.match(r"\s*(SCRIPT ERROR|ERROR|WARNING|USER ERROR|USER WARNING):", t):
            block = [t]
            i += 1
            while i < len(lines) and re.match(r"\s+(at:|GDScript backtrace|\[\d+\])", lines[i]):
                block.append(lines[i])
                i += 1
            key = "\n".join(block[:2])
            seen[key] = seen.get(key, 0) + 1
            if seen[key] == 1:
                where[key] = len(out)
                out.extend(block[:8])
        else:
            out.append(t)
            i += 1
    for key, n in seen.items():
        if n > 1:
            out[where[key]] += f"   (x{n})"
    return out


def main() -> int:
    argv = sys.argv[1:]
    extra: list[str] = []
    if "--" in argv:
        i = argv.index("--")
        argv, extra = argv[:i], argv[i + 1:]
    name = argv[0]
    timeout = int(argv[argv.index("--timeout") + 1]) if "--timeout" in argv else 100
    box = os.path.join(BOX, name)
    os.makedirs(box, exist_ok=True)
    r = subprocess.run(["robocopy", os.path.join(ROOT, "game"), box, "/MIR", "/XD", ".godot", "/XF", "*.uid", "*.import",
                        "/NFL", "/NDL", "/NJH", "/NJS", "/NP"], capture_output=True)
    if r.returncode >= 8:
        print("copy failed", r.returncode, r.stdout.decode("utf-8", "replace"))
        return 2
    if "--overlay" in argv:    # stand-ins for parts that do not exist yet
        extra_dir = argv[argv.index("--overlay") + 1]
        for base, _dirs, files in os.walk(extra_dir):
            for f in files:
                to = os.path.join(box, os.path.relpath(os.path.join(base, f), extra_dir))
                if not os.path.exists(to):
                    os.makedirs(os.path.dirname(to), exist_ok=True)
                    shutil.copyfile(os.path.join(base, f), to)
    if "--show" not in argv:   # keep test windows off the desktop and never take the focus
        with open(os.path.join(box, "override.cfg"), "w", encoding="utf-8") as f:
            f.write('[autoload]\nOffScreen="*res://_offscreen.gd"\n[display]\nwindow/size/no_focus=true\nwindow/size/borderless=true\n')
        with open(os.path.join(box, "_offscreen.gd"), "w", encoding="utf-8") as f:
            f.write("extends Node\n\nvar n := 0\n\n\nfunc _enter_tree() -> void:\n\t_away()\n\n\nfunc _process(_d: float) -> void:\n\tn += 1\n\tif n < 30:\n\t\t_away()\n\n\n"
                    "func _away() -> void:\n\tif DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:\n\t\tDisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)\n"
                    "\tif DisplayServer.window_get_position().x > -9000:\n\t\tDisplayServer.window_set_position(Vector2i(-12000, -12000))\n")
    env = dict(os.environ, APPDATA=os.path.join(BOX, "_user", name))
    os.makedirs(env["APPDATA"], exist_ok=True)
    hold = slot()  # noqa: F841  kept open until this process ends
    bad = 0
    if "--no-import" not in argv:
        for base, _dirs, files in os.walk(os.path.join(box, "assets")):    # a file caught half written stays marked as broken
            for f in files:
                note = os.path.join(base, f)
                if f.endswith(".import"):
                    with open(note, encoding="utf-8") as g:
                        broken = "valid=false" in g.read()
                    if broken:
                        os.remove(note)
        out = subprocess.run([GODOT, "--headless", "--path", box, "--import"], capture_output=True, timeout=180, env=env)
        text = (out.stdout + out.stderr).decode("utf-8", "replace").splitlines()
        keep = [t for i, t in enumerate(text) if re.search(r"ERROR|Parse Error|Failed", t) or (i and re.search(r"ERROR", text[i - 1]))]
        for t in keep[:60]:
            print("import:", t)
        bad = len(keep)
        print(f"import finished, {bad} error lines")
    if not extra:
        return 1 if bad else 0
    said = os.path.join(BOX, name + ".out")
    note = ""
    with open(said, "wb") as f:
        run = subprocess.Popen([GODOT, "--path", box, *extra], stdout=f, stderr=subprocess.STDOUT, env=env)
        end = time.time() + timeout
        while run.poll() is None:
            time.sleep(0.1)
            if time.time() > end:
                note = f"\nTIMEOUT after {timeout} s"
            elif os.path.getsize(said) < 40000:       # a script that does not compile would sit there until the end
                with open(said, "rb") as g:
                    if b"Failed to load script" in g.read():
                        time.sleep(0.5)
                        note = "\nstopped: a script does not compile"
            if note:
                run.kill()
                run.wait()
    code = 124 if note else run.returncode
    with open(said, encoding="utf-8", errors="replace") as f:
        text = f.read() + note
    lines = squash([t for t in text.splitlines() if not NOISE.search(t)])
    if len(lines) > 160:
        log = os.path.join(BOX, name + ".log")
        with open(log, "w", encoding="utf-8") as f:
            f.write("\n".join(lines))
        print("\n".join(lines[:80]), f"\n... {len(lines) - 140} more lines in {log} ...\n", "\n".join(lines[-60:]))
    else:
        print("\n".join(lines))
    print("exit", code)
    return code


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
