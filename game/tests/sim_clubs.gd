extends SceneTree
## The stalls of the clubs: what is said in the afternoon, what lies there after dark and what it does, and the two who come in the morning.

var w: World
var o := Orders.new()
var bad := 0
var talks: Array[String] = []
var cues := {}


func _init() -> void:
	_afternoon()
	_tools()
	_guests(true)
	_guests(false)
	_choices()
	print("sim_clubs: %d failed" % bad)
	quit(1 if bad else 0)


func _afternoon() -> void:
	w = World.fresh(4)
	run(2.0)
	for id: String in ["magic", "go", "chess", "dance"]:
		var q := Clubs.person(w, id)
		ok(q != null and w.fits(q.pos, 5.0), "%s stands at %s" % [id, str((q.pos / 16.0).snapped(Vector2(0.1, 0.1)))])
	ok(Clubs.person(w, "dance").anim == "dance", "they dance")
	for q: Array in [["magic", "club_magic0"], ["magic", "club_magic2"], ["dance", "club_dance"], ["chess", "club_chess0"], ["go", "club_go"], ["go", "club_go2"], ["chess", "club_chess"]]:
		Clubs.meet(w, "c_" + q[0])
		_hear()
		ok(talks.back() == q[1] and not Talks.lines(q[1]).is_empty(), "%s: %s" % q)
	o.choose = "chess:no"
	run(0.1)
	ok(w.flags.chess == "go", "nothing is promised yet")
	o.choose = "chess:tell"
	run(0.1)
	Clubs.meet(w, "c_go")
	_hear()
	ok(talks.back() == "club_peace" and w.flags.chess == "peace" and w.noted("chess_peace"), "the two are friends again")
	run(8.0)
	ok(Clubs.person(w, "go").pos.distance_to(Clubs.person(w, "chess").pos) < 40.0, "and sit down together")
	var e := World.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	ok(e.flags.chess == "peace" and Clubs.person(e, "go") != null, "saved with it")
	Outbreak.panic(w)
	run(30.0)
	ok(w.phase == "night" and w.crowd.filter(func(q: Passer) -> bool: return q.id.begins_with("c_") and not q.gone and q.mode == "act").is_empty(), "nobody goes on dancing after the sirens")
	var left := w.things.values().filter(func(t: Thing) -> bool: return t.id.begins_with("left_"))
	ok(left.size() == 4, "what they left behind: %s" % str(left.map(func(t: Thing) -> String: return "%s %s" % [t.kind, w.campus.zone_id(t.pos)])))


func _field() -> Array[Sick]:
	## Six of them on the open field, looking the other way, and nobody else near.
	w = World.fresh(4)
	Outbreak.panic(w)
	run(26.0)
	w.sick = w.sick.filter(func(s: Sick) -> bool: return s.pos.distance_to(Vector2(176, 25) * 16.0) > 900.0)
	w.crowd.assign(w.crowd.filter(func(q: Passer) -> bool: return q.pos.distance_to(Vector2(176, 25) * 16.0) > 900.0))      # or they go after those
	place(w.player, Vector2(168, 30) * 16.0)
	var out: Array[Sick] = []
	for i in 6:
		var s := Setup._sick(w, "lane", w.campus.open_near(Vector2(176 + i % 3, 29 + i / 3) * 16.0))
		s.home = s.pos
		s.delay = 0.0
		s.enter("idle")
		s.face = Vector2.RIGHT
		out.append(s)
	return out


func _have(kind: String) -> Thing:
	var th := Items.spawn(w, kind, w.player.pos)
	ok(Act.take(w, th), "%s goes into the bag" % kind)
	ok(Act.to_throw(w) == th, "and is next to be thrown")
	return th


func _throw(at: Vector2) -> void:
	o.throw = true
	o.aim = at
	o.has_aim = true
	w.tick(o)
	_hear()
	o.throw = false


func _tools() -> void:
	var them := _field()
	var th := _have("boom")
	var from := w.player.pos
	_throw(from + Vector2(-400, 0))
	run(1.0)
	ok(th.pos.distance_to(from) <= Clubs.BOOM_FAR + 1.0 and th._ring > 20.0, "the box is too heavy to go far: %.0f px, and plays" % th.pos.distance_to(from))
	run(9.0)
	var near := them.filter(func(s: Sick) -> bool: return s.pos.distance_to(th.pos) < 70.0).size()
	ok(near >= 4, "%d of 6 have come to it" % near)
	run(16.0)
	ok(not w.things.has(th.id) and w.noted("used_boom"), "then it is used up")

	them = _field()
	th = _have("mega")
	var goal := Vector2(186, 30) * 16.0
	_throw(goal)
	ok(not w.things.has(th.id) and w.player.bag.is_empty(), "one shout, and the battery is flat")
	run(6.0)
	near = them.filter(func(s: Sick) -> bool: return s.pos.distance_to(goal) < 70.0).size()
	ok(near >= 4, "%d of 6 go where the voice was" % near)
	ok(them.all(func(s: Sick) -> bool: return s.tgt != "player"), "and nobody comes to the one who called")

	them = _field()
	for s in them:
		s.pos = w.campus.open_near(w.player.pos + Vector2(46 + 8 * s.n % 3, 8 * (s.n % 3) - 8))
		s._prev = s.pos
		s.face = Vector2.LEFT
		s.tgt = "player"
		s.enter("chase")
	th = _have("flash")
	_throw(w.player.pos + Vector2(40, 0))
	run(0.5)
	var blind := them.filter(func(s: Sick) -> bool: return s.blind > 0.0).size()
	ok(blind >= 5 and not w.things.has(th.id), "%d of 6 see nothing for a moment" % blind)
	var hp := w.player.hp
	o.move = Vector2.LEFT
	o.run = true
	run(2.2)
	o.move = Vector2.ZERO
	o.run = false
	ok(w.player.hp == hp, "long enough to get away")


func _guests(friends: bool) -> void:
	w = Scenes.dawn(4, ["cen", "you", "man"], "a")
	w.day = 1
	w.flags.chess = "peace" if friends else "go"
	Days.morning(w)
	w.phase = "dawn"
	w.flags.rolled = true
	run(1.0)
	var g := Clubs.person(w, "go")
	ok(g != null and w.campus.in_zone(g.pos, "base"), "the go player is in the classroom")
	ok((Clubs.person(w, "chess") != null) == friends, "the other one only if they are friends")
	Clubs.meet(w, "c_go")
	_hear()
	ok(talks.back() == "go_plan", "first one has to know where to go")
	w.flags.planned = true
	w.flags.plan = "lab"
	var t0 := Time.get_ticks_usec()
	Clubs.meet(w, "c_go")
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	_hear()
	var way: Array = w.flags.get("way", [])
	ok(talks.back() == "go_way" and way.size() > 10, "then he draws %d points in %.1f ms" % [way.size(), ms])
	var from := (w.doors.base_e as Door)._mid
	var plain := w.nav.path(w.nav.walk, from, Vector2(way.back()[0], way.back()[1]) * 16.0)
	ok(_near(_px(way)) <= _near(plain), "past fewer of them: %d instead of %d" % [_near(_px(way)), _near(plain)])
	w.clock = Days.DUSK + 1.0
	run(3.0)
	Days.nightfall(w)
	run(12.0)
	ok(Clubs.holding(w, "base_s") == friends, "two friends hold the southern door" if friends else "alone he goes back before dark")
	if friends:
		var d: Door = w.doors.base_s
		var hp := d.hp
		Gear.door_hit(w, d, 10.0, true)
		ok(hp - d.hp < 9.0, "which takes less from it: %.1f of 10" % (hp - d.hp))
		Days.morning(w)
		ok(Clubs.person(w, "go") != null and Clubs.person(w, "chess") != null and w.flags.get("way") == null, "they are still there the next day, the line on the map is not")


func _px(way: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Array in way:
		out.append(Vector2(q[0], q[1]) * 16.0)
	return out


func _near(path: PackedVector2Array) -> int:
	var n := 0
	for s in w.sick:
		for p in path:
			if s.pos.distance_to(p) < 90.0:
				n += 1
				break
	return n


# --------------------------------------------------------------------------
func place(b: Body, at: Vector2) -> void:
	b.pos = w.campus.open_near(at)
	b._prev = b.pos
	b.vel = Vector2.ZERO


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
		if e.e == "dialog":
			talks.append(e.id)
		cues[e.e] = int(cues.get(e.e, 0)) + 1
	w.events.clear()


func _choices() -> void:
	## Something to decide at every stall, and what comes of it.
	w = World.fresh(6)
	run(2.0)
	for key: String in ["club_magic", "club_magic0", "club_dance", "club_cheer", "club_go", "club_net", "club_chess"]:
		ok(Talks.choices(key).size() == 2, "%s asks something" % key)
		for c: Array in Talks.choices(key):
			ok(String(c[1]).get_slice(":", 0) in ["club", "chess"], "%s: %s" % [key, c[1]])
	for v: String in ["card", "watch", "nogo", "quiet", "fries"]:       # saying no costs nothing
		o.choose = "club:" + v
		run(0.1)
	ok(not w.is_set("magic_pocket") and not w.is_set("dance_tip") and not w.is_set("mega_full") and not w.is_set("net_aside"), "nothing comes of a no")
	for q: Array in [["sleeve", "club_magic_yes"], ["dance", "club_danced"], ["yell", "club_yelled"], ["go", "club_played"], ["aside", "club_net_aside"]]:
		o.choose = "club:" + q[0]
		run(0.1)
		ok(talks.back() == q[1], "%s: %s" % q)
	ok(w.player.xp >= 10, "the game of go teaches something")
	Outbreak.panic(w)
	run(30.0)
	ok(w.player.bag.any(func(id: String) -> bool: return (w.things[id] as Thing).kind == "flash"), "the paper is in the pocket after dark")
	var th := _have("mega")
	Clubs.shout(w, th, w.player.pos + Vector2(100, 0))
	ok(th.id in w.player.bag, "the megaphone has power left")
	run(3.0)
	Clubs.shout(w, th, w.player.pos + Vector2(100, 0))
	ok(not th.id in w.player.bag, "for one more shout")
	th = Items.spawn(w, "boom", w.player.pos)
	Clubs.landed(w, th)
	ok(th._ring > Clubs.BOOM_T * 1.4, "the loud box plays longer: %.0f s" % th._ring)
