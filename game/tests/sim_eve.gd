extends SceneTree
## The evening before, walked from the bed to the copier and back, through the night and out into the morning,
## with nothing but the keys a player has. No position is set.

var w: World
var o := Orders.new()
var bad := 0
var talks: Array[String] = []
var marks := {}


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	w = World.eve(4)
	ok(w.crowd.size() > 170, "the dormitory is full: %d people" % w.crowd.size())
	var stuck := 0
	for q in w.crowd:
		if q.raised == 0.0 and not w.campus.in_zone(q.pos, q.room) and not q.room in ["dorm_court", "dorm_yard"]:
			stuck += 1
	ok(stuck == 0, "everybody is in the room they belong to (%d are not)" % stuck)
	run(2.0)
	ok("eve_start" in talks, "the friends talk about the roll book")
	ok(w.goal_key() == "eve_book" if w.has_method("goal_key") else Story.goal(w) == "eve_book", "the goal is the roll book")
	use_at("eve_bed", false)
	ok(int(Eve.state(w).step) == Eve.FETCH, "no sleep without the book")
	ok(walk(Eve.COPIER + Vector2(0, 20), 60.0), "down to the copy room in %.0f s" % w.phase_t)
	ok(["s2", "s5", "s6"].all(func(id: String) -> bool: return Eve.state(w).signs.has(id)), "the straight way there shows three signs: %s" % [Eve.state(w).signs.keys()])
	use_at("eve_book", false)
	if int(Eve.state(w).step) != Eve.BACK:
		quit(1)
		return
	ok(int(Eve.state(w).step) == Eve.BACK, "the book is found")
	var d := w.to_dict()
	var again := World.from_dict(JSON.parse_string(JSON.stringify(d)))
	ok(again != null and again.phase == "eve" and again.crowd.size() == w.crowd.size() and int(Eve.state(again).step) == Eve.BACK, "saved and loaded in the middle of it")
	for q: Array in [["s4", Vector2(119.0, 183.4)], ["s7", Vector2(144.6, 207.6)], ["s1", Vector2(233.4, 89.6)], ["s3", Vector2(280.0, 90.6)]]:
		ok(walk(q[1] * 16.0, 80.0), "reached the place of sign " + q[0])
		run(0.6)
		ok(Eve.state(w).signs.has(q[0]), "sign %s is noticed there" % q[0])
	ok((w.mates.yang as Mate).pos.distance_to(w.player.pos) < 160.0 if w.mates.has("yang") else true, "the friend has come along")
	ok(w.player.stamina_max == Tune.STAMINA, "running tonight costs nothing: %.0f" % w.player.stamina_max)
	_escape()
	ok(walk(Eve.BED + Vector2(0, -22), 200.0), "back upstairs")
	ok(Eve.state(w).signs.has("s2"), "the ambulances are heard on the third floor")
	use_at("eve_bed", true)
	ok(w.is_set("resting"), "lies down")
	run(40.0)
	ok(int(Eve.state(w).step) == Eve.AWAKE and "eve_wake" in talks, "woken in the middle of the night")
	var abed := w.crowd.filter(func(q: Passer) -> bool: return q.job == "night" and not q.gone).size()
	ok(abed > 25, "the others are in their beds: %d" % abed)
	ok(w.crowd.all(func(q: Passer) -> bool: return q.job in ["night", "fever"]), "and nobody else is about")
	ok((w.doors.dorm_s as Door).latched and (w.doors.dorm_w as Door).latched, "the front doors are locked")
	for id: String in ["you", "cen", "man", "yang"]:
		ok(["", "_back", "_night", "_dawn"].all(func(t: String) -> bool: return EveLines.TALK.has("eve_" + id + t)), "%s has something else to say at every hour" % id)
	ok(walk(Eve.BED + Vector2(0, -22), 20.0), "back to bed")
	use_at("eve_bed", true)
	run(32.0)
	ok(int(Eve.state(w).step) == Eve.MORNING, "morning")
	ok(float((w.mates.cen as Mate).last_clock) <= w.clock, "nobody was seen in the future")
	ok(not (w.doors.dorm_s as Door).latched and not (w.doors.dorm_w as Door).latched, "the doors are open again")
	ok(w.crowd.any(func(q: Passer) -> bool: return q.job == "sleep" and not q.gone), "some are still asleep")
	var looks := {}
	var twins := 0
	for q in w.crowd:
		if q.job == "morning":
			var key := "%s %d" % [q.room, q.look]
			twins += 1 if looks.has(key) else 0
			looks[key] = true
	ok(twins == 0, "no two alike in one place (%d are)" % twins)
	ok(walk(Vector2(265.6, 115.0) * 16.0, 200.0), "out of the building")
	run(0.6)
	ok(Eve.state(w).signs.has("s10"), "the ring of people is noticed")
	walk(Vector2(207.0, 99.0) * 16.0, 90.0)
	ok(int(Eve.state(w).step) == Eve.OVER, "off to the campus after %.0f s of play" % w.phase_t)
	var next := World.after(w)
	ok(next.phase == "day" and next.flags.signs.size() >= 8 and next.noted("sign_s1"), "the festival knows about %d signs" % next.flags.signs.size())
	print("eve: %s  (%.0f s)" % ["all ok" if bad == 0 else "%d FAILED" % bad, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(1 if bad else 0)


func _escape() -> void:
	## Up and down the fire stairs in the east as fast as the keys allow; 揚塵家 has to be there at the end.
	var y: Mate = w.mates.yang
	var steps := [Vector2(5180, 1412), Vector2(3344, 3240), Vector2(5180, 1412), Vector2(3344, 3240), Vector2(5168, 3240)]
	for q: Vector2 in steps:
		walk(q, 60.0)
	ok(w.campus.region_of(w.player.pos) == w.campus.region_of(steps[-1]), "up the fire stairs, down, up, down and up again")
	run(6.0)
	ok(y.mode == "follow" and y.pos.distance_to(w.player.pos) < 60.0, "the friend is still there: %s, %.0f px" % [y.mode, y.pos.distance_to(w.player.pos)])
	run(1.0)
	walk(Vector2(224, 194) * 16.0, 60.0)          # the far end of the corridor
	run(4.0)
	ok(y.mode == "follow" and y.pos.distance_to(w.player.pos) < 60.0, "and after a run down the corridor: %s, %.0f px" % [y.mode, y.pos.distance_to(w.player.pos)])
	y.enter("wait")                                # an evening saved by an older build
	run(0.2)
	ok(y.mode == "follow", "he never stays behind")
	o.call_tap = true
	w.tick(o)
	ok(w.events.any(func(e: Dictionary) -> bool: return e.e == "call") and w.events.any(func(e: Dictionary) -> bool: return e.e == "mutter" and e.key == "yang_nod"), "and answers when he is called")
	_hear()


func ok(yes: bool, text: String) -> void:
	print(("ok    " if yes else "FAIL  ") + text)
	bad += 0 if yes else 1


func run(sec: float) -> void:
	for i in int(sec * 60):
		w.tick(o)
		_hear()


func _hear() -> void:
	o.clear_edges()
	for e in w.events:
		if e.e == "dialog":
			talks.append(e.id)
	w.events.clear()


func walk(to: Vector2, limit: float) -> bool:
	## Steers by the stick, the way the companions find theirs.
	var p := w.player
	var ghost := Passer.new()
	ghost.id = "ghost"
	for i in int(limit * 60):
		if p.pos.distance_to(to) < 12.0 or int(Eve.state(w).step) == Eve.OVER:
			break
		ghost.pos = p.pos
		var goal := to
		var from := w.campus.region_of(p.pos)
		if from != w.campus.region_of(to):
			goal = w.campus.way(from, w.campus.region_of(to))
		if i % 30 == 0 or ghost._path.is_empty():
			ghost._path = w.nav.path(w.nav.walk, p.pos, goal)
			ghost._pi = 0
		while ghost._pi < ghost._path.size() - 1 and p.pos.distance_to(ghost._path[ghost._pi]) < 9.0:
			ghost._pi += 1
		var aim: Vector2 = goal if ghost._path.is_empty() or ghost._pi >= ghost._path.size() - 1 else ghost._path[ghost._pi]
		o.move = (aim - p.pos).normalized()
		o.run = true
		o.use_hit = p.vel.length() < 4.0 and i % 40 == 39        # a door in the way
		w.tick(o)
		_hear()
	o.move = Vector2.ZERO
	run(0.2)
	if p.pos.distance_to(to) >= 16.0:
		print('      stopped at ', p.pos / 16.0, ' ', w.campus.zone_id(p.pos), ' on the way to ', to / 16.0, ' path ', ghost._path.size(), ' ', ghost._pi, ' busy ', p.busy, ' off ', w._off)
	return p.pos.distance_to(to) < 16.0 or int(Eve.state(w).step) == Eve.OVER


func use_at(id: String, hold: bool) -> void:
	if id == "eve_bed":
		walk(Eve.BED + Vector2(0, -22), 30.0)
	o.use_hit = true
	o.use = true
	w.tick(o)
	_hear()
	if hold:
		run(2.0)
	o.use = false
	run(0.2)
