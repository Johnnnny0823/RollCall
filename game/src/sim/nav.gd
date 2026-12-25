class_name Nav
extends RefCounted
## Route finding on the tile grid, one layer per kind of traveller:
## walk = people who can open doors, claw = infected, roll = someone pushing the cart.

var c: Campus
var walk := AStarGrid2D.new()
var claw := AStarGrid2D.new()
var roll := AStarGrid2D.new()
var version := 0
var _touched: Array[Vector2i] = []
var _warm: Array[Vector2i] = []
var _messy: Array[Vector2i] = []


func _init(campus: Campus) -> void:
	c = campus
	for g: AStarGrid2D in [walk, claw, roll]:
		g.region = Rect2i(0, 0, c.w, c.h)
		g.cell_size = Vector2(16, 16)
		g.offset = Vector2(8, 8)
		g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.update()
	for y in c.h:
		for x in c.w:
			_reset(Vector2i(x, y))


func _reset(p: Vector2i) -> void:
	var i := p.y * c.w + p.x
	var shut := c.open_person[i] == 0
	walk.set_point_solid(p, shut)
	claw.set_point_solid(p, shut)
	roll.set_point_solid(p, c.open_cart[i] == 0)
	walk.set_point_weight_scale(p, 1.0)
	claw.set_point_weight_scale(p, 1.0)
	roll.set_point_weight_scale(p, 1.0)


func refresh(w: World) -> void:
	for p in _touched:
		_reset(p)
	_touched.clear()
	for d: Door in w.doors.values():
		if d.broken or d.open:
			continue
		for p in d._cells:
			claw.set_point_weight_scale(p, 14.0)
			walk.set_point_weight_scale(p, 2.0)
			roll.set_point_weight_scale(p, 2.0)
			if d.latched:
				walk.set_point_solid(p, true)
				roll.set_point_solid(p, true)
			_touched.append(p)
	for th: Thing in w.things.values():
		if th.kind != "table" or th.at != "":
			continue
		var q := th.rect().grow(5.0)
		for y in range(int(q.position.y) / 16, int(q.end.y) / 16 + 1):
			for x in range(int(q.position.x) / 16, int(q.end.x) / 16 + 1):
				if not q.has_point(Vector2(x * 16 + 8, y * 16 + 8)):
					continue
				var p := Vector2i(x, y)
				if not walk.is_in_boundsv(p):
					continue
				walk.set_point_solid(p, true)
				roll.set_point_solid(p, true)
				if th.wedge != "":
					claw.set_point_weight_scale(p, 16.0)
				else:
					claw.set_point_solid(p, true)
				_touched.append(p)
	version += 1


func avoid(spots: Array[Vector2]) -> void:
	## People steer around infected they know about. Refreshed twice a second.
	for p in _warm:
		walk.set_point_weight_scale(p, 1.0)
		roll.set_point_weight_scale(p, 1.0)
	_warm.clear()
	for s in spots:
		var m := c.cell_of(s)
		for y in range(m.y - 3, m.y + 4):
			for x in range(m.x - 3, m.x + 4):
				var p := Vector2i(x, y)
				if not walk.is_in_boundsv(p):
					continue
				var far := maxi(absi(x - m.x), absi(y - m.y))
				var add := 9.0 if far <= 1 else (6.0 if far == 2 else 3.0)
				walk.set_point_weight_scale(p, maxf(walk.get_point_weight_scale(p), add))
				roll.set_point_weight_scale(p, maxf(roll.get_point_weight_scale(p), add))
				_warm.append(p)


func clutter(w: World) -> void:
	## A parked cart or the speaker is something to walk around, not a wall.
	for p in _messy:
		walk.set_point_weight_scale(p, 1.0)
		claw.set_point_weight_scale(p, 1.0)
	_messy.clear()
	var spots: Array[Vector2] = []
	var sp := w.speaker()
	if sp.at == "" and w.player.grab != sp.id:
		spots.append(sp.pos)
	var ct := w.cart()
	if w.player.grab != ct.id:
		var h := Vector2.from_angle(ct.head)
		spots.append(ct.pos + h * 6.0)
		spots.append(ct.pos - h * 5.0)
	for s in spots:
		var m := c.cell_of(s)
		for y in range(m.y - 1, m.y + 2):
			for x in range(m.x - 1, m.x + 2):
				var p := Vector2i(x, y)
				if walk.is_in_boundsv(p) and walk.get_point_weight_scale(p) < 1.5 and claw.get_point_weight_scale(p) < 1.5 \
						and Vector2(x * 16 + 8, y * 16 + 8).distance_squared_to(s) < 170.0:
					walk.set_point_weight_scale(p, 7.0)
					claw.set_point_weight_scale(p, 7.0)
					_messy.append(p)


func near_open(g: AStarGrid2D, p: Vector2) -> Vector2i:
	var m := c.cell_of(p)
	if not g.is_point_solid(m):
		return m
	var best := m
	var bd := 1e9
	for rad in [1, 2]:
		for y in range(m.y - rad, m.y + rad + 1):
			for x in range(m.x - rad, m.x + rad + 1):
				var q := Vector2i(x, y)
				if g.is_in_boundsv(q) and not g.is_point_solid(q):
					var d := Vector2(x * 16 + 8, y * 16 + 8).distance_squared_to(p)
					if d < bd:
						bd = d
						best = q
		if bd < 1e9:
			break
	return best


func path(g: AStarGrid2D, a: Vector2, b: Vector2) -> PackedVector2Array:
	return g.get_point_path(near_open(g, a), near_open(g, b), true)


func reaches(g: AStarGrid2D, a: Vector2, b: Vector2) -> bool:
	return not g.get_id_path(near_open(g, a), near_open(g, b), false).is_empty()


func clear(g: AStarGrid2D, a: Vector2, b: Vector2) -> bool:
	## True when a straight walk from a to b stays on open cells of this layer.
	var d := b - a
	var n := int(d.length() / 6.0) + 1
	for i in range(1, n + 1):
		var m := c.cell_of(a + d * (float(i) / n))
		if g.is_point_solid(m) or g.get_point_weight_scale(m) > 2.5:
			return false
	return true
