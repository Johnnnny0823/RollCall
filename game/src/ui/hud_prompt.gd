extends UiBit
## The one prompt beside what the player can use, written on strips of masking tape.

const ROW := 19
const NOTE := 16
const LIFT := {"speaker": 24.0, "cart": 14.0, "table": 13.0, "mate": 22.0, "door": 16.0, "spot": 12.0, "small": 6.0}
const HALF := {"speaker": 17.0, "cart": 24.0, "table": 19.0, "mate": 13.0, "door": 15.0, "spot": 15.0, "small": 9.0}

var rect := Rect2()        ## where it is now, output px; empty while hidden
var mute := false          ## something else has the key for now

var _rows: Array = []      ## {parts, tone, h, w}
var _tick := -1
var _id := ""
var _at := Vector2.ZERO    ## target on the ground, world px
var _to := Vector2.ZERO
var _kind := "spot"
var _side := 0             ## 0 right, 1 left, 2 above, 3 below
var _bar := -1.0
var _row := 0              ## which strip fills up
var _many := false
var _slow := 0
var _was_mute := false


func clear() -> void:
	_rows = []
	_id = ""
	_said = ""               # else the same offer after loading would count as already written
	_tick = -1
	rect = Rect2()
	snap(0.0)


func frame(w: World, view: Node, dt: float, busy_rects: Array[Rect2]) -> void:
	if w.tick_n != _tick or _stamp != UiLook.stamp or mute != _was_mute:
		_was_mute = mute
		_tick = w.tick_n
		_read(w)
	want = 0.0 if _rows.is_empty() else 1.0
	speed = 14.0
	if _rows.is_empty():
		rect = Rect2()
		fade(dt)
		return
	_at = _to if _at.distance_squared_to(_to) > 1600.0 else _at.lerp(_to, 1.0 - exp(-32.0 * dt))
	_place(w, view, busy_rects)
	fade(dt)


# --------------------------------------------------------------------------
# What to say
# --------------------------------------------------------------------------
func _read(w: World) -> void:
	var p := w.player
	var id := ""
	var bar := -1.0
	var key := ""
	var rows: Array = []
	_row = 0
	if p.hp <= 0 or w.is_set("resting") or mute:
		id = ""
	elif p.grab != "":
		var th: Thing = w.things[p.grab]
		id = th.id
		_aim(th.pos, th.kind)
		key = "grab|%s|%s" % [th.kind, p.grab_latched]
	elif p.brace != "":
		id = p.brace
		_aim((w.doors[id] as Door)._mid, "door")
		key = "brace"
	elif p.busy != "":
		id = "busy"
		_aim(p.pos, "mate")
		bar = clampf(p.busy_t / maxf(0.01, p.busy_need), 0.0, 1.0)
		key = "busy|" + ("yam_eat" if p.busy == "bread" and w.things.has(p.busy_on) and (w.things[p.busy_on] as Thing).kind == "yam" else p.busy)
	else:
		var f := Act.focus_info(w)
		if not f.is_empty():
			id = f.id
			_aim(f.pos, _sort(w, id))
			_slow -= 1
			if _slow <= 0 or id != _id:     # counting overlaps is only a hint, five times a second is plenty
				_slow = 12
				_many = Reach.list(w).size() > 1
			if p._press_t >= 0.0 and f.hold != "":      # deciding between a tap and a hold
				bar = clampf(p._press_t / Act.HOLD_AFTER, 0.0, 1.0)
				_row = 1 if f.tap != "" else 0
			key = "%s|%s|%s|%s|%s|%s" % [id, f.text, f.text2, f.arg, _many, f.tap]
			if says(key):
				_rows = _offer(w, f)
				_resize()
			if id != _id:
				_id = id
				_at = _to
				shown = 0.25
			if bar != _bar:
				_bar = bar
				queue_redraw()
			return
	if id == "":
		_rows = []
		_id = ""
		_said = ""
		return
	if says(key):
		match key.get_slice("|", 0):
			"grab":
				rows.append(_strip(Words.LET_GO_TAP if p.grab_latched else Words.LET_GO))
				if key.get_slice("|", 1) == "table":
					rows.append(_strip(Words.TURN))
			"brace":
				rows.append(_strip(Words.BRACING))
			"busy":
				rows.append(_strip(Words.BUSY.get(key.get_slice("|", 1), Words.BUSY_ANY)))
		_rows = rows
		_resize()
	if id != _id:
		_id = id
		_at = _to
	if bar != _bar:
		_bar = bar
		queue_redraw()


func _offer(w: World, f: Dictionary) -> Array:
	var rows: Array = []
	if f.text == "sleep_no":
		rows.append(_strip(Words.TAP % Words.act(f.text)))
		rows.append(_strip(Lines.WHY.get(f.arg, ""), "black", NOTE))
	elif f.tap != "":
		rows.append(_strip(Words.TAP % Words.act(f.text, f.arg)))
	if f.hold != "":
		rows.append(_strip(Words.HOLD % Words.act(f.text2, f.arg)))
	var more: String = f.text if f.tap != "" else f.text2
	if more == "clinic_plug" and w.mains:
		more = "clinic_charge"
	if Words.PREVIEW.has(more):
		var n := 0
		match more:
			"clinic_plug":
				var b := w.held("battery")
				n = int(ceil((b.charge if b != null else 0.0) / Tune.LAMP_DRAIN))
			"lamp_on":
				n = int(round(Tune.NIGHT_LAMP_DRAIN * 60.0))
		rows.append(_strip(Words.fill(Words.PREVIEW[more], n), "black", NOTE))
	if _many:
		rows.append(_strip(Words.SWAP, "black", ROW))
	return rows


func _strip(s: String, tone := "cream", h := ROW) -> Dictionary:
	var q := UiLook.parts(s)
	return {"parts": q, "tone": tone, "h": h, "w": UiLook.parts_width(q) + 14}


func _aim(at: Vector2, kind: String) -> void:
	_to = at
	_kind = kind if LIFT.has(kind) else "small"


static func _sort(w: World, id: String) -> String:
	if w.things.has(id):
		var k: String = (w.things[id] as Thing).kind
		return k if k in ["speaker", "cart", "table"] else ("table" if k == "pram" else "small")
	if w.mates.has(id) or id == "self":
		return "mate"
	return "door" if w.doors.has(id) else "spot"


# --------------------------------------------------------------------------
# Where to put it
# --------------------------------------------------------------------------
var _box := Vector2.ZERO


func _resize() -> void:
	var wide := 0
	var tall := 0
	for r: Dictionary in _rows:
		wide = maxi(wide, r.w)
		tall += int(r.h) + 1
	_box = Vector2(wide, tall)


func _place(w: World, view: Node, busy_rects: Array[Rect2]) -> void:
	var u := float(UiLook.u)
	var z := float(view.zoom())
	var a: Vector2 = view.to_screen(_at - Vector2(0, LIFT[_kind]))
	var me: Vector2 = view.to_screen(w.player.pos)
	var body := Rect2(me.x - 12.0 * z, me.y - 38.0 * z, 24.0 * z, 41.0 * z)
	var win := Vector2(UiLook.size) * u
	var safe := Rect2(8.0 * u, 8.0 * u, win.x - 16.0 * u, win.y - 16.0 * u)
	var b := _box * u
	var gx: float = HALF[_kind] * z + 6.0 * u
	var gy: float = LIFT[_kind] * z + 8.0 * u
	var best := 0
	var cost := INF
	var spot := Vector2.ZERO
	for i in 5:
		var q := a
		match i:
			0: q = Vector2(a.x + gx, a.y - ROW * u * 0.5)
			1: q = Vector2(a.x - gx - b.x, a.y - ROW * u * 0.5)
			2: q = Vector2(a.x - b.x * 0.5, a.y - gy - b.y)
			3: q = Vector2(a.x - b.x * 0.5, a.y + gy)
			4: q = Vector2(me.x - b.x * 0.5, body.position.y - b.y - 3.0 * u)      # in a corner, over the player's head
		var c := q.clamp(safe.position, safe.end - b)
		var r := Rect2(c, b)
		var v := q.distance_to(c) * 2.0
		v += _overlap(r, body) * 50.0
		for o in busy_rects:
			v += _overlap(r, o)
		if i >= 2:
			v += 60.0 if i < 4 else 160.0
		if (i == 0) != (a.x >= me.x) and i < 2:
			v += 90.0
		if i != _side:
			v += 70.0           # stay on one side unless the other is clearly better
		if v < cost:
			cost = v
			best = i
			spot = c
	if best != _side:
		_side = best
		shown = minf(shown, 0.4)
		queue_redraw()
	var at := (spot / u).round() * u
	if position != at:
		position = at
	rect = Rect2(at, b)


static func _overlap(a: Rect2, b: Rect2) -> float:
	var q := a.intersection(b)
	return sqrt(q.get_area()) if q.has_area() else 0.0


func _draw() -> void:
	if _rows.is_empty():
		return
	var pen := UiPen.new(self)
	var y := 0
	for i in _rows.size():
		var r: Dictionary = _rows[i]
		var x := int(_box.x - r.w) if _side == 1 else (int(_box.x - r.w) / 2 if _side >= 2 else 0)
		var ink: Color = (UiLook.TAPES[r.tone] as Array)[3]
		if i == 0 and _side < 2:
			var out := -1 if _side == 0 else int(_box.x) + 1
			pen.arrow(out, y + 9.5, Vector2(-1, 0) if _side == 0 else Vector2(1, 0), (UiLook.TAPES[r.tone] as Array)[0], UiLook.INK1, 5.0)
		pen.tape(x, y, r.w, r.h, r.tone, 3 + i * 4, 1.0 if r.tone == "cream" else 0.9)
		if i == _row and _bar >= 0.0:
			var full := int((r.w - 4) * _bar)
			pen.box(x + 2, y, full, r.h, UiLook.ORANGE1)
			pen.box(x + 2, y + r.h - 2, full, 2, UiLook.ORANGE)
			if full > 0:
				pen.box(x + 1 + full, y - 1, 2, int(r.h) + 2, UiLook.RED)
		pen.rich(r.parts, x + 7, y + (int(r.h) - 11) / 2, ink)
		y += int(r.h) + 1
