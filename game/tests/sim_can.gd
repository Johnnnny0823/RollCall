extends SceneTree
## Does a thrown can move a whole knot of infected, also when it lands short of them?
## A measurement on a set-up scene, not proof that the game can be played: it places the
## player with a can near a group at night, then throws through Orders.
##   ++ SEED

const SHORT := [30.0, 90.0, 150.0]        ## where it lands: this far from the middle of the group, on the player's side


func _init() -> void:
	var seed_number := int(OS.get_cmdline_user_args()[0])
	var base := Scenes.night(seed_number, "a", false, 0.0)
	base.player.pos = base.anchor("bedroll")          # out of the way until everybody is inside
	base.player._prev = base.player.pos
	Scenes.run(base, 75.0)
	if base.player.hp <= 0:
		print("CAN seed %d: the player did not last until the throw" % seed_number)
		quit(1)
		return
	base.speaker().playing = false
	var start := JSON.stringify(base.to_dict())
	var total := {}
	for i in base.sick.size():
		var knot := _knot(base, base.sick[i])
		if knot.size() < 2:
			continue
		var mid := Vector2.ZERO
		for n: int in knot:
			mid += base.sick[n].pos / knot.size()
		for k in 8:
			for d: float in SHORT:
				var from := mid + Vector2.from_angle(TAU * k / 8.0) * (d + 150.0)
				var r := _try(JSON.parse_string(start), knot, mid, from, d)
				if r.is_empty():
					continue
				var row: Array = total.get(d, [0, 0, 0, 0])
				row[0] += 1
				row[1] += r.moved
				row[2] += knot.size()
				row[3] += 1 if r.moved == knot.size() else 0
				total[d] = row
	for d: float in SHORT:
		var row: Array = total.get(d, [0, 0, 0, 0])
		print("CAN seed %d lands %3.0f px short: %d throws, %d of %d infected set off for it, whole group in %d" % [seed_number, d, row[0], row[1], row[2], row[3]])
	quit()


func _knot(w: World, s: Sick) -> Array:
	## The group around one that stands about, counted once (from its lowest number).
	if not _calm(s):
		return []
	var out := []
	for i in w.sick.size():
		var q := w.sick[i]
		if _calm(q) and q.pos.distance_to(s.pos) < 90.0 and w.sees(q.pos, s.pos, false):
			out.append(i)
	return out if not out.is_empty() and w.sick[out[0]] == s else []


func _calm(s: Sick) -> bool:
	return s.delay <= 0.0 and s.group != "street" and s.mode in ["idle", "drift", "search", "shelter"] and s.tgt == ""


func _try(d: Dictionary, knot: Array, mid: Vector2, from: Vector2, short: float) -> Dictionary:
	var w := World.from_dict(d)
	var cell := Vector2i(from / 16.0)
	if cell.x < 1 or cell.y < 1 or cell.x >= w.campus.w - 1 or cell.y >= w.campus.h - 1 or w.campus.open_person[cell.y * w.campus.w + cell.x] == 0:
		return {}
	var to := mid + mid.direction_to(from) * short
	if not w.sees(from, to, false):
		return {}
	w.player.pos = from
	w.player._prev = from
	w.player.sneak = true
	var can: Thing = w.things.values().filter(func(t: Thing) -> bool: return t.kind == "can" and t.at == "")[0]
	can.at = "hand"
	w.player.bag = [can.id]
	w._after_load()
	var o := Orders.new()
	o.sneak = true
	o.has_aim = true
	o.aim = to
	o.throw = true
	var moved := {}
	var landed := Vector2.INF
	for t in 420:
		w.tick(o)
		o.clear_edges()
		for e: Dictionary in w.events:
			if e.e == "can_land" and landed == Vector2.INF:
				landed = e.pos
		w.events.clear()
		if landed != Vector2.INF:
			for i: int in knot:
				if w.sick[i].mode in ["seek", "gather"] and w.sick[i].goal.distance_to(landed) < 40.0:
					moved[i] = true
	return {} if landed == Vector2.INF or landed.distance_to(to) > 40.0 else {"moved": moved.size()}
