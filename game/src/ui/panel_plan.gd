extends UiPage
## The blackboard: what to do with the day, in chalk.

const ROW := 40

var w: World
var who := ""


func _init() -> void:
	extent = Vector2i(560, 300)


func layout() -> void:
	var y := 56
	for r: Array in _rows():
		spot(r[0], 26, y, 318, ROW - 5, "note", {"on": r[3], "title": r[1], "more": r[2], "place": r[4]})
		y += ROW
	spot("close", 446, 246, 90, 21)


func _rows() -> Array:
	var p := Words.PLAN
	var out := []
	for id: String in ["cen", "you", "man"]:
		var m: Mate = w.mates[id]
		if not w.home(id) and not m.known_dead:
			out.append(["plan:" + id, Words.fill(p.find, Words.name_of(id)), UiFacts.where(w, id).text, true, m.last_place])
	var crate: Thing = w.things.get("crate")
	var note: String = p.supplies_key if w.is_set("has_key") else p.supplies_far
	var open := true
	if crate != null:
		var spot_at := w.cart().pos if crate.at == "cart" else crate.pos
		open = not w.campus.in_zone(spot_at, "base")
		note = p.supplies_out if open else p.supplies_done
	out.append(["plan:supplies", p.supplies, note, open, "coop"])
	if w.is_set("goal_done"):
		out.append(["recap", p.end, p.again, true, "base"])
	else:
		out.append(["plan:end", p.end, p.end_note, true, "base"])
	return out


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen)
	var x := base.x
	var y := base.y
	pen.box(x + 5, y + 8, extent.x, extent.y, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("plan", func() -> Texture2D: return UiArt.board(560, 300, 12).tex()), x, y)
	pen.hand(Words.PLAN.title, x + 26, y + 19, UiLook.CHALK, 24)
	pen.right(Lines.clock(w.clock), x + 534, y + 28, UiLook.CHALK1)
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
		var by := r.position.y + 10
		pen.edge(bx, by, 13, 13, ink)
		if s.id == "plan:" + now or not s.on:
			_tick(pen, bx, by)
		pen.hand(s.title, bx + 24, r.position.y + 5, ink, 20)
		pen.hand(s.more, bx + 34 + UiLook.hand_width(s.title, 20), r.position.y + 11, UiLook.CHALK1 if not hot else UiLook.CHALK, 13)
	UiMap.draw(pen, w, x + 364, y + 74, UiLook.CHALK, Color(UiLook.CHALK1, 0.75), _place())
	if w.home_mates().size() == 3:
		pen.hand(Words.PLAN.full, x + 30, y + 246, UiLook.CHALK1, 14)
	tab(pen, find("close"), Words.PLAN.close, "cream", 7)
	foot(pen, [["use", Words.MENU.yes], ["pause", Words.PLAN.close]])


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
