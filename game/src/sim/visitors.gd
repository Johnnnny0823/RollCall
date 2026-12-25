class_name Visitors
extends RefCounted
## The people of the festival. In the afternoon they stroll between stalls, step aside for a
## moving speaker and gather when music plays. When it starts, those near the gate run; the
## others see somebody run and wonder, until they see why.

const OUT := [[40.0, 53.0], [11.0, 90.0], [200.0, 53.0]]     ## ways off the campus, in tiles
const FAR := 620.0           ## people this far from the picture are only moved now and then


static func step(w: World) -> void:
	var sp := w.speaker()
	var panic := w.phase == "siren" or w.phase == "night"
	var at := w.eye() if w.eye().is_finite() else w.player.pos
	for q in w.crowd:
		if q.gone:
			continue
		if q.mode != "act" and q.mode != "flee" and q.mode != "down" and (w.tick_n + q.id.hash()) % 5 != 0 and at.distance_squared_to(q.pos) > FAR * FAR:
			continue
		q.t += Tune.DT
		if panic and (w.tick_n + q.id.hash()) % 6 == 0 and not q.mode in ["flee", "hit", "down", "act"]:
			_startle(w, q, at)
		match q.mode:
			"act":
				_perform(w, q)
			"hit":
				q.vel = q.vel.move_toward(Vector2.ZERO, 5.0)
				if q.t > 0.5:
					q.enter("down")
			"down":
				q.vel = Vector2.ZERO
				q.wait -= Tune.DT
				if q.wait <= 0.0:
					Outbreak.rise(w, q)
			"gape":
				Walk.brake(q)
				q.heed -= Tune.DT
				if q.heed <= 0.0:
					run(w, q)
			"flee":
				var out := Vector2(OUT[q.lane][0], OUT[q.lane][1]) * 16.0
				if Walk.go(w, q, out, q.speed, w.nav.walk, 16.0, 1.6) or q.t > 60.0:
					q.gone = true
					w.cue("visitor_left", q.pos)
			"leave":
				if Walk.go(w, q, w.anchor("bus_far"), 74.0, w.nav.walk, 14.0, 2.0) or q.t > 60.0:
					q.gone = true
					w.cue("visitor_left", q.pos)
			"stand":
				if q.post.distance_to(q.pos) > 9.0:
					Walk.go(w, q, q.post, 52.0, w.nav.walk, 6.0, 2.0)
				else:
					Walk.brake(q)
					if q.helper or (sp.playing and q.pos.distance_to(sp.pos) < 190.0):
						q.turn_to(sp.pos - q.pos, 0.08)
			_:
				_stroll(w, q, sp)
		_make_way(w, q)
		if q.vel.length_squared() > 0.5:
			var from := q.pos
			w.shift(q, q.vel * Tune.DT)
			q.walked += q.pos.distance_to(from)
	if panic and w.tick_n % 60 == 0:
		_sweep(w, at)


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


static func _perform(w: World, q: Passer) -> void:
	if not q.going:
		Walk.brake(q)
	elif Walk.go(w, q, q.post, q.speed, w.nav.walk, 5.0, 0.8):
		q.going = false


static func _sweep(w: World, at: Vector2) -> void:
	## Once it is dark, whoever is out of sight and on their way has made it off the campus.
	for i in range(w.crowd.size() - 1, -1, -1):
		var q := w.crowd[i]
		if w.phase == "night" and not q.gone and not q.mode in ["act", "hit", "down"] and q.pos.distance_squared_to(at) > 460.0 * 460.0:
			q.gone = true
		if q.gone:
			w.crowd.remove_at(i)


# --------------------------------------------------------------------------
# Panic
# --------------------------------------------------------------------------
static func _startle(w: World, q: Passer, _at: Vector2) -> void:
	for s in w.sick:
		if s.delay <= 0.0 and s.pos.distance_squared_to(q.pos) < 190.0 * 190.0 and w.sees(q.pos, s.pos, false):
			run(w, q)
			return
	if q.mode == "gape" or q.mode == "leave":
		return
	var p := w.player
	var from := Vector2.INF
	if p.running and p.pos.distance_squared_to(q.pos) < 120.0 * 120.0 and w.sees(q.pos, p.pos, false):
		from = p.pos
	else:
		for k in w.crowd:
			if k.mode == "flee" and not k.gone and k.pos.distance_squared_to(q.pos) < 130.0 * 130.0 and w.sees(q.pos, k.pos, false):
				from = k.pos
				break
	if from.is_finite() or (w.is_set("bell") and w.rng.randf() < 0.1):
		q.enter("gape")
		q.heed = w.rng.randf_range(2.4, 6.0)
		if from.is_finite():
			q.face = (from - q.pos).normalized()
		if w.rng.randf() < 0.6:
			w.mutter(q, "what%d" % (w.rng.randi() % 6))


static func run(w: World, q: Passer) -> void:
	if q.mode in ["hit", "down", "act", "flee"]:
		return
	q.enter("flee")
	q.drop_path()
	q.speed = w.rng.randf_range(88.0, 112.0)
	var best := 0
	for i in OUT.size():
		if Vector2(OUT[i][0], OUT[i][1]).distance_squared_to(q.pos / 16.0) < Vector2(OUT[best][0], OUT[best][1]).distance_squared_to(q.pos / 16.0):
			best = i
	q.lane = best
	var roll := w.rng.randf()
	if roll < 0.22:
		w.cue("scream", q.pos, {"who": q.id, "how": "short" if roll < 0.14 else "long"})
		w.mutter(q, "scream%d" % (w.rng.randi() % 3), "scream")
	elif roll < 0.6:
		w.mutter(q, "run%d" % (w.rng.randi() % 5))


static func caught(w: World, q: Passer, s: Sick) -> void:
	q.enter("hit")
	q.going = false
	q.face = (s.pos - q.pos).normalized()
	q.vel = -q.face * 70.0
	q.wait = w.rng.randf_range(12.0, 19.0)
	s.enter("feed")
	s.vel = Vector2.ZERO
	s.face = -q.face
	s.wait = w.rng.randf_range(2.6, 3.8)
	s.tgt = ""
	w.cue("bitten", q.pos, {"who": q.id})
	w.mark("blood", q.pos)
	if w.rng.randf() < 0.5:
		w.mark(["bag", "shoe", "phone", "papers"][w.rng.randi() % 4], q.pos + Vector2(w.rng.randf_range(-14, 14), w.rng.randf_range(6, 16)))
	w.cue("scream", q.pos, {"who": q.id, "how": "cut"})
	w.mutter(q, "scream%d" % (w.rng.randi() % 3), "scream")


static func _make_way(w: World, q: Passer) -> void:
	var p := w.player
	if p.grab == "" or q.mode in ["act", "hit", "down", "flee"]:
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
