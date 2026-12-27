extends SceneTree
## The sports day. The player walks to the field, asks, waits on the track, runs half a lap with their own breath and
## hands the baton on; then again across the grass, which must not count; then the sirens, and the second evening.

var w: World
var o := Orders.new()
var bad := 0
var talks: Array[String] = []
var said: Array[String] = []
var cues := {}


func _init() -> void:
	_line()
	w = World.fresh(4)
	run(2.0)
	ok(w.crowd.filter(func(q: Passer) -> bool: return q.id.begins_with("sp_")).size() == 25, "everybody for the sports day is there")
	var in_way := w.crowd.filter(func(q: Passer) -> bool: return q.mode == "stand" and q.kin == "" and Sports._in_lanes(q.pos)).size()
	ok(in_way == 0, "nobody stands about in the lanes (%d)" % in_way)
	_whole_round()
	ok(walk(Sports.CAP * 16.0 + Vector2(0, 16), 90.0), "over to the field")
	_ask()
	_race(true)
	var after := World.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	ok(after != null and after.player.limber == Sports.LIMBER and after.flags.has("ran"), "saved with it")
	ok(walk(Sports.CAP * 16.0 + Vector2(0, 16), 60.0), "back to the captain")
	use()
	ok(talks.back() in ["race_won", "race_lost"], "the captain has something to say about it: %s" % talks.back())
	run(1.0)
	_ask()
	_race(false)
	_siren()
	_second_day()
	print("sim_sport: %d failed" % bad)
	quit(1 if bad else 0)


func _line() -> void:
	var worst := 0.0
	var off := 0
	var campus := Campus.shared()
	for i in 400:
		var u := i / 400.0
		var a := Sports.along(Sports.lap(u))
		worst = maxf(worst, absf(fposmod(a.x - u + 0.5, 1.0) - 0.5) + absf(a.y - Sports.R) * 0.01)
		for r: float in Sports.LANES:
			if campus.ground(Sports.lap(u, r)) != "r" or not campus._clear_static(Sports.lap(u, r), 5.0):
				off += 1
	ok(worst < 0.002, "the line around the field reads both ways (%.4f)" % worst)
	ok(off == 0, "all of it lies on the track and nothing stands on it (%d)" % off)


func _whole_round() -> void:
	var seen := {}
	var far := 0.0
	var off := 0
	var t0 := w.time
	var last := ""
	var ends := {}
	for i in 60 * 170:
		w.tick(o)
		_hear()
		var e: Dictionary = w.flags.sport
		if e.ev != last:
			last = e.ev
			seen[last] = w.time - t0
		if e.has("end") and not ends.has(e.ev):
			ends[e.ev] = float(e.t) - Sports.READY
		for q in w.crowd:
			if q.mode == "race":
				far = maxf(far, q.pos.distance_to(q._prev))
				if w.campus.ground(q.pos) != "r":
					off += 1
	print("      ", seen, " ", ends)
	ok(seen.has("relay") and seen.has("tug") and seen.has("dash") and ends.size() == 3, "all three events come round and end")
	ok(float(ends.get("relay", 0.0)) > 28.0 and float(ends.get("relay", 99.0)) < 42.0, "a relay takes %.0f s" % float(ends.get("relay", 0.0)))
	ok(off < 40 and far < 3.6, "the runners stay on the track (%d) and nobody jumps (%.1f px)" % [off, far])


func _ask() -> void:
	use()
	ok(talks.back() in ["race_ask", "race_again"], "the captain asks: %s" % talks.back())
	o.choose = "sport:yes"
	run(0.1)
	ok(Story.goal(w) == "race_wait", "and now it is a promise")


func _race(fair: bool) -> void:
	ok(walk(Sports.lap(0.0, 11.6), 12.0), "in position on the track")
	var e: Dictionary = w.flags.sport
	var i := 0
	while not e.teams[0].has("run") and i < 60 * 60 and e.get("join", false):
		w.tick(o)
		_hear()
		i += 1
	ok(e.teams[0].has("run"), "the baton is there after %.0f s" % (i / 60.0))
	var p := w.player
	i = 0
	while int(e.teams[0].leg) == 2 and i < 60 * 40 and e.get("join", false):
		var u := Sports.along(p.pos).x
		var to := Sports.lap(minf(0.497, (u if u < 0.8 else 0.0) + 0.02), 11.6) if fair else Sports.lap(0.5, 11.2)
		o.move = (to - p.pos).normalized()
		o.run = p.stamina > 4.0
		w.tick(o)
		_hear()
		i += 1
	o.move = Vector2.ZERO
	o.run = false
	if fair:
		ok(int(e.teams[0].leg) == 3, "handed over to number seven after %.1f s, breath left %.0f" % [i / 60.0, p.stamina])
		run(16.0)
		ok(w.flags.has("ran"), "the race is over: place %s" % str(w.flags.get("ran")))
		ok(p.limber == Sports.LIMBER and p.air_max() == Tune.STAMINA + Sports.LIMBER and p.stamina_max > Tune.STAMINA, "warm legs for the night: %.0f" % p.stamina_max)
		ok(w.noted("ran_won") or w.noted("ran_lost"), "it is in the book")
	else:
		ok(int(e.teams[0].leg) != 3, "straight across the grass does not count")
		ok("race_track" in said, "and one is told")


func _siren() -> void:
	Outbreak.panic(w)
	var seven := Sports.who(w, "seven")
	var from := seven.pos
	run(Outbreak.BELL + 3.0)
	ok(seven.pos.distance_to(from) > 100.0, "at the bell they run as if it were the gun (%.0f px)" % seven.pos.distance_to(from))
	ok(cues.get("race_siren", 0) == 1, "and the announcer thinks so too")
	run(5.0)
	var left := w.crowd.filter(func(q: Passer) -> bool: return not q.gone and q.id.begins_with("sp_") and q.mode in ["act", "race", "stand"]).size()
	ok(left == 0 and not w.flags.has("sport"), "then all of them run in earnest (%d do not)" % left)
	ok(Story.goal(w) == "panic", "nobody is asked to race any more")


func _second_day() -> void:
	run(20.0)
	ok(w.phase == "night", "the lights are out")
	w.day = 2
	for s in w.sick:
		s.kind = ""
	Kinds.roam(w)
	var all := w.sick.filter(func(s: Sick) -> bool: return s.role == "seven")
	ok(all.size() == 1 and (all[0] as Sick).kind == "runner", "number seven is the first runner of the second day")
	Days._send(w, 0, 6)
	all = w.sick.filter(func(s: Sick) -> bool: return s.role == "seven")
	ok(all.size() == 1 and (all[0] as Sick).group == "wave", "and leads the first pack, if the player has not met them before")
	Infected._die(w, all[0], false)
	ok(w.is_set("seven_down"), "once only")


# --------------------------------------------------------------------------
func ok(yes: bool, text: String) -> void:
	print(("ok    " if yes else "FAIL  ") + text)
	bad += 0 if yes else 1


func run(sec: float) -> void:
	for i in int(sec * 60):
		w.tick(o)
		_hear()


func _hear() -> void:
	o.clear_edges()
	o.choose = ""
	for e in w.events:
		match e.e:
			"dialog":
				talks.append(e.id)
			"mutter":
				said.append(e.key)
			"fair_pa":
				cues[e.key] = int(cues.get(e.key, 0)) + 1
	w.events.clear()


func use() -> void:
	o.use_hit = true
	o.use = true
	w.tick(o)
	_hear()
	o.use = false
	run(0.2)


func walk(to: Vector2, limit: float) -> bool:
	var p := w.player
	var ghost := Passer.new()
	ghost.id = "ghost"
	for i in int(limit * 60):
		if p.pos.distance_to(to) < 9.0:
			break
		if i % 30 == 0 or ghost._path.is_empty():
			ghost._path = w.nav.path(w.nav.walk, p.pos, to)
			ghost._pi = 0
		while ghost._pi < ghost._path.size() - 1 and p.pos.distance_to(ghost._path[ghost._pi]) < 9.0:
			ghost._pi += 1
		var aim: Vector2 = to if ghost._path.is_empty() or ghost._pi >= ghost._path.size() - 1 else ghost._path[ghost._pi]
		o.move = (aim - p.pos).normalized()
		o.run = p.stamina > 30.0
		o.use_hit = p.vel.length() < 4.0 and i % 40 == 39
		w.tick(o)
		_hear()
	o.move = Vector2.ZERO
	o.run = false
	run(0.2)
	return p.pos.distance_to(to) < 16.0
