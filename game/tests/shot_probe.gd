extends SceneTree
## Proves that an off-screen window still renders: draws the ground and saves a picture.

var n := 0


func _init() -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/art/ground.png")
	s.centered = false
	root.add_child(s)


func _process(_d: float) -> bool:
	n += 1
	if n == 4:
		var img := root.get_texture().get_image()
		img.save_png(OS.get_cmdline_user_args()[0])
		print(img.get_size(), " ", img.get_pixel(600, 300), " window at ", DisplayServer.window_get_position(), " ", RenderingServer.get_video_adapter_name())
		return true
	return false
