extends SceneTree
## Loads every interface script, which is what makes the parser look at it. Waits one frame
## because the autoload names are only known after the tree has started.


func _process(_dt: float) -> bool:
	var bad := 0
	for f in DirAccess.get_files_at("res://src/ui"):
		if not f.ends_with(".gd"):
			continue
		var s: Variant = load("res://src/ui/" + f)
		if s == null or not (s as GDScript).can_instantiate():
			bad += 1
			print("BAD ", f)
	print("ui scripts broken: ", bad)
	quit(1 if bad else 0)
	return true
