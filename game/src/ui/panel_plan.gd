extends UiPage
## The blackboard: what to do with the day, in chalk.

const MAP_X := 380

var w: World
var who := ""
var _row := 34
var top := 54                  ## where the first line stands
var carried := false           ## the copy that is read on the way


func _init() -> void:
	extent = Vector2i(580, 318)


func layout() -> void:
	var rows := _rows()
	_row = clampi((290 - top) / maxi(1, rows.size()), 22, 36)
	for i in rows.size():
		var r: Array = rows[i]
		spot(r[0], 26, top + i * _row, 338, _row - 4, "note", {"on": r[3], "title": r[1], "more": r[2], "place": r[4]})
	spot("close", 466, 264, 90, 21)


func _rows() -> Array:
	## The board is the simulation's; reading the last sheet again is all this page adds.
	var out: Array = Story.plans(w).duplicate()
	if w.is_set("goal_done") and not out.any(func(r: Array) -> bool: return r[0] == "plan:end"):
		out.append(["recap", Words.PLAN.end, Words.PLAN.again, true, "base"])
	return out


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen)
	var x := base.x
	var y := base.y
	pen.box(x + 5, y + 8, extent.x, extent.y, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("plan", func() -> Texture2D: return UiArt.board(580, 318, 12).tex()), x, y)
	_head(pen, x, y)
	pen.right(Lines.clock(w.clock), x + 554, y + 28, UiLook.CHALK1)
	var now: String = w.flags.get("plan", "")
	for i in spots.size():
		var s := spots[i]
		if s.kind != "note":
			continue
		var r: Rect2i = s.r
		var hot := i == at
		var ink := UiLook.CHALK if s.on else Color(UiLook.CHALK, 0.45)
		if hot:
			ink = UiLook.YELLOW
			_scribble(pen, r)
		var bx := r.position.x + 5
		var by := r.position.y + (r.size.y - 13) / 2
		pen.edge(bx, by, 13, 13, ink)
		var chosen_now: bool = s.id == "plan:" + now
		if not s.on or (chosen_now and not carried):
			_tick(pen, bx, by)
		elif chosen_now:                # meant to be done today, but not done yet
			pen.box(bx + 4, by + 4, 5, 5, UiLook.YELLOW)
		var px := 20 if _row >= 32 else 17
		var ty := r.position.y + (r.size.y - px) / 2 - 1
		var x1 := bx + 23 + pen.hand(s.title, bx + 23, ty, ink, px) + 9
		var note := _fit_in(Words.PLAN.today if chosen_now else String(s.more), r.end.x - 4 - x1, 12)
		pen.hand(note, x1, ty + px - 14, UiLook.YELLOW if chosen_now else (UiLook.CHALK if hot else Color(UiLook.CHALK1, 0.9 if s.on else 0.5)), 12)
	UiMap.draw(pen, w, x + MAP_X, y + 66, UiLook.CHALK, Color(UiLook.CHALK1, 0.75), _place())
	if at < spots.size() and spots[at].kind == "note":         # the whole note, for whoever is choosing it
		pen.hand(spots[at].title, x + MAP_X + 2, y + 172, UiLook.YELLOW, 16)
		pen.hand_lines(UiLook.block(spots[at].more, 172, 14), x + MAP_X + 2, y + 193, UiLook.CHALK, 14, 18)
	elif carried:
		_side(pen, x + MAP_X + 2, y + 174)
	elif w.home_mates().size() == w.mates.size():
		pen.hand(Words.PLAN.full, x + MAP_X + 2, y + 174, UiLook.CHALK1, 14)
	if carried:
		tab(pen, find("close"), Words.BOOK.close, "cream", 7)
		foot(pen, [["=↑ ↓", Words.TASKS.look], ["tasks", Words.BOOK.close]])
	else:
		tab(pen, find("close"), Words.PLAN.close, "cream", 7)
		foot(pen, [["use", Words.MENU.yes], ["pause", Words.PLAN.close]])


func _head(pen: UiPen, x: int, y: int) -> void:
	pen.hand(Words.PLAN.title, x + 26, y + 19, UiLook.CHALK, 24)


func _side(_pen: UiPen, _x: int, _y: int) -> void:
	pass


static func _fit_in(s: String, room: int, px: int) -> String:
	if UiLook.hand_width(s, px) <= room:
		return s
	while s.length() > 1 and UiLook.hand_width(s + "…", px) > room:
		s = s.left(-1)
	return s + "…"


func _place() -> String:
	return spots[at].get("place", "") if at < spots.size() else ""


func _tick(pen: UiPen, x: int, y: int) -> void:
	var u := pen.u
	draw_polyline(PackedVector2Array([Vector2(x + 2, y + 6) * u, Vector2(x + 6, y + 11) * u, Vector2(x + 15, y - 3) * u]), UiLook.YELLOW, 2.0 * u, true)


func _scribble(pen: UiPen, r: Rect2i) -> void:
	## A quick chalk loop around the line under the cursor.
	var u := float(pen.u)
	var c := Vector2(r.get_center()) * u
	var a := Vector2(r.size.x * 0.5 + 2.0, r.size.y * 0.5 + 1.0) * u
	var pts := PackedVector2Array()
	for i in 41:
		var k := i / 40.0 * TAU * 1.04 - 2.4
		var q := Vector2(cos(k), sin(k))
		var n := pow(pow(absf(q.x), 6.0) + pow(absf(q.y), 6.0), -1.0 / 6.0)      # a rounded box, not an oval
		pts.append(c + q * n * a + Vector2(sin(i * 1.7), cos(i * 2.3)) * 0.7 * u)
	draw_polyline(pts, Color(UiLook.YELLOW, 0.8), 1.4 * u, true)
