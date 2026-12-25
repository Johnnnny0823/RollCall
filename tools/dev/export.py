"""Builds the Windows version and proves that it starts by itself.

  python tools/dev/export.py            build, then start the result from a bare folder
Result: D:/AI-Workspace/artifacts/RollCall/<version>/ and a zip next to it.
The build runs in a private copy without the test scripts. Nothing is uploaded.
"""
from __future__ import annotations

import glob
import hashlib
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GODOT = r"D:\AI-Workspace\tools\godot\4.8\Godot_v4.8-stable_win64_console.exe"
BOX = r"D:\AI-Workspace\scratch\RollCall\export"
OUT = r"D:\AI-Workspace\artifacts\RollCall"
SHOTS = r"D:\AI-Workspace\screenshots\RollCall\export"
PRESET = '''[preset.0]

name="Windows"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter="data/*.json"
exclude_filter="tests/*"
export_path=""
script_export_mode=2

[preset.0.options]

debug/export_console_wrapper=0
binary_format/embed_pck=true
binary_format/architecture="x86_64"
codesign/enable=false
application/modify_resources=true
application/file_version="{v}.0"
application/product_version="{v}.0"
application/product_name="RollCall"
application/file_description="RollCall"
'''


def godot(*args: str, user: str = "build", timeout: int = 200) -> str:
    env = dict(os.environ, APPDATA=os.path.join(BOX, "_user", user))
    os.makedirs(env["APPDATA"], exist_ok=True)
    r = subprocess.run([GODOT, "--headless", *args], capture_output=True, timeout=timeout, env=env)
    return (r.stdout + r.stderr).decode("utf-8", "replace")


def build() -> tuple[str, str]:
    version = re.search(r'config/version="([^"]+)"', open(os.path.join(ROOT, "game", "project.godot"), encoding="utf-8").read()).group(1)
    src = os.path.join(BOX, "src")
    r = subprocess.run(["robocopy", os.path.join(ROOT, "game"), src, "/MIR", "/XD", ".godot", "tests", "/XF", "*.uid", "*.import", "/NFL", "/NDL", "/NJH", "/NJS", "/NP"], capture_output=True)
    if r.returncode >= 8:
        sys.exit("copy failed")
    with open(os.path.join(src, "export_presets.cfg"), "w", encoding="utf-8") as f:
        f.write(PRESET.format(v=version))
    print("\n".join(t for t in godot("--path", src, "--import").splitlines() if "ERROR" in t)[:1500])
    to = os.path.join(OUT, version)
    os.makedirs(to, exist_ok=True)
    exe = os.path.join(to, "RollCall.exe")
    if os.path.exists(exe):
        os.remove(exe)
    said = godot("--path", src, "--export-release", "Windows", exe)
    if not os.path.exists(exe):
        sys.exit("export failed\n" + said[-3000:])
    print("\n".join(t for t in said.splitlines() if re.search("ERROR|WARNING", t))[:1500])
    godot("--path", src, "-s", os.path.join(ROOT, "tools", "dev", "engine_license.gd"), "++", os.path.join(to, "Godot-license.txt").replace("\\", "/"))
    for f in glob.glob(os.path.join(ROOT, "docs", "licenses", "*.txt")):
        shutil.copy2(f, to)
    shutil.copy2(os.path.join(ROOT, "docs", "HOWTO.txt"), os.path.join(to, "操作說明.txt"))
    return version, to


def prove(to: str) -> bool:
    """Starts a copy that has nothing beside it: other folder, other user folder, no engine."""
    bare = os.path.join(BOX, "bare")
    shutil.rmtree(bare, ignore_errors=True)
    os.makedirs(bare)
    shutil.copy2(os.path.join(to, "RollCall.exe"), bare)
    os.makedirs(SHOTS, exist_ok=True)
    env = dict(os.environ, APPDATA=os.path.join(bare, "user"), PATH=r"C:\Windows\System32;C:\Windows")
    os.makedirs(env["APPDATA"])
    return all([_film(bare, env, "title", []), _film(bare, env, "play", ["++", "--play", "--seed", "1"])])


def _film(bare: str, env: dict, name: str, more: list[str]) -> bool:
    film = os.path.join(bare, name)
    os.makedirs(film)
    r = subprocess.run([os.path.join(bare, "RollCall.exe"), "--audio-driver", "Dummy", "--resolution", "1280x720", "--position", "-4000,-4000", "--fixed-fps", "10",
                        "--write-movie", os.path.join(film, "f.png"), "--quit-after", "40", *more], capture_output=True, timeout=100, env=env, cwd=bare)
    said = (r.stdout + r.stderr).decode("utf-8", "replace")
    frames = sorted(glob.glob(os.path.join(film, "*.png")))
    logs = glob.glob(os.path.join(env["APPDATA"], "**", "*.log"), recursive=True)
    text = said + "".join(open(p, encoding="utf-8", errors="replace").read() for p in logs)
    bad = [t for t in text.splitlines() if re.search(r"SCRIPT ERROR|Failed|Cannot", t)]
    print(f"standalone {name}: exit {r.returncode}, {len(frames)} frames, {len(bad)} script or loading errors")
    print("\n".join(bad[:8]))
    if frames:
        shutil.copy2(frames[-1], os.path.join(SHOTS, f"standalone_{name}.png"))
    return r.returncode == 0 and len(frames) >= 30 and not bad


def main() -> int:
    version, to = build()
    ok = prove(to)
    exe = os.path.join(to, "RollCall.exe")
    if ok:
        shutil.make_archive(os.path.join(OUT, f"RollCall-{version}-windows"), "zip", OUT, version)
    print(exe, f"{os.path.getsize(exe) / 1e6:.0f} MB", hashlib.sha256(open(exe, "rb").read()).hexdigest())
    print("EXPORT", "OK" if ok else "NO")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
