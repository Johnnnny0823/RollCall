extends UiPage
## The title, over the campus as it is this afternoon.

const CELL := 48
const TILT := [0, 2, -1, 1, -2, 0]

var _rows: Array = []        ## [id, label, note]
var _note := ""


func _init() -> void:
	full = true
	ring = false


func layout() -> void:
	_rows.clear()
	var last := UiFiles.newest()
	if not last.is_empty():
		_rows.append(["load:" + String(last.slot), Words.MENU["continue"], (Words.LOAD.last + "　" if UiFiles.old(last) else "") + UiFiles.told(last)])
	_rows.append(["eve", Words.MENU.eve, ""])
	_rows.append(["new", Words.MENU.new, ""])
	if UiFiles.any():
		_rows.append(["load", Words.MENU.load, ""])
	_rows.append_array([["set", Words.MENU.settings, ""], ["about", Words.MENU.credits, ""], ["quit", Words.MENU.quit, ""]])
	var step := 26
	var y := maxi(150, extent.y - 40 - _rows.size() * step)
	for i in _rows.size():
		spot(_rows[i][0], 36, y + i * step, 118, 21, "button", {"label": _rows[i][1], "note": _rows[i][2]})


func press(s: Dictionary) -> void:
	_note = ""
	chosen.emit(s.id)


func failed(_slot: String) -> void:
	_note = Words.LOAD.failed
	_refit()


func _draw() -> void:
	var pen := UiPen.new(self)
	shade(pen, 330, 0.86)
	_letters(pen, 34, 40)
	for i in spots.size():
		strip(pen, spots[i], i)
	if _note != "":
		pen.rimmed(_note, 36, spots[0].r.position.y - 20, UiLook.ORANGE1, UiLook.INK)
	pen.rimmed(Words.fill(Words.MENU.version, ProjectSettings.get_setting("application/config/version", "")), 14, extent.y - 21, UiLook.PAPER2, UiLook.INK)
	foot(pen, [["=↑ ↓", Words.PICK], ["use", Words.MENU.yes]])


func _letters(pen: UiPen, x: int, y: int) -> void:
	if UiLook.has_sprite("logo"):
		pen.icon("logo", x, y)
		return
	# Six boxes of a roll sheet; the last one has been ticked.
	for i in Words.GAME.length():
		var bx := x + i * (CELL + 3)
		var by: int = y + TILT[i % TILT.size()]
		pen.box(bx + 2, by + 3, CELL, CELL + 2, Color(UiLook.INK, 0.4))
		pen.box(bx, by, CELL, CELL + 2, UiLook.INK)
		pen.box(bx + 1, by + 1, CELL - 2, CELL, UiLook.PAPER)
		pen.box(bx + 1, by + CELL - 1, CELL - 2, 2, UiLook.PAPER2)
		pen.box(bx + 4, by + 4, CELL - 8, 1, Color(UiLook.BLUE1, 0.25))
		pen.box(bx + 4, by + CELL - 4, CELL - 8, 1, Color(UiLook.BLUE1, 0.25))
		pen.text(Words.GAME[i], bx + (CELL - 39) / 2, by + 8, UiLook.INK1 if i < 2 else UiLook.INK1, 3)
	var u := float(UiLook.u)
	var k := clampf((t - 0.5) / 0.35, 0.0, 1.0)
	if k > 0.0:
		var o := Vector2(x + 5 * (CELL + 3), y)
		var a := (o + Vector2(24, 34)) * u
		var b := (o + Vector2(33, 47)) * u
		var c := (o + Vector2(58, 12)) * u
		var pts := PackedVector2Array([a, a.lerp(b, minf(1.0, k * 3.0))])
		if k > 0.33:
			pts.append(b.lerp(c, (k - 0.33) / 0.67))
		draw_polyline(pts, UiLook.INK, 7.0 * u, true)
		draw_polyline(pts, UiLook.RED, 4.4 * u, true)
	var w := UiLook.width(Words.MENU.school) + 18
	pen.tape(x + 2, y + CELL + 10, w, 17, "yellow", 3)
	pen.text(Words.MENU.school, x + 11, y + CELL + 13, UiLook.INK1)
