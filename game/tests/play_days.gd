extends RefCounted
## Acceptance cases for what came with the big campus: conversations, scenes elsewhere, locks,
## stairs and the days after the first night. Played like play_cases.gd, with keys and mouse
## through the running program; nothing here writes to the world.

const C := preload("res://tests/play_cases.gd")
const P := preload("res://tests/sim_plans.gd")


static func _until_frame(b: Bot, test: Callable, n: int) -> bool:
	for _i in n:
		if test.call():
			return true
		await b.framed
	return false


static func _talking(b: Bot) -> bool:
	return String(b.main.hud.panel_name) == "talk"


# --------------------------------------------------------------------------
# Conversations
# --------------------------------------------------------------------------
static func talk_box(b: Bot) -> void:
	## Enter goes on, nothing else ends a conversation, and the world waits for it.
	var w := b.w
	await b.wait(0.8)
	if not await b.go(w.mates.cen.pos + Vector2(-16, 0), 12.0) or not await b.target("cen"):
		b.fail("could not reach her")
		return
	b.hands_off = true
	b.tap_key("use")
	b.check(await _until_frame(b, func() -> bool: return _talking(b) and b.main.hud.panel.live, 60), "talking to somebody opens the page with the faces", b.main.hud.panel_name)
	if not _talking(b):
		return
	var p: Node = b.main.hud.panel
	var t0 := w.time
	var at := w.player.pos
	b.check(not p.complete(), "the line is written out, not thrown at the reader")
	b._key(KEY_ENTER)
	await C.frames(b, 3)
	b.check(p.complete() and p.page == 0, "the first Enter finishes the line", "page %d" % p.page)
	b._hand("move_left", true)
	await C.frames(b, 60)
	b.check(w.time == t0 and w.player.pos == at, "the world stands still, whatever key is down", "%.2f s, %s" % [w.time - t0, w.player.pos - at])
	b._hand("move_left", false)
	b.tap_key("pause")
	await C.frames(b, 8)
	b.check(b.main.menu.is_open(), "Esc still opens the pause page")
	b.tap_key("pause")
	await C.frames(b, 30)
	b.check(_talking(b) and not b.main.menu.is_open(), "and behind it the conversation is where it was")
	for a: String in ["bag", "map", "book", "tasks", "quick_save"]:
		b.tap_key(a)
		await C.frames(b, 8)
		b.check(_talking(b) and not b.main.menu.is_open(), "the %s key does not end it" % a, b.main.hud.panel_name)
	var n := 0
	while _talking(b) and n < 150:             # without a window there is one character to a line
		n += 1
		b._key(KEY_ENTER)
		await C.frames(b, 25)
		if _talking(b) and b.main.hud.panel.asking_now():
			await b.main.get_tree().create_timer(0.6).timeout      # an answer is not taken from somebody hammering on the keys
			b._key(KEY_1)
			await C.frames(b, 25)
	b.check(not _talking(b), "Enter leads through to the end", "window %s, %d presses%s" % [UiLook.size, n, "" if not _talking(b) else ", page %d of %d, %s" % [p.page if is_instance_valid(p) else -1, b.main.hud.panel.pages.size(), str(b.main.hud.panel.pages[b.main.hud.panel.page].rows)]])
	if _talking(b):
		return
	await C.frames(b, 30)
	b.check(not b.main.hud.blocks_game() and w.time > t0, "and the world goes on")
	b.check(not _talking(b), "the last press does not start it all over")
	b.o.move = Vector2.DOWN
	await C.ticks(b, 30)
	b.check(w.player.pos.distance_to(at) > 5.0, "walking works again")
	b.halt()


static func pages(b: Bot) -> void:
	## The map, the bag and the book each have a key, and take each other's place.
	var w := b.w
	await b.wait(0.6)
	b._picking = true
	var t0 := w.time
	b.tap_key("map")
	b.check(await _until_frame(b, func() -> bool: return b.main.hud.panel_name == "map" and b.main.hud.panel.t > 0.3, 60), "the map opens with its key", b.main.hud.panel_name)
	await C.frames(b, 60)
	b.check(w.time - t0 < 0.1, "the world waits meanwhile", "%.2f s" % (w.time - t0))
	for a: String in ["bag", "book", "tasks", "map"]:
		b.tap_key(a)
		b.check(await _until_frame(b, func() -> bool: return b.main.hud.panel_name == a and b.main.hud.panel.t > 0.2, 60), "%s takes the place of the page before" % a, b.main.hud.panel_name)
	b.tap_key("pause")
	b.check(await _until_frame(b, func() -> bool: return not b.main.hud.blocks_game(), 60) and not b.main.menu.is_open(), "Esc closes it and nothing else opens")
	b._picking = false


# --------------------------------------------------------------------------
# Scenes that happen to others
# --------------------------------------------------------------------------
static func scene_gate(b: Bot) -> void:
	## How it begins, without the player being near: the picture goes to the gate and comes back.
	if not await P.afternoon(b, "b", []):
		return
	var w := b.w
	if not await b.until(func() -> bool: return w.is_set("strange") or w.flags.has("cut"), 90.0):
		b.fail("the afternoon did not end")
		return
	b.check(w.phase == "day", "no siren, only a sound", w.phase)
	b.halt()
	b.check(await _until_frame(b, func() -> bool: return w.flags.has("cut"), 2700), "it happens at the gate whether one goes there or not")
	var at := w.player.pos
	var hp := w.player.hp
	var body := b.main.view.to_screen(at) as Vector2
	b._hand("move_left", true)
	b._hand("run", true)
	await C.frames(b, 90)
	b.check(w.player.pos.distance_to(at) < 0.5, "the player's body stays where it was", "%.1f px" % w.player.pos.distance_to(at))
	b.check((b.main.view.to_screen(at) as Vector2).distance_to(body) > 60.0 or at.distance_to((w.doors.gate as Door)._mid) < 200.0, "the picture is somewhere else")
	b._hand("move_left", false)
	b._hand("run", false)
	var before := FileAccess.file_exists(Saves.dir + "/quick.json")
	b.tap_key("quick_save")
	await C.frames(b, 30)
	b.check(before == FileAccess.file_exists(Saves.dir + "/quick.json"), "no saving in the middle of a scene")
	if not _talking(b):
		b.tap_key("pause")
		await C.frames(b, 6)
		var t := w.time
		b.check(b.main.menu.is_open(), "Esc stops the scene too")
		await C.frames(b, 40)
		b.check(w.time == t, "nothing goes on behind the pause page")
		b.tap_key("pause")
		await C.frames(b, 20)
		b.check(not b.main.menu.is_open() and w.flags.has("cut"), "and it goes on afterwards")
	b.check(await _until_frame(b, func() -> bool: return not w.flags.has("cut"), 3600), "the scene ends")
	b.check(w.player.hp == hp and w.player.pos.distance_to(at) < 1.0, "nothing happened to the player meanwhile", "hp %d" % w.player.hp)
	b.check(w.phase == "siren", "then people run", w.phase)
	await C.frames(b, 40)
	b.check((b.main.view.to_screen(w.player.pos) as Vector2).distance_to(b.main.get_viewport().get_visible_rect().size / 2.0) < 330.0, "the picture is back with the player", str(b.main.view.to_screen(w.player.pos)))
	b.o.move = Vector2.RIGHT
	await C.ticks(b, 30)
	b.check(w.player.pos.distance_to(at) > 5.0, "who can walk again")
	b.halt()
	b.check(Saves.read("crisis").ok and not Saves.read("crisis").world.flags.has("cut"), "a save was made after the scene, not in it")
	b.check(await b.until(func() -> bool: return w.phase == "night", 45.0), "and the light goes out")
	b.check(w.crowd.any(func(q: Passer) -> bool: return q.role == "guard" and q.mode in ["hit", "down"]) or w.sick.any(func(s: Sick) -> bool: return s.role in ["guard", "girl"]), "what was seen at the gate really lies there")


static func scene_safe(b: Bot) -> void:
	## Doors shut, breath coming back: then one sees what happens to somebody else.
	var w := b.w
	if not await C.at_home(b):
		return
	b.check(not w.is_set("seen_t102") and not w.flags.has("cut"), "no scene while the doors are open")
	if not await P.seal(b):
		return
	b.halt()
	b.check(await _until_frame(b, func() -> bool: return w.flags.has("cut"), 3600), "in safety the picture wanders off")
	var hp := w.player.hp
	var at := w.player.pos
	b.o.use = true               # holding the key makes it go faster
	var t0 := w.time
	var n := 0
	while w.flags.has("cut") and n < 3000:
		n += 0 if _talking(b) else 1
		await b.framed
	b.o.use = false
	b.check(not w.flags.has("cut"), "it ends")
	b.check(w.time - t0 > n / 60.0 * 1.5, "and can be hurried along", "%.1f s in %.1f s" % [w.time - t0, n / 60.0])
	b.check(w.player.hp == hp and w.player.pos.distance_to(at) < 1.0, "the player was safe the whole time")
	b.check(w.is_set("seen_t102"), "it counts as seen")
	b.check((w.doors.t102 as Door).open, "the door of 102 stands open now")
	await b.wait(12.0)
	b.check(not w.flags.has("cut"), "one scene at a time")


# --------------------------------------------------------------------------
# Locks, the box, the stairs
# --------------------------------------------------------------------------
static func _start_day(b: Bot) -> bool:
	var w := b.w
	await b.wait(0.8)
	if not await b.go(w.anchor("blackboard") + Vector2(0, 18), 12.0) or not await b.tap("roll") or not await b.until(func() -> bool: return w.is_set("rolled"), 25.0):
		return b.fail("roll call")
	if not await b.go(w.anchor("seat_player"), 14.0) or not await b.tap("breakfast"):
		return b.fail("breakfast")
	await b.wait(1.0)
	return true


static func _pin(b: Bot, hit: bool) -> void:
	## Waits until the needle is well inside the notch, or well outside, and presses the key.
	var w := b.w
	var gone := w.time + 8.0
	while w.flags.has("lock") and w.time < gone:
		var k: Dictionary = w.flags.lock
		var off := absf(wrapf(float(k.at) + float(k.speed) * Tune.DT - float(k.gap), -0.5, 0.5))
		if (hit and off < 0.03) or (not hit and off > 0.3):
			b.o.use_hit = true
			await C.ticks(b, 3)
			return
		await b.ticked


static func lockers(b: Bot) -> void:
	## A pick is bent from scrap, breaks after three misses, and opens a locker for whoever has the eye.
	if not await _start_day(b):
		return
	var w := b.w
	for id: String in ["base_shelf", "base_cab", "rack"]:
		if not await P.search(b, id):
			return
	b.check(Items.why_not(w, "pick") == "", "there is scrap for a pick", str(P._bag(w)))
	if not await b.choose("make:pick"):
		return
	await b.until(func() -> bool: return w.player.busy == "" and Items.have(w, "pick") > 0, 6.0)
	var n := Items.at_hand(w, "pick")
	b.check(n >= 2, "one piece makes more than one", str(n))
	var near := ""
	for id: String in Items.spots(w):
		if Items.lock_of(w, id) > 0 and (near == "" or Items.spot_at(id).distance_to(w.player.pos) < Items.spot_at(near).distance_to(w.player.pos)):
			near = id
	b.say("nearest locker %s, %d pins" % [near, Items.lock_of(w, near)])
	# round by the south gate, as the plan gear_up goes: the short way leads through the crowd on the field
	if not await b.travel((w.doors.gate_s as Door)._mid + Vector2(0, -18), 9.0, 90.0) or not await b.travel(w.anchor("shower_in") + Vector2(-14, 0), 16.0, 260.0) or not await b.travel(w.campus.open_near(Items.spot_at(near) + Vector2(0, 14), 6.0), 11.0, 200.0):
		b.fail("did not get to the lockers alive")
		return
	await b.stand_off()
	if not await b.go(w.campus.open_near(Items.spot_at(near) + Vector2(0, 14), 6.0), 11.0) or not await b.tap("s_" + near, 1.0) or not w.flags.has("lock"):
		b.fail("the locker did not take the pick")
		return
	b.o.move = Vector2.DOWN
	await C.ticks(b, 12)
	b.check(not w.flags.has("lock"), "stepping back leaves the lock alone")
	b.halt()
	for i in 3:
		if not w.flags.has("lock"):
			await b.stand_off()
			if not await b.go(w.campus.open_near(Items.spot_at(near) + Vector2(0, 14), 6.0), 11.0) or not await b.tap("s_" + near, 1.0):
				b.fail("could not start again")
				return
		await _pin(b, false)
	b.check(Items.at_hand(w, "pick") == n - 1, "three misses break one pick", "%d of %d" % [Items.at_hand(w, "pick"), n])
	b.check(not w.is_set("searched_" + near), "and the locker is still shut")
	var had := Items.used(w)
	await b.stand_off()
	if not await P.search(b, near):
		return
	b.check(w.is_set("picked_" + near) and w.is_set("searched_" + near), "a steady hand opens it")
	b.say("inside: %s (bag %d, was %d)" % [P._bag(w), Items.used(w), had])


static func _have(w: World) -> Dictionary:
	var out := {}
	for kind: String in ["cloth", "tape", "wood", "scrap", "plate"]:
		out[kind] = Items.at_hand(w, kind)
	return out


static func stash_box(b: Bot) -> void:
	## Everything loose goes into the box with one key; it is there for making things, and comes out again.
	if not await _start_day(b):
		return
	var w := b.w
	for id: String in ["base_shelf", "base_cab"]:
		if not await P.search(b, id):
			return
	var had := _have(w)
	var used := Items.used(w)
	if not await b.go(w.anchor("stash") + Vector2(0, 16), 10.0) or not await b.tap("stash", 0.6):
		b.fail("no box")
		return
	await b.wait(0.3)
	b.check(Items.used(w) < used, "one press empties the bag of loose things", "%d, was %d" % [Items.used(w), used])
	b.check(_have(w) == had and had.values().max() > 0, "all of it still counts for making things", "%s / %s" % [_have(w), had])
	var box := Items.stashed(w)
	b.check(not box.is_empty(), "the box holds them", str(box))
	var state := await C.quick_save(b)
	if not await C.load_slot(b, "quick"):
		return
	w = b.w
	C.same(b, state, w.to_dict(), "saving keeps the box", true)
	await b.wait(0.3)
	var kind: String = box.keys()[0]
	if not await b.choose("unstash:" + kind):
		return
	b.check(int(Items.stashed(w).get(kind, 0)) < int(box[kind]) and P._bag(w).has(kind) and _have(w) == had, "a click on the bag page takes it out again", "%s -> %s" % [box, Items.stashed(w)])


static func stairs(b: Bot) -> void:
	## Up to the second floor of the teaching building, a look out of the window, and down again.
	if not await _start_day(b):
		return
	var w := b.w
	var st: Dictionary = w.campus.stairs[0]
	if not await b.travel((st.a_out as Vector2) + Vector2(0, 14), 10.0, 200.0):
		return
	var hops := 0
	for way: Array in [["a", "b_out"], ["b", "a_out"]]:
		b.o.move = Vector2.UP
		var ok := await b.until(func() -> bool:
			b.o.move = Vector2.UP
			return w.player.pos.distance_to(st[way[1]]) < 40.0, 6.0)
		b.halt()
		b.check(ok, "the stairs lead %s" % ("up" if way[0] == "a" else "down"), "%s, wanted %s" % [w.player.pos / 16.0, st[way[1]] / 16.0])
		if not ok:
			return
		hops += 1
		await C.frames(b, 50)
		b.check((b.main.view.to_screen(w.player.pos) as Vector2).distance_to(b.main.get_viewport().get_visible_rect().size / 2.0) < 330.0, "the picture came along")
		if way[0] == "a":
			var at := w.player.pos
			for i in 3:                # the key again, and again
				b.o.move = Vector2.UP
				await C.ticks(b, 25)
				b.halt()
				await C.ticks(b, 8)
			b.check(w.player.pos.distance_to(at) < 40.0, "going straight on does not lead back down", "%s from %s" % [w.player.pos / 16.0, at / 16.0])
			var look: Dictionary = {}
			for q: Dictionary in w.campus.looks:
				if w.nav.reaches(w.nav.walk, w.player.pos, w.campus.open_near((q.pos as Vector2) + Vector2(0, 8), 6.0)) and (look.is_empty() or (q.pos as Vector2).distance_to(w.player.pos) < (look.pos as Vector2).distance_to(w.player.pos)):
					look = q
			if not look.is_empty() and await b.travel(w.campus.open_near((look.pos as Vector2) + Vector2(0, 8), 6.0), 9.0, 60.0) and await b.tap("look_" + String(look.id), 0.8):
				b.check(w.flags.has("look"), "a window can be looked out of", String(look.id))
				await C.frames(b, 60)
				b.o.move = Vector2.DOWN
				await C.ticks(b, 10)
				b.halt()
				b.check(not w.flags.has("look"), "and left by walking")
			if not await b.travel((st.b_out as Vector2) + Vector2(0, 14), 10.0, 60.0):
				return
	b.check(hops == 2, "up and down again")


# --------------------------------------------------------------------------
# The second evening and the third morning
# --------------------------------------------------------------------------
static func doze(b: Bot) -> void:
	## Whoever has nothing left to do can lie down until dusk.
	if not await _start_day(b) or not await P.seal(b):
		return
	var w := b.w
	var c0 := w.clock
	var t0 := w.time
	b.check(await P.wait_for_dark(b), "lying down leads into the evening", b.failed)
	b.check(w.time - t0 < 200.0, "without sitting there for ten minutes", "%.0f s for %.0f minutes" % [w.time - t0, w.clock - c0])
	b.check(w.phase == "night" and w.day == 2, "the second night begins", "%s, day %d" % [w.phase, w.day])


static func night_two(b: Bot) -> void:
	## From dusk on: they come for the classroom, and in the morning one is still there.
	var w := b.w
	b.check(w.day == 2 and w.clock >= Days.DUSK and w.phase == "dawn", "starts at dusk", "%s %.0f" % [w.phase, w.clock])
	if not await P.seal(b):
		return
	b.check(await b.until(func() -> bool: return w.phase == "night", 60.0), "it gets dark")
	var ok := await P.keep_watch(b)
	b.check(ok and w.day == 3 and w.phase == "dawn", "the night can be held", "%s day %d %s" % [w.phase, w.day, b.failed])
	b.check(w.player.hp > 0, "alive", "hp %d" % w.player.hp)


static func third_morning(b: Bot) -> void:
	## The story takes stock, and the player may stay.
	var w := b.w
	b.check(w.day == 3 and w.phase == "dawn", "starts on the third morning", "%s day %d" % [w.phase, w.day])
	await b.wait(0.8)
	if not await b.go(w.anchor("blackboard") + Vector2(0, 18), 12.0) or not await b.tap("roll"):
		b.fail("roll call")
		return
	b.check(await b.until(func() -> bool: return b.main.hud.panel_name == "recap" or b.main.menu.is_open(), 40.0) or b.main.hud.panel_name == "recap", "the page with what became of everybody opens", b.main.hud.panel_name)
	b.check(w.is_set("goal_done"), "the goal is reached")


static func down_later(b: Bot) -> void:
	## Going down on the second night offers dusk and the morning before it.
	var w := b.w
	if not await b.until(func() -> bool: return b.w.phase == "night", 60.0):
		b.fail("no night")
		return
	if not await b.travel((w.doors.gate as Door)._mid + Vector2(-40, 0), 24.0, 90.0):
		b.failed = ""
	var limit := w.time + 200.0
	while w.player.hp > 0 and w.time < limit:
		b.halt()
		await b.ticked
	b.check(w.player.hp == 0, "went down", "hp %d" % w.player.hp)
	b.check(await _until_frame(b, func() -> bool: return b.main.menu.page_name == "down", 600), "the page after falling opened by itself", b.main.menu.page_name)
	var page: Node = b.page()
	b.check(page != null and not page.find("load:crisis").is_empty() and not page.find("load:dawn").is_empty(), "both evenings and mornings are offered")
	if not await b.click("load:dawn"):
		return
	await C.frames(b, 3)
	b.w = b.main.world
	b.failed = ""
	b.check(b.w.day == 2 and b.w.phase == "dawn" and b.w.player.hp > 0, "back in the morning, with the whole day ahead", "%s day %d" % [b.w.phase, b.w.day])


# --------------------------------------------------------------------------
# The evening before
# --------------------------------------------------------------------------
static func _stroll(b: Bot, goal: Vector2, near := 12.0, limit := 200.0) -> bool:
	## Through the dormitory, storeys included, running.
	var w := b.w
	var end := w.time + limit
	while w.player.pos.distance_to(goal) > near and b.w == w:
		if w.time > end:
			b.halt()
			return false
		var from := w.campus.region_of(w.player.pos)
		var to := w.campus.region_of(goal)
		b.o.run = true
		b.o.move = b.quant(b._heading(w.player.pos, goal if from == to else w.campus.way(from, to), w.nav.walk))
		await b._open_ahead()
		await b.framed
	b.halt()
	return true


static func evening(b: Bot) -> void:
	## From the bed to the copier, through the night, to the festival, with the keys of a player.
	var w := b.w
	b.check(w.phase == "eve", "it begins in the dormitory", w.phase)
	await b.wait(2.0)
	b.check(await _stroll(b, Eve.COPIER + Vector2(0, 20)), "down to the copy room", str(w.player.pos / 16.0))
	b.check(await b.tap("eve_book") and int(Eve.state(w).step) == Eve.BACK, "the roll book is found there")
	b.tap_key("map")
	await C.frames(b, 20)
	b.check(b.main.hud.panel_name == "map", "the map opens in the dormitory")
	b.tap_key("map")
	await C.frames(b, 30)
	b.tap_key("quick_save")
	await b.wait(0.6)
	var kept: Variant = Saves.read("quick").get("world")
	b.check(kept is World and (kept as World).phase == "eve", "F5 keeps the evening")
	b.check(await _stroll(b, Vector2(101.4, 206.6) * 16.0) and Eve.state(w).signs.size() >= 1, "the net club is around the corner", str(Eve.state(w).signs))
	b.check(await _stroll(b, Eve.BED + Vector2(0, -22)), "back upstairs", str(w.player.pos / 16.0))
	b.check((w.mates.yang as Mate).pos.distance_to(w.player.pos) < 160.0, "the friend came along")
	b.check(await b.press_long("eve_bed"), "to bed")
	b.check(await b.until(func() -> bool: return int(Eve.state(w).step) == Eve.AWAKE, 60.0), "awake in the middle of the night")
	await b.wait(2.0)
	b.check(await _stroll(b, Eve.BED + Vector2(0, -22)) and await b.press_long("eve_bed"), "to bed again")
	b.check(await b.until(func() -> bool: return int(Eve.state(w).step) == Eve.MORNING, 60.0), "morning")
	await b.wait(1.0)
	b.check(await _stroll(b, Vector2(265.6, 115.0) * 16.0), "out of the building", str(w.player.pos / 16.0))
	await _stroll(b, Vector2(206.0, 99.0) * 16.0, 8.0, 90.0)
	for i in 240:
		if b.main.world != w:
			break
		await b.framed
	await C.frames(b, 10)
	var day: World = b.main.world
	b.check(day != w and day.phase == "day" and not (day.flags.signs as Dictionary).is_empty(), "then it is the afternoon of the festival", "%s %s" % [day.phase, day.flags.get("signs", {})])
	await b.wait(1.5)
	b._path_t = 0.0                  # a new world counts its seconds from the beginning
	b._dodge_until = 0.0
	var q := b.w.passer("f_huang")
	b.check(q != null and await b.go(q.pos, 23.0, true) and await b.tap("p_f_huang"), "a friend from the dormitory is there and talks")


# --------------------------------------------------------------------------
# The clubs and the sports day
# --------------------------------------------------------------------------
static func sports_day(b: Bot) -> void:
	## Over to the big field, a place in the relay, half a lap on one's own feet, and what is left of it in the evening.
	var w := b.w
	await b.wait(1.0)
	b.check(await b.go(Sports.who(w, "cap").pos + Vector2(0, 14), 14.0, true, false, 90.0), "over to the field", str(w.player.pos / 16.0))
	var yes := await b.reply("p_sp_cap", "sport:yes")
	await C.ticks(b, 3)
	b.check(yes and Story.goal(w) == "race_wait", "asked, and said yes", Story.goal(w))
	b.check(await b.go(Sports.lap(0.0, 11.6), 9.0), "in position on the track")
	await C.frames(b, 20)
	b.check(await b.until(func() -> bool: return Story.goal(w) != "race_wait", 60.0) and Story.goal(w) == "race_run", "the baton comes", Story.goal(w))
	b.tap_key("quick_save")
	var p := w.player
	var t0 := w.time
	while Story.goal(w) == "race_run" and w.time < t0 + 35.0:
		var u := Sports.along(p.pos).x
		b.o.move = b.quant((Sports.lap(minf(0.497, (u if u < 0.8 else 0.0) + 0.025), 11.6) - p.pos).normalized())
		b.o.run = p.stamina > 4.0
		await b.framed
	b.halt()
	b.check(int(w.flags.sport.teams[0].leg) == 3, "handed over to number seven", "%.1f s, breath %.0f" % [w.time - t0, p.stamina])
	b.check(await b.until(func() -> bool: return w.flags.has("ran"), 30.0), "the race ends", "place %s" % str(w.flags.get("ran", "-")))
	b.check(p.stamina_max > Tune.STAMINA and w.noted("ran_won") != w.noted("ran_lost"), "with warm legs, and a line in the book", "%.0f" % p.stamina_max)
	b.check(await b.go(Sports.who(w, "cap").pos + Vector2(0, 14), 14.0) and await b.tap("p_sp_cap"), "the captain says thank you")
	b.tap_key("tasks")
	await C.frames(b, 30)
	b.check(b.main.hud.panel_name == "tasks", "it is on the list as done")
	b.tap_key("tasks")
	await C.frames(b, 20)
	if not await C.load_slot(b, "quick"):
		return
	w = b.w
	b.check(Story.goal(w) == "race_run" and not w.flags.has("ran"), "loading in the middle of the race puts one back on the track", Story.goal(w))
	b.o.move = Vector2.UP
	b.o.run = true
	b.check(await b.until(func() -> bool: return Story.goal(w) != "race_run", 45.0), "who walks off is not held to it", Story.goal(w))
	b.halt()
	b.check(not w.flags.has("ran") and w.player.air_max() == Tune.STAMINA, "and has nothing from it")
	await P.afternoon(b, "a", ["clear"])
	b.check(b.failed == "" and w.is_set("did_clear"), "there is still time for the festival", b.failed)


static func club_row(b: Bot) -> void:
	## From stall to stall in the afternoon, two old friends brought together, and after dark one thing out of what the clubs left.
	var w := b.w
	await b.wait(1.0)
	b.check(await b.go(Clubs.person(w, "dance").pos + Vector2(0, 20), 12.0, true) and await b.tap("p_c_dance"), "the dancers in the courtyard")
	await C.frames(b, 90)
	b.check(await b.go(Clubs.person(w, "magic").pos + Vector2(0, 18), 12.0, true, false, 120.0) and await b.tap("p_c_magic"), "the magician on the avenue")
	await C.frames(b, 90)
	b.check(w.noted("club_dance") and w.noted("club_magic"), "both are in the book")
	b.check(await b.go(Clubs.person(w, "go").pos + Vector2(-8, 18), 10.0, true) and await b.tap("p_c_go"), "the go club")
	await C.frames(b, 90)
	b.check(await b.go(Clubs.person(w, "chess").pos + Vector2(8, 18), 10.0) and await b.reply("p_c_chess", "chess:tell"), "the chess club")
	await C.ticks(b, 3)
	b.check(w.flags.get("chess", "") == "both", "promised to pass it on", str(w.flags.get("chess", "")))
	b.check(await b.go(Clubs.person(w, "go").pos + Vector2(-8, 18), 10.0) and await b.tap("p_c_go"), "back to the first")
	await C.frames(b, 240)
	b.check(w.noted("chess_peace"), "and they are friends again")
	if not await P.afternoon(b, "a", ["clear"]):
		return
	var th: Thing = null
	if not await b.go(Clubs._place("dance") + Vector2(0, 30), 14.0, true):
		return
	b.check(await b.until(func() -> bool: return w.phase == "night", 200.0), "the light goes out")
	for t: Thing in w.things.values():
		if t.kind == "boom":
			th = t
	b.check(th != null and await b.fetch(th.id) and th.id in w.player.bag, "what the dancers left goes into the bag", "%s, hp %d" % [str(w.player.bag), w.player.hp])
	b.aim_at(w.player.pos + Vector2(90, 30))
	b.o.throw = true
	await b.wait(1.5)
	b.check(w.noted("used_boom"), "thrown, and it plays", str(w.player.bag))
	b.check(await b.travel(w.anchor("base_center"), 60.0, 60.0) and w.player.hp > 0, "and the way to the classroom is free enough", "hp %d" % w.player.hp)


static func _climb(b: Bot, up: bool) -> bool:
	## The stairs of the building of the electrical engineers.
	var w := b.w
	var st: Dictionary = w.campus.stairs.filter(func(q: Dictionary) -> bool: return q.id == "ee_a")[0]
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


static func info_club(b: Bot) -> void:
	## Somebody types behind a locked door. Key, battery, forty-five seconds against the door, and then other schools answer.
	if not await _start_day(b):
		return
	var w := b.w
	var d: Door = w.doors[InfoClub.ROOM]
	b._picking = false
	if not await b.travel((w.doors.gate_s as Door)._mid + Vector2(0, -18), 9.0, 90.0):
		return
	b.check(await b.travel(w.campus.open_near(Vector2(81.0, 115.0) * 16.0), 14.0, 300.0) and await _climb(b, true), "up the stairs of the electrical engineers", "hp %d" % w.player.hp)
	b.check(await b.travel(w.campus.open_near(d._mid + Vector2(0, 18)), 9.0, 60.0), "to the door of the server room", "hp %d" % w.player.hp)
	b.check(w.is_set("net_heard"), "somebody is typing behind it")
	await b.stand_off()
	b.check(await b.tap(InfoClub.ROOM, 6.0) and await b.until(func() -> bool: return InfoClub.state(w) == "met", 3.0), "he answers", "%s, hp %d" % [InfoClub.state(w), w.player.hp])
	await C.frames(b, 200)
	b.check(await _climb(b, false) and await b.travel(w.campus.open_near(InfoClub.DRAWER * 16.0 + Vector2(0, 8)), 10.0, 200.0) and await b.tap("net_drawer"), "the key is in the drawer of the stall", "hp %d" % w.player.hp)
	var bat: Thing = w.things.get("battery_net")
	b.check(bat != null and await b.travel(w.campus.open_near(bat.pos), 12.0, 200.0) and await b.tap("battery_net") and "battery_net" in w.player.bag, "the battery stands in the laboratory", "%s, hp %d" % [str(w.player.bag), w.player.hp])
	b.check(await _climb(b, true) and await b.travel(w.campus.open_near(d._mid + Vector2(0, 18)), 9.0, 60.0), "up again", "hp %d" % w.player.hp)
	await b.stand_off()
	b.check(await b.tap(InfoClub.ROOM, 6.0) and await b.until(func() -> bool: return d.open, 3.0), "the key fits")
	b.check(await b.travel(d._mid + Vector2(0, -20), 7.0, 20.0), "inside")
	if d.open:
		await b.tap(InfoClub.ROOM, 2.0)
	b.check(await b.until(func() -> bool: return not d.open, 3.0), "and shut again")
	await b.stand_off()
	b.check(await b.travel(InfoClub.him(w).pos + Vector2(18, 10), 14.0, 20.0) and await b.reply("p_n_head", "net:power") and await b.until(func() -> bool: return InfoClub.state(w) == "run", 2.0), "power for the machines", "%s, hp %d" % [InfoClub.state(w), w.player.hp])
	await C.frames(b, 60)
	var near := await b.go(d._mid + Vector2(0, -13), 7.0)
	if d.open:                              # going up to a door opens it
		await b.tap(InfoClub.ROOM, 2.0)
		await b.until(func() -> bool: return not d.open, 2.0)
	b.check(near and await b.hold(InfoClub.ROOM), "leaning on the door", w.player.brace)
	b.check(await b.until(func() -> bool: return InfoClub.state(w) != "run", 70.0) and InfoClub.done(w), "until the line stands", "door %.0f, hp %d" % [d.hp, w.player.hp])
	b.o.use = false
	await C.frames(b, 300)
	b.check(w.noted("net_done"), "and it is in the book")


static func info_call(b: Bot) -> void:
	## The evening after: one building of the player's choice rings, and part of the pack turns round.
	var w := b.w
	w.flags.net = "done"          # how one gets there is what the case info_club shows
	b.check(await b.until(func() -> bool: return w.phase == "night", 120.0), "it gets dark")
	if not await P.seal(b):
		return
	b.check(await b.until(func() -> bool: return int(w.flags.get("wave_n", 0)) >= 1, 90.0), "the first pack is on its way")
	await b.wait(16.0)
	var n := w.sick.filter(func(s: Sick) -> bool: return s.group == "wave").size()
	b.check(await b.choose("call:union"), "the board offers the buildings at night")
	b.check(w.flags.get("net_call", "") == "union" and w.noted("net_call_%d" % w.day), "the student centre rings")
	var left := w.sick.filter(func(s: Sick) -> bool: return s.group == "wave").size()
	b.check(left < n, "part of the pack turns round", "%d of %d left" % [left, n])


static func fan_book(b: Bot) -> void:
	## Rule number one, rule number four, and what is left of the other eight.
	if not await P.afternoon(b, "b", []):
		return
	var w := b.w
	if not await b.until(func() -> bool: return w.is_set("strange") or w.flags.has("cut"), 90.0):
		b.fail("the afternoon did not end")
		return
	b.halt()
	b.check(await _until_frame(b, func() -> bool: return w.phase == "siren", 6000), "it starts")
	b.check(w.flags.get("fan", "") == "call", "somebody is looking for company", w.flags.get("fan", ""))
	b.check(await b.until(func() -> bool: return w.flags.get("fan", "") == "dead", 26.0), "and does not get far", "hp %d" % w.player.hp)
	b.check(w.noted("fan_dead") or w.noted("fan_heard"), "the player was there", "seen" if w.noted("fan_dead") else "heard")
	var th: Thing = w.things.get("notes")
	b.check(th != null and await b.travel(w.campus.open_near(th.pos), 12.0, 40.0) and await b.tap("notes", 6.0), "the notebook is picked up", "hp %d" % w.player.hp)
	b.check(await _until_frame(b, func() -> bool: return w.is_set("rules"), 60) and w.noted("fan_book"), "ten rules")


static func _bring(b: Bot, q: Passer, goal: Vector2, limit: float) -> bool:
	## Home with somebody behind: turn round for whoever is after them, and do not run away from them.
	var w := b.w
	var end := w.time + limit
	b._path = PackedVector2Array()
	while w.player.pos.distance_to(goal) > 12.0:
		if w.time > end or w.player.hp <= 0:
			b.halt()
			return false
		var foe: Sick = null
		for s in w.sick:
			if s.tgt == q.id and s.mode in ["chase", "windup", "lunge"] and s.pos.distance_to(q.pos) < 90.0 and (foe == null or s.pos.distance_to(q.pos) < foe.pos.distance_to(q.pos)):
				foe = s
		b.escort_step()
		if foe != null and b.threats(110.0).size() <= 2 and foe.pos.distance_to(w.player.pos) < 64.0:      # against more than two one keeps going
			b.o.sneak = false
			b.o.run = false
			b.o.move = b.quant(b._heading(w.player.pos, foe.pos, w.nav.walk))
			if foe.pos.distance_to(w.player.pos) < 27.0 and w.player.shove_t <= 0.0 and w.player.swing_t <= 0.0:
				b.hit(foe.pos)
		elif q.pos.distance_to(w.player.pos) > 70.0 and b.threats(60.0).is_empty():
			b.o.move = Vector2.ZERO
		else:
			b.o.move = b.quant(b._heading(w.player.pos, goal, w.nav.walk))
		await b._open_ahead()
		await b.ticked
	b.halt()
	return true


static func bring_back(b: Bot) -> void:
	## One of the five sits in the gym. He comes along, and at night the front door is his.
	if not await _start_day(b):
		return
	var w := b.w
	var q := w.passer("pal_huang")
	b.check(q != null and Pals.state(w, "huang") == "", "somebody is hiding in the gym")
	b._picking = false
	if not await b.travel((w.doors.gate_s as Door)._mid + Vector2(0, -18), 9.0, 90.0):
		return
	var d: Door = w.doors.fitness
	b.check(await b.travel(w.campus.open_near(d._mid + Vector2(-22, 0)), 9.0, 400.0), "into the gym", "hp %d" % w.player.hp)
	if d.open:
		await b.tap("fitness", 2.0)
	await b.stand_off()
	b.check(await b.go(w.campus.open_near(q.pos + Vector2(16, 8)), 10.0), "to him", "hp %d" % w.player.hp)
	for _i in 4:                # with one of them standing about in the hall he only holds his breath
		if await b.until(func() -> bool: return Story.quiet(w), 5.0) or not b.alive():
			break
		var close := b.threats(160.0)
		if close.is_empty():
			continue
		b.say("in the way: %s %s, %.0f px" % [close[0].id, close[0].mode, close[0].pos.distance_to(w.player.pos)])
		await b.go(close[0].pos, 34.0)
		await b.stand_off(20.0)
	await b.go(w.campus.open_near(q.pos + Vector2(16, 8)), 10.0)
	b.check(Story.quiet(w) and await b.reply("p_pal_huang", "pal:huang") and await b.until(func() -> bool: return Pals.state(w, "huang") == "come", 3.0), "he comes along", Pals.state(w, "huang"))
	await C.frames(b, 60)
	b.check(await _bring(b, q, (w.doors.gate_s as Door)._mid + Vector2(0, 18), 400.0), "back to the south gate", "hp %d, he is %.0f px away, %s" % [w.player.hp, q.pos.distance_to(w.player.pos), Pals.state(w, "huang")])
	b.check(await _bring(b, q, w.anchor("seat_player") + Vector2(0, 14), 160.0), "and to the classroom")
	b.check(await b.until(func() -> bool: return Pals.at_home(w, "huang"), 25.0), "with him", "%s, hp %d" % [Pals.state(w, "huang"), w.player.hp])
	b.check(w.noted("pal_huang"), "it is in the book")
