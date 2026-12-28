class_name Infected
extends RefCounted
## Infected behaviour. Close sight wins over sound, sound wins over drifting. Every goal
## comes from a sighting or a heard wave, never from where the player actually is.


## Corridor, stall awnings, canopy, backstage: anywhere a person would stand out of the rain.
const HUNT := ["chase", "windup", "lunge", "recover", "pant", "wail"]
const SHELTERS := [[24.6, 11.6], [28.0, 12.4], [32.4, 11.0], [36.6, 12.2], [46.4, 12.4], [52.0, 11.4], [57.4, 12.2],
	[28.4, 21.6], [35.0, 21.8], [47.0, 21.8], [54.0, 21.8], [63.6, 19.6], [68.6, 19.0], [74.6, 19.4]]


static func step(w: World) -> void:
	var dt := Tune.DT
	for s in w.sick:
		if s.hp <= 0.0:
			continue
		if s.delay > 0.0:
			s.delay -= dt
			if s.delay <= 0.0:
				s.wait = 0.0
				s.enter("enter")
				w.cue("arrive", s.pos, {"n": s.n})
			continue
		s.t += dt
		s.heat = maxf(0.0, s.heat - dt * 1.7)
		s.mem = maxf(0.0, s.mem - dt)
		s.tough_t -= dt
		if w.phase == "dawn":
			_tire(w, s, dt)
		if s.tough_t <= 0.0:
			s.tough = 0
		if s.follow_t > 0.0:
			s.follow_t -= dt
			if s.follow_t <= 0.0:
				_turn_with(w, s)
		if (w.tick_n + s.n) % 4 == 0 and s.group != "street" and s.blind <= 0.0 and not s.mode in ["act", "feed", "rise", "ablaze", "dazed"]:
			_watch(w, s)
		if w.phase == "night" and (w.tick_n + s.n) % 30 == 0 and s.mode in ["idle", "drift"] and s.pos.x > 82.0 * 16.0 and s.den.x < 81.0 * 16.0 and s.pos.y < 47.0 * 16.0:
			s.home = s.den
			s.enter("enter")           # something held it up in the street: it was on its way in
			s.wait = 0.0
			s.drop_path()
		if not Kinds.step(w, s, dt):
			_act(w, s, dt)
		if s.hp <= 0.0:
			continue
		if s.vel.length_squared() > 0.5:
			var from := s.pos
			w.shift(s, s.vel * dt)
			var got := s.pos.distance_to(from)
			s.walked += got
			if s.mode == "stagger" and got < s.vel.length() * dt * 0.4 and s.vel.length() > 60.0:
				w.cue("thud", s.pos)
				Cars.bump(w, s.pos, 10.0)
				s.vel *= 0.1
				s.hp -= Tune.THUD
				if s.hp <= 0.0:
					_die(w, s)
	_sweep(w)


static func _sweep(w: World) -> void:
	for i in range(w.sick.size() - 1, -1, -1):
		var s := w.sick[i]
		if s.hp <= 0.0:
			w.sick.remove_at(i)
			w.fallen.append(s)


# --------------------------------------------------------------------------
# Senses
# --------------------------------------------------------------------------
static func exposed(w: World, b: Body) -> bool:
	if b == w.player:
		return w.player.hp > 0
	if b is Passer:
		return not (b as Passer).gone and not (b as Passer).safe and not b.mode in ["hit", "down", "act", "hide"]
	return not (b as Mate).mode in ["hide", "down", "dead"]


static func _low(b: Body) -> bool:
	if b is Player:
		return (b as Player).sneak
	return b is Mate and (b as Mate).crouch


static func _watch(w: World, s: Sick) -> void:
	if w.phase == "day" or s.mode == "stagger" or s.hp <= 0.0:
		return
	var hunting := s.mode in HUNT
	if w.phase == "dawn" and s.spent > 0.0 and not hunting:
		return
	var best: Body = null
	var bd := 1e9
	var br := 1.0
	var who: Array = [w.player]
	who.append_array(w.mates.values())
	for q in w.crowd:
		if absf(q.pos.x - s.pos.x) < 175.0 and absf(q.pos.y - s.pos.y) < 175.0:
			who.append(q)
	var crowded := _hectic(w) and s.tgt != "player" and w.sick.any(func(k: Sick) -> bool: return k.tgt == "player" and k.delay <= 0.0)
	for b: Body in who:
		if crowded and b == w.player:      # there are so many others to run after; one at a time for the player
			continue
		var to := b.pos - s.pos
		var d := to.length()
		if d > 175.0 or not exposed(w, b):
			continue
		var low := _low(b)
		var reach := Tune.SIGHT_DAY if w.phase == "dawn" else Tune.SIGHT_NIGHT
		if hunting:
			reach *= 1.35
		elif s.mode == "enter":
			reach *= 0.5           # they come in after the noise, not after faces
		if b == w.player and _hectic(w):
			reach *= 0.6
		if low:
			reach *= Tune.SIGHT_SNEAK
		if b == w.player and w.player.running:
			reach *= 1.15
		if d > reach or d > bd:
			continue
		var close := Tune.SIGHT_NEAR * (0.55 if low else 1.0)
		if d > close and s.face.dot(to / d) < (-0.2 if hunting else Tune.SIGHT_COS):
			continue
		if not w.sees(s.pos, b.pos, low):
			continue
		best = b
		bd = d
		br = reach
	var gap := Tune.DT * 4.0
	s._sees = best != null
	if best == null:
		s.notice = maxf(0.0, s.notice - gap * 0.9)
		s.unseen += gap
		return
	var gain := lerpf(1.3, 0.15, clampf(bd / br, 0.0, 1.0))
	if best == w.player:
		gain *= 1.0 - 0.12 * int(w.player.skill.calm)
	s.notice = minf(1.2, s.notice + gain)
	if s.notice < 1.0 and not hunting:
		if s.mode in ["idle", "drift", "search", "gather", "shelter"]:
			s.turn_to(best.pos - s.pos, 0.4)
		return
	var fresh := s.tgt == "" or not hunting
	s.tgt = best.id
	s.seen = best.pos
	s.unseen = 0.0
	s.goal = best.pos
	if not hunting:
		s.door = ""
		s.enter("chase")
		s.drop_path()
		if fresh:
			w.cue("spotted", s.pos, {"n": s.n, "who": best.id})
			w.noise(s.pos, Tune.L_GROWL, "growl", "sick")
		Kinds.spotted(w, s)


static func hear(w: World, s: Sick, v: Wave, level: float) -> void:
	if s.mode in ["act", "feed", "rise", "ablaze", "wail", "pant", "dazed"]:
		return
	if s.group == "street":     # locked outside the gate: it only gets angrier
		if v.kind != "bang":
			s.heat = maxf(s.heat, level)
			s.goal = v.at
		return
	if v.kind in ["bang", "crash", "scratch", "growl", "wail"] and s.pos.distance_to(v.at) < (48.0 if not v.kind in ["growl", "wail"] else 4.0):
		return
	if s.hp <= 0.0 or (s.group == "leaving" and s.tgt == "") or (s.mode == "enter" and (level < 4.0 or v.kind == "crash")):
		return
	var hunting := s.mode in ["chase", "windup", "lunge", "recover", "stagger"]
	var value := level
	if v.kind in ["bang", "crash"]:
		value *= 0.5
	if s.mode == "chase" and value > 3.0 and v.kind in ["song", "alarm", "baby", "ring", "boom", "mega"] and w.person(s.tgt) is Passer:
		hunting = false            # somebody who runs is one thing, a song is another
		s.tgt = ""
		s.heat = 0.0
	if hunting:
		if s.mode == "chase" and s.unseen > 1.2 and value > 3.0:
			s.goal = v.at          # lost them, but something moved over there
			s.seen = v.at
			s.heat = value
			s.mem = Tune.MEMORY
		return
	if value < s.heat * 0.6 and s.goal.distance_to(v.at) > 40.0:
		return
	var same := s.goal.distance_to(v.at) < 30.0 and s.mode in ["seek", "gather", "bang", "alert"]
	s.goal = v.at
	s.heat = maxf(value, s.heat if same else 0.0)
	s.mem = Tune.MEMORY + minf(4.0, value * 0.12)
	s.ear = v.kind
	s.follow_t = 0.0
	if value > 3.0 and s.group != "wave":
		s.calm_post = ""       # whatever was behind that door is forgotten
	if same:
		return
	if v.kind in ["can", "ring", "boom", "mega"]:
		_herd(w, s, v.at)
	var spread := clampf(6.0 + value * 0.9, 8.0, 34.0)
	s._jit = Vector2.from_angle(w.rng.randf() * TAU) * spread * sqrt(w.rng.randf())
	s.door = ""
	if s.mode in ["seek", "bang"]:
		s.enter("seek")
		s.drop_path()
	else:
		s.enter("alert")
		s.wait = w.rng.randf_range(0.18, 0.55)
	w.cue("turned", s.pos, {"n": s.n, "to": v.at})


static func _herd(w: World, s: Sick, at: Vector2) -> void:
	## When one of them turns round, the ones beside it do as well, a moment later. So a can
	## thrown a little short still moves the whole knot of them.
	for q in w.sick:
		if q == s or q.delay > 0.0 or q.hp <= 0.0 or q.tgt != "" or q.group == "street" or q.follow_t > 0.0:
			continue
		if not (q.mode in ["idle", "drift", "search", "shelter"] or (q.mode == "bang" and q.heat <= 4.0)):
			continue
		if q.pos.distance_squared_to(s.pos) < Tune.HERD * Tune.HERD and w.sees(q.pos, s.pos, false):
			q.follow = at
			q.follow_t = w.rng.randf_range(0.35, 1.0)


static func _turn_with(w: World, s: Sick) -> void:
	if s.tgt != "" or s.mode in ["alert", "seek", "chase", "stagger", "enter"]:
		return
	s.goal = s.follow
	s.heat = 6.0
	s.mem = Tune.MEMORY
	s.ear = "herd"
	s.door = ""
	s.calm_post = ""
	s._jit = Vector2.from_angle(w.rng.randf() * TAU) * 26.0 * sqrt(w.rng.randf())
	s.enter("alert")
	s.wait = w.rng.randf_range(0.1, 0.3)
	w.cue("turned", s.pos, {"n": s.n, "to": s.goal})


static func wound(w: World, s: Sick, dmg: float, dir: Vector2, power: float, by: Body) -> void:
	## Hit with something. They take a lot of it, and only the head-on ones see it coming.
	s.hp -= dmg
	w.cue("sick_hit", s.pos, {"n": s.n, "dir": dir, "left": clampf(s.hp / float(Kinds.of(s).hp), 0.0, 1.0)})
	if s.hp > 0.0:
		knock(w, s, dir, power, by)
	else:
		s.face = -dir
		_die(w, s)


static func _die(w: World, s: Sick, paid := true) -> void:
	s.enter("fallen")
	if s.role == "seven":
		w.flags.seven_down = true
	s.burn = 0.0
	s.vel = Vector2.ZERO
	s.door = ""
	s.tgt = ""
	w.cue("sick_down", s.pos, {"n": s.n})
	w.noise(s.pos, 5.0, "fall", "sick")
	if paid:
		w.flags["kills"] = int(w.flags.get("kills", 0)) + 1
		Items.gain(w, 10 if s.kind == "" else 18, "kill")


static func knock(w: World, s: Sick, dir: Vector2, power: float, by: Body) -> void:
	## Pushed back by somebody. It learns where that person stands, and nothing else.
	s.tough += 1
	s.tough_t = 2.6
	var k: float = power * pow(0.76, s.tough - 1) * float(Kinds.of(s).knock)
	s.vel = dir * Tune.SHOVE_KNOCK * (0.55 + 0.45 * k)
	s.wait = Tune.STAGGER * k
	s.door = ""
	s.notice = 1.0
	if s.tgt == "" or s.tgt == by.id:
		s.tgt = by.id
		s.seen = by.pos
	s.unseen = 0.0
	s.enter("stagger")


# --------------------------------------------------------------------------
# Modes
# --------------------------------------------------------------------------
static func _act(w: World, s: Sick, dt: float) -> void:
	match s.mode:
		"enter":
			s.wait -= dt
			if s.wait > 0.0:
				Walk.brake(s)
			elif s.via != Vector2.ZERO:
				if Walk.go(w, s, s.via, Tune.WAVE_RUN * (0.88 + 0.05 * (s.n % 6)), w.nav.claw, 34.0, 2.0) or s.t > 12.0:
					s.via = Vector2.ZERO
					s.drop_path()
			elif Walk.go(w, s, s.home, (Tune.WAVE_RUN if s.group == "wave" else (Tune.SICK_ENTER if s.group in ["corridor", "courtyard"] else Tune.SICK_SEEK)) * (0.9 + 0.04 * (s.n % 6)), w.nav.claw, 14.0, 2.0) or s.t > 60.0:
				if s.group == "wave":
					Days.arrive(w, s)
				else:
					_calm(w, s)
			elif s.group == "wave" and _blocked(w, s):
				Days.arrive(w, s)
		"act":
			if not s.going:
				Walk.brake(s)
			elif Walk.go(w, s, s.goal, s.pace, w.nav.claw, 5.0, 0.8):
				s.going = false
		"feed":
			Walk.brake(s)
			if s.t > s.wait and not (w.phase == "siren" and _next(w, s)):
				_search(w, s)
		"rise":
			Walk.brake(s)
			if s.t > 1.6:
				if w.phase == "siren" and _next(w, s):
					pass
				elif w.phase == "night" and s.pos.distance_to(s.home) > 60.0:       # takes the place of the one it stands in for
					s.enter("enter")
					s.wait = 0.0
				else:
					_search(w, s)
		"idle":
			Walk.brake(s)
			if s.calm_post != "" and _go_scratch(w, s):
				return
			s.wait -= dt
			if s.wait <= 0.0 and _wants_roof(w, s):
				return
			if s.wait <= 0.0:
				s._jit = Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(10.0, 40.0)
				if w.fits(s.home + s._jit, 6.0) and w.sees(s.pos, s.home + s._jit, false):
					s.enter("drift")
				else:
					s.wait = 0.6
		"drift":
			if Walk.go(w, s, s.home + s._jit, Tune.SICK_DRIFT, w.nav.claw, 6.0, 3.0) or s.t > 6.0:
				s.enter("idle")
				s.wait = w.rng.randf_range(1.5, 6.0)
		"shelter":
			if Walk.go(w, s, s.home, Tune.SHELTER_SPEED, w.nav.claw, 16.0, 2.0) or s.t > 60.0:
				_calm(w, s)
			elif s.group != "leaving" and _blocked(w, s):
				_calm(w, s)      # someone shut the way in; stay out here
		"alert":
			Walk.brake(s)
			s.turn_to(s.goal - s.pos, 0.16)
			s.wait -= dt
			if s.wait <= 0.0:
				s.enter("seek")
				s.drop_path()
		"seek":
			_seek(w, s)
		"gather":
			Walk.brake(s)
			s.turn_to(s.goal - s.pos, 0.1)
			if s.ear == "roll":        # the bell keeps them for as long as it still hums
				if s.mem <= 0.0:
					_calm(w, s)
			elif s.mem <= Tune.MEMORY - 2.4:
				_search(w, s)
		"search":
			s.wait -= dt
			if s.wait <= 0.0:
				s._jit = s.home + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(18.0, 84.0)
				s.wait = w.rng.randf_range(1.0, 2.2)
			if w.nav.clear(w.nav.claw, s.pos, s._jit):
				Walk.go(w, s, s._jit, 32.0, w.nav.claw, 6.0, 2.0)
			else:
				Walk.brake(s)
				s.turn_to(s._jit - s.pos, 0.07)
			if s.t > Tune.SEARCH:
				_calm(w, s)
		"chase":
			_chase(w, s)
		"windup":
			var b := w.person(s.tgt)
			# somebody who is slowly getting away is followed while the arms go up
			s.vel = s.vel.move_toward(s.face * minf(_leaving(b, s.face), Tune.SICK_CARRY) if b != null and s._sees else Vector2.ZERO, 11.0)
			if s.t < Tune.WINDUP * 0.7 and b != null and s._sees:
				s.turn_to(b.pos - s.pos, 0.09)
			if s.t >= Tune.WINDUP:
				s._hit = false
				s.enter("lunge")
				w.cue("lunge", s.pos, {"n": s.n})
		"lunge":
			s.vel = s.face * Tune.SICK_LUNGE * (1.0 - 0.45 * s.t / Tune.LUNGE)
			_bite(w, s)
			if s.t >= Tune.LUNGE:
				s.enter("recover")
		"recover":
			s.vel = s.vel.move_toward(Vector2.ZERO, 9.0)
			if s.t >= Tune.RECOVER:
				s.enter("chase")
		"stagger":
			s.vel = s.vel.move_toward(Vector2.ZERO, 520.0 * dt)
			if s.t >= s.wait:
				s.enter("chase")
				s.drop_path()
		"bang":
			_bang(w, s, dt)


static func _calm(w: World, s: Sick) -> void:
	s.home = s.pos
	if East.go_back(w, s):
		return
	s.tgt = ""
	s.door = ""
	s.notice = 0.0
	s.heat = 0.0
	s.enter("idle")
	s.wait = w.rng.randf_range(0.5, 4.0)


static func _wants_roof(w: World, s: Sick) -> bool:
	## Heavy rain sends them under cover. Nothing is spawned: the corridor fills up again
	## with the same ones the song pulled out of it.
	if w.phase != "night" or s.group in ["far", "wave", "east"] or w.rain < Tune.SHELTER_RAIN + 0.045 * (s.n % 9) or s.group == "street" or w.campus.indoor(s.pos):
		return false
	for q: Array in SHELTERS:
		if s.pos.distance_squared_to(Vector2(q[0], q[1]) * 16.0) < 900.0:
			return false
	var best := Vector2.ZERO
	var cost := 1e9
	for q: Array in SHELTERS:
		var at := Vector2(q[0], q[1]) * 16.0
		var c := at.distance_to(s.pos) + w.rng.randf_range(0.0, 190.0)
		for k in w.sick:
			if k != s and k.home.distance_squared_to(at) < 900.0:
				c += 90.0
		if c < cost:
			cost = c
			best = at
	s.home = best + Vector2(w.rng.randf_range(-9, 9), w.rng.randf_range(-7, 7))
	s.enter("shelter")
	s.drop_path()
	return true


static func _search(w: World, s: Sick) -> void:
	s.home = s.pos
	s.tgt = ""
	s.door = ""
	s.enter("search")
	s.wait = 0.0
	s._jit = s.pos


static func _hectic(w: World) -> bool:
	## Until the lights are out, and for as long as it takes to get used to the dark.
	return w.phase == "siren" or (w.phase == "night" and w.day == 1 and w.phase_t < 6.0)


static func _next(w: World, s: Sick) -> bool:
	## In the first minute everybody is still in the open: it goes after whoever it saw run last.
	var best: Body = null
	var near := 620.0 if s.role == "girl" else 330.0      # the first of them always finds somebody
	var who: Array = []
	if s.pos.distance_to(w.player.pos) < 170.0 and not w.sick.any(func(k: Sick) -> bool: return k != s and k.tgt == "player" and k.delay <= 0.0):
		who.append(w.player)        # one at a time: there are so many others to run after
	who.append_array(w.crowd)
	for b: Body in who:
		if exposed(w, b) and b.pos.distance_to(s.pos) < near and (b == w.player or b.mode in ["flee", "gape"]):
			near = b.pos.distance_to(s.pos)
			best = b
	if best == null:
		return false
	s.tgt = best.id
	s.seen = best.pos
	s.goal = best.pos
	s.unseen = 0.0
	s.notice = 1.0
	s.enter("chase")
	s.drop_path()
	w.cue("spotted", s.pos, {"n": s.n, "who": best.id})
	return true


static func _go_scratch(w: World, s: Sick) -> bool:
	## A few of them drift to the door that voices come through and scrape at it.
	var d: Door = w.doors.get(s.calm_post)
	if d == null or not d.blocks():
		s.calm_post = ""
		return false
	if s.pos.distance_to(d._mid) > 180.0:
		return false
	s.door = d.id
	s.enter("bang")
	return true


static func _seek(w: World, s: Sick) -> void:
	var speed := Tune.SICK_SEEK * (1.4 if s.ear == "roll" else (1.18 if s.heat > 18.0 else 1.0))
	var goal := s.goal + s._jit
	if not w.fits(goal, 5.0):
		goal = s.goal
	var there := Walk.go(w, s, goal, speed, w.nav.claw, 9.0, 1.6)
	if _blocked(w, s):
		return
	if there or s.pos.distance_to(s.goal) < 13.0:
		if s.ear == "roll" or (s.ear == "song" and s.mem > Tune.MEMORY - 2.0):
			s.enter("gather")
		else:
			_search(w, s)
	elif s.mem <= 0.0:
		_search(w, s)


static func _chase(w: World, s: Sick) -> void:
	var b := w.person(s.tgt)
	if b == null or not exposed(w, b):
		_search(w, s)
		return
	var d := s.pos.distance_to(s.seen)
	if Kinds.tired(w, s, Tune.DT):
		return
	var top: float = Tune.SICK_CHASE * float(Kinds.of(s).pace) * (Tune.DAY_SLOW if w.phase == "dawn" else 1.0)
	if s._sees and s.pos.distance_to(b.pos) < 28.0 and _tokens(w) < 2 and w.sees(s.pos, b.pos, false):
		s.face = (b.pos - s.pos).normalized()
		s.enter("windup")
		w.cue("windup", s.pos, {"n": s.n})
		return
	if s._sees and w.nav.clear(w.nav.claw, s.pos, s.seen):
		var dir := (s.seen - s.pos).normalized()
		var speed := top
		if d < 34.0:          # waiting for an opening rather than piling on, but nobody gets away by walking
			speed = clampf(_leaving(b, dir) + 10.0, speed * 0.5, speed)
		s.vel = s.vel.lerp(dir * speed, 0.16)
		s.turn_to(dir, 0.2)
		s.drop_path()
	else:
		var there := Walk.go(w, s, s.seen, top, w.nav.claw, 10.0, 0.7)
		if _blocked(w, s):
			return
		if there and s.unseen > 0.4:
			_search(w, s)
			return
	if s.unseen > (Tune.DAY_MEMORY if w.phase == "dawn" else Tune.MEMORY) * (0.5 if w.campus.shallow[w.campus.cell_index(s.seen)] else 1.0):      # water keeps no tracks
		_search(w, s)


static func _leaving(b: Body, dir: Vector2) -> float:
	## How fast somebody is getting away along dir.
	return maxf(0.0, b.vel.dot(dir))


static func _tire(w: World, s: Sick, dt: float) -> void:
	## Daylight wears them out. After a short chase they turn back to the shade, so one that
	## follows the player home leaves again instead of standing in the room all morning.
	if s.mode in ["chase", "windup", "lunge", "recover", "stagger", "pant"]:
		s.spent += dt
		if s.spent < Tune.DAY_CHASE or s.mode == "windup" or s.mode == "lunge":
			return
		s.spent = Tune.DAY_REST
		s.tgt = ""
		s.door = ""
		s.notice = 0.0
		s.heat = 0.0
		var best := s.pos
		var cost := 1e9
		for q: Array in SHELTERS:
			var at := Vector2(q[0], q[1]) * 16.0
			var c := at.distance_to(s.pos)
			if c < cost and c > 48.0:
				cost = c
				best = at
		if cost > 700.0:           # nowhere near the old quad: back to where it came from
			best = s.home if s.home.distance_to(s.pos) > 48.0 else s.pos + Vector2.from_angle(w.rng.randf() * TAU) * 90.0
		s.home = best
		s.enter("shelter")
		s.drop_path()
		w.cue("tired", s.pos, {"n": s.n})
	else:
		s.spent = maxf(0.0, s.spent - dt)


static func _tokens(w: World) -> int:
	var n := 0
	for s in w.sick:
		if s.mode == "windup" or s.mode == "lunge":
			n += 1
	return n


static func _bite(w: World, s: Sick) -> void:
	if s._hit:
		return
	var who: Array = [w.player]
	who.append_array(w.mates.values())
	who.append_array(w.crowd)
	for b: Body in who:
		if b.pos.distance_squared_to(s.pos) > 132.0 or not exposed(w, b):
			continue
		if not w.sees(s.pos, b.pos, false):
			continue
		s._hit = true
		if b == w.player:
			Act.hurt(w, s.pos)
		elif b is Passer:
			Visitors.caught(w, b, s)
		else:
			Mates.struck(w, b, s)
		return


# --------------------------------------------------------------------------
# Doors in the way
# --------------------------------------------------------------------------
static func _blocked(w: World, s: Sick) -> bool:
	if not w._solid[w.campus.cell_index(s.pos)]:
		return false
	var ahead := s.pos + s.vel.normalized() * 6.0
	for th: Thing in w.things.values():
		if th.kind == "table" and th.wedge != "" and Campus.circle_rect(ahead, 6.5, th.rect()) != Vector2.ZERO:
			var behind: Door = w.doors[th.wedge]
			if behind.broken or behind.open:
				s.door = th.id
				s.enter("bang")
				return true
	for d: Door in w.doors.values():
		if d.blocks() and Campus.circle_rect(ahead, 6.5, d._rect) != Vector2.ZERO:
			s.door = d.id
			s.enter("bang")
			return true
	return false


static func _bang(w: World, s: Sick, dt: float) -> void:
	var at := Vector2.ZERO
	var gone := false
	var d: Door = w.doors.get(s.door)
	var th: Thing = w.things.get(s.door)
	if d != null:
		at = d._mid
		gone = not d.blocks()
	elif th != null:
		at = th.pos
		gone = th.wedge == ""
	else:
		gone = true
	if gone:
		s.door = ""
		if s.tgt != "":
			s.enter("chase")
		elif s.mem > 0.0:
			s.enter("seek")
		else:
			_calm(w, s)
		s.drop_path()
		return
	var calm := s.tgt == "" and s.heat <= 4.0
	if d != null:
		# line up along the leaf so three can stand side by side
		var slot := (s.n % 3 - 1) * 14.0
		var side := s.pos - at
		var spot := at + (Vector2(slot, signf(side.y) * 11.0) if d._axis == "h" else Vector2(signf(side.x) * 11.0, slot))
		if s.pos.distance_to(spot) > 5.0 and s.beat <= 0.4:
			if s.pos.distance_to(at) > 40.0:
				Walk.go(w, s, spot, 34.0, w.nav.claw, 5.0, 1.5)
			else:
				s.vel = s.vel.lerp((spot - s.pos).limit_length(1.0) * 34.0, 0.2)
				s.turn_to(at - s.pos, 0.12)
		else:
			Walk.brake(s)
			s.turn_to(at - s.pos, 0.15)
	else:
		Walk.brake(s)
		s.turn_to(at - s.pos, 0.15)
	s.beat -= dt
	if s.beat <= 0.0 and s.pos.distance_to(at) < 34.0:
		s.beat = Tune.HIT_EVERY * (1.5 if calm else 1.0) * w.rng.randf_range(0.85, 1.2)
		var rank := 0
		for q in w.sick:
			if q.door == s.door and q.mode == "bang" and not q.extra and q.n < s.n:
				rank += 1
		if rank < 3 and not s.extra:          # the rest only press from behind
			var power: float = (Tune.CALM_HIT if calm else Tune.ANGRY_HIT) * float(Kinds.of(s).door)
			if s.group == "wave":        # they arrive all at once now, so each blow counts for less
				power *= Tune.WAVE_HIT
			if s.kind == "breaker" and not calm:
				w.cue("slam", at, {"id": s.door, "n": s.n})
			if w.phase == "day" or w.phase == "siren" or (s.group == "street" and d != null and d.hp < d._hp_max * 0.45):
				power = 0.0        # the gate frightens people; it is not a hidden timer
			if d != null:
				Gear.door_hit(w, d, power, not calm)
			else:
				Gear.table_hit(w, th, power)
			w.noise(at, 2.5 if calm else Tune.L_BANG, "scratch" if calm else "bang", "sick")
	if s.group == "street":
		return
	if s.tgt != "" and s.unseen > Tune.MEMORY:
		s.tgt = ""
	if s.tgt == "" and s.mem <= 0.0 and s.calm_post != s.door:
		_search(w, s)
