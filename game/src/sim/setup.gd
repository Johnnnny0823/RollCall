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
	_mate(w, "cen", "李晨恩", "cen_start", "follow")
	_mate(w, "you", "李幹機", "you_clinic", "stay")
	_mate(w, "man", "大西瓜", "man_stall", "stay")
	_mate(w, "yang", "揚塵家", "player_start", "follow")
	(w.mates.yang as Mate).pos = c.open_near(w.player.pos + Vector2(22, 10))
	for q: Array in c.data.sick.street:
		var s := _sick(w, "street", Vector2(q[0], q[1]) * 16.0)
		s.calm_post = "gate"
		s.delay = 1e6         # nobody sees them until the gate is open
	extras(w)
	_visitors(w)
	Fair.fill(w)
	people(w)
	Friends.fair(w)
	w.flags.friends = true
	Fair.number(w)
	w.doors.e201.latched = false      # he only locks himself in when it gets dark


static func extras(w: World) -> void:
	## Useful things that were lying around the campus all along. Also called for saves from
	## before they existed.
	for q: Array in [["mop_1", "mop", 18.6, 6.2], ["mop_2", "mop", 33.4, 10.8], ["bat_1", "bat", 77.6, 31.6], ["pack_1", "pack", 68.4, 42.2], ["pole_1", "pole", 475.0, 8.2]]:
		if w.things.has(q[0]) or w.is_set("had_" + String(q[0])):
			continue
		w.flags["had_" + String(q[0])] = true
		_thing(w, q[0], q[1], w.campus.open_near(Vector2(q[2], q[3]) * 16.0)).hp = Items.full(q[1])


static func grown(w: World) -> void:
	## What a save from before the campus was built out does not know about yet.
	if w.phase == "day":
		for s in w.sick:
			s.delay = 1e6
		people(w)
		w.doors.e201.latched = false
	else:
		Cuts.cast(w, "zhe", "zhe", w.anchor("zhe")).anim = "work"
	if w.phase == "dawn":
		Cuts.cast(w, "stu_a", "stu_a", w.anchor("shower_in")).anim = "cower"
		Cuts.cast(w, "stu_c", "stu_c", w.anchor("kit_hide")).anim = "cower"
		w.doors.e201.latched = true
		overnight(w)


static func people(w: World) -> void:
	## The ones the scenes will be about. They are simply there all afternoon.
	for q: Array in [["guard", "gate_man", "idle", 1, 0], ["zhe", "zhe", "work", 0, -1], ["stu_a", "t102_a", "idle", -1, 0], ["stu_b", "t102_b", "idle", 1, 0], ["stu_c", "t102_c", "sit", 1, 0]]:
		var p := Cuts.cast(w, q[0], q[0], w.anchor(q[1]))
		p.anim = q[2]
		p.face = Vector2(q[3], q[4])


static func overnight(w: World) -> void:
	## Nobody appears in front of anybody: this is what eleven hours have done to a campus
	## whose main gate stands open. More of them every day.
	var c := w.campus
	var here := 0
	var there := 0
	for s in w.sick:
		if East.here(w, s.pos):
			continue
		if s.pos.x < 88.0 * 16.0 and s.pos.y < 50.0 * 16.0:
			here += 1
			if here > 11 and not c.in_zone(s.pos, "base") and not c.in_zone(s.pos, "clinic"):
				s.group = "far"
				_post(w, s)
				there += 1
		else:
			there += 1
	for i in maxi(0, 10 + 4 * w.day - there):
		var s := _sick(w, "far", Vector2.ZERO)
		_post(w, s)
	EastLife.overnight(w)


static func _post(w: World, s: Sick) -> void:
	var roam: Array = w.campus.data.roam
	for _try in 40:
		var q: Array = roam[w.rng.randi() % roam.size()]
		var at := Vector2(q[0] + 0.5, q[1] + 0.5) * 16.0
		var free := at.distance_to(w.player.pos) > 330.0
		for k in w.sick:
			if k != s and k.pos.distance_squared_to(at) < 44.0 * 44.0:
				free = false
		if free:
			s.pos = w.campus.open_near(at, s.r)
			s._prev = s.pos
			s.home = s.pos
			s.enter("idle")
			return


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
	for k in w.sick + w.fallen:
		s.n = maxi(s.n, k.n + 1)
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
	## The school gate gives way. Whoever was beating on it comes through first and the rest
	## follow from the street. Those with the longest way are in front, so that they are past the
	## canopy by the time a player who waited sets out. Nobody appears inside, and nobody in the street
	## either: they come out of the dark at the town end, behind the bus.
	var d := w.campus.data.sick as Dictionary
	var posts: Array = d.corridor
	var front: Array[Sick] = []
	for s in w.sick:
		if s.group == "street":
			front.append(s)
	for s in front:
		s.delay = 0.0
	front.sort_custom(func(a: Sick, b: Sick) -> bool: return a.pos.x < b.pos.x)
	var n := posts.size()
	for i in n:       # the door the voices come through first, the far end of the corridor last
		var k := n - 1 - i
		var s: Sick = front[i] if i < front.size() else _sick(w, "corridor", town(w, i))
		s.group = "corridor"
		s.home = Vector2(posts[k][0], posts[k][1]) * 16.0 + _jit(w, 12.0)
		s.calm_post = ""
		if i < 3:
			s.calm_post = "clinic_w"
			s.home = Vector2(59.4, 11.2) * 16.0 + _jit(w, 8.0)
		if i < front.size():
			s.enter("enter")
			s.drop_path()
			s.wait = 0.25 * i       # they get in each other's way for a moment
			s.door = ""
			s.beat = 0.0
			s.heat = 0.0
		else:
			s.delay = 2.4 + (i - front.size()) * 1.2      # the street takes them another four seconds
	var k := 0
	for q: Array in d.courtyard:
		var s := _sick(w, "courtyard", town(w, k))
		s.home = Vector2(q[0], q[1]) * 16.0 + _jit(w, 20.0)
		s.delay = 1.4 + k * 1.2
		k += 1
	var skip := w.rng.randi() % 3
	k = 0
	var m := 0
	for g: String in ["service", "field", "lane"]:
		for q: Array in d[g]:
			if g == "field" and m == skip:
				m += 1
				continue
			m += 1 if g == "field" else 0
			var s := _sick(w, g, town(w, k))
			s.home = Vector2(q[0], q[1]) * 16.0 + _jit(w, 14.0 if g == "field" else 4.0)
			s.delay = 0.1 + k * 0.5
			k += 1
	for i in 6:        # the main gate, at the other end of the campus, does not hold either
		var s := _sick(w, "far", Vector2(3.2, 86.0 + i * 1.4) * 16.0)
		var q: Array = [[24, 93], [46, 87], [70, 90], [30, 85], [58, 92], [88, 86]][i]
		s.home = Vector2(q[0], q[1]) * 16.0
		s.delay = 3.0 + i * 1.6
	var active: Array[Sick] = []
	for s in w.sick:          # those who are inside already take the places of the last ones in the street
		if s.delay <= 0.0 and not s in front and not East.here(w, s.pos):
			active.append(s)
	for s in active:
		var last: Sick = null
		for q in w.sick:
			if q.delay > 0.0 and q.group in ["corridor", "courtyard"] and (last == null or q.delay > last.delay):
				last = q
		if last == null:
			break
		s.group = last.group
		s.home = last.home
		s.calm_post = last.calm_post
		w.sick.erase(last)
		if s.tgt != "player" and not s.mode in ["feed", "rise", "act"]:        # the dark takes the people from them; they go where it is loud
			s.tgt = ""
			s.enter("enter")
			s.wait = 0.0
			s.drop_path()
	for s in w.sick:
		if not s.group in ["far", "street", "east"]:
			s.den = s.home


static func town(w: World, i: int) -> Vector2:
	## The far end of the street outside the east gate, where the light no longer reaches.
	return Vector2(83.6 + 1.5 * (i % 6), 2.1) * 16.0 + _jit(w, 6.0)


static func _jit(w: World, r: float) -> Vector2:
	return Vector2(w.rng.randf_range(-r, r), w.rng.randf_range(-r, r))


static func _visitors(w: World) -> void:
	var c := w.campus
	var lanes: Array = c.data.crowd_paths
	lanes = c.lanes
	var n := 0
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
			q.heed = float(k % 2)       # every other one leaves when the festival is closed
			w.crowd.append(q)
	for e: Array in (c.data.crowd_stand as Array) + (c.data.get("far_stand", []) as Array):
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
