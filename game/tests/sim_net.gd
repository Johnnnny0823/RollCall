extends SceneTree
## The info club from the evening before to the loudspeakers of the third night.

var w: World
var o := Orders.new()
var bad := 0
var talks: Array[String] = []
var said: Array[String] = []


func _init() -> void:
	w = World.fresh(4)
	run(1.0)
	Clubs.meet(w, "c_net")
	run(0.1)
	ok(talks.back() == "club_net" and w.flags.signs.has("s11") and w.noted("sign_s11"), "the buses are the eleventh sign")
	ok(EveLines.SEEN.has("s11") and EveLines.NOTED.has("s11"), "with words of its own")
	_second_day()
	_alone()
	_nervous()
	print("sim_net: %d failed" % bad)
	quit(1 if bad else 0)


func _start(seed_number: int) -> void:
	w = Scenes.dawn(seed_number, ["cen", "you", "man"], "a")
	w.day = 1
	w.flags.club_net = true
	Days.morning(w)
	w.phase = "dawn"
	w.phase_t = 0.0
	w.flags.rolled = true
	w.flags.ate = true
	talks.clear()
	said.clear()


func _second_day() -> void:
	_start(4)
	run(45.0)
	ok("net_radio" in said, "he calls on the radio, once he has met the player")
	var row := Days.plans(w).filter(func(q: Array) -> bool: return q[0] == "plan:net")
	ok(row.size() == 1 and row[0][3], "and a line about it stands on the board")
	o.choose = "plan:net"
	run(0.2)
	ok(Story.goal(w) == "net" and UiFacts.goal_zone(w) == "e202", "which can be chosen")
	var d: Door = w.doors.e202
	_put(d._mid + Vector2(0, 16))
	run(0.2)
	var q := _find("e202")
	ok(d.latched and q.get("tap", "") == "knock", "the door is locked, one can knock: %s" % q.get("tap", ""))
	var knew: Dictionary = w.flags.duplicate()
	w.flags.net_aside = true
	InfoClub.at_door(w)
	run(0.2)
	ok(talks.back() == "net_door2", "who has heard about the drawer the day before is not told twice")
	w.flags = knew
	InfoClub.at_door(w)
	run(0.2)
	ok(talks.back() == "net_door" and InfoClub.state(w) == "met", "he answers through the door")
	q = _find("e202")
	ok(q.get("tap", "") == "pick_lock", "from now on the lock can be picked")
	_put(InfoClub.DRAWER * 16.0)
	run(0.2)
	ok(not _find("net_drawer").is_empty(), "the drawer of the stall is in reach")
	InfoClub.key(w)
	ok(_find("net_drawer").is_empty(), "and empty afterwards")
	_put(d._mid + Vector2(0, 16))
	ok(_find("e202").get("tap", "") == "unlock", "the key fits")
	d.latched = false
	w._dirty = true
	_put(InfoClub.him(w).pos + Vector2(14, 10))
	run(0.2)
	ok(not _find("p_n_head").is_empty(), "he can be spoken to at %s" % str((InfoClub.him(w).pos / 16.0).snapped(Vector2(0.1, 0.1))))
	InfoClub.meet(w)
	o.choose = "net:power"
	run(0.2)
	ok(talks.back() == "net_none" and InfoClub.state(w) == "met", "without a battery nothing happens")
	var b: Thing = w.things.get("battery_net")
	ok(b != null and w.campus.zone_id(b.pos) == "e101", "one stands ready in %s" % (w.campus.zone_id(b.pos) if b else "-"))
	ok(Act.take(w, b), "it can be carried")
	o.choose = "net:power"
	run(0.2)
	ok(InfoClub.state(w) == "run" and absf(b.charge - 6.0) < 0.6, "the fans are on, %.1f s are left in it" % b.charge)
	var most := 0
	var hp := w.player.hp
	var t := 0.0
	var first := -1.0
	_put(d._mid + Vector2(0, -12))
	run(0.3)
	o.use_hit = true
	o.use = true
	run(1.0)
	ok(w.player.brace == "e202", "he can lean on the door: %s" % w.player.brace)
	while InfoClub.state(w) == "run" and t < 120.0:
		run(1.0)
		t += 1.0
		w.player.hp = hp          # what they do to somebody who stands still is not the question here
		var near := w.sick.filter(func(s: Sick) -> bool: return s.hp > 0.0 and s.ear == "fan" and w.campus.region_of(s.pos) == w.campus.region_of(d._mid)).size()
		most = maxi(most, near)
		if near > 0 and first < 0.0:
			first = t
	ok(most >= 3, "%d come up the stairs, the first after %.0f s" % [most, first])
	o.use = false
	ok(InfoClub.done(w) and t >= 44.0, "through after %.0f s, door at %.0f of 140" % [t, d.hp])
	ok(w.noted("net_done") and not "net_done_radio" in said, "and other schools answer, with the player in the room")
	ok(Story.goal(w) == "net_tell", "until he has told it, that is the goal: %s" % Story.goal(w))
	var mate: Mate = w.mates.you
	var how := mate.mode
	mate.mode = "down"
	ok(Story.goal(w) == "help_you", "unless a friend lies on the floor, by day as well: %s" % Story.goal(w))
	mate.mode = how
	ok(w.log_book.back().day == 2, "the book knows which day it was")
	# those who are left at the only door
	var pack := func() -> int: return w.sick.filter(func(s: Sick) -> bool: return s.hp > 0.0 and w.campus.region_of(s.pos) == w.campus.region_of(d._mid) and s.pos.distance_to(d._mid) < 300.0).size()
	var had: int = pack.call()
	t = 0.0
	while not "net_done" in talks and t < 60.0:
		run(0.5)
		t += 0.5
	ok("net_done" in talks and had > 0, "%d stood at the door; they are called away and he tells the rest %.0f s later" % [had, t])
	ok("net_shoo" in said, "and says how")
	run(20.0)
	ok(pack.call() == 0, "after that %d of them are left up here" % pack.call())
	ok(not w.flags.has("net_call"), "and tonight's call is still to be had")
	ok(w.noted("plan_net_2") and w.flags.plan == "", "the line on the board is done")
	var e := World.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	ok(InfoClub.done(e) and InfoClub.him(e) != null, "saved with it")
	# the loudspeakers
	ok(not InfoClub.can_call(w), "not by day")
	_put(w.anchor("bedroll"))
	w.doors.base_e.open = false
	w.doors.base_s.open = false
	Days.nightfall(w)
	run(75.0)
	_put(w.anchor("intercom") + Vector2(0, 12))
	var at_door := _waiting()
	ok(InfoClub.can_call(w) and not _find("intercom").is_empty(), "at night the board answers; %d of the pack are on their way or at the doors" % at_door)
	o.choose = "call:teach"
	run(0.2)
	ok(not InfoClub.can_call(w), "once a night")
	ok(_waiting() <= at_door - 6, "%d stay, the others turn round" % _waiting())
	run(45.0)
	var gone := w.sick.filter(func(s: Sick) -> bool: return s.pos.distance_to(InfoClub.HORNS.teach * 16.0) < 260.0).size()
	ok(gone >= 6, "%d are at the other building" % gone)
	Days.morning(w)
	ok(not w.flags.has("net_call") and InfoClub.him(w) != null, "next evening again")


func _alone() -> void:
	## One of them in the room for long: he pulls the plug, and it can be tried again without another battery.
	_start(5)
	w.flags.net = "met"
	w.flags.net_key = true
	w.doors.e202.latched = false
	w._dirty = true
	var q := InfoClub.him(w)
	_put(q.pos + Vector2(14, 10))
	Act.take(w, w.things.battery_net)
	o.choose = "net:power"
	run(6.0)
	var s := Setup._sick(w, "lane", w.campus.open_near(q.pos + Vector2(120, 20)))
	s.enter("idle")
	_put(w.anchor("bedroll"))
	for i in 20:
		s.pos = w.campus.open_near(q.pos + Vector2(120, 20))
		run(1.0)
	ok(InfoClub.state(w) == "off", "he gives up with one of them in the room")
	w.sick.erase(s)
	w.sick = w.sick.filter(func(k: Sick) -> bool: return not w.campus.zone_id(k.pos).begins_with("e"))
	_put(q.pos + Vector2(14, 10))
	run(0.5)
	InfoClub.meet(w)
	run(0.1)
	ok(talks.back() == "net_again", "and would try again: %s" % talks.back())
	o.choose = "net:power"
	run(0.2)
	ok(InfoClub.state(w) == "run", "without another battery")


func _nervous() -> void:
	## Two people in the room are one too many for him, and he is no help against anybody at the door.
	_start(6)
	var q := InfoClub.him(w)
	w.sick = w.sick.filter(func(k: Sick) -> bool: return not w.campus.zone_id(k.pos).begins_with("e"))
	w.doors.e202.latched = false
	w._dirty = true
	_put(q.pos + Vector2(14, 10))
	run(1.0)
	ok(q.role == "net_head", "alone with the player his ears are pale")
	var m: Mate = w.mates.cen
	m.pos = w.campus.open_near(q.pos + Vector2(40, 16))
	m._prev = m.pos
	m.mode = "stay"
	m.post = m.pos
	run(0.6)
	ok(q.role == "net_red" and InfoClub.company(w) == 2, "with %d they are red" % InfoClub.company(w))
	InfoClub.meet(w)
	run(0.1)
	ok(talks.back() == "net_crowd", "and he says so")
	ok(Talks.choices("net_crowd").size() == 2, "and lets the player choose")
	Act.take(w, w.things.battery_net)
	o.choose = "net:power"
	run(0.2)
	w.flags.net_sent = true          # nobody comes this time
	var t0: float = w.flags.net_t
	run(4.0)
	var slow: float = float(w.flags.net_t) - t0
	m.pos = w.anchor("bedroll")
	m.post = m.pos
	t0 = w.flags.net_t
	run(4.0)
	var quick: float = float(w.flags.net_t) - t0
	ok(quick > 3.7 and absf(slow / quick - 0.75) < 0.06, "%.1f s of work in four with company, %.1f alone" % [slow, quick])
	var d: Door = w.doors.e202
	d.open = false
	w._dirty = true
	var s := Setup._sick(w, "lane", w.campus.open_near(d._mid + Vector2(0, 14)))
	s.enter("bang")
	s.door = "e202"
	var far := 0.0
	var at := q.pos
	for i in 40:
		run(0.2)
		if s.mode != "bang":
			s.enter("bang")
			s.door = "e202"
		far += q.pos.distance_to(at)
		at = q.pos
	ok(q.role == "net_red" and far > 200.0, "somebody at the door, and he runs %.0f px up and down" % far)
	ok(said.any(func(k: String) -> bool: return k.begins_with("net_panic")), "crying out")
	w.sick.erase(s)
	m.pos = d._mid + Vector2(0, -14)
	m._prev = m.pos
	m.post = m.pos
	ok(InfoClub.company(w) == 2, "somebody who leans against the door from inside is in the room")
	m.pos = w.anchor("bedroll")
	m.post = m.pos
	run(6.0)
	ok(q.role == "net_head" and q.anim == "work" and q.pos.distance_to(InfoClub.SEAT * 16.0) < 20.0, "then he sits down again as if nothing had been")
	# what he has known all along
	w.flags.net = "done"
	w.flags.rules = true
	w.sick.clear()
	m.pos = w.campus.open_near(q.pos + Vector2(24, 12))
	m.mode = "stay"
	_put(q.pos + Vector2(14, 10))
	ok(InfoClub.shy(w), "with two people beside him")
	InfoClub.meet(w)
	run(0.1)
	ok(talks.back() == "net_hush" and not w.is_set("net_file"), "he has something to say and does not get it out")
	m.pos = w.anchor("seat_cen")
	InfoClub.meet(w)
	run(0.1)
	ok(talks.back() == "net_secret" and w.is_set("net_file") and w.noted("net_file"), "alone he tells it all")
	ok(w.things.has("net_box0") and w.things.has("net_box2") and w.noted("rules_checked"), "with what he had put aside, and three rules are wrong")
	InfoClub.meet(w)
	run(0.1)
	ok(talks.back() == "net_after", "once is enough")


func _waiting() -> int:
	return w.sick.filter(func(s: Sick) -> bool: return s.group == "wave").size()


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
