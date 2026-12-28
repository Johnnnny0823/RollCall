class_name Eve
extends RefCounted
## The evening before the festival: phase "eve", day 0, in the dormitory. Nobody can be hurt and nothing can fail.
## w.flags.eve = {step, signs: {s1: "seen" | "noted"}, t}. What the player noticed goes on into the next day (World.after).

enum { FETCH, BACK, DOZE, AWAKE, SLEEP, MORNING, OVER }

const T := 16.0
const START := 1320.0                 ## 22:00
const PACE := 0.16                    ## minutes a second; it stops short of midnight
const BED := Vector2(254.6, 210.4) * T
const BUNKS := {"cen": [Vector2(3993, 3216), 38], "man": [Vector2(3993, 3216), 16], "you": [Vector2(4205, 3216), 38], "yang": [Vector2(4205, 3216), 16]}      ## feet of the bed, px above the floor
const COPIER := Vector2(90.1, 181.2) * T
const WEST := 208.0 * T               ## the way to the campus
const EAST := 322.0 * T               ## and to the new campus, where nobody is at this hour
const SOUTH := 121.0 * T
const NORTH := 57.5 * T
const NEAR := 30.0
const PEOPLE := [18, 0, 19, 1, 20, 21, 2, 22, 23, 3, 24, 25, 4, 26, 27, 5, 28, 29]        ## looks of the crowd that are students
## How far above the foot of a bed somebody lies on it (tools/art/place_dorm.py).
const LIE := {"bunk_a": 16, "bunk_d": 16, "bunk_f": 16, "bunk_h": 16, "bunk_b": 38, "bunk_c": 38, "bunk_e": 38, "bunk_g": 38, "bed_a": 12, "bed_b": 12, "bed_c": 12, "bed_d": 12}
const GOT := ["teacher", "yandere", "wei"]      ## who has something else to say once the book is found
const WITH_SHEET := ["teacher", "warden", "magician", "manga", "jiahao", "yandere", "believer", "huang", "qian", "wei", "su", "zhan", "net_head"]
## What an act looks like in the sheets of the crowd.
const LOOKS := {"sleep": "lie", "night": "lie", "fever": "lie", "sleep_desk": "sit", "study": "read", "read": "read", "listen": "floor", "guitar": "guitar", "phone": "phone", "talk": "idle", "sew": "work", "eat": "eat",
	"game": "play", "dance": "dance", "cards": "floor", "shoot": "dance", "tv": "floor", "brush": "eat", "look": "peek", "couple": "idle", "chess": "floor", "paint": "work", "queue": "idle", "polish": "work",
	"cook": "work", "wash_clothes": "work", "hang_clothes": "work", "lift": "lift", "pushup": "lift", "type": "work", "carry": "work", "pet": "floor", "argue": "work", "towel": "towel", "dry_hair": "towel",
	"pingpong": "dance", "billiards": "work", "try_on": "idle", "watch_door": "idle", "cut": "floor", "keeper": "idle", "magic": "work", "tarot": "floor", "face_mask": "sit", "count": "work", "film": "phone",
	"stretch": "lift", "cry": "floor", "comfort": "floor", "water": "eat", "pack": "work", "run_belt": "run", "copy": "work", "repair": "work", "wash": "work"}
## id, zone, what to look at, conversation when the player asks about it
## Three of them (s2, s6, s5) lie on the straight way to the copy room; the others take a few steps aside.
const SIGNS := [["s1", "d_lounge", [233.1, 85.0], "eve_s1"], ["s2", "dorm3_cor", [0, 0], ""], ["s3", "d_porter", [281.4, 89.2], "eve_s3"], ["s4", "d2bath_m", [0, 0], ""], ["s5", "dorm_b_cor", [74.6, 193.8], "eve_s5"],
	["s6", "dorm_b_hall", [52.2, 189.4], "eve_s6"], ["s7", "d206", [144.6, 208.6], "eve_s7"]]
const LATE_SIGNS := [["s9", "d206", [144.6, 208.6], "eve_s9"], ["s10", "dorm_yard", [265.6, 112.6], "eve_s10"]]
## The room of the player and the room next door, where the friends are.
const FRIENDS := {"huang": [243.0, 204.2, "stretch", -1], "su": [241.2, 206.8, "study", 1], "wei": [234.2, 204.6, "game", 0], "qian": [236.6, 204.8, "game", 0], "zhan": [239.8, 203.6, "talk", -1]}


static func state(w: World) -> Dictionary:
	return w.flags.eve


# --------------------------------------------------------------------------
# Who is where
# --------------------------------------------------------------------------
static func fill(w: World) -> void:
	w.phase = "eve"
	w.day = 0
	w.clock = START
	w.phase_t = 0.0
	w.mains = true
	w.flags = {"eve": {"step": FETCH, "signs": {}, "t": 0.0}}
	w.log_book.clear()
	w.pending.clear()
	w.crowd.clear()
	w.lying.clear()
	w.sick.clear()
	w.fires.clear()
	w.player.pos = Vector2(256.6, 203.4) * T
	w.player.face = Vector2.LEFT
	for q: Array in [["you", 253.6, 205.7, 1], ["cen", 261.4, 204.6, -1], ["man", 258.6, 208.2, 0], ["yang", 258.2, 203.6, -1]]:
		if w.mates.has(q[0]):
			var m: Mate = w.mates[q[0]]
			m.pos = w.campus.open_near(Vector2(q[1], q[2]) * T)
			m.post = m.pos
			m.face = Vector2(q[3], 0) if q[3] != 0 else Vector2.DOWN
			m.enter("follow" if q[0] == "yang" else "stay")
	_evening(w)


static func _doors(w: World, open: bool) -> void:
	## Until midnight nobody shuts a door here, except the one of 206.
	for d: Door in w.doors.values():
		if d.id.begins_with("d") and not d.latched and d.id.count("_0") == 0:
			d.open = open and d.id != "d206"
			d.slide = 1.0 if d.open else 0.0
	w._dirty = true


static func _evening(w: World) -> void:
	_doors(w, true)
	var lives: Dictionary = w.campus.data.lives
	var cast: Dictionary = w.campus.data.lives_cast
	for room: String in lives:
		if room == "d306":
			continue                      # the player's own room: these are the friends
		for q: Dictionary in lives[room]:
			if not q.has("in"):           # behind the curtain of a shower: only the feet are drawn, on the curtain itself
				_resident(w, q, room)
	for k: String in cast:
		if k == "you":
			continue
		var q: Dictionary = cast[k]
		var p := _at(w, Vector2(q.x, q.y) * T)
		if p == null:
			p = _resident(w, {"x": q.x, "y": q.y, "face": q.face, "act": "talk"}, q.room)
		_name(p, k)
	for k: String in FRIENDS:
		var q: Array = FRIENDS[k]
		var p := _resident(w, {"x": q[0], "y": q[1], "face": "u" if q[3] == 0 else ("l" if q[3] < 0 else "r"), "act": q[2]}, "d305")
		_name(p, k)
	for room: String in ["dorm1_cor", "dorm2_cor", "dorm3_cor"]:       # always somebody on the way to somewhere
		for i in 4:
			var at := _spot_in(w, room)
			_resident(w, {"x": at.x / T, "y": at.y / T, "act": "walk"}, room)


static func _name(p: Passer, k: String) -> void:
	p.who = k
	p.role = "net_red" if k == "net_head" else (k if k in WITH_SHEET else "")      # seven people in that room are five too many
	p.look = {"washer": 24, "runner_head": 14, "go_head": 27, "chess_head": 24, "dance_head": 25}.get(k, p.look)      # the same faces as in UiLook.SAME_LOOK


static func _at(w: World, at: Vector2) -> Passer:
	for q in w.crowd:
		if q.pos.distance_squared_to(at) < 36.0:
			return q
	return null


static func _resident(w: World, d: Dictionary, room: String) -> Passer:
	var q := Passer.new()
	q.id = "d%d" % w.crowd.size()
	q.look = PEOPLE[(w.crowd.size() * 7 + 3) % PEOPLE.size()]
	q.job = d.act
	q.room = room
	q.raised = float(d.get("lift", 0.0))
	q.pos = Vector2(d.x, d.y) * T
	q.post = q.pos
	q._prev = q.pos
	q.face = {"u": Vector2.UP, "d": Vector2.DOWN, "l": Vector2.LEFT, "r": Vector2.RIGHT}[d.get("face", "d")]
	if LOOKS.get(q.job, "") == "lie":        # every pillow is on the left, and the sheets lie the other way
		q.face = Vector2.RIGHT
	q.enter("act")
	q.t = w.rng.randf_range(0.0, 9.0)
	q.anim = LOOKS.get(q.job, "idle")
	q.speed = w.rng.randf_range(38.0, 56.0)
	w.crowd.append(q)
	return q


static func _daybreak(w: World) -> void:
	## Most of them are on their way to the campus; some never get up before ten.
	w.crowd.clear()
	var lives: Dictionary = w.campus.data.lives
	for room: String in lives:
		for q: Dictionary in lives[room]:
			if not room in ["d206", "d306"] and not q.has("in") and q.act in ["sleep", "brush", "towel", "dry_hair", "keeper", "eat", "pack"]:
				_resident(w, q, room)
	for q: Array in [[147.4, 208.6], [148.6, 208.9], [149.9, 208.7], [151.2, 209.0]]:       # from the basin to the window
		w.mark("puddle", Vector2(q[0], q[1]) * T)
	w.mark("window", Vector2(152.0, 210.44) * T)
	w.mark("one_shoe", Vector2(265.6, 112.6) * T)
	var from := ["dorm_lobby", "dorm1_cor", "dorm1_hall", "dorm3_cor", "dorm2_cor", "dorm_yard"]
	var out: Array[Passer] = []
	for i in 64:
		var room: String = from[i % from.size()]
		var at := _spot_in(w, room)
		var q := _resident(w, {"x": at.x / T, "y": at.y / T, "act": "walk"}, room)
		q.job = "morning"
		q.wait = w.rng.randf_range(0.0, 34.0)
		out.append(q)
	out.sort_custom(func(a: Passer, b: Passer) -> bool: return _leaves(a) < _leaves(b))
	var worn := {}                     # nobody looks like anyone who starts in the same place, nor like the six who go out just before
	for i in out.size():
		var taken: Array = worn.get_or_add(out[i].room, [])
		for n in PEOPLE.size():
			var look: int = PEOPLE[(i * 5 + n) % PEOPLE.size()]
			if not look in taken and not out.slice(maxi(0, i - 6), i).any(func(q: Passer) -> bool: return q.look == look):
				out[i].look = look
				break
		taken.append(out[i].look)
	for i in 5:
		var at := Vector2(265.6, 112.6) * T + Vector2.from_angle(i * 1.15 - 0.4) * Vector2(34, 22)
		var q := _resident(w, {"x": at.x / T, "y": at.y / T, "act": "talk"}, "dorm_yard")
		q.job = "ring"
		q.face = (Vector2(265.6, 112.6) * T - at).normalized()
		if i == 0:
			q.role = "guard"
			q.who = "warden_day"
	for id: String in ["you", "cen", "man"]:       # gone ahead; the festival has to be put up
		var m: Mate = w.mates[id]
		m.pos = w.anchor({"cen": "cen_start", "you": "you_clinic", "man": "man_stall"}[id])
		m.post = m.pos
		m._prev = m.pos
		m.last_place = "d306"
		m.last_clock = 380.0               # ten minutes before the player got up


static func _leaves(q: Passer) -> float:
	## Roughly when somebody comes out of the front door: tiles to the stairs or the door, and from there on.
	var way: Array = {"dorm_lobby": [266.0, 6.0], "dorm1_hall": [266.0, 24.0], "dorm1_cor": [266.0, 16.0], "dorm2_cor": [159.5, 44.0], "dorm3_cor": [275.5, 72.0]}.get(q.room, [207.0, -58.0])
	return q.wait + (absf(q.pos.x / T - float(way[0])) + float(way[1])) * T / q.speed


static func _spot_in(w: World, room: String) -> Vector2:
	for _try in 60:
		var z: Dictionary = w.campus.zones[w.rng.randi() % w.campus.zones.size()]
		for q: Dictionary in w.campus.zones:
			if q.id == room:
				z = q
				break
		var at := Vector2(z.x + w.rng.randf() * z.w, z.y + w.rng.randf() * z.h) * T
		if w.campus.open_person[w.campus.cell_index(at)] and w.campus.in_zone(at, room):
			return at
	return Vector2(266, 98) * T


# --------------------------------------------------------------------------
# Every tick
# --------------------------------------------------------------------------
static func step(w: World) -> void:
	var e := state(w)
	e.t = float(e.t) + Tune.DT
	match int(e.step):
		FETCH, BACK:
			w.clock = minf(w.clock + Tune.DT * PACE, 1438.0)
			if e.t > 1.0 and Story._once(w, "eve_start"):
				w.talk("eve_start")
		DOZE:
			w.clock += Tune.DT * 6.0       # the clock runs over midnight
			if e.t > 28.0:
				_wake(w)
		AWAKE:
			w.clock += Tune.DT * 0.1
			for at: float in [0.8, 1.9, 3.0, 5.2, 6.1]:
				if e.t >= at and e.t - Tune.DT < at:
					w.cue("knocking", w.player.pos + Vector2(150, 90), {"id": "", "kind": "thud"})
			if e.t > 3.6 and Story._once(w, "eve_wake"):
				_see(w, "s8", true)
				w.talk("eve_wake")
		SLEEP:
			w.clock += Tune.DT * 8.0
			if e.t > 28.0:
				_rise(w)
		MORNING:
			w.clock += Tune.DT * PACE
			if w.player.pos.x < WEST and w.campus.region_of(w.player.pos) == 0:
				e.step = OVER
				w.cue("eve_over", w.player.pos)
	if w.mates.has("yang") and (w.mates.yang as Mate).mode == "wait" and int(e.step) in [FETCH, BACK, MORNING]:
		(w.mates.yang as Mate).enter("follow")        # an evening saved before he learned to keep up
	_hold_in(w)
	if w.tick_n % 12 == 0:
		_signs(w)
	_people(w)


static func _go(w: World, to: int) -> void:
	var e := state(w)
	e.step = to
	e.t = 0.0


static func _wake(w: World) -> void:
	w.flags.erase("resting")
	w.clock = 160.0
	w.mains = false
	_doors(w, false)
	w.flags.lit_street = true
	for q in w.crowd:
		if q.job != "fever":
			q.gone = true
	_to_bed(w)
	for id: String in ["dorm_s", "dorm_w"]:       # the warden locks up at twelve
		(w.doors[id] as Door).latched = true
	for id: String in ["you", "cen", "man", "yang"]:
		if w.mates.has(id):
			var m: Mate = w.mates[id]
			m.pos = w.campus.open_near(Vector2({"you": 261.0, "cen": 248.6, "man": 250.6, "yang": 257.4}[id], {"you": 203.0, "cen": 203.0, "man": 203.0, "yang": 206.8}[id]) * T)
			m._prev = m.pos
			m.post = m.pos
			m.enter("stay")
	_stand_up(w)
	_go(w, AWAKE)
	w.cue("eve_night", w.player.pos)


static func bunk(w: World, id: String) -> Array:
	## Where one of the four lies: all of them while the player dozes; at twenty to three 揚塵家 kneels with a hand on the floor.
	if w.phase != "eve" or not BUNKS.has(id):
		return []
	var step: int = state(w).step
	return BUNKS[id] if step in [DOZE, SLEEP] or step == AWAKE and id != "yang" else []


static func _to_bed(w: World) -> void:
	## Somebody in every bed, except those of 206 and of the player's room.
	for i in range(w.crowd.size() - 1, -1, -1):
		if w.crowd[i].gone:
			w.crowd.remove_at(i)
	for p: Dictionary in w.campus.data.props:
		var kind := String(p.s)
		if not LIE.has(kind):
			continue
		var at := Vector2(p.x, p.y)
		var room := w.campus.zone_id(at)
		if room.length() == 4 and room.begins_with("d") and room.right(3).is_valid_int() and not room in ["d206", "d306"]:
			_resident(w, {"x": at.x / T, "y": at.y / T, "face": "l", "act": "night", "lift": LIE[kind]}, room)


static func _rise(w: World) -> void:
	for id: String in ["dorm_s", "dorm_w"]:
		(w.doors[id] as Door).latched = false
	w.flags.erase("resting")
	w.flags.erase("lit_street")
	w.clock = 390.0
	w.mains = true
	_daybreak(w)
	_doors(w, true)
	(w.doors.d206 as Door).open = true
	(w.doors.d206 as Door).slide = 1.0
	_stand_up(w)
	if w.mates.has("yang"):
		(w.mates.yang as Mate).enter("follow")
	_go(w, MORNING)
	w.cue("eve_morning", w.player.pos)


static func _stand_up(w: World) -> void:
	w.player.pos = w.campus.open_near(BED + Vector2(34, -26))
	w.player._prev = w.player.pos
	w.player.face = Vector2.UP


static func beckon(w: World) -> void:
	## The key that calls the others: tonight only 揚塵家 comes along, and he answers.
	w.cue("call", w.player.pos, {"home": false, "n": 1})
	if not w.mates.has("yang") or not int(state(w).step) in [FETCH, BACK, MORNING]:
		return
	var m: Mate = w.mates.yang
	m.enter("follow")
	m.drop_path()
	if m.pos.distance_to(w.player.pos) < 90.0:
		m.turn_to(w.player.pos - m.pos, PI)
		w.mutter(m, "yang_nod")
	else:
		w.say("yang", "yang_coming")


static func _hold_in(w: World) -> void:
	## The grounds of the dormitory are all there is tonight.
	var p := w.player
	if w.campus.region_of(p.pos) != 0:
		return
	var in_x := clampf(p.pos.x, WEST - (4.0 * T if int(state(w).step) == MORNING else 0.0), EAST)
	var at := Vector2(in_x, clampf(p.pos.y, NORTH, SOUTH))
	if at != p.pos:
		p.pos = at
		p.vel = Vector2.ZERO
		if w.tick_n % 150 < 2 or Story._once(w, "eve_gate"):
			w.mutter(p, "eve_far" if int(state(w).step) == MORNING else "eve_gate")


static func _people(w: World) -> void:
	var p := w.player
	var talked := false
	for i in range(w.crowd.size() - 1, -1, -1):
		var q := w.crowd[i]
		if q.gone:
			continue
		if q.job == "walk":
			_pace(w, q)
		elif q.job == "morning":
			q.wait -= Tune.DT
			if q.wait <= 0.0 and not q.going:
				q.post = Vector2(207.0, 97.0 + float(q.id.hash() % 90) / 18.0) * T
				q.going = true
			elif q.going and q.pos.x < WEST + 8.0 and w.campus.region_of(q.pos) == 0:
				q.gone = true
		elif not q.going:
			q.pos = q.post                # somebody who sits at a desk is not shoved across the room
		if not talked and w.time > float(state(w).get("hush", 0.0)) and w.tick_n % 170 == i * 3 % 170 and q.pos.distance_squared_to(p.pos) < 150.0 * 150.0 and w.sees(p.pos, q.pos, false):
			talked = true
			if w.rng.randf() < 0.4:
				_chatter(w, q)


static func _pace(w: World, q: Passer) -> void:
	if q.going:
		return
	q.wait -= Tune.DT
	if q.wait <= 0.0:
		q.wait = w.rng.randf_range(2.0, 7.0)
		q.post = _spot_in(w, q.room)
		q.going = true


static func _chatter(w: World, q: Passer) -> void:
	if q.job == "morning" or q.job == "ring":
		w.mutter(q, "eve_m%d" % (q.id.hash() % EveLines.MORNING.size()))
		return
	var n := w.rng.randi() % 6
	var key := ""
	var words := ""
	if q.who != "":
		if not EveLines.OWN.has(q.who):
			return
		key = "own_%s_%d" % [q.who, n]
	else:
		key = "life_%s_%d" % [_topic(w, q), n]
	words = Lines.mutter(key)
	var last: Array = state(w).get("said", [])
	if words in last:                      # nobody says what somebody has just said
		return
	last.append(words)
	if last.size() > 5:
		last.pop_front()
	state(w).said = last
	state(w).hush = w.time + 2.6           # two voices at once are enough to follow
	w.mutter(q, key)


static func _topic(w: World, q: Passer) -> String:
	## Queuing for a shower is not queuing for an egg, and one listens only where somebody plays.
	if q.job == "queue" and q.room == "d_shop":
		return "queue_shop"
	if q.job == "listen":
		if q.room in ["db_games", "dorm_court"]:
			return "cheer"
		if not w.crowd.any(func(o: Passer) -> bool: return o.room == q.room and o.job == "guitar" and not o.gone):
			return "sit_in"
	return q.job


# --------------------------------------------------------------------------
# Signs
# --------------------------------------------------------------------------
static func _signs(w: World) -> void:
	var step: int = state(w).step
	if step > MORNING or step in [DOZE, AWAKE, SLEEP]:
		return
	for q: Array in LATE_SIGNS if step == MORNING else SIGNS:
		if state(w).signs.has(q[0]) or not w.campus.in_zone(w.player.pos, q[1]):
			continue
		var at := Vector2(q[2][0], q[2][1]) * T
		if at != Vector2.ZERO and at.distance_to(w.player.pos) > 118.0:
			continue
		_see(w, q[0])


static func _see(w: World, id: String, noted := false) -> void:
	var signs: Dictionary = state(w).signs
	if signs.get(id, "") == "noted":
		return
	if not signs.has(id):
		w.mutter(w.player, "sign_" + id)
		w.cue("sign_seen", w.player.pos, {"id": id})
		w.note("sign_" + id)
	signs[id] = "noted" if noted else "seen"
	if noted:
		w.cue("sign_noted", w.player.pos, {"id": id})


# --------------------------------------------------------------------------
# What the player can do
# --------------------------------------------------------------------------
static func reach(w: World, out: Array[Dictionary]) -> void:
	var p := w.player
	var step: int = state(w).step
	if step in [DOZE, SLEEP, OVER]:
		return
	if not w._off:
		var st := w.campus.stairs_at(p.pos, 40.0)
		if not st.is_empty():
			Reach._add(w, out, "stairs", st.at, (st.at as Vector2).distance_to(p.pos), -4.0, "stairs", "stairs_up" if st.up else "stairs_down")
	if step == FETCH and COPIER.distance_to(p.pos) < NEAR + 6.0:
		Reach._add(w, out, "eve_book", COPIER, COPIER.distance_to(p.pos), -10.0, "eve_book", "eve_book")
	if BED.distance_to(p.pos) < NEAR + 6.0 and step != MORNING:
		if step == FETCH:
			Reach._add(w, out, "eve_bed", BED, BED.distance_to(p.pos), 0.0, "eve_no", "eve_bed")
		else:
			Reach._add(w, out, "eve_bed", BED, BED.distance_to(p.pos), 0.0, "", "", "eve_sleep", "eve_bed")
	for q: Array in LATE_SIGNS if step == MORNING else SIGNS:
		var at := Vector2(q[2][0], q[2][1]) * T
		if q[3] != "" and at.distance_to(p.pos) < NEAR + 4.0 and step != AWAKE:
			Reach._add(w, out, "sign_" + String(q[0]), at, at.distance_to(p.pos), 3.0, "eve_sign", "eve_look", "", "", q[0])
	Reach._doors(w, out)
	for m: Mate in w.mates.values():
		var d := m.pos.distance_to(p.pos)
		if d < NEAR and not Reach.aside(w, m):
			Reach._add(w, out, m.id, m.pos, d, 6.0, "eve_mate", "talk_" + m.id, "", "", m.id)
	for q in w.crowd:
		if q.gone or absf(q.pos.x - p.pos.x) > NEAR or absf(q.pos.y - p.pos.y) > NEAR:
			continue
		var d := q.pos.distance_to(p.pos)
		if d < NEAR and w.sees(p.pos, q.pos, false):
			Reach._add(w, out, "p_" + q.id, q.pos, d, 4.0 if q.who != "" else 10.0, "eve_chat", "chat", "", "", q.id)


static func use(w: World, verb: String, arg: Variant) -> void:
	var p := w.player
	match verb:
		"eve_book":
			_go(w, BACK)
			w.note("eve_book")
			w.cue("pick", p.pos, {"kind": "book", "id": "eve_book"})
			w.talk("eve_book_got" if w.mates.has("yang") and (w.mates.yang as Mate).pos.distance_to(p.pos) < 90.0 else "eve_book_alone")
		"eve_no":
			w.mutter(p, "eve_no_book")
		"eve_sleep":
			w.flags.resting = true
			p.vel = Vector2.ZERO
			_go(w, DOZE if int(state(w).step) == BACK else SLEEP)
		"eve_sign":
			_see(w, arg, true)
			for q: Array in SIGNS + LATE_SIGNS:
				if q[0] == arg:
					w.talk(q[3])
		"eve_mate":
			var id := "eve_" + String(arg)
			w.talk(id + String({BACK: "_back", AWAKE: "_night", MORNING: "_dawn"}.get(int(state(w).step), "")))
		"eve_shut":
			w.mutter(p, "eve_shut")
		"eve_chat":
			var q := w.passer(arg)
			if not q.job in ["sleep", "night", "fever"]:
				q.face = (p.pos - q.pos).normalized()
			var id := "eve_" + ("net" if q.who == "net_head" else q.who)
			if q.who == "net_head":
				w.note("net_eve")
			if q.who == "magician":
				w.flags.eve_magic = true
			if q.who == "washer":
				_see(w, "s4", true)
			elif q.who == "warden":
				_see(w, "s3", true)
			elif q.who == "warden_day":
				_see(w, "s10", true)
				id = "eve_s10"
			if q.who in GOT and int(state(w).step) != FETCH:
				id += "_got"
			if q.who != "" and EveLines.TALK.has(id):
				w.talk(id)
			else:
				_chatter(w, q)


static func evening(w: World) -> bool:
	return int(state(w).step) <= BACK


static func goal(w: World) -> String:
	match int(state(w).step):
		FETCH:
			return "eve_book"
		BACK:
			return "eve_bed"
		AWAKE:
			return "eve_bed" if w.flags.get("once_eve_wake", false) else "eve_night"
		MORNING:
			return "eve_out"
	return ""


static func hand_over(w: World, to: World) -> void:
	## What was seen the evening before is known on the day.
	to.flags.signs = (state(w).signs as Dictionary).duplicate()
	to.flags.eve_magic = w.is_set("eve_magic")
	for q: Dictionary in w.log_book:
		to.log_book.append(q.duplicate())
