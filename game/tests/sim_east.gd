extends SceneTree
## The new campus: water, the bell, old boards, corn, shutters and curtains, and that the way there and back can be walked.

var w: World
var o := Orders.new()
var bad := 0
var talks: Array[String] = []
var said: Array[String] = []
var cues := {}
var loud := 0.0


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for part: String in ["water", "bell", "floors", "doors", "saves", "finds", "crowd"]:
		if only.is_empty() or part in only:
			print("-- ", part)
			call("_" + part)
	print("sim_east: %d failed" % bad)
	quit(1 if bad else 0)


func _dark(day := 1) -> void:
	## A night in which nobody is near the new campus but who is put there.
	w = World.fresh(4)
	Outbreak.panic(w)
	run(26.0)
	w.day = day
	w.crowd.clear()
	w.sick = w.sick.filter(func(s: Sick) -> bool: return s.pos.x < 300.0 * 16.0)


func _one(at: Vector2, face := Vector2.LEFT) -> Sick:
	var s := Setup._sick(w, "far", w.campus.open_near(at * 16.0))
	s.home = s.pos
	s.enter("idle")
	s.wait = 99.0
	s.face = face
	return s


func _water() -> void:
	_dark()
	var c := w.campus
	var wet := 0
	for v in c.shallow:
		wet += v
	ok(wet > 600, "%d tiles of shallow water" % wet)
	var at := Vector2.ZERO
	for y in range(4, 46):              # a stretch of ten tiles one can walk along
		for x in range(330, 440):
			var i := y * c.w + x
			var free := true
			for k in 10:
				free = free and c.shallow[i + k] == 1 and c.open_person[i + k] == 1
			if free:
				at = Vector2(x + 0.5, y + 0.5) * 16.0
				break
		if at != Vector2.ZERO:
			break
	ok(at != Vector2.ZERO, "somewhere one can wade ten tiles: %s" % str(at / 16.0))
	place(w.player, at)
	o.move = Vector2.RIGHT
	cues.clear()
	run(1.0)
	var slow := w.player.pos.x - at.x
	var up := loud
	place(w.player, Vector2(400.5, 100.5) * 16.0)
	loud = 0.0
	run(1.0)
	var fast := w.player.pos.x - 400.5 * 16.0
	o.move = Vector2.ZERO
	ok(slow > 20.0 and slow < fast * 0.68, "through water %.0f px in a second, on stone %.0f" % [slow, fast])
	ok(up > loud * 1.3, "and it is heard further: %.1f against %.1f" % [up, loud])
	var s := _one(at / 16.0)
	s.enter("seek")
	s.goal = at + Vector2(150, 0)
	s.mem = 9.0
	var x0 := s.pos.x
	run(1.5)
	ok(s.pos.x - x0 < 45.0 * 1.5 * 0.7, "one of them is no faster in it: %.0f px in 1.5 s" % (s.pos.x - x0))
	# round the lake when it is not much further, through it when it is
	var path := w.nav.path(w.nav.walk, Vector2(330, 46.5) * 16.0, Vector2(436, 46.5) * 16.0)
	ok(_wet_of(path) < 0.05, "nobody wades along the shore for nothing (%.0f %%)" % (100.0 * _wet_of(path)))
	path = w.nav.path(w.nav.walk, Vector2(388, 46) * 16.0, Vector2(382.4, 12) * 16.0)
	ok(not path.is_empty(), "to the island pavilion: %d points" % path.size())
	for q: Array in [["bridge", 382.4, 40.0, 382.4, 26.0], ["east bridge", 392.0, 25.5, 420.0, 25.5]]:
		place(w.player, Vector2(q[1], q[2]) * 16.0)
		_walk(Vector2(q[3], q[4]) * 16.0, 12.0)
		ok(w.player.pos.distance_to(Vector2(q[3], q[4]) * 16.0) < 20.0, "over the %s" % q[0])


func _wet_of(path: PackedVector2Array) -> float:
	var n := 0
	for p in path:
		n += w.campus.shallow[w.campus.cell_index(p)]
	return float(n) / maxi(1, path.size())


func _bell() -> void:
	_dark()
	var at := w.anchor("roll_bell")
	var them: Array[Sick] = []
	for q: Array in [[360, 47], [430, 30], [340, 83], [470, 83], [440, 112], [496, 53], [350, 75], [418, 75], [352, 147], [446, 147], [482, 27], [350, 171]]:
		them.append(_one(Vector2(q[0], q[1])))
	var old := _one(Vector2(200, 53))
	var homes := them.map(func(s: Sick) -> Vector2: return s.home)
	place(w.player, at + Vector2(0, 14))
	w.player.face = Vector2.UP
	var f := Reach.list(w).filter(func(q: Dictionary) -> bool: return q.id == "roll_bell")
	ok(f.size() == 1 and f[0].tap == "bell" and Lines.ACT.has(f[0].text), "the rope is within reach: %s" % str(f))
	Verbs.run(w, "bell", f[0])
	run(1.5)
	ok(w.flags.has("bell_t") and cues.get("roll_bell", 0) == 1, "one stroke")
	run(3.2)
	ok(cues.get("roll_bell", 0) == 3 and int(w.flags.bell_n) == them.size(), "three strokes call %d of them" % int(w.flags.get("bell_n", 0)))
	ok(old.mode == "idle", "in the old campus nobody turns round")
	ok(East.rung(w) and w.noted("rang_bell"), "and it is in the book")
	place(w.player, Vector2(327.5, 126) * 16.0)           # away from it
	run(30.0)
	var came := them.filter(func(s: Sick) -> bool: return s.pos.distance_to(at) < 130.0).size()
	run(30.0)
	var all := them.filter(func(s: Sick) -> bool: return s.pos.distance_to(at) < 130.0).size()
	ok(all >= 9 and all >= came, "after half a minute %d stand under it, after a minute %d of %d" % [came, all, them.size()])
	for i in them.size():
		if them[i].pos.distance_to(at) >= 130.0:
			print("      not there: from %s, now %s %s door %s" % [str(homes[i] / 16.0), str((them[i].pos / 16.0).round()), them[i].mode, them[i].door])
	var e := World.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	ok(e != null and e.sick.filter(func(s: Sick) -> bool: return s.back.x < 1e5).size() >= all, "a saved game knows where they came from")
	run(100.0)
	var gone := 0
	for i in them.size():
		if them[i].pos.distance_to(homes[i]) < them[i].pos.distance_to(at):
			gone += 1
	ok(gone >= 9, "%d have gone home again" % gone)
	place(w.player, at + Vector2(0, 14))
	talks.clear()
	Verbs.run(w, "bell", {"id": "roll_bell"})
	run(0.2)
	ok(not w.flags.has("bell_t") and "bell_tied" in talks, "once a day")
	w.day += 1
	Verbs.run(w, "bell", {"id": "roll_bell"})
	run(1.6)
	ok(w.flags.has("bell_t"), "and tomorrow again")


func _floors() -> void:
	_dark()
	var c := w.campus
	var boards := 0
	for y in range(107, 116):
		for x in range(331, 390):
			boards += 1 if c.floor_ch[y][x] == "W" else 0
	ok(boards > 50, "%d loose boards" % boards)
	place(w.player, Vector2(342, 113.5) * 16.0)
	cues.clear()
	loud = 0.0
	_walk(Vector2(354, 113.5) * 16.0, 6.0)
	ok(cues.get("creak", 0) >= 1 and loud >= East.L_BOARD, "they creak under somebody who walks (%d times, %.1f)" % [cues.get("creak", 0), loud])
	cues.clear()
	loud = 0.0
	o.sneak = true
	_walk(Vector2(342, 113.5) * 16.0, 9.0)
	ok(cues.get("creak", 0) == 0 and loud < 3.0, "and not under somebody who crouches (%.1f)" % loud)
	# the corn
	var q := Vector2.ZERO
	for y in range(100, 122):
		for x in range(430, 505):
			var free := true
			for k in 6:
				free = free and c.floor_ch[y][x + k] == "Y"
			if free and q == Vector2.ZERO:
				q = Vector2(x + 0.5, y + 0.5) * 16.0
	ok(q != Vector2.ZERO, "a row of corn at %s" % str(q / 16.0))
	ok(w.sees(q, q + Vector2(28, 0), false) and not w.sees(q, q + Vector2(80, 0), false), "one sees two steps in it and not five")
	ok(not w.sees(q, q + Vector2(32, 0), true) and w.sees(q, q + Vector2(16, 0), true), "whoever crouches there is seen from the next step only")
	o.sneak = false


func _doors() -> void:
	_dark()
	var d: Door = w.doors.k_noodle
	ok(d.open, "the snack shops stand open")
	place(w.player, d._mid + Vector2(0, 26))
	w.player.face = Vector2.UP
	var f := Reach.list(w).filter(func(q: Dictionary) -> bool: return q.id == "k_noodle")
	ok(f.size() == 1 and f[0].text == "roller_shut", "pull the shutter down: %s" % str(f.map(func(q: Dictionary) -> String: return q.text)))
	loud = 0.0
	Verbs.run(w, "shut", {"id": "k_noodle"})
	run(0.4)
	ok(not d.blocks() and loud >= 12.0, "it takes its time and everybody hears it (%.0f)" % loud)
	run(1.0)
	ok(d.blocks(), "but then it is shut")
	d = w.doors.drape0
	place(w.player, d._mid + Vector2(0, 22))
	var s := _one((d._mid + Vector2(6, -14)) / 16.0, Vector2.DOWN)
	ok(d.blocks() and not w.sees(w.player.pos, s.pos, false), "behind the curtain nobody can be seen")
	f = Reach.list(w).filter(func(q: Dictionary) -> bool: return q.id == "drape0")
	ok(f.size() == 1 and f[0].text == "drape_open" and f[0].hold == "", "draw it")
	loud = 0.0
	Verbs.run(w, "open", {"id": "drape0"})
	run(0.4)
	ok(not d.blocks() and w.sees(w.player.pos, s.pos, false) and loud < 2.0, "and there somebody stands")
	w.player.hp = Tune.HP_MAX
	Gear.door_hit(w, w.doors.drape2, 20.0, true)
	ok(w.doors.drape2.broken, "one of them simply walks through it")


func _saves() -> void:
	_dark()
	var d := w.to_dict()
	var e := World.from_dict(JSON.parse_string(JSON.stringify(d)))
	ok(e != null and int(d.version) == 6, "version 6 opens")
	for k: String in d.doors.keys():
		if k.begins_with("h_") or k.begins_with("k_") or k.begins_with("drape") or k.begins_with("pool"):
			d.doors.erase(k)
	d.version = 5
	e = World.from_dict(JSON.parse_string(JSON.stringify(d)))
	ok(e != null and e.doors.has("drape0") and e.doors.k_noodle.open and e.doors.h_pharm.latched, "a game from 0.6 gets the doors it never had")
	d.version = 6
	ok(World.from_dict(JSON.parse_string(JSON.stringify(d))) == null, "one of this version without them is damaged")


func _walk(to: Vector2, sec: float) -> void:
	## With the keys, along the way the companions would take.
	var path := w.nav.path(w.nav.walk, w.player.pos, to)
	var i := 0
	for _t in int(sec * 60.0):
		while i < path.size() and w.player.pos.distance_to(path[i]) < 7.0:
			i += 1
		var aim := path[i] if i < path.size() else to
		if w.player.pos.distance_to(to) < 6.0:
			break
		o.move = (aim - w.player.pos).normalized()
		w.tick(o)
		_hear()
	o.move = Vector2.ZERO


func place(b: Body, at: Vector2) -> void:
	b.pos = w.campus.open_near(at)
	b._prev = b.pos
	b._mark = b.pos
	b.vel = Vector2.ZERO


func ok(yes: bool, text: String) -> void:
	print("%s  %s" % ["ok   " if yes else "FAIL ", text])
	bad += 0 if yes else 1


func run(sec: float) -> void:
	for _i in int(sec * 60.0):
		w.tick(o)
		o.use_hit = false            # as the program does it: a key counts for one tick
		o.choose = ""
		_hear()


func _hear() -> void:
	for e in w.events:
		cues[e.e] = int(cues.get(e.e, 0)) + 1
		if e.e == "say":
			talks.append(e.key)
			said.append(e.key)
		elif e.e == "dialog":
			talks.append(e.id)
		elif e.e == "noise" and e.src == "player":
			loud = maxf(loud, e.loud)
	w.events.clear()


func _finds() -> void:
	## What there is to fetch, and the two papers.
	w = Scenes.dawn(3, ["cen", "you", "man"], "a")
	w.day = 1
	Days.morning(w)
	w.phase = "dawn"
	w.flags.rolled = true
	w.flags.ate = true
	w.flags.settled = true
	var east := w.sick.filter(func(s: Sick) -> bool: return East.here(w, s.pos))
	ok(east.size() >= 15 and east.size() <= 19, "%d of them in the new campus on the second day" % east.size())
	ok(east.filter(func(s: Sick) -> bool: return s.pos.distance_to(w.anchor("h_queue")) < 90.0).size() >= 4, "four of them still in the queue for the doctor")
	ok(east.all(func(s: Sick) -> bool: return w.fits(s.pos, s.r)), "all of them where one can stand")
	var bare := EastLife.INSIDE.filter(func(id: String) -> bool: return not east.any(func(s: Sick) -> bool: return w.campus.in_zone(s.pos, id)))
	ok(bare.is_empty(), "one in every large building %s" % [bare])
	# a game of 0.6 on its second day
	var kept := w.sick.duplicate()
	w.sick.assign(w.sick.filter(func(s: Sick) -> bool: return not East.here(w, s.pos)))
	w.flags.erase("east_day")
	var again := World.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	ok(again != null and again.sick.filter(func(s: Sick) -> bool: return East.here(again, s.pos)).size() >= 15, "a game from before the new campus finds them there as well")
	w.sick.assign(kept)
	w.flags.east_day = w.day
	w.sick.clear()
	var th: Thing = w.things.get("pole_1")
	ok(th != null and w.campus.in_zone(th.pos, "pool_hall"), "the pole is by the pool")
	place(w.player, th.pos)
	Act.take(w, th)
	Items.wear(w, th)
	ok(Items.worn(w, "weapon") == th, "and can be used")
	for k: String in Finds.YAMS:
		place(w.player, w.anchor(k))
		run(0.1)
		o.use_hit = true
		o.use = true
		run(3.0)
		o.use = false
	ok(Items.have(w, "yam") >= 2, "%d sweet potatoes in the bag" % Items.have(w, "yam"))
	var id: String = w.player.bag.filter(func(k: String) -> bool: return (w.things[k] as Thing).kind == "yam")[0]
	w.player.food = 10.0
	o.choose = "use:" + id
	run(2.0)
	ok(w.player.food > 10.0 + Tune.BREAD * 0.7, "one eaten: %.0f" % w.player.food)
	# the pharmacy
	var row := Days.plans(w).filter(func(r: Array) -> bool: return r[0] == "plan:pharm")
	ok(row.size() == 1 and row[0][3], "the board knows about it")
	o.choose = "plan:pharm"
	run(0.1)
	ok(Story.goal(w) == "pharm" and UiFacts.goal_zone(w) == "h_exam", "it can be the plan: %s %s" % [Story.goal(w), UiFacts.goal_zone(w)])
	for at: Vector2 in [Vector2(481.0, 66.0), Vector2(482.7, 67.2), Vector2(484.4, 65.2)]:
		place(w.player, at * 16.0)
		w.player.face = (w.anchor("exam_desk") - w.player.pos).normalized()
		var near := Reach.list(w).map(func(q: Dictionary) -> String: return q.id)
		ok("exam_desk" in near, "the drawer can be opened from %s: %s" % [at, near])
	place(w.player, Vector2(484.6, 65.8) * 16.0)
	w.player.face = Vector2.RIGHT
	ok(not "drape0" in Reach.list(w).map(func(q: Dictionary) -> String: return q.id), "but nobody draws the curtain next door through the wall")
	place(w.player, Vector2(482.7, 67.2) * 16.0)
	w.player.face = Vector2.UP
	run(0.1)
	_tap()
	ok(w.is_set("pharm_key"), "the key is in the desk")
	ok(Story.goal(w) == "pharm_in" and UiFacts.goal_zone(w) == "h_pharm", "and the goal goes on: %s %s" % [Story.goal(w), UiFacts.goal_zone(w)])
	place(w.player, w.anchor("pharm_out"))
	run(0.1)
	_tap()
	run(1.2)
	ok(not (w.doors.h_pharm as Door).latched and w.noted("pharm_open"), "and opens it")
	run(1.0)
	ok(w.flags.plan == "pharm", "an open door is not yet a cure")
	w.flags.searched_med2 = true
	run(1.0)
	ok(w.flags.plan == "" and w.noted("plan_pharm_2"), "done")
	ok(Days.plans(w).any(func(r: Array) -> bool: return r[0] == "plan:sci"), "then the science hall is on the board")
	# the cold room
	for k: String in w.player.bag.duplicate():
		w.player.bag.erase(k)
		w.things.erase(k)
	for k: String in ["alcohol", "cloth", "cloth"]:
		Items.give(w, k, 1)
	ok(Items.why_not(w, "kit") == "", "alcohol and two cloths make a kit (%s)" % Items.why_not(w, "kit"))
	var d: Door = w.doors.s_cold
	place(w.player, d._mid + Vector2(0, 16))
	run(0.1)
	_tap()
	ok(d.latched and "card_dead" in said, "no power, no door")
	var b := Items.spawn(w, "battery", w.player.pos)
	b.charge = 30.0
	Act.take(w, b)
	run(0.1)
	_tap()
	run(2.0)
	ok(not d.latched and d.open and absf(b.charge - (30.0 - Finds.COLD)) < 0.1, "open for %.0f s of the battery" % (30.0 - b.charge))
	var n: int = cues.get("cold_beep", 0)
	run(10.0)
	var more: int = cues.get("cold_beep", 0)
	ok(more - n >= 3, "it beeps while it is open: %d in ten seconds" % (more - n))
	d.open = false
	w._dirty = true
	run(0.6)
	n = cues.get("cold_beep", 0)
	run(6.0)
	ok(int(cues.get("cold_beep", 0)) == n, "and not when it is shut")
	place(w.player, w.anchor("cold_log"))
	run(0.1)
	_tap()
	ok("cold_log" in talks and w.is_set("clue_cold"), "the book by the door")
	w.flags.plan = "sci"
	ok(Story.goal(w) == "sci_duty" and int(UiFacts.on_plan(w, UiFacts.goal_zone(w)).level) == 2, "now the office, on the second floor")
	w.flags.plan = ""
	Items.give(w, "pick", 1)
	w.flags.erase("clue_cold")
	place(w.player, (w.doors.s_office as Door)._mid + Vector2(0, 16))
	run(0.1)
	_tap()
	ok(w.flags.has("lock") and w.flags.lock.id == "door:s_office", "without its key a pick opens the lock as well")
	w.flags.erase("lock")
	for v: String in w.player.bag.duplicate():
		if (w.things[v] as Thing).kind == "pick":
			w.player.bag.erase(v)
			w.things.erase(v)
	w.flags.clue_cold = true
	place(w.player, (w.doors.s_office as Door)._mid + Vector2(0, 16))
	run(0.1)
	_tap()
	run(1.0)
	ok(not (w.doors.s_office as Door).latched, "and the key of the office next to it")
	place(w.player, w.anchor("duty_torn"))
	run(0.1)
	_tap()
	ok("duty_torn" in talks and w.is_set("clue_duty"), "the roster with a piece missing")
	run(1.0)
	ok("sci_truth" in talks and not "sci_bear" in talks, "together they say who")
	place(w.player, w.anchor("prof_phone"))
	run(0.1)
	_tap()
	ok("prof_phone" in talks and w.noted("prof_room"), "the room it was done from")
	w.flags.net_file = true
	run(1.0)
	ok("sci_bear" in talks, "and with what Brown Bear read, when")
	ok(Days.plans(w).any(func(r: Array) -> bool: return r[0] == "plan:bell"), "last on the board: the bell")


func _tap() -> void:
	o.use_hit = true
	o.use = true
	run(0.1)
	o.use = false
	run(0.1)


func _crowd() -> void:
	## The afternoon and the evening of the first day over there.
	w = World.fresh(5)
	var them := w.crowd.filter(func(q: Passer) -> bool: return q.id.begins_with("east_"))
	ok(them.size() >= 45 and them.all(func(q: Passer) -> bool: return w.fits(q.pos, q.r)), "%d people, everybody somewhere one can stand" % them.size())
	run(20.0)
	ok(them.filter(func(q: Passer) -> bool: return q.walked > 60.0).size() >= 12, "%d of them walk" % them.filter(func(q: Passer) -> bool: return q.walked > 60.0).size())
	Outbreak.panic(w)
	run(10.0)
	var early := them.filter(func(q: Passer) -> bool: return q.mode in ["gape", "flee"]).size()
	run(12.0)
	var late := them.filter(func(q: Passer) -> bool: return q.gone or q.mode in ["gape", "flee", "trip"]).size()
	ok(early <= 3 and late > them.size() / 3, "after ten seconds %d are uneasy, after twenty-two %d" % [early, late])
	run(80.0)
	var left := them.filter(func(q: Passer) -> bool: return not q.gone).size()
	ok(left < them.size() / 2, "%d are still there after 100 s" % left)
	var east := w.sick.filter(func(s: Sick) -> bool: return s.delay <= 0.0 and East.here(w, s.pos)).size()
	ok(w.phase == "night" and east >= 8, "%d infected over there on the first evening (%s)" % [east, w.phase])
	var f := w.way_out()
	ok(f.left(Vector2(318, 53) * 16.0) > 180 and f.left(Vector2(4, 89.5) * 16.0) < 200, "both ways out: %d steps from the dormitories, %d from the west gate" % [f.left(Vector2(318, 53) * 16.0), f.left(Vector2(4, 89.5) * 16.0)])
