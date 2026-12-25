extends SceneTree
## Saves pictures of the stage.
##   sbx.py view -- --resolution 1280x720 --audio-driver Dummy -s res://tests/view_shot.gd ++ NAME OUT.png [NAME OUT.png ...]
##   ... ++ all DIR          every pose in view_poses.gd
## The work is in view_shot_body.gd: this file is compiled before the autoload names exist.

var _on := false


func _process(_dt: float) -> bool:
	if not _on:
		_on = true
		root.add_child((load("res://tests/view_shot_body.gd") as GDScript).new())
	return false
