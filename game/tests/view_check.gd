extends SceneTree
## Checks the stage: rebinding, every event, frame times, whole-number pixels, steady scrolling.
##   sbx.py view -- --resolution 1920x1080 --audio-driver Dummy -s res://tests/view_check.gd ++ [rebind events things people perf pixels scroll]
## The work is in view_check_body.gd: this file is compiled before the autoload names exist.

var _on := false


func _process(_dt: float) -> bool:
	if not _on:
		_on = true
		root.add_child((load("res://tests/view_check_body.gd") as GDScript).new())
	return false
