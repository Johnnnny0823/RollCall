class_name Cars
extends RefCounted
## Parked cars. Whatever knocks against one sets its alarm off, and the whole campus hears it.
## State is in flags.alarms {car: seconds left} and flags.alarm_used {car: how often}.


static func rect(q: Dictionary) -> Rect2:
	return Rect2(float(q.x) - float(q.bw) / 2.0, float(q.y) - float(q.bh), q.bw, q.bh)


static func at(w: World, p: Vector2, far: float) -> Dictionary:
	## The car whose side is nearest to p, {} when none is within far.
	var best := {}
	for q: Dictionary in w.campus.data.get("cars", []):
		if absf(float(q.x) - p.x) > 90.0 or absf(float(q.y) - p.y) > 90.0:
			continue
		var r := rect(q)
		var d := p.distance_to(Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y)))
		if d < far:
			far = d
			best = q
	return best


static func middle(q: Dictionary) -> Vector2:
	return Vector2(float(q.x), float(q.y) - float(q.bh) / 2.0)


static func bump(w: World, p: Vector2, far: float) -> bool:
	## Something hit whatever stands at p.
	var q := at(w, p, far)
	if q.is_empty():
		return false
	return set_off(w, q)


static func set_off(w: World, q: Dictionary) -> bool:
	var on: Dictionary = w.flags.get("alarms", {})
	if on.has(q.id):
		return false
	var used: Dictionary = w.flags.get("alarm_used", {})
	if int(used.get(q.id, 0)) >= Tune.ALARM_USES:
		w.cue("car_dead", middle(q), {"id": q.id})
		return false
	used[q.id] = int(used.get(q.id, 0)) + 1
	on[q.id] = Tune.ALARM_TIME
	w.flags.alarms = on
	w.flags.alarm_used = used
	w.cue("car_alarm", middle(q), {"id": q.id, "on": true})
	return true


static func step(w: World) -> void:
	if not w.flags.has("alarms"):
		return
	var on: Dictionary = w.flags.alarms
	for q: Dictionary in w.campus.data.get("cars", []):
		if not on.has(q.id):
			continue
		var was: float = on[q.id]
		var now := was - Tune.DT
		if int(was / 0.9) != int(now / 0.9):
			w.noise(middle(q), Tune.L_ALARM, "alarm", "car")
		if now <= 0.0:
			on.erase(q.id)
			w.cue("car_alarm", middle(q), {"id": q.id, "on": false})
		else:
			on[q.id] = now
	if on.is_empty():
		w.flags.erase("alarms")
