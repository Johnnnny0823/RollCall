class_name Dread
extends RefCounted
## What a quiet night does to somebody who listens. It only speaks up while nothing is after the player, never the
## same thing twice in a row, and hardly any of it can hurt: the phone makes a real noise that they walk towards, and once
## a night somebody who was put down is not as dead as they looked. It throws dice of its own, so that the
## night itself runs the same whatever happens here.

const FIRST := 15.0
const KINDS := ["knock", "slap", "phone", "scream", "pa", "lamp", "stir"]
const LEFT := 36              ## Lines.MUTTER last0..
const AT_DOOR := 8            ## door0..


static func step(w: World) -> void:
	if w.phase != "night" or w.player.hp <= 0 or w.flags.has("cut") or w.is_set("resting"):
		return
	_due(w)
	if w.tick_n % 30 != 0:
		return
	_left_over(w)
	if not calm(w):
		return
	var left := float(w.flags.get("dread_t", FIRST)) - 0.5
	w.flags.dread_t = left
	if left > 0.0:
		return
	var dice := _dice(w)
	var pick := ""
	var order: Array = KINDS.duplicate()
	var used: Array = w.flags.get("dread_used", [])
	while pick == "" and not order.is_empty():
		var k: String = order.pop_at(dice.randi() % order.size())
		if not k in used and _do(w, k, dice):
			pick = k
	w.flags.dread_n = int(w.flags.get("dread_n", 0)) + 1
	w.flags.dread_t = dice.randf_range(20.0, 36.0) if pick != "" else 5.0
	if pick != "":
		used.append(pick)
	while used.size() > (3 if pick != "" else maxi(0, used.size() - 1)):      # nothing fits: let the oldest come again
		used.pop_front()
	w.flags.dread_used = used


static func calm(w: World) -> bool:
	var p := w.player
	if p.hurt_t > 0.0:
		return false
	for s in w.sick:
		if s.delay > 0.0 or s.pos.distance_squared_to(p.pos) > 200.0 * 200.0:
			continue
		if s.tgt == "player" or (s.mode == "bang" and s.heat > 4.0):
			return false
	return true


static func fear(w: World) -> float:
	## 0..1, how close they are, whether or not they know. For the edges of the picture and for the heart.
	if not w.phase in ["night", "siren"] or w.player.hp <= 0 or w.flags.has("cut"):
		return 0.0
	var p := w.player.pos
	var most := 0.0
	for s in w.sick:
		if s.delay > 0.0 or s.group == "street" or absf(s.pos.x - p.x) > 210.0 or absf(s.pos.y - p.y) > 210.0:
			continue
		var far := s.pos.distance_to(p)
		var v := smoothstep(210.0, 40.0, far) if s.tgt == "player" else 0.6 * smoothstep(150.0, 30.0, far)
		if v > most:
			most = v
	return most


# --------------------------------------------------------------------------
# Words that are left over
# --------------------------------------------------------------------------
static func _left_over(w: World) -> void:
	## They still say what they were saying when it happened. Nobody is behind it any more.
	var wait := float(w.flags.get("left_t", 6.0)) - 0.5
	w.flags.left_t = wait
	if wait > 0.0:
		return
	var p := w.player.pos
	var best: Sick = null
	var near := 185.0
	for s in w.sick:
		if s.delay > 0.0 or s.tag != "" or s.tgt != "" or not s.mode in ["idle", "drift", "search", "gather", "shelter", "bang"]:
			continue
		var far := s.pos.distance_to(p) - (60.0 if s.mode == "bang" else 0.0)
		if far < near and str(s.n) != str(w.flags.get("left_who", "")) and w.campus.region_of(s.pos) == w.campus.region_of(p):
			near = far
			best = s
	if best == null:
		w.flags.erase("left_who")
		w.flags.left_t = 2.0
		return
	var dice := _dice(w, "left")
	w.flags.left_n = int(w.flags.get("left_n", 0)) + 1
	w.flags.left_who = str(best.n)
	w.flags.left_t = dice.randf_range(11.0, 21.0)
	w.cue("mutter", best.pos, {"who": best.id, "key": "last%d" % ((int(w.flags.left_n) * 5 + w.seed_value) % LEFT), "tone": "left", "through": best.mode == "bang"})


# --------------------------------------------------------------------------
# Things that happen
# --------------------------------------------------------------------------
static func _do(w: World, kind: String, dice: RandomNumberGenerator) -> bool:
	match kind:
		"knock":
			return _knock(w, dice)
		"slap":
			return _slap(w, dice)
		"phone":
			return _phone(w, dice)
		"scream":
			var at := w.player.pos + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(520.0, 760.0)
			w.cue("far_scream", at, {"sex": "f" if dice.randf() < 0.5 else "m"})
			return true
		"pa":
			if w.phase_t < 45.0 or int(w.flags.get("pa_day", 0)) == w.day:
				return false
			w.flags.pa_day = w.day
			w.cue("pa_breath", w.player.pos)
			_later(w, 4.6, ["pa", dice.randi() % 3])
			return true
		"lamp":
			for id: String in ["base", "clinic"]:
				if w.is_set(id + "_lamp") and w.campus.in_zone(w.player.pos, id):
					w.cue("lamp_stutter", w.anchor(id + "_lamp"), {"id": id})
					return true
			return false
		"stir":
			return _stir(w)
	return false


static func _knock(w: World, dice: RandomNumberGenerator) -> bool:
	## Three polite knocks, and somebody who says they are from the class next door. There is nobody there.
	var p := w.player.pos
	if not w.campus.indoor(p):
		return false
	var best: Door = null
	for d: Door in w.doors.values():
		if not d.blocks() or d.broken or d._kind == "gate" or w.campus.region_of(d._mid) != w.campus.region_of(p):
			continue
		var far := d._mid.distance_to(p)
		if far > 210.0 or (best != null and far > best._mid.distance_to(p)) or w.danger_near(d._mid, 100.0):
			continue
		if w.mates.values().any(func(m: Mate) -> bool: return m.pos.distance_to(d._mid) < 60.0 and not w.sees(p, m.pos, false)):
			continue
		best = d
	if best == null:
		return false
	w.cue("knocking", best._mid, {"id": best.id, "kind": "person"})
	_later(w, 2.3, ["voice", best.id, dice.randi() % AT_DOOR])
	if dice.randf() < 0.6:
		_later(w, 7.0, ["knock", best.id, "person"])
		_later(w, 9.4, ["voice", best.id, dice.randi() % AT_DOOR])
	_later(w, 13.5, ["knock", best.id, "sick"])
	return true


static func _slap(w: World, dice: RandomNumberGenerator) -> bool:
	## A hand on the window, and the print it leaves there.
	var c := w.campus
	var p := w.player.pos
	if not c.indoor(p):
		return false
	var some: Array[Vector2] = []
	for q in c.panes(c.zone_id(p)):
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var at := (q / 16.0).floor() * 16.0 + Vector2(8, 8) + d * 16.0
			if c.cells[c.cell_index(at)] == Campus.GLASS and at.distance_to(p) < 260.0 and not at in some:
				some.append(at)
	if some.is_empty():
		return false
	var at: Vector2 = some[dice.randi() % some.size()]
	while c.cells[c.cell_index(at + Vector2(0, 16))] == Campus.GLASS:       # the side of the wall that shows
		at.y += 16.0
	if c.open_person[c.cell_index(at + Vector2(0, 16))]:
		w.mark("hand", at + Vector2(0, 14))
	w.cue("slap", at)
	return true


static func _phone(w: World, dice: RandomNumberGenerator) -> bool:
	## Somebody's mother, calling. They hear it too.
	if not w.is_set("settled"):
		return false
	var p := w.player.pos
	for i in 10:
		var at := w.campus.open_near(p + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(170.0, 300.0))
		var far := at.distance_to(p)
		if far < 140.0 or far > 330.0 or w.campus.region_of(at) != w.campus.region_of(p) or w.campus.in_zone(at, "base") or w.sees(p, at, false):
			continue
		w.mark("phone", at)
		for k in 4:
			_later(w, 0.1 + 2.6 * k, ["phone", int(at.x), int(at.y)])
		return true
	return false


static func _stir(w: World) -> bool:
	if w.day < 2 or int(w.flags.get("stir_day", 0)) == w.day:
		return false
	for s in w.fallen:
		var far := s.pos.distance_to(w.player.pos)
		if far < 120.0 or far > 340.0 or s.tag != "" or w.campus.region_of(s.pos) != w.campus.region_of(w.player.pos) or w.campus.in_zone(s.pos, "base"):
			continue
		w.flags.stir_day = w.day
		w.fallen.erase(s)
		s.hp = Tune.SICK_HP * 0.4
		s.tough = 0
		s.group = "lane"
		s.calm_post = ""
		s.home = s.pos
		s.heat = 0.0
		s.notice = 0.0
		s.vel = Vector2.ZERO
		s.enter("rise")
		w.sick.append(s)
		w.cue("turned_one", s.pos, {"n": s.n, "who": ""})
		return true
	return false


# --------------------------------------------------------------------------
# What was promised for a moment later
# --------------------------------------------------------------------------
static func _later(w: World, wait: float, what: Array) -> void:
	var list: Array = w.flags.get("dread_q", [])
	list.append([snappedf(w.time + wait, 0.01)] + what)
	w.flags.dread_q = list


static func _due(w: World) -> void:
	var list: Array = w.flags.get("dread_q", [])
	if list.is_empty():
		return
	var i := 0
	while i < list.size():
		if w.time < float(list[i][0]):
			i += 1
			continue
		var q: Array = list.pop_at(i)
		match str(q[1]):
			"phone":
				var at := Vector2(q[2], q[3])
				w.cue("phone_ring", at)
				w.noise(at, Tune.L_PHONE, "phone", "phone")
			"pa":
				w.cue("announce", w.player.pos, {"key": "pa_ghost%d" % int(q[2])})
			"knock", "voice":
				var d: Door = w.doors.get(q[2])
				if d == null or not d.blocks() or w.danger_near(d._mid, 60.0):
					continue          # opened, or the real ones have come: whoever it was is gone
				if q[1] == "knock":
					w.cue("knocking", d._mid, {"id": d.id, "kind": q[3]})
				else:
					w.cue("mutter", _outside(w, d), {"who": "", "key": "door%d" % int(q[3]), "tone": "left", "through": true})
	w.flags.dread_q = list
	if list.is_empty():
		w.flags.erase("dread_q")


static func _outside(w: World, d: Door) -> Vector2:
	var to := d._mid - w.player.pos
	return d._mid + (Vector2(0, 14.0 * signf(to.y)) if d._axis == "h" else Vector2(14.0 * signf(to.x), 0))


static func _dice(w: World, salt := "") -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d %d %d %d %s" % [w.seed_value, w.day, int(w.flags.get("dread_n", 0)), int(w.flags.get("left_n", 0)), salt])
	return r
