extends SceneTree
## godot --path game --resolution 1920x1080 --disable-vsync --audio-driver Dummy -s res://tests/ui_cost.gd
## The work is in ui_cost_body.gd: this file is compiled before the autoload names exist.

var _on := false


func _process(_dt: float) -> bool:
	if not _on:
		_on = true
		root.add_child((load("res://tests/ui_cost_body.gd") as GDScript).new())
	return false
