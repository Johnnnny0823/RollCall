class_name Kinds
extends RefCounted
## What becomes of some of them after a night or two. runner: faster than anybody, for five seconds.
## wailer: does not chase at first, it calls. breaker: hardly notices a blow and goes through doors.

const OF := {
	"runner": {"hp": 9.0, "pace": 1.47, "knock": 1.1, "door": 1.0},
	"wailer": {"hp": 8.0, "pace": 0.9, "knock": 1.0, "door": 0.7},
	"breaker": {"hp": 30.0, "pace": 0.82, "knock": 0.35, "door": 3.0},
}
const PLAIN := {"hp": Tune.SICK_HP, "pace": 1.0, "knock": 1.0, "door": 1.0}


static func of(s: Sick) -> Dictionary:
	return OF.get(s.kind, PLAIN)


static func make(s: Sick, kind: String) -> void:
	s.kind = kind
	s.hp = OF[kind].hp


static func wave(day: int, n: int) -> Array:
	## Who leads the groups of the later nights. A breaker counts for two, see Days._send().
	if day <= 2:
		return [["runner"], ["wailer", "breaker"]][mini(n, 1)]
	return [["runner", "runner"], ["breaker", "wailer"], ["breaker", "runner", "wailer"]][mini(n, 2)]


static func roam(w: World) -> void:
	## A night later some of those out on the grounds are no longer what they were.
	var want: Array = {2: ["runner"], 3: ["runner", "wailer", "breaker"]}.get(w.day, ["runner", "wailer", "breaker", "runner"])
	for s in w.sick:
		if want.is_empty():
			return
		if s.group == "far" and s.kind == "" and s.role == "" and s.tag == "" and s.pos.distance_to(w.player.pos) > 500.0:
			make(s, want.pop_front())
			if w.day == 2 and s.kind == "runner" and Sports.seven(w) == null and not w.is_set("seven_down"):
				s.role = "seven"           # the fastest one of the afternoon


static func meet(w: World) -> void:
	## The first look at each kind.
	for s in w.sick:
		if s.role == "seven" and s.kind == "runner" and s.delay <= 0.0 and not w.is_set("met_seven") and s.pos.distance_to(w.player.pos) < 260.0 and w.shows(s):
			w.flags.met_seven = true
			w.flags.met_runner = true
			w.mutter(w.player, "met_seven_ran" if w.flags.has("ran") else "met_seven")
			w.note("met_seven_ran" if w.flags.has("ran") else "met_seven")
			w.note("met_runner")
			return
		if s.kind == "" or s.delay > 0.0 or w.is_set("met_" + s.kind) or s.pos.distance_to(w.player.pos) > 260.0 or not w.shows(s):
			continue
		w.flags["met_" + s.kind] = true
		w.mutter(w.player, "met_" + s.kind)
		w.note("met_" + s.kind)
		return


static func step(w: World, s: Sick, dt: float) -> bool:
	## Modes only they have, and the two states anybody can be put into. True = nothing else to do.
	s.cool = maxf(0.0, s.cool - dt)
	s.blind = maxf(0.0, s.blind - dt)
	match s.mode:
		"ablaze":
			s.burn -= dt
			s.hp -= Tune.SICK_HP / Tune.BURN_SICK * dt * maxf(1.0, float(of(s).hp) / Tune.SICK_HP)
			if s.t > s.wait:
				s.wait = s.t + w.rng.randf_range(0.3, 0.8)
				s.goal = s.pos + Vector2.from_angle(w.rng.randf() * TAU) * 90.0
			s.vel = s.vel.lerp((s.goal - s.pos).normalized() * 92.0, 0.12)
			s.turn_to(s.vel, 0.3)
			if s.hp <= 0.0 or s.burn <= 0.0:
				s.hp = 0.0
				Infected._die(w, s, false)
			return true
		"dazed":           # powder in the eyes: it turns on the spot and grabs at nothing
			s.vel = s.vel.move_toward(Vector2.ZERO, 4.0)
			s.face = s.face.rotated(sin(s.t * 5.0 + s.n) * 0.06)
			if s.blind <= 0.0:
				Infected._search(w, s)
			return true
		"wail":
			Walk.brake(s)
			if s.t >= 0.6 and s.t - dt < 0.6:
				w.cue("wail", s.pos, {"n": s.n})
				w.noise(s.pos, Tune.L_WAIL, "wail", "sick")
			if s.t > 2.2:
				s.enter("chase")
				s.drop_path()
			return true
		"pant":
			Walk.brake(s)
			if s.t > 3.0:
				if s.tgt != "" and s.unseen < Tune.MEMORY:
					set_off(w, s)
				else:
					Infected._search(w, s)
			return true
	return false


static func spotted(w: World, s: Sick) -> void:
	## Somebody new was seen: called right after it began to chase.
	if s.kind == "wailer" and s.cool <= 0.0:
		s.cool = 16.0
		s.enter("wail")
	elif s.kind == "runner":
		set_off(w, s)


static func set_off(w: World, s: Sick) -> void:
	s.burst = Tune.BURST
	s.enter("chase")
	s.drop_path()
	w.cue("sprint", s.pos, {"n": s.n})


static func tired(w: World, s: Sick, dt: float) -> bool:
	## A runner in the middle of a chase: out of breath?
	if s.kind != "runner":
		return false
	s.burst -= dt
	if s.burst > 0.0:
		return false
	s.enter("pant")
	w.cue("pant", s.pos, {"n": s.n})
	return true
