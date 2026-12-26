class_name Fires
extends RefCounted
## What burns, how it spreads and whom it hurts. A stall burns for about two and a half minutes;
## the storm of the first night takes most of it down, an extinguisher all of it.


static func can(w: World, id: String) -> Dictionary:
	for q: Dictionary in w.campus.data.get("burn", []):
		if q.id == id:
			return q
	return {}


static func light(w: World, id: String) -> bool:
	## Sets something from the map's list on fire. False when it is burning, burnt or not there.
	var q := can(w, id)
	if q.is_empty() or w.is_set("burnt_" + id):
		return false
	for f in w.fires:
		if f.id == id:
			return false
	var f := Fire.new()
	f.id = id
	f.pos = Vector2(q.x, q.y)
	f.wide = q.w
	f.deep = q.h
	f.fuel = Tune.FIRE_LAST * w.rng.randf_range(0.85, 1.15)
	w.fires.append(f)
	w.cue("fire_start", f.pos, {"id": id})
	return true


static func out(w: World, f: Fire, by := "") -> void:
	w.fires.erase(f)
	w.flags["burnt_" + f.id] = true
	w.cue("fire_out", f.pos, {"id": f.id, "by": by})


static func step(w: World) -> void:
	if w.fires.is_empty():
		return
	var dt := Tune.DT
	var wet := smoothstep(0.35, 0.9, w.rain)
	for f: Fire in w.fires.duplicate():
		f.t += dt
		f.fuel -= dt * (1.0 + 2.0 * wet)
		f.size = move_toward(f.size, clampf(f.fuel / 25.0, 0.0, 1.0) * (1.0 - 0.45 * wet), dt / Tune.FIRE_GROW)
		if f.fuel <= 0.0 or (f.size <= 0.03 and f.t > 2.0):
			out(w, f, "rain" if wet > 0.5 else "")
	if w.tick_n % 4 == 0:
		_scorch(w)
	if w.tick_n % 150 == 0:
		_spread(w, wet)


static func heat(f: Fire) -> float:
	## How far from its edge it still burns, px.
	return 5.0 + 9.0 * f.size


static func _scorch(w: World) -> void:
	var p := w.player
	for f in w.fires:
		if f.size < 0.15:
			continue
		if p.hp > 0 and p.iframe <= 0.0 and f.gap(p.pos) < heat(f):
			w.cue("burn", p.pos, {"who": "player"})
			Act.hurt(w, f.pos)
		for s in w.sick:
			if s.burn <= 0.0 and s.delay <= 0.0 and s.hp > 0.0 and absf(s.pos.x - f.pos.x) < 60.0 and f.gap(s.pos) < heat(f) and w.campus.region_of(s.pos) == 0:
				ignite(w, s)


static func ignite(w: World, s: Sick) -> void:
	s.burn = Tune.BURN_SICK
	s.tgt = ""
	s.door = ""
	s.enter("ablaze")
	w.cue("sick_fire", s.pos, {"n": s.n})


static func _spread(w: World, wet: float) -> void:
	for f: Fire in w.fires.duplicate():
		if f.size < 0.75 or w.rng.randf() > 0.3 * (1.0 - wet):
			continue
		var best := ""
		var near := Tune.FIRE_SPREAD
		for q: Dictionary in w.campus.data.get("burn", []):
			var gap := absf(float(q.x) - f.pos.x) - (float(q.w) + f.wide) / 2.0
			var far := Vector2(maxf(0.0, gap), float(q.y) - f.pos.y).length()
			if q.id != f.id and far < near and not w.is_set("burnt_" + String(q.id)) and not w.fires.any(func(k: Fire) -> bool: return k.id == q.id):
				near = far
				best = q.id
		if best != "" and light(w, best):
			w.cue("fire_spread", Vector2(can(w, best).x, can(w, best).y), {"id": best, "from": f.id})


static func near(w: World, at: Vector2, far: float) -> Fire:
	var best: Fire = null
	for f in w.fires:
		var d := f.gap(at)
		if d < far:
			far = d
			best = f
	return best
