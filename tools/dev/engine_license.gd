extends SceneTree
## Writes the licence texts that must travel with a build of the game.
func _init() -> void:
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	out.store_string("This game uses Godot Engine %s, available under the following license:\n\n%s\n\n" % [Engine.get_version_info().string, Engine.get_license_text()])
	out.store_string("Parts of the engine by third parties\n====================================\n")
	for c: Dictionary in Engine.get_copyright_info():
		out.store_string("\n%s\n" % c.name)
		for part: Dictionary in c.parts:
			out.store_string("    (c) %s\n    License: %s\n" % ["\n    (c) ".join(part.copyright), part.license])
	var texts := Engine.get_license_info()
	for id: String in texts:
		out.store_string("\n\n-------- %s --------\n%s\n" % [id, texts[id]])
	quit()
