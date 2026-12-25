extends SceneTree


func _process(_dt: float) -> bool:
	var t: Texture2D = load("res://assets/art/ground.png")
	print(t, t.get_size(), t.get_image().get_pixel(700, 500), RenderingServer.get_default_clear_color())
	var c: Texture2D = load("res://assets/art/char_player.png")
	print(c, c.get_size(), c.get_image().get_pixel(16, 20))
	quit()
	return true
