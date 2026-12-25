extends UiPage
## Pause. The world stays visible behind it.


func _init() -> void:
	full = true
	ring = false


func layout() -> void:
	var rows := [["resume", Words.MENU.resume], ["load", Words.MENU.load], ["set", Words.MENU.settings], ["to_title", Words.MENU.title], ["quit", Words.MENU.quit]]
	var y := (extent.y - rows.size() * 27) / 2 + 14
	for i in rows.size():
		spot(rows[i][0], 36, y + i * 27, 118, 21, "button", {"label": rows[i][1], "on": rows[i][0] != "load" or UiFiles.any()})


func press(s: Dictionary) -> void:
	match s.id:
		"to_title":
			question(Words.MENU.ask_title, "to_title", Words.MENU.yes, Words.MENU.no)
		"quit":
			question(Words.MENU.ask_quit, "quit", Words.MENU.yes, Words.MENU.no)
		_:
			chosen.emit(s.id)


func _draw() -> void:
	var pen := UiPen.new(self)
	pen.box(-4, -20, extent.x + 8, extent.y + 40, Color(UiLook.INK, 0.34))
	shade(pen, 260, 0.8)
	if asking.is_empty():
		pen.rimmed(Words.MENU.pause, 38, spots[0].r.position.y - 44, UiLook.PAPER, UiLook.INK, 2)
		for i in spots.size():
			strip(pen, spots[i], i)
		foot(pen, [["use", Words.MENU.yes], ["pause", Words.MENU.resume]])
	draw_question(pen)
