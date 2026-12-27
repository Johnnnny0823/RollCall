class_name Nav
extends RefCounted
## Route finding on the tile grid, one layer per kind of traveller:
## walk = people who can open doors, claw = infected, roll = someone pushing the cart.

var c: Campus
var walk := AStarGrid2D.new()
var claw := AStarGrid2D.new()
var roll := AStarGrid2D.new()
var version := 0

# A cell costs the highest of its layers, so the order they are laid in never matters and
# a loaded game walks exactly the routes the saved one would have.
var _fixed := {}                 ## grid -> cost from doors and tables
var _mess := PackedFloat32Array()       ## parked cart and speaker
var _fear := PackedFloat32Array()       ## near infected that are known about
var _touched: Array[Vector2i] = []
var _warm: Array[Vector2i] = []
var _messy: Array[Vector2i] = []


func _init(campus: Campus) -> void:
	c = campus
	_mess.resize(c.w * c.h)
	_mess.fill(1.0)
	_fear.resize(c.w * c.h)
	_fear.fill(1.0)
	for g: AStarGrid2D in [walk, claw, roll]:
		g.region = Rect2i(0, 0, c.w, c.h)
		g.cell_size = Vector2(16, 16)
		g.offset = Vector2(8, 8)
		g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.update()
		var one := PackedFloat32Array()
		one.resize(c.w * c.h)
		one.fill(1.0)
		_fixed[g] = one
	for y in c.h:
		for x in c.w:
			_reset(Vector2i(x, y))


func _reset(p: Vector2i) -> void:
	var i := p.y * c.w + p.x
	var shut := c.open_person[i] == 0
	walk.set_point_solid(p, shut)
	claw.set_point_solid(p, shut)
	roll.set_point_solid(p, c.open_cart[i] == 0)
	for g: AStarGrid2D in [walk, claw, roll]:
		_fixed[g][i] = 1.0 if c.shallow[i] == 0 else East.DEEP      # round the lake rather than through it, if that is not far
	_weigh(p)


func _weigh(p: Vector2i) -> void:
	var i := p.y * c.w + p.x
	walk.set_point_weight_scale(p, maxf(_fixed[walk][i], maxf(_mess[i], _fear[i])))
	claw.set_point_weight_scale(p, maxf(_fixed[claw][i], _mess[i]))
	roll.set_point_weight_scale(p, maxf(_fixed[roll][i], _fear[i]))


func refresh(w: World) -> void:
	for p in _touched:
		_reset(p)
	_touched.clear()
	for d: Door in w.doors.values():
		if d.broken or d.open:
			continue
		for p in d._cells:
			var i := p.y * c.w + p.x
			_fixed[claw][i] = 60.0 if d.latched else 14.0      # a bolted door is not a way in while there is another
			_fixed[walk][i] = 2.0
			_fixed[roll][i] = 2.0
			if d.latched or d.plank > 0.0:
				walk.set_point_solid(p, true)
				roll.set_point_solid(p, true)
			_weigh(p)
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
					_fixed[claw][p.y * c.w + p.x] = 16.0
					_weigh(p)
				else:
					claw.set_point_solid(p, true)
				_touched.append(p)
	if w.flags.has("crash"):
		var q := w.wreck().grow(5.0)
		for y in range(int(q.position.y) / 16, int(q.end.y) / 16 + 1):
			for x in range(int(q.position.x) / 16, int(q.end.x) / 16 + 1):
				var p := Vector2i(x, y)
				if walk.is_in_boundsv(p) and q.has_point(Vector2(x * 16 + 8, y * 16 + 8)):
					for g: AStarGrid2D in [walk, roll, claw]:
						g.set_point_solid(p, true)
					_touched.append(p)
	version += 1


func avoid(spots: Array[Vector2]) -> void:
	## People steer around infected they know about. Refreshed twice a second.
	for p in _warm:
		_fear[p.y * c.w + p.x] = 1.0
		_weigh(p)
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
				var i := y * c.w + x
				if _fear[i] <= 1.0:
					_warm.append(p)
				_fear[i] = maxf(_fear[i], add)
	for p in _warm:
		_weigh(p)


func clutter(w: World) -> void:
	## A parked cart or the speaker is something to walk around, not a wall.
	for p in _messy:
		_mess[p.y * c.w + p.x] = 1.0
		_weigh(p)
	_messy.clear()
	var spots: Array[Vector2] = []
	var sp := w.speaker()
	if sp.at == "" and w.player.grab != sp.id:
		spots.append(sp.pos)
	if w.things.has("pram") and (w.things.pram as Thing).at == "":
		spots.append((w.things.pram as Thing).pos)
	var ct := w.cart()
	if w.player.grab != ct.id:
		var h := Vector2.from_angle(ct.head)
		spots.append(ct.pos + h * 6.0)
		spots.append(ct.pos - h * 5.0)
	for f in w.fires:                    # nobody walks through that on purpose, not even they do
		var q := f.rect().grow(10.0 + 12.0 * f.size)
		for y in range(int(q.position.y) / 16, int(q.end.y) / 16 + 1):
			for x in range(int(q.position.x) / 16, int(q.end.x) / 16 + 1):
				var p := Vector2i(x, y)
				if walk.is_in_boundsv(p):
					_mess[y * c.w + x] = 14.0
					_weigh(p)
					_messy.append(p)
	for s in spots:
		var m := c.cell_of(s)
		for y in range(m.y - 1, m.y + 2):
			for x in range(m.x - 1, m.x + 2):
				var p := Vector2i(x, y)
				if walk.is_in_boundsv(p) and Vector2(x * 16 + 8, y * 16 + 8).distance_squared_to(s) < 170.0:
					_mess[y * c.w + x] = 7.0
					_weigh(p)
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
