extends RefCounted
## Acceptance cases for the new campus behind the dormitories, on the morning of the second day. Played like
## play_cases.gd, with keys and mouse through the running program; nothing here writes to the world.

const C := preload("res://tests/play_cases.gd")
const P := preload("res://tests/sim_plans.gd")
const D := preload("res://tests/play_days.gd")
const ROAD := [Vector2(190, 51.5), Vector2(318, 52.5)]          ## tiles: along the road north of the dormitories


static func _over(b: Bot) -> bool:
	## Roll call, breakfast, out by the south gate and to the new campus.
	if not await D._start_day(b):
		return false
	b._picking = false
	var w := b.w
	if not await b.travel((w.doors.gate_s as Door)._mid + Vector2(0, -18), 9.0, 90.0):
		return b.fail("did not get out of the old campus")
	var t := w.time
	for p: Vector2 in ROAD:
		if not await b.travel(w.campus.open_near(p * 16.0), 22.0, 300.0):
			return b.fail("did not get along the road")
	b.say("at the new campus after %.0f s, hp %d" % [w.time - t, w.player.hp])
	return true


static func _to(b: Bot, x: float, y: float, near := 11.0, limit := 200.0) -> bool:
	return await b.travel(b.w.campus.open_near(Vector2(x, y) * 16.0), near, limit)


static func _climb(b: Bot, id: String, up: bool) -> bool:
	var w := b.w
	var st: Dictionary = w.campus.stairs.filter(func(q: Dictionary) -> bool: return q.id == id)[0]
	var from: Vector2 = st.a_out if up else st.b_out
	var to: Vector2 = st.b_out if up else st.a_out
	if not await b.travel(from + Vector2(0, 14), 10.0, 200.0):
		return false
	var there := await b.until(func() -> bool:
		b.o.move = Vector2.UP
		return w.player.pos.distance_to(to) < 40.0, 6.0)
	b.halt()
	await C.ticks(b, 10)
	return there


static func _read(b: Bot, id: String, flag: String) -> bool:
	## Goes up to something on a wall or a desk, reads it and what is said about it.
	var w := b.w
	if not await b.travel(w.campus.open_near(w.anchor(id) + Vector2(0, 12)), 10.0, 120.0):
		return false
	await b.stand_off()
	await b.until(func() -> bool: return Story.quiet(w), 20.0)
	if not await b.tap(id):
		return false
	await C.frames(b, 200)
	return w.is_set(flag)


static func east_lake(b: Bot) -> void:
	## Round the lake, over a bridge to the pavilion, and out through the shallow water.
	if not await _over(b):
		return
	var w := b.w
	var isle: Dictionary = w.campus.zones.filter(func(z: Dictionary) -> bool: return z.id == "lake")[0]
	b.check(await _to(b, isle.x + isle.w * 0.5, isle.y + isle.h * 0.5, 40.0, 240.0), "over the bridge to the middle of the lake", "hp %d, at %s" % [w.player.hp, w.player.pos / 16.0])
	var wet := Vector2.ZERO
	var best := INF
	for y: int in range(int(isle.y), int(isle.y + isle.h)):
		for x: int in range(int(isle.x), int(isle.x + isle.w)):
			var p := Vector2(x + 0.5, y + 0.5) * 16.0
			if w.campus.ground(p) == "z" and w.campus.ground(p + Vector2(32, 0)) == "z" and p.distance_to(w.player.pos) < best and w.nav.reaches(w.nav.walk, w.player.pos, p):
				best = p.distance_to(w.player.pos)
				wet = p
	b.check(best < INF and await b.travel(wet, 9.0, 120.0), "into the shallows", "hp %d" % w.player.hp)
	var x0 := w.player.pos.x
	b.o.move = Vector2.RIGHT
	await C.ticks(b, 30)
	b.halt()
	b.check(w.campus.ground(w.player.pos) == "z" and w.player.pos.x - x0 < 40.0, "one wades", "%.0f px in half a second" % (w.player.pos.x - x0))
	b.check(await _to(b, 400.5, 70.0, 14.0, 240.0), "and out to the avenue of the bell", "hp %d" % w.player.hp)
	b.tap_key("map")
	await C.frames(b, 30)
	b.check(b.main.hud.panel_name == "map" and b.main.hud.panel._page == 2, "the map opens on its third page")


static func east_bell(b: Bot) -> void:
	## Three strokes, a hiding place, and the science hall stands empty.
	if not await _over(b):
		return
	var w := b.w
	b.check(await b.travel(w.anchor("roll_bell") + Vector2(0, 16), 9.0, 240.0), "under the bell", "hp %d" % w.player.hp)
	await b.stand_off()
	var before := w.sick.filter(func(s: Sick) -> bool: return East.here(w, s.pos) and s.hp > 0.0).size()
	b.check(await b.tap("roll_bell") and await b.until(func() -> bool: return w.flags.has("bell_t"), 4.0), "the rope", w.player.busy)
	b.check(await b.travel(w.campus.open_near(Vector2(413.0, 122.5) * 16.0), 14.0, 60.0) or w.player.hp > 0, "away from it")
	b.check(int(w.flags.get("bell_n", 0)) >= 6, "they come", "%d of %d" % [int(w.flags.get("bell_n", 0)), before])
	var from := w.time
	var under := func() -> int: return w.sick.filter(func(s: Sick) -> bool: return s.pos.distance_to(w.anchor("roll_bell")) < 130.0).size()
	await b.until(func() -> bool: return under.call() >= 5, 40.0)       # some come from the far end of the new campus
	b.check(under.call() >= 5, "and stand under it", "%d after %.0f s" % [under.call(), w.time - from])
	b.check(await b.travel(w.campus.open_near((w.doors.h_s as Door)._mid + Vector2(0, 40)), 20.0, 120.0), "meanwhile the way to the health centre is free", "hp %d" % w.player.hp)
	b.check(w.noted("rang_bell") and w.player.hp > 0, "it is in the book")


static func east_pool(b: Bot) -> void:
	## The long pole hangs at the far side of the swimming pool.
	if not await _over(b):
		return
	var w := b.w
	b.check(await b.travel(w.campus.open_near((w.doors.pool_s as Door)._mid + Vector2(0, -20)), 14.0, 260.0), "into the swimming hall", "hp %d" % w.player.hp)
	var th: Thing = w.things.get("pole_1")
	b.check(th != null and await b.travel(w.campus.open_near(th.pos), 12.0, 200.0), "round the pool to the pole", "hp %d" % w.player.hp)
	b.check(await b.tap("pole_1") and await b.until(func() -> bool: return Items.worn(w, "weapon") == th or "pole_1" in w.player.bag, 3.0), "taken")
	if Items.worn(w, "weapon") != th and await C._open_bag(b):
		for s: Dictionary in b.main.hud.panel.spots.duplicate():
			if s.get("thing", "") == "pole_1":
				await b.click(s.id)
				break
		await C._shut_bag(b)
		await C.ticks(b, 4)
	b.check(Items.worn(w, "weapon") == th, "it is the weapon now", str(w.player.gear))
	b.check(await b.travel(w.campus.open_near((w.doors.pool_s as Door)._mid + Vector2(0, 30)), 16.0, 200.0), "and out again", "hp %d" % w.player.hp)


static func east_pharm(b: Bot) -> void:
	## The key lies in the consulting room, the queue in front of it has stayed.
	if not await _over(b):
		return
	var w := b.w
	b.check(await b.travel(w.campus.open_near((w.doors.h_exam as Door)._mid + Vector2(0, 20)), 12.0, 300.0), "to the consulting room", "hp %d" % w.player.hp)
	b.check(await b.travel(w.campus.open_near(w.anchor("exam_desk") + Vector2(0, 14)), 10.0, 60.0), "inside", "hp %d" % w.player.hp)
	await b.stand_off()
	b.check(await b.tap("exam_desk") and w.is_set("pharm_key"), "the key")
	b.check(await b.travel(w.campus.open_near(w.anchor("pharm_out")), 10.0, 120.0), "to the pharmacy", "hp %d" % w.player.hp)
	await b.stand_off()
	b.check(await b.tap("h_pharm") and await b.until(func() -> bool: return not (w.doors.h_pharm as Door).latched, 4.0), "it fits")
	b.check(await b.travel(w.campus.open_near(w.anchor("pharm_in")), 10.0, 30.0), "inside", "hp %d" % w.player.hp)
	var had := Items.have(w, "alcohol") + Items.have(w, "bandage") + Items.have(w, "kit")
	for id: String in ["med1", "med2", "med3"]:
		if not await P.search(b, id):
			return
	var got := Items.have(w, "alcohol") + Items.have(w, "bandage") + Items.have(w, "kit") - had
	b.check(got >= 3, "it was worth it", "%d, bag %s" % [got, P._bag(w)])


static func east_sci(b: Bot) -> void:
	## A battery from the projection room, the cold room, the roster, and somebody who knew two days early.
	if not await _over(b):
		return
	var w := b.w
	b.check(await _to(b, 367.5, 74.5, 14.0, 260.0) and await _climb(b, "n_a", true), "up in the teaching building", "hp %d" % w.player.hp)
	var bat: Thing = w.things.get("battery_proj")
	b.check(bat != null and await b.travel(w.campus.open_near(bat.pos), 12.0, 120.0) and await b.tap("battery_proj") and "battery_proj" in w.player.bag, "a battery in the projection room", "hp %d, bag %s" % [w.player.hp, str(w.player.bag)])
	b.check(await _to(b, 412.0, 147.0, 14.0, 160.0), "over the bridge between the buildings", "hp %d" % w.player.hp)
	var d: Door = w.doors.s_cold
	b.check(await b.travel(w.campus.open_near(d._mid + Vector2(0, 20)), 10.0, 90.0), "to the cold room", "hp %d" % w.player.hp)
	await b.stand_off()
	b.check(await b.tap("s_cold") and await b.until(func() -> bool: return not d.latched, 4.0), "the battery opens it")
	b.check(await _read(b, "cold_log", "clue_cold"), "the book by the door", "hp %d" % w.player.hp)
	b.check(await b.travel(w.campus.open_near(d._mid + Vector2(0, 20)), 10.0, 60.0), "out of it", "hp %d" % w.player.hp)
	if d.open:
		await b.tap("s_cold", 2.0)
	b.check(await b.travel(w.campus.open_near((w.doors.s_office as Door)._mid + Vector2(0, 20)), 10.0, 60.0) and await b.tap("s_office") and await b.until(func() -> bool: return not (w.doors.s_office as Door).latched, 4.0), "the key that hung there fits the office", "hp %d" % w.player.hp)
	b.check(await _read(b, "duty_torn", "clue_duty"), "the roster in the office", "hp %d" % w.player.hp)
	b.check(await b.until(func() -> bool: return w.is_set("sci_truth"), 20.0) and w.noted("sci_truth"), "it fits together")
	b.check(Finds.finished(w, "sci"), "and the board knows")
