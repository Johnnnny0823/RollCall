class_name Outbreak
extends RefCounted
## How it begins. No siren: a sound at the school gate, somebody kind who opens it, and then
## people who run without anybody knowing why.

const LOOK := 250.0          ## near enough to the gate to see for oneself
const WAIT := 30.0           ## seconds before it happens without the player
## Seconds after the scene at the gate. By the time the lights go out nobody knows any more which way is right.
const IN := 1.6              ## the next ones come through the gate, one after the other
const WRONG := 3.0           ## the loudspeaker sends everybody to the east gate
const BELL := 5.0
const CRASH := 8.0
const BLAZE := 12.0
const WRONG_2 := 16.0
const FLICKER := 21.0
const DARK := 24.0
const INSIDE := 7           ## that many of them in the old quad before it is dark, no more


static func odd(w: World, n: int) -> void:
	w.cue("odd", (w.doors.gate as Door)._mid, {"n": n})


static func strange(w: World) -> void:
	## Everybody has packed up, and the sound at the gate does not stop.
	w.flags.strange = true
	w.flags.strange_t = 0.0
	odd(w, 3)
	var cen: Mate = w.mates.cen
	if cen.pos.distance_to(w.player.pos) < 130.0 and w.sees(w.player.pos, cen.pos, false):
		w.talk("strange")
	else:
		w.say("cen", "cen_strange", 1.2)


static func step_day(w: World) -> void:
	if not w.is_set("strange") or w.flags.has("cut"):
		return
	w.clock = minf(1079.0, w.clock + Tune.DT * 0.2)
	var t: float = Story._add(w, "strange_t", Tune.DT)
	var gate: Door = w.doors.gate
	if t > 14.0 and Story._once(w, "odd_again"):
		odd(w, 2)
	var near := w.player.pos.distance_to(gate._mid)
	if t > 2.5 and w.tick_n % 10 == 0 and (t > WAIT or (near < LOOK and w.sees(w.player.pos, gate._mid + Vector2(-20, 0), false))):
		Cuts.start(w, "gate")


static func panic(w: World) -> void:
	## The scene at the gate is over and the player has their legs back.
	w.phase = "siren"
	w.phase_t = 0.0
	w.clock = maxf(w.clock, 1078.0)
	for k: String in ["closing", "strange", "strange_t"]:
		w.flags.erase(k)
	w.note("placed", {"place": w.flags.get("place", "none")})
	w.note("gate_opened")
	Clubs.outbreak(w)
	Pals.outbreak(w)
	var gate: Door = w.doors.gate
	var main: Door = w.doors.main_gate
	if not main.broken and not main.open:         # somebody had the sense to open the big one
		main.latched = false
		main.open = true
		w._dirty = true
		w.cue("door", main._mid, {"id": main.id, "open": true, "quiet": false, "who": "scene"})
	var south: Door = w.doors.gate_s
	if not south.broken:
		south.latched = false
		south.open = true
		w._dirty = true
	Visitors.fates(w)
	var n := 0
	for q in w.crowd:
		if q.pos.distance_to(gate._mid) < 330.0 and not q.mode in ["act", "race", "hit", "down"] and not q.gone:
			q.drop_path()
			if w.sees(q.pos, gate._mid + Vector2(-20, 0), false):
				Visitors.run(w, q)
				n += 1
	w.cue("panic", gate._mid, {"n": n})
	w.cue("save", w.player.pos, {"slot": "crisis"})
	if not w.is_set("did_cen"):
		w.say("cen", "cen_siren", 0.8)


static func step(w: World) -> void:
	var t := w.phase_t
	Sports.siren(w)
	if t > IN and w.tick_n % 80 == 0:
		_let_in(w)
	if t > WRONG and Story._once(w, "wrong_1"):
		w.cue("fair_pa", w.anchor("bell"), {"key": "wrong_0"})
	if t > BELL and Story._once(w, "bell"):
		w.flags.bell = true
		w.cue("bell", w.anchor("bell"))
		w.say("you", "you_bell", 0.6)
	if t > CRASH and Story._once(w, "crash"):
		crash(w)
	if t > BLAZE and Story._once(w, "blaze"):
		blaze(w)
	if t > WRONG_2 and Story._once(w, "wrong_2"):
		w.cue("fair_pa", w.anchor("bell"), {"key": "wrong_1"})
	if t > FLICKER and Story._once(w, "flicker"):
		w.cue("flicker", w.player.pos)
	if t > DARK:
		w.flags.erase("bell")
		Story._blackout(w)
		EastLife.overnight(w)


static func _let_in(w: World) -> void:
	## Those who were pressing against the gate. They count among the ones the night would have brought.
	var inside := 0
	for s in w.sick:
		if s.delay <= 0.0 and s.group != "street" and s.pos.x < 88.0 * 16.0 and s.pos.y < 47.0 * 16.0:
			inside += 1
	if inside >= INSIDE:
		return
	for s in w.sick:
		if s.group != "street":
			continue
		s.delay = 0.0
		s.group = "field"
		s.calm_post = ""
		s.home = Vector2(w.rng.randf_range(46.0, 58.0), w.rng.randf_range(17.0, 20.0)) * 16.0
		s.heat = 0.0
		s.beat = 0.0
		s.wait = 0.0
		if not Infected._next(w, s):
			s.enter("enter")
		return


static func crash(w: World) -> void:
	## Somebody tried to get away by car, down the street the others were coming up.
	var at := w.anchor("crash")
	w.flags.crash = [at.x, at.y]
	w._dirty = true
	w.cue("crash", at)
	w.noise(at, Tune.L_CAR_CRASH, "alarm", "car")
	for x: float in [-30.0, 4.0, 26.0]:
		w.mark("glass", at + Vector2(x, 8.0 + absf(x) * 0.2))
	var some: Array = w.campus.data.get("cars", []).duplicate()
	some.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a.x, a.y).distance_to(at) < Vector2(b.x, b.y).distance_to(at))
	for i in mini(2, some.size()):
		if Cars.set_off(w, some[i]):
			w.flags.alarms[some[i].id] = FLICKER - CRASH - 1.0      # over before the others come up the street, or they would all stop there


static func blaze(w: World) -> void:
	## The gas cooker of a stall that nobody is standing behind any more: one in the courtyard, where one can see
	## it from everywhere, and one far away for the glow in the sky.
	var near := ""
	var far := ""
	var a := w.anchor("cen_b")
	for q: Dictionary in w.campus.data.get("burn", []):
		var d := Vector2(q.x, q.y).distance_to(a)
		if near == "" or d < Vector2(Fires.can(w, near).x, Fires.can(w, near).y).distance_to(a):
			near = q.id
		if d > 900.0 and (far == "" or w.rng.randf() < 0.3):
			far = q.id
	for id: String in [near, far]:
		if id != "":
			Fires.light(w, id)


static func rise(w: World, q: Passer, late := false) -> bool:
	## Somebody who was bitten gets up again. The street outside sends one less, so that the night stays
	## as hard as it was meant to be. False when there is nobody left to take the place of.
	if q.kind == "child":
		return false
	var last: Sick = null
	var side := East.here(w, q.pos)          # the new campus and the old one do not lend each other anybody
	for k in w.sick:
		if side != East.here(w, k.pos):
			continue
		if k.delay > 0.0 and k.group != "street" and k.role == "" and (last == null or k.delay > last.delay):
			last = k
	if w.phase == "night" and last == null and q.role == "":
		var far := 640.0 if late else 420.0
		for k in w.sick:
			var d := k.pos.distance_to(w.player.pos)
			if side == East.here(w, k.pos) and k.group != "wave" and k.tgt == "" and k.tag == "" and k.role == "" and k.kind == "" and d > far and not w.shows(k):
				far = d
				last = k
		if last == null:
			return false
	q.gone = true
	var s := Setup._sick(w, "field", q.pos)
	s.look = q.look
	s.role = q.role
	s.face = q.face
	s.enter("rise")
	if last != null:
		s.group = last.group
		s.home = last.home
		s.calm_post = last.calm_post
		if late:
			s.home = s.pos
			s.calm_post = ""
		w.sick.erase(last)
	w.cue("turned_one", s.pos, {"n": s.n, "who": q.id})
	return true
