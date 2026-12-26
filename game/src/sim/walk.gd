class_name Walk
extends RefCounted
## Steering shared by companions, infected and visitors.


static func go(w: World, b: Body, goal: Vector2, speed: float, g: AStarGrid2D, near := 6.0, every := 1.1) -> bool:
	## Moves b toward goal for one tick. True once it is there, or as near as the route allows.
	var from := w.campus.region_of(b.pos)
	var to := w.campus.region_of(goal)
	if from != to:               # another storey: to the stairs first
		if b is Mate:
			goal = w.campus.way_near(from, to, b.pos, (b as Mate)._stair)
			(b as Mate)._stair = goal
		else:
			goal = w.campus.way(from, to)
		if not goal.is_finite():
			brake(b)
			return false
		if b.pos.distance_squared_to(goal) < 90.0 and w.hop(b):
			return false
		near = 2.0
	var d := goal - b.pos
	if d.length_squared() <= near * near:
		brake(b)
		return true
	b._repath -= Tune.DT
	var moved := b._path_goal.distance_squared_to(goal) > 22.0 * 22.0
	if (moved and b._repath < every - 0.25) or b._repath <= 0.0 or b._path.is_empty():
		if w._budget > 0:
			w._budget -= 1
			b._path = w.nav.path(g, b.pos, goal)
			b._pi = 0
			b._path_goal = goal
			b._repath = every + 0.08 * (b.id.hash() % 7)
	if b._path.is_empty():
		brake(b)
		return false
	var last := b._path.size() - 1
	while b._pi < last and b.pos.distance_squared_to(b._path[b._pi]) < 64.0:
		b._pi += 1
	if b._pi < last and w.nav.clear(g, b.pos, b._path[b._pi + 1]):
		b._pi += 1
	var aim := b._path[b._pi]
	if b._pi == last:
		if w.nav.clear(g, b.pos, goal):
			aim = goal
		elif b.pos.distance_squared_to(aim) < 49.0:
			brake(b)
			return b._path_goal.distance_squared_to(goal) <= 22.0 * 22.0      # the end of the way before is not the end of this one
	var dir := (aim - b.pos).normalized()
	b.vel = b.vel.lerp(dir * speed, 0.22)
	b.turn_to(b.vel, 0.24)
	unstick(b, speed)
	return false


static func unstick(b: Body, speed: float) -> void:
	b._stuck += Tune.DT
	if b._stuck >= 0.6:
		if b.pos.distance_to(b._mark) < speed * 0.09:
			var side := Vector2(-b.vel.y, b.vel.x).normalized()
			b.vel += side * speed * (0.8 if (b.id.hash() + int(b.t * 3.0)) % 2 == 0 else -0.8)
			b._repath = 0.0
		b._mark = b.pos
		b._stuck = 0.0


static func brake(b: Body) -> void:
	b.vel = b.vel.move_toward(Vector2.ZERO, 14.0)
