class_name Fair
extends RefCounted
## Who came to the anniversary: two hundred people, and most of them are not students.

## kind -> which sheets
const LOOKS := {"any": [0, 1, 2, 3, 4, 5], "parent": [6, 7], "elder": [8, 9], "child": [10, 11], "vendor": [12], "band": [13], "athlete": [14], "mascot": [15], "alumni": [16], "press": [17]}
const WALKERS := ["any", "any", "any", "alumni", "elder", "any", "parent", "any", "press", "any", "athlete", "any"]
const CHILD := [10, 11]


static func fill(w: World) -> void:
	var data := w.campus.data
	var n := 0
	var grown: Array[Passer] = []
	for e: Array in data.get("fair_stand", []):
		var kind: String = e[3]
		var q := person(w, "f%d" % n, kind)
		q.pos = Vector2(e[0], e[1]) * 16.0
		q.post = q.pos
		q.face = {"d": Vector2.DOWN, "u": Vector2.UP, "l": Vector2.LEFT, "r": Vector2.RIGHT}[e[2]]
		q.mode = "stand"
		w.crowd.append(q)
		n += 1
		if kind == "parent":
			grown.append(q)
	for q in w.crowd:           # every child belongs to somebody
		if q.kind != "child" or q.kin != "":
			continue
		var best: Passer = null
		for k in grown:
			if best == null or k.pos.distance_squared_to(q.pos) < best.pos.distance_squared_to(q.pos):
				best = k
		if best == null or best.pos.distance_to(q.pos) > 80.0:
			q.kind = ""
			q.look = w.rng.randi() % 6
			continue
		_hold(q, best)
	var lanes: Array = data.get("fair_paths", [])
	var first: int = w.campus.lanes.size() - lanes.size() - (data.get("east_paths", []) as Array).size()
	for i in lanes.size():
		for k in 4:
			var q := person(w, "g%d_%d" % [i, k], WALKERS[(i * 4 + k + w.seed_value) % WALKERS.size()])
			var lane: Array = lanes[i]
			q.lane = first + i
			q.at = (k * maxi(1, lane.size() / 4) + w.rng.randi() % 2) % lane.size()
			q.pos = Vector2(lane[q.at][0], lane[q.at][1]) * 16.0 + Setup._jit(w, 12.0)
			q.at = (q.at + 1) % lane.size()
			q.speed = w.rng.randf_range(32.0, 52.0) * (0.75 if q.kind == "elder" else 1.0)
			q.wait = w.rng.randf_range(0.0, 3.0)
			q.heed = float(k == 3)       # some of them leave when the festival is closed
			w.crowd.append(q)
			if q.kind == "parent":
				var child := person(w, q.id + "c", "child")
				child.pos = q.pos + Vector2(12, 3)
				child.post = child.pos
				child.mode = "stand"
				_hold(child, q)
				w.crowd.append(child)
	EastLife.fill(w)
	number(w)


static func person(w: World, id: String, kind: String) -> Passer:
	var q := Passer.new()
	q.id = id
	q.kind = "" if kind == "any" else kind
	var some: Array = LOOKS.get(kind, LOOKS.any)
	q.look = some[w.rng.randi() % some.size()]
	return q


static func _hold(child: Passer, kin: Passer) -> void:
	child.kin = kin.id
	child.safe = true
	kin.safe = true


static func number(w: World) -> void:
	for i in w.crowd.size():
		w.crowd[i]._n = i


static func step(w: World) -> void:
	## The loudspeakers of the afternoon.
	Sports.step(w)
	Clubs.step(w)
	if w.is_set("closing") or w.phase_t < 12.0:
		return
	if Story._add(w, "pa_t", Tune.DT) < 44.0:
		return
	w.flags.pa_t = 0.0
	if Story._once(w, "race_pa"):         # the first thing they say is where one can take part
		w.flags.pa_t = 20.0
		w.cue("fair_pa", w.anchor("bell"), {"key": "calm_7"})
		return
	var n := int(w.flags.get("pa_n", w.seed_value % 7))
	w.flags.pa_n = n + 1
	w.cue("fair_pa", w.anchor("bell"), {"key": "calm_%d" % (n % 7)})
