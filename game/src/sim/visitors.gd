class_name Visitors
extends RefCounted
## The afternoon crowd: loops between stalls, steps aside for a moving speaker, gathers
## when music plays, and leaves by the bus gate when the siren goes.


static func step(w: World) -> void:
	var sp := w.speaker()
	var lanes: Array = w.campus.data.crowd_paths
	var leaving := w.phase == "siren" or w.phase == "night" or w.is_set("closing")
	for q in w.crowd:
		if q.gone:
			continue
		q.t += Tune.DT
		if leaving and q.mode != "leave":
			if q.wait > 0.0 and w.phase == "day":
				q.wait -= Tune.DT
			else:
				q.enter("leave")
				q.drop_path()
		match q.mode:
			"stand":
				if q.post.distance_to(q.pos) > 9.0:
					Walk.go(w, q, q.post, 52.0, w.nav.walk, 6.0, 2.0)
				else:
					Walk.brake(q)
					if q.helper or (sp.playing and q.pos.distance_to(sp.pos) < 190.0):
						q.turn_to(sp.pos - q.pos, 0.08)
			"leave":
				var fast := 104.0 if w.phase != "day" else 74.0
				if Walk.go(w, q, w.anchor("bus_exit"), fast, w.nav.walk, 14.0, 2.0) or q.t > 40.0:
					q.gone = true
					w.cue("visitor_left", q.pos)
			_:
				q.wait -= Tune.DT
				if q.wait > 0.0:
					Walk.brake(q)
					if sp.playing and q.pos.distance_to(sp.pos) < 240.0:
						q.turn_to(sp.pos - q.pos, 0.08)
				else:
					var lane: Array = lanes[q.lane]
					var goal := Vector2(lane[q.at][0], lane[q.at][1]) * 16.0
					if Walk.go(w, q, goal, q.speed, w.nav.walk, 16.0, 2.5):
						q.at = (q.at + 1) % lane.size()
						q.wait = w.rng.randf_range(0.0, 3.4) if w.rng.randf() < 0.5 else 0.0
		_make_way(w, q)
		if q.vel.length_squared() > 0.5:
			var from := q.pos
			w.shift(q, q.vel * Tune.DT)
			q.walked += q.pos.distance_to(from)
	if leaving and w.phase != "day":
		var left := false
		for q in w.crowd:
			if not q.gone:
				left = true
		if not left:
			w.crowd.clear()


static func _make_way(w: World, q: Passer) -> void:
	var p := w.player
	if p.grab == "":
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
