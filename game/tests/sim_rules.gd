extends SceneTree
## Rules checked on set-up scenes: boards on a door, searching, going down and bleeding out.
## State is written directly here, so nothing in this file shows that the game can be played.

var bad := 0


func _init() -> void:
	_boards()
	_searching()
	_bleeding()
	_unlock()
	_boarding()
	_invasion()
	_side_gate()
	print("rules: %s" % ("all ok" if bad == 0 else "%d FAILED" % bad))
	quit(1 if bad > 0 else 0)


func _check(ok: bool, what: String, more := "") -> void:
	if not ok:
		bad += 1
	print("%s  %s  %s" % ["ok  " if ok else "FAIL", what, more])


func _shelter(seed_number := 1) -> World:
	## A quiet classroom with both doors shut and nobody outside who matters.
	var w := Scenes.dawn(seed_number, ["cen", "you", "man"])
	w.phase = "night"
	w.phase_t = 60.0
	for s in w.sick:
		s.pos = Vector2(70, 40) * 16.0
		s.delay = 1e6
	w.player.hp = 3
	w.player.pos = w.anchor("base_center")
	Items.settle(w)
	w._after_load()
	w.events.clear()
	return w


func _at(w: World, d: Door, inside: bool) -> void:
	for k in 16:
		var p := d._mid + Vector2.from_angle(k * TAU / 16.0) * 17.0
		if w.campus._clear_static(p, 5.0) and w.campus.in_zone(p, "base") == inside:
			w.player.pos = p
			w.player._prev = p
			return
	_check(false, "a place beside " + d.id)


func _tap(w: World, id: String) -> Dictionary:
	for q: Dictionary in Reach.list(w):
		if q.id == id:
			return q
	return {}


func _boards() -> void:
	var w := _shelter()
	for id: String in ["base_e", "base_s"]:
		var d: Door = w.doors[id]
		_at(w, d, true)
		w.player.bag.clear()
		Items.give(w, "wood", 2)
		Items.give(w, "scrap", 1)
		d.open = true
		_check(Items.board_door(w) != d, id + ": an open door cannot be boarded")
		d.open = false
		d.slide = 0.0
		_check(Items.why_not(w, "board") == "", id + ": a shut one can", Items.why_not(w, "board"))
		Items.made(w, "board")
		Scenes.run(w, 0.1)
		_check(d.plank == Items.BOARD and Items.have(w, "wood") == 0, id + ": boarded, and the wood is gone")
		_check(_tap(w, id).get("tap") == "pry", id + ": from inside it offers to take them down", str(_tap(w, id).get("tap")))
		Gear.swing(w, d, true, false, "player")
		_check(not d.open, id + ": it does not open")
		_at(w, d, false)
		_check(_tap(w, id).get("tap") == "boarded", id + ": from outside it only says so", str(_tap(w, id).get("tap")))
		var out := w.player.pos
		var walk := w.nav.walk.get_point_path(Vector2i(out / 16.0), Vector2i(w.anchor("base_center") / 16.0))
		var through := false
		for p in walk:
			through = through or p.distance_to(d._mid) < 14.0
		_check(not through, id + ": companions do not plan a way through it", "%d steps" % walk.size())
		_at(w, d, true)
		Verbs.run(w, "pry", {"id": id})
		Scenes.run(w, 2.0)
		_check(d.plank == 0.0 and Items.have(w, "wood") == 1, id + ": taken down, one board is still good", "%.0f, wood %d" % [d.plank, Items.have(w, "wood")])
		Gear.swing(w, d, true, false, "player")
		_check(d.open, id + ": and it opens again")
		d.open = false
		d.slide = 0.0


func _searching() -> void:
	var w := _shelter()
	for id: String in Items.SPOTS:
		var at := Items.spot_at(id)
		var here := 0
		var wrong := []
		for y in range(-31, 32, 4):
			for x in range(-31, 32, 4):
				var p := at + Vector2(x, y)
				if p.distance_to(at) >= 31.0 or not w.campus._clear_static(p, Tune.BODY):
					continue
				w.player.pos = p
				if not _tap(w, "s_" + id).is_empty():
					here += 1
					if w.campus.indoor(p) != w.campus.indoor(at + Vector2(0, 1)) and w.campus.zone_id(p) != w.campus.zone_id(at):
						wrong.append(p / 16.0)
		_check(here > 0, "search %s: can be reached" % id, "%d places%s" % [here, "" if wrong.is_empty() else ", other side: %s" % [wrong.slice(0, 3)]])


func _bleeding() -> void:
	var w := _shelter()
	w.player.pos = w.anchor("base_center")
	var m: Mate = w.mates.cen
	m.pos = w.anchor("socket_a") + Vector2(20, 30)
	m.hp = 0
	m.bleed = 1.0
	m.enter("down")
	w._after_load()
	Scenes.run(w, 2.0)
	_check(m.mode == "dead" and not m.known_dead, "bled out unseen: nobody knows yet", m.mode)
	_check(w.noted("silent_cen") and not w.noted("dead_cen"), "and the roll book only knows that she stopped answering")
	w.player.pos = m.pos + Vector2(24, 0)
	w.player._prev = w.player.pos
	w._after_load()
	Scenes.run(w, 1.0)
	_check(m.known_dead and w.noted("dead_cen"), "found: now it is known and written down")


func _unlock() -> void:
	var w := Scenes.night(1, "a", false, 0.0)
	_check(not Items.open(w), "nothing is unlocked when the power fails")
	w.player.pos = w.anchor("med") if w.campus.anchors.has("med") else Items.spot_at("med") + Vector2(0, 20)
	_check(not Reach.list(w).any(func(q: Dictionary) -> bool: return String(q.id).begins_with("s_")), "and no cupboard can be searched")


func _boarding() -> void:
	## Beside an empty cart the first thing on offer is to help her on, from wherever one stands.
	for mode: String in ["stay", "lean", "follow"]:
		var w := Scenes.night(1, "a", false, 0.0)
		for s in w.sick:
			s.pos = Vector2(70, 40) * 16.0
			s.delay = 1e6
		var man: Mate = w.mates.man
		w.mates.you.pos = w.anchor("base_center")      # not standing next to it as well
		var ct := w.cart()
		ct.pos = Vector2(69.2, 9.8) * 16.0
		man.pos = ct.pos + Vector2(-20, -26)
		man.mode = mode
		var asked := 0
		var other := []
		for y in range(-44, 45, 6):
			for x in range(-44, 45, 6):
				for turn in 4:
					var p := ct.pos + Vector2(x, y)
					if not w.campus._clear_static(p, 5.0) or p.distance_to(ct.pos) < 14.0:
						continue
					w.player.pos = p
					w.player.face = Vector2.from_angle(turn * TAU / 4.0)
					var list := Reach.list(w)
					if not list.any(func(q: Dictionary) -> bool: return q.tap == "board"):
						continue
					asked += 1
					if list[0].tap != "board":
						other.append("%s:%s" % [list[0].id, list[0].tap])
		_check(asked > 20 and other.is_empty(), "%s beside the cart: helping her on comes first" % mode, "%d places, %d not %s" % [asked, other.size(), other.slice(0, 3)])
		var you: Mate = w.mates.you
		you.hp = 0
		you.enter("down")
		you.pos = ct.pos + Vector2(22, -26)
		w.player.pos = ct.pos + Vector2(0, -26)
		w.player.face = Vector2.UP
		_check(Reach.list(w)[0].tap == "revive", "%s beside the cart: somebody on the ground comes before her" % mode, str(Reach.list(w)[0].tap))


func _invasion() -> void:
	## Everyone who fills the old quad at night comes through the school gate, except those who are
	## inside already because they were let in or bitten. The group "far" comes up the city road,
	## and whoever was bitten on the sports field gets up there.
	for n in [1, 2, 3]:
		var w := Scenes.night(n, "a", false, 0.0)
		for m: Mate in w.mates.values():
			m.pos = w.anchor("base_center")
			m.enter("seat")
		w.player.pos = w.anchor("base_center")
		w.player.hp = 3
		var from := {}
		var last := {}
		var jump := 0.0
		var inside := {}
		var when := {}
		var early := w.sick.filter(func(s: Sick) -> bool: return s.delay <= 0.0 and s.pos.x < 81.0 * 16.0).size()
		var field := {}
		for s in w.sick:
			if s.group == "far" or s.delay <= 0.0 and s.pos.x > 94.0 * 16.0:
				field[s.id] = true
		var many := w.sick.size() - field.size() - early
		var known := {}
		for s in w.sick:
			known[s.id] = true
		for t in 60 * 75:
			w.player.hp = 3
			w.tick(Orders.new())
			w.events.clear()
			for s in w.sick:
				if s.delay > 0.0 or field.has(s.id) or not known.has(s.id):
					continue
				if not from.has(s.id):
					from[s.id] = s.pos
				elif not s.id in inside and s.pos.x < 81.0 * 16.0:
					inside[s.id] = s.pos
					when[s.id] = t / 60.0
				if last.has(s.id):
					jump = maxf(jump, s.pos.distance_to(last[s.id]))
				last[s.id] = s.pos
		var out := from.values().filter(func(p: Vector2) -> bool: return p.x > 81.0 * 16.0)
		var gate := inside.keys().filter(func(k: String) -> bool: return from[k].x > 81.0 * 16.0 and inside[k].y > 17.0 * 16.0 and inside[k].y < 21.5 * 16.0)
		_check(early <= 3 and out.size() == many, "seed %d: all others start outside the gate" % n, "%d of %d, %d were inside" % [out.size(), many, early])
		_check(gate.size() == many, "seed %d: all of them walk in through it" % n, "%d, the last after %.0f s" % [inside.size(), when.values().max()])
		_check(jump < 8.0, "seed %d: nobody jumps" % n, "%.1f px at most" % jump)


func _side_gate() -> void:
	var w := Scenes.night(1, "a", false, 0.0)
	for s in w.sick:
		s.delay = 1e6
	w.player.pos = w.anchor("bus_exit")
	w.player.pos = (w.doors.gate_s as Door)._mid + Vector2(0, -20)
	var q := _tap(w, "gate_s")
	_check(not q.is_empty(), "the side gate answers when it is tried")
	Verbs.run(w, q.tap, q)
	w.tick(Orders.new())
	_check((w.doors.gate_s as Door).open and w.nav.reaches(w.nav.walk, w.player.pos, Vector2(22.5, 52.0) * 16.0), "and leads out to the rest of the campus")
