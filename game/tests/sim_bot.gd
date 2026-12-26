class_name Bot
extends RefCounted
## Plays through Orders only, the same structure the keyboard fills in. It may look at the
## world to decide, as a person looks at the screen, but it never writes to it.
## Scripts are coroutines: every helper waits for `ticked`, which the driver emits after
## each simulation tick (or each rendered frame when real key events are used).

signal ticked

const DIRS := 8

var w: World
var o := Orders.new()
var trail: Array = []          ## [time, x, y] twice a second, for the route picture
var marks: Array = []          ## [time, x, y, text]
var story := PackedStringArray()
var failed := ""
var _next_trail := 0.0
var _path := PackedVector2Array()
var _pi := 0
var _path_goal := Vector2(-9, -9)
var _path_t := -1.0
var _still := 0.0
var _was := Vector2.ZERO
var _dodge := Vector2.ZERO
var _dodge_until := -1.0
var _dodge_n := 0
var _watching := false
var stay_in := false           ## leaves doors alone while walking up to one


func _init(world: World) -> void:
	w = world
	o.toggle_grab = true       # the way the game ships: a tap takes hold, a tap lets go


func after_tick() -> void:
	if w.time >= _next_trail:
		_next_trail = w.time + 0.5
		trail.append([snappedf(w.time, 0.1), roundi(w.player.pos.x), roundi(w.player.pos.y)])
	if w.flags.has("cut"):       # watching a scene, like the player: no keys until the picture is back
		if not _watching:
			_watching = true
			say("scene: " + String(w.flags.cut.id))
		o.move = Vector2.ZERO
		return
	_watching = false
	ticked.emit()


func say(text: String) -> void:
	marks.append([snappedf(w.time, 0.1), roundi(w.player.pos.x), roundi(w.player.pos.y), text])
	story.append("%6.1f %s %s" % [w.time, Lines.clock(w.clock), text])


func fail(why: String) -> bool:
	if failed == "":
		failed = why
		say("FAIL: " + why)
	return false


func alive() -> bool:
	return w.player.hp > 0 and failed == ""


# --------------------------------------------------------------------------
# Small actions
# --------------------------------------------------------------------------
func wait(seconds: float) -> void:
	halt()
	var until := w.time + seconds
	await ticked           # never returns at once, so a waiting loop cannot spin after going down
	while w.time < until and w.player.hp > 0:
		fend()
		await ticked


func until(test: Callable, limit: float) -> bool:
	halt()
	var end := w.time + limit
	while not test.call():
		if w.time > end or w.player.hp <= 0:
			return false
		fend()
		await ticked
	return true


func halt() -> void:
	o.move = Vector2.ZERO
	o.run = false


func quant(d: Vector2) -> Vector2:
	## Keyboards have eight directions.
	if d.length() < 0.01:
		return Vector2.ZERO
	return Vector2.from_angle(roundf(d.angle() / (TAU / DIRS)) * (TAU / DIRS))


func press(key: String) -> void:
	## One tap of an edge-triggered order.
	match key:
		"use":
			o.use_hit = true
			o.use = true
			await ticked
			o.use = false
			await ticked
		"up", "down":
			o.volume = 1 if key == "up" else -1
			await ticked
		_:
			o.set(key, true)
			await ticked
	await ticked


func choose(what: String) -> bool:
	## A pick on an open panel. The bot that uses real keys walks up to the board instead.
	o.choose = what
	await ticked
	return true


func reply(id: String, what: String) -> bool:
	## Talk to somebody and give this answer at the end.
	if not await tap(id, 1.0):
		return false
	o.choose = what
	await ticked
	return true


func aim_at(p: Vector2) -> void:
	o.aim = p
	o.has_aim = true


func target(id: String) -> bool:
	## Cycle to a target that is in reach.
	for _i in 14:
		var f := Act.focus_info(w)
		if f.get("id", "") == id:
			return true
		var there := false
		for d in Reach.list(w):
			if d.id == id:
				there = true
		if not there:
			return false
		await press("next")
	return false


func tap(id: String, limit := 3.0) -> bool:
	## Short press on a target, then wait for whatever it starts to finish.
	halt()
	var end := w.time + limit
	while not await target(id):
		if w.time > end or w.player.hp <= 0:
			return false
		await ticked
	await press("use")
	while w.player.busy != "" and w.player.hp > 0:
		await ticked
	return true


func hold(id: String) -> bool:
	## Long press: push the speaker, the cart, a table, or lean on a door.
	halt()
	if not await target(id):
		return false
	if o.toggle_grab and Act.focus_info(w).tap == "push":
		await press("use")
		for _i in 24:
			if w.player.grab == id:
				return true
			await ticked
		return false
	o.use_hit = true
	o.use = true
	for _i in 24:
		await ticked
		if w.player.grab == id or w.player.brace == id:
			return true
	o.use = false
	return false


func press_long(id: String) -> bool:
	## Long press on something that is an action rather than a grab.
	halt()
	if not await target(id):
		return false
	o.use_hit = true
	o.use = true
	for _i in 20:
		await ticked
	o.use = false
	while w.player.busy != "" and w.player.hp > 0:
		await ticked
	return true


func other(id: String) -> bool:
	## The second use of something that can also be pushed: its battery, its cargo.
	if o.toggle_grab:
		return await press_long(id)
	return await tap(id)


func let_go() -> void:
	halt()
	if w.player.grab_latched:
		await press("use")
	o.use = false
	await ticked
	await ticked


# --------------------------------------------------------------------------
# Walking
# --------------------------------------------------------------------------
func go(goal: Vector2, near := 8.0, run := false, sneak := false, limit := 60.0) -> bool:
	var end := w.time + limit
	_path = PackedVector2Array()
	while w.player.pos.distance_to(goal) > near:
		if w.time > end:
			halt()
			return fail("walk timed out at %s going to %s" % [w.player.pos / 16.0, goal / 16.0])
		if w.player.hp <= 0:
			halt()
			return false
		o.run = run and w.player.stamina > 18.0
		o.sneak = sneak
		o.move = quant(_heading(w.player.pos, goal, w.nav.walk))
		await _open_ahead()
		await ticked
	halt()
	o.sneak = false
	return true


func _heading(from: Vector2, goal: Vector2, g: AStarGrid2D) -> Vector2:
	if _path.is_empty() or _path_goal.distance_to(goal) > 8.0 or w.time - _path_t > 1.0:
		_path = w.nav.path(g, from, goal)
		_pi = 0
		_path_goal = goal
		_path_t = w.time
	_still = _still + Tune.DT if from.distance_to(_was) < 0.35 else 0.0
	_was = from
	if w.time < _dodge_until:
		return _dodge
	if _still > 0.45:        # caught on a cart, a chair or a person: sidestep like anyone would
		_still = 0.0
		_dodge_n += 1
		var ahead := (goal - from).normalized() if _path.is_empty() else (_path[mini(_pi, _path.size() - 1)] - from).normalized()
		_dodge = Vector2(-ahead.y, ahead.x) * (1.0 if (_dodge_n / 2) % 2 == 0 else -1.0) - ahead * (0.5 if _dodge_n % 3 == 0 else 0.0)
		_dodge_until = w.time + 0.3 + 0.12 * (_dodge_n % 4)
		return _dodge
	if _path.is_empty():
		return goal - from
	var last := _path.size() - 1
	while _pi < last and from.distance_to(_path[_pi]) < 9.0:
		_pi += 1
	if _pi < last and w.nav.clear(g, from, _path[_pi + 1]):
		_pi += 1
	var aim := _path[_pi]
	if _pi == last or w.nav.clear(g, from, goal):
		aim = goal
	return aim - from


func door_ahead(reach := 22.0) -> Door:
	var dir := o.move.normalized()
	for d: Door in w.doors.values():
		if d.open or d.latched or d.broken:
			continue
		var q := d._rect.grow(4.0)
		var c := Vector2(clampf(w.player.pos.x, q.position.x, q.end.x), clampf(w.player.pos.y, q.position.y, q.end.y))
		if c.distance_to(w.player.pos) < reach and (d._mid - w.player.pos).normalized().dot(dir) > 0.25:
			return d
	return null


func _open_ahead() -> void:
	if stay_in:
		return
	var d := door_ahead(18.0)
	if d == null or w.player.grab != "":
		return
	if await target(d.id):
		await press("use")
		await wait(0.35)


func shut(door_id: String) -> bool:
	var d: Door = w.doors[door_id]
	if not d.open:
		return true
	for _i in 4:
		if await tap(door_id):
			if await until(func() -> bool: return d.blocks(), 1.2):
				return true
	return false


# --------------------------------------------------------------------------
# Pushing things
# --------------------------------------------------------------------------
func push_speaker(goal: Vector2, limit := 90.0) -> bool:
	var sp := w.speaker()
	var end := w.time + limit
	while sp.pos.distance_to(goal) > 14.0:
		if w.time > end:
			await let_go()
			return fail("speaker push timed out at %s" % [sp.pos / 16.0])
		if w.player.grab != "speaker":
			if not await go(sp.pos, 20.0):
				return false
			if not await hold("speaker"):
				return fail("could not grab the speaker")
		o.use = not o.toggle_grab
		o.move = quant(_heading(sp.pos, goal, w.nav.roll))
		await ticked
	await let_go()
	return true


func push_table(id: String, goal: Vector2, limit := 60.0, near := 12.0) -> bool:
	var th: Thing = w.things[id]
	var end := w.time + limit
	while th.pos.distance_to(goal) > near:
		if w.time > end:
			await let_go()
			return fail("%s push timed out at %s" % [id, th.pos / 16.0])
		if w.player.grab != id:
			var side := _beside(th)
			if not await go(side, 3.5, false, false, 20.0):
				return false
			o.move = quant(th.pos - w.player.pos)
			await ticked
			if not await hold(id):
				return fail("could not grab " + id)
		o.use = not o.toggle_grab
		o.move = quant(goal - th.pos)
		await ticked
	await let_go()
	return true


func _beside(th: Thing) -> Vector2:
	## Nearest place to stand and take hold of a table.
	var half := th.rect().size * 0.5 + Vector2(6.5, 6.5)
	var best := th.pos + Vector2(0, -half.y)
	var bd := 1e9
	for k: Vector2 in [Vector2(0, -half.y), Vector2(0, half.y), Vector2(-half.x, 0), Vector2(half.x, 0)]:
		var q := th.pos + k
		if not w.fits(q, 5.0):
			continue
		var route := w.nav.path(w.nav.walk, w.player.pos, q)
		var d := route.size() * 16.0 + q.distance_to(w.player.pos) * 0.1
		if d < bd:
			bd = d
			best = q
	return best


func drive(goal: Vector2, near := 16.0, limit := 120.0, run := false) -> bool:
	## Push the cart along the wide route. The nose is steered, not the player.
	var ct := w.cart()
	var end := w.time + limit
	_path = PackedVector2Array()
	while ct.pos.distance_to(goal) > near:
		if w.time > end:
			await let_go()
			return fail("cart timed out at %s heading %s" % [ct.pos / 16.0, goal / 16.0])
		if w.player.hp <= 0:
			return false
		if w.player.grab != "cart":
			if not await go(ct.pos - Vector2.from_angle(ct.head) * 20.0, 12.0):
				return false
			if not await hold("cart"):
				return fail("could not take the cart")
		o.use = not o.toggle_grab
		o.run = run
		o.move = quant(_cart_heading(ct, goal))
		await ticked
	return true


func _cart_heading(ct: Thing, goal: Vector2) -> Vector2:
	var d := _heading(ct.pos, goal, w.nav.roll)
	if w.player._blocked > 0.8:       # nose against something: back out for a moment
		return -Vector2.from_angle(ct.head)
	return d


# --------------------------------------------------------------------------
# Threats
# --------------------------------------------------------------------------
func threats(dist: float, seen_only := true) -> Array[Sick]:
	var out: Array[Sick] = []
	for s in w.sick:
		if s.delay > 0.0 or s.group == "street" or s.pos.distance_to(w.player.pos) > dist:
			continue
		if seen_only and not w.sees(w.player.pos, s.pos, false):      # a shape behind glass is nothing to hit at
			continue
		out.append(s)
	return out


func near_door(id: String, dist: float) -> int:
	var n := 0
	for s in w.sick:
		if s.delay <= 0.0 and s.group != "street" and s.pos.distance_to((w.doors[id] as Door)._mid) < dist:
			n += 1
	return n


func hit(at: Vector2) -> void:
	## With whatever is in the fist, or with both hands.
	aim_at(at)
	var th := Act.armed(w)
	if th != null and w.player.stamina > float(Items.WEAPON[th.kind].cost) + 4.0:
		o.strike = true
	else:
		o.shove = true


func fetch(id: String) -> bool:
	## Pick up something that lies around, if it still does.
	var th: Thing = w.things.get(id)
	if th == null or th.at != "":
		return true
	return await go(th.pos, 14.0) and await tap(id)


func fend() -> void:
	## Fight off whatever is about to reach the player.
	if w.phase == "day" or w.player.busy != "" or w.player.brace != "" or w.player.grab != "" or w.is_set("resting"):
		return
	for s in threats(30.0):
		if w.player.shove_t <= 0.0 and w.player.swing_t <= 0.0:
			hit(s.pos)
			return


func stand_off(limit := 14.0) -> void:
	## Turn round and deal with whoever has followed before doing anything that needs both hands.
	var end := w.time + limit
	while w.time < end and w.player.hp > 0:
		var near: Sick = null
		for s in threats(110.0):
			if s.tgt == "player" and s.mode in ["chase", "windup", "lunge", "recover", "stagger"] and (near == null or s.pos.distance_squared_to(w.player.pos) < near.pos.distance_squared_to(w.player.pos)):
				near = s
		if near == null:
			break
		aim_at(near.pos)
		if near.pos.distance_to(w.player.pos) < 30.0 and near.mode != "stagger" and w.player.shove_t <= 0.0 and w.player.swing_t <= 0.0:
			hit(near.pos)
		await ticked
	halt()


func state() -> Dictionary:
	var m := {}
	for k: String in w.mates:
		var q: Mate = w.mates[k]
		m[k] = "%s@%s" % [q.mode, w.campus.zone_id(q.pos)]
	return {"t": snappedf(w.time, 0.1), "clock": Lines.clock(w.clock), "phase": w.phase, "hp": w.player.hp, "zone": w.campus.zone_id(w.player.pos), "mates": m}


func escort_step(fast_ok := true) -> void:
	## Common reflexes while travelling at night: run from a chase, sneak past the unaware.
	var hunted := false
	var close := 999.0
	for s in threats(150.0):
		var d := s.pos.distance_to(w.player.pos)
		close = minf(close, d)
		if s.tgt == "player" and s.mode in ["chase", "windup", "lunge", "recover", "stagger"]:
			hunted = true
	o.run = fast_ok and hunted and w.player.stamina > 14.0
	o.sneak = not hunted and close < 120.0
	if w.player.shove_t <= 0.0 and w.player.swing_t <= 0.0 and w.player.stamina > 22.0:
		for s in threats(27.0):
			if s.mode in ["windup", "chase", "lunge"] or s.pos.distance_to(w.player.pos) < 15.0:
				hit(s.pos)
				break


func travel(goal: Vector2, near := 10.0, limit := 90.0) -> bool:
	## Walk somewhere at night with those reflexes.
	var end := w.time + limit
	_path = PackedVector2Array()
	while w.player.pos.distance_to(goal) > near:
		if w.time > end:
			halt()
			return fail("night walk timed out at %s going to %s" % [w.player.pos / 16.0, goal / 16.0])
		if w.player.hp <= 0:
			halt()
			return false
		escort_step()
		o.move = quant(_heading(w.player.pos, goal, w.nav.walk))
		await _open_ahead()
		await ticked
	halt()
	o.sneak = false
	return true


func haul_by(stops: Array, near := 26.0) -> bool:
	## Push the cart along chosen streets instead of the shortest way.
	for q: Vector2 in stops:
		if not await haul(q, near):
			return false
	return true


func haul(goal: Vector2, near := 18.0, limit := 150.0) -> bool:
	## Push the cart at night: let go to shove when something gets close, then carry on.
	var ct := w.cart()
	var end := w.time + limit
	_path = PackedVector2Array()
	while ct.pos.distance_to(goal) > near:
		if w.time > end:
			await let_go()
			return fail("haul timed out at %s heading %s" % [ct.pos / 16.0, goal / 16.0])
		if w.player.hp <= 0:
			return false
		var foe: Sick = null
		for s in threats(27.0):
			if s.mode in ["windup", "chase", "lunge", "recover"]:
				foe = s
		if foe != null and w.player.stamina > 22.0 and w.player.shove_t <= 0.0:
			hit(foe.pos)
			o.use = false
			await wait(0.5)
			continue
		if w.player.grab != "cart":
			if not await go(ct.pos - Vector2.from_angle(ct.head) * 20.0, 13.0, false, false, 12.0):
				return false
			if not await hold("cart"):
				await wait(0.3)
				continue
		o.use = not o.toggle_grab
		var chased := false
		for s in threats(140.0):
			if s.mode == "chase":
				chased = true
		o.run = chased and w.player.stamina > 12.0
		o.move = quant(_cart_heading(ct, goal))
		await ticked
	return true
