class_name UiMap
extends RefCounted
## A plan of the campus the way someone would sketch it for a friend: rooms, the stage, the
## track, and a ring around the place a person was last seen. It never knows more than that.

const T := 2                          ## design pixels per tile
const SIZE := Vector2i(88 * T, 46 * T)
const WALLED := {"base": "教室", "clinic": "保健室", "coop": "合作社", "store": "器材庫", "stage": "舞台"}
const OPEN := {"courtyard": "中庭", "canopy": "雨棚", "corridor": "走廊", "service": "後勤通道"}


static func area(w: World, id: String) -> Rect2i:
	## The largest patch of a zone; door steps share its id and are smaller.
	var best := Rect2i()
	for z: Dictionary in w.campus.data.zones:
		if z.id == id and int(z.w) * int(z.h) > best.get_area():
			best = Rect2i(z.x, z.y, z.w, z.h)
	return best


static func draw(pen: UiPen, w: World, x: int, y: int, ink: Color, soft: Color, ring := "") -> void:
	var o := Vector2i(x, y - 3 * T)
	var f := area(w, "field")
	var oval := Rect2i(o + Vector2i(f.position.x + 3, f.position.y + 9) * T, Vector2i(f.size.x - 10, f.size.y - 9) * T)
	_track(pen, oval.position, oval.size, soft)
	pen.hand_middle("操場", oval.get_center().x, oval.get_center().y - 3, soft, 9)
	for id: String in OPEN:
		var r := area(w, id)
		_dashed(pen, Rect2i(o + r.position * T, r.size * T), soft)
		var at := o + r.position * T + r.size * T / 2
		pen.hand_middle(OPEN[id], at.x, at.y - (10 if id == "corridor" else 5), soft, 9)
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
