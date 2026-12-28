class_name EastLife
extends RefCounted
## Who is in the new campus: people by the lake, in the queues and at the training on the afternoon of the festival, and
## what is left of them afterwards. Dice of its own, so that nothing on the other side of the dormitories changes.

const LATE := 15.0           ## seconds after the gate until the bell means anything to them: it is a long way off
const FIRST := 9             ## infected on the first evening are FIRST + MORE, and MORE more with every day
const MORE := 4
const INSIDE := ["h_ward", "pool_hall", "glass1", "n_big", "s101", "l_read", "h_1f"]      ## every morning one is in each of these, so that no building is only furniture
const QUEUE := 4             ## of the second day's, that many still stand where they waited for the doctor
## who stands in which part of the list of places (tools/art/eastdef.py, STAND)
const KINDS := [[7, ["any", "parent", "elder", "any"]], [15, ["any", "any", "alumni"]], [24, ["elder", "any", "parent", "elder"]], [29, ["athlete"]], [99, ["any", "alumni", "press"]]]


static func fill(w: World) -> void:
	var keep := w.rng.state
	w.rng.state = hash("east %d" % w.seed_value)
	var data := w.campus.data
	var n := 0
	for e: Array in data.get("east_stand", []):
		var kinds: Array = []
		for k: Array in KINDS:
			if kinds.is_empty() and n < int(k[0]):
				kinds = k[1]
		var q := Fair.person(w, "east_%d" % n, kinds[w.rng.randi() % kinds.size()])
		q.pos = w.campus.open_near(Vector2(e[0], e[1]) * 16.0, q.r)
		q.post = q.pos
		q.face = {"d": Vector2.DOWN, "u": Vector2.UP, "l": Vector2.LEFT, "r": Vector2.RIGHT}[e[2]]
		q.mode = "stand"
		w.crowd.append(q)
		n += 1
	var lanes: Array = data.get("east_paths", [])
	var first := w.campus.lanes.size() - lanes.size()
	for i in lanes.size():
		for k in 4:
			var q := Fair.person(w, "east_%d_%d" % [i, k], ["any", "any", "alumni", "elder"][(i + k) % 4])
			var lane: Array = lanes[i]
			q.lane = first + i
			q.at = (k * maxi(1, lane.size() / 4) + w.rng.randi() % 2) % lane.size()
			q.pos = w.campus.open_near(Vector2(lane[q.at][0], lane[q.at][1]) * 16.0 + Setup._jit(w, 10.0), q.r)
			q.at = (q.at + 1) % lane.size()
			q.speed = w.rng.randf_range(30.0, 48.0)
			q.wait = w.rng.randf_range(0.0, 3.0)
			w.crowd.append(q)
	w.rng.state = keep


static func deaf(w: World, q: Passer) -> bool:
	## The alarm bell hangs at the old gate.
	return w.phase == "siren" and w.phase_t < LATE and q.pos.x > East.EDGE


static func overnight(w: World) -> void:
	## Nobody appears in front of anybody.
	var keep := w.rng.state
	w.rng.state = hash("east %d %d" % [w.seed_value, w.day])
	var n := 0
	for s in w.sick:
		if s.hp > 0.0 and s.delay <= 0.0 and East.here(w, s.pos):
			n += 1
	var roam: Array = w.campus.data.get("east_roam", [])
	w.flags.east_day = w.day
	var rooms := INSIDE.filter(func(id: String) -> bool: return not w.sick.any(func(s: Sick) -> bool: return s.hp > 0.0 and w.campus.in_zone(s.pos, id)))
	for i in maxi(0, FIRST + MORE * w.day - n):
		var s := Setup._sick(w, "east", Vector2.ZERO)
		if w.day == 2 and i < QUEUE:
			_put(w, s, w.anchor("h_queue") + Vector2(w.rng.randf_range(-30, 30), w.rng.randf_range(-24, 24)))
			continue
		var room: String = "" if rooms.is_empty() else rooms.pop_front()
		var there := roam.filter(func(q: Array) -> bool: return room == "" or w.campus.in_zone(Vector2(q[0] + 0.5, q[1] + 0.5) * 16.0, room))
		if there.is_empty():
			there = roam
		for _try in 40:
			var q: Array = there[w.rng.randi() % there.size()]
			var at := Vector2(q[0] + 0.5, q[1] + 0.5) * 16.0
			if at.distance_to(w.player.pos) > 420.0 and not w.sick.any(func(k: Sick) -> bool: return k != s and k.pos.distance_squared_to(at) < 60.0 * 60.0):
				_put(w, s, at)
				break
		if s.pos == Vector2.ZERO:
			w.sick.erase(s)
	w.rng.state = keep


static func late(w: World) -> void:
	## A game begun before there was a new campus has nobody there, and the bell would call to an empty lawn.
	if w.day >= 2 and w.phase in ["dawn", "night"] and int(w.flags.get("east_day", 0)) != w.day:
		overnight(w)


static func _put(w: World, s: Sick, at: Vector2) -> void:
	s.pos = w.campus.open_near(at, s.r)
	s._prev = s.pos
	s.home = s.pos
	s.enter("idle")
