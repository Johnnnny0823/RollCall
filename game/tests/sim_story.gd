extends SceneTree
## Rules of the outbreak, the scenes, locks, stairs and the later days, on set-up worlds.
## State is written directly here, so nothing in this file shows that the game can be played.
##   ++ PART [PART ...]     gate, scenes, stairs, locks, craft, days, people, saves

var bad := 0
var seen := {}


func _init() -> void:
	var parts := Array(OS.get_cmdline_user_args())
	if parts.is_empty():
		parts = ["gate", "scenes", "stairs", "locks", "craft", "days", "people", "saves"]
	for k: String in parts:
		print("-- " + k)
		call("_" + k)
	print("story rules: %s" % ("all ok" if bad == 0 else "%d FAILED" % bad))
	quit(1 if bad > 0 else 0)


func _check(ok: bool, what: String, more := "") -> void:
	if not ok:
		bad += 1
	print("%s  %s  %s" % ["ok  " if ok else "FAIL", what, more])


func _run(w: World, seconds: float, o: Orders = null, till := Callable()) -> float:
	## Ticks and collects the names of events; stops early when till() is true.
	if o == null:
		o = Orders.new()
	for i in int(seconds * 60.0):
		w.tick(o)
		o.clear_edges()
		for e: Dictionary in w.events:
			var k: String = e.e
			seen[k] = int(seen.get(k, 0)) + 1
			for q: String in ["id", "key", "slot", "who", "what"]:
				if e.has(q):
					seen[k + ":" + str(e[q])] = int(seen.get(k + ":" + str(e[q]), 0)) + 1
		w.events.clear()
		if till.is_valid() and till.call():
			return i / 60.0
	return seconds


func _ready_to_leave(seed_number: int) -> World:
	## The festival is over; the sound at the gate is about to be heard.
	var w := Scenes.day(seed_number, "a", 1.0)
	w.flags.tested = true
	w.flags.place = "a"
	return w


func _gate() -> void:
	for n in [1, 2, 3]:
		seen.clear()
		var w := _ready_to_leave(n)
		_check(w.sick.all(func(s: Sick) -> bool: return s.delay > 0.0), "seed %d: nobody infected is inside before" % n)
		w.player.pos = Vector2(66, 22) * 16.0
		w._after_load()
		Outbreak.strange(w)
		var t := _run(w, 40.0, null, func() -> bool: return w.flags.has("cut"))
		_check(w.flags.has("cut"), "seed %d: the scene at the gate begins" % n, "after %.1f s" % t)
		var where := w.player.pos
		var o := Orders.new()
		o.move = Vector2(-1, 0)
		var long := _run(w, 60.0, o, func() -> bool: return not w.flags.has("cut"))
		_check(w.phase == "siren" and long < 30.0, "seed %d: it ends in the panic" % n, "%.1f s" % long)
		_check(w.player.pos.distance_to(where) < 2.0, "seed %d: the player stood still" % n)
		_check(seen.has("dialog:gate_talk") and seen.has("bitten:guard") and seen.has("cut_end:gate"), "seed %d: opened, bitten, over" % n, str(seen.keys()))
		_check((w.doors.gate as Door).open, "seed %d: the gate stands open" % n)
		var girl: Sick = null
		for s in w.sick:
			if s.role == "girl":
				girl = s
		_check(girl != null, "seed %d: the girl is one of them now" % n)
		var hunted := false
		var fled := 0
		var gaped := 0
		o.move = Vector2(-1, 0)
		o.run = true
		for i in 60 * 26:
			w.tick(o)
			o.clear_edges()
			for e: Dictionary in w.events:
				seen[e.e] = int(seen.get(e.e, 0)) + 1
			w.events.clear()
			if girl in w.sick and girl.tgt != "":
				hunted = true
			if i % 60 == 0:
				fled = maxi(fled, w.crowd.filter(func(q: Passer) -> bool: return q.mode == "flee").size())
				gaped = maxi(gaped, w.crowd.filter(func(q: Passer) -> bool: return q.mode == "gape").size())
		_check(hunted, "seed %d: she goes after somebody" % n)
		_check(fled >= 6 and gaped >= 2, "seed %d: some run, some wonder first" % n, "%d run, %d gape at once" % [fled, gaped])
		_check(w.phase == "night" and seen.has("bell") and seen.has("blackout"), "seed %d: bell, then the lights go out" % n)
		_run(w, 25.0)
		_check(not w.crowd.any(func(q: Passer) -> bool: return q.id == "guard"), "seed %d: the guard has risen" % n)
		var on := w.sick.filter(func(s: Sick) -> bool: return s.group != "street" and s.group != "far" and not East.here(w, s.pos)).size()
		_check(on <= 24, "seed %d: not more of them in the old quad than before" % n, "%d, %d far, %d in the street" % [on, w.sick.filter(func(s: Sick) -> bool: return s.group == "far").size(), w.sick.filter(func(s: Sick) -> bool: return s.group == "street").size()])
	# somebody who is far away hears it and is told
	seen.clear()
	var w := _ready_to_leave(4)
	w.player.pos = Vector2(120, 96) * 16.0
	w._after_load()
	Outbreak.strange(w)
	_run(w, 60.0, null, func() -> bool: return w.phase == "siren")
	_check(w.phase == "siren", "far away from the gate it happens all the same")


func _home(seed_number := 1) -> World:
	## In the classroom on the first night, doors shut, everybody back, nobody near.
	var w := Scenes.dawn(seed_number)
	w.day = 1
	w.phase = "night"
	w.phase_t = 40.0
	w.player.pos = w.anchor("base_center")
	w.pending.clear()
	Setup.people(w)
	w._after_load()
	return w


func _calm(w: World) -> void:
	for s in w.sick:
		if s.tag == "" and s.pos.x < 60.0 * 16.0 and s.pos.y < 50.0 * 16.0:
			s.pos = Vector2(70, 40) * 16.0
			s.delay = 1e6


func _scenes() -> void:
	seen.clear()
	var w := _home()
	_calm(w)
	w.phase_t = 40.0
	var t := _run(w, 20.0, null, func() -> bool: return w.flags.has("cut"))
	_check(w.flags.has("cut") and w.flags.cut.id == "t102", "the first quiet moment shows room 102", "after %.1f s" % t)
	t = _run(w, 60.0, null, func() -> bool: return not w.flags.has("cut"))
	_check(t < 40.0, "it ends", "%.1f s" % t)
	_check(seen.has("bitten:stu_b"), "the one who opened is caught")
	_check(w.passer("stu_a") == null or w.passer("stu_a").gone, "stu_a got away")
	_check(w.phase == "night", "and the night goes on")
	_run(w, 25.0)
	_check(w.sick.any(func(s: Sick) -> bool: return s.role == "stu_b"), "stu_b rises")
	# showers while resting
	w.flags.resting = true
	_calm(w)
	seen.clear()
	t = _run(w, 20.0, null, func() -> bool: return w.flags.has("cut"))
	_check(w.flags.has("cut") and w.flags.cut.id == "showers", "resting shows the showers", "after %.1f s" % t)
	_check(w.is_set("resting"), "the rest is not interrupted")
	t = _run(w, 60.0, null, func() -> bool: return not w.flags.has("cut"))
	_check(t < 40.0 and not seen.has("bitten"), "nobody is found there", "%.1f s" % t)
	# danger at home ends a scene at once
	w = _home(2)
	_calm(w)
	w.phase_t = 40.0
	_run(w, 20.0, null, func() -> bool: return w.flags.has("cut"))
	_run(w, 3.0)
	var s: Sick = w.sick.filter(func(q: Sick) -> bool: return q.group != "street" and q.tag == "")[0]
	s.pos = (w.doors.base_e as Door)._mid + Vector2(20, 0)
	s.delay = 0.0
	s.door = "base_e"
	s.mem = 12.0
	s.heat = 14.0
	s.enter("bang")
	s.goal = w.player.pos
	t = _run(w, 5.0, null, func() -> bool: return not w.flags.has("cut"))
	_check(t < 0.5, "banging on the own door brings the picture back", "%.2f s" % t)
	for k: String in ["lab_dark", "lab_lit"]:
		w = Scenes.dawn(1)
		w.flags.rolled = true
		w.flags.lit_ee2 = true
		Days.nightfall(w)
		_calm(w)
		w.player.pos = w.anchor("base_center")
		w._after_load()
		seen.clear()
		Cuts.start(w, k)
		var left := w.sick.size()
		t = _run(w, 60.0, null, func() -> bool: return not w.flags.has("cut"))
		_check(t < 40.0, k + " ends", "%.1f s" % t)
		_run(w, 1.5)
		if k == "lab_lit":
			_check((w.doors.e201 as Door).broken and w.is_set("zhe_gone") and not w.is_set("lit_ee2") and w.passer("zhe") == null, "the lamp is out and the door is broken", "%s %s %s %s" % [(w.doors.e201 as Door).broken, w.flags.get("zhe_gone"), w.flags.get("lit_ee2"), w.passer("zhe")])
		else:
			_check(not (w.doors.e201 as Door).broken and w.is_set("zhe_safe") and w.passer("zhe") != null, "the door held")
		_check(w.sick.size() >= left, "those three stay in the building", str(w.sick.size()))
	# the canteen, while the player sleeps through the second afternoon
	w = Scenes.dawn(1)
	w.flags.rolled = true
	_calm(w)
	w.player.pos = w.anchor("base_center")
	w.flags.resting = true
	w._after_load()
	for id: String in ["base_e", "base_s"]:
		(w.doors[id] as Door).open = false
	w._dirty = true
	w.settle()
	t = _run(w, 20.0, null, func() -> bool: return w.flags.has("cut"))
	_check(w.flags.has("cut") and w.flags.cut.id == "canteen", "an afternoon on the bedroll shows the canteen", "after %.1f s" % t)
	var girl := w.passer("stu_c")
	t = _run(w, 60.0, null, func() -> bool: return not w.flags.has("cut"))
	_check(t > 14.0 and t < 40.0, "it ends", "%.1f s" % t)
	_check(girl != null and not girl.gone and girl.mode == "act" and girl.anim == "cower" and girl.pos.distance_to(w.anchor("kit_hide")) < 6.0, "she got back behind the counter unseen", "%s %s" % [girl.mode, girl.pos / 16.0])
	_check(w.phase == "dawn" and w.is_set("resting") and w.clock < Days.DUSK, "and the player sleeps on", "%s %.0f" % [w.phase, w.clock])
	w.flags.erase("resting")
	for q in w.sick:
		q.delay = 1e6
	w.player.pos = girl.pos + Vector2(-12, 0)
	Days.meet(w, "stu_c")
	_check(w.is_set("met_stu_c"), "she can be found there")
	var had := Items.have(w, "bread")
	Days.picked(w, "can", "bus")
	_check(Items.have(w, "bread") == had + 2 and w.noted("bus_story"), "and she shares what she has and what she saw")
	Days.picked(w, "can", "bus")
	_check(Items.have(w, "bread") == had + 2, "once")


func _stairs() -> void:
	var w := Scenes.dawn(1)
	w.flags.rolled = true
	for s in w.sick:
		s.delay = 1e6
	var n := 0
	for st: Dictionary in w.campus.stairs:
		for end in 2:
			var a: Vector2 = st.a if end == 0 else st.b
			var from: Vector2 = st.a_out if end == 0 else st.b_out
			w.player.pos = from
			w.player._prev = from
			w._landed = 0.0
			w._off = true
			var region := w.campus.region_of(from)
			var o := Orders.new()
			var t := 0.0
			while t < 3.0 and w.campus.region_of(w.player.pos) == region:
				o.move = (a - w.player.pos).normalized()
				w.tick(o)
				w.events.clear()
				t += Tune.DT
			var there := w.campus.region_of(w.player.pos)
			_run(w, 1.5)
			n += 1
			if there == region or w.campus.region_of(w.player.pos) != there or not w.fits(w.player.pos, w.player.r):
				_check(false, "stairs %s end %d" % [st.id, end], "%.1f s, region %d to %d" % [t, region, there])
	_check(n == w.campus.stairs.size() * 2, "every flight works in both directions", str(n))
	var twice := 0
	for st: Dictionary in w.campus.stairs:
		w.player.pos = st.a_out
		w._landed = 0.0
		w._off = true
		_run(w, 0.1)
		var o := Orders.new()
		o.move = Vector2.UP
		var hops := 0
		for i in 360:
			var was := w.campus.region_of(w.player.pos)
			w.tick(o)
			w.events.clear()
			hops += int(w.campus.region_of(w.player.pos) != was)
		twice += int(hops != 1)
	_check(twice == 0, "holding the key goes up one flight and stays there", "%d wrong" % twice)
	# letting go and going straight on: nobody wants to be back where they came from
	var back := 0
	var asked := 0
	var again := 0
	for st: Dictionary in w.campus.stairs:
		for end in 2:
			w.player.pos = st.a_out if end == 0 else st.b_out
			w._landed = 0.0
			w._off = true
			_run(w, 0.1)
			var o := Orders.new()
			var home := w.campus.region_of(w.player.pos)
			o.move = Vector2.UP
			for i in 60:
				w.tick(o)
			var there := w.campus.region_of(w.player.pos)
			for i in 300:                # up, nothing, up, nothing
				o.move = Vector2.UP if i % 50 < 35 else Vector2.ZERO
				w.tick(o)
			back += int(there == home or w.campus.region_of(w.player.pos) != there)
			o.move = Vector2.ZERO
			o.use_hit = true
			w.tick(o)
			o.use_hit = false
			w.tick(o)
			if w.campus.region_of(w.player.pos) != home:
				if w.campus.by_stairs(w.player.pos, 40.0):      # out of doors one can walk on past them
					asked += 1
			_run(w, 0.8)
			o.move = Vector2.DOWN
			for i in 30:
				w.tick(o)
			o.move = Vector2.UP
			for i in 90:
				w.tick(o)
			again += int(w.campus.region_of(w.player.pos) != there)
			w.events.clear()
	_check(back == 0, "letting go and walking straight on does not lead back", "%d wrong" % back)
	_check(asked == 0, "the use key does", "%d wrong" % asked)
	_check(again == 0, "and so does walking off and coming back", "%d wrong" % again)
	# a companion follows upstairs
	var up: Dictionary = w.campus.stairs[0]
	w.mates.cen.pos = (up.a_out as Vector2) + Vector2(0, 10)
	w.mates.cen.enter("follow")
	w.player.pos = up.b_out
	w._after_load()
	var t := _run(w, 12.0, null, func() -> bool: return w.campus.region_of(w.mates.cen.pos) == w.campus.region_of(w.player.pos))
	_check(t < 10.0, "a companion follows upstairs", "%.1f s" % t)
	# one of them follows too, and only walks where the player was seen
	var s := w.sick[0]
	s.delay = 0.0
	s.pos = up.a_out
	s.tgt = "player"
	s.seen = up.b_out
	s.goal = up.b_out
	s.unseen = 0.0
	s.enter("chase")
	t = _run(w, 12.0, null, func() -> bool: return w.campus.region_of(s.pos) == w.campus.region_of(w.player.pos))
	_check(t < 12.0, "whoever chases comes up as well", "%.1f s" % t)


func _locks() -> void:
	var w := Scenes.dawn(1)
	w.flags.rolled = true
	for s in w.sick:
		s.delay = 1e6
	var id := ""
	for k: String in Items.spots(w):
		if Items.lock_of(w, k) == 2:
			id = k
			break
	_check(id != "", "there are lockers with two pins", id)
	w.player.pos = w.campus.open_near(Items.spot_at(id) + Vector2(0, 14), 6.0)
	w._after_load()
	var row := {}
	for q: Dictionary in Reach.list(w):
		if q.id == "s_" + id:
			row = q
	_check(not row.is_empty() and row.tap == "pick_lock", "a locked locker offers its lock", str(row.get("text", "")))
	seen.clear()
	Verbs.run(w, "pick_lock", row)
	_run(w, 0.1)
	_check(not w.flags.has("lock") and seen.has("locked"), "without a pick nothing happens")
	Items.give(w, "pick", 1)
	Verbs.run(w, "pick_lock", row)
	_check(w.flags.has("lock"), "with a pick the dial opens")
	var o := Orders.new()
	var t := 0.0
	while w.flags.has("lock") and t < 20.0:
		var k: Dictionary = w.flags.lock
		o.use_hit = absf(wrapf(float(k.at) + float(k.speed) * Tune.DT - float(k.gap), -0.5, 0.5)) < 0.02
		w.tick(o)
		o.clear_edges()
		t += Tune.DT
	_check(w.is_set("picked_" + id), "hitting the notches opens it", "%.1f s" % t)
	_run(w, 3.0)
	_check(w.is_set("searched_" + id), "and it is searched")
	# missing
	for k: String in Items.spots(w):
		if Items.lock_of(w, k) == 3:
			id = k
	w.player.pos = w.campus.open_near(Items.spot_at(id) + Vector2(0, 14), 6.0)
	var had := Items.have(w, "pick")
	Locks.begin(w, id, Items.spot_at(id))
	_check(w.flags.has("lock"), "three pins", str(w.flags.get("lock", {}).get("pins", 0)))
	t = 0.0
	while w.flags.has("lock") and t < 20.0:
		var k: Dictionary = w.flags.lock
		o.use_hit = absf(wrapf(float(k.at) - float(k.gap), -0.5, 0.5)) > 0.4
		w.tick(o)
		o.clear_edges()
		t += Tune.DT
	_check(Items.have(w, "pick") == had - 1 and not w.is_set("picked_" + id), "three misses break the pick")
	Items.give(w, "pick", 1)
	Locks.begin(w, id, Items.spot_at(id))
	o.move = Vector2(0, 1)
	w.tick(o)
	_check(not w.flags.has("lock"), "walking off lets go of the lock")


func _craft() -> void:
	var w := Scenes.dawn(1)
	w.flags.rolled = true
	for s in w.sick:
		s.delay = 1e6
	w.player.pos = w.anchor("stash")
	w.player.pos = w.campus.open_near(w.anchor("stash") + Vector2(0, 14), 6.0)
	w.player.bag.clear()
	for k: String in ["plate", "cloth", "tape"]:
		Items.give(w, k, 2)
	_check(Items.stow(w) == 6 and w.player.bag.is_empty(), "one press empties the bag of materials")
	_check(int(Items.stashed(w).get("plate", 0)) == 2, "they lie in the box")
	_check(Items.at_hand(w, "plate") == 2, "and count when crafting at home")
	Items.unstow(w, "tape")
	_check(Items.have(w, "tape") == 2 and int(Items.stashed(w).get("tape", 0)) == 0, "one pile can be taken out again")
	var why: String = Items.why_not(w, "pad")
	_check(why == "", "armour can be made at home", why)
	Items.choice(w, "make", "pad")
	_run(w, 9.0)
	_check(w.is_set("made_pad") and int(Items.stashed(w).get("plate", 0)) == 0, "and uses up what was in the box")
	w.player.pos = Vector2(50, 30) * 16.0
	_check(Items.at_hand(w, "plate") == Items.have(w, "plate"), "out there only the bag counts")
	var pads := 0
	for th: Thing in Scenes.day().things.values():
		if th.kind == "pad":
			pads += 1
	_check(pads == 0, "no finished armour lies about")


func _days() -> void:
	seen.clear()
	var w := Scenes.dawn(1)
	_check(w.day == 2 and w.phase == "dawn", "the first night leads to day 2", "day %d" % w.day)
	_check(w.sick.size() > 14, "there are more of them on the big campus", str(w.sick.size()))
	var quad := w.sick.filter(func(s: Sick) -> bool: return s.pos.x < 88.0 * 16.0 and s.pos.y < 50.0 * 16.0).size()
	_check(quad <= 13, "but the old quad is not fuller than before", str(quad))
	w.flags.rolled = true
	w.flags.ate = true
	Story._choice(w, "plan:rest")
	w.player.pos = w.anchor("base_center")
	w._after_load()
	for d: String in ["base_e", "base_s"]:
		w.doors[d].open = false
		w.doors[d].slide = 0.0
	var from := w.clock
	_run(w, 60.0)
	_check(absf(w.clock - from - 60.0 * Days.PACE) < 2.0, "a minute of play is %.0f minutes of day" % (w.clock - from))
	var t := _run(w, 700.0, null, func() -> bool: return w.phase == "night")
	_check(w.phase == "night" and seen.has("dusk") and seen.has("nightfall"), "dusk, then night 2", "%.0f s of day" % (t + 60.0))
	_check(seen.has("save:crisis") or seen.has("save"), "dusk writes a save")
	w.flags.seen_lab_lit = true
	var most := 0
	var at_door := 0
	var o := Orders.new()
	for i in 60 * 200:
		w.tick(o)
		o.clear_edges()
		w.player.hp = 3
		for e: Dictionary in w.events:
			seen[e.e] = int(seen.get(e.e, 0)) + 1
		w.events.clear()
		if i % 30 == 0:
			most = maxi(most, w.sick.filter(func(s: Sick) -> bool: return s.group == "wave" and s.delay <= 0.0).size())
			at_door = maxi(at_door, w.sick.filter(func(s: Sick) -> bool: return s.mode == "bang" and s.door in ["base_e", "base_s"]).size())
	_check(int(seen.get("wave", 0)) == 2, "two groups come", str(seen.get("wave", 0)))
	_check(at_door >= 3, "they stand at the doors of the classroom", "%d at once, %d of the group out" % [at_door, most])
	_check(int(seen.get("wave_over", 0)) >= 1, "and leave again when nothing answers", "%d times; doors %s %s" % [seen.get("wave_over", 0), w.doors.base_e.hp, w.doors.base_s.hp])
	w = Scenes.dawn(1)
	w.flags.rolled = true
	w.flags.ate = true
	Days.nightfall(w)
	w.flags.wave_n = 9
	Story.sleep(w)
	_check(w.day == 3 and w.phase == "dawn" and not w.is_set("rolled") and not w.is_set("ate"), "sleeping leads to day 3 and asks for the roll call again")


func _people() -> void:
	var w := Scenes.dawn(1)
	w.flags.rolled = true
	_check(w.passer("zhe") != null, "the student in the laboratory is still there")
	_check((w.doors.e201 as Door).latched, "behind a bolted door")
	Days.at_lab(w)
	_check(w.is_set("met_zhe"), "he answers")
	Story._choice(w, "zhe:dark")
	_check(w.flags.get("zhe", "") == "dark" and w.things.has("battery_zhe"), "and hands out a battery when told to switch off")
	w = Scenes.night(1, "a", true, 0.0)
	w.flags.seen_showers = true
	Story.sleep(w)
	var stu := w.passer("stu_a")
	_check(stu != null and w.campus.zone_id(stu.pos) == w.campus.zone_id(w.anchor("shower_in")), "stu_a hides in the showers")
	for s in w.sick:
		s.delay = 1e6
	Days.meet(w, "stu_a")
	_check(w.is_set("met_stu"), "and talks")
	Items.give(w, "bread", 1)
	var had := Items.have(w, "bread")
	Story._choice(w, "stu:bread")
	_check(Items.have(w, "bread") == had - 1 and w.is_set("picked_lk_sport3"), "bread for the key of a locker")
	_words()


func _said(w: World) -> String:
	## The last conversation that was opened.
	var id := ""
	for e: Dictionary in w.events:
		if e.e == "dialog":
			id = e.get("id", "")
	w.events.clear()
	return id


func _words() -> void:
	## Nobody says something that has not happened yet, and nothing on the board stays open for good.
	var w := Scenes.night(1, "a", true, 0.0)
	for s in w.sick:
		s.delay = 1e6
	w.events.clear()
	Days.meet(w, "stu_a")
	_check(_said(w) == "stu_night" and not w.is_set("met_stu"), "before the knock the three of 102 only wait")
	w = Scenes.dawn(1)
	for s in w.sick:
		s.delay = 1e6
	w.flags.rolled = true
	w.flags.ate = true
	w.flags.erase("has_key")
	w.events.clear()
	Story.talk(w, "man")
	_check(_said(w) == "man_key" and w.is_set("has_key"), "who comes back after breakfast still hands over the key")
	Story.talk(w, "man")
	_check(_said(w) != "man_key", "once")
	w.flags.zhe_gone = true
	w.flags.met_zhe = true
	Story._choice(w, "plan:lab")
	_check(w.flags.get("plan", "") == "lab", "the lamp that went out can be chosen")
	w.player.pos = w.anchor("zhe")
	Days.check(w)
	_check(w.flags.get("plan", "") == "" and w.is_set("lab_seen_after"), "and is done once somebody looked")
	var crate := Items.spawn(w, "crate", w.anchor("e201_out"), 1, "crate")
	var row: Array = Days.plans(w).filter(func(r: Array) -> bool: return r[0] == "plan:supplies")[0]
	_check(row[3] and row[4] == w.campus.zone_id(crate.pos) and w.things.has("crate") and not "合作社" in row[2], "the board knows where the crate was left", row[2])
	w = Scenes.dawn(1)
	w.day = 2
	w.phase = "night"
	w.player.pos = w.anchor("seat_player")
	w.flags.wave_n = 0
	_check(Story.goal(w) == "hold_later", "they are still to come")
	w.flags.wave_n = 9
	_check(Story.goal(w) == "hold_done", "after the last of them the goal is to lie down")
	_check(UiFacts.line(w, {"key": "roll_2", "n": 4}).contains("4"), "four people are four", UiFacts.line(w, {"key": "roll_2", "n": 4}))
	_check(UiFacts.line(w, {"key": "plan_find_cen_2", "what": "find_cen"}) == "", "finding somebody is told once")


func _saves() -> void:
	for step in ["day", "siren", "cut", "night2"]:
		var w: World
		match step:
			"day":
				w = Scenes.day(1, "a", 2.0)
			"siren":
				w = _ready_to_leave(1)
				Cuts.start(w, "gate")
				Cuts.stop(w)
				_run(w, 3.0)
			"cut":
				w = _home()
				_calm(w)
				w.phase_t = 40.0
				_run(w, 20.0, null, func() -> bool: return w.flags.has("cut"))
				_run(w, 4.0)
			"night2":
				w = Scenes.dawn(1)
				w.flags.rolled = true
				Days.nightfall(w)
				_run(w, 50.0)
		var text := JSON.stringify(w.to_dict())
		var v := World.from_dict(JSON.parse_string(text))
		_check(v != null and v.sick.size() == w.sick.size() and v.crowd.size() == w.crowd.size() and v.day == w.day, step + " is saved and read", "%d kB" % (text.length() / 1024))
		if v == null:
			continue
		_run(v, 5.0)
		_run(w, 5.0)
		_check(v.player.pos.distance_to(w.player.pos) < 1.0 and absf(v.clock - w.clock) < 0.5, step + " goes on the same way")
