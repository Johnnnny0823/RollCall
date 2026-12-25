extends SceneTree
## Saves pictures of the interface.
##   sbx.py ui -- --resolution 1280x720 --audio-driver Dummy -s res://tests/ui_shot.gd ++ OUT_DIR [name,name...]
## The work is in ui_shot_body.gd: this file is compiled before the autoload names exist.

var _on := false


func _process(_dt: float) -> bool:
	if not _on:
		_on = true
		root.add_child((load("res://tests/ui_shot_body.gd") as GDScript).new())
	return false
