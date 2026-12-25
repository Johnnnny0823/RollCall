class_name UiFakeView
extends Node2D
## A plain picture of the world for interface tests: ground, props and people, with a
## colour wash for the time of day. It answers the three questions the HUD asks a view.

var w: World
var at := Vector2.ZERO          ## world px shown at the middle of the window
var _kept := {}                 ## a texture nobody holds is freed before it is shown


func _init() -> void:
	z_index = -10


func zoom() -> int:
	var win := get_viewport().get_visible_rect().size
	return maxi(1, int(minf(win.x / 640.0, win.y / 360.0) + 0.07))


func _origin() -> Vector2:
	var half := get_viewport().get_visible_rect().size / zoom() * 0.5
	var room := Rect2(Vector2.ZERO, Vector2(1408, 800))
	if w != null:
		room = w.campus.region_rect(w.campus.region_of(at))
	var a := at
	for i in 2:            # a storey smaller than the window stands in the middle of it
		a[i] = clampf(at[i], room.position[i] + half[i], room.end[i] - half[i]) if room.size[i] > half[i] * 2.0 else room.position[i] + room.size[i] * 0.5
	return (a - half).floor()


func to_screen(p: Vector2) -> Vector2:
	return (p - _origin()) * zoom()


func to_world(p: Vector2) -> Vector2:
	return p / zoom() + _origin()


func look(world: World, where := Vector2.INF) -> void:
	w = world
	at = w.player.pos if where == Vector2.INF else where
	queue_redraw()


func _sheet(name: String) -> Texture2D:
	if not _kept.has(name):
		_kept[name] = load("res://assets/art/%s.png" % name)
	return _kept[name]


func _draw() -> void:
	if w == null:
		return
	var z := float(zoom())
	var o := _origin()
	draw_set_transform(-o * z, 0.0, Vector2(z, z))
	draw_texture(_sheet("ground"), Vector2.ZERO)
	var list: Array = []
	var win := Rect2(o, get_viewport().get_visible_rect().size / z).grow(60.0)
	for p: Dictionary in w.campus.data.props:
		if win.has_point(Vector2(p.x, p.y)):
			list.append([p.y, "prop", p.s, Vector2(p.x, p.y)])
	for t: Thing in w.things.values():
		if t.at != "":
			continue
		var s := t.kind
		if s == "cart":
			s = "cart%d" % (int(round(t.head / TAU * 16.0)) % 16)
		if s == "table":
			s = "table_h" if Art.props.has("table_h") else "table"
		list.append([t.pos.y, "prop", s, t.pos])
	for m: Mate in w.mates.values():
		list.append([m.pos.y, "char_" + m.id, "sit" if m.mode == "seat" else "idle", m.pos])
	list.append([w.player.pos.y, "char_player", "idle", w.player.pos])
	for c: Passer in w.crowd:
		list.append([c.pos.y, "crowd_c%d" % c.look, "idle", c.pos])
	for s: Sick in w.sick:
		if s.delay <= 0.0:
			list.append([s.pos.y, "sick_c%d" % s.look, "idle", s.pos])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in list:
		if q[1] == "prop":
			if Art.props.has(q[2]):
				var r: Array = Art.props[q[2]]
				draw_texture_rect_region(_sheet("props"), Rect2(q[3].x - r[4], q[3].y - r[5], r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]))
		else:
			var kind: String = "human" if (q[1] as String).begins_with("char") else ("crowd" if (q[1] as String).begins_with("crowd") else "sick")
			var row: int = Art.anims[kind][q[2]].row
			draw_texture_rect_region(_sheet(q[1]), Rect2((q[3] as Vector2).floor() - Vector2(16, 38), Vector2(32, 42)), Rect2(0, row * 42, 32, 42))
	draw_set_transform(Vector2.ZERO)
	var wash := Color(0, 0, 0, 0)
	match w.phase:
		"night":
			wash = Color(0.055, 0.06, 0.14, 0.74)
		"dawn":
			wash = Color(0.42, 0.52, 0.68, 0.16)
	draw_rect(get_viewport().get_visible_rect(), wash)
