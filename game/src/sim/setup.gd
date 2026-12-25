class_name Setup
extends RefCounted
## Fills a new world. The school is hand made; the seed only moves small things: who is in
## the crowd, how many infected drift where, where the loose cans rolled.


static func fill(w: World) -> void:
	var c := w.campus
	w.player.pos = w.anchor("player_start")
	w.player.face = Vector2.LEFT
	for def: Dictionary in c.doors:
		var d := Door.new()
		d.setup(def)
		w.doors[d.id] = d
	_thing(w, "speaker", "speaker", w.anchor("speaker_start"))
	_thing(w, "cart", "cart", w.anchor("cart_start")).head = PI
	for t: Dictionary in c.data.tables:
		var th := _thing(w, t.id, "table", Vector2(t.x, t.y))
		th.v = int(t.v)
		th.hp = Tune.TABLE_HP
	for t: Dictionary in c.data.items:
		var jit := Vector2(w.rng.randf_range(-10, 10), w.rng.randf_range(-5, 5))
		var at := Vector2(t.x, t.y)
		_thing(w, t.id, t.t, at + jit if c._clear_static(at + jit, 6.0) else at)
	var main := _thing(w, "battery_main", "battery", w.anchor("speaker_start"))
	main.at = "speaker"
	main.charge = Tune.BATTERY
	_thing(w, "battery_spare", "battery", w.anchor("battery_spare")).charge = Tune.SPARE
	_mate(w, "cen", "阿岑", "cen_start", "follow")
	_mate(w, "you", "阿佑", "you_clinic", "stay")
	_mate(w, "man", "小滿", "man_stall", "stay")
	for q: Array in c.data.sick.street:
		var s := _sick(w, "street", Vector2(q[0], q[1]) * 16.0)
		s.calm_post = "gate"
		s.beat = 9999.0       # silent until the festival is interrupted
	_visitors(w)


static func _thing(w: World, id: String, kind: String, at: Vector2) -> Thing:
	var th := Thing.new()
	th.id = id
	th.kind = kind
	th.pos = at
	w.things[id] = th
	return th


static func _mate(w: World, id: String, title: String, at: String, mode: String) -> void:
	var m := Mate.new()
	m.id = id
	m.title = title
	m.pos = w.anchor(at)
	m.post = m.pos
	m.mode = mode
	m.last_clock = w.clock
	m.last_place = w.campus.zone_id(m.pos)
	w.mates[id] = m


static func _sick(w: World, group: String, at: Vector2) -> Sick:
	var s := Sick.new()
	s.n = w.sick.size()
	s.id = "sick_%d" % s.n
	s.group = group
	s.pos = at
	s.home = at
	s.look = w.rng.randi() % 6
	s.face = Vector2.from_angle(w.rng.randf() * TAU)
	s.wait = w.rng.randf_range(0.0, 4.0)
	w.sick.append(s)
	return s


static func night_wave(w: World) -> void:
	## At the blackout they come down the stairwell and in from the bus gate, on foot.
	var stairs := Vector2(49.0, 9.6) * 16.0
	var road := w.anchor("bus_exit")
	var d := w.campus.data.sick as Dictionary
	var k := 0
	var skip := w.rng.randi() % 3
	for q: Array in d.corridor:
		var s := _sick(w, "corridor", stairs + Vector2(w.rng.randf_range(-20, 20), 0))
		s.home = Vector2(q[0], q[1]) * 16.0 + _jit(w, 12.0)
		s.delay = 2.4 + k * 1.5
		s.face = Vector2.DOWN
		if k >= 6:
			s.calm_post = "clinic_w"
			s.delay = 1.6 + (k - 6) * 0.9
			s.home = Vector2(59.4, 11.2) * 16.0 + _jit(w, 8.0)
		k += 1
	for q: Array in d.courtyard:
		var s := _sick(w, "courtyard", stairs)
		s.home = Vector2(q[0], q[1]) * 16.0 + _jit(w, 20.0)
		s.delay = 14.0 + k
		k += 1
	k = 0
	var n := 0
	for g: String in ["lane", "field", "service"]:
		for q: Array in d[g]:
			if g == "field" and n == skip:
				n += 1
				continue
			n += 1 if g == "field" else 0
			var s := _sick(w, g, road + Vector2(w.rng.randf_range(-20, 20), w.rng.randf_range(-6, 6)))
			s.home = Vector2(q[0], q[1]) * 16.0 + _jit(w, 14.0 if g == "field" else 4.0)
			s.delay = 2.0 + k * 1.3
			k += 1


static func _jit(w: World, r: float) -> Vector2:
	return Vector2(w.rng.randf_range(-r, r), w.rng.randf_range(-r, r))


static func _visitors(w: World) -> void:
	var c := w.campus
	var lanes: Array = c.data.crowd_paths
	for i in lanes.size():
		for k in 3:
			var q := Passer.new()
			q.id = "v%d_%d" % [i, k]
			q.look = w.rng.randi() % 6
			q.lane = i
			var lane: Array = lanes[i]
			q.at = (k * 3 + w.rng.randi() % 2) % lane.size()
			q.pos = Vector2(lane[q.at][0], lane[q.at][1]) * 16.0 + _jit(w, 14.0)
			q.at = (q.at + 1) % lane.size()
			q.speed = w.rng.randf_range(36.0, 54.0)
			q.wait = w.rng.randf_range(0.0, 3.0)
			w.crowd.append(q)
	var n := 0
	for e: Array in c.data.crowd_stand:
		var q := Passer.new()
		q.id = "s%d" % n
		q.look = w.rng.randi() % 6
		q.pos = Vector2(e[0], e[1]) * 16.0
		q.post = q.pos
		q.face = {"d": Vector2.DOWN, "u": Vector2.UP, "l": Vector2.LEFT, "r": Vector2.RIGHT}[e[2]]
		q.mode = "stand"
		w.crowd.append(q)
		n += 1
	for i in 2:      # stage volunteers move house with the speaker
		var q := Passer.new()
		q.id = "h%d" % i
		q.look = [2, 3][i]
		q.helper = true
		q.mode = "stand"
		q.pos = Vector2(60.6 + i * 1.6, 31.4) * 16.0
		q.post = q.pos
		q.face = Vector2.RIGHT
		w.crowd.append(q)
