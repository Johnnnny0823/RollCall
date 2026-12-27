extends UiPage
## The last sheet: what was arranged in the afternoon on the left, what it led to at night
## on the right, a line drawn between them. No totals. After the roll call of the third day
## the other days are on it too, and the story lets go of the player without sending them away.

var w: World
var who := ""
var _pairs := []
var _rest := PackedStringArray()
var _fair := ""
var _days := false            ## three days are over


func _init() -> void:
	extent = Vector2i(612, 316)


func layout() -> void:
	_days = w.flags.get("ending", "") == "days" or w.day >= Days.LAST
	_pairs = UiFacts.pairs(w)
	_fair = UiFacts.fair(w)
	_rest = UiFacts.rest(w, 4) if not _days else UiFacts.later(w, 6)
	var x := 16
	for q: Array in (Words.DAYS_GO if _days else Words.RECAP_GO):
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
	pen.hand(Words.DAYS.title if _days else r.title, x + 24, y + 18, UiLook.INK1, 22)
	_tag(pen, x + 22, y + 48, Words.DAYS.first if _days else r.did, "yellow")
	if _days:
		_three(pen, x, y)
	else:
		_tag(pen, x + 286, y + 48, r.led, "cen")
		_one(pen, x, y)
	_people(pen, x + 24, y + 171)
	pen.hand(_fair, x + extent.x - 24 - UiLook.hand_width(_fair, 13), y + 246, Color(UiLook.INK1, clampf((t - 1.4) * 2.0, 0.0, 1.0)), 13)
	pen.box(x + 20, y + 261, extent.x - 40, 1, UiLook.PAPER2)
	pen.text(Words.DAYS.over if _days else r.over, x + 24, y + 267, UiLook.RED0)
	for s in spots:
		tab(pen, s, s.label, "yellow" if s.id in ["restart_same", "stay"] and s.id == spots[0].id else "cream", 3 + s.id.length())
	foot(pen, [["=← →", Words.PICK], ["use", Words.MENU.yes]])


func _tag(pen: UiPen, x: int, y: int, s: String, tone: String) -> void:
	pen.tape(x, y, UiLook.width(s) + 20, 17, tone, 3 + s.length())
	pen.text(s, x + 9, y + 3, UiLook.INK1)


func _one(pen: UiPen, x: int, y: int) -> void:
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


func _three(pen: UiPen, x: int, y: int) -> void:
	## The first afternoon in short, then what became of the days after it.
	var top := y + 72
	for i in _pairs.size():
		var k := clampf((t - 0.15 - i * 0.16) * 3.0, 0.0, 1.0)
		var q: Array = _pairs[i]
		pen.hand(q[0], x + 26, top, Color(UiLook.INK1, k), 15)
		_string(x + 30 + UiLook.hand_width(q[0], 15), x + 184, top + 8, clampf(k * 1.6 - 0.6, 0.0, 1.0), i)
		pen.hand(q[1], x + 192, top, Color(UiLook.BLUE, k), 15)
		top += 21
	_tag(pen, x + 196, y + 168, Words.DAYS.then, "cen")
	var wide := 0
	for id: String in Story.friends(w) + ["player"]:
		wide = maxi(wide, UiLook.hand_width(_say(id), 13))
	var x0 := maxi(200, 24 + 82 + wide + 14)
	var cols := columns(_rest, extent.x - 20 - x0)
	var i := 0
	for col: Array in cols:
		for j in col.size():
			var k := clampf((t - 0.9 - i * 0.12) * 3.0, 0.0, 1.0)
			pen.box(x + x0, y + 191 + j * 18 + 6, 4, 4, Color(UiLook.INK4, k))
			pen.hand(col[j], x + x0 + 10, y + 191 + j * 18, Color(UiLook.INK2, k), 14)
			i += 1
		x0 += _broad(col) + 10 + 16
	var n := w.home_mates().size() + 1
	var s: String = Words.fill(Words.DAYS.all, Words.COUNT[n]) if n == Story.friends(w).size() + 1 else (Words.DAYS.alone if n == 1 else Words.fill(Words.DAYS.some, n))
	pen.hand(s, x + 200, y + 22, Color(UiLook.RED0, clampf((t - 0.6) * 2.0, 0.0, 1.0)), 17)


static func _broad(col: Array) -> int:
	return col.reduce(func(m: int, s: String) -> int: return maxi(m, UiLook.hand_width(s, 14)), 0)


static func columns(all: Array, room: int) -> Array:
	## Two columns of three lines in which no line runs into its neighbour. What finds no room is left out, the least telling first.
	for n in range(mini(6, all.size()), 0, -1):
		var best := [all.slice(0, n), []] if n <= 3 and _broad(all.slice(0, n)) + 10 <= room else []
		var least := room + 1 if best.is_empty() else 0
		for bits in 1 << n:
			var a := range(n).filter(func(i: int) -> bool: return bits >> i & 1 == 0).map(func(i: int) -> String: return all[i])
			var b := range(n).filter(func(i: int) -> bool: return bits >> i & 1 == 1).map(func(i: int) -> String: return all[i])
			if a.size() > 3 or b.size() > 3 or b.is_empty():
				continue
			var wide := _broad(a) + _broad(b) + 36
			if wide < least:
				least = wide
				best = [a, b]
		if not best.is_empty():
			return best
	return [all.slice(0, 1), []]


func _say(id: String) -> String:
	if id == "player" or UiFacts.home(w, w.mates[id]):
		return Words.RECAP.here
	var m: Mate = w.mates[id]
	if m.known_dead:
		return Words.RECAP.gone
	return Words.fill(Words.DAYS.away, UiFacts.spot(w, m.last_place)) if _days else Words.fill(Words.RECAP.away, UiFacts.spot(w, m.last_place), Lines.clock(m.last_clock))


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
	for id: String in Story.friends(w) + ["player"]:
		var here: bool = id == "player" or UiFacts.home(w, w.mates[id])
		var cy := y + i * (18 if w.mates.size() > 3 else 22)
		pen.edge(x, cy + 2, 15, 15, UiLook.INK3)
		if here:
			var u := pen.u
			draw_polyline(PackedVector2Array([Vector2(x + 3, cy + 9) * u, Vector2(x + 6, cy + 14) * u, Vector2(x + 16, cy - 2) * u]), UiLook.RED, 2.2 * u, true)
		pen.hand(Words.name_of(id), x + 24, cy, UiLook.INK1, 17)
		pen.hand(_say(id), x + 82, cy + 4, UiLook.INK4 if here else UiLook.RED0, 13)
		i += 1
