extends UiPage
## The notebook of the one who had read three hundred volumes: ten rules in one column. Seven of them are good, and
## nothing on the page says which three are not, until there is something to hold against it.

var w: World
var who := ""


func _init() -> void:
	extent = Vector2i(404, 326)


func layout() -> void:
	spot("close", 296, 294, 90, 21)


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen)
	var x := base.x
	var y := base.y
	pen.box(x + 5, y + 8, extent.x - 8, extent.y - 34, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("rules", func() -> Texture2D: return UiArt.page(396, 286, 23, true).tex()), x, y)
	pen.hand(Words.RULES.title, x + 40, y + 14, UiLook.RED0, 22)
	pen.hand(Words.RULES.by, x + 44 + UiLook.hand_width(Words.RULES.title, 22) + 10, y + 23, UiLook.INK4, 12)
	for i in (Words.RULES.list as Array).size():
		var top := y + 47 + i * 21
		pen.hand("%d" % (i + 1), x + 40, top, UiLook.RED0, 14)
		pen.hand(Words.RULES.list[i], x + 60, top, UiLook.BLUE, 14)
		if w.is_set("net_file") and i in Words.RULES.wrong:
			pen.box(x + 58, top + 9, UiLook.hand_width(Words.RULES.list[i], 14) + 4, 1, UiLook.RED0)
	if w.is_set("net_file"):
		pen.hand(Words.RULES.file, x + 40, y + 261, UiLook.RED0, 13)
	tab(pen, find("close"), Words.RULES.close, "cream", 7)
	foot(pen, [["pause", Words.RULES.close]])
