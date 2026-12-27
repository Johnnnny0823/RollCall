class_name Sports
extends RefCounted
## The sports day on the main field, all afternoon: a hundred metres, tug of war, a relay over two laps, and again from the
## beginning. Whoever wants to can run the third leg for the yellow team. Everything is decided by the
## number of the event and the seed, so that it takes nothing from the dice of the rest of the world.
## When the sirens start the announcer takes them for the starting gun.
## w.flags.sport = {ev, t, n, teams, ...}

const T := 16.0
const MID := Vector2(176.5, 24.6)        ## middle of the oval, in tiles
const STRAIGHT := 9.5                    ## half the length of the straight sides
const R := 12.0                          ## the line everything is measured along
const LANES := [11.2, 12.4, 13.6]
const HALF := (STRAIGHT * 2.0 + PI * R) * T          ## one leg: half a lap
const ORDER := ["relay", "tug", "dash"]
const READY := 15.0                      ## seconds from the call to the gun
const AFTER := 9.0                       ## and from the result to the next call
const HAND := 30.0                       ## near enough to pass the baton
const PATIENCE := 7.0                    ## seconds the runner before stands there and shouts
const GIVE_UP := 32.0
const LIMBER := 10.0                     ## breath more, until the first night is over
const DASH_FROM := 160.0
const DASH_TO := 193.0
const CAP := Vector2(173.2, 33.0)
const CALLER := Vector2(191.0, 31.4)
const TUG := Vector2(176.5, 12.5)
## id, look, role, where they wait. y yellow, b blue, r red; t and u the two ends of the rope; j the ones with the pompoms
const TEAMS := [["y0", "y1", "y2", "seven"], ["b0", "b1", "b2", "b3"], ["r0", "r1", "r2", "r3"]]
const RUNNERS := ["seven", "b3", "r3", "b1", "r1"]          ## the hundred metres, from the inner lane outwards
const PACE := {"y0": 101.0, "y1": 103.0, "y2": 101.0, "seven": 121.0}


# --------------------------------------------------------------------------
# The line around the field
# --------------------------------------------------------------------------
static func lap(u: float, r := R) -> Vector2:
	## Where one is after u laps (px). It starts in the middle of the southern straight and goes east.
	var d := fposmod(u, 1.0) * 2.0 * (STRAIGHT * 2.0 + PI * R)
	var bend := PI * R
	if d < STRAIGHT:
		return (MID + Vector2(d, r)) * T
	d -= STRAIGHT
	if d < bend:
		return (MID + Vector2(STRAIGHT, 0) + Vector2.from_angle(PI / 2.0 - d / R) * r) * T
	d -= bend
	if d < STRAIGHT * 2.0:
		return (MID + Vector2(STRAIGHT - d, -r)) * T
	d -= STRAIGHT * 2.0
	if d < bend:
		return (MID + Vector2(-STRAIGHT, 0) + Vector2.from_angle(-PI / 2.0 - d / R) * r) * T
	return (MID + Vector2(-STRAIGHT + d - bend, r)) * T


static func along(p: Vector2) -> Vector2:
	## The other way round: x = laps from the start, y = distance from the middle line of the field in tiles.
	var q := p / T - MID
	var whole := 2.0 * (STRAIGHT * 2.0 + PI * R)
	if absf(q.x) <= STRAIGHT:
		return Vector2(fposmod((q.x if q.y > 0.0 else STRAIGHT * 2.0 + PI * R - q.x) / whole, 1.0), absf(q.y))
	var side := q - Vector2(signf(q.x) * STRAIGHT, 0)
	var turn := (PI / 2.0 - side.angle()) if q.x > 0.0 else fposmod(-PI / 2.0 - side.angle(), TAU)
	return Vector2(((STRAIGHT if q.x > 0.0 else STRAIGHT * 3.0 + PI * R) + clampf(turn, 0.0, PI) * R) / whole, side.length())


# --------------------------------------------------------------------------
# People
# --------------------------------------------------------------------------
static func fill(w: World) -> void:
	w.flags.sport = {"ev": "", "t": 0.0, "n": -1}
	for q in w.crowd:                    # nobody stands about in the lanes today
		if q.mode == "stand" and q.kin == "" and _in_lanes(q.pos):
			q.pos = _aside(w, q.pos)
			q.post = q.pos
			q._prev = q.pos
	for i in 4:
		_one(w, "y%d" % i if i < 3 else "seven", 31, "seven" if i == 3 else "")
		_one(w, "b%d" % i, 30)
		_one(w, "r%d" % i, 14)
	for i in 4:
		_one(w, "t%d" % i, [21, 24, 4, 22][i])
		_one(w, "u%d" % i, [26, 18, 23, 1][i])
	for i in 3:
		_one(w, "j%d" % i, 23, "cheer")
	_one(w, "cap", 14, "runner_head")
	_one(w, "caller", 17, "caller")
	Fair.number(w)


static func _one(w: World, id: String, look: int, who := "") -> void:
	var q := Passer.new()
	q.id = "sp_" + id
	q.look = look
	q.who = who if who != "" else ("tug" if id[0] in ["t", "u"] else "athlete")
	q.role = who if who in ["seven", "cheer"] else ""
	q.pos = w.campus.open_near(rest(id))
	q.post = q.pos
	q._prev = q.pos
	q.speed = 74.0
	q.enter("act")
	q.anim = "idle"
	w.crowd.append(q)


static func rest(id: String) -> Vector2:
	match id:
		"cap":
			return CAP * T
		"caller":
			return CALLER * T
	var i := id.right(1).to_int() if id != "seven" else 3
	match id[0]:
		"j":
			return Vector2(186.2 + i * 1.5, 33.2 - (i % 2) * 0.8) * T
		"t":
			return Vector2(170.0 + i * 1.3, 17.0) * T
		"u":
			return Vector2(178.0 + i * 1.3, 17.0) * T
		"b":
			return Vector2(160.6 + i * 1.5, 30.6) * T
		"r":
			return Vector2(161.2 + i * 1.5, 32.0) * T
	return Vector2(174.8 + i * 1.3, 32.4) * T


static func _in_lanes(p: Vector2) -> bool:
	var a := along(p)
	return a.y > 9.6 and a.y < 14.9


static func _aside(w: World, p: Vector2) -> Vector2:
	var u := along(p).x
	for r: float in [16.2, 8.6, 17.4, 7.4]:
		var to := lap(u, r)
		if w.fits(to, 6.0) and w.campus.in_zone(to, "stadium"):
			return to
	return w.campus.open_near(lap(u, 8.0))


static func who(w: World, id: String) -> Passer:
	return w.passer("sp_" + id)


# --------------------------------------------------------------------------
# The afternoon
# --------------------------------------------------------------------------
static func step(w: World) -> void:
	if not w.flags.has("sport"):          # also in a game that was saved before there was a sports day
		fill(w)
	var e: Dictionary = w.flags.sport
	e.t = float(e.t) + Tune.DT
	match e.ev:
		"relay":
			_relay(w, e)
		"tug":
			_tug(w, e)
		"dash":
			_dash(w, e)
		_:
			if e.t > 1.0:
				_next(w, ORDER[posmod(int(e.n) + 1, ORDER.size())])
	if w.tick_n % 40 == 0:
		_cheer(w, e)


static func _next(w: World, ev: String) -> void:
	var e: Dictionary = w.flags.sport
	var keep: Dictionary = {}
	if e.has("last"):
		keep.last = e.last
	e.clear()
	e.merge({"ev": ev, "t": 0.0, "n": int(w.flags.get("sport_n", -1)) + 1})
	w.flags.sport_n = e.n
	e.merge(keep)
	for q in w.crowd:
		if q.id.begins_with("sp_") and q.mode == "race":
			q.enter("act")
	match ev:
		"relay":
			e.teams = [{"u": 0.0, "leg": 0}, {"u": 0.0, "leg": 0}, {"u": 0.0, "leg": 0}]
			for k in 3:
				_send(w, TEAMS[k][0], lap(-0.004, LANES[k]))
				_send(w, TEAMS[k][1], lap(0.496, LANES[k]))
				_send(w, TEAMS[k][2], lap(-0.012, 9.2 - k * 0.9))
				_send(w, TEAMS[k][3], lap(0.488, 9.2 - k * 0.9))
		"tug":
			for i in 4:
				_send(w, "t%d" % i, (TUG - Vector2(2.4 + i * 1.15, 0)) * T)
				_send(w, "u%d" % i, (TUG + Vector2(2.4 + i * 1.15, 0)) * T)
		"dash":
			for i in RUNNERS.size():
				_send(w, RUNNERS[i], Vector2(DASH_FROM, 35.0 + i * 0.95) * T)
	_call(w, "call_" + ev)


static func _send(w: World, id: String, to: Vector2) -> void:
	var q := who(w, id)
	if q == null or q.gone or not q.mode in ["act", "race"]:
		return
	q.enter("act")
	q.anim = "idle"
	q.post = w.campus.open_near(to)
	q.going = true
	q.drop_path()


static func _home(w: World, ids: Array) -> void:
	for id: String in ids:
		_send(w, id, rest(id))


static func _call(w: World, key: String) -> void:
	## The announcer has a microphone, but only the loudspeakers of the field are connected to it.
	if w.player.pos.distance_to(MID * T) < 780.0 and w.campus.region_of(w.player.pos) == 0:
		w.cue("fair_pa", CALLER * T, {"key": "race_" + key})


static func _at(e: Dictionary, sec: float) -> bool:
	return float(e.t) >= sec and float(e.t) - Tune.DT < sec


static func _gun(w: World, at: Vector2) -> void:
	w.cue("gun", at)


static func _pace(w: World, e: Dictionary, id: String) -> float:
	## The same person is not always equally fast.
	var luck := float(absi(hash([w.seed_value, int(e.n), id])) % 1000) / 1000.0
	return float(PACE.get(id, 105.0)) + luck * (4.0 if PACE.has(id) else 6.0)


static func _drive(q: Passer, to: Vector2) -> void:
	## Their feet follow the line; Visitors.step moves them.
	if q.mode != "race":
		q.enter("race")
		q.going = false
		q.drop_path()
	q.vel = (to - q.pos).limit_length(3.4) / Tune.DT
	q.turn_to(q.vel, 0.5)


static func _halt(q: Passer) -> void:
	if q.mode == "race":
		q.enter("act")
		q.anim = "idle"
		q.going = false
		q.post = q.pos


# --------------------------------------------------------------------------
# Relay
# --------------------------------------------------------------------------
static func _relay(w: World, e: Dictionary) -> void:
	if _at(e, READY - 3.0):
		_call(w, "ready")
	if _at(e, READY):
		_gun(w, lap(0.0))
	if e.t < READY:
		return
	for k in 3:
		var team: Dictionary = e.teams[k]
		if team.has("done"):
			continue
		if k == 0 and int(team.leg) == 2 and e.get("join", false):
			_yours(w, e, team)
		else:
			_leg(w, e, k, team)
		if team.has("done") and not team.has("lost"):
			var n: int = e.teams.filter(func(q: Dictionary) -> bool: return q.has("done") and not q.has("lost")).size()
			if n == 1:
				_call(w, "won_%d" % k)
			if k == 0:
				_result(w, e, n)
	if e.teams.all(func(q: Dictionary) -> bool: return q.has("done")) and not e.has("end"):
		e.end = e.t
		for k in 3:
			_home(w, TEAMS[k])
	if e.has("end") and float(e.t) > float(e.end) + AFTER:
		_next(w, "tug")


static func _leg(w: World, e: Dictionary, k: int, team: Dictionary) -> void:
	var leg: int = team.leg
	var q := who(w, TEAMS[k][leg])
	if q == null or q.gone:
		team.done = e.t
		team.lost = true
		return
	var before := float(team.u)
	team.u = before + _pace(w, e, TEAMS[k][leg]) * Tune.DT / HALF
	var end := float(leg + 1) + (0.03 if leg == 3 else 0.0)       # the chequered line is a little way past the start
	if team.u >= end:
		team.u = end
		_halt(q)
		if leg == 3:
			team.done = e.t
			return
		if k == 0 and leg == 1 and e.get("join", false):          # the next one is the player
			team.leg = 2
			team.wait = 0.0
			return
		_pass(w, k, team)
		return
	_drive(q, lap(float(team.u) / 2.0, LANES[k]))


static func _pass(w: World, k: int, team: Dictionary) -> void:
	var leg: int = int(team.leg) + 1
	team.leg = leg
	team.u = float(leg)
	w.cue("baton", lap(leg / 2.0, LANES[k]), {"team": k})
	if leg < 3:                        # the one after that steps into the lane
		_send(w, TEAMS[k][leg + 1], lap((leg + 1) / 2.0 - 0.004, LANES[k]))


static func _yours(w: World, e: Dictionary, team: Dictionary) -> void:
	## The third leg, on the player's own feet: from the southern straight to the northern one, on the track.
	var p := w.player
	var a := along(p.pos)
	if not team.has("run"):
		team.wait = float(team.wait) + Tune.DT
		var giver := who(w, "y1")
		var at := giver.pos if giver != null else lap(0.0, LANES[0])
		if p.pos.distance_to(at) < HAND and p.grab == "":
			team.run = 0.0
			team.since = e.t
			e.good = p.vel.length() > 40.0
			w.cue("baton", p.pos, {"team": 0, "mine": true})
			_send(w, "seven", lap(0.496, LANES[0]))
			_home(w, ["y1"])
			if e.good:
				w.mutter(p, "race_good")
		elif team.wait > PATIENCE:
			e.join = false                 # nobody came: the substitute runs after all
			w.mutter(giver if giver != null else p, "race_sub")
			_pass(w, 0, {"leg": 1, "u": 2.0})
			team.leg = 2
			team.u = 2.0
			_home(w, ["y1"])
		elif w.tick_n % 130 == 5 and giver != null:
			w.mutter(giver, "race_here")
		return
	var ahead := fposmod(a.x - float(team.run) + 0.5, 1.0) - 0.5
	if a.y > 8.8 and a.y < 15.6 and ahead > 0.0 and ahead < 0.05:
		team.run = a.x
	team.u = 2.0 + clampf(float(team.run) * 2.0, 0.0, 0.99)
	var next := who(w, "seven")
	var gone: float = float(e.t) - float(team.since)
	if next != null and float(team.run) > 0.44 and p.pos.distance_to(next.pos) < HAND:
		team.leg = 3
		team.u = 3.0
		e.ran = gone
		w.cue("baton", p.pos, {"team": 0, "mine": true})
		w.mutter(next, "race_thanks")
	elif gone > GIVE_UP or p.pos.distance_to(MID * T) > 30.0 * T:
		team.done = e.t
		team.lost = true
		e.join = false
		e.quit = true
	elif w.tick_n % 90 == 0 and (a.y <= 8.8 or ahead >= 0.05):
		w.mutter(p, "race_track")


static func _result(w: World, e: Dictionary, place: int) -> void:
	## Winning or losing: whoever has run has warm legs tonight, and knows the people from the track.
	if not e.has("ran"):
		return
	e.last = place
	w.note("ran_won" if place == 1 else "ran_lost", {"n": place})
	if not w.flags.has("ran"):
		w.player.limber = LIMBER
		w.player.stamina_max = minf(w.player.air_max(), w.player.stamina_max + LIMBER)
	w.flags.ran = mini(place, int(w.flags.get("ran", 9)))
	w.cue("limber", w.player.pos, {"place": place})


static func join(w: World) -> void:
	## Only when there is still time to get into position; otherwise there is a new race for it.
	var e: Dictionary = w.flags.sport
	if e.ev != "relay" or float(e.t) > READY - 8.0:
		_next(w, "relay")
	w.flags.sport.join = true
	w.flags.sport.erase("last")
	_home(w, ["y2"])


static func can_join(w: World) -> bool:
	return w.phase == "day" and not w.is_set("closing") and not w.is_set("strange") and w.player.grab == "" and not w.flags.get("sport", {}).get("join", false)


static func goal(w: World) -> String:
	## What the player has promised to do right now, "" = nothing.
	var e: Dictionary = w.flags.get("sport", {})
	if w.phase != "day" or e.get("ev", "") != "relay" or not e.get("join", false):
		return ""
	var team: Dictionary = e.teams[0]
	if team.has("done") or int(team.leg) > 2:
		return ""
	return "race_run" if team.has("run") else "race_wait"


static func mark(w: World) -> Vector2:
	## Where they have to be for it.
	match goal(w):
		"race_wait":
			return lap(0.0, LANES[0])
		"race_run":
			return lap(0.5, LANES[0])
	return Vector2.INF


# --------------------------------------------------------------------------
# Tug of war, and a hundred metres
# --------------------------------------------------------------------------
static func _tug(w: World, e: Dictionary) -> void:
	if _at(e, READY):
		_gun(w, TUG * T)
		for i in 4:
			for id: String in ["t%d" % i, "u%d" % i]:
				var q := who(w, id)
				if q != null and not q.gone:
					q.anim = "work"
					q.going = false
					q.face = Vector2.RIGHT if id[0] == "t" else Vector2.LEFT
	if e.t < READY or e.has("end"):
		if e.has("end") and float(e.t) > float(e.end) + AFTER:
			_next(w, "dash")
		return
	var t: float = float(e.t) - READY
	var side := 1.0 if absi(hash([w.seed_value, int(e.n), "tug"])) % 2 == 0 else -1.0
	e.pull = sin(t * 0.9) * 0.9 + sin(t * 2.3) * 0.25 + side * maxf(0.0, t - 8.0) * 0.5
	if t > 1.0 and w.tick_n % 60 == 0:
		w.mutter(who(w, "t0" if w.tick_n % 120 == 0 else "u0"), "race_pull")
	for i in 4:
		for k: float in [-1.0, 1.0]:
			var q := who(w, ("t%d" if k < 0.0 else "u%d") % i)
			if q != null and q.mode == "act" and not q.going:
				q.vel = ((TUG + Vector2(k * (2.4 + i * 1.15) + float(e.pull), 0)) * T - q.pos).limit_length(0.8) / Tune.DT * 0.2
				q.pos += q.vel * Tune.DT
				q.vel = Vector2.ZERO
	if absf(float(e.pull)) > 2.6:
		e.end = e.t
		_call(w, "tug_%d" % (0 if e.pull < 0.0 else 1))
		for i in 4:
			_home(w, ["t%d" % i, "u%d" % i])


static func _dash(w: World, e: Dictionary) -> void:
	if _at(e, READY - 3.0):
		_call(w, "ready")
	if _at(e, READY):
		_gun(w, Vector2(DASH_FROM, 34.0) * T)
	if e.has("end"):
		if float(e.t) > float(e.end) + AFTER:
			_next(w, "relay")
		return
	if e.t < READY:
		return
	var t: float = float(e.t) - READY
	var still := false
	for i in RUNNERS.size():
		var q := who(w, RUNNERS[i])
		if q == null or q.gone:
			continue
		var x := DASH_FROM * T + _pace(w, e, RUNNERS[i]) * 1.08 * maxf(0.0, t - 0.14 * (1.0 - exp(-t * 3.0)))
		var over := x - DASH_TO * T
		if over > 0.0 and not e.has("won"):
			e.won = RUNNERS[i]
			_call(w, "dash_7" if RUNNERS[i] == "seven" else "dash_x")
		if over < 46.0:                  # nobody stops dead on the line
			still = true
			_drive(q, Vector2(x, (35.0 + i * 0.95) * T))
		else:
			_halt(q)
	if not still:
		e.end = e.t
		_home(w, RUNNERS)


static func _cheer(w: World, e: Dictionary) -> void:
	var on: bool = float(e.t) > READY and not e.has("end")
	for i in 3:
		var q := who(w, "j%d" % i)
		if q != null and q.mode == "act":
			q.anim = "dance" if on or i == int(e.t / 9.0) % 4 else "idle"
			q.face = Vector2.DOWN
	var c := who(w, "caller")
	if c != null and c.mode == "act":
		c.face = Vector2.DOWN
	if not on or w.player.pos.distance_to(MID * T) > 700.0 or w.tick_n % 80 != 0:
		return
	var near: Array[Passer] = []
	for q in w.crowd:
		if q.mode == "stand" and q.kind != "child" and not q.gone and q.pos.distance_to(w.player.pos) < 260.0 and w.campus.in_zone(q.pos, "stadium"):
			near.append(q)
	if not near.is_empty():
		var n: int = w.tick_n / 80
		w.mutter(near[n * 7 % near.size()], "race_yell%d" % (n % 6))


# --------------------------------------------------------------------------
# When it starts
# --------------------------------------------------------------------------
static func siren(w: World) -> void:
	## They hear the bell and run, because that is what they have been waiting for. A few seconds later they run in earnest.
	var t := w.phase_t
	if t > Outbreak.BELL + 1.5 and Story._once(w, "race_siren"):
		w.cue("fair_pa", w.anchor("bell"), {"key": "race_siren"})
	if t < Outbreak.BELL or w.is_set("race_over"):
		return
	var ran := t - Outbreak.BELL
	for k in 3:
		for i in 4:
			var q := who(w, TEAMS[k][i])
			if q == null or q.gone or not q.mode in ["act", "race"]:
				continue
			if ran > 5.0:
				_let_go(w, q)
			else:
				_drive(q, q.pos + Vector2(_pace(w, w.flags.get("sport", {"n": 0}), TEAMS[k][i]) * Tune.DT, 0) if ran > 0.4 + 0.1 * i else q.pos)
	if ran > 5.0:
		for q in w.crowd:
			if q.id.begins_with("sp_") and q.mode in ["act", "race"]:
				_let_go(w, q)
		w.flags.race_over = true
		w.flags.erase("sport")


static func _let_go(w: World, q: Passer) -> void:
	q.enter("stand")
	q.post = q.pos
	q.going = false
	if q.role == "seven":
		q.fate = "lost"
	Visitors.run(w, q)


static func seven(w: World) -> Sick:
	## The second evening: the fastest one of the afternoon. Not if the player has already met them.
	if w.is_set("seven_down"):
		return null
	for s in w.sick:
		if s.role == "seven":
			return s
	return null


# --------------------------------------------------------------------------
# Talking to them
# --------------------------------------------------------------------------
static func reach(w: World, out: Array[Dictionary]) -> void:
	if w.phase != "day":
		return
	for q in w.crowd:
		if q.gone or q.mode != "act" or not q.id.begins_with("sp_"):
			continue
		var d := q.pos.distance_to(w.player.pos)
		var cap := q.who == "runner_head"
		if d < (36.0 if cap else 26.0):          # the captain is the one people come for
			Reach._add(w, out, "p_" + q.id, q.pos, d, -9.0 if cap else 9.0, "sport", "chat", "", "", q.id)


static func meet(w: World, id: String) -> void:
	var q := w.passer(id)
	if q == null:
		return
	q.face = (w.player.pos - q.pos).normalized()
	var e: Dictionary = w.flags.get("sport", {})
	match q.who:
		"runner_head":
			if e.has("ran") and not e.has("last"):
				w.mutter(q, "race_last")
			elif e.get("join", false) and not e.has("ran"):
				w.talk("race_wait")
			elif e.has("last"):
				w.talk("race_won" if int(e.last) == 1 else "race_lost")
				e.erase("last")
			elif e.has("ran"):
				w.mutter(q, "race_rest")
			elif e.get("quit", false):
				w.talk("race_quit")
				e.erase("quit")
			elif not can_join(w):
				w.talk("race_busy")
			else:
				w.talk("race_again" if w.flags.has("ran") else "race_ask")
		"seven":
			w.talk("race_seven2" if w.flags.has("ran") else "race_seven")
		"caller":
			w.talk("race_caller")
		"cheer":
			Clubs.cheer(w)
		_:
			var n := (absi(q.id.hash()) + int(w.time / 15.0)) % 4
			w.mutter(q, "race_%s%d" % [q.who, n])


static func picked(w: World, v: String) -> void:
	if v == "yes" and can_join(w):
		join(w)
