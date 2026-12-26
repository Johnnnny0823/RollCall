extends UiPage
## Somebody got up early. Or nobody did, and there is a ration and no note.

var w: World
var who := "none"


func _init() -> void:
	extent = Vector2i(456, 248)


func layout() -> void:
	spot("close", 178, 212, 100, 21)


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen)
	var x := base.x
	var y := base.y
	pen.box(x + 5, y + 8, extent.x, extent.y, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("desk_b", func() -> Texture2D: return UiArt.desk(456, 248, 8).tex()), x, y)
	var note := who if Words.BREAKFAST.has(who) else "none"
	var from := note.get_slice("_", 0)          # "man_again" is still from her, with other words
	if from == "none":
		_shadow(pen, x + 228, y + 128, 62)
		pen.icon_mid("ui_ration", x + 228, y + 108)
	else:
		_things(pen, x + 92, y + 146, from, note)
		_note(pen, x + 184, y + 20, from, note)
	var s: String = Words.BREAKFAST_GOT[note]
	var got: String = {"man": "key", "you": "kit"}.get(note, "")
	var wide := UiLook.width(s) + (24 if got != "" else 0) + 16
	var gx := x + 228 - wide / 2
	pen.tape(gx, y + 183, wide, 20, "black", 5, 0.9)
	if got != "":
		pen.icon_mid(got, gx + 16, y + 193)
	pen.text(s, gx + (30 if got != "" else 8), y + 188, UiLook.PAPER)
	tab(pen, find("close"), Words.BREAKFAST_CLOSE, "yellow", 4)
	foot(pen, [["use", Words.BREAKFAST_CLOSE]])


static func _shadow(pen: UiPen, x: int, y: int, w_px: int) -> void:
	pen.box(x - w_px / 2 + 2, y, w_px, 3, Color(UiLook.INK, 0.28))
	pen.box(x - w_px / 2 + 5, y + 3, w_px - 6, 1, Color(UiLook.INK, 0.2))


func _things(pen: UiPen, x: int, y: int, from: String, note: String) -> void:
	## The bag, and beside it whatever that person would have put there.
	var bag := UiLook.icon_size("ui_bag")
	if note == "man":      # its bow sticks out from under the bag
		pen.icon("key", x + 18, y - 6)
	_shadow(pen, x - 8, y, bag.x - 14)
	pen.icon("ui_bag" if bag.x > 0 else "bread_bag", x - 8 - bag.x / 2, y - bag.y)
	match from:
		"man":
			_shadow(pen, x - 28, y + 20, 34)
			pen.tex(UiLook.made("bun", func() -> Texture2D: return UiArt.bun().tex()), x - 52, y - 4)
		"you":
			_shadow(pen, x + 30, y + 16, 42)
			pen.tex(UiLook.made("aid", func() -> Texture2D: return UiArt.first_aid().tex()), x + 8, y - 21)
			pen.icon("crane", x - 48, y + 4)
			pen.icon("crane", x - 30, y + 8)
		"cen":
			_shadow(pen, x + 36, y + 12, 18)
			pen.tex(UiLook.made("cup", func() -> Texture2D: return UiArt.cup().tex()), x + 24, y - 25)
			_steam(pen, x + 37, y - 28)
			_steam(pen, x + 41, y - 30)


func _note(pen: UiPen, x: int, y: int, from: String, note: String) -> void:
	pen.tex(UiLook.made("bnote", func() -> Texture2D: return UiArt.slip(252, 152, UiLook.PAPER, 77).tex()), x, y)
	pen.tape(x + 98, y - 6, 54, 13, "cream", 3)
	var list: Array = Words.BREAKFAST[note]
	var top := y + 20
	for i in 3:
		var a := clampf((t - 0.15 - i * 0.22) * 4.0, 0.0, 1.0)
		pen.hand(list[i], x + 18, top, Color(UiLook.BLUE, a), 16)
		top += 25
	var a2 := clampf((t - 0.9) * 4.0, 0.0, 1.0)
	pen.hand(list[3], x + 232 - UiLook.hand_width(list[3], 18), y + 114, Color(UiLook.INK1, a2), 18)
	if from == "cen":
		pen.tex(UiLook.made("staff", func() -> Texture2D: return UiArt.staff(120, 34).tex()), x + 20, y + 104, Color(1, 1, 1, a2))


func _steam(pen: UiPen, x: int, y: int) -> void:
	## One wisp, drawn like the ones painted on the bag, but moving.
	for i in 13:
		var a := sin(PI * (i + 1) / 14.0) * (0.75 + 0.25 * sin(t * 1.7))
		pen.box(x + roundi(sin(i * 0.62 - t * 2.4) * 1.5), y - i, 1, 1, Color(UiLook.PAPER, a))
