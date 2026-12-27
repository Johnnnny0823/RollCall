extends SceneTree
## The people with a name: an afternoon with the four, the ten rules, and who comes back to the classroom.

var w: World
var o := Orders.new()
var bad := 0
var talks: Array[String] = []
var said: Array[String] = []


func _init() -> void:
	_afternoon()
	for k in [3, 7, 11]:
		_fan(k)
	_lost()
	_friends()
	_name("told")
	_name("kept")
	_dusk()
	print("sim_pals: %d failed" % bad)
	quit(1 if bad else 0)


func _afternoon() -> void:
	w = World.fresh(5)
	run(1.0)
	ok(not Pals.afternoon(w, "cen"), "first comes what there is to do")
	run(0.6)
	var got := {"cen": "tape", "you": "bandage", "man": "bread"}
	for id: String in ["cen", "you", "man", "yang"]:
		if not w.mates.has(id):
			ok(false, "nobody called " + id)
			continue
		Story.talk(w, id)
		run(0.1)
		ok(talks.back() == "day_" + id and Talks.choices("day_" + id).size() == 2, "%s has something to show" % id)
		o.choose = "day:%s_a" % id
		run(0.1)
		ok("day_%s_a" % id in talks and w.noted("day_" + id), "and it goes on from the answer: %s" % str(talks))
		if got.has(id):
			ok(Items.have(w, got[id]) >= 1, "with %s to take along" % got[id])
		Story.talk(w, id)
		run(0.1)
		ok(talks.back() != "day_" + id, "only once")
	ok(w.is_set("signed"), "the sign for somebody behind you")
	var q := w.passer("f_jiahao")
	ok(q != null, "he stands at the festival")
	Friends.meet(w, "f_jiahao")
	run(0.1)
	ok(talks.back() == "fair_jiahao" and Talks.choices("fair_jiahao").size() == 2, "he asks what his name means")
	o.choose = "jiahao:tell"
	run(0.1)
	ok(w.flags.get("jiahao", "") == "told" and talks.back() == "jiahao_told", "and is told")
	Friends.meet(w, "f_jiahao")
	run(0.1)
	ok(talks.back() == "fair_jiahao_t", "which stays with him")
	o.choose = "jiahao:keep"
	run(0.1)
	ok(w.flags.jiahao == "told", "and cannot be taken back")


func _panic(seed_number: int, at: Vector2) -> void:
	w = World.fresh(seed_number)
	run(0.5)
	talks.clear()
	said.clear()
	_put(at)
	var gate: Door = w.doors.gate          # what the scene at the gate leaves behind
	gate.latched = false
	gate.open = true
	gate.slide = 1.0
	w._dirty = true
	Outbreak.panic(w)


func _fan(seed_number: int) -> void:
	_panic(seed_number, Vector2(66.0, 20.0) * 16.0)
	var q := w.passer("f_manga")
	ok(q != null and w.flags.get("fan", "") == "call", "seed %d: the one with the rules looks for company" % seed_number)
	var t := 0.0
	var far := 0.0
	var hp := w.player.hp
	while w.flags.get("fan", "") != "dead" and t < 40.0:
		run(0.1)
		t += 0.1
		w.player.hp = hp
		far = q.pos.distance_to(w.player.pos)
		if OS.get_environment("FAN") != "" and int(t * 10) % 10 == 0:
			var h := Cuts.infected(w, "fan")
			print("   %.1f %s he %s, it %s" % [t, w.flags.fan, str((q.pos / 16.0).snapped(Vector2(0.1, 0.1))), "-" if h == null else str((h.pos / 16.0).snapped(Vector2(0.1, 0.1))) + h.mode + h.group])
	var th: Thing = w.things.get("notes")
	ok(w.flags.fan == "dead" and th != null and t < 12.0 and far < 230.0, "  after %.1f s it is over, %.0f px from the player" % [t, far])
	ok("fan_rule1" in said and "fan_rule4" in said, "  rule one and rule four are the last things he says")
	ok(w.noted("fan_dead") or w.noted("fan_heard"), "  and the player was there: %s" % ("saw it" if w.noted("fan_dead") else "heard it"))
	ok(w.sick.filter(func(s: Sick) -> bool: return s.tag == "fan").is_empty(), "  whoever it was is one of many again")
	run(20.0)
	w.player.hp = hp
	ok(w.passer("f_manga") == null and w.lying.any(func(b: Passer) -> bool: return b.who == "manga"), "  he stays where he fell")
	if th == null:
		return
	_put(th.pos + Vector2(6, 4))
	run(0.2)
	ok(_find("notes").get("tap", "") == "notes", "  the notebook can be picked up")
	Pals.book(w, "notes")
	ok(w.is_set("rules") and w.noted("fan_book") and _find("notes").is_empty(), "  and read")
	var e := World.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	ok(e.is_set("rules"), "  saved with it")


func _lost() -> void:
	## The player far away in another building: it happens all the same, and nobody writes down what nobody saw.
	_panic(9, Vector2(171.0, 101.0) * 16.0)
	run(34.0)
	ok(w.flags.fan == "dead" and w.things.has("notes") and not w.noted("fan_dead"), "without the player nobody saw it, but the notebook lies there")


func _second(seed_number: int) -> void:
	w = Scenes.dawn(seed_number, ["cen", "you", "man"], "a")
	w.day = 1
	w.flags.friends = true
	Days.morning(w)
	w.phase = "dawn"
	w.phase_t = 0.0
	w.flags.rolled = true
	w.flags.ate = true
	talks.clear()
	said.clear()


func _friends() -> void:
	_second(4)
	w.sick.clear()                   # what is between them is the player's own problem
	for who: String in Pals.AT:
		var q := w.passer("pal_" + who)
		ok(q != null, "%s is somewhere: %s %s" % [who, w.campus.zone_id(q.pos), str((q.pos / 16.0).snapped(Vector2(0.1, 0.1)))])
		_put(q.pos + Vector2(14, 8))
		run(0.2)
		ok(_find("p_pal_" + who).get("tap", "") == "pal", "  within reach")
		Pals.meet(w, "pal_" + who)
		run(0.1)
		ok(talks.back().begins_with("found_" + who) and w.noted("pal_met_" + who), "  and glad about it")
		Pals.meet(w, "pal_" + who)
		run(0.1)
		ok(talks.back() == "again_" + who, "  the second time shorter")
	ok(Items.have(w, "bandage") >= 1 and Items.have(w, "bread") >= 2 and Items.have(w, "pick") >= 2, "three of them give something away")
	w.note("pals_where")
	var row := Days.plans(w).filter(func(r: Array) -> bool: return r[0] == "plan:pals")
	ok(row.size() == 1 and row[0][3] and row[0][4] == "fitness", "a line about it on the board")
	o.choose = "plan:pals"
	run(0.1)
	ok(Story.goal(w) == "pals" and UiFacts.goal_zone(w) == "fitness", "which can be chosen")
	var before := Days.waves(w).map(func(r: Array) -> int: return r[1])
	for who: String in ["huang", "qian"]:
		_bring(who)
		if who == "huang":
			ok(Story.goal(w) == "pals_qian" and UiFacts.goal_zone(w) == "t301", "with one of them home the other one is the goal: %s" % Story.goal(w))
	ok(w.flags.plan == "" and w.noted("plan_pals_2"), "the line is done")
	var after := Days.waves(w).map(func(r: Array) -> int: return r[1])
	ok(after[0] == before[0] - Pals.DRAWN, "the drums lead some of each pack astray: %s instead of %s" % [str(after), str(before)])
	run(8.0)
	ok(w.passer("pal_huang").anim == "sit" and w.passer("pal_qian").anim == "sit", "they sit down")
	var e := World.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	ok(Pals.at_home(e, "huang") and Pals.at_home(e, "qian"), "saved with them")
	_put(w.anchor("bedroll"))
	w.doors.base_e.open = false
	w.doors.base_s.open = false
	Days.nightfall(w)
	run(8.0)
	ok(Pals.holding(w, "base_e") and not Pals.holding(w, "base_s"), "at night one of them holds the front door")
	run(40.0)
	ok("qian_drum" in said, "and the other one plays")
	Days.morning(w)
	ok(Pals.at_home(w, "huang") and Pals.at_home(w, "qian") and w.passer("pal_su") != null, "all of them are still there in the morning")


func _bring(who: String) -> void:
	## Out of hiding, one bite on the way, and home.
	var q := w.passer("pal_" + who)
	_put(q.pos + Vector2(14, 8))
	w.sick.clear()
	o.choose = "pal:" + who
	run(0.2)
	ok(Pals.state(w, who) == "come" and q.mode == "tag", "%s comes along" % who)
	var s := Setup._sick(w, "lane", w.campus.open_near(q.pos + Vector2(20, 0)))
	Visitors.caught(w, q, s)
	ok(q.mode == "tag" and s.mode == "stagger", "  the first bite only gets the sleeve")
	w.sick.clear()
	Pals.meet(w, q.id)
	ok(Pals.state(w, who) == "wait" and q.mode == "act", "  waits when asked to")
	Pals.meet(w, q.id)
	var ways := 0
	while w.campus.region_of(w.player.pos) != 0 and ways < 4:       # down the stairs, a floor at a time
		var r := w.campus.region_of(w.player.pos)
		_put(w.campus.way(r, 0))
		var t0 := 0.0
		while w.campus.region_of(q.pos) == r and q.pos.distance_to(w.player.pos) > 40.0 and t0 < 30.0:
			run(0.5)
			t0 += 0.5
		w.hop(w.player)
		ways += 1
	_put(Vector2(12.0, 8.0) * 16.0)
	var t := 0.0
	while Pals.state(w, who) == "come" and t < 200.0:
		run(1.0)
		t += 1.0
	ok(Pals.at_home(w, who), "  and is in the classroom after %.0f s, %d stairs" % [t, ways])


func _name(how: String) -> void:
	_second(6)
	w.flags.jiahao = how
	var q := w.passer("pal_jiahao")
	_put(q.pos + Vector2(14, 8))
	print("      nearest of them: %.0f px" % w.sick.reduce(func(m: float, s: Sick) -> float: return minf(m, s.pos.distance_to(q.pos)), 1e9))
	w.sick.clear()                     # with one of them near he would only whisper
	Pals.meet(w, "pal_jiahao")
	run(0.1)
	ok(talks.back() == ("found_jiahao_t" if how == "told" else "found_jiahao"), "%s: he is found in front of a mirror" % how)
	_bring("jiahao")
	Pals.meet(w, "pal_jiahao")
	run(0.1)
	ok(talks.back() == ("home_jiahao_t" if how == "told" else "home_jiahao_k"), "%s: and says so by day" % how)
	_put(w.anchor("bedroll"))
	w.doors.base_e.open = false
	w.doors.base_s.open = false
	Days.nightfall(w)
	run(8.0)
	ok(Pals.holding(w, "base_e") == (how == "told"), "%s: %s" % [how, "he leans on the door without a word" if how == "told" else "he stands about"])
	var d: Door = w.doors.base_e
	d.hp = 3.0
	d.plank = 0.0
	for i in 4:
		var s := Setup._sick(w, "wave", w.campus.open_near(d._mid + Vector2(24 + 6 * i, 0)))
		s.enter("bang")
		s.door = "base_e"
	Gear.door_hit(w, d, 200.0, true)
	ok(not d.broken and d.hp > d._hp_max * 0.35 and w.is_set("stood"), "%s: the door does not give way" % how)
	ok(w.sick.filter(func(s: Sick) -> bool: return s.mode == "stagger").size() >= 4, "%s: and they fall back" % how)
	run(4.0)
	ok(("jiahao_hold" if how == "told" else "jiahao_shine") in said and w.noted("jiahao_stood" if how == "told" else "jiahao_shone"), "%s: that was his moment" % how)
	d.hp = 3.0
	Gear.door_hit(w, d, 200.0, true)
	ok(d.broken, "%s: but only one" % how)


func _dusk() -> void:
	_second(8)
	_put(w.anchor("bedroll"))
	w.doors.base_e.open = false
	w.doors.base_s.open = false
	w.sick.clear()
	w.clock = Days.DUSK + 1.0
	run(33.0)
	ok(Pals.at_home(w, "jiahao") or Pals.state(w, "jiahao") == "way", "nobody fetched him: on his own he comes at dusk, now %s" % Pals.state(w, "jiahao"))
	run(30.0)
	ok(Pals.at_home(w, "jiahao") and not w.doors.base_e.open and not w.doors.base_s.open, "and shuts the door behind him: %s" % Pals.state(w, "jiahao"))
	_second(8)
	var q := w.passer("pal_huang")
	_put(q.pos + Vector2(14, 8))
	o.choose = "pal:huang"
	run(0.2)
	var s := Setup._sick(w, "lane", w.campus.open_near(q.pos + Vector2(20, 0)))
	Visitors.caught(w, q, s)
	w.time += Pals.NERVE + 1.0
	for i in 3:
		ok(Pals.state(w, "huang") == "come", "bite number %d after a fright long forgotten" % (i + 1))
		Visitors.caught(w, q, s)
		w.time += 5.0
	ok(Pals.state(w, "huang") == "lost" and q.mode != "hit", "the third one makes him run")
	run(5.0)
	Days.morning(w)
	ok(Pals.state(w, "huang") == "" and w.passer("pal_huang") != null, "and is back in his place the next morning")
	w = World.from_dict(JSON.parse_string(JSON.stringify(Scenes.dawn(4, ["cen"], "a").to_dict())))
	w.day = 2
	w.flags.friends = true
	w.flags.rolled = true
	run(0.2)
	ok(w.passer("pal_huang") != null, "a day saved by an older version gets them too")


func _find(id: String) -> Dictionary:
	for q in Reach.list(w):
		if q.id == id:
			return q
	return {}


func _put(at: Vector2) -> void:
	w.player.pos = w.campus.open_near(at)
	w.player._prev = w.player.pos
	w.player.vel = Vector2.ZERO


func ok(yes: bool, text: String) -> void:
	print(("ok    " if yes else "FAIL  ") + text)
	bad += 0 if yes else 1


func run(sec: float) -> void:
	for i in maxi(1, int(sec * 60)):
		w.tick(o)
		o.clear_edges()
		o.choose = ""
		for e in w.events:
			if e.e == "dialog":
				talks.append(e.id)
			elif e.e in ["say", "mutter"]:
				said.append(e.key)
		w.events.clear()
