"""Where the scripts of the campus painter write: into game/, or into a staging folder while the game is being tested.

  RC_OUT=D:/some/folder python tools/art/place.py        everything goes there, flat, next to copies of what others own

Import this before anything that takes ART or DATA from px.py.
"""
from __future__ import annotations

import os
import shutil

import px

GAME_ART, GAME_DATA = px.ART, px.DATA
OUT = os.environ.get("RC_OUT", "")
if OUT:
    px.ART = px.DATA = os.path.abspath(OUT)
    os.makedirs(px.ART, exist_ok=True)
    for _f in ("props.json", "extras.json"):                # read by the painter and by campuscheck.py, written by neither
        if not os.path.exists(os.path.join(px.DATA, _f)):
            shutil.copyfile(os.path.join(GAME_DATA, _f), os.path.join(px.DATA, _f))


def find(name: str) -> str:
    """A picture or a data file: the staged one if there is one."""
    for d in (px.DATA if name.endswith(".json") else px.ART, GAME_DATA if name.endswith(".json") else GAME_ART):
        if os.path.exists(os.path.join(d, name)):
            return os.path.join(d, name)
    raise FileNotFoundError(name)
