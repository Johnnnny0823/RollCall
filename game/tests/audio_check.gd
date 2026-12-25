extends SceneTree
## Checks the sound without anyone hearing it: every event has a sound, the song stays on the
## simulation's playhead, each part of the day is neither silent nor clipped.
##   sbx.py audio --timeout 200 -- --headless -s res://tests/audio_check.gd ++ [events follow scenes menus] [--out DIR]
## --out keeps what was mixed as WAV files. The work is in audio_check_body.gd: this file is
## compiled before the autoload names exist.

var _on := false


func _process(_dt: float) -> bool:
	if not _on:
		_on = true
		root.add_child((load("res://tests/audio_check_body.gd") as GDScript).new())
	OS.delay_msec(6)           # a headless engine would otherwise spin
	return false
