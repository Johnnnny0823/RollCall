class_name UiMap
extends RefCounted
## A plan of the campus the way someone would sketch it for a friend: rooms, the stage, the
## track, and a ring around the place a person was last seen. It never knows more than that.
## A place outside the old part of the campus is shown on a sketch of the whole of it instead.

const T := 2                          ## design pixels per tile
const SIZE := Vector2i(88 * T, 46 * T)
const WALLED := {"base": "教室", "clinic": "保健室", "coop": "合作社", "store": "器材庫", "stage": "舞台"}
const OPEN := {"courtyard": "中庭", "canopy": "雨棚", "corridor": "走廊", "service": "後勤通道"}


static func area(w: World, id: String) -> Rect2i:
	return Rect2i(UiFacts.patch(w, id))


static func draw(pen: UiPen, w: World, x: int, y: int, ink: Color, soft: Color, ring := "") -> void:
	var at := UiFacts.on_plan(w, ring) if ring != "" else {}
	if not at.is_empty() and not Rect2(0, 0, SIZE.x / T, SIZE.y / T + 3).encloses(at.r):
		_all(pen, w, x, y, ink, soft, at)
		return
	var o := Vector2i(x, y - 3 * T)
	var f := area(w, "field")
	var oval := Rect2i(o + Vector2i(f.position.x + 3, f.position.y + 9) * T, Vector2i(f.size.x - 10, f.size.y - 9) * T)
	_track(pen, oval.position, oval.size, soft)
	pen.hand_middle("操場", oval.get_center().x, oval.get_center().y - 3, soft, 9)
	for id: String in OPEN:
		var r := area(w, id)
		_dashed(pen, Rect2i(o + r.position * T, r.size * T), soft)
		var mid := o + r.position * T + r.size * T / 2
		pen.hand_middle(OPEN[id], mid.x, mid.y - (10 if id == "corridor" else 5), soft, 9)
	for id: String in WALLED:
		var r := area(w, id)
		var q := Rect2i(o + r.position * T, r.size * T)
		var need := UiLook.hand_width(WALLED[id], 10) + 7
		if q.size.x < need:                  # a sketch may cheat a little to fit a name
			q = q.grow_individual((need - q.size.x) / 2, 0, (need - q.size.x + 1) / 2, 0)
		pen.edge(q.position.x, q.position.y, q.size.x, q.size.y, ink)
		pen.box(q.position.x + 1, q.end.y, q.size.x, 1, Color(ink, 0.4))
		pen.hand_middle(WALLED[id], q.get_center().x, q.get_center().y - 5, ink, 10)
	if ring != "":
		var r := area(w, ring)
		if r.has_area():
			var c := o + r.position * T + r.size * T / 2
			if ring == "field":        # its middle lies under the stage; the oval is what people mean
				c = oval.get_center() + Vector2i(0, 2)
			var half := UiLook.icon_size("ui_circle") / 2
			c = c.clamp(Vector2i(x, y) + half - Vector2i(5, 5), Vector2i(x, y) + SIZE - half + Vector2i(5, 5))
			pen.icon_mid("ui_circle", c.x, c.y)


static func _all(pen: UiPen, w: World, x: int, y: int, ink: Color, soft: Color, ring: Dictionary) -> void:
	var left := float(UiMapArt.page_from(w.campus, UiMapArt.page_of((ring.r as Rect2).get_center().x)))       # one page of the plan, as in the big one
	var tiles := Vector2(UiMapArt.PAGE, UiMapArt.size(w.campus).y)
	var k := minf(SIZE.x / tiles.x, SIZE.y / tiles.y)
	var o := Vector2(x - left * k, y) + ((Vector2(SIZE) - tiles * k) * 0.5).floor()
	var home := Rect2i()          # the box the ringed place is in
	var names: Array[Rect2] = []
	var list: Array = (w.campus.data.places as Array).duplicate()       # the ringed one is named first, then the large ones
	var mid := (ring.r as Rect2).get_center()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ina := Rect2(a.x, a.y, a.w, a.h).has_point(mid)
		return ina if ina != Rect2(b.x, b.y, b.w, b.h).has_point(mid) else a.w * a.h > b.w * b.h)
	var boxes: Array[Rect2i] = []
	for q: Dictionary in list:
		var r := Rect2i(Rect2(o + Vector2(q.x, q.y) * k, Vector2(q.w, q.h) * k))
		var name: String = Words.MAP_SHORT.get(q.id, q.name) if q.id != "glass1" else "溫室"
		if q.id in ["pond", "main_gate"] or q.x < left or q.x + q.w > left + tiles.x:
			continue
		if q.id == "bell_way":
			_dashed(pen, r, soft)
			var at := o + Vector2(q.x + q.w + 22.0, 112.0) * k          # beside its lower end, where nothing else is
			pen.hand_middle(name, at.x, at.y - 5, ink, 9)
			var half := UiLook.hand_width(name, 9) / 2.0
			names.append(Rect2(at.x - half - 1, at.y - 6, half * 2.0 + 2, 12))
			continue
		if q.id in ["avenue", "stadium"]:
			if q.id == "avenue":                 # too narrow at this size to carry its name
				_dashed(pen, r, soft)
			else:
				_track(pen, r.position, r.size, soft)
				pen.hand_middle(name, r.get_center().x, r.get_center().y - 5, soft, 9)
			continue
		var short := UiLook.hand_width(name, 9) + 5 - r.size.x
		if short > 0:
			var wider := r.grow_individual(short / 2, 0, (short + 1) / 2, 0)
			if boxes.any(func(b: Rect2i) -> bool: return b.intersects(wider)):
				name = Words.MAP_TINY.get(q.id, "")
				if name == "" and not r.has_point(Vector2i(o + mid * k)):          # no room for its name: a sketch leaves such a house out
					continue
			else:
				r = wider
		boxes.append(r)
		pen.edge(r.position.x, r.position.y, r.size.x, r.size.y, ink)
		pen.box(r.position.x + 1, r.end.y, r.size.x, 1, Color(ink, 0.4))
		if r.has_point(Vector2i(o + mid * k)):
			home = r
		if name == "":
			continue
		var long := UiLook.hand_width(name, 9)
		if r.size.y < 12:                    # too low for its name: no line of the box runs through it
			pen.box(r.get_center().x - long / 2 - 1, r.position.y, long + 2, r.size.y + 1, UiLook.PAPER if ink != UiLook.CHALK else Color("29574e"))
		pen.hand_middle(name, r.get_center().x, r.get_center().y - 5, ink, 9)
		names.append(Rect2(r.get_center().x - long / 2.0 - 1, r.get_center().y - 6, long + 2, 12))
	var c := o + (ring.r as Rect2).get_center() * k
	var half := Vector2(UiLook.icon_size("ui_circle")) / 2.0
	c = c.clamp(Vector2(x, y) + half - Vector2(5, 5), Vector2(x, y) + Vector2(SIZE) - half + Vector2(5, 5)).round()
	pen.icon_mid("ui_circle", c.x, c.y)
	if int(ring.level) != 1:
		var s: String = Words.MAP.cellar if int(ring.level) == 0 else Words.fill(Words.MAP.floor, ring.level)
		var wide := UiLook.width(s) + 6
		var tx := c.x + half.x - 6 if c.x + half.x + wide < x + SIZE.x + 6 else c.x - half.x - wide + 6
		var ty := c.y + 5.0
		if home.has_area():          # under the box or on top of it, never across its name
			ty = home.end.y + 2.0 if home.end.y + 15 < y + SIZE.y + 6 else home.position.y - 14.0
		var best := INF                                  # and where it hides least of the names next door
		var spot := Vector2(tx, ty)
		for at: Vector2 in [spot, Vector2(c.x - half.x - wide + 6, ty), Vector2(c.x + half.x - 6, ty), Vector2(tx, home.position.y - 14.0), Vector2(c.x - half.x - wide + 6, home.position.y - 14.0), Vector2(home.end.x + 2, c.y - 6), Vector2(home.position.x - wide - 2, c.y - 6)]:
			var box := Rect2(at, Vector2(wide, 13))
			if at.x < x - 6 or at.y < y - 6 or box.end.x > x + SIZE.x + 6 or box.end.y > y + SIZE.y + 6:
				continue
			var hidden := 0.0
			for q in names:
				hidden += q.intersection(box).get_area()
			if hidden < best:
				best = hidden
				spot = at
		tx = spot.x
		ty = spot.y
		pen.box(tx, ty, wide, 13, UiLook.RED)
		pen.text(s, tx + 3, ty + 1, UiLook.PAPER)


static func _dashed(pen: UiPen, r: Rect2i, ink: Color) -> void:
	for i in range(0, r.size.x, 5):
		pen.box(r.position.x + i, r.position.y, mini(3, r.size.x - i), 1, ink)
		pen.box(r.position.x + i, r.end.y - 1, mini(3, r.size.x - i), 1, ink)
	for i in range(0, r.size.y, 5):
		pen.box(r.position.x, r.position.y + i, 1, mini(3, r.size.y - i), ink)
		pen.box(r.end.x - 1, r.position.y + i, 1, mini(3, r.size.y - i), ink)


static func _track(pen: UiPen, at: Vector2i, size: Vector2i, ink: Color) -> void:
	var u := float(pen.u)
	var pts := PackedVector2Array()
	var r := size.y * 0.5
	for i in 25:
		var a := PI * 0.5 + PI * i / 24.0
		pts.append((Vector2(at.x + r, at.y + r) + Vector2.from_angle(a) * r) * u)
	for i in 25:
		var a := -PI * 0.5 + PI * i / 24.0
		pts.append((Vector2(at.x + size.x - r, at.y + r) + Vector2.from_angle(a) * r) * u)
	pts.append(pts[0])
	pen.c.draw_polyline(pts, ink, u)
