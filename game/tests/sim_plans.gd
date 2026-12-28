class_name Plans
extends RefCounted
## Whole-game scripts for the bot: different afternoons, the nights they lead to, and the
## morning after. Orders only.


static func afternoon(b: Bot, place: String, tasks: Array) -> bool:
	var w := b.w
	await b.wait(0.6)
	if not await b.push_speaker(w.anchor("socket_" + place)):
		return false
	await b.press("remote")
	if not await b.until(func() -> bool: return w.is_set("tested"), 8.0):
		return b.fail("speaker test did not register")
	await b.press("remote")
	b.say("speaker tested at " + place)
	for task: String in tasks:
		match task:
			"clear":
				for leg: Array in [["table_1", 40.0, 25.8], ["table_1", 37.4, 25.8], ["table_2", 42.0, 25.8], ["table_2", 45.6, 25.8]]:
					if not await b.push_table(leg[0], Vector2(leg[1], leg[2]) * 16.0, 40.0, 7.0):
						return false
			"cen":
				for _i in 6:       # she may still be carrying things over
					if not await b.go(w.mates.cen.pos, 20.0):
						return false
					if await b.tap("cen", 0.6) and w.is_set("did_cen"):
						break
				if not w.is_set("did_cen"):
					return b.fail("could not ask Cen")
			"power":
				if not await b.go(w.anchor("battery_spare"), 14.0) or not await b.tap("battery_spare"):
					return b.fail("could not pick up the spare battery")
				if not await b.go(w.anchor("socket_clinic") + Vector2(0, 14), 12.0) or not await b.tap("clinic_plug"):
					return b.fail("could not plug the clinic battery")
		await b.wait(0.7)
		b.say("task %s done, slots left %d, %s" % [task, Story.slots_left(w), Lines.clock(w.clock)])
	if Story.slots_left(w) > 0:
		return await b.choose("duty:finish")
	return true


static func until_night(b: Bot, wait_at: Vector2) -> bool:
	var w := b.w
	if not await b.go(wait_at, 14.0):
		return false
	if not await b.until(func() -> bool: return w.phase == "night", 200.0):
		return b.fail("night never came")
	b.say("blackout, waiting at " + w.campus.zone_name(w.campus.zone_id(w.player.pos)))
	return true


static func fetch_cart_to_clinic(b: Bot, side: String) -> bool:
	## side "canopy": knock at the metal door. side "corridor": straight in.
	var w := b.w
	var spot := Vector2(71.5, 18.6) * 16.0 if side == "canopy" else Vector2(59.4, 11.5) * 16.0
	if not await b.haul(spot, 20.0):
		return false
	await b.let_go()
	if side == "canopy":
		if not await b.travel(Vector2(71.5, 17.4) * 16.0, 5.0):
			return false
		for _i in 6:
			await b.tap("clinic_s")
			if await b.until(func() -> bool: return (w.doors.clinic_s as Door).open, 9.0):
				break
			await b.wait(2.0)
		if not (w.doors.clinic_s as Door).open:
			return b.fail("side door never opened")
		b.say("side door open")
	if not await b.haul(Vector2(68.8, 9.6) * 16.0, 16.0):
		return false
	await b.let_go()
	return true


static func board(b: Bot) -> bool:
	var w := b.w
	for _i in 5:
		var man: Mate = w.mates.man
		var leaning := man.mode == "lean"        # the cart stands too far off: walk him over to it
		if not await b.travel(w.cart().pos if leaning else man.pos, 24.0):
			return false
		await b.tap("man")
		if w.cart().rider == "man":
			b.say("Man is on the cart, door %.0f%%" % [100.0 * w.doors.clinic_w.hp / w.doors.clinic_w._hp_max])
			return true
		await b.wait(0.5)
	return b.fail("could not get Man onto the cart: " + str(b.state()))


## Round by the canopy, the lower track and the co-op lane, away from the courtyard.
const LOW_ROAD := [Vector2(71.5, 19.4) * 16.0, Vector2(63.8, 21.0) * 16.0, Vector2(62.6, 30.0) * 16.0, Vector2(56.0, 38.0) * 16.0,
	Vector2(30.0, 37.6) * 16.0, Vector2(20.6, 34.0) * 16.0, Vector2(20.4, 24.0) * 16.0, Vector2(10.6, 19.4) * 16.0]


static func home_with_cart(b: Bot, stops := []) -> bool:
	var w := b.w
	if not await b.haul_by(stops) or not await b.haul(w.anchor("base_center"), 26.0, 170.0):
		return false
	await b.let_go()
	await b.wait(0.5)
	b.say("cart in the base")
	return true


static func seal(b: Bot) -> bool:
	for id: String in ["base_e", "base_s"]:
		var d: Door = b.w.doors[id]
		if not d.open:
			continue
		var inside: Vector2 = d._mid + (Vector2(-18, 0) if id == "base_e" else Vector2(0, -17))
		if not await b.travel(inside, 6.0):
			return false
		if not await b.shut(id):
			return b.fail("could not shut " + id)
	b.say("doors shut")
	return true


static func clear_room(b: Bot) -> void:
	## The bedroll says that one of them is in the room. Whoever reads that takes the mop from the wall and sees to it.
	var w := b.w
	if Act.armed(w) == null and w.things.has("mop_1") and w.campus.in_zone((w.things.mop_1 as Thing).pos, "base"):
		await b.fetch("mop_1")
		b.failed = ""
	var end := w.time + 40.0
	b.say("one of them is in the room, in hand: %s" % (Act.armed(w).kind if Act.armed(w) != null else "nothing"))
	while w.time < end and w.player.hp > 0:
		var near: Sick = null
		for s in w.sick:
			if s.delay <= 0.0 and s.hp > 0.0 and s.tag == "" and w.campus.in_zone(s.pos, "base") and (near == null or s.pos.distance_squared_to(w.player.pos) < near.pos.distance_squared_to(w.player.pos)):
				near = s
		if near == null:
			break
		if near.pos.distance_to(w.player.pos) > 25.0:
			b.o.move = b.quant(b._heading(w.player.pos, near.pos, w.nav.walk))
		else:
			b.o.move = Vector2.ZERO
			if w.player.shove_t <= 0.0 and w.player.swing_t <= 0.0:
				b.hit(near.pos)
		await b.ticked
	b.halt()
	b.say("in the room: %d, hp %d" % [_count_in(w, "base"), w.player.hp])


static func night_rest(b: Bot) -> bool:
	var w := b.w
	if not await b.travel(w.anchor("bedroll"), 14.0):
		return false
	var end := w.time + 200.0
	while Story.can_sleep(w) != "":
		if w.time > end:
			var near := []
			for s in w.sick:
				if s.delay <= 0.0 and s.pos.distance_to(w.player.pos) < 240.0:
					near.append("%d %s>%s at %s in %s door %s heat %.1f ear %s calm %s" % [s.n, s.mode, s.tgt, (s.pos / 16.0).snapped(Vector2(0.1, 0.1)), w.campus.zone_id(s.pos), s.door, s.heat, s.ear, s.calm_post])
			return b.fail("never quiet enough to sleep: %s, doors e %s s %s, %s near %s" % [Story.can_sleep(w), w.doors.base_e.open, w.doors.base_s.open, b.state(), near])
		if Story.can_sleep(w) == "inside":
			await clear_room(b)
			await b.travel(w.anchor("bedroll"), 14.0)
			b.failed = ""
		if Story.can_sleep(w) == "door" and b.threats(200.0).is_empty():      # somebody ran out and left it open
			await seal(b)
			b.failed = ""
			await b.travel(w.anchor("bedroll"), 14.0)
		await b.wait(1.0)
	b.say("lying down, %s in the corridor" % [_count_in(w, "corridor")])
	for _i in 30:
		await b.press_long("bed")
		b.story.append("%6.1f        resting: %s %s" % [w.time, w.is_set("resting"), Story.can_sleep(w)])
		await b.until(func() -> bool: return w.phase == "dawn" or not w.is_set("resting"), 420.0)
		if w.phase == "dawn":
			break
		b.say("woken: %s, corridor %d" % [Story.can_sleep(w), _count_in(w, "corridor")])
		while Story.can_sleep(w) != "" and w.time < end + 300.0:
			await b.wait(0.5)
	if w.phase != "dawn":
		return b.fail("night did not end")
	b.say("dawn, home: %s" % [w.flags.home_ids])
	return true


static func _count_in(w: World, zone: String) -> int:
	var n := 0
	for s in w.sick:
		if s.delay <= 0.0 and w.campus.in_zone(s.pos, zone):
			n += 1
	return n


static func morning(b: Bot, plan: String) -> bool:
	var w := b.w
	await b.wait(1.0)
	if not await b.go(w.anchor("blackboard") + Vector2(0, 18), 12.0) or not await b.tap("roll"):
		return b.fail("roll call did not start")
	if not await b.until(func() -> bool: return w.is_set("rolled"), 25.0):
		return b.fail("roll call did not end")
	for id: String in w.mates:
		if not id in w.flags.home_ids:
			await b.go(w.anchor("seat_" + id), 14.0)
			await b.tap("seat_" + id)
	if not await b.go(w.anchor("seat_player"), 14.0) or not await b.tap("breakfast"):
		return b.fail("breakfast failed")
	b.say("breakfast from " + String(w.flags.get("breakfast_from", "?")))
	if not await b.choose("plan:" + plan):
		return false
	if plan == "supplies":
		var side: Door = w.doors.coop_n
		if w.is_set("has_key"):
			if not await b.travel(side._mid + Vector2(0, -15), 7.0):
				return false
			for _i in 3:
				if not side.latched:
					break
				await b.tap("coop_n")
			b.say("side door unlocked: %s" % [not side.latched])
		if not await b.travel(w.anchor("coop_supplies"), 18.0) or not await b.tap("supplies"):
			return b.fail("supplies not reached")
		if not await b.travel(w.anchor("base_center"), 20.0, 120.0):
			return false
	elif plan in w.mates:
		var m: Mate = w.mates[plan]
		for tries in 4:
			if not await b.travel(m.pos, 26.0, 120.0) or not await b.tap(plan):
				return b.fail("did not reach " + plan)
			b.say("found %s, try %d" % [plan, tries + 1])
			if not await b.travel(w.anchor("base_center"), 20.0, 150.0):
				return false
			if await b.until(func() -> bool: return w.campus.in_zone(m.pos, "base"), 12.0):
				break
			b.say("%s had to hide on the way: %s" % [plan, m.mode])
			await b.wait(8.0)       # the infected tire quickly in daylight
		await b.until(func() -> bool: return _count_in(w, "base") == 0, 20.0)
		await seal(b)
	if plan != "rest":
		if not await b.until(func() -> bool: return w.flags.get("plan", "") == "", 40.0):
			return b.fail("plan %s not finished: %s" % [plan, b.state()])
		b.say("plan %s finished" % plan)
	return await wait_for_dark(b) and await keep_watch(b) and await take_stock(b)


static func wait_for_dark(b: Bot) -> bool:
	## The rest of day 2 on the bedroll, behind shut doors.
	var w := b.w
	var end := w.time + 900.0
	while w.phase == "dawn" and w.time < end and b.alive():
		if not Story.sealed(w) and b.threats(200.0).is_empty():
			if not await seal(b):
				return false
		if Days.can_wait(w) == "inside":
			await clear_room(b)
		if not await b.travel(w.anchor("bedroll"), 14.0):
			return false
		if Days.can_wait(w) == "" and not w.is_set("resting"):
			await b.press_long("bed")
		await b.until(func() -> bool: return w.phase != "dawn" or not w.is_set("resting"), 700.0)
		await b.wait(0.3)
	b.say("dark again, home %s, doors %s" % [w.home_mates().size(), _doors(w)])
	return b.alive() and w.phase == "night"


static func _doors(w: World) -> String:
	var out := []
	for id: String in ["base_e", "base_s"]:
		var d: Door = w.doors[id]
		out.append("%s %.0f%s" % [id, d.hp, " broken" if d.broken else ""])
	return ", ".join(out)


static func keep_watch(b: Bot) -> bool:
	## The night with the groups: a shoulder against whichever door they are at, sleep when it is over.
	var w := b.w
	var day := w.day
	var end := w.time + 700.0
	while w.day == day and w.time < end and b.alive():
		var worst := ""
		var many := 0
		for id: String in ["base_e", "base_s"]:
			var n := 0
			for s in w.sick:
				if s.delay <= 0.0 and s.door == id and s.mode == "bang" and s.heat > 4.0:
					n += 1
			if n > many and not (w.doors[id] as Door).broken:
				many = n
				worst = id
		if worst != "":
			var d: Door = w.doors[worst]
			if d.open:
				await b.shut(worst)
			if w.player.brace != worst:
				if w.player.brace != "":
					await b.let_go()
				b.stay_in = true
				if not await b.travel(d._mid + (Vector2(-15, 0) if d._axis == "v" else Vector2(0, -15)), 7.0, 14.0):
					b.failed = ""
				b.stay_in = false
				await b.hold(worst)
			for _i in 30:
				b.o.use = true
				await b.ticked
			continue
		if w.player.brace != "":
			await b.let_go()
		if Story.can_sleep(w) == "inside":
			await clear_room(b)
		if Story.can_sleep(w) == "":
			await b.travel(w.anchor("bedroll"), 14.0)
			await b.press_long("bed")
			await b.until(func() -> bool: return w.day != day or not w.is_set("resting"), 400.0)
			continue
		if Story.can_sleep(w) == "door" and b.threats(200.0).is_empty():
			for id: String in ["base_e", "base_s"]:
				if (w.doors[id] as Door).open and not (w.doors[id] as Door).broken:
					await seal(b)
			await b.wait(0.5)
			if _gap(w):
				await _block(b)
		await b.wait(0.4)
	if w.day == day:
		return b.fail("night %d did not end: %s, %s, %s" % [day, Story.can_sleep(w), _doors(w), b.state()])
	b.say("morning of day %d, hp %d, home %s, %s" % [w.day, w.player.hp, w.home_mates().size(), _doors(w)])
	return true


static func _gap(w: World) -> bool:
	return ["base_e", "base_s"].any(func(id: String) -> bool: return (w.doors[id] as Door).broken and not Reach.wedge_on(w, id))


static func _block(b: Bot) -> void:
	## A door is gone: push the nearest table into the hole.
	var w := b.w
	for id: String in ["base_e", "base_s"]:
		var d: Door = w.doors[id]
		if not d.broken or Reach.wedge_on(w, id):
			continue
		var best := ""
		for th: Thing in w.things.values():
			if th.kind == "table" and w.campus.in_zone(th.pos, "base") and (best == "" or th.pos.distance_to(d._mid) < (w.things[best] as Thing).pos.distance_to(d._mid)):
				best = th.id
		if best != "":
			await b.push_table(best, d._mid + (Vector2(-20, 0) if d._axis == "v" else Vector2(0, -18)), 25.0, 9.0)
			b.failed = ""
			b.say("table at %s: %s" % [id, Reach.wedge_on(w, id)])


static func take_stock(b: Bot) -> bool:
	## The third roll call, with which this version's story ends.
	var w := b.w
	await b.wait(1.0)
	if not await b.go(w.anchor("blackboard") + Vector2(0, 18), 12.0) or not await b.tap("roll"):
		return b.fail("the third roll call did not start")
	if not await b.until(func() -> bool: return w.is_set("goal_done"), 30.0):
		return b.fail("no end after the third roll call: " + str(b.state()))
	b.say("day %d, ending %s, home %s" % [w.day, w.flags.ending, w.flags.home_ids])
	return true


# --------------------------------------------------------------------------
# Complete games
# --------------------------------------------------------------------------
static func a_all_home(b: Bot) -> void:
	## Speaker at the stage, stalls cleared, spare battery in the clinic. The chorus pulls
	## the corridor crowd through the gap while the cart goes round by the canopy.
	var w := b.w
	if not await afternoon(b, "a", ["clear", "power"]):
		return
	if not await b.fetch("bat_1") or not await until_night(b, w.anchor("cart_start") + Vector2(-4, 14)):
		return
	await b.wait(17.0)
	b.say("song on, near clinic_w: %d" % b.near_door("clinic_w", 120.0))
	await b.press("remote")
	if not await fetch_cart_to_clinic(b, "canopy"):
		return
	b.say("song at %.1f, near clinic_w: %d" % [w.speaker().song, b.near_door("clinic_w", 120.0)])
	if not await board(b) or not await home_with_cart(b):
		return
	if not await seal(b):
		return
	b.say("state " + str(b.state()))
	await fetch_cen(b)
	if b.failed == "" and w.player.hp > 0:
		if await seal(b) and await night_rest(b):
			await morning(b, "supplies")


static func fetch_cen(b: Bot) -> bool:
	var w := b.w
	var cen: Mate = w.mates.cen
	if w.campus.in_zone(cen.pos, "base"):
		return true
	b.say("going back for Cen, %s at %s" % [cen.mode, cen.pos / 16.0])
	for _i in 6:
		if not await b.travel(cen.pos, 24.0, 120.0):
			return false
		if await b.tap("cen", 0.6):
			break
	if cen.mode != "follow":
		return b.fail("could not call Cen: %s at %s, player at %s" % [cen.mode, cen.pos / 16.0, w.player.pos / 16.0])
	b.say("Cen follows")
	if not await b.travel(w.anchor("base_center"), 20.0, 120.0):
		return false
	return await b.until(func() -> bool: return w.campus.in_zone(cen.pos, "base"), 30.0)


static func b_cen_early(b: Bot) -> void:
	## Speaker in the courtyard, Cen sent home early, stalls cleared.
	var w := b.w
	if not await afternoon(b, "b", ["cen", "clear"]):
		return
	if not await b.fetch("bat_1") or not await until_night(b, w.anchor("cart_start") + Vector2(-4, 14)):
		return
	await b.wait(17.0)
	await b.press("remote")
	if not await fetch_cart_to_clinic(b, "canopy") or not await board(b):
		return
	if not await home_with_cart(b, LOW_ROAD) or not await seal(b) or not await night_rest(b):
		return
	await morning(b, "rest")


static func b_short_way(b: Bot) -> void:
	## The same start, but home through the corridor in full view of the courtyard crowd.
	if not await afternoon(b, "b", ["cen", "clear"]):
		return
	if not await b.fetch("bat_1") or not await until_night(b, b.w.anchor("cart_start") + Vector2(-4, 14)):
		return
	await b.wait(17.0)
	await b.press("remote")
	if not await fetch_cart_to_clinic(b, "canopy") or not await board(b):
		return
	if not await home_with_cart(b) or not await seal(b) or not await night_rest(b):
		return
	await morning(b, "rest")


static func alone(b: Bot) -> void:
	## No power, no song, nobody rescued: the player just gets home and shuts the door.
	var w := b.w
	if not await afternoon(b, "a", []):
		return
	if not await until_night(b, Vector2(21.5, 26.0) * 16.0):
		return
	if not await b.travel(w.anchor("base_center"), 14.0) or not await seal(b) or not await night_rest(b):
		return
	await morning(b, "cen")


static func alone_far(b: Bot) -> void:
	## The same, and then the long way to the co-op with bare hands.
	if not await afternoon(b, "b", []) or not await until_night(b, b.w.anchor("base_center")):
		return
	if await seal(b) and await night_rest(b):
		await morning(b, "supplies")


static func chased(b: Bot) -> void:
	## Careless play: runs down the corridor in front of everything, gets into the base with
	## a tail and has to hold the door with a shoulder and then a table.
	var w := b.w
	if not await afternoon(b, "a", []):
		return
	if not await until_night(b, Vector2(34.0, 22.0) * 16.0):
		return
	await b.wait(16.0)
	b.say("showing up in the corridor")
	if not await b.go(Vector2(44.5, 12.4) * 16.0, 14.0, true):
		return
	await b.until(func() -> bool: return b.threats(150.0).any(func(s: Sick) -> bool: return s.mode == "chase"), 6.0)
	b.say("chased by %d" % b.threats(200.0).filter(func(s: Sick) -> bool: return s.mode == "chase").size())
	if not await b.go(w.anchor("base_e_in"), 8.0, true):
		return
	var d: Door = w.doors.base_e
	b.say("inside, hp %d" % w.player.hp)
	await hold_door(b, "base_e", 60.0)
	b.say("door %.0f%%, broken %s, hp %d, corridor %d" % [100.0 * d.hp / d._hp_max, d.broken, w.player.hp, _count_in(w, "corridor")])
	if w.player.hp <= 0:
		return
	if not await seal(b) or not await night_rest(b):
		return
	await morning(b, "rest")


static func hold_door(b: Bot, id: String, seconds: float) -> void:
	## Shut it, lean on it, and wedge a table once there is a moment to breathe.
	var w := b.w
	var d: Door = w.doors[id]
	var inside: Vector2 = d._mid + (Vector2(-15, 0) if d._axis == "v" else Vector2(0, -15))
	var end := w.time + seconds
	var worst := 1.0
	while w.time < end and w.player.hp > 0 and not d.broken:
		if d.open:
			if not await b.travel(inside, 6.0, 6.0):
				b.failed = ""
			await b.shut(id)
			b.say("%s shut: %s" % [id, d.blocks()])
		elif w.player.brace != id:
			await b.hold(id)
		b.o.use = true       # a door is always held shut with the key held down
		if w.player.brace == id and b.near_door(id, 60.0) == 0:
			break
		worst = minf(worst, d.hp / d._hp_max)
		await b.ticked
	await b.let_go()
	b.say("stopped leaning after %.0f s, worst %.0f%%" % [w.time - end + seconds, worst * 100.0])


static func on_foot(b: Bot) -> void:
	## No cart: the lamp, a wrapped ankle and a shoulder to lean on, through the corridor
	## while the crowd is at the stage.
	var w := b.w
	var man: Mate = w.mates.man
	if not await afternoon(b, "a", ["power", "cen"]):
		return
	if not await b.fetch("bat_1") or not await until_night(b, w.anchor("cart_start") + Vector2(-4, 14)):
		return         # not under the canopy: that is the way they come in
	await b.wait(17.0)
	b.say("ankle %.0f%%" % (man.ankle * 100.0))
	await b.press("remote")
	if not await b.travel(Vector2(71.5, 17.4) * 16.0, 5.0):
		return
	for _i in 5:
		await b.tap("clinic_s")
		if await b.until(func() -> bool: return (w.doors.clinic_s as Door).open, 9.0):
			break
	if not await b.travel(man.pos, 24.0) or not await b.tap("man"):
		b.fail("could not support Man")
		return
	b.say("leaning: %s" % man.mode)
	var end := w.time + 120.0
	while not w.campus.in_zone(w.player.pos, "base") and w.time < end and w.player.hp > 0:
		if man.mode != "lean" and man.pos.distance_to(w.player.pos) > 40.0:
			b.halt()
			if man.pos.distance_to(w.player.pos) > 90.0:
				await b.travel(man.pos, 30.0)
		else:
			b.o.sneak = false
			b.o.move = b.quant(b._heading(w.player.pos, w.anchor("base_center"), w.nav.walk))
			b.fend()
			await b._open_ahead()
		await b.ticked
	await b.go(w.anchor("base_center"), 14.0)
	await b.until(func() -> bool: return w.home_mates().size() == 3, 60.0)
	b.say("home %d %s" % [w.home_mates().size(), b.state()])
	if await seal(b) and await night_rest(b):
		await morning(b, "rest")


static func ayou_pushes(b: Bot) -> void:
	## Bring the cart, let 李幹機 push it home alone while the player goes for 李晨恩.
	var w := b.w
	if not await afternoon(b, "a", ["clear", "power"]):
		return
	if not await b.fetch("bat_1") or not await until_night(b, w.anchor("cart_start") + Vector2(-4, 14)):
		return
	await b.wait(17.0)
	await b.press("remote")
	if not await fetch_cart_to_clinic(b, "canopy") or not await board(b):
		return
	if not await b.travel((w.mates.you as Mate).pos, 24.0) or not await b.press_long("you"):
		b.fail("could not ask You to push")
		return
	b.say("You: " + (w.mates.you as Mate).mode)
	await b.wait(1.0)
	if not await b.travel(w.anchor("base_center"), 30.0, 120.0):
		return
	await b.until(func() -> bool: return w.campus.in_zone((w.mates.man as Mate).pos, "base"), 90.0)
	b.say("Man home: %s, %s" % [w.campus.in_zone((w.mates.man as Mate).pos, "base"), b.state()])
	if not w.campus.in_zone((w.mates.man as Mate).pos, "base"):
		b.fail("cart never came")
		return
	await fetch_cen(b)
	if b.failed == "" and await seal(b) and await night_rest(b):
		await morning(b, "rest")


static func too_late(b: Bot) -> void:
	## Stays away from the clinic: the door gives, the pair gets out by the canopy and hides.
	## The night still ends and the morning plan leads to them.
	var w := b.w
	if not await afternoon(b, "b", ["cen", "clear"]):
		return
	if not await until_night(b, Vector2(21.5, 26.0) * 16.0):
		return
	if not await b.travel(w.anchor("base_center"), 14.0) or not await seal(b) or not await night_rest(b):
		return
	b.say("clinic door %.0f%% open %s broken %s, %s" % [w.doors.clinic_w.hp, w.doors.clinic_w.open, w.doors.clinic_w.broken, b.state()])
	await morning(b, "you")


static func knocked_out(b: Bot) -> void:
	## Walks into the crowd and does nothing.
	var w := b.w
	if not await afternoon(b, "a", []):
		return
	if not await until_night(b, Vector2(44.0, 20.0) * 16.0):
		return
	await b.wait(14.0)
	if not await b.go(Vector2(52.0, 11.6) * 16.0, 10.0):
		pass
	await b.until(func() -> bool: return w.player.hp <= 0, 40.0)
	b.say("down: %s at %s" % [w.player.hp <= 0, w.flags.get("down_place", "?")])
	b.failed = ""
	w.flags.goal_done = w.player.hp <= 0


# --------------------------------------------------------------------------
# Trying to break it: does one habit solve everything?
# --------------------------------------------------------------------------
static func _cart_run(b: Bot, place: String, tasks: Array, song: bool, stops: Array, wait_for := 17.0) -> bool:
	## Cart to the clinic by the canopy and home along `stops`, with or without the song.
	var w := b.w
	if not await afternoon(b, place, tasks):
		return false
	if not await b.fetch("bat_1") or not await until_night(b, w.anchor("cart_start") + Vector2(-4, 14)):
		return false
	await b.wait(wait_for)
	if song:
		await b.press("remote")
	if not await fetch_cart_to_clinic(b, "canopy") or not await board(b):
		return false
	return await home_with_cart(b, stops) and await seal(b)


static func silent_corridor(b: Bot) -> void:
	if await _cart_run(b, "a", ["cen", "clear"], false, []) and await night_rest(b):
		await morning(b, "rest")


static func silent_low(b: Bot) -> void:
	if await _cart_run(b, "a", ["cen", "clear"], false, LOW_ROAD) and await night_rest(b):
		await morning(b, "rest")


static func a_low_road(b: Bot) -> void:
	## The way that works for B, with the crowd standing on it.
	if await _cart_run(b, "a", ["cen", "clear"], true, LOW_ROAD) and await night_rest(b):
		await morning(b, "rest")


static func a_corridor(b: Bot) -> void:
	if await _cart_run(b, "a", ["cen", "clear"], true, []) and await night_rest(b):
		await morning(b, "rest")


static func a_no_clear(b: Bot) -> void:
	## The stalls still stand, so the crowd has to come round by the lanes.
	if await _cart_run(b, "a", ["cen", "power"], true, []) and await night_rest(b):
		await morning(b, "rest")


static func at_once(b: Bot) -> void:
	## No waiting: song and cart the moment the lights go out.
	if await _cart_run(b, "a", ["cen", "clear"], true, [], 0.5) and await night_rest(b):
		await morning(b, "rest")


# --------------------------------------------------------------------------
# The long second day: across the campus for armour, boards on the doors, somebody in the showers
# --------------------------------------------------------------------------
static func search(b: Bot, id: String) -> bool:
	## Walk to a cupboard or a locker, pick its lock if it has one, and empty it.
	var w := b.w
	var at := Items.spot_at(id)
	if not await b.travel(w.campus.open_near(at + Vector2(0, 14), 6.0), 11.0, 150.0):
		return false
	for _i in 6:
		if w.is_set("searched_" + id):
			return true
		await b.stand_off()
		if not await b.go(w.campus.open_near(at + Vector2(0, 14), 6.0), 11.0) or not await b.tap("s_" + id, 1.0):
			return b.fail("could not reach " + id)
		var end := w.time + 14.0
		while w.flags.has("lock") and w.time < end and w.player.hp > 0:
			var k: Dictionary = w.flags.lock
			b.o.use_hit = absf(wrapf(float(k.at) + float(k.speed) * Tune.DT - float(k.gap), -0.5, 0.5)) < 0.03
			await b.ticked
		await b.until(func() -> bool: return w.player.busy == "", 4.0)
	return w.is_set("searched_" + id) or b.fail("could not open " + id)


static func gear_up(b: Bot) -> void:
	var w := b.w
	if not await afternoon(b, "b", ["cen", "clear"]):
		return
	if not await until_night(b, Vector2(21.5, 26.0) * 16.0):
		return
	if not await b.travel(w.anchor("base_center"), 14.0) or not await seal(b) or not await night_rest(b):
		return
	# --- day 2 ---
	await b.wait(1.0)
	if not await b.go(w.anchor("blackboard") + Vector2(0, 18), 12.0) or not await b.tap("roll") or not await b.until(func() -> bool: return w.is_set("rolled"), 25.0):
		b.fail("roll call")
		return
	if not await b.go(w.anchor("seat_player"), 14.0) or not await b.tap("breakfast"):
		b.fail("breakfast failed")
		return
	await b.choose("plan:gear")
	for id: String in ["base_shelf", "base_cab", "rack"]:
		if not await search(b, id):
			return
	for _i in 2:
		if Items.why_not(w, "pick") == "":
			await b.choose("make:pick")
			await b.until(func() -> bool: return w.player.busy == "", 5.0)
	b.say("carrying %s" % [_bag(w)])
	if Items.have(w, "pick") == 0:
		b.fail("no scrap for a pick")
		return
	if not await b.travel((w.doors.gate_s as Door)._mid + Vector2(0, -18), 9.0, 90.0):
		return
	b.say("leaving the old quad")
	if not await b.travel(w.anchor("shower_in") + Vector2(-14, 0), 16.0, 260.0):
		return
	b.say("at the showers, hp %d" % w.player.hp)
	if w.passer("stu_a") != null and await b.reply("p_stu_a", "stu:bread" if Items.have(w, "bread") > 0 else "stu:later"):
		b.say("somebody answers, key: %s" % [w.is_set("stu_fed")])
	for id: String in ["lk_sport1", "lk_sport2", "lk_sport3", "gym2"]:
		if int(Items.at_hand(w, "plate")) >= 2:
			break
		if not await search(b, id):
			return
		b.say("%s open, carrying %s" % [id, _bag(w)])
	if not await b.travel(w.anchor("base_center"), 20.0, 300.0):
		return
	b.say("home at %s with %s" % [Lines.clock(w.clock), _bag(w)])
	if Items.why_not(w, "pad") == "":
		await b.choose("make:pad")
		await b.until(func() -> bool: return w.player.busy == "", 9.0)
	b.say("armour: %s (%s)" % [w.is_set("made_pad"), Items.why_not(w, "pad")])
	await seal(b)
	if await wait_for_dark(b) and await keep_watch(b):
		await take_stock(b)


static func _bag(w: World) -> Dictionary:
	var out := {}
	for tid: String in w.player.bag:
		var th: Thing = w.things[tid]
		out[th.kind] = int(out.get(th.kind, 0)) + th.n
	return out
