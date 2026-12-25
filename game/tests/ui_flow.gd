extends SceneTree
## godot --headless --path game -s res://tests/ui_flow.gd
## Autoloads have no name yet while a -s script compiles, so the test itself waits a frame.


func _process(_dt: float) -> bool:
	if root.get_node_or_null("Flow") == null:
		var n: Node = (load("res://tests/ui_flow_body.gd") as GDScript).new()
		n.name = "Flow"
		root.add_child(n)
	return false
