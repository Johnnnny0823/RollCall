class_name Baby
extends RefCounted
## A pram that stands where nobody would leave one, and the man who did.
## flags.baby = {state, hush, t}; state: wait (nobody has heard it yet), cry, held, home, gone.
## Nothing is ever shown to happen to the child. When the crying stops, the game does not know why either.

const EVERY := 1.7          ## seconds between two cries
const EARSHOT := 700.0      ## px: further away the player knows nothing about it, and the book says nothing
const HOLDS := 9.0          ## s: how long it still cries with them standing around the pram. Time to slip past
const LONGEST := 75.0       ## it does not cry for ever, not even if nobody comes


static func state(w: World) -> String:
	return w.flags.baby.state if w.flags.has("baby") else ""


static func begin(w: World) -> void:
	## At the blackout: he has already let go of the handle.
	if w.flags.has("baby") or not w.campus.anchors.has("pram"):
		return
	w.flags.baby = {"state": "wait", "hush": 0.6, "t": 0.0, "beat": 0.0, "near": 0.0}
	Setup._thing(w, "pram", "pram", w.anchor("pram"))
	var q := Cuts.cast(w, "suit", "suit", w.anchor("suit_hide"))
	q.anim = "cower"
	q.face = (w.anchor("pram") - q.pos).normalized()


static func step(w: World) -> void:
	if not w.flags.has("baby"):
		return
	var b: Dictionary = w.flags.baby
	b.t = float(b.t) + Tune.DT
	match String(b.state):
		"wait":
			if w.day == 1 and w.phase == "night" and w.tick_n % 10 == 0 and _time_has_come(w):
				b.state = "cry"
				b.t = 0.0
				b.beat = 0.0
				for m: Mate in w.mates.values():
					if m.up() and m.pos.distance_to(w.player.pos) < 140.0:
						w.say(m.id, m.id + "_baby", 1.6)
						break
			_suit(w)
		"cry":
			_cry(w, b, w.anchor("pram"), Tune.L_BABY)
			if not w.is_set("baby_heard") and w.player.pos.distance_to(w.anchor("pram")) < EARSHOT:
				w.flags.baby_heard = true
				w.note("baby_heard")
			_reached(w, b)
			_suit(w)
			if float(b.t) > 5.0 and w.phase == "night" and Story._once(w, "baby_look"):
				w.mutter(w.player, "baby_look")
		"held":
			_held(w, b)
		"home":
			_home(w, b)


static func _time_has_come(w: World) -> bool:
	## When the player sets out with somebody, or has been out there on their own for a while.
	var p := w.player
	if w.phase_t < 26.0 or w.speaker().playing or p.hp <= 0 or w.campus.in_zone(p.pos, "clinic") or w.campus.in_zone(p.pos, "base"):
		return false
	if p.pos.distance_to(w.anchor("pram")) < 170.0:
		return true
	var with := false
	for m: Mate in w.mates.values():
		with = with or (m.mode in ["ride", "lean", "follow"] and m.pos.distance_to(p.pos) < 120.0)
	return with or w.phase_t > 110.0


static func _cry(w: World, b: Dictionary, at: Vector2, loud: float) -> void:
	b.beat = float(b.beat) - Tune.DT
	if float(b.beat) > 0.0:
		return
	b.beat = EVERY * w.rng.randf_range(0.8, 1.35)
	w.cue("baby_cry", at)
	w.noise(at, loud, "baby", "baby")


static func _reached(w: World, b: Dictionary) -> void:
	var at := w.anchor("pram")
	var there := false
	for s in w.sick:
		if s.delay <= 0.0 and s.hp > 0.0 and s.pos.distance_squared_to(at) < 30.0 * 30.0:
			there = true
			s.home = s.pos
	b.near = float(b.near) + Tune.DT if there else 0.0
	if float(b.near) > HOLDS or float(b.t) > LONGEST:
		b.state = "gone"
		b.t = 0.0
		(w.things.pram as Thing).used = true
		w.cue("baby_gone", at)
		if w.is_set("baby_heard") and w.player.pos.distance_to(at) < EARSHOT:
			w.note("baby_gone")
			w.pending.append([w.time + 3.4, "player", "baby_quiet"])


static func can_take(w: World) -> bool:
	return state(w) in ["wait", "cry"] and w.phase != "day" and w.player.grab == "" and w.held("crate") == null


static func take(w: World) -> void:
	if not can_take(w):
		return
	var b: Dictionary = w.flags.baby
	b.state = "held"
	b.hush = 0.38
	b.t = 0.0
	b.beat = 0.6
	(w.things.pram as Thing).used = true
	w.player.cradle = true
	w.player.brace = ""
	w.cue("baby_take", w.player.pos)
	w.note("baby_taken")
	w.say("player", "baby_hold", 0.5)


static func _held(w: World, b: Dictionary) -> void:
	## Slow steps calm it. Running, and being pulled at, does not.
	var p := w.player
	var was := float(b.hush)
	var by := 0.10
	if p.hurt_t > 0.0:
		by = -0.8
	elif p.running:
		by = -0.24
	elif p.sneak:
		by = 0.06
	elif p.vel.length() > 12.0:
		by = 0.025
	if w.danger_near(p.pos, 70.0):
		by -= 0.05
	b.hush = clampf(was + by * Tune.DT, 0.0, 1.0)
	if was < 0.55 and float(b.hush) >= 0.55:
		w.cue("baby_hush", p.pos)
	if float(b.hush) < 0.3:
		_cry(w, b, p.pos, lerpf(30.0, 18.0, float(b.hush) / 0.3))


static func lay_down(w: World) -> void:
	if state(w) != "held":
		return
	var b: Dictionary = w.flags.baby
	b.state = "home"
	b.hush = maxf(0.7, float(b.hush))
	b.t = 0.0
	w.player.cradle = false
	w.cue("baby_home", w.anchor("baby_bed"))
	w.note("baby_home")
	Items.gain(w, 40, "baby")
	for id: String in ["man", "you", "cen", "yang"]:
		if w.mates.has(id) and w.home(id):
			w.say(id, id + "_baby_home", 1.0)
			break


static func _home(w: World, b: Dictionary) -> void:
	## In the classroom. Beating at the door wakes it, and then somebody has to sit with it.
	if w.phase != "night":
		b.hush = 0.8
		return
	var loud := 0.0
	for id: String in ["base_e", "base_s"]:
		if (w.doors[id] as Door)._shake > 0.3:
			loud += 0.05
	var rest := 0.012 if not w.home_mates().is_empty() else 0.0
	b.hush = clampf(float(b.hush) + (rest - loud) * Tune.DT, 0.0, 1.0)
	if float(b.hush) < 0.3:
		_cry(w, b, w.anchor("baby_bed"), 15.0)
		if Story._once(w, "baby_wakes_%d" % w.day):
			w.cue("baby_wakes", w.anchor("baby_bed"))


static func soothe(w: World) -> void:
	if state(w) == "home":
		w.flags.baby.hush = 1.0
		w.cue("baby_hush", w.anchor("baby_bed"))


# --------------------------------------------------------------------------
# The man in the suit
# --------------------------------------------------------------------------
static func _suit(w: World) -> void:
	var q := w.passer("suit")
	if q == null or q.mode != "act" or w.is_set("suit_off"):
		return
	var p := w.player
	var near := p.pos.distance_to(w.anchor("pram")) < 120.0 and w.sees(p.pos, q.pos, false)
	if near and Story._once(w, "suit_seen"):
		w.flags.suit_met = true
		q.face = (p.pos - q.pos).normalized()
		q.anim = "idle"
		w.mutter(q, "suit0")
		w.flags.suit_t = w.time + 2.8
		w.note("suit_seen")
	if (w.flags.has("suit_t") and w.time > float(w.flags.suit_t)) or w.danger_near(q.pos, 110.0) or (state(w) == "cry" and float(w.flags.baby.t) > 9.0):
		w.flags.erase("suit_t")
		w.flags.suit_off = true
		if near:
			w.mutter(q, "suit1")
			w.say("player", "suit_look", 1.8)
		q.safe = true
		q.mode = "idle"
		Visitors.run(w, q)


static func night(w: World) -> void:
	## The second night, before the first group: somebody who knows that there is light in here.
	if w.day != 2 or not w.is_set("suit_off") or not w.campus.anchors.has("suit_door"):
		return
	var t := w.phase_t
	var d: Door = w.doors.base_s
	if t > 9.0 and not w.is_set("suit_came") and w.campus.in_zone(w.player.pos, "base") and d.blocks() and not d.broken and not w.danger_near(d._mid, 120.0):
		w.flags.suit_came = true
		var q := Cuts.cast(w, "suit", "suit", w.anchor("suit_door") + Vector2(0, 9))     # clear of the door, or it could not be shut
		q.safe = false
		q.face = Vector2.UP
		q.anim = "knock"
		d._shake = maxf(d._shake, 0.35)
		w.cue("knocking", d._mid, {"id": d.id, "kind": "person"})
		w.flags.suit_talk = w.time + 2.0
	if w.flags.has("suit_talk") and w.time > float(w.flags.suit_talk):
		w.flags.erase("suit_talk")
		w.talk("suit_known" if w.is_set("suit_met") else "suit_door")
	var q := w.passer("suit")
	if q == null or q.mode != "act" or not w.is_set("suit_came"):
		return
	if w.is_set("suit_in"):
		if q.going and q.t > 5.0 and not w.campus.in_zone(q.pos, "base"):       # tables behind the door: he climbs over them
			q.pos = w.campus.open_near(d._mid + Vector2(0, -44))
			q.t = 0.0
			w.cue("bump", q.pos)
		elif q.going and q.t > 9.0:
			q.going = false
		if not q.going and q.anim != "sit":
			q.anim = "sit"
			q.face = Vector2.DOWN
			Gear.swing(w, d, false, true, "suit")
		return
	if w.is_set("suit_no") and d.open and d.slide > 0.8 and w.player.pos.distance_to(d._mid) < 90.0 and w.campus.in_zone(w.player.pos, "base"):
		w.flags.erase("suit_no")       # whoever opens the door has let him in, whatever they said before
		_enter(w, q)
		return
	if w.is_set("suit_no") and int(w.flags.get("wave_n", 0)) >= 1 and not w.is_set("wave_on"):
		q.mode = "idle"                # nobody is going to open any more
		Visitors.run(w, q)
		return
	if w.is_set("suit_no") and w.tick_n % 200 == 0:
		w.cue("knocking", d._mid, {"id": d.id, "kind": "person"})
		w.noise(d._mid, 9.0, "knock", "sick")
		w.mutter(q, "suit_beg%d" % (w.rng.randi() % 3), "wail")
	if w.is_set("suit_no") and w.danger_near(q.pos, 60.0):
		for s in w.sick:
			if s.delay <= 0.0 and s.pos.distance_to(q.pos) < 34.0 and s.hp > 0.0:
				Visitors.caught(w, q, s)
				w.note("suit_out")
				return


static func picked(w: World, v: String) -> void:
	var q := w.passer("suit")
	if q == null or w.is_set("suit_in") or w.is_set("suit_no"):
		return
	if v == "open":
		var d: Door = w.doors.base_s
		d.latched = false
		Gear.swing(w, d, true, true, "player")
		_enter(w, q)
	else:
		w.flags.suit_no = true
		w.note("suit_no")


static func _enter(w: World, q: Passer) -> void:
	w.flags.suit_in = true
	w.note("suit_in")
	q.safe = true
	q.post = w.anchor("suit_seat")
	q.speed = 58.0
	q.going = true
	q.anim = "idle"
	q.t = 0.0
	if w.home("man"):
		w.say("man", "man_suit", 5.0)


static func morning(w: World) -> void:
	## What the light shows.
	if w.is_set("suit_in") and not w.is_set("suit_left"):
		w.flags.suit_left = true
		var took := 0
		for k: String in ["bread", "cloth", "tape"]:
			var there: int = Items.stashed(w).get(k, 0)
			var n := ceili(there / 2.0)
			if n > 0:
				took += n
				for th: Thing in w.things.values():
					if n > 0 and th.at == "stash" and th.kind == k:
						var cut := mini(n, th.n)
						th.n -= cut
						n -= cut
						if th.n <= 0:
							w.things.erase(th.id)
		w.note("suit_left", {"n": took})
		w.flags.suit_took = took
	for i in range(w.crowd.size() - 1, -1, -1):
		if w.crowd[i].id == "suit" and w.crowd[i].mode == "act":
			w.crowd.remove_at(i)
