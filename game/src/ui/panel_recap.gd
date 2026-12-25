extends UiPage
## The last sheet: what was arranged in the afternoon on the left, what it led to at night
## on the right, a line drawn between them. No totals.

var w: World
var who := ""
var _pairs := []
var _rest := PackedStringArray()


func _init() -> void:
	extent = Vector2i(612, 316)


func layout() -> void:
	_pairs = UiFacts.pairs(w)
	_rest = UiFacts.rest(w, 4)
	var x := 16
	for q: Array in Words.RECAP_GO:
		var wide := UiLook.width(q[1]) + 26
		spot(q[0], x, 286, wide, 21, "button", {"label": q[1]})
		x += wide + 9
	var spare := (extent.x - 7 - x) / 2          # centre the row whatever the words measure
	for s in spots:
		s.r.position.x += spare


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen, 0.7)
	var x := base.x
	var y := base.y
	var r := Words.RECAP
	pen.box(x + 5, y + 8, extent.x, extent.y, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("recap", func() -> Texture2D: return UiArt.page(612, 316, 41, true).tex()), x, y)
	pen.hand(r.title, x + 24, y + 18, UiLook.INK1, 22)
	pen.tape(x + 22, y + 48, 44, 17, "yellow", 3)
	pen.text(r.did, x + 31, y + 51, UiLook.INK1)
	pen.tape(x + 286, y + 48, 44, 17, "cen", 5)
	pen.text(r.led, x + 295, y + 51, UiLook.INK1)
	var top := y + 72
	for i in _pairs.size():
		var k := clampf((t - 0.15 - i * 0.16) * 3.0, 0.0, 1.0)
		var q: Array = _pairs[i]
		pen.hand(q[0], x + 26, top, Color(UiLook.INK1, k), 16)
		_string(x + 32 + UiLook.hand_width(q[0], 16), x + 280, top + 9, clampf(k * 1.6 - 0.6, 0.0, 1.0), i)
		pen.hand(q[1], x + 290, top, Color(UiLook.BLUE, k), 16)
		top += 23
	for i in _rest.size():
		var k := clampf((t - 0.9 - i * 0.12) * 3.0, 0.0, 1.0)
		pen.box(x + 291, top + 8, 4, 4, Color(UiLook.INK4, k))
		pen.hand(_rest[i], x + 302, top, Color(UiLook.INK2, k), 15)
		top += 20
	_people(pen, x + 24, y + 171)
	pen.box(x + 20, y + 261, extent.x - 40, 1, UiLook.PAPER2)
	pen.text(r.over, x + 24, y + 267, UiLook.RED0)
	for s in spots:
		tab(pen, s, s.label, "yellow" if s.id == "restart_same" else "cream", 3 + s.id.length())
	foot(pen, [["=← →", Words.PICK], ["use", Words.MENU.yes]])


func _string(x0: float, x1: float, y: float, k: float, i: int) -> void:
	if k <= 0.0 or x1 - x0 < 12.0:
		return
	var u := float(UiLook.u)
	var pts := PackedVector2Array()
	var n := 14
	for j in n + 1:
		var f := j / float(n)
		if f > k:
			break
		pts.append(Vector2(lerpf(x0, x1, f), y + sin(f * PI) * (3.0 if i % 2 == 0 else -3.0) + sin(j * 1.9 + i) * 0.4) * u)
	if pts.size() > 1:
		draw_polyline(pts, UiLook.INK4, 1.2 * u, true)
	if k >= 1.0:
		var e := Vector2(x1, y) * u
		draw_polyline(PackedVector2Array([e + Vector2(-6, -4) * u, e, e + Vector2(-6, 4) * u]), UiLook.INK4, 1.2 * u, true)


func _people(pen: UiPen, x: int, y: int) -> void:
	var i := 0
	for id: String in ["cen", "you", "man", "player"]:
		var here: bool = id == "player" or UiFacts.home(w, w.mates[id])
		var cy := y + i * 22
		pen.edge(x, cy + 2, 15, 15, UiLook.INK3)
		if here:
			var u := pen.u
			draw_polyline(PackedVector2Array([Vector2(x + 3, cy + 9) * u, Vector2(x + 6, cy + 14) * u, Vector2(x + 16, cy - 2) * u]), UiLook.RED, 2.2 * u, true)
		pen.hand(Words.name_of(id), x + 24, cy, UiLook.INK1, 17)
		var say: String = Words.RECAP.here
		if not here:
			var m: Mate = w.mates[id]
			say = Words.RECAP.gone if m.known_dead else Words.fill(Words.RECAP.away, UiFacts.zone(w, m.last_place), Lines.clock(m.last_clock))
		pen.hand(say, x + 66, cy + 4, UiLook.INK4 if here else UiLook.RED0, 13)
		i += 1
