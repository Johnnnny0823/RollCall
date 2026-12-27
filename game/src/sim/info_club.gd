class_name InfoClub
extends RefCounted
## The people with the computers. The evening before they wonder who keeps knocking on the school's network; in the
## afternoon their screen shows every bus of a district standing still; on the second day their president has locked
## himself in with the servers. Give him power and forty-five seconds behind a shut door, and other schools answer.
## He is called Brown Bear, and he cannot stand company: with two people near him his ears go red and his hands shake, and
## when something beats against the door he is no use at all.
## w.flags.net: "" (nothing), "met" (spoken through the door), "run" (the fans are on), "off" (broken off), "done".

const T := 16.0
const ROOM := "e202"
const STALL := Vector2(75.4, 84.4)
const DRAWER := Vector2(77.4, 84.0)            ## the stall; what he forgot is still in it
const SEAT := Vector2(158.7, 139.7)
const UPS := Vector2(86.5, 107.0)              ## a battery stands ready in the laboratory downstairs
const TIME := 45.0
const BREAK := 12.0                            ## so long he goes on with one of them in the room
const L_FAN := 30.0
const COST := 8.0                              ## seconds of charge the machines swallow at least
const PACK := 6
const BOX := [["bread", 2], ["bandage", 2], ["tape", 2]]      ## what he had put aside for himself
const SHY := 0.75                              ## how fast it goes when his hands shake
const LAPS := [Vector2(158.6, 139.9), Vector2(161.4, 141.0), Vector2(159.8, 138.4), Vector2(162.0, 139.2)]
const FROM := [Vector2(73.0, 114.6), Vector2(71.6, 116.2), Vector2(74.0, 116.6), Vector2(101.5, 122.2), Vector2(103.0, 123.4), Vector2(100.2, 123.8)]
## The six loudspeakers he can reach from in there: pick, where they gather.
const HORNS := {"teach": Vector2(43.4, 81.0), "union": Vector2(93.4, 81.0), "biz": Vector2(68.4, 115.4), "ee": Vector2(74.4, 115.4), "lib": Vector2(149.4, 90.4), "sport": Vector2(119.4, 45.0)}
const HORN_T := 14.0
const L_CALL := 46.0
const CALLED := 10                             ## so many of those at the classroom doors turn round


static func him(w: World) -> Passer:
	return w.passer("n_head")


static func state(w: World) -> String:
	return String(w.flags.get("net", ""))


static func keeps(q: Passer) -> bool:
	return q.id == "n_head" and not q.gone


static func done(w: World) -> bool:
	return state(w) == "done"


static func company(w: World) -> int:
	## Everybody in the server room with him.
	var n := 1 if w.campus.in_zone(w.player.pos, ROOM) else 0
	for m: Mate in w.mates.values():
		if not m.mode in ["dead", "gone"] and w.campus.in_zone(m.pos, ROOM):
			n += 1
	return n


static func shy(w: World) -> bool:
	return company(w) >= 2


static func _beaten(w: World) -> bool:
	## Is anything working on the door, or already past it?
	if _inside(w) > 0:
		return true
	var at := (w.doors[ROOM] as Door)._mid
	return w.sick.any(func(s: Sick) -> bool: return s.hp > 0.0 and s.delay <= 0.0 and s.mode == "bang" and s.pos.distance_squared_to(at) < 3600.0)


static func _nerves(w: World, q: Passer) -> void:
	## His ears, his hands, his feet.
	var bad := _beaten(w)
	q.role = "net_red" if bad or shy(w) else "net_head"
	if _inside(w) > 0:
		q.going = false
		q.anim = "cower"
	elif bad:
		q.anim = "idle"
		q.speed = 98.0
		if not q.going:
			q.at = (q.at + 1) % LAPS.size()
			q.post = w.campus.open_near(LAPS[q.at] * T)
			q.going = true
			q.drop_path()
		if w.time >= float(w.flags.get("net_cry", 0.0)):
			var n := int(w.flags.get("net_cries", 0))
			w.flags.net_cries = n + 1
			w.flags.net_cry = w.time + 7.5
			w.mutter(q, "net_panic%d" % (n % 4))
	else:
		var seat := w.campus.open_near(SEAT * T)
		q.anim = "work"
		if q.pos.distance_to(seat) > 9.0 and not q.going:
			q.speed = 48.0
			q.post = seat
			q.going = true
			q.drop_path()
		elif not q.going:
			q.face = Vector2.LEFT


# --------------------------------------------------------------------------
# The afternoon
# --------------------------------------------------------------------------
static func stall(w: World) -> void:
	## At the screen. The buses are the eleventh sign.
	if not w.is_set("club_net"):
		w.flags.club_net = true
		var signs: Dictionary = w.flags.get("signs", {})
		var few := signs.size() < 4
		signs.s11 = "noted"
		w.flags.signs = signs
		w.note("sign_s11")
		w.cue("sign_noted", w.player.pos, {"id": "s11"})
		w.talk("club_net")
		if few and signs.size() >= 4 and w.things.has("battery_spare"):      # late, but still in time to be careful
			var b: Thing = w.things.battery_spare
			b.charge = maxf(b.charge, Tune.SPARE * 3.0)
	else:
		w.talk("club_net2")


# --------------------------------------------------------------------------
# The days after
# --------------------------------------------------------------------------
static func morning(w: World) -> void:
	if w.day == 2 or him(w) == null:
		var old := him(w)
		if old != null:
			w.crowd.erase(old)
		var q := Passer.new()
		q.id = "n_head"
		q.who = "net_head"
		q.role = "net_head"
		q.look = 22
		q.pos = w.campus.open_near(SEAT * T)
		q.post = q.pos
		q._prev = q.pos
		q._n = w.crowd.size()
		q.face = Vector2.LEFT
		q.safe = true
		q.enter("act")
		q.anim = "work"
		w.crowd.append(q)
	if w.day == 2 and not w.things.has("battery_net"):
		Items.spawn(w, "battery", w.campus.open_near(UPS * T), 1, "battery_net").charge = 14.0
	if state(w) == "run":
		w.flags.net = "off"
	w.sick = w.sick.filter(func(s: Sick) -> bool: return s.tgt != "" or not w.campus.in_zone(s.pos, ROOM))      # he has shut the door on them


static func step(w: World) -> void:
	## Every tick from the second morning on.
	if w.day < 2:
		return
	var q := him(w)
	if w.tick_n % 30 == 0:
		if q == null and w.phase == "dawn":          # a game that was saved before there was anybody in there
			morning(w)
			return
		_hint(w)
		if q != null and q.mode == "act":
			_nerves(w, q)
	if state(w) == "run":
		_run(w)
	_calling(w)


static func _hint(w: World) -> void:
	if w.phase == "dawn" and w.is_set("rolled") and state(w) == "" and not w.is_set("net_radio") and (w.is_set("club_net") or w.noted("net_eve")) and w.phase_t > 40.0 and Story.quiet(w) and not w.is_set("resting"):
		w.flags.net_radio = true
		w.note("net_radio")
		_radio(w, "net_radio")
	elif state(w) == "" and not w.is_set("net_heard") and w.campus.in_zone(w.player.pos, "ee_2f") and w.player.pos.distance_to((w.doors[ROOM] as Door)._mid) < 90.0:
		w.flags.net_heard = true
		w.mutter(w.player, "net_heard")


static func _radio(w: World, key: String) -> void:
	w.events.append({"e": "say", "who": "net_head", "key": key, "pos": w.player.pos, "radio": true})


static func reach(w: World, out: Array[Dictionary]) -> void:
	if w.day < 2 or not w.phase in ["dawn", "night"]:
		return
	var p := w.player
	if state(w) != "" and not w.is_set("net_key") and not done(w):
		var at := DRAWER * T
		var d := at.distance_to(p.pos)
		if d < 30.0:
			Reach._add(w, out, "net_drawer", at, d, -2.0, "net_key", "net_key")
	var q := him(w)
	if q != null and q.mode == "act" and q.pos.distance_to(p.pos) < 30.0 and w.sees(p.pos, q.pos, false):
		Reach._add(w, out, "p_n_head", q.pos, q.pos.distance_to(p.pos), -6.0, "net", "chat")


static func knock(w: World) -> bool:
	## At the locked door of the server room. True as long as there is something to say before anybody picks the lock.
	return w.day >= 2 and state(w) == "" and him(w) != null


static func at_door(w: World) -> void:
	if not Story.quiet(w):
		return
	w.flags.net = "met"
	w.note("net_met")
	w.talk("net_door")


static func key(w: World) -> void:
	w.flags.net_key = true
	w.note("net_key")
	w.cue("rummage", DRAWER * T)
	w.mutter(w.player, "net_key")


static func meet(w: World) -> void:
	var q := him(w)
	if q == null:
		return
	if not Story.quiet(w) or _inside(w) > 0:
		w.mutter(q, "breath1")
		return
	q.face = (w.player.pos - q.pos).normalized()
	match state(w):
		"run":
			w.mutter(q, "net_wait")
		"done":
			_after(w, q)
		"off":
			w.talk("net_again")
		_:
			if state(w) == "":
				w.flags.net = "met"
				w.note("net_met")
			w.talk("net_crowd" if shy(w) else "net_ask")


static func _after(w: World, q: Passer) -> void:
	## He has known for days. It takes a room with nobody else in it to get that out of him.
	if w.is_set("net_file"):
		w.talk("net_after")
	elif shy(w):
		w.talk("net_after" if w.is_set("net_hush") else "net_hush")
		w.flags.net_hush = true
	else:
		w.flags.net_file = true
		w.note("net_file")
		w.talk("net_secret")
		for i in BOX.size():
			Items.spawn(w, BOX[i][0], w.campus.open_near(q.pos + Vector2(-14 + 14 * i, 18)), BOX[i][1], "net_box%d" % i)
		checked(w)


static func checked(w: World) -> void:
	## The page from the ministry next to the notebook of the one who had read three hundred volumes.
	if w.is_set("net_file") and w.is_set("rules"):
		w.note("rules_checked")


static func picked(w: World, v: String) -> void:
	if v != "power" or not state(w) in ["met", "off"]:
		return
	var q := him(w)
	if q == null or q.pos.distance_to(w.player.pos) > 60.0:
		return
	if state(w) == "met":
		var b := _battery(w)
		if b == null:
			w.talk("net_none")
			return
		b.charge -= COST
		if b.charge < 0.5:
			w.player.bag.erase(b.id)
			w.things.erase(b.id)
	w.flags.net = "run"
	w.flags.net_t = float(w.flags.get("net_t", 0.0)) * 0.5
	w.flags.net_bad = 0.0
	w.flags.net_sent = false
	w.cue("battery_in", q.pos, {"where": "net", "left": 1.0})
	w.cue("net_on", q.pos)
	w.talk("net_go")


static func _battery(w: World) -> Thing:
	for id: String in w.player.bag:
		var th: Thing = w.things[id]
		if th.kind == "battery" and th.charge >= COST:
			return th
	return null


static func _inside(w: World) -> int:
	var n := 0
	for s in w.sick:
		if s.hp > 0.0 and s.delay <= 0.0 and s.pos.distance_squared_to(SEAT * T) < 400.0 * 400.0 and w.campus.in_zone(s.pos, ROOM):
			n += 1
	return n


static func _run(w: World) -> void:
	var t: float = w.flags.get("net_t", 0.0)
	var at := (SEAT + Vector2(6, -3)) * T
	if w.tick_n % 96 == 0:
		w.cue("fan", at)
		w.noise(at, L_FAN, "fan", "net")
	if t > 2.0 and not w.is_set("net_sent"):
		_send(w)
	if w.tick_n % 6 != 0:
		return
	if _inside(w) == 0:
		w.flags.net_bad = 0.0
		w.flags.net_t = t + Tune.DT * 6.0 * (SHY if shy(w) else 1.0)
		for k: int in [1, 2]:
			if t < TIME * k / 3.0 and w.flags.net_t >= TIME * k / 3.0:
				_radio(w, "net_part%d" % k) if not w.campus.in_zone(w.player.pos, ROOM) else w.mutter(him(w), "net_part%d" % k)
	elif Story._add(w, "net_bad", Tune.DT * 6.0) > BREAK:
		w.flags.net = "off"
		w.cue("net_off", at)
		w.mutter(him(w), "net_off")
		return
	if float(w.flags.net_t) >= TIME:
		_through(w)


static func _send(w: World) -> void:
	## Whatever hears the fans from outside comes in by the open western door and up the stairs. Nobody appears in view.
	w.flags.net_sent = true
	var d: Door = w.doors[ROOM]
	for i in PACK:
		var at := w.campus.open_near(FROM[i] * T)
		if at.distance_to(w.player.pos) < 420.0:
			continue
		var s := Setup._sick(w, "lane", at)
		s.goal = d._mid + Vector2(0, 14)
		s.heat = 34.0
		s.mem = 40.0
		s.ear = "fan"
		s.enter("seek")          # nobody sees them set out, and the way is long enough to pull them apart


static func _through(w: World) -> void:
	w.flags.net = "done"
	w.cue("net_done", SEAT * T)
	w.note("net_done")
	Items.gain(w, 16, "net")
	if w.campus.in_zone(w.player.pos, ROOM) and Story.quiet(w):
		w.talk("net_done")
	else:
		_radio(w, "net_done_radio")


# --------------------------------------------------------------------------
# One loudspeaker a night
# --------------------------------------------------------------------------
static func can_call(w: World) -> bool:
	return done(w) and w.phase == "night" and w.day >= 2 and String(w.flags.get("net_call", "")) == ""


static func call_out(w: World, place: String) -> void:
	if not can_call(w) or not HORNS.has(place):
		return
	w.flags.net_call = place
	w.flags.net_call_t = HORN_T
	w.note("net_call_%d" % w.day, {"place": place})
	w.cue("horn", HORNS[place] * T, {"place": place})
	_radio(w, "net_call")
	var at := w.campus.open_near(HORNS[place] * T)
	var n := 0
	for s in w.sick:
		if n >= CALLED:
			break
		if s.group != "wave" or s.hp <= 0.0 or s.tgt != "" or s.kind == "breaker" or w.campus.in_zone(s.pos, "base"):
			continue
		n += 1
		s.group = "lane"
		s.calm_post = ""
		s.door = ""
		s.goal = at + Setup._jit(w, 26.0)
		s.home = s.goal
		s.heat = 40.0
		s.mem = 60.0
		s.ear = "horn"
		s.enter("seek")
		s.drop_path()


static func _calling(w: World) -> void:
	var t: float = w.flags.get("net_call_t", 0.0)
	if t <= 0.0:
		return
	w.flags.net_call_t = maxf(0.0, t - Tune.DT)
	if int(t / 1.6) != int(float(w.flags.net_call_t) / 1.6):
		var at: Vector2 = HORNS[w.flags.net_call] * T
		w.noise(at, L_CALL, "horn", "horn")
