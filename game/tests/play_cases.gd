extends RefCounted
## The acceptance table of the brief, one case at a time, played through the running program
## with key and mouse events (see play_keys.gd). Nothing here writes to the world: a case
## that needs a night starts from the save an earlier played run left behind (--load).

const P := preload("res://tests/sim_plans.gd")


# --------------------------------------------------------------------------
# Tools
# --------------------------------------------------------------------------
static func frames(b: Bot, n: int) -> void:
	for _i in n:
		await b.framed


static func ticks(b: Bot, n: int) -> void:
	## Goes on with whatever keys are down, unlike wait(), which lets go of the walking keys.
	for _i in n:
		await b.ticked


static func quick_save(b: Bot) -> Dictionary:
	## Presses the key and returns the world exactly as it was when the snapshot was taken.
	b.tap_key("quick_save")
	var state := {}
	for _i in 240:
		await b.framed
		for e: Dictionary in b.main.recent:
			if e.e == "save":
				state = b.main.world.to_dict()
			elif e.e == "saved":
				b.check(e.why == "", "saved without an error", str(e))
				return state
	b.check(false, "the game reported a finished save")
	return state


static func menu(b: Bot, path: Array) -> bool:
	## Opens the pause menu with its key and clicks through it.
	b.tap_key("pause")
	for _i in 60:
		await b.framed
		if b.main.menu.is_open():
			break
	for id: String in path:
		if not await b.click(id):
			return false
	return true


static func load_slot(b: Bot, slot: String) -> bool:
	var was: World = b.main.world
	if not await menu(b, ["load", "load:" + slot]):
		return false
	for _i in 60:
		if b.main.world != was:
			b.w = b.main.world
			return true
		await b.framed
	return b.fail("nothing was loaded")


static func same(b: Bot, want: Dictionary, got: Dictionary, what: String, loose := false) -> void:
	## loose: the program has already run a frame or two since the load.
	var out: Array[String] = []
	_compare(want, got, "", out, 6.0 if loose else 0.0)      # people who run get that far in a few frames
	b.check(out.is_empty(), what, "; ".join(out.slice(0, 5)))


static func _compare(a: Variant, c: Variant, at: String, out: Array[String], slack: float) -> void:
	if a is Dictionary and c is Dictionary:
		for k: Variant in a:
			if slack > 0.0 and (str(k).begins_with("_") or str(k) in ["tick", "time", "phase_t", "slow_t", "rng", "spots", "waves", "wait", "beat", "mem", "heat", "stride", "walked", "t", "face", "vel", "goal", "pending", "fear"]):
				continue
			if not c.has(k):
				out.append(at + "/" + str(k) + " is missing")
			else:
				_compare(a[k], c[k], at + "/" + str(k), out, slack)
	elif a is Array and c is Array:
		if a.size() != c.size():
			out.append("%s has %d, not %d" % [at, c.size(), a.size()])
			return
		for i in a.size():
			_compare(a[i], c[i], "%s[%d]" % [at, i], out, slack)
	elif (a is float or a is int) and (c is float or c is int):
		if absf(float(a) - float(c)) > slack * (2.0 if at.begins_with("/crowd") else 1.0):      # saved a few frames apart, and they run
			out.append("%s %s -> %s" % [at, a, c])
	elif slack > 0.0 and at.begins_with("/crowd") and ((at.ends_with("/gone") and c == true) or at.ends_with("/mode")):
		pass                 # one of three hundred was a step from the edge of the map, another has begun to stare
	elif a != c:
		out.append("%s %s -> %s" % [at, a, c])


static func count(w: World) -> Array:
	var kinds := {}
	for th: Thing in w.things.values():
		kinds[th.kind] = int(kinds.get(th.kind, 0)) + 1
	return [w.mates.size(), w.sick.size(), w.things.size(), kinds]


static func use_away(b: Bot) -> void:
	b.o.use = false
	b.halt()
	await frames(b, 3)


# --------------------------------------------------------------------------
# Saving
# --------------------------------------------------------------------------
static func save_push(b: Bot) -> void:
	## Both hands on the speaker.
	var w := b.w
	await b.wait(0.6)
	if not await b.go(w.speaker().pos, 20.0) or not await b.hold("speaker"):
		b.fail("could not take the speaker")
		return
	b.o.use = not b.o.toggle_grab
	b.o.move = Vector2.LEFT
	await ticks(b, 70)
	var state := await quick_save(b)
	b.check(state.player.grab == "speaker", "saved while pushing the speaker", str(state.player.grab))
	await ticks(b, 90)
	var on: float = w.speaker().pos.x
	await use_away(b)
	same(b, state, Saves.read("quick").world.to_dict(), "the file holds exactly that moment")
	if not await load_slot(b, "quick"):
		return
	same(b, state, b.w.to_dict(), "after loading everything is back where it was", true)
	b.check(b.w.speaker().pos.x > on + 20.0, "the speaker went back to where it was saved", "%.0f, had reached %.0f" % [b.w.speaker().pos.x, on])
	b.check(b.w.clock - float(state.clock) < 0.2, "the clock did not jump", "%s -> %s" % [state.clock, b.w.clock])
	await P.afternoon(b, "a", ["clear"])
	b.check(b.failed == "" and b.w.is_set("did_clear"), "the loaded afternoon can be played on", b.failed)


static func save_cart(b: Bot) -> void:
	## 大西瓜 on the cart, on the way home. Starts from the siren of a played run.
	var w := b.w
	if not await b.until(func() -> bool: return b.w.phase == "night", 45.0):
		b.fail("no blackout")
		return
	await b.wait(17.0)         # the way in from the gate is no place to be in the first moments
	await b.press("remote")
	if not await P.fetch_cart_to_clinic(b, "canopy") or not await P.board(b):
		return
	if not await b.haul(Vector2(58.0, 11.6) * 16.0, 20.0):
		return
	b.o.use = not b.o.toggle_grab
	b.o.move = Vector2.LEFT
	await ticks(b, 20)
	var state := await quick_save(b)
	b.check(state.player.grab == "cart" and state.things.cart.rider == "man", "saved while pushing her on the cart", "%s, %s" % [state.player.grab, state.things.cart.rider])
	await ticks(b, 60)
	await use_away(b)
	var n := count(w)
	same(b, state, Saves.read("quick").world.to_dict(), "the file holds exactly that moment")
	for i in 2:          # loading twice must not add anything either
		if not await load_slot(b, "quick"):
			return
		b.check(count(b.w) == n, "same people and things after load %d" % (i + 1), "%s / %s" % [count(b.w), n])
		b.check(b.w.cart().rider == "man" and b.w.mates.man.mode == "ride", "she still sits on the cart after load %d" % (i + 1))
	same(b, state, b.w.to_dict(), "after loading everything is back where it was", true)
	if await P.home_with_cart(b):
		b.check(b.w.campus.in_zone(b.w.mates.man.pos, "base"), "and she can still be brought home")


static func save_song(b: Bot) -> void:
	## The song is cut off half way, then saved.
	if not await b.until(func() -> bool: return b.w.phase == "night", 45.0):
		b.fail("no blackout")
		return
	var full: float = b.w.battery_at("speaker").charge
	await b.press("remote")
	await b.wait(8.0)
	await b.press("remote")
	var sp := b.w.speaker()
	var left: float = b.w.battery_at("speaker").charge
	b.check(not sp.playing and sp.song > 6.0 and full - left > 6.0, "stopping keeps the place in the song and the rest of the charge", "song %.1f, charge %.1f of %.1f" % [sp.song, left, full])
	await b.wait(1.0)
	var state := await quick_save(b)
	await b.press("remote")
	await b.wait(3.0)
	await b.press("remote")
	if not await load_slot(b, "quick"):
		return
	sp = b.w.speaker()
	b.check(absf(sp.song - float(state.things.speaker.song)) < 0.05 and absf(b.w.battery_at("speaker").charge - left) < 0.05, "song and charge are those of the save", "song %.2f, charge %.2f" % [sp.song, b.w.battery_at("speaker").charge])
	same(b, state, b.w.to_dict(), "everything else is too, chasers included", true)
	var from := sp.song
	await b.press("remote")
	await b.wait(2.0)
	b.check(sp.playing and sp.song > from + 1.5 and sp.song < from + 3.0, "it goes on from there", "%.1f -> %.1f" % [from, sp.song])


static func save_dawn(b: Bot) -> void:
	## After roll call and breakfast. Starts from the dawn of a played run with everyone home.
	var w := b.w
	b.check(w.phase == "dawn" and w.flags.home_ids.size() >= 2, "starts at dawn, with somebody home to answer", str(w.flags.get("home_ids")))
	await b.wait(1.0)
	if not await b.go(w.anchor("blackboard") + Vector2(0, 18), 12.0) or not await b.tap("roll"):
		b.fail("no roll call")
		return
	await b.until(func() -> bool: return b.w.is_set("rolled"), 25.0)
	if not await b.go(w.anchor("seat_player"), 14.0) or not await b.tap("breakfast"):
		b.fail("no breakfast")
		return
	await b.wait(1.5)
	var n := count(w)
	var top := w.player.stamina_max
	var state := await quick_save(b)
	b.check(w.is_set("has_key") and w.is_set("ate"), "breakfast brought the key")
	for i in 2:
		if not await load_slot(b, "quick"):
			return
		w = b.w
		await b.go(w.anchor("seat_player"), 14.0)
		await b.wait(0.3)
		var again := Reach.list(w).any(func(q: Dictionary) -> bool: return q.id == "breakfast")
		b.check(not again and w.is_set("ate") and is_equal_approx(w.player.stamina_max, top), "breakfast cannot be eaten twice (load %d)" % (i + 1))
		b.check(count(w) == n, "no gift, battery or person was doubled (load %d)" % (i + 1), "%s / %s" % [count(w), n])
	b.check(absf(b.w.clock - float(state.clock)) < 0.5, "the clock did not jump", "%.2f -> %.2f" % [state.clock, b.w.clock])
	# take the crate, save, load: it must not be there a second time
	if not await b.choose("plan:supplies"):
		return
	var side: Door = b.w.doors.coop_n
	if not await b.travel(side._mid + Vector2(0, -15), 7.0):
		return
	for _i in 3:
		if side.latched:
			await b.tap("coop_n")
	if not await b.travel(b.w.anchor("coop_supplies"), 18.0) or not await b.tap("supplies"):
		b.fail("no supplies")
		return
	await quick_save(b)
	if not await load_slot(b, "quick"):
		return
	await b.wait(0.3)
	var there := Reach.list(b.w).any(func(q: Dictionary) -> bool: return q.id == "supplies")
	var crates := 0
	for th: Thing in b.w.things.values():
		crates += 1 if th.kind == "crate" else 0
	b.check(not there and crates == 1, "one crate, and the shelf is empty after loading", "crates %d, offered %s" % [crates, there])
	if await b.travel(b.w.anchor("base_center"), 20.0, 120.0):
		b.check(await b.until(func() -> bool: return b.w.flags.get("plan", "") == "" and b.w.noted("plan_supplies_2"), 10.0), "the plan on the board is done after the load", str(b.w.flags.get("plan", "")))


static func replay_keeps(b: Bot) -> void:
	## A quick replay must not touch the saves of the game before it.
	var before := {}
	for slot: String in ["crisis", "dawn"]:
		before[slot] = FileAccess.get_file_as_string("%s/%s.json" % [Saves.dir, slot]).sha256_text()
	if not await menu(b, ["to_title"]):
		return
	if not await _confirm(b):
		return
	if not await b.click("new"):
		return
	await frames(b, 5)
	b.w = b.main.world
	b.check(b.w.phase == "day" and b.w.time < 1.0, "a new afternoon started from the title page")
	if not await P.afternoon(b, "b", []) or not await b.until(func() -> bool: return b.w.phase == "siren", 90.0):
		b.fail("no siren in the new game")
		return
	await b.wait(1.0)
	for slot: String in before:
		var now := FileAccess.get_file_as_string("%s/last_%s.json" % [Saves.dir, slot]).sha256_text()
		b.check(now == before[slot], "the old %s save is untouched, byte for byte" % slot)
	b.check(Saves.read("crisis").ok and Saves.read("crisis").world.seed_value == b.w.seed_value, "the new game has a crisis save of its own")
	if await load_slot(b, "last_dawn"):
		b.check(b.w.phase == "dawn", "and the old morning can still be opened", b.w.phase)


static func _confirm(b: Bot) -> bool:
	## Leaving asks once more; the question is another spot on the same page.
	for _i in 40:
		var page: Node = b.page()
		if page == null or b.main.menu.page_name == "title":
			return true
		for id: String in ["yes", "sure", "to_title_yes", "go"]:
			var s: Dictionary = page.find(id)
			if not s.is_empty():
				return await b.click(id)
		await b.framed
	return true


# --------------------------------------------------------------------------
# Going down, pausing, keys
# --------------------------------------------------------------------------
static func down_retry(b: Bot) -> void:
	var w := b.w
	if not await b.until(func() -> bool: return b.w.phase == "night", 45.0):
		b.fail("no blackout")
		return
	var at_siren: Dictionary = Saves.read("crisis").world.to_dict()
	# walk into the crowd at the clinic and never defend
	while w.player.hp > 0 and w.time < 400.0:
		var foe: Sick = null
		for s in w.sick:
			if s.delay <= 0.0 and s.group != "street" and (foe == null or s.pos.distance_to(w.player.pos) < foe.pos.distance_to(w.player.pos)):
				foe = s
		if foe == null:          # nobody has come in yet
			await b.ticked
			continue
		b.o.move = b.quant(b._heading(w.player.pos, foe.pos, w.nav.walk))
		b.o.run = true
		await b._open_ahead()
		await b.ticked
	b.halt()
	b.check(w.player.hp == 0, "went down", "hp %d at %.0f s" % [w.player.hp, w.time])
	var steps := 0
	while not b.main.menu.is_open() and steps < 600:
		steps += 1
		await b.framed
	b.check(b.main.menu.page_name == "down", "the page after falling opened by itself", b.main.menu.page_name)
	b.say("fell")
	if not await b.click("load:crisis"):
		return
	await frames(b, 3)
	b.w = b.main.world
	b.failed = ""
	b.check(b.w.player.hp == 3 and b.w.phase == "siren", "back at the siren with full health", "%d, %s" % [b.w.player.hp, b.w.phase])
	same(b, at_siren, b.w.to_dict(), "and with the same preparations", true)
	if not await b.until(func() -> bool: return b.w.phase == "night", 45.0):
		return
	b.check(true, "the night starts again")
	await b.wait(0.5)


static func pause_focus(b: Bot) -> void:
	var w := b.w
	await b.wait(1.0)
	b.o.move = Vector2.LEFT
	await ticks(b, 20)
	b.tap_key("pause")
	await frames(b, 4)
	var t := w.time
	var at := w.player.pos
	b.check(b.main.menu.is_open(), "Esc opens the pause page")
	await frames(b, 90)
	b.check(w.time == t and w.player.pos == at, "nothing moves while paused", "%.2f -> %.2f" % [t, w.time])
	b.o.move = Vector2.ZERO
	b.tap_key("pause")
	await frames(b, 20)
	b.check(not b.main.menu.is_open() and w.time > t, "Esc again goes on")
	b.check(w.player.pos.distance_to(at) < 6.0, "no key from before the pause is still held", "%.1f px" % w.player.pos.distance_to(at))
	# the window loses the focus while a key is down
	b.main.unattended = false
	b.o.move = Vector2.LEFT
	await ticks(b, 10)
	b.main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(b, 5)
	t = w.time
	b.o.move = Vector2.ZERO
	b.check(b.main.menu.is_open(), "switching to another window pauses the game")
	await frames(b, 60)
	b.check(w.time == t, "and it stays paused")
	b.main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await frames(b, 5)
	b.check(b.main.menu.is_open(), "coming back does not start it behind the player's back")
	at = w.player.pos
	if await b.click("resume"):
		await frames(b, 30)
		b.check(w.time > t and w.player.pos.distance_to(at) < 6.0, "resume goes on without a ghost step", "%.1f px" % w.player.pos.distance_to(at))
	b.main.unattended = true


static func rebind(b: Bot) -> void:
	## E and W change places with other keys on the settings page, then the speaker is pushed
	## with the new ones.
	var w := b.w
	var set_node: Node = b.main.get_node("/root/Settings")
	await b.wait(0.6)
	if not await menu(b, ["set", "keys", "use"]):
		return
	await frames(b, 3)
	await b.strike(KEY_X)
	await frames(b, 10)
	b.check(set_node.binds.use == {"key": KEY_X}, "use is now on X", str(set_node.binds.use))
	if not await b.click("shove"):
		return
	await frames(b, 3)
	await b.strike(KEY_E)
	await frames(b, 10)
	b.check(set_node.binds.shove == {"key": KEY_E}, "shoving is on E, the key that was free now", str(set_node.binds.shove))
	b.binds = set_node.binds
	for id: String in ["back", "back", "resume"]:
		if not await b.click(id):
			return
	await frames(b, 5)
	b.check(set_node.label("use") == "X", "prompts name the new key", set_node.label("use"))
	if not await b.go(w.speaker().pos, 20.0) or not await b.hold("speaker"):
		b.fail("X does not take the speaker")
		return
	b.check(w.player.grab == "speaker", "holding X pushes the speaker")
	await use_away(b)
	await b.wait(0.4)
	var n: int = b.pressed_total
	b.tap_key("shove")
	var hit := false
	for _i in 20:
		await b.framed
		hit = hit or w.player.shove_t > 0.0
	b.check(hit, "E shoves", "%d presses" % (b.pressed_total - n))
	set_node.flush()
	var stored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(set_node.path))
	b.check(int(stored.get("keys", {}).get("use", {}).get("key", 0)) == KEY_X, "and it is remembered on disk")
	set_node.reset_keys()
	set_node.flush()


static func hold_toggle(b: Bot) -> void:
	## A tap takes hold as the game ships; the switch on the settings page brings holding back.
	var w := b.w
	var set_node: Node = b.main.get_node("/root/Settings")
	await b.wait(0.6)
	b.check(set_node.on("toggle_grab"), "one tap is the way it ships")
	if not await b.go(w.speaker().pos, 20.0) or not await b.target("speaker"):
		b.fail("not at the speaker")
		return
	for tap: bool in [true, false]:
		if not tap:
			if not await menu(b, ["set", "toggle_grab", "back", "resume"]):
				return
			b.check(not set_node.on("toggle_grab"), "the switch on the settings page is off")
			await frames(b, 5)
			if not await b.go(w.speaker().pos, 20.0) or not await b.target("speaker"):
				b.fail("not at the speaker again")
				return
		b.o.use_hit = true
		b.o.use = not tap
		await ticks(b, 30)
		b.check(w.player.grab == "speaker", "one press takes hold" if tap else "holding the key takes hold", w.player.grab)
		b.o.move = Vector2.LEFT if tap else Vector2.RIGHT
		var from := w.speaker().pos
		await ticks(b, 60)
		b.check(w.speaker().pos.distance_to(from) > 12.0, "it moves without holding the key" if tap else "it moves while the key is down", "%.0f px" % w.speaker().pos.distance_to(from))
		b.o.move = Vector2.ZERO
		if tap:
			b.o.use_hit = true
		b.o.use = false
		await ticks(b, 30)
		b.check(w.player.grab == "", "the next press lets go" if tap else "letting the key go lets go", w.player.grab)
	set_node.put("toggle_grab", true)
	set_node.flush()


# --------------------------------------------------------------------------
# Getting stuck, and getting out of it
# --------------------------------------------------------------------------
static func cart_jam(b: Bot) -> void:
	## The cart is rammed into the door frame of the storeroom and held there.
	var w := b.w
	if not await b.until(func() -> bool: return b.w.phase == "night", 45.0):
		return
	if not await b.go(w.cart().pos - Vector2.from_angle(w.cart().head) * 20.0, 12.0) or not await b.hold("cart"):
		b.fail("no cart")
		return
	var ct := w.cart()
	var jams := 0
	for aim: Vector2 in [Vector2(-1, 1), Vector2(-1, -1), Vector2(-1, 0), Vector2(0, 1), Vector2(1, 1)]:
		b.o.use = not b.o.toggle_grab
		b.o.run = true
		b.o.move = b.quant(aim)
		await ticks(b, 110)
		if w.player._blocked > 0.3:
			jams += 1
		b.check(not _in_wall(w, ct.pos), "nose never enters a wall (%s)" % [aim], "%s" % [ct.pos / 16.0])
	b.o.run = false
	await b.let_go()
	b.say("rammed five ways, blocked %d times, cart at %s" % [jams, ct.pos / 16.0])
	b.check(jams > 0, "it really was held against something")
	var t0 := w.time
	if await b.haul(Vector2(62.0, 21.0) * 16.0, 24.0, 60.0):
		b.check(w.time - t0 < 25.0, "pulled free and out through the door", "%.0f s" % (w.time - t0))


static func _in_wall(w: World, p: Vector2) -> bool:
	return w.campus.open_person[int(p.y / 16.0) * w.campus.w + int(p.x / 16.0)] == 0


static func at_home(b: Bot) -> bool:
	## An afternoon with nothing prepared, and in the classroom in time; everybody else is outside.
	return await P.afternoon(b, "b", []) and await P.until_night(b, b.w.anchor("base_center"))


static func table_wall(b: Bot) -> void:
	## A table against the base door from inside: nobody walks through it, the person outside
	## says so, and it can be taken away again.
	var w := b.w
	if not await at_home(b) or not await P.seal(b):
		return
	var id := ""
	var best := 1e9
	for th: Thing in w.things.values():
		if th.kind == "table" and w.campus.in_zone(th.pos, "base") and th.pos.distance_to((w.doors.base_e as Door)._mid) < best:
			best = th.pos.distance_to((w.doors.base_e as Door)._mid)
			id = th.id
	if id == "":
		b.fail("no table in the base")
		return
	var th: Thing = w.things[id]
	var d: Door = w.doors.base_e
	b.say("%s from %s to the door at %s" % [id, th.pos / 16.0, d._mid / 16.0])
	if absf(th.pos.y - d._mid.y) > 6.0 and not await b.push_table(id, Vector2(th.pos.x, d._mid.y), 30.0, 6.0):
		return
	var limit := w.time + 14.0
	while th.wedge == "" and w.time < limit:
		if w.player.grab != id:
			if not await b.go(b._beside(th), 4.0, false, false, 10.0):
				return
			await b.hold(id)
		b.o.use = not b.o.toggle_grab
		b.o.move = Vector2.RIGHT
		await b.ticked
	await b.let_go()
	b.check(th.wedge == "base_e", "the table is against the door", th.wedge)
	b.check(await b.tap("base_e") == false or not d.open, "the door does not open from inside either")
	var cen: Mate = w.mates.cen
	b.tap_key("call")
	await b.wait(14.0)
	b.check(not d.open, "nobody came through it", "%s@%s" % [cen.mode, w.campus.zone_id(cen.pos)])
	# and take it away again
	for _i in 4:
		if w.player.grab == id:
			break
		if not await b.go(b._beside(th), 4.0, false, false, 10.0):
			return
		await b.hold(id)
	b.o.use = not b.o.toggle_grab
	b.o.move = Vector2.LEFT
	await ticks(b, 60)
	await b.let_go()
	b.check(th.wedge == "", "pulling it back frees the door", th.wedge)
	var opened := d.open         # whoever waited outside may be quicker
	await b.go(d._mid + Vector2(-18, 0), 7.0)
	for _i in 90:
		opened = opened or d.open
		await b.ticked
	if not opened:
		await b.tap("base_e")
		await b.wait(0.5)
	b.check(opened or d.open, "and it opens again")


static func hands(b: Bot) -> void:
	## Pick up, put down, find the things again, and fill the bag until nothing more goes in.
	var w := b.w
	var cans: Array = w.things.values().filter(func(q: Thing) -> bool: return q.kind == "can")
	var n := count(w)
	b.say("%d cans in the school" % cans.size())
	await b.wait(0.5)
	cans.sort_custom(func(x: Thing, y: Thing) -> bool: return x.pos.distance_to(w.player.pos) < y.pos.distance_to(w.player.pos))
	for i in 3:
		if not await b.fetch(cans[i].id):
			return
	b.check(w.player.bag.size() == 3, "three cans go into the bag", str(w.player.bag))
	for i in 3:
		await b.press("drop")
		await b.wait(0.3)
	b.check(w.player.bag.is_empty() and count(w) == n, "all are on the floor again, none lost", str(count(w)))
	for i in 3:
		var can: Thing = cans[i]
		b.check(can.at == "" and not _in_wall(w, can.pos), "can %d lies on open floor" % i, "%s %s" % [can.at, can.pos / 16.0])
		if not await b.fetch(can.id):
			return
	b.check(w.player.bag.size() == 3, "and can be picked up again", str(w.player.bag))
	b.aim_at(w.player.pos + Vector2(80, 0))
	b.o.throw = true
	await b.wait(1.5)
	b.check(w.player.bag.size() == 2 and count(w) == n, "throwing uses up one and it still exists", str(w.player.bag))
	var left: Array = w.things.values().filter(func(q: Thing) -> bool: return q.at == "" and q.kind in ["can", "mop", "bat", "kit", "pad"])
	left.sort_custom(func(x: Thing, y: Thing) -> bool: return x.pos.distance_to(w.player.pos) < y.pos.distance_to(w.player.pos))
	var refused := false
	for th: Thing in left:
		if Items.used(w) < Items.BAG:
			if not await b.fetch(th.id):
				return
		elif not Items.WEAR.has(th.kind) and not refused:
			if not await b.go(th.pos, 14.0):
				return
			await b.tap(th.id)
			refused = true
			b.check(th.at == "" and Items.used(w) == Items.BAG, "a full bag leaves the next thing where it is", "%s, %d carried" % [th.id, Items.used(w)])
	b.check(refused and count(w) == n, "the bag got full and nothing was lost", str(count(w)))


static func _open_bag(b: Bot) -> bool:
	b.tap_key("bag")
	for _i in 60:
		await b.framed
		if b.main.hud.panel_name == "bag" and b.main.hud.panel.t > 0.3:
			return true
	return b.fail("the bag did not open")


static func _shut_bag(b: Bot) -> void:
	b.tap_key("bag")
	for _i in 60:
		await b.framed
		if not b.main.hud.blocks_game():
			return
	b.fail("the bag did not close")


static func bag_page(b: Bot) -> void:
	## The bag is worked with the mouse: put a weapon away, take it up again, lay a can down.
	var w := b.w
	await b.wait(0.5)
	if not await b.fetch("bat_1"):
		return
	b.check(w.player.gear.weapon == "bat_1", "the first weapon is taken in the hand when picked up", str(w.player.gear))
	b.check(not w.things.values().any(func(q: Thing) -> bool: return q.kind in ["pad", "sleeve"]), "no armour is lying about anywhere; it has to be made")
	var cans: Array = w.things.values().filter(func(q: Thing) -> bool: return q.kind == "can" and q.at == "")
	cans.sort_custom(func(x: Thing, y: Thing) -> bool: return x.pos.distance_to(w.player.pos) < y.pos.distance_to(w.player.pos))
	if not await b.fetch(cans[0].id):
		return
	b._picking = true
	if not await _open_bag(b):
		return
	var t0 := w.time
	b.check(b.main.hud.panel.find("make:bandage").is_empty(), "making things is not offered before the classroom")
	await b.click("unwear:weapon")
	await frames(b, 5)
	b.check(w.player.gear.weapon == "" and "bat_1" in w.player.bag, "a click puts the bat into the bag", str(w.player.bag))
	b.check(b.main.hud.panel_name == "bag", "and the page stays open")
	await b.click("item:bat_1")
	await frames(b, 5)
	b.check(w.player.gear.weapon == "bat_1" and not "bat_1" in w.player.bag, "another click takes it back into the hand", str(w.player.gear))
	b.point(Vector2(Rect2(b.main.hud.panel.find("item:" + cans[0].id).r).get_center()) * UiLook.u)
	await frames(b, 3)
	b.tap_key("drop")
	await frames(b, 5)
	b.check((cans[0] as Thing).at == "", "the drop key lays the thing under the cursor on the floor")
	b.check(w.time - t0 < 0.2, "the world stood still meanwhile", "%.2f s" % (w.time - t0))
	await _shut_bag(b)
	b._picking = false
	var from := w.player.pos
	b.o.move = Vector2.DOWN
	await ticks(b, 30)
	b.check(w.player.pos.distance_to(from) > 5.0, "and walking goes on afterwards")


static func fight(b: Bot) -> void:
	## One infected on its own can be put down with a bat, and stays down. In the morning, when they have spread out.
	var w := b.w
	await b.wait(1.0)
	b.check(Items.worn(w, "weapon") != null, "a weapon in the hand", str(w.player.gear))
	var limit := w.time + 90.0
	while w.fallen.is_empty() and w.player.hp > 0 and w.time < limit:
		var near: Sick = null
		var least := INF
		var them := w.sick.filter(func(s: Sick) -> bool: return s.delay <= 0.0 and s.group != "street" and s.hp > 0.0)
		for s: Sick in them:              # one on its own, not the one in front of five others
			if w.nav.reaches(w.nav.walk, w.player.pos, s.pos):
				var more := them.filter(func(q: Sick) -> bool: return q.pos.distance_to(s.pos) < 130.0).size() - 1
				if s.pos.distance_to(w.player.pos) + 150.0 * more < least:
					least = s.pos.distance_to(w.player.pos) + 150.0 * more
					near = s
		var crowded := them.filter(func(q: Sick) -> bool: return q.pos.distance_to(w.player.pos) < 90.0).size() > 1
		if near == null or crowded:
			if crowded:                   # two at once: out of it, and look again
				b.escort_step()
				b.o.move = b.quant(b._heading(w.player.pos, w.anchor("seat_player"), w.nav.walk))
				await b._open_ahead()
			await b.ticked
			continue
		if near.pos.distance_to(w.player.pos) > 24.0:
			b.o.move = b.quant(b._heading(w.player.pos, near.pos, w.nav.walk))
			b.o.sneak = near.pos.distance_to(w.player.pos) < 110.0
			await b._open_ahead()
		else:
			b.o.move = Vector2.ZERO
			if w.player.swing_t <= 0.0 and w.player.stamina > 20.0:
				b.aim_at(near.pos)
				b.o.strike = true
		await b.ticked
	b.halt()
	b.o.sneak = false
	b.check(w.fallen.size() > 0, "one is down for good", "%.0f s, hp %d" % [w.time - limit + 90.0, w.player.hp])
	if w.fallen.is_empty():
		return
	var at: Vector2 = w.fallen[0].pos
	var n := w.fallen.size()
	await b.travel(w.anchor("cart_start") + Vector2(-4, 14), 20.0, 40.0)
	b.check(w.fallen.size() >= n and w.fallen[0].pos == at, "and lies where it fell")


static func shelter(b: Bot) -> void:
	## Hunger, searching, making and learning begin only when the classroom is shut.
	var w := b.w
	if not await at_home(b):
		return
	b.check(not Items.open(w) and w.player.food == Tune.FOOD, "no hunger before the classroom", "%.1f" % w.player.food)
	if not await P.seal(b):
		return
	b.check(await b.until(func() -> bool: return Items.open(w), 12.0), "the stomach speaks up once both doors are shut")
	b.check(w.player.food <= Tune.FOOD_FIRST, "and the hunger is there", "%.1f" % w.player.food)
	for id: String in ["base_shelf", "base_cab"]:
		if not await b.go(Items.spot_at(id) + Vector2(0, 20), 12.0) or not await b.tap("s_" + id):
			b.fail("could not search " + id)
			return
	b.say("found %s" % [w.player.bag])
	b.check(w.is_set("searched_base_shelf") and Items.used(w) > 0, "the cupboards hold something", str(w.player.bag))
	b._picking = true
	if not await _open_bag(b):
		return
	var what := ""
	for r: Dictionary in Items.RECIPES:
		if what == "" and r.id != "board" and Items.why_not(w, r.id) == "":
			what = r.id
	if what != "":
		await b.click("make:" + what)
		for _i in 60:
			await b.framed
			if not b.main.hud.blocks_game():
				break
		b._picking = false
		b.check(await b.until(func() -> bool: return w.player.busy == "", 8.0) and w.player.xp > 0, "made one thing: " + what, "xp %d" % w.player.xp)
	else:
		await _shut_bag(b)
		b._picking = false
		b.say("nothing could be made from it")
	var was := w.player.food
	if not await b.go(w.anchor("cooker") + Vector2(0, 14), 14.0):
		return
	for id: String in ["cooker", "cold"]:
		if await b.tap(id, 0.2):
			break
	b.check(w.player.food > was + 20.0, "a meal fills the stomach", "%.0f to %.0f" % [was, w.player.food])


# --------------------------------------------------------------------------
# Little left
# --------------------------------------------------------------------------
static func flat_battery(b: Bot) -> void:
	if not await b.until(func() -> bool: return b.w.phase == "night", 45.0):
		return
	var w := b.w
	await b.press("remote")
	var said := false
	var limit := w.time + 60.0
	while w.battery_at("speaker").charge > 0.0 and w.time < limit:
		await b.ticked
	await b.wait(1.0)
	b.check(not w.speaker().playing and w.battery_at("speaker").charge <= 0.0, "the song stops when the charge is gone", "%.2f" % w.battery_at("speaker").charge)
	var t0 := w.time
	b.o.remote = true
	for _i in 30:
		await b.framed
		for e: Dictionary in b.main.recent:
			said = said or e.e == "song_no"
	b.check(not w.speaker().playing, "pressing again does not play")
	b.check(said, "but it answers")
	b.check(w.time > t0, "and the game goes on")


static func with_nothing(b: Bot) -> void:
	## Home at once, no battery, no can, nobody: the night can be waited out and the morning
	## still has something to do.
	if not await P.afternoon(b, "b", []) or not await P.until_night(b, b.w.anchor("base_center")):
		return
	b.check(b.w.player.bag.is_empty(), "empty hands")
	b.check(not Items.open(b.w), "nothing new to learn before the doors are shut")
	if not await P.seal(b) or not await P.night_rest(b):
		return
	b.check(b.w.flags.home_ids.size() < 3, "someone is missing", str(b.w.flags.home_ids))
	await P.morning(b, "supplies")
	b.check(b.w.day == 3 and b.w.player.hp > 0, "and the days after it can be lived through too", "day %d %s" % [b.w.day, b.failed])


static func left_alone(b: Bot) -> void:
	## A companion is told to wait in the open and left there.
	if not await b.until(func() -> bool: return b.w.phase == "night", 45.0):
		return
	var w := b.w
	if not await P.fetch_cen(b) and b.failed != "":
		return
	if not await b.travel(w.anchor("base_center") + Vector2(0, 40), 20.0, 60.0):
		return
	var cen: Mate = w.mates.cen
	if not await b.travel(Vector2(27.0, 11.0) * 16.0, 12.0, 60.0):
		return
	await b.wait(1.5)
	await b.press("call_tap")
	b.say("told to wait: %s at %s" % [cen.mode, cen.pos / 16.0])
	var spot := cen.pos
	if not await b.travel(w.anchor("base_center"), 20.0, 60.0):
		return
	await b.wait(25.0)
	b.say("25 s later: %s at %s" % [cen.mode, cen.pos / 16.0])
	b.check(cen.mode in ["wait", "hide", "flee", "home", "seat", "follow"], "she looks after herself", cen.mode)
	b.check(cen.pos.distance_to(spot) < 400.0, "without vanishing", "%.0f px" % cen.pos.distance_to(spot))
	if not w.campus.in_zone(cen.pos, "base"):
		for _i in 3:
			if await b.travel(cen.pos, 24.0, 60.0) and await b.tap("cen", 0.6) and cen.mode == "follow":
				break
		b.check(cen.mode == "follow", "and can be fetched", cen.mode)


static func hurry(b: Bot) -> void:
	## Holding the key while nothing can happen; it ends by itself at the siren.
	if not await P.afternoon(b, "a", []):
		return
	var w := b.w
	await b.go(w.anchor("cart_start") + Vector2(-4, 14), 14.0)
	await b.wait(0.5)
	b.check(Story.calm(w), "the wait before the siren is calm")
	b._hand("hurry", true)
	var n := 0
	var t0 := w.time
	while w.phase == "day" and not w.is_set("strange") and n < 3000:
		n += 1
		await b.framed
	b.check(w.time - t0 > n / 60.0 * 3.5, "time runs fast while it is held", "%.0f s in %.0f s" % [w.time - t0, n / 60.0])
	var t1 := w.time
	await frames(b, 60)
	b.check(w.time - t1 < 1.2, "and at normal speed from the sound at the gate on", "%.2f s in 1 s" % (w.time - t1))
	b._hand("hurry", false)


static func run_in(b: Bot) -> void:
	## Shift held down all the way: one press of E in passing shuts the door behind them, and they never turn round.
	var w := b.w
	var d: Door = w.doors.base_e
	b.check(d.open, "the front door stands open in the afternoon")
	for when: String in ["before", "in", "after"]:
		if not d.open:
			Gear.swing(w, d, true, false, "test")
			await b.wait(0.6)
		if not await b.go(d._mid + Vector2(74, 0), 5.0):
			return
		await b.wait(0.3)
		b.o.run = true
		b.o.move = Vector2.LEFT
		var pressed := false
		var turned := false
		for _i in 110:
			await b.ticked
			var past := d._mid.x - w.player.pos.x
			turned = turned or (pressed and w.player.face.x > 0.2)
			b.o.use_hit = false
			if not pressed and past > {"before": -20.0, "in": -2.0, "after": 34.0}[when]:
				pressed = true
				b.o.use_hit = true
			if past > 110.0:
				b.o.move = Vector2.ZERO
		b.o.run = false
		b.halt()
		await b.wait(0.4)
		b.check(pressed and d.blocks() and not turned, "E pressed %s the doorway shuts it behind them" % when, "%.0f px inside" % (d._mid.x - w.player.pos.x))


# --------------------------------------------------------------------------
# For measuring, not for passing
# --------------------------------------------------------------------------
static func night_walk(b: Bot) -> void:
	## The busiest part of the game from start to end: everybody inside, song, cart, rain.
	if not await b.until(func() -> bool: return b.w.phase == "night", 45.0):
		return
	await b.wait(17.0)
	await b.press("remote")
	if await P.fetch_cart_to_clinic(b, "canopy") and await P.board(b):
		await P.home_with_cart(b)
	b.check(b.w.phase == "night", "the night was walked through")
