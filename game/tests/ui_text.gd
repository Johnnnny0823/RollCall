extends SceneTree
## godot --headless --path game -s res://tests/ui_text.gd
## The work is in ui_text_body.gd: this file is compiled before the autoload names exist.

var _on := false


func _process(_dt: float) -> bool:
	if not _on:
		_on = true
		root.add_child((load("res://tests/ui_text_body.gd") as GDScript).new())
	return false
