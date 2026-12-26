extends SceneTree
## Rules of 0.4: the crowd, what becomes of it, cars, fire, the extinguisher, the stronger kinds,
## the pram and the man who left it. State is written directly here, so nothing in this file shows
## that the game can be played.
##   ++ PART [PART ...]     crowd, cars, fire, spray, kinds, baby, suit, saves

var bad := 0
var seen := {}


func _init() -> void:
	var parts := Array(OS.get_cmdline_user_args())
	if parts.is_empty():
		parts = ["crowd", "cars", "fire", "spray", "kinds", "baby", "suit", "saves"]
	for k: String in parts:
		print("-- " + k)
		seen.clear()
		call("_" + k)
	print("fair rules: %s" % ("all ok" if bad == 0 else "%d FAILED" % bad))
	quit(1 if bad > 0 else 0)


func _check(ok: bool, what: String, more := "") -> void:
	if not ok:
		bad += 1
	print("%s  %s  %s" % ["ok  " if ok else "FAIL", what, more])


func _run(w: World, seconds: float, o: Orders = null, till := Callable()) -> float:
	if o == null:
		o = Orders.new()
	for i in int(seconds * 60.0):
		w.tick(o)
		o.clear_edges()
		for e: Dictionary in w.events:
			seen[e.e] = int(seen.get(e.e, 0)) + 1
			for q: String in ["key", "by", "what", "kind"]:
				if e.has(q):
					seen["%s:%s" % [e.e, e[q]]] = int(seen.get("%s:%s" % [e.e, e[q]], 0)) + 1
		w.events.clear()
		if till.is_valid() and till.call():
			return i / 60.0
	return seconds


func _open(w: World, at: Vector2) -> void:
	## An empty place outdoors, at night, with nobody else about.
	for s in w.sick:
		s.delay = 1e6
	w.player.pos = w.campus.open_near(at)
	w.player.hp = 3
	w.fires.clear()
	w.flags.erase("alarms")
	w._after_load()


func _one(w: World, at: Vector2, kind := "") -> Sick:
	var s := Setup._sick(w, "field", w.campus.open_near(at))
	s.delay = 0.0
	s.home = s.pos
	s.enter("idle")
	if kind != "":
		Kinds.make(s, kind)
	return s


# --------------------------------------------------------------------------
func _crowd() -> void:
	for n in [1, 2, 3]:
		seen.clear()
		var w := World.fresh(n)
		var kinds := {}
		var spread := {}
		for q in w.crowd:
			kinds[q.kind] = int(kinds.get(q.kind, 0)) + 1
			spread[Vector2i(q.pos / 480.0)] = true
		_check(w.crowd.size() >= 200 and kinds.size() >= 9, "seed %d: a full campus, and not only students" % n, "%d people, %d squares of 30 cells, %s" % [w.crowd.size(), spread.size(), kinds])
		_check(w.crowd.all(func(q: Passer) -> bool: return q.kind != "child" or (w.passer(q.kin) != null and w.passer(q.kin).pos.distance_to(q.pos) < 90.0)), "seed %d: every child has somebody" % n)
		var ids := {}
		for q in w.crowd:
			ids[q.id] = true
		_check(ids.size() == w.crowd.size(), "seed %d: no two of them share a name" % n)
		_run(w, 20.0)
		w.flags.tested = true
		w.flags.closing = true
		w.flags.strange = true
		w.flags.strange_t = 0.0
		w.flags.place = "a"
		w.player.pos = w.anchor("clinic_flee")
		var before := w.sick.size()
		Cuts.start(w, "gate")
		var fair := {}
		var gone := 0
		var close := 0                 # taken away while the player could see it, and not at a way out
		var last := {}
		var most := 0
		for i in 60 * 110:
			w.player.hp = 3
			w.tick(Orders.new())
			for e: Dictionary in w.events:
				seen[e.e] = int(seen.get(e.e, 0)) + 1
				if e.e == "visitor_left" and w.phase != "day" and (e.pos as Vector2).distance_to(w.player.pos) < 200.0:
					close += 1
			w.events.clear()
			if i % 60 == 0:
				most = maxi(most, w.sick.filter(func(s: Sick) -> bool: return s.delay <= 0.0 and s.group != "street" and s.pos.x < 1408.0 and s.pos.y < 752.0).size() if w.phase == "siren" else 0)
		fair = w.flags.fair
		var here := w.crowd.filter(func(q: Passer) -> bool: return not q.gone and q.role == "").size()
		var sum: int = fair.out + fair.turned + fair.down + here
		_check(absi(sum - int(fair.all)) <= 3, "seed %d: everybody is accounted for" % n, "%d came, %d got out, %d turned, %d lie there, %d still about" % [fair.all, fair.out, fair.turned, fair.down, here])
		_check(int(fair.turned) >= 4 and w.lying.size() >= 3, "seed %d: some got up again, some did not" % n, "%d, %d" % [fair.turned, w.lying.size()])
		var quad := w.lying.filter(func(q: Passer) -> bool: return Visitors.in_quad(q.pos)).size()
		_check(quad >= 1, "seed %d: somebody still lies near the classroom" % n, str(quad))
		var back := World.from_dict(w.to_dict())
		_check(w.lying.all(func(q: Passer) -> bool: return q._prev == q.pos) and back.lying.size() == w.lying.size() and (back.lying + back.fallen).all(func(b: Body) -> bool: return b._prev == b.pos),
				"seed %d: the picture finds those who lie there, also after loading" % n, "%d lying, %d fallen" % [w.lying.size(), w.fallen.size()])
		_check(close == 0, "seed %d: nobody disappears before the player's eyes" % n, str(close))
		_check(w.crowd.all(func(q: Passer) -> bool: return not q.mode in ["flee", "leave"] or q.t < 90.0), "seed %d: nobody is stuck running" % n)
		_check(w.lying.all(func(q: Passer) -> bool: return q.kind != "child") and w.sick.all(func(s: Sick) -> bool: return not s.look in [10, 11]), "seed %d: no child is among them" % n)
		_check(int(seen.get("fire_start", 0)) >= 2 and int(seen.get("car_alarm", 0)) >= 2 and seen.has("crash") and seen.has("bell") and int(seen.get("scream", 0)) > 20, "seed %d: it is loud" % n, "%d screams, %d fires, %d alarms" % [seen.get("scream", 0), seen.get("fire_start", 0), seen.get("car_alarm", 0) / 2])
		_check(most <= Outbreak.INSIDE + 3, "seed %d: the old quad does not fill up before it is dark" % n, "%d inside, %d before the gate" % [most, before])


func _cars() -> void:
	var w := Scenes.night(1, "a", false, 0.0)
	var car: Dictionary = {}
	for q: Dictionary in w.campus.data.cars:          # one that can be walked up to
		var at := Vector2(q.x, float(q.y) + 9.0)
		if w.fits(at, 5.0) and w.nav.reaches(w.nav.walk, w.anchor("gate_man"), at):
			car = q
			break
	_check(not car.is_empty(), "there are parked cars one can get to", "%d" % w.campus.data.cars.size())
	_open(w, Vector2(car.x, float(car.y) + 9.0))
	var off := Vector2.ZERO
	for k in 32:
		var at := w.player.pos + Vector2.from_angle(TAU * k / 32.0) * 230.0
		if w.fits(at, 6.0) and w.sees(w.player.pos, at, false):
			off = at
	var far := _one(w, off)
	var o := Orders.new()
	w.player.face = Vector2.UP
	o.move = Vector2.UP * 0.01
	o.shove = true
	o.aim = w.player.pos + Vector2(0, -20)
	o.has_aim = true
	_run(w, 0.6, o)
	_check(w.flags.get("alarms", {}).has(car.id), "a shove sets the alarm off", str(w.flags.get("alarms", {})))
	var was := far.pos.distance_to(Vector2(car.x, car.y))
	_open_only_player(w)
	_run(w, 14.0)
	print("      ", far.mode, " heat ", far.heat, " goal ", far.goal / 16.0, " at ", far.pos / 16.0)
	_check(far.pos.distance_to(Vector2(car.x, car.y)) < was * 0.6, "and one of them comes to look", "%.0f -> %.0f px" % [was, far.pos.distance_to(Vector2(car.x, car.y))])
	_run(w, 9.0)
	_check(not w.flags.has("alarms"), "it stops after twenty seconds")
	seen.clear()
	for i in 4:
		w.flags.erase("alarms")
		Cars.set_off(w, car)
	_run(w, 0.1)
	_check(seen.has("car_dead"), "and not for ever: the battery is flat after three times")
	# a thrown can
	var other: Dictionary = w.campus.data.cars[w.campus.data.cars.size() - 1] if w.campus.data.cars[-1].id != car.id else w.campus.data.cars[0]
	w.flags.erase("alarms")
	_check(Cars.bump(w, Vector2(other.x, float(other.y) + 6.0), 14.0), "a can on the bonnet does it as well")


func _open_only_player(w: World) -> void:
	w.player.pos = w.campus.open_near(w.player.pos + Vector2(-190, 0))
	w._after_load()


func _fire() -> void:
	var w := Scenes.night(2, "a", false, 0.0)
	w.rain = 0.0
	var id: String = w.campus.data.burn[0].id
	var q := Fires.can(w, id)
	_open(w, Vector2(q.x, float(q.y) + 60.0))
	_check(Fires.light(w, id) and not Fires.light(w, id), "a stall catches fire once", id)
	var f := w.fires[0]
	_run(w, 16.0)
	_check(f.size > 0.7, "and grows", "%.2f" % f.size)
	var s := _one(w, Vector2(q.x, float(q.y) + 26.0))
	var kills := int(w.flags.get("kills", 0))
	s.pos = Vector2(q.x, float(q.y) + 5.0)
	_run(w, 0.3)
	_check(s.mode == "ablaze", "whoever walks into it burns", s.mode)
	_run(w, 7.0)
	_check(s.hp <= 0.0 and int(w.flags.get("kills", 0)) == kills, "and falls, without anybody being proud of it", "%.1f hp, mode %s" % [s.hp, s.mode])
	w.player.pos = Vector2(q.x, float(q.y) + 9.0)
	w.player.hp = 3
	w.player.iframe = 0.0
	_run(w, 0.2)
	_check(w.player.hp == 2 and seen.has("burn"), "it burns the player too", "hp %d" % w.player.hp)
	w.player.pos = w.campus.open_near(Vector2(q.x, float(q.y) + 80.0))
	w.phase_t = 400.0
	_run(w, 100.0)
	_check(w.fires.is_empty() and w.is_set("burnt_" + id), "the rain takes it down", "%d left, %s" % [w.fires.size(), seen.get("fire_out", 0)])


func _spray() -> void:
	var w := Scenes.night(1, "a", false, 0.0)
	_check(w.campus.data.ext.size() >= 4, "there are extinguishers", str(w.campus.data.ext.size()))
	var box: Dictionary = w.campus.data.ext[0]
	_open(w, Vector2(box.x, float(box.y) + 14.0))
	w.player.face = Vector2.UP
	var list := Reach.list(w).filter(func(q: Dictionary) -> bool: return q.tap == "ext")
	_check(list.size() == 1, "the red box can be opened", str(list.size()))
	Verbs.run(w, "ext", list[0])
	var th := Act.armed(w)
	_check(th != null and th.kind == "ext" and th.charge == 1.0, "and what is in it is in the hand", str(w.player.gear))
	_check(Reach.list(w).filter(func(q: Dictionary) -> bool: return q.tap == "ext").is_empty(), "only once")
	# in their faces
	_open(w, w.anchor("bus_exit") if w.campus.anchors.has("bus_exit") else w.player.pos)
	w.player.gear.weapon = th.id
	var p := w.player
	var s := _one(w, p.pos + Vector2(44, 0))
	s.tgt = "player"
	s.seen = p.pos
	s.goal = p.pos
	s.enter("chase")
	var o := Orders.new()
	o.spray = true
	o.has_aim = true
	o.aim = p.pos + Vector2(60, 0)
	_run(w, 1.0, o)
	_check(s.mode == "dazed" and s.blind > 2.0 and p.hp == 3, "powder in the face stops one of them", "%s, blind %.1f s" % [s.mode, s.blind])
	var from := s.pos
	o.spray = false
	_run(w, 1.5, o)
	_check(s.mode == "dazed" and s.pos.distance_to(from) < 30.0, "and it stands there", "%.0f px" % s.pos.distance_to(from))
	o.spray = true
	var t := _run(w, 12.0, o, func() -> bool: return th.charge <= 0.0)
	_check(t > 5.0 and t < 8.0 and seen.has("spray_empty"), "eight seconds in one", "%.1f s after the first" % t)
	_open(w, p.pos)
	w.player.gear.weapon = th.id
	var k := _one(w, p.pos + Vector2(20, 0))
	k.face = Vector2.RIGHT
	var hp := k.hp
	o = Orders.new()
	o.strike = true
	o.has_aim = true
	o.aim = k.pos
	_run(w, 0.8, o)
	_check(k.hp < hp, "empty, it still hits hard", "%.1f -> %.1f" % [hp, k.hp])
	# and a fire
	th.charge = 1.0
	var id: String = w.campus.data.burn[0].id
	var q := Fires.can(w, id)
	_open(w, Vector2(q.x, float(q.y) + 40.0))
	w.player.gear.weapon = th.id
	w.rain = 0.0
	Fires.light(w, id)
	w.fires[0].size = 0.9
	o = Orders.new()
	o.spray = true
	o.has_aim = true
	o.aim = Vector2(q.x, q.y)
	t = _run(w, 8.0, o, func() -> bool: return w.fires.is_empty())
	_check(w.fires.is_empty() and seen.has("fire_out:ext"), "it puts a stall out", "%.1f s, %.0f %% left in it" % [t, th.charge * 100.0])


func _kinds() -> void:
	# a straight run over open ground
	for kind: String in ["", "runner", "breaker"]:
		var w := Scenes.night(1, "a", false, 0.0)
		_open(w, Vector2(60, 88) * 16.0)
		var p := w.player
		p.stamina = 1e6
		var s := _one(w, p.pos + Vector2(-90, 0), kind)
		s.tgt = "player"
		s.seen = p.pos
		s.goal = p.pos
		s.face = Vector2.RIGHT
		s.enter("chase")
		if kind == "runner":
			Kinds.set_off(w, s)
		var o := Orders.new()
		o.move = Vector2.RIGHT
		o.run = true
		var least := 1e9
		for i in 60 * 7:
			p.stamina = 100.0
			w.tick(o)
			least = minf(least, s.pos.distance_to(p.pos))
			w.events.clear()
		var left := s.pos.distance_to(p.pos)
		if kind == "runner":
			_check(least < 60.0 and left > least + 60.0 and p.hp >= 2, "a runner gains on somebody who runs, and then it is out of breath", "nearest %.0f px, after 7 s %.0f px" % [least, left])
		else:
			_check(left > 170.0, "%s does not keep up with a run" % (kind if kind != "" else "an ordinary one"), "%.0f px" % left)
	# doors
	var took := {}
	for kind: String in ["", "breaker"]:
		var w := Scenes.night(1, "a", false, 0.0)
		_open(w, w.anchor("base_center"))
		var d: Door = w.doors.base_s
		d.open = false
		d.slide = 0.0
		d.latched = false
		(w.doors.base_e as Door).open = false
		(w.doors.base_e as Door).slide = 0.0
		w._dirty = true
		w._after_load()
		var s := _one(w, d._mid + Vector2(0, 26), kind)
		for i in 60 * 40:
			w.player.hp = 3
			if i % 90 == 0:
				w.noise(w.player.pos, 24.0, "shout", "player")
			w.tick(Orders.new())
			w.events.clear()
			if d.hp < 60.0:
				took[kind] = i / 60.0
				break
	_check(took.has("breaker") and (not took.has("") or took[""] > 1.8 * float(took.breaker)), "a breaker is through a door much sooner", str(took))
	# the scream
	var w := Scenes.night(1, "a", false, 0.0)
	_open(w, Vector2(60, 88) * 16.0)
	w.phase_t = 60.0          # past the first seconds of the dark, when they see little of the player
	var s := _one(w, w.player.pos + Vector2(70, 0), "wailer")
	s.face = Vector2.LEFT
	var more: Array[Sick] = []
	for i in 4:
		more.append(_one(w, w.player.pos + Vector2(230 + 14 * i, 130)))
	var was := more.map(func(k: Sick) -> float: return k.pos.distance_to(s.pos))
	seen.clear()
	_run(w, 5.0)
	var came := 0
	for i in more.size():
		came += int(more[i].pos.distance_to(s.pos) < float(was[i]) - 40.0 or more[i].tgt != "")
	_check(seen.has("wail") and came >= 3, "a wailer calls the others", "%d of 4 come, %s" % [came, seen.get("wail", 0)])
	# when they turn up
	var early := Scenes.night(1, "a", false, 5.0)
	_check(early.sick.all(func(k: Sick) -> bool: return k.kind == ""), "none of them in the first night")
	var d2 := Scenes.dawn(1)
	_check(d2.day == 2 and d2.sick.filter(func(k: Sick) -> bool: return k.kind == "runner").size() == 1, "one runner on the second day", str(d2.sick.map(func(k: Sick) -> String: return k.kind).filter(func(k: String) -> bool: return k != "")))


func _baby() -> void:
	var w := Scenes.night(1, "a", false, 1.0)
	_check(Baby.state(w) == "wait" and w.things.has("pram") and w.passer("suit") != null, "the pram stands there when the lights go out", Baby.state(w))
	var at := w.anchor("pram")
	_open(w, w.campus.open_near(at + Vector2(150, 30)))
	var many: Array[Sick] = []
	for i in 6:
		many.append(_one(w, at + Vector2(260 + 20 * (i % 3), -20 + 26 * (i / 3))))
	w.phase_t = 40.0
	w.player.pos = w.campus.open_near(at + Vector2(-60, 150))
	var t := _run(w, 30.0, null, func() -> bool: return Baby.state(w) == "cry")
	_check(t < 29.0, "it begins to cry", "%.1f s" % t)
	w.player.pos = w.anchor("base_center")
	w._after_load()
	t = _run(w, 60.0, null, func() -> bool: return Baby.state(w) == "gone")
	var near := many.filter(func(s: Sick) -> bool: return s.pos.distance_to(at) < 90.0).size()
	_check(near >= 4 and seen.has("baby_gone"), "all of them go there, and then it is quiet", "%d of 6 within 90 px, after %.0f s" % [near, t])
	_check(not (w.lying.any(func(q: Passer) -> bool: return q.kind == "child")), "nobody is shown what happened")
	# or somebody goes and gets it
	w = Scenes.night(1, "a", false, 1.0)
	_open(w, at + Vector2(0, 14))
	var offer := Reach.list(w).filter(func(q: Dictionary) -> bool: return q.tap == "baby_take")
	_check(offer.size() == 1, "it can be picked up")
	var o := Orders.new()
	o.use = true
	Verbs.run(w, "baby_take", offer[0])
	_run(w, 1.4, o)
	_check(w.player.cradle and Baby.state(w) == "held", "and is in the arms", w.player.busy)
	seen.clear()
	o = Orders.new()
	o.strike = true
	o.shove = true
	_run(w, 0.3, o)
	_check(not seen.has("swing") and not seen.has("shove"), "no fighting with a child in the arms")
	var a: float = w.flags.baby.hush
	o = Orders.new()
	o.move = Vector2.LEFT
	o.sneak = true
	_run(w, 6.0, o)
	var b: float = w.flags.baby.hush
	seen.clear()
	w.player.stamina = 1000.0
	for i in 60 * 5:
		o.move = Vector2.RIGHT if (i / 60) % 2 == 0 else Vector2.LEFT
		o.sneak = false
		o.run = true
		w.player.stamina = 100.0
		w.tick(o)
		for e: Dictionary in w.events:
			seen[e.e] = 1
		w.events.clear()
	_check(b > a and float(w.flags.baby.hush) < b - 0.4 and seen.has("baby_cry"), "slow steps calm it, running makes it cry", "%.2f, %.2f, %.2f" % [a, b, w.flags.baby.hush])
	w.player.pos = w.campus.open_near(w.anchor("baby_bed") + Vector2(0, 14))
	w._after_load()
	offer = Reach.list(w).filter(func(q: Dictionary) -> bool: return q.tap == "baby_lay")
	_check(offer.size() == 1, "there is a place for it in the classroom")
	if not offer.is_empty():
		Verbs.run(w, "baby_lay", offer[0])
	_check(Baby.state(w) == "home" and not w.player.cradle, "and there it stays", Baby.state(w))


func _suit() -> void:
	for choice: String in ["open", "blocked", "no", "later", "wave"]:
		var w := Scenes.dawn(1)
		seen.clear()
		w.flags.suit_met = true
		w.flags.suit_off = true
		Setup._thing(w, "t_bread", "bread", w.anchor("stash")).at = "stash"
		var cloth := Setup._thing(w, "t_cloth", "cloth", w.anchor("stash"))
		cloth.at = "stash"
		cloth.n = 4
		var had: Dictionary = Items.stashed(w).duplicate()
		for id: String in ["base_e", "base_s"]:
			w.doors[id].open = false
			w.doors[id].slide = 0.0
		w.player.pos = w.anchor("base_center")
		for i in range(w.crowd.size() - 1, -1, -1):
			if w.crowd[i].id == "suit":
				w.crowd.remove_at(i)
		w.phase = "night"
		w.phase_t = 0.0
		w.day = 2
		for s in w.sick:
			s.delay = 1e6
		w._after_load()
		_run(w, 14.0)
		_check(w.passer("suit") != null and w.is_set("suit_came") and int(seen.get("knocking", 0)) >= 1, "%s: he knocks on the second night" % choice, str(w.flags.get("dialog", "")))
		var q := w.passer("suit")
		var d: Door = w.doors.base_s
		_check(q != null and Campus.circle_rect(q.pos, q.r, d._rect.grow(1.0)) == Vector2.ZERO, "%s: he does not stand in the door" % choice)
		if choice == "blocked":
			var k := 0
			for th: Thing in w.things.values():
				if th.kind == "table" and k < 2:
					th.pos = d._mid + Vector2(-20 + 40 * k, -20)
					th.at = ""
					k += 1
			w._after_load()
		Baby.picked(w, "open" if choice in ["open", "blocked"] else "no")
		w.flags.erase("dialog")
		_run(w, 16.0)
		if choice == "blocked":
			_check(w.campus.in_zone(q.pos, "base") and not d.open and d.slide < 0.1, "tables behind the door: he gets in, and it is shut again", "%s open %s" % [q.pos / 16.0, d.open])
		elif choice == "later":
			w.player.pos = d._mid + Vector2(0, -20)
			d.latched = false
			Gear.swing(w, d, true, false, "player")
			_run(w, 16.0)
			_check(w.is_set("suit_in") and not w.is_set("suit_no") and w.campus.in_zone(q.pos, "base") and not d.open, "later: opening the door lets him in after all", "%s in %s" % [q.pos / 16.0, w.is_set("suit_in")])
		elif choice == "wave":
			w.flags.wave_n = 1
			w.flags.wave_on = false
			_run(w, 6.0)
			_check(w.passer("suit") == null or q.pos.distance_to(d._mid) > 60.0, "after the first group he does not wait any longer", str(q.pos / 16.0))
		elif choice == "open":
			_check(q != null and w.campus.in_zone(q.pos, "base") and not (w.doors.base_s as Door).open, "open: he sits inside and the door is shut again", str(q.pos / 16.0) if q != null else "")
			Baby.morning(w)
			var now := Items.stashed(w)
			_check(int(now.get("cloth", 0)) == int(had.get("cloth", 0)) - ceili(int(had.get("cloth", 0)) / 2.0) and w.passer("suit") == null and int(w.flags.suit_took) > 0, "open: in the morning he is gone, and half the cloth", "%s -> %s" % [had, now])
		else:
			_check(q != null and not (w.doors.base_s as Door).open and int(seen.get("knocking", 0)) >= 2, "no: he goes on knocking", str(seen.get("knocking", 0)))
			var s := _one(w, q.pos + Vector2(40, 26))
			s.heat = 0.0
			_run(w, 12.0)
			_check(w.passer("suit") == null or w.passer("suit").mode in ["hit", "down"] , "no: until somebody else hears it", str(w.passer("suit").mode) if w.passer("suit") != null else "gone")
			_run(w, 24.0)
			_check(w.sick.any(func(k: Sick) -> bool: return k.role == "suit"), "no: and then he is one of them")


func _saves() -> void:
	## In the middle of everything: written, read, written again.
	var w := World.fresh(2)
	w.flags.tested = true
	w.flags.place = "a"
	w.flags.strange = true
	w.flags.strange_t = 0.0
	w.player.pos = w.anchor("clinic_flee")
	Cuts.start(w, "gate")
	for when: float in [14.0, 40.0, 70.0]:
		while w.time < when:
			w.player.hp = 3
			w.tick(Orders.new())
		w.events.clear()
		var text := var_to_str(w.to_dict())
		Saves.write("quick", w)
		var copy: World = Saves.read("quick").world
		var d := _diff(w.to_dict(), copy.to_dict(), "world")
		_check(d == "", "at %.0f s a save says the same after loading" % when, "%d kB, %d people, %d fires, %d lying  %s" % [text.length() / 1024, w.crowd.size(), w.fires.size(), w.lying.size(), d.left(300)])
		var off := ""
		for i in 60 * 6:
			w.player.hp = 3
			copy.player.hp = 3
			w.tick(Orders.new())
			copy.tick(Orders.new())
			if off == "" and i % 5 == 0:
				off = _diff(w.player.pos, copy.player.pos, "player")
		_check(w.player.pos == copy.player.pos and w.sick.size() == copy.sick.size() and w.sick[0].pos.distance_to(copy.sick[0].pos) < 0.01, "and goes on the same way", off.left(300))


func _diff(a: Variant, b: Variant, at: String) -> String:
	## First difference as "path: a != b", or "".
	if typeof(a) != typeof(b):
		return "%s: %s(%s) != %s(%s)" % [at, a, type_string(typeof(a)), b, type_string(typeof(b))]
	if a is Dictionary:
		if a.keys() != b.keys():
			return "%s keys: %s != %s" % [at, a.keys(), b.keys()]
		for k: Variant in a:
			var d := _diff(a[k], b[k], "%s.%s" % [at, k])
			if d != "":
				return d
	elif a is Array:
		if a.size() != b.size():
			return "%s size: %d != %d" % [at, a.size(), b.size()]
		for i in a.size():
			var d := _diff(a[i], b[i], "%s[%d]" % [at, i])
			if d != "":
				return d
	elif a != b:
		return "%s: %s != %s" % [at, var_to_str(a), var_to_str(b)]
	return ""
