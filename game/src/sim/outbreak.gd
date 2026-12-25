class_name Outbreak
extends RefCounted
## How it begins. No siren: a sound at the school gate, somebody kind who opens it, and then
## people who run without anybody knowing why.

const LOOK := 250.0          ## near enough to the gate to see for oneself
const WAIT := 30.0           ## seconds before it happens without the player
const BELL := 6.0
const FLICKER := 9.0
const DARK := 11.4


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
	var gate: Door = w.doors.gate
	var n := 0
	for q in w.crowd:
		if q.pos.distance_to(gate._mid) < 330.0 and not q.mode in ["act", "hit", "down"] and not q.gone:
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
	if t > BELL and Story._once(w, "bell"):
		w.flags.bell = true
		w.cue("bell", w.anchor("bus_exit") if not w.campus.anchors.has("bell") else w.anchor("bell"))
		w.say("you", "you_bell", 0.6)
	if t > FLICKER and Story._once(w, "flicker"):
		w.cue("flicker", w.player.pos)
	if t > DARK:
		w.flags.erase("bell")
		Story._blackout(w)


static func rise(w: World, q: Passer) -> void:
	## Somebody who was bitten gets up again. The street outside sends one less.
	q.gone = true
	var s := Setup._sick(w, "field", q.pos)
	s.look = q.look
	s.role = q.role
	s.face = q.face
	s.enter("rise")
	var last: Sick = null
	for k in w.sick:
		if k.delay > 0.0 and k.group != "street" and (last == null or k.delay > last.delay):
			last = k
	if last != null:
		s.group = last.group
		s.home = last.home
		s.calm_post = last.calm_post
		w.sick.erase(last)
	w.cue("turned_one", s.pos, {"n": s.n, "who": q.id})
