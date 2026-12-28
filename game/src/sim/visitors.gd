class_name Visitors
extends RefCounted
## The people of the festival. In the afternoon they stroll between stalls, step aside for a
## moving speaker and gather when music plays. When it starts, those near the gate run; the
## others see somebody run and wonder, until they see why. Nobody is ever taken off the campus:
## each of them reaches a way out, hides, or lies where they fell until they get up again.

const OUT := [[508.6, 53.0], [508.6, 123.0], [2.4, 89.5]]     ## where the roads leave the campus, in tiles
const HEAD := [0, 0, 186]    ## and that many steps later: from the old campus the ways to the east look as long as they were
const FAR := 620.0           ## people this far from the picture are only moved now and then
const CELL := 128.0          ## fear spreads through a grid this coarse
const QUAD_LIE := 6
const LIE := 34              ## that many stay lying there at the most


static func eye(w: World) -> Vector2:
	var at := w.eye()
	return at if at.is_finite() else w.player.pos


static func step(w: World) -> void:
	var sp := w.speaker()
	var panic := w.phase == "siren" or w.phase == "night"
	var at := eye(w)
	if panic and w.tick_n % 6 == 0:
		_fear(w)
	for q in w.crowd:
		if q.gone:
			continue
		var turn := w.tick_n + q._n
		var many := 1.0
		if not q.mode in ["act", "race", "tag"] and at.distance_squared_to(q.pos) > FAR * FAR:
			var every := 4 if q.mode in ["flee", "trip"] else 6
			if turn % every != 0:
				continue
			many = every
		q.t += Tune.DT * many
		if panic and (many > 1.0 or turn % 6 == 0) and not q.mode in ["flee", "trip", "hit", "down", "act", "race", "tag", "hide"]:
			_startle(w, q)
		match q.mode:
			"act":
				_perform(w, q)
			"race", "tag":
				pass                     # Sports and Pals move their feet
			"hit":
				q.vel = q.vel.move_toward(Vector2.ZERO, 5.0)
				if q.t > 0.5:
					q.enter("down")
			"down":
				q.vel = Vector2.ZERO
				q.wait -= Tune.DT * many
				if q.wait <= 0.0:
					_settled(w, q)
			"trip":
				q.vel = q.vel.move_toward(Vector2.ZERO, 6.0)
				if q.t > 0.9:
					q.enter("flee")
			"gape":
				Walk.brake(q)
				q.heed -= Tune.DT * many
				if q.heed <= 0.0:
					run(w, q)
			"hide":
				Walk.brake(q)
				if q.fate == "hide" and q.t > 8.0 and turn % 30 == 0 and w.danger_near(q.pos, 90.0):
					q.fate = ""
					run(w, q)
			"flee":
				_flee(w, q, many)
			"leave":
				if Walk.go(w, q, w.anchor("bus_far"), 74.0, w.nav.walk, 14.0, 2.0) or q.t > 60.0:
					_out(w, q)
			"stand":
				if q.kin != "":
					_tag_along(w, q)
				elif q.post.distance_to(q.pos) > 9.0:
					Walk.go(w, q, q.post, 52.0, w.nav.walk, 6.0, 2.0)
				else:
					Walk.brake(q)
					if q.helper or (sp.playing and q.pos.distance_to(sp.pos) < 190.0):
						q.turn_to(sp.pos - q.pos, 0.08)
			_:
				_stroll(w, q, sp)
		if many == 1.0:
			_make_way(w, q)
		if q.vel.length_squared() > 0.5:
			var from := q.pos
			w.shift(q, q.vel * Tune.DT * many)
			q.walked += q.pos.distance_to(from)
	if panic and w.tick_n % 60 == 0:
		_sweep(w)
	if w.phase == "night" and w.tick_n % 120 == 0:
		_late(w)


static func _stroll(w: World, q: Passer, sp: Thing) -> void:
	q.wait -= Tune.DT
	if q.wait > 0.0:
		Walk.brake(q)
		if sp.playing and q.pos.distance_to(sp.pos) < 240.0:
			q.turn_to(sp.pos - q.pos, 0.08)
		return
	if w.is_set("closing") and q.heed > 0.0:       # the ones who go home when they are asked to
		q.enter("leave")
		q.drop_path()
		return
	var lane: Array = w.campus.lanes[q.lane]
	var goal := Vector2(lane[q.at][0], lane[q.at][1]) * 16.0
	if Walk.go(w, q, goal, q.speed, w.nav.walk, 16.0, 2.5):
		q.at = (q.at + 1) % lane.size()
		q.wait = w.rng.randf_range(0.0, 3.4) if w.rng.randf() < 0.5 else 0.0


static func _tag_along(w: World, q: Passer) -> void:
	## A child in the afternoon: never still for long, never far from the hand it came with.
	var kin := w.passer(q.kin)
	if kin == null or kin.gone:
		Walk.brake(q)
		return
	q.wait -= Tune.DT
	if q.wait <= 0.0:
		q.wait = w.rng.randf_range(0.9, 4.0)
		var to := kin.pos + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(11.0, 30.0)
		q.post = to if w.fits(to, 6.0) and w.sees(kin.pos, to, true) else kin.pos + Vector2(12, 3)
	var d := q.post - q.pos
	if d.length() < 3.0:
		Walk.brake(q)
		q.turn_to(kin.pos - q.pos, 0.06)
	else:
		q.vel = q.vel.lerp(d.normalized() * minf(62.0, d.length() * 4.0), 0.2)
		q.turn_to(q.vel, 0.24)


static func _perform(w: World, q: Passer) -> void:
	if not q.going:
		Walk.brake(q)
	elif Walk.go(w, q, q.post, q.speed, w.nav.walk, 5.0, 0.8):
		q.going = false


static func _sweep(w: World) -> void:
	for i in range(w.crowd.size() - 1, -1, -1):
		if w.crowd[i].gone:
			w.crowd.remove_at(i)


# --------------------------------------------------------------------------
# Panic
# --------------------------------------------------------------------------
static func fates(w: World) -> void:
	## Decided the moment it starts, for those whom nobody is watching. What happens in front of the
	## player is up to the infected and to luck.
	var all := 0
	for q in w.crowd:
		if q.mode in ["act", "race"] and not q.id.begins_with("sp_") and not q.id.begins_with("c_") or q.gone:
			continue
		all += 1
		if q.safe:
			continue
		var roll := w.rng.randf()
		var old := in_quad(q.pos)
		if roll < 0.13 and old:
			q.fate = "east"
		elif roll < 0.18:
			q.fate = "hide"
		elif roll < (0.27 if old else 0.36):
			q.fate = "lost"
	w.flags.fair = {"all": all, "out": 0, "seen_out": 0, "turned": 0, "down": 0}


static func count(w: World, what: String) -> void:
	var d: Dictionary = w.flags.get("fair", {})
	if d.has(what):
		d[what] = int(d[what]) + 1


static func _fear(w: World) -> void:
	## Where somebody is running, or worse. One look into this grid instead of a look at everybody.
	var g := {}
	for q in w.crowd:
		if not q.gone and q.mode in ["flee", "trip", "hit"]:
			g[Vector2i(q.pos / CELL)] = q.pos
	if w.player.running:
		g[Vector2i(w.player.pos / CELL)] = w.player.pos
	for f in w.fires:
		g[Vector2i(f.pos / CELL)] = f.pos
	w._fear_at = g


static func _startle(w: World, q: Passer) -> void:
	for s in w.sick:
		if s.delay <= 0.0 and s.pos.distance_squared_to(q.pos) < 190.0 * 190.0 and w.sees(q.pos, s.pos, false):
			run(w, q)
			return
	if q.mode == "gape" or q.mode == "leave":
		return
	var from := Vector2.INF
	var m := Vector2i(q.pos / CELL)
	for y in range(m.y - 1, m.y + 2):
		for x in range(m.x - 1, m.x + 2):
			var there: Variant = w._fear_at.get(Vector2i(x, y))
			if there != null and (there as Vector2).distance_squared_to(q.pos) < 150.0 * 150.0 and w.sees(q.pos, there, false):
				from = there
				break
	if from.is_finite() or (w.is_set("bell") and not EastLife.deaf(w, q) and w.rng.randf() < 0.07):
		q.enter("gape")
		q.heed = w.rng.randf_range(1.8, 5.0) if from.is_finite() else w.rng.randf_range(2.5, 9.0)
		if from.is_finite():
			q.face = (from - q.pos).normalized()
		if w.rng.randf() < 0.5:
			w.mutter(q, "what%d" % (w.rng.randi() % 6))


static func run(w: World, q: Passer) -> void:
	if q.mode in ["hit", "down", "act", "race", "flee", "trip"]:
		return
	if q.fate == "hide" and not w.danger_near(q.pos, 120.0):
		q.enter("hide")
		q.anim = "cower"
		q.vel = Vector2.ZERO
		return
	q.enter("flee")
	q.drop_path()
	q._aim = Vector2.ZERO
	q.speed = w.rng.randf_range(84.0, 112.0) * (0.72 if q.kind == "elder" else 1.0)
	q.heed = w.rng.randf_range(0.8, 7.0) if not q.safe and w.rng.randf() < 0.17 else 0.0
	if q.kin != "":
		var kin := w.passer(q.kin)
		q.speed = (kin.speed if kin != null else 100.0) + 8.0
	elif q.safe:             # with a child on the hand, and nothing would make them let go of it
		q.speed = 100.0
	var roll := w.rng.randf()
	if roll < 0.22:
		w.cue("scream", q.pos, {"who": q.id, "how": "short" if roll < 0.14 else "long"})
		w.mutter(q, "scream%d" % (w.rng.randi() % 3), "scream")
	elif roll < 0.6:
		w.mutter(q, ("east%d" % (w.rng.randi() % 3)) if q.fate == "east" else ("run%d" % (w.rng.randi() % 5)))


static func _flee(w: World, q: Passer, many: float) -> void:
	if q.kin != "":
		var kin := w.passer(q.kin)
		if kin == null or kin.gone:
			_out(w, q)
			return
		if kin.mode == "flee" and q.pos.distance_to(kin.pos) < 120.0:
			var to := kin.pos - kin.face * 10.0 - q.pos
			q.vel = q.vel.lerp(to.limit_length(1.0) * q.speed if to.length() > 5.0 else kin.vel, 0.3)
			q.turn_to(q.vel, 0.3)
			return
	if (w.tick_n + q._n) % 20 < int(many):
		if q._was.distance_squared_to(q.pos) < 16.0:       # something is in the way
			q._held += 1
			if _doors(w, q):
				return
		else:
			q._held = 0
		q._was = q.pos
	var f := w.way_out(q.fate == "east" and w.phase == "siren")
	if q._aim == Vector2.ZERO or q.pos.distance_squared_to(q._aim) < 120.0 or (w.tick_n + q._n) % 20 == 0 or many > 1.0:
		q._aim = f.ahead(q.pos, 1 if q._held > 0 else (3 if many == 1.0 else 2))
	# whoever ran past the dormitories is on the road out; where nobody looks that is far enough
	if f.there(q.pos) or q.t > 90.0 or (many > 1.0 and q.pos.x > East.EDGE and not q.id.begins_with("east_") and not _watched(w, q.pos)):
		if q.fate == "east":
			q.fate = ""        # nobody gets out there
			q._aim = Vector2.ZERO
			return
		_out(w, q)
		return
	var dir := (q._aim - q.pos).normalized()
	if q._held > 0:              # around whoever is crouching there
		dir = (dir + Vector2(-dir.y, dir.x) * (0.9 if (q._n + q._held) % 2 == 0 else -0.9)).normalized()
	if many == 1.0:
		var fire := Fires.near(w, q.pos, 30.0)
		if fire != null:
			dir = (dir + (q.pos - fire.pos).normalized() * 1.2).normalized()
		for s in w.sick:
			if s.delay <= 0.0 and s.pos.distance_squared_to(q.pos) < 52.0 * 52.0:
				dir = (dir + (q.pos - s.pos).normalized() * 0.9).normalized()
				q.fate = ""
				break
		if not q.seen and (w.tick_n + q._n) % 15 == 0 and q.pos.distance_squared_to(w.player.pos) < 330.0 * 330.0 and w.sees(w.player.pos, q.pos, false):
			q.seen = true
		if q.heed > 0.0 and q.t > q.heed:
			q.heed = 0.0
			q.enter("trip")
			w.cue("trip", q.pos, {"who": q.id})
			if w.rng.randf() < 0.6:
				_drop(w, q)
			return
	elif q.fate == "lost" and (w.phase == "night" or w.phase_t > 10.0) and w.rng.randf() < 0.012 * many and not _watched(w, q.pos):
		_unseen(w, q)
		return
	q.vel = q.vel.lerp(dir * q.speed, 0.2 if many == 1.0 else 0.8)
	q.turn_to(q.vel, 0.26 if many == 1.0 else 3.0)
	Walk.unstick(q, q.speed)


static func _out(w: World, q: Passer) -> void:
	q.gone = true
	count(w, "out")
	if q.seen:
		count(w, "seen_out")
	w.cue("visitor_left", q.pos)


static func _doors(w: World, q: Passer) -> bool:
	## Nobody knocks now. A door that will not open is where somebody ends up sitting.
	for d: Door in w.doors.values():
		if d.open or d.broken or d.id.begins_with("base") or d._mid.distance_squared_to(q.pos) > 34.0 * 34.0 or (d._mid - q.pos).dot(q._aim - q.pos) < 0.0:
			continue
		if d.latched or d.plank > 0.0 or Reach.barred(w, d):
			if q._held < 3:
				w.cue("bang", d._mid, {"id": d.id, "angry": false, "hp": d.hp / d._hp_max, "kind": d._kind})
				return false
			q.fate = "hide"
			q.enter("hide")
			q.anim = "cower"
			q.vel = Vector2.ZERO
			return true
		Gear.swing(w, d, true, false, q.id)
		q._held = 0
		return false
	return false


static func _drop(w: World, q: Passer) -> void:
	w.mark(["bag", "shoe", "phone", "papers"][w.rng.randi() % 4], q.pos + Vector2(w.rng.randf_range(-14, 14), w.rng.randf_range(2, 12)))


static func _watched(w: World, at: Vector2) -> bool:
	return at.distance_squared_to(eye(w)) < 520.0 * 520.0 or at.distance_squared_to(w.player.pos) < 520.0 * 520.0


static func _unseen(w: World, q: Passer) -> void:
	## Far from the player, where nobody is looking. They only find what is left.
	q.enter("down")
	q.vel = Vector2.ZERO
	q.wait = w.rng.randf_range(10.0, 40.0)
	q.turns = w.rng.randf() < 0.4
	w.mark("blood", q.pos)
	_drop(w, q)


static func caught(w: World, q: Passer, s: Sick) -> void:
	if Pals.slips(w, q, s):
		return
	q.enter("hit")
	q.going = false
	q.face = (s.pos - q.pos).normalized()
	q.vel = -q.face * 70.0
	q.wait = w.rng.randf_range(7.0, 14.0)
	q.turns = q.role != "" or (w.rng.randf() < 0.82 and not _stays(w, q.pos))
	s.enter("feed")
	s.vel = Vector2.ZERO
	s.face = -q.face
	s.wait = w.rng.randf_range(2.6, 3.8)
	s.tgt = ""
	w.cue("bitten", q.pos, {"who": q.id})
	w.mark("blood", q.pos)
	if w.rng.randf() < 0.5:
		_drop(w, q)
	w.cue("scream", q.pos, {"who": q.id, "how": "cut"})
	w.mutter(q, "scream%d" % (w.rng.randi() % 3), "scream")


static func _settled(w: World, q: Passer) -> void:
	## Some time on the ground: they get up, or they do not.
	if q.turns and Outbreak.rise(w, q):
		count(w, "turned")
		return
	q.gone = true
	var left := Passer.new()
	Pack.load_into(left, Pack.save(q))
	left.gone = false
	left._prev = left.pos       # not saved, and nothing moves them any more: the picture would look for them at (0, 0)
	left.turns = q.turns
	w.lying.append(left)
	count(w, "down")
	if w.lying.size() > LIE:
		for i in w.lying.size():
			if not _watched(w, w.lying[i].pos) and not in_quad(w.lying[i].pos):
				w.lying.remove_at(i)
				break


static func in_quad(at: Vector2) -> bool:
	## The old quad, where the player lives.
	return at.x < 88.0 * 16.0 and at.y < 47.0 * 16.0


static func _stays(w: World, at: Vector2) -> bool:
	## The first few who fall near the classroom are not all to get up again. Whoever goes out later has to pass them.
	return in_quad(at) and w.lying.filter(func(q: Passer) -> bool: return in_quad(q.pos)).size() < QUAD_LIE and w.rng.randf() < 0.6


static func _late(w: World) -> void:
	## One of those who have been lying there all the time.
	if w.flags.has("cut") or int(w.flags.get("late_n", 0)) >= 2 + w.day or w.phase_t < 30.0 or w.rng.randf() > 0.12:
		return
	for i in w.lying.size():
		var q := w.lying[i]
		var far := q.pos.distance_to(w.player.pos)
		if q.covered or far < 74.0 or far > 210.0 or q.kind == "child" or q.who == "manga" or not w.sees(w.player.pos, q.pos, false):
			continue
		if Outbreak.rise(w, q, true):
			w.flags.late_n = int(w.flags.get("late_n", 0)) + 1
			w.lying.remove_at(i)
			count(w, "turned")
		return


static func _make_way(w: World, q: Passer) -> void:
	var p := w.player
	if p.grab == "" or q.mode in ["act", "race", "hit", "down", "flee", "trip", "hide"]:
		return
	var th: Thing = w.things[p.grab]
	var d := q.pos - th.pos
	var ahead := p.vel.normalized() if p.vel.length() > 5.0 else Vector2.ZERO
	if d.length() < 30.0 and d.normalized().dot(ahead) > 0.1:
		var side := Vector2(-ahead.y, ahead.x)
		if side.dot(d) < 0.0:
			side = -side
		q.vel = q.vel.lerp(side * 74.0, 0.3)
		q.turn_to(th.pos - q.pos, 0.2)
		if q.wait < 0.4:
			q.wait = 0.4


static func follow_speaker(w: World) -> void:
	var sp := w.speaker()
	var i := 0
	for q in w.crowd:
		if q.helper:
			var side := -1.0 if i == 0 else 1.0
			for k: Vector2 in [Vector2(side * 30.0, 14.0), Vector2(side * 34.0, -14.0), Vector2(side * 24.0, 26.0)]:
				if w.fits(sp.pos + k, 6.0, "speaker"):
					q.post = sp.pos + k
					break
			q.drop_path()
			i += 1
