class_name Mates
extends RefCounted
## Companion behaviour. They always walk, always give a reason when they stop, and when
## things go wrong they run and hide. Bitten once too often they go down and can still be
## helped up for a while. Nobody is written off as dead until the player has seen it.

const HIDES := ["cen_hide_a", "cen_hide_b", "clinic_flee", "hide_store", "hide_bikes", "hide_tent", "hide_service",
	"hide_teach", "hide_union", "hide_biz", "hide_ee", "hide_lib", "hide_sport"]


static func step(w: World) -> void:
	for m: Mate in w.mates.values():
		if w.phase == "eve" and m.mode != "follow":
			continue                  # at home, each with something of their own
		m.t += Tune.DT
		if not m.up():
			_down(w, m)
			continue
		if (w.tick_n + m.id.hash()) % 6 == 0:
			_sense(w, m)
			if m.id == "yang":
				_watch(w, m)
		m._arm_t = maxf(0.0, m._arm_t - Tune.DT)
		m._safe_t = maxf(0.0, m._safe_t - Tune.DT)
		if m._threat_d < 40.0 and m._arm_t <= 0.0:
			_push_back(w, m)
		_act(w, m)
		_pull_shut(w, m)
		if m.mode == "ride" or m.mode == "push":
			continue
		if m.vel.length_squared() > 0.5:
			var from := m.pos
			w.shift(m, m.vel * Tune.DT)
			var got := m.pos.distance_to(from)
			var was := m.walked
			m.walked += got
			if w.phase != "day" and int(was / 19.0) != int(m.walked / 19.0):
				var quick := m.vel.length() > 80.0
				w.cue("step", m.pos, {"who": m.id, "g": w.campus.ground(m.pos), "run": quick, "sneak": false})
				w.noise(m.pos, 4.5 if quick else 2.2, "step", m.id)


static func _sense(w: World, m: Mate) -> void:
	m._threat_d = 9999.0
	if w.phase == "day":
		return
	for s in w.sick:
		if s.delay > 0.0 or s.group == "street":
			continue
		var d := s.pos.distance_to(m.pos)
		if d < 170.0 and d < m._threat_d and w.sees(m.pos, s.pos, false):
			m._threat_d = d
			m._threat = s.pos


static func _watch(w: World, m: Mate) -> void:
	## 揚塵家 hears nothing and misses nothing: a tap on the shoulder when somebody comes from behind.
	var p := w.player
	if w.time < float(w.flags.get("tap_t", 0.0)) or m.pos.distance_squared_to(p.pos) > 80.0 * 80.0 or not w.phase in ["night", "dawn"] or p.hp <= 0:
		return
	for s in w.sick:
		if s.delay > 0.0 or s.tgt != "player" or not s.mode in ["chase", "seek"]:
			continue
		var to := s.pos - p.pos
		if to.length() < 45.0 or to.length() > 230.0 or p.face.dot(to.normalized()) > 0.1 or not w.sees(m.pos, s.pos, false):
			continue
		w.flags.tap_t = w.time + (6.5 if w.is_set("signed") else 11.0)
		m.turn_to(to.normalized(), 1.0)
		w.mutter(m, "tap_" + (("e" if to.x > 0.0 else "w") if absf(to.x) > absf(to.y) else ("s" if to.y > 0.0 else "n")))
		w.cue("tap", m.pos, {"who": m.id, "dir": to.normalized()})
		return


static func _push_back(w: World, m: Mate) -> void:
	## Nobody just stands there. Someone on their feet shoves one away now and then, for
	## themselves or for whoever is next to them.
	if m.lame or m.mode in ["ride", "hide", "flee", "push", "scene", "tend"]:
		return
	for s in w.sick:
		if s.delay > 0.0 or not s.mode in ["chase", "windup"] or s.pos.distance_to(m.pos) > 25.0 or not w.sees(m.pos, s.pos, false):
			continue
		var dir := (s.pos - m.pos).normalized()
		m._arm_t = 3.6
		m.turn_to(dir, 1.0)
		Infected.knock(w, s, dir, 0.9, m)
		w.cue("mate_shove", m.pos, {"who": m.id, "dir": dir})
		w.noise(m.pos, Tune.L_SHOVE, "shove", m.id)
		return


static func hunted(w: World, m: Mate) -> bool:
	for s in w.sick:
		if s.tgt == m.id and s.mode in ["chase", "windup", "lunge", "recover"]:
			return true
	return false


# --------------------------------------------------------------------------
# Orders
# --------------------------------------------------------------------------
static func order(w: World, m: Mate, what: String) -> void:
	if m.mode in ["ride", "flee", "scene", "down", "dead"] or w.phase == "day":
		return
	var man: Mate = w.mates.man
	if m.id == "you" and what != "wait" and m.mode == "care" and not _man_covered(w):
		w.say("you", "you_wont_leave")
		return
	if m.mode == "work" and m.id == "cen":
		w.say("cen", "cen_leaves_cable" if m.pack < 1.0 else "cen_coming")
	match what:
		"follow":
			if m.id == "man" and m.lame and m.pos.distance_to(w.player.pos) < 40.0:
				m.enter("lean")
				if m.once("lean"):
					w.say("man", "man_lean")
				var you: Mate = w.mates.you
				if you.mode == "care":
					you.enter("follow")
					w.say("you", "you_comes_foot", 1.6)
			else:
				m.enter("follow")
				w.cue("obey", m.pos, {"who": m.id, "what": "follow"})
			m.crouch = false
			m._lost_t = 0.0
		"wait":
			m.enter("wait")
			m.post = m.pos
			w.cue("obey", m.pos, {"who": m.id, "what": "wait"})
		"home":
			if w.campus.in_zone(m.pos, "base"):
				return
			if m.id == "you" and man.mode == "ride" and w.cart().pos.distance_to(m.pos) < 90.0 and w.player.grab != "cart":
				start_push(w, m, false)
				return
			m.enter("home")
			m.crouch = false
			m.drop_path()
			w.say(m.id, m.id + "_home")
			w.note("sent_home_" + m.id)


static func _man_covered(w: World) -> bool:
	var man: Mate = w.mates.man
	return man.mode in ["ride", "lean", "follow", "home", "dead"] or w.campus.in_zone(man.pos, "base")


static func start_push(w: World, m: Mate, along: bool) -> void:
	## At the handle of the cart: after the player, or straight back to the classroom.
	m.along = along
	if m.mode == "push":
		m.drop_path()
		w.say("you", "you_along" if along else "you_push")
		return
	m.enter("push")
	m.drop_path()
	m._push_v = 0.0
	m._wait_t = 0.0
	w.unsay("you_comes")
	w.unsay("you_comes_foot")
	w.say("you", "you_along" if along else "you_push")
	w.note("you_pushed")


static func struck(w: World, m: Mate, s: Sick) -> void:
	if m._safe_t > 0.0:
		return
	m._safe_t = Tune.MATE_SAFE
	m.hits += 1
	m.hp -= 1
	w.cue("mate_hurt", m.pos, {"who": m.id, "hp": m.hp})
	Infected.knock(w, s, (s.pos - m.pos).normalized(), 0.8, m)
	if m.hp <= 0:
		fall(w, m)
		return
	if m.mode == "ride":
		w.say("man", "man_grabbed" if m.hp >= 2 else "man_grabbed2")
		return
	if m.id == "yang" and m.hp > 0 and w.day <= 1 and m.once("slip"):          # sees it coming, and is gone
		flee(w, m)
		return
	if m.hits < 2:
		m.vel = (m.pos - s.pos).normalized() * 120.0
		w.say(m.id, m.id + "_hurt")
		return
	flee(w, m)


static func fall(w: World, m: Mate) -> void:
	## Down, not dead. The clock starts, and everybody with a radio hears it.
	if m.mode == "ride":
		var ct := w.cart()
		ct.rider = ""
		var h := Vector2.from_angle(ct.head)
		for k: Vector2 in [Vector2(-h.y, h.x) * 16.0, Vector2(h.y, -h.x) * 16.0, h * 24.0]:
			if w.fits(ct.pos + k, 5.0, "cart"):
				m.pos = ct.pos + k
				m._prev = m.pos
				break
	m.enter("down")
	m.vel = Vector2.ZERO
	m.crouch = false
	m.bleed = Tune.BLEED
	m.via = ""
	m._on_cart = false
	m._shut = ""
	m.drop_path()
	w.saw(m, "radio")
	w.cue("mate_down", m.pos, {"who": m.id})
	w.say(m.id, m.id + "_down")
	w.note("down_" + m.id, {"place": w.campus.zone_id(m.pos)})


static func _down(w: World, m: Mate) -> void:
	m.vel = Vector2.ZERO
	if m.mode == "dead":
		return
	var p := w.player
	if not (p.busy == "revive" and p.busy_on == m.id):
		m.bleed -= Tune.DT
	if m.bleed < 25.0 and m.once("fading"):
		w.say(m.id, m.id + "_fading")
	if m.bleed <= 0.0:
		lose(w, m)


static func lose(w: World, m: Mate) -> void:
	## Nobody announces it. The radio stays quiet, and that is all the player can know.
	m.enter("dead")
	m.vel = Vector2.ZERO
	m.bleed = 0.0
	w.cue("mate_silent", m.pos, {"who": m.id})
	w.note("silent_" + m.id, {"place": m.last_place})


static func revive(w: World, m: Mate, hp: int) -> void:
	m.hp = hp
	m.hits = 0
	m.bleed = 0.0
	m._safe_t = 2.5
	m.said.erase("fading")
	w.cue("mate_up", m.pos, {"who": m.id})
	w.say(m.id, m.id + "_up")
	w.note("saved_" + m.id, {"place": w.campus.zone_id(m.pos)})
	m.enter("wait")
	m.post = m.pos
	if w.campus.in_zone(m.pos, "base"):
		arrive(w, m)
	elif not m.lame:
		m.enter("follow")


static func _somebody_down(w: World, m: Mate) -> Mate:
	for q: Mate in w.mates.values():
		if q.mode == "down" and q.pos.distance_to(m.pos) < 110.0 and w.nav.reaches(w.nav.walk, m.pos, q.pos):
			return q
	return null


static func flee(w: World, m: Mate) -> void:
	## Pick the nearest place to disappear that the infected are not already standing in.
	if m.mode == "ride":
		w.cart().rider = ""
	var best := ""
	var cost := 1e9
	for k: String in HIDES:
		var at := w.anchor(k)
		if at.distance_to(m.pos) > 1100.0 or w.campus.region_of(at) != w.campus.region_of(m.pos):
			continue
		var route := w.nav.path(w.nav.walk, m.pos, at)
		if route.is_empty() or route[route.size() - 1].distance_to(at) > 24.0:
			continue
		var c := route.size() * 16.0
		for s in w.sick:
			if s.delay <= 0.0 and s.group != "street" and s.pos.distance_to(at) < 80.0:
				c += 260.0
		if c < cost:
			cost = c
			best = k
	if best == "":
		return
	m.hide_at = w.anchor(best)
	m.crouch = false
	m.enter("flee")
	m.drop_path()
	w.say(m.id, m.id + "_flee")
	w.saw(m, "")
	w.note("fled_" + m.id, {"place": w.campus.zone_id(m.hide_at)})


# --------------------------------------------------------------------------
# Modes
# --------------------------------------------------------------------------
static func _speed(m: Mate, quick: bool) -> float:
	if m.lame:
		return Tune.LIMP_FIXED if m.ankle >= 1.0 else Tune.LIMP_RAW
	return Tune.MATE_RUN if quick else Tune.MATE_WALK


static func _act(w: World, m: Mate) -> void:
	var p := w.player
	var danger := m._threat_d < 46.0 or (m._threat_d < 90.0 and hunted(w, m))
	if m.id == "you" and w.tick_n % 24 == 0 and not danger and m.mode in ["seat", "follow", "care", "stay", "wait"]:
		var q := _somebody_down(w, m)      # the one who has learned how does not wait to be asked
		if q != null:
			m.enter("tend")
			m.post = q.pos
			m._wait_t = 0.0
			w.say("you", "you_tend")
	match m.mode:
		"tend":
			var q := _somebody_down(w, m)
			if q == null or danger:
				m.enter("follow")
			elif _walk(w, m, q.pos, _speed(m, true), 15.0):
				m.turn_to(q.pos - m.pos, 0.2)
				m._wait_t += Tune.DT
				if m._wait_t > 4.0:
					revive(w, q, 2)
					m.enter("follow")
		"stay", "care", "talk":
			if m.pos.distance_to(m.post) > 10.0:
				_walk(w, m, m.post, _speed(m, false), 6.0)
			else:
				Walk.brake(m)
			if w.phase != "day" and danger:
				flee(w, m)
			elif m.id == "you" and _front_open(w, m):
				# the first thing he does when the sirens start, or once the corridor is clear
				m._scene_speed = 96.0
				m.goal = (w.doors.clinic_w as Door)._mid + Vector2(24, 6)
				m._shut = "clinic_w"
				m.enter("scene")
				w.flags.back_to_care = true
			elif m.mode == "care":
				_care(w, m)
		"work":
			_pack_up(w, m)
		"scene":
			if _walk(w, m, m.goal, m._scene_speed, 7.0):
				m.enter("stay")
				m.post = m.goal
		"follow":
			var d := w.apart(m.pos, p.pos, m._stair)
			if d > 30.0:
				var pace := _speed(m, d > 74.0 or p.running or danger)
				if m.id == "yang" and d > 110.0 and w.phase in ["eve", "day"]:
					pace *= 1.35              # nobody is short of breath yet, so there is no falling behind either
				var there := _walk(w, m, p.pos, pace, 26.0)
				if not there and m.vel.length() < 5.0:
					m._wait_t += Tune.DT
					if m._wait_t > 2.5 and m._wait_t < 2.6:
						w.say(m.id, _own(m, "blocked_" + _reason(w, m, p.pos)))
				else:
					m._wait_t = 0.0
			else:
				Walk.brake(m)
				if p.vel.length() < 5.0:
					m.turn_to(p.pos - m.pos, 0.08)
			m.crouch = p.sneak and d < 90.0
			if d > 330.0:
				m._lost_t += Tune.DT
				if m._lost_t > 5.0 and m.id != "yang":       # he does not let go of the trail
					m.enter("wait")
					m.post = m.pos
					w.say(m.id, "lost_you")
			else:
				m._lost_t = 0.0
			if danger and m.hits > 0 and m._threat_d < 24.0:
				flee(w, m)
		"lean":
			_lean(w, m)
		"wait":
			Walk.brake(m)
			m.crouch = m._threat_d < 150.0
			if w.phase == "night" and w.campus.in_zone(m.pos, "base"):      # this is where one runs to, not away from
				m.crouch = false
				if m.t > 3.0 and m._threat_d > 120.0:
					arrive(w, m)
			elif danger and hunted(w, m):
				flee(w, m)
		"home":
			_go_home(w, m, danger)
		"seat":
			m.crouch = false
			if m.pos.distance_to(m.post) > 7.0:
				_walk(w, m, m.post, _speed(m, false), 4.0)
			else:
				Walk.brake(m)
			if w.phase == "night":
				if danger:
					m.enter("wait")
					m.post = m.pos
				elif not _lend_shoulder(w, m):
					_answer_door(w, m)
		"hold":
			_hold(w, m, danger)
		"door":
			_door_duty(w, m)
		"flee":
			if _walk(w, m, m.hide_at, _speed(m, true) * (1.25 if m.lame else 1.0), 8.0):
				m.enter("hide")
				m.vel = Vector2.ZERO
				m.crouch = true
				m.hits = 0
				w.cue("hidden", m.pos, {"who": m.id})
		"hide":
			m.vel = Vector2.ZERO
			m.crouch = true
			if m.id == "cen" and m.pos.distance_to(m.hide_at) > 14.0:
				_walk(w, m, m.hide_at, 60.0, 6.0)
			if p.pos.distance_to(m.pos) < 44.0 and w.phase == "night" and m.once("found_n"):
				w.say(m.id, m.id + "_found")
		"ride":
			var ct := w.cart()
			m.pos = ct.pos
			m.vel = Vector2.ZERO
			m.face = Vector2.from_angle(ct.head)
			m.crouch = false
			if p.grab != "cart" and w.campus.in_zone(ct.pos, "base") and w.mates.you.mode != "push":
				step_off(w, m)
		"push":
			_push_home(w, m)


static func _front_open(w: World, m: Mate) -> bool:
	var d: Door = w.doors.clinic_w
	if w.phase == "day" or w.phase == "dawn" or not d.open or d.broken or not w.campus.in_zone(m.pos, "clinic"):
		return false
	if m.t < 0.6 or w.is_set("evac") or w.cart().pos.distance_to(d._mid) < 40.0:
		return false
	return w.player.pos.distance_to(d._mid) > 40.0 and not w.danger_near(d._mid, 130.0)


static func _walk(w: World, m: Mate, goal: Vector2, speed: float, near: float) -> bool:
	var there := Walk.go(w, m, goal, speed, w.nav.walk, near, 0.9)
	_doors(w, m)
	return there


static func _pull_shut(w: World, m: Mate) -> void:
	## Closes the door they opened behind them, and keeps at it if somebody was in the way.
	if m._shut == "" or not m.mode in ["home", "seat", "flee", "scene", "stay", "care", "follow"]:
		return
	var d: Door = w.doors[m._shut]
	var far := d._mid.distance_to(m.pos)
	if m.mode == "follow":           # nobody leaves a door open behind them at night with something on their heels
		if w.phase != "night" or d.broken or far > 90.0 or (not d.open and d.slide <= 0.0):
			m._shut = ""
		elif d.open and far > 15.0 and (w.tick_n + m.id.hash()) % 6 == 0 and w.danger_near(d._mid, 200.0) and Act.side(d, m.pos) == Act.side(d, w.player.pos):
			var own := [w.player]
			own.append_array(w.mates.values())
			for b: Body in own:
				if Campus.circle_rect(b.pos, b.r + 3.0, d._rect) != Vector2.ZERO or (b != m and b is Mate and (b as Mate).mode == "follow" and Act.side(d, b.pos) != Act.side(d, m.pos) and b.pos.distance_to(d._mid) < 70.0):
					return
			Gear.swing(w, d, false, false, m.id)
		return
	if d.broken or far > 74.0 or (not d.open and d.slide <= 0.0):
		m._shut = ""
	elif d.open and far > 21.0 and w.tick_n % 15 == 0:
		for b in w.bodies():
			if b.pos.distance_to(d._mid) < 26.0 and (not b is Sick or (b as Sick).delay <= 0.0):
				return
		Gear.swing(w, d, false, true, m.id)


static func _doors(w: World, m: Mate) -> void:
	## Open what is in the way.
	if m.vel.length_squared() < 40.0 or (m.mode == "seat" and w.phase == "night"):       # their chair is in here
		return
	var ahead := m.pos + m.vel.normalized() * 13.0
	for d: Door in w.doors.values():
		if d.broken:
			continue
		if not d.open and not d.latched and Campus.circle_rect(ahead, 7.0, d._rect) != Vector2.ZERO:
			if not Reach.barred(w, d):
				Gear.swing(w, d, true, true, m.id)
				m._shut = d.id


static func _outside(w: World, d: Door, reach: float, coming := false) -> bool:
	## Is one of us on the far side of this door, and if asked, on the way in?
	var people: Array = [w.player]
	people.append_array(w.mates.values())
	for b: Body in people:
		var to := d._mid - b.pos
		if w.campus.in_zone(b.pos, "base") or to.length() > reach:
			continue
		if not coming or b.vel.dot(to.normalized()) > 20.0 or (b == w.player and w.player.grab == "cart" and b.face.dot(to.normalized()) > 0.6):
			return true
	return false


static func _answer_door(w: World, m: Mate) -> void:
	## Whoever is already home gets up to open for people coming back.
	if m.lame or (w.tick_n + m.id.hash()) % 12 != 0:
		return
	for q: Mate in w.mates.values():
		if q.mode == "door":
			return
	for id: String in ["base_e", "base_s"]:
		var d: Door = w.doors[id]
		if d.broken or Reach.barred(w, d):
			continue
		if d.open:       # left open behind somebody: shut it, unless the player is standing there
			if w.phase_t < 8.0 or _outside(w, d, 130.0) or w.player.pos.distance_to(d._mid) < 46.0 or w.danger_near(d._mid, 60.0):
				continue
		elif not _outside(w, d, 84.0, true):
			continue
		var opening := not d.open
		m._shut = id
		m.enter("door")
		m.drop_path()
		if opening and m.once("door_" + id):
			w.say(m.id, _own(m, "at_door"))
		return


static func beset(w: World) -> String:
	## The door of the classroom that is being beaten hardest and still stands. "" when none is.
	var best := ""
	var most := 0
	for id: String in ["base_e", "base_s"]:
		var n := 0
		for s in w.sick:
			if s.door == id and s.mode == "bang" and s.delay <= 0.0 and (s.heat > 4.0 or s.tgt != "") and s.pos.distance_to((w.doors[id] as Door)._mid) < 40.0:
				n += 1
		for q: Mate in w.mates.values():       # not everybody at the same door
			if q.brace == id:
				n -= 1
		if n > most and (w.doors[id] as Door).blocks():
			most = n
			best = id
	return best


static func _lend_shoulder(w: World, m: Mate) -> bool:
	if m.lame or m.hits > 1 or (w.tick_n + m.id.hash()) % 12 != 0 or not w.campus.in_zone(m.pos, "base"):
		return false
	var id := beset(w)
	if id == "":
		return false
	m.brace = id
	m.enter("hold")
	m._wait_t = 0.0
	m.drop_path()
	if w.day != int(w.flags.get("held_" + m.id, 0)):
		w.flags["held_" + m.id] = w.day
		w.say(m.id, m.id + "_hold")
	return true


static func _hold(w: World, m: Mate, danger: bool) -> void:
	var d: Door = w.doors.get(m.brace)
	var over := d == null or not d.blocks()
	if not over:
		var busy := false
		for s in w.sick:
			if s.door == d.id and s.mode == "bang" and s.delay <= 0.0 and (s.heat > 4.0 or s.tgt != ""):
				busy = true
		m._wait_t = 0.0 if busy else m._wait_t + Tune.DT
		over = m._wait_t > 2.5
	if over or danger:
		m.brace = ""
		m.enter("seat")
		return
	var side := -13.0 if m.id == "cen" else 13.0       # the middle is for the player
	var spot := d._mid + (Vector2(-15, side) if d._axis == "v" else Vector2(side, -15))
	if m.pos.distance_to(spot) > 5.0:
		Walk.go(w, m, spot, 96.0, w.nav.walk, 4.0, 0.6)
	else:
		Walk.brake(m)
		m.turn_to(d._mid - m.pos, 0.3)


static func _door_duty(w: World, m: Mate) -> void:
	var d: Door = w.doors.get(m._shut)
	if d == null or d.broken or m.t > 26.0:
		m._shut = ""
		m.enter("seat")
		return
	var spot := d._mid + (Vector2(-19, 15) if d._axis == "v" else Vector2(-17, -17))
	if m.pos.distance_to(spot) > 6.0:
		Walk.go(w, m, spot, 92.0, w.nav.walk, 5.0, 0.6)
		return
	Walk.brake(m)
	m.turn_to(d._mid - m.pos, 0.2)
	var waiting := _outside(w, d, 84.0)
	if not d.open:
		if waiting and d.slide <= 0.0:
			Gear.swing(w, d, true, true, m.id)
			m.t = 0.0
		elif not waiting and m.t > 1.0:
			m._shut = ""
			m.enter("seat")
	elif not waiting and m.t > 0.8 and d.slide >= 1.0:
		Gear.swing(w, d, false, true, m.id)
		m.t = 0.0


static func _own(m: Mate, key: String) -> String:
	## 揚塵家 has no voice: what the others would call out is a message.
	return "yang_" + key if m.id == "yang" else key


static func _reason(w: World, m: Mate, goal: Vector2) -> String:
	for th: Thing in w.things.values():
		if th.kind == "table" and th.wedge != "" and th.pos.distance_to(m.pos) < 90.0:
			return "table"
	for d: Door in w.doors.values():
		if d.plank > 0.0 and d._mid.distance_to(m.pos) < 90.0:
			return "board"
	if m._threat_d < 160.0:
		return "sick"
	return "way"


static func _care(w: World, m: Mate) -> void:
	var man: Mate = w.mates.man
	if man.ankle >= 1.0 or not man.lame or man.mode in ["ride", "lean"] or m.pos.distance_to(man.pos) > 46.0:
		return
	var before := man.ankle
	man.ankle = minf(1.0, man.ankle + Tune.DT / (Tune.FIX_LIT if w.is_set("clinic_lamp") else Tune.FIX_DARK))
	if man.ankle >= 1.0 and before < 1.0:
		w.say("you", "you_wrapped")
		w.note("wrapped", {"lamp": w.is_set("clinic_lamp")})
		if w.is_set("clinic_lamp"):
			w.flags.clinic_lamp = false     # saves what is left for whoever comes
			w.cue("lamp_off", w.anchor("clinic_lamp"))


static func _pack_up(w: World, m: Mate) -> void:
	## 李晨恩 coils cable beside the speaker and slips behind the backdrop when it gets close.
	if m.pos.distance_to(m.post) > 10.0:
		_walk(w, m, m.post, _speed(m, false), 6.0)
	else:
		Walk.brake(m)
	if w.phase == "day":
		return
	if m._threat_d < 118.0:
		m.enter("hide")
		m.crouch = true
		m.drop_path()
		w.cue("hidden", m.pos, {"who": m.id})
		w.say("cen", "cen_hides")
		if not w.noted("fled_cen"):
			w.note("cen_hid", {"song": w.speaker().playing})
		return
	var before := m.pack
	m.pack = minf(1.0, m.pack + Tune.DT / Tune.PACK_TIME)
	if m.pack >= 1.0 and before < 1.0:
		w.say("cen", "cen_packed")
		m.enter("hide")
		m.drop_path()


static func _lean(w: World, m: Mate) -> void:
	var p := w.player
	var side := Vector2(-p.face.y, p.face.x)
	if side.dot(m.pos - p.pos) < 0.0:
		side = -side
	var spot := p.pos + side * 11.0
	var d := m.pos.distance_to(spot)
	if d > 46.0 or p.grab != "" or p.hurt_t > 0.0:
		m.enter("follow")
		return
	m.vel = (spot - m.pos) * 9.0
	m.vel = m.vel.limit_length(62.0)
	if p.vel.length() > 5.0:
		m.turn_to(p.face, 0.2)


static func _go_home(w: World, m: Mate, danger: bool) -> void:
	if w.campus.in_zone(m.pos, "base") and m.pos.distance_to(w.anchor("base_e_in")) > 20.0 and m.pos.distance_to(w.anchor("base_s_in")) > 16.0:
		arrive(w, m)
		return
	# hold back when infected stand on the way, but never for long
	if m._threat_d < 100.0 and not hunted(w, m) and not m.lame:
		var ahead := (m._threat - m.pos).normalized().dot(m.vel.normalized())
		if (ahead > 0.4 or m.vel.length() < 4.0) and m._wait_t < 7.0:
			m._wait_t += Tune.DT
			m.crouch = true
			Walk.brake(m)
			if m.once("hold_" + w.campus.zone_id(m.pos)):
				w.say(m.id, _own(m, "holding"))
			return
	elif m._threat_d > 160.0:
		m._wait_t = 0.0
	m.crouch = false
	var there := _walk(w, m, _way_out(w, m, m.pos, w.anchor("base_center"), 24.0), _speed(m, danger or m._threat_d < 150.0), 8.0)
	if m.vel.length() < 4.0 and not there:
		m._lost_t += Tune.DT
		if m._lost_t > 3.0 and m._lost_t < 3.1:
			w.say(m.id, _own(m, "blocked_" + _reason(w, m, w.anchor("base_center"))))
	else:
		m._lost_t = 0.0
	if danger and m.hits > 0 and m._threat_d < 26.0:
		flee(w, m)


static func _crowd(w: World, at: Vector2) -> int:
	var n := 0
	for s in w.sick:
		if s.delay <= 0.0 and s.group != "street" and s.pos.distance_squared_to(at) < 120.0 * 120.0:
			n += 1
	return n


static func _way_out(w: World, m: Mate, from: Vector2, goal: Vector2, near: float) -> Vector2:
	## Leaving the clinic: when something is at the front door and nothing at the side one,
	## they lift the latch and go out under the canopy.
	var d: Door = w.doors.clinic_s
	if not w.campus.in_zone(from, "clinic") or w.campus.in_zone(goal, "clinic") or from.y > d._mid.y - 4.0:
		m.via = ""
		return goal
	if m.via == "":
		if not d.latched or m.id == "cen" or _crowd(w, (w.doors.clinic_w as Door)._mid) == 0 or _crowd(w, d._mid) > 0:
			return goal
		m.via = d.id
		m.drop_path()
		w.say(m.id, m.id + "_side", 0.4)
	if not d.latched:
		m.via = ""
		return goal
	var spot := d._mid + Vector2(0, -near)
	if from.distance_to(spot) < 16.0:
		d.latched = false
		w._dirty = true
		w.cue("unlatch", d._mid, {"id": d.id})
		w.note("side_door")
		Gear.swing(w, d, true, true, m.id)
		m.via = ""
		m.drop_path()
	return spot


static func arrive(w: World, m: Mate) -> void:
	m.post = w.anchor("seat_" + m.id)
	m.enter("seat")
	m.drop_path()
	m.crouch = false
	m.hits = 0
	if not m.home_night and w.phase == "night":
		m.home_night = true
		w.say(m.id, m.id + "_arrived")
		w.cue("arrived", m.pos, {"who": m.id})
		w.note("home_" + m.id)
		Items.gain(w, 15, "rescue")


static func step_off(w: World, m: Mate) -> void:
	var ct := w.cart()
	ct.rider = ""
	var h := Vector2.from_angle(ct.head)
	for k: Vector2 in [Vector2(-h.y, h.x) * 17.0, Vector2(h.y, -h.x) * 17.0, h * 24.0, -h * 24.0]:
		if w.fits(ct.pos + k, 5.0, "cart"):
			m.pos = ct.pos + k
			break
	m._prev = m.pos
	if w.campus.in_zone(m.pos, "base"):
		arrive(w, m)
	else:
		m.enter("wait")
		m.post = m.pos
	w.cue("off_cart", m.pos, {"who": m.id})


static func _push_home(w: World, m: Mate) -> void:
	var ct := w.cart()
	var man: Mate = w.mates.man
	if ct.rider == "" or w.player.grab == "cart":
		m.enter("follow")
		return
	var h := Vector2.from_angle(ct.head)
	var hand := ct.pos - h * Tune.CART_HANDLE
	if m.t < 4.0 and m.pos.distance_to(hand) > 7.0 and not m._on_cart:
		if (m.pos - ct.pos).dot(h) > 4.0 and m.pos.distance_to(ct.pos) < 30.0:
			ct.head = wrapf(ct.head + PI, -PI, PI)
			ct._prev_head = ct.head
		Walk.go(w, m, hand, 80.0, w.nav.walk, 6.0, 0.5)
		w.shift(m, m.vel * Tune.DT)
		return
	if not m._on_cart:
		m._on_cart = true
		m.pos = Gear._solid_out(w, hand, m.r)
	if w.campus.in_zone(ct.pos, "base") and ct.pos.distance_to(w.anchor("base_e_in")) > 26.0 and ct.pos.distance_to(w.anchor("base_s_in")) > 22.0:
		m._on_cart = false
		step_off(w, man)
		arrive(w, m)
		return
	var want := Vector2.ZERO
	if m._threat_d < 104.0 and m._wait_t < 9.0:
		m._wait_t += Tune.DT
		if m.once("push_hold_" + w.campus.zone_id(m.pos)):
			w.say("you", "you_holds_cart")
	else:
		if m._threat_d > 170.0:
			m._wait_t = 0.0
		var goal := w.player.pos if m.along else w.anchor("base_center")
		if not m.along or ct.pos.distance_to(goal) > 48.0:
			want = _cart_route(w, m, ct, _way_out(w, m, ct.pos, goal, 34.0))
	var from := ct.pos
	Gear.drive(w, m, ct, want, Tune.MATE_CART * (1.3 if m.along and ct.pos.distance_to(w.player.pos) > 110.0 else 1.0))
	Gear._wheels(w, m, ct, from, false)
	m.walked += m.pos.distance_to(m._prev)
	m.vel = Vector2.from_angle(ct.head) * maxf(1.0, m._push_v)
	_doors(w, m)
	for d: Door in w.doors.values():
		if not d.open and not d.latched and not d.broken and d._mid.distance_to(ct.pos) < 40.0 and m._push_v > -1.0:
			var to := (d._mid - ct.pos).normalized()
			if to.dot(Vector2.from_angle(ct.head)) > 0.5:
				Gear.swing(w, d, true, true, m.id)
	if m._stuck_cart > 2.2:       # wedged on a corner: back off, then try again
		Gear.drive(w, m, ct, -Vector2.from_angle(ct.head), 40.0)
		if m._stuck_cart > 3.0:
			m._stuck_cart = 0.0
			m.drop_path()
	if want != Vector2.ZERO and from.distance_to(ct.pos) < 0.15:
		m._stuck_cart += Tune.DT
	elif m._stuck_cart <= 2.2:
		m._stuck_cart = maxf(0.0, m._stuck_cart - Tune.DT)
	else:
		m._stuck_cart += Tune.DT


static func _cart_route(w: World, m: Mate, ct: Thing, goal: Vector2) -> Vector2:
	m._repath -= Tune.DT
	if m._path.is_empty() or m._repath <= 0.0:
		m._path = w.nav.path(w.nav.roll, ct.pos, goal)
		m._pi = 0
		m._repath = 1.6
	if m._path.is_empty():
		return Vector2.ZERO
	var last := m._path.size() - 1
	while m._pi < last and ct.pos.distance_to(m._path[m._pi]) < 15.0:
		m._pi += 1
	if m._pi < last and w.nav.clear(w.nav.roll, ct.pos, m._path[m._pi + 1]):
		m._pi += 1
	return (m._path[m._pi] - ct.pos).normalized()
