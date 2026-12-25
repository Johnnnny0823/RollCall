extends UiPage
## Who made it, and under which licences the borrowed parts are used.


func _init() -> void:
	extent = Vector2i(480, 290)
	ring = false


func layout() -> void:
	spot("licence", 120, 248, 128, 21)
	spot("back", 262, 248, 100, 21)


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen, 0.66)
	var x := base.x
	var y := base.y
	pen.box(x + 5, y + 8, extent.x, extent.y, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("about", func() -> Texture2D: return UiArt.page(480, 290, 51, true).tex()), x, y)
	pen.hand(Words.CREDITS.title, x + 26, y + 20, UiLook.INK1, 22)
	var top := float(y + 56)
	for s: String in Words.CREDITS.text:
		pen.box(x + 27, top + 4, 4, 4, UiLook.RED)
		top = pen.lines(UiLook.block(s, 408), x + 38, top, UiLook.INK1, 16) + 8
	for id: String in ["licence", "back"]:
		tab(pen, find(id), Words.CREDITS.licence if id == "licence" else Words.MENU.back, "yellow" if id == "licence" else "cream", id.length())
		if is_on(id):
			frame_focus(pen, find(id), UiLook.RED)
	foot(pen, [["use", Words.MENU.yes], ["pause", Words.MENU.back]])
