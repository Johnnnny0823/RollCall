extends Node
## Opens, uses and closes every sheet and every menu page with made-up key presses and mouse
## events that go through the engine's own input queue, and checks what comes out.
## The frame loop does what main.gd does with Hud and Menu.

const KEEP := "D:/AI-Workspace/scratch/RollCall/ui/test_flow"

var hud := Hud.new()
var menu := Menu.new()
var view: Node
var w: World
var out: Array = []              ## every signal, in order
var good := 0
var bad := 0
var loads := true                ## whether a load request succeeds
var flash := 0                   ## times the pause menu came up
var pilot := Pilot.new()
var orders := Orders.new()
var acts: Array = []             ## what the world would have been told to do
var _was := false


func _ready() -> void:
	get_tree().root.size = Vector2i(1280, 720)        # without a screen the window would be 64 pixels wide
	DirAccess.make_dir_recursive_absolute(KEEP)
	Settings.path = KEEP + "/settings.json"
	DirAccess.remove_absolute(Settings.path)
	Settings.reload()
	Saves.dir = KEEP + "/saves"
	for slot: String in Saves.SLOTS:
		Saves.discard(slot)
	view = (load("res://tests/ui_fake.gd") as GDScript).new()
	add_child(view)
	add_child(hud)
	add_child(menu)
	hud.pick.connect(func(c: String) -> void: out.append("pick " + c))
	hud.ask.connect(func(c: String) -> void: out.append("ask " + c))
	menu.new_game.connect(func(n: int) -> void:
		out.append("new %d" % n)
		menu.close())
	menu.load_game.connect(func(s: String) -> void:
		out.append("load " + s)
		if loads:
			menu.close())
	menu.resume.connect(func() -> void: out.append("resume"))
	menu.to_title.connect(func() -> void:
		out.append("to_title")
		menu.open_title())
	menu.quit.connect(func() -> void:
		out.append("quit")
		menu.close())
	_all()


func _process(dt: float) -> void:
	if w == null:
		return
	if not menu.is_open():
		if Input.is_action_just_pressed("pause"):
			if not hud.back():
				flash += 1
				menu.open_pause()
		elif Input.is_action_just_pressed("book"):
			hud.toggle_book()
		elif Input.is_action_just_pressed("bag"):
			hud.toggle_bag()
		elif Input.is_action_just_pressed("map"):
			hud.toggle_map()
		elif Input.is_action_just_pressed("tasks"):
			hud.toggle_tasks()
	var blocked := hud.blocks_game()
	if blocked != _was:
		_was = blocked
		pilot.reset()
	if not blocked and not menu.is_open():
		pilot.read(orders, view, dt)
		for q: Array in [["use", orders.use_hit], ["use held", orders.use], ["strike", orders.strike], ["shove", orders.shove], ["throw", orders.throw], ["remote", orders.remote], ["heal", orders.heal], ["drop", orders.drop]]:
			if q[1]:
				acts.append(q[0])
		orders.clear_edges()
	hud.hurried = w.flags.has("cut") and (Input.is_action_pressed("use") or Input.is_physical_key_pressed(KEY_ENTER))
	var ev := w.events.duplicate()
	w.events.clear()
	hud.consume(ev, w, view)
	hud.frame(w, view, dt if not menu.is_open() else 0.0)


# --------------------------------------------------------------------------
# Hands
# --------------------------------------------------------------------------
func check(ok: bool, what: String) -> void:
	if ok:
		good += 1
	else:
		bad += 1
		print("  WRONG  ", what, "    signals: ", out)


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
	await get_tree().process_frame


func key(code: Key, times := 1) -> void:
	for i in times:
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = code
			e.keycode = code
			e.pressed = down
			Input.parse_input_event(e)
			await get_tree().process_frame
			await get_tree().process_frame


func press(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func move(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)
	await get_tree().process_frame
	await get_tree().process_frame


func button(at: Vector2, which: MouseButton, down: bool) -> void:
	var b := InputEventMouseButton.new()
	b.position = at
	b.global_position = at
	b.button_index = which
	b.pressed = down
	Input.parse_input_event(b)
	await get_tree().process_frame
	await get_tree().process_frame


func click(at: Vector2, which := MOUSE_BUTTON_LEFT) -> void:
	await move(at)
	await button(at, which, true)
	await button(at, which, false)


func middle(p: UiPage, id: String) -> Vector2:
	var s := p.find(id)
	return Rect2(s.r).get_center() * UiLook.u if not s.is_empty() else Vector2(-1, -1)


func use(world: World) -> void:
	w = world
	w.events.clear()
	out.clear()
	acts.clear()
	hud.bind(w)
	await wait(0.05)


func sheet(name: String, who := "", delay := 0.0) -> void:
	w.events.append({"e": "panel", "name": name, "who": who, "delay": delay, "pos": Vector2.ZERO})
	await wait(0.12 + delay)
	check(hud.panel_name == name and hud.blocks_game(), "sheet %s opens and stops the world" % name)
	out.clear()


func shut(what: String) -> void:
	await wait(0.2)
	check(hud.panel == null and not hud.blocks_game(), what + " is gone")


func _all() -> void:
	await get_tree().process_frame
	check(get_viewport().get_visible_rect().size == Vector2(1280, 720), "the window is %s" % get_viewport().get_visible_rect().size)
	for m in get_script().get_script_method_list():
		var n: String = m.name
		if n.begins_with("test_") and (OS.get_cmdline_user_args().is_empty() or n.trim_prefix("test_") in OS.get_cmdline_user_args()[0].split(",")):
			var before := bad
			await call(n)
			print("%-12s %s" % [n.trim_prefix("test_"), "ok" if bad == before else "FAILED"])
	print("ui flow: %d right, %d wrong" % [good, bad])
	Settings.reset_keys()
	get_tree().quit(1 if bad > 0 else 0)


# --------------------------------------------------------------------------
# Sheets in the game
# --------------------------------------------------------------------------
func test_book() -> void:
	await use(Scenes.night(3, "a", false, 5.0))
	for i in 30:
		w.log_book.append({"key": "found_cen", "clock": 1090.0 + i, "args": {}})
	out.clear()
	await key(KEY_TAB)
	await wait(0.12)
	check(hud.panel_name == "book" and hud.blocks_game(), "Tab opens the roll book")
	var p: UiPage = hud.panel
	var last: int = p._page
	check(last > 0, "a long day needs more than one page")
	await key(KEY_LEFT)
	check(p._page == last - 1, "left turns back")
	await key(KEY_D)
	check(p._page == last, "a walking key turns forward")
	await click(middle(p, "prev"))
	check(p._page == last - 1, "the mouse turns back")
	await button(Vector2(600, 300), MOUSE_BUTTON_WHEEL_DOWN, true)
	check(p._page == last, "the wheel turns forward")
	await key(KEY_TAB)
	await shut("the book after Tab")
	await key(KEY_TAB)
	await wait(0.12)
	await key(KEY_ESCAPE)
	await shut("the book after Esc")
	check(not menu.is_open() and flash == 0, "Esc on a sheet does not also pause")
	check(out.is_empty(), "the book asks for nothing")


func test_duty() -> void:
	await use(Scenes.day(3, "a", 1.0))
	w.flags.tested = true
	await sheet("duty")
	await key(KEY_E)
	check(not hud.panel.asking.is_empty(), "closing early asks first")
	await key(KEY_E)
	check(hud.panel.asking.is_empty() and out.is_empty(), "the harmless answer is under the cursor")
	await key(KEY_ENTER)
	await key(KEY_ESCAPE)
	check(hud.panel != null and hud.panel.asking.is_empty(), "Esc takes the question off, not the board")
	await key(KEY_ENTER)
	await key(KEY_LEFT)
	await key(KEY_SPACE)
	check(out == ["pick duty:finish"], "yes by keyboard")
	await shut("the board")
	await sheet("duty")
	await click(middle(hud.panel, "finish"))
	await click(middle(hud.panel, "yes"))
	check(out == ["pick duty:finish"], "yes by mouse")
	await shut("the board")
	await sheet("duty")
	await click(middle(hud.panel, "close"))
	await shut("the board")
	check(out.is_empty(), "leaving chooses nothing")
	w.flags.erase("tested")
	await sheet("duty")
	check(not hud.panel.find("finish").on, "nothing to finish before the test")
	await key(KEY_ESCAPE)
	await shut("the board")


func test_clue() -> void:
	await use(Scenes.dawn(3, ["you"], "a"))
	await sheet("clue", "cen")
	check(hud.panel.find("plan:cen").is_empty(), "no search before the roll is called")
	await key(KEY_ESCAPE)
	await shut("the note")
	w.flags.rolled = true
	for who: String in ["cen", "man"]:
		await sheet("clue", who)
		await key(KEY_E)
		check(out == ["pick plan:" + who], "search for %s by keyboard" % who)
		await shut("the note")
	await sheet("clue", "cen")
	await click(middle(hud.panel, "plan:cen"))
	check(out == ["pick plan:cen"], "search by mouse")
	await shut("the note")
	w.flags.plan = "cen"
	await sheet("clue", "cen")
	check(hud.panel.find("plan:cen").is_empty(), "already decided")
	await click(middle(hud.panel, "close"))
	await shut("the note")
	check(out.is_empty(), "putting it down chooses nothing")


func test_breakfast() -> void:
	await use(Scenes.dawn(3, ["you", "man"], "a"))
	for who: String in ["man", "you", "cen", "none", "man_again", "you_hurt", "you_again"]:
		await sheet("breakfast", who)
		if who in ["man", "cen"]:
			await key(KEY_E)
		else:
			await click(middle(hud.panel, "close"))
		await shut("breakfast from " + who)
	check(out.is_empty(), "breakfast asks for nothing")


func test_plan() -> void:
	await use(Scenes.dawn(3, ["you", "man"], "a"))
	w.flags.rolled = true
	await sheet("plan")
	await key(KEY_ENTER)
	check(out == ["pick plan:cen"], "first line by keyboard")
	await shut("the blackboard")
	await sheet("plan")
	await key(KEY_S)
	await key(KEY_E)
	check(out == ["pick plan:supplies"], "second line with a walking key")
	await shut("the blackboard")
	await sheet("plan")
	check(hud.panel.find("plan:end").is_empty(), "nobody calls it a day before the third one")
	await click(middle(hud.panel, "plan:gear"))
	check(out == ["pick plan:gear"], "a later line by mouse")
	await shut("the blackboard")
	w.day = Days.LAST
	await sheet("plan")
	check(hud.panel.spots.size() == Story.plans(w).size() + 1, "every line of the plan is on the board")
	await click(middle(hud.panel, "plan:end"))
	check(out == ["pick plan:end"], "end of the story by mouse")
	await shut("the blackboard")
	await sheet("plan")
	await key(KEY_ESCAPE)
	await shut("the blackboard")
	check(out.is_empty(), "Esc chooses nothing")
	w.flags.goal_done = true
	await sheet("plan")
	await click(middle(hud.panel, "recap"))
	await wait(0.4)
	check(hud.panel_name == "recap" and out.is_empty(), "after the end the board leads back to the summary")
	await key(KEY_ESCAPE)
	await shut("the summary")


# --------------------------------------------------------------------------
# Conversations
# --------------------------------------------------------------------------
func talk(id: String, args := {}) -> void:
	var e := {"e": "dialog", "id": id, "pos": Vector2.ZERO}
	if not args.is_empty():
		e.args = args
	w.events.append(e)
	await wait(0.12)
	check(hud.panel_name == "talk" and hud.blocks_game(), "talk %s opens and stops the world" % id)
	out.clear()
	acts.clear()


func _long_one() -> String:
	## Several lines and nothing to answer.
	for id: String in Talks.T:
		if Talks.lines(id).size() >= 4 and Talks.choices(id).is_empty():
			return id
	return ""


func test_talk() -> void:
	await use(Scenes.day(3, "a", 1.0))
	var id := _long_one()
	check(id != "", "there is a conversation of several lines")
	# every key first finishes the line, then goes on
	for how: String in ["enter", "e", "space", "click"]:
		await talk(id)
		var p: UiPage = hud.panel
		var n: int = p.pages.size()
		var steps := 0
		while hud.panel == p and p.leaving < 0.0 and steps < n * 2 + 4:
			var was: int = p.page
			var full: bool = p.complete()
			var sure: bool = full or p._all - p._n > 6.0       # a line about to finish by itself proves nothing
			match how:
				"enter": await key(KEY_ENTER)
				"e": await key(KEY_E)
				"space": await key(KEY_SPACE)
				"click": await click(Vector2(400, 200))
			steps += 1
			if not is_instance_valid(p) or p.leaving >= 0.0:
				break
			if sure:
				check(p.page == was + (1 if full else 0), "%s: one press %s" % [how, "goes on" if full else "only finishes the line"])
		check(steps >= n and steps <= n * 2, "%s: %d presses for %d pages" % [how, steps, n])
		await wait(0.4)
		check(hud.panel == null and not hud.blocks_game(), how + ": the page is gone")
		check(acts.is_empty(), "%s: the closing press does nothing in the world %s" % [how, acts])
		check(out.is_empty(), how + ": a plain end asks for nothing")


func test_talk_hold() -> void:
	## Keeping the key down runs through, and letting it linger afterwards still does nothing.
	await use(Scenes.day(3, "a", 1.0))
	var id := _long_one()
	for code: Key in [KEY_ENTER, KEY_E]:
		await talk(id)
		var n: int = hud.panel.pages.size()
		var from := Time.get_ticks_msec()
		await press(code, true)
		while hud.panel != null and Time.get_ticks_msec() - from < 6000:
			await get_tree().process_frame
		var took := (Time.get_ticks_msec() - from) / 1000.0
		check(took < 0.8 + n * 0.25, "held down, %d pages run through in %.1f s" % [n, took])
		check(hud.blocks_game() and acts.is_empty(), "still held, the world waits for the key to come up")
		await press(code, false)
		await wait(0.1)
		check(not hud.blocks_game() and acts.is_empty(), "let go, it goes on and nothing happened %s" % [acts])


func test_talk_queue() -> void:
	await use(Scenes.day(3, "a", 1.0))
	acts.clear()
	w.events.append({"e": "dialog", "id": "cen_talk1", "pos": Vector2.ZERO})
	w.events.append({"e": "dialog", "id": "no_such_talk", "pos": Vector2.ZERO})
	w.events.append({"e": "dialog", "id": "you_talk1" if Lines.SAY.has("you_talk1") else _long_one(), "pos": Vector2.ZERO})
	await wait(0.15)
	var first: UiPage = hud.panel
	check(first != null and first.pages[0].who == "cen", "small talk by its line id, first of three")
	await key(KEY_ENTER, 2)
	await wait(0.4)
	check(hud.panel != null and hud.panel != first and hud.panel_name == "talk", "the next one follows, the unknown one is skipped")
	check(acts.is_empty(), "no gap in between for the world to move in")
	var guard := 0
	while hud.panel != null and guard < 40:
		guard += 1
		await key(KEY_ENTER)
		await wait(0.05)
	await wait(0.4)
	check(not hud.blocks_game(), "and then the world goes on")


func test_talk_words() -> void:
	## {name}-style parts are filled from the event and from the key settings.
	check((load("res://src/ui/panel_talk.gd") as GDScript).fill("{who} 還有 {n} 個，按 {use}", {"who": "阿岑", "n": 3}) == "阿岑 還有 3 個，按 " + UiLook.key("use"), "args and keys are filled in")


func test_talk_names() -> void:
	## A stranger is called by her looks until she has been met.
	await use(Scenes.dawn(3, ["you"], "a"))
	for q: Array in [["stu_c", "met_stu_c", "辮子女生", "小昀"], ["stu_a", "met_stu", "短髮女生", "阿妤"]]:
		w.flags.erase(q[1])
		check(UiFacts.called(w, q[0]) == q[2], "before: " + q[2])
		w.flags[q[1]] = true
		check(UiFacts.called(w, q[0]) == q[3], "after: " + q[3])
	w.note("met_stu_c")
	check(Words.LATER_ON.met_stu_c in UiFacts.later(w, 6), "finding her is on the closing sheet")
	w.note("bus_story")
	check(Words.LATER_ON.bus_story in UiFacts.later(w, 6) and not Words.LATER_ON.met_stu_c in UiFacts.later(w, 6), "and what she told takes its place")
	for key: String in ["met_stu_c", "bus_story"]:
		check(UiFacts.line(w, {"key": key, "clock": 700.0}) != "", "the roll book has a line for " + key)


func _to_answers() -> UiPage:
	var guard := 0
	while hud.panel != null and not hud.panel.asking_now() and guard < 60:
		guard += 1
		await key(KEY_ENTER)
	await wait(0.4)             # answers only listen after a moment
	check(hud.panel != null and hud.panel.asking_now() and out.is_empty(), "the answers are up and none is given yet")
	return hud.panel


func test_talk_answers() -> void:
	await use(Scenes.dawn(3, ["you"], "a"))
	var numbers := [KEY_1, KEY_2, KEY_3]
	for id: String in Talks.ASK:
		var list := Talks.choices(id)
		for i in list.size():
			for how: String in ["number", "mouse", "arrows", "walking"]:
				await talk(id)
				var p := await _to_answers()
				if p == null:
					return
				check(p.answers[i][1] == list[i][1], "answers[i][1] is the pick")
				match how:
					"number": await key(numbers[i])
					"mouse": await click(middle(p, "say:" + String(list[i][1])))
					"arrows":
						await key(KEY_DOWN, i + 1)
						await key(KEY_ENTER)
					"walking":
						await key(KEY_S, i + 1)
						await key(KEY_E)
				check(out == ["pick " + String(list[i][1])], "%s answer %d by %s gives %s" % [id, i + 1, how, list[i][1]])
				await wait(0.35)
				check(not hud.blocks_game() and acts.is_empty(), "and the press does nothing else %s" % [acts])
	# hammering on the key answers nothing, pressing it twice on purpose does
	await talk("zhe_first")
	await _to_answers()
	for i in 12:
		await key(KEY_ENTER)
		await wait(0.12)
	check(out.is_empty() and hud.panel.asking_now(), "hammering on Enter gives no answer")
	await wait(0.4)
	await key(KEY_ENTER)
	await wait(0.4)
	await key(KEY_ENTER)
	check(out.size() == 1, "two calm presses do %s" % [out])
	await wait(0.35)
	# holding the key stops at the question, and Esc is no answer
	await talk("zhe_first")
	await press(KEY_ENTER, true)
	await wait(2.5)
	check(hud.panel != null and hud.panel.asking_now() and out.is_empty(), "running through stops at the answers")
	await press(KEY_ENTER, false)
	flash = 0
	await key(KEY_ESCAPE)
	check(menu.is_open() and flash == 1 and hud.panel != null and out.is_empty(), "Esc pauses and answers nothing")
	menu.close()
	await wait(0.2)
	check(hud.panel_name == "talk" and hud.panel.asking_now(), "after the pause the question is still there")
	await key(KEY_TAB)
	await key(KEY_M)
	check(hud.panel_name == "talk", "no sheet opens over a conversation")
	await key(KEY_2)
	check(out == ["pick " + String(Talks.choices("zhe_first")[1][1])], "and can be answered")
	await wait(0.4)


# --------------------------------------------------------------------------
# Map, bag, book
# --------------------------------------------------------------------------
func test_map() -> void:
	await use(Scenes.dawn(3, ["you"], "a"))
	w.day = 2
	w.flags.rolled = true
	acts.clear()
	var from := Time.get_ticks_usec()
	hud.toggle_map()
	var took := (Time.get_ticks_usec() - from) / 1000.0
	check(took < 60.0, "the map is there at once (%.1f ms)" % took)
	await wait(0.15)
	check(hud.panel_name == "map" and hud.blocks_game(), "the map opens and stops the world")
	await key(KEY_M)
	await shut("the map after M")
	await key(KEY_M)
	await wait(0.15)
	var p: UiPage = hud.panel
	check(hud.panel_name == "map", "M opens it")
	var places := 0
	for s in p.spots:
		places += 1 if String(s.id).begins_with("place:") else 0
	check(places >= 8, "%d places can be picked" % places)
	await key(KEY_2)
	check(p._level == 2, "2 shows the second storey")
	await key(KEY_3)
	check(p._level == 3, "3 the third")
	await click(middle(p, "floor:1"))
	check(p._level == 1, "and a click the first again")
	p.focus("place:lib")
	await key(KEY_ENTER)
	check(p._near, "Enter looks closer")
	await wait(0.4)
	var eye: Vector2 = p._eye
	await press(KEY_LEFT, true)
	await wait(0.3)
	await press(KEY_LEFT, false)
	check(p._eye.x < eye.x - 2.0, "the arrow pans")
	eye = p._eye
	await press(KEY_D, true)
	await wait(0.3)
	await press(KEY_D, false)
	check(p._eye.x > eye.x + 2.0, "a walking key pans back")
	await key(KEY_ESCAPE)
	check(not p._near and hud.panel == p, "Esc first steps back")
	await button(Vector2(400, 300), MOUSE_BUTTON_WHEEL_UP, true)
	check(p._near, "the wheel looks closer")
	await button(Vector2(400, 300), MOUSE_BUTTON_WHEEL_DOWN, true)
	check(not p._near, "and back")
	await key(KEY_ESCAPE)
	await shut("the map after Esc")
	# from sheet to sheet without closing in between
	for q: Array in [[KEY_TAB, "book"], [KEY_B, "bag"], [KEY_M, "map"], [KEY_J, "tasks"], [KEY_TAB, "book"]]:
		await key(q[0])
		await wait(0.12)
		check(hud.panel_name == q[1], "one key, one page: " + q[1])
	await key(KEY_TAB)
	await shut("the last sheet")
	check(out.is_empty() and acts.is_empty(), "looking things up does nothing in the world %s" % [acts])
	w.flags.cut = {"id": "gate", "t": 0.0}
	await key(KEY_M)
	await wait(0.1)
	check(hud.panel == null, "no map during a scene")
	w.flags.erase("cut")


func test_box() -> void:
	## The bag at home: material into the box and out of it, and what can be made from both.
	await use(Scenes.dawn(3, ["you"], "a"))
	Items.settle(w)
	w.player.pos = w.anchor("base_center")
	for tid: String in w.player.bag.duplicate():
		w.things.erase(tid)
	w.player.bag.clear()
	for q: Array in [["plate", 2], ["cloth", 2], ["bandage", 1]]:
		Items.give(w, q[0], q[1])
	var tape := Items.spawn(w, "tape", w.anchor("stash"), 3)
	tape.at = "stash"
	out.clear()
	await key(KEY_B)
	await wait(0.12)
	var p: UiPage = hud.panel
	check(hud.panel_name == "bag" and not p.find("stash:all").is_empty(), "at home the box is on the page")
	check(Items.why_not(w, "pad") == "" and p._lack("pad").is_empty(), "bag and box together are enough for the pad")
	await click(middle(p, "make:pad"))
	check(out == ["pick make:pad"], "the pad by mouse")
	await shut("the bag, so that the hands can work,")
	await key(KEY_B)
	await wait(0.12)
	p = hud.panel
	out.clear()
	await click(middle(p, "stash:all"))
	check(out == ["pick stash:all"], "everything into the box")
	Items.choice(w, "stash", "all")
	await wait(0.1)
	check(Items.stashed(w).get("plate", 0) == 2 and not p.find("unstash:plate").is_empty(), "the page shows what went in")
	out.clear()
	await click(middle(p, "stash:all"))
	check(out.is_empty() and p._no_t > 0.0, "nothing left to put away: it says so")
	await click(middle(p, "unstash:plate"))
	check(out == ["pick unstash:plate"], "and out again")
	Items.choice(w, "unstash", "plate")
	await wait(0.1)
	check(Items.have(w, "plate") == 2 and p.find("unstash:plate").is_empty(), "the pile is back in the bag")
	out.clear()
	p.focus("unwear:body")
	await key(KEY_ENTER)
	check(p.focused().begins_with("make:") and out.is_empty(), "no armour on: the page leads to making some (%s)" % p.focused())
	check(hud.panel == p, "the bag stays open all the while")
	await key(KEY_B)
	await shut("the bag")
	w.player.pos = w.anchor("socket_b")
	await key(KEY_B)
	await wait(0.12)
	check(hud.panel.find("stash:all").is_empty(), "outside there is no box")
	await key(KEY_B)
	await shut("the bag outside")


func test_recap_days() -> void:
	await use(Scenes.dawn(3, ["cen", "you", "man"], "a"))
	w.day = 3
	w.flags.rolled = true
	w.flags.goal_done = true
	w.flags.ending = "days"
	for q: Array in [["stay", "ask stay"], ["title", "ask title"]]:
		await sheet("recap")
		check(hud.panel.spots.size() == 2 and hud.panel.focused() == "stay", "staying is the first choice")
		await click(middle(hud.panel, q[0]))
		check(out == [q[1]], "after three days: " + q[0])
		await shut("the closing sheet")
	await sheet("recap")
	await key(KEY_ESCAPE)
	await shut("the closing sheet after Esc")
	check(out.is_empty(), "Esc just goes on living there")


# --------------------------------------------------------------------------
# Over the world
# --------------------------------------------------------------------------
func test_mutter() -> void:
	await use(Scenes.day(3, "a", 1.0))
	view.look(w, w.player.pos)
	var near: Array[Passer] = []
	for q in w.crowd:
		if near.size() < 8:
			q.pos = w.player.pos + Vector2(18 * (near.size() % 4) - 27, 14 * (near.size() / 4) - 8)
			near.append(q)
	check(near.size() == 8, "eight people to talk at once")
	var tones := ["mutter", "wail", "scream"]
	for i in near.size():
		w.events.append({"e": "mutter", "who": near[i].id, "key": "scream0" if i % 3 == 2 else "wail1", "tone": tones[i % 3], "pos": near[i].pos})
	await wait(0.25)
	check(hud.mutter.bits.size() <= 5 and hud.mutter.bits.size() > 0, "at most five at once (%d)" % hud.mutter.bits.size())
	var seen := {}
	for i in hud.mutter.bits.size():
		seen[hud.mutter.bits[i].tone] = true
		for k in i:
			var a: Node2D = hud.mutter.bits[i]
			var b: Node2D = hud.mutter.bits[k]
			if a.modulate.a > 0.05 and b.modulate.a > 0.05 and a.visible and b.visible:
				check(not a.rect().intersects(b.rect()), "two mutters never overlap")
	check(seen.has("scream"), "a scream is not crowded out")
	check(not hud.blocks_game(), "nobody has to press anything")
	await wait(3.0)
	check(hud.mutter.bits.is_empty(), "after three seconds it is quiet again")
	w.events.append({"e": "mutter", "who": "nobody", "key": "wail0", "tone": "wail", "pos": Vector2.ZERO})
	await wait(0.1)
	check(hud.mutter.bits.all(func(b: UiBit) -> bool: return b.who != "nobody"), "nobody mutters without a body")


func test_scene() -> void:
	await use(Scenes.day(3, "a", 1.0))
	await wait(0.3)
	w.flags.cut = {"id": "gate", "t": 0.0}
	w.events.append({"e": "cut_start", "id": "gate", "pos": w.player.pos})
	w.events.append({"e": "caption", "key": "gate", "pos": w.player.pos})
	await wait(0.7)
	check(hud.scene.running(w) and not hud._calm.visible, "in a scene the clock, goal and prompts are gone")
	check(not hud.blocks_game(), "and the world runs")
	await press(KEY_E, true)
	check(hud.hurried, "holding E hurries")
	await press(KEY_E, false)
	await press(KEY_ENTER, true)
	check(hud.hurried, "and so does Enter")
	await press(KEY_ENTER, false)
	w.events.append({"e": "dialog", "id": _long_one(), "pos": Vector2.ZERO})
	await wait(0.2)
	check(hud.panel_name == "talk", "people can talk in a scene")
	var guard := 0
	while hud.panel != null and guard < 40:
		guard += 1
		await key(KEY_ENTER)
	await wait(0.3)
	w.flags.erase("cut")
	w.events.append({"e": "cut_end", "id": "gate", "pos": w.player.pos})
	await wait(0.8)
	check(hud._calm.visible and hud._calm.modulate.a > 0.99, "afterwards everything is back")


func test_lock() -> void:
	await use(Scenes.dawn(3, ["you"], "a"))
	view.look(w, w.player.pos)
	var at := w.player.pos + Vector2(10, -14)
	w.flags.lock = {"id": "x", "pins": 3, "set": 0, "at": 0.1, "speed": 0.5, "gap": 0.4, "width": 0.13, "left": 2, "x": at.x, "y": at.y}
	w.events.append({"e": "lock_start", "id": "x", "pos": at})
	await wait(0.35)
	check(hud.lock.shown > 0.9 and hud.lock.rect.has_area(), "the dial is up")
	check(not hud.blocks_game(), "and is not a page")
	check(Rect2(Vector2.ZERO, UiLook.size * UiLook.u).encloses(hud.lock.rect), "it is on the screen %s" % hud.lock.rect)
	acts.clear()
	await key(KEY_E)
	check("use" in acts, "E reaches the simulation")
	w.flags.lock.set = 1
	w.events.append({"e": "lock_set", "id": "x", "n": 1, "pos": at})
	await wait(0.1)
	w.events.append({"e": "lock_miss", "id": "x", "broke": true, "left": 1, "pos": at})
	await wait(0.1)
	w.flags.erase("lock")
	w.events.append({"e": "lock_open", "id": "x", "pos": at})
	await wait(1.6)
	check(hud.lock.shown < 0.05, "opened, it goes away")


func test_intercom() -> void:
	await use(Scenes.dawn(3, ["cen", "you"], "a"))
	w.flags.rolled = true
	for q: Array in [["yard", 0], ["stage", 1], ["canopy", 2]]:
		await sheet("intercom")
		await key(KEY_LEFT, 3)
		hud.panel.focus("horn:yard")
		await key(KEY_RIGHT, q[1])
		await key(KEY_E)
		check(out == ["pick horn:" + q[0]], "horn %s by keyboard" % q[0])
		await shut("the console")
	await sheet("intercom")
	await click(middle(hud.panel, "horn:stage"))
	check(out == ["pick horn:stage"], "horn by mouse")
	await shut("the console")
	await sheet("intercom")
	await key(KEY_ESCAPE)
	await shut("the console")
	check(out.is_empty(), "Esc calls nobody")


func test_recap() -> void:
	await use(Scenes.dawn(3, ["you", "man"], "a"))
	w.flags.goal_done = true
	w.events.append({"e": "panel", "name": "recap", "delay": 0.6, "pos": Vector2.ZERO})
	await wait(0.2)
	check(not hud.blocks_game(), "the summary waits for its delay")
	await wait(0.7)
	check(hud.panel_name == "recap", "then it opens")
	await key(KEY_ESCAPE)
	await shut("the summary")
	for id: String in ["restart_same", "restart_new", "retry_crisis", "stay", "title"]:
		await sheet("recap")
		if id in ["restart_new", "stay"]:
			await click(middle(hud.panel, id))
		else:
			hud.panel.focus("restart_same")
			while hud.panel.focused() != id:
				await key(KEY_RIGHT)
			await key(KEY_E)
		check(out == ["ask " + id], "summary: " + id)
		await shut("the summary")


func test_roll() -> void:
	await use(Scenes.dawn(3, ["you", "man"], "a"))
	w.events.append({"e": "roll_start", "pos": Vector2.ZERO})
	await wait(0.1)
	for q: Array in [["cen", false], ["you", true], ["man", true], ["player", true]]:
		w.events.append({"e": "roll_name", "who": q[0], "here": q[1], "pos": w.player.pos})
		await wait(0.1)
	check(hud.roll.active() and not hud.blocks_game(), "roll call shows without stopping the world")
	w.events.append({"e": "roll_end", "n": 3, "pos": Vector2.ZERO})
	await wait(0.1)
	check(hud.panel == null, "and needs no key")
	hud.bind(w)


func test_two_sheets() -> void:
	## A second sheet waits for the first, and a new game drops both.
	await use(Scenes.dawn(3, ["you", "man"], "a"))
	await sheet("breakfast", "man")
	w.events.append({"e": "panel", "name": "plan", "pos": Vector2.ZERO})
	await wait(0.1)
	check(hud.panel_name == "breakfast", "the open sheet stays")
	await key(KEY_E)
	await wait(0.4)
	check(hud.panel_name == "plan", "the next one follows")
	hud.bind(w)
	check(not hud.blocks_game(), "a new world starts with a clear screen")


# --------------------------------------------------------------------------
# Menu
# --------------------------------------------------------------------------
func test_title() -> void:
	await use(World.fresh(4))
	out.clear()
	menu.open_title()
	await wait(0.1)
	check(menu.is_open() and menu.page.focused() == "new", "without saves the first choice is a new day")
	check(menu.page.find("load").is_empty(), "nothing to load is not offered")
	await key(KEY_ESCAPE)
	check(menu.is_open() and out.is_empty(), "Esc on the title does nothing")
	await key(KEY_ENTER)
	check(out == ["new 0"] and menu.page == null, "new game")
	Saves.write("dawn", Scenes.dawn(12, ["you", "man"], "a"))
	out.clear()
	menu.open_title()
	await wait(0.1)
	check(menu.page.focused() == "load:dawn", "with a save the first choice is to go on")
	await key(KEY_E)
	check(out == ["load dawn"], "continue")
	out.clear()
	menu.open_title()
	await wait(0.1)
	await click(middle(menu.page, "quit"))
	check(out == ["quit"], "quit by mouse")
	menu.open_title()
	await wait(0.1)
	await key(KEY_UP)
	check(menu.page.focused() == "quit", "the list goes round")
	menu.close()


func test_load() -> void:
	Saves.write("crisis", Scenes.night(12, "a", false, 1.0))
	Saves.write("dawn", Scenes.dawn(12, ["you", "man"], "a"))
	Saves.new_run()
	Saves.write("crisis", Scenes.night(27, "b", true, 2.0))
	Saves.write("quick", Scenes.night(27, "b", true, 5.0))
	var f := FileAccess.open(Saves.dir + "/quick.json", FileAccess.WRITE)
	f.store_string("{ \"half\": ")
	f.close()
	out.clear()
	menu.open_title()
	await wait(0.1)
	await click(middle(menu.page, "load"))
	await wait(0.1)
	check(menu.page_name == "load", "load page")
	var p := menu.page
	check(not p.find("load:quick").on, "a damaged save cannot be chosen")
	check(p.find("load:last_crisis").on and p.find("load:last_dawn").on and p.find("load:last_quick").is_empty(), "the game before is listed, without its empty slots")
	await click(middle(p, "load:quick"))
	check(out.is_empty() and menu.page == p, "clicking the damaged one does nothing")
	loads = false
	await click(middle(p, "load:crisis"))
	check(out == ["load crisis"] and menu.page == p and p._note != "", "a load that fails is reported")
	loads = true
	await click(middle(p, "load:last_dawn"))
	check(out == ["load crisis", "load last_dawn"] and menu.page == null, "load by mouse")
	menu.open_title()
	await wait(0.1)
	menu.page.focus("load")
	await key(KEY_E)
	await wait(0.1)
	await key(KEY_ESCAPE)
	check(menu.page_name == "title" and menu.page.focused() == "load", "Esc goes back to where it came from")
	menu.close()


func test_settings() -> void:
	out.clear()
	var told := [0]
	var tell := func() -> void: told[0] += 1
	Settings.changed.connect(tell)
	menu.open_pause()
	await wait(0.1)
	await click(middle(menu.page, "set"))
	await wait(0.1)
	var p := menu.page
	check(menu.page_name == "set" and p.focused() == "vol_master", "settings page")
	var was := Settings.num("vol_master")
	await key(KEY_LEFT, 2)
	check(is_equal_approx(Settings.num("vol_master"), was - 0.1), "two steps quieter")
	check(told[0] >= 2, "everybody is told")
	await key(KEY_DOWN)
	check(p.focused() == "vol_music", "down goes to the next line")
	var r := Rect2(p.find("vol_music").r)
	var x0: float = r.position.x + 104.0
	var wide: float = r.size.x - 134.0
	var y := r.get_center().y
	await move(Vector2(x0 + wide * 0.9, y) * UiLook.u)
	await button(Vector2(x0 + wide * 0.9, y) * UiLook.u, MOUSE_BUTTON_LEFT, true)
	await move(Vector2(x0 + wide * 0.25, y + 60.0) * UiLook.u)
	check(is_equal_approx(Settings.num("vol_music"), 0.25), "dragging the fader")
	await button(Vector2(x0 + wide * 0.25, y) * UiLook.u, MOUSE_BUTTON_LEFT, false)
	await move(Vector2(x0 + wide * 0.8, y) * UiLook.u)
	check(is_equal_approx(Settings.num("vol_music"), 0.25), "letting go of it")
	for id: String in ["captions", "sound_icons", "toggle_grab", "toggle_run", "toggle_sneak"]:
		var on := Settings.on(id)
		await click(middle(p, id))
		check(Settings.on(id) != on, id + " by mouse")
		await key(KEY_E)
		check(Settings.on(id) == on, id + " by keyboard")
	p.focus("shake")
	await key(KEY_LEFT, 30)
	check(Settings.num("shake") == 0.0, "no shaking at all")
	var walk := {}
	p.focus("vol_master")
	for i in p.spots.size():
		walk[p.focused()] = true
		await key(KEY_DOWN)
	check(walk.size() == p.spots.size() and p.focused() == "vol_master", "down reaches every line and comes round")
	Settings.changed.disconnect(tell)
	await key(KEY_ESCAPE)
	check(menu.page_name == "pause", "back to pause")
	menu.close()
	var kept := FileAccess.get_file_as_string(Settings.path)
	check(kept.contains("vol_music"), "the choice is on the disk")


func test_keys() -> void:
	out.clear()
	menu.open_pause()
	await wait(0.1)
	menu._chosen("set")
	menu._chosen("keys")
	await wait(0.1)
	var p := menu.page
	check(menu.page_name == "keys", "keys page")
	await click(middle(p, "shove"))
	check(p._wait == "shove", "waiting for a key")
	await key(KEY_ESCAPE)
	check(p._wait == "" and menu.page == p, "Esc only cancels the waiting")
	await click(middle(p, "shove"))
	await key(KEY_H)
	check(Settings.label("shove") == "H", "a free key")
	p.focus("shove")
	await key(KEY_ENTER)
	await key(KEY_F)
	check(Settings.label("shove") == "F" and Settings.label("next_target") == "H", "a used key changes places")
	check(p._note.contains("F") and p._note.contains("H"), "and the page says so")
	await click(middle(p, "throw"))
	await click(middle(p, "back"))
	check(menu.page == p and Settings.label("throw").contains("左鍵"), "a mouse button is a key like any other")
	await click(middle(p, "use"))
	await key(KEY_ESCAPE)
	await click(middle(p, "reset"))
	check(Settings.label("shove") != "F" and Settings.label("next_target") == "F", "everything back to the start")
	await click(middle(p, "back"))
	check(menu.page_name == "set", "back to settings")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await wait(0.05)
	check(out == ["resume"] and not menu.is_open(), "and out")


func test_about() -> void:
	out.clear()
	menu.open_title()
	await wait(0.1)
	await click(middle(menu.page, "about"))
	await wait(0.1)
	check(menu.page_name == "about", "about page")
	await key(KEY_E)
	await wait(0.1)
	var p := menu.page
	check(menu.page_name == "licence" and p._lines.size() > 200, "the licence text is there")
	await key(KEY_DOWN, 3)
	check(p._top > 0, "it scrolls")
	await button(Vector2(600, 300), MOUSE_BUTTON_WHEEL_UP, true)
	await key(KEY_UP, 6)
	check(p._top == 0, "and stops at the top")
	await key(KEY_ENTER)
	check(menu.page_name == "about", "back")
	await key(KEY_ESCAPE)
	check(menu.page_name == "title", "back to the title")
	menu.close()


func test_pause() -> void:
	await use(Scenes.night(3, "a", false, 3.0))
	flash = 0
	out.clear()
	await wait(0.05)
	await key(KEY_ESCAPE)
	await wait(0.1)
	check(menu.page_name == "pause" and flash == 1, "Esc pauses")
	await key(KEY_ESCAPE)
	await wait(0.1)
	check(out == ["resume"] and not menu.is_open() and flash == 1, "Esc goes on, once")
	menu.open_pause()
	menu.close()
	check(menu.is_open(), "still counted as open in the frame it closes")
	await get_tree().process_frame
	await get_tree().process_frame
	check(not menu.is_open(), "closed in the next")
	menu.open_pause()
	await wait(0.1)
	out.clear()
	await click(middle(menu.page, "resume"))
	check(out == ["resume"], "resume by mouse")
	menu.open_pause()
	await wait(0.1)
	out.clear()
	await click(middle(menu.page, "to_title"))
	check(out.is_empty() and not menu.page.asking.is_empty(), "leaving asks first")
	await click(middle(menu.page, "no"))
	check(menu.page_name == "pause" and out.is_empty(), "stay")
	await click(middle(menu.page, "to_title"))
	await click(middle(menu.page, "yes"))
	check(out == ["to_title"] and menu.page_name == "title", "to the title")
	menu.open_pause()
	await wait(0.1)
	out.clear()
	menu.page.focus("quit")
	await key(KEY_E)
	await key(KEY_LEFT)
	await key(KEY_E)
	check(out == ["quit"], "quit")


func test_pause_over_sheet() -> void:
	## Losing the window focus pauses even while a sheet is open; only the menu may listen then.
	await use(Scenes.dawn(3, ["you", "man"], "a"))
	w.flags.rolled = true
	await sheet("plan")
	menu.open_pause()
	await wait(0.1)
	var under := hud.panel.focused()
	await key(KEY_DOWN)
	check(hud.panel.focused() == under and menu.page.focused() != "resume", "the sheet below does not hear the keys")
	await click(middle(hud.panel, "plan:end"))
	check(out.is_empty(), "nor the mouse")
	menu.page.focus("resume")
	await key(KEY_E)
	await wait(0.1)
	check(out == ["resume"] and hud.panel_name == "plan", "back to the sheet")
	out.clear()
	await key(KEY_ENTER)
	check(out == ["pick plan:cen"], "which works again")
	await shut("the blackboard")


func _stamp(slot: String, at: int) -> void:
	## Two saves of one test second have the same time; this sets them apart.
	Saves.settle()
	var path := "%s/%s.json" % [Saves.dir, slot]
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	d.saved_at = at
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()


func _offer(world: World) -> Array:
	## What the page after falling offers to load, top to bottom.
	menu.open_down(world)
	await wait(0.1)
	var said := []
	for s: Dictionary in menu.page.spots:
		if String(s.id).begins_with("load:") and s.on:
			said.append([s.id, s.label])
	check(said.is_empty() or menu.page.focused() == said[0][0], "the first save is under the cursor")
	menu.close()
	return said


func test_down() -> void:
	await use(Scenes.night(21, "a", false, 3.0))
	w.player.hp = 0
	Saves.write("crisis", Scenes.night(21, "a", false, 1.0))
	for q: Array in [["load:crisis", "load crisis"], ["again", "new 21"], ["to_title", "to_title"]]:
		menu.open_down(w)
		await wait(0.1)
		check(menu.page_name == "down" and menu.page.focused() == "load:crisis", "after falling")
		out.clear()
		await key(KEY_ESCAPE)
		check(menu.page_name == "down", "Esc does not skip the choice")
		if q[0] == "again":
			await key(KEY_DOWN)
			await key(KEY_E)
		else:
			await click(middle(menu.page, q[0]))
		check(out == [q[1]], "after falling: " + q[0])
		menu.close()
	# from the second day on both saves of this run, the newest first
	var d := Words.DOWN
	var older := Scenes.dawn(21, ["you"], "a")
	Saves.write("dawn", older)
	_stamp("crisis", 1000)
	_stamp("dawn", 500)
	check(await _offer(w) == [["load:crisis", d.to_first]], "on the first day only the one from before the blackout")
	var later := Scenes.dawn(21, ["you", "man"], "a")
	later.day = 2
	Saves.write("dawn", later)
	_stamp("dawn", 2000)
	check(await _offer(later) == [["load:dawn", d.to_dawn], ["load:crisis", d.to_first]], "after the roll call that morning comes first")
	later.clock = Days.DUSK
	Saves.write("crisis", later)
	_stamp("crisis", 3000)
	check(await _offer(later) == [["load:crisis", "回到天黑前"], ["load:dawn", "回到早上"]], "after dusk the dusk comes first and the morning second")
	menu.open_down(later)
	await wait(0.1)
	check(String(menu.page.spots[1].note).contains("還有一整天可以準備"), "the morning says there is a whole day left")
	out.clear()
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	check(out == ["load dawn"], "the second button loads the morning")
	menu.open_down(later)
	await wait(0.1)
	out.clear()
	await key(KEY_DOWN)
	await key(KEY_UP)
	await key(KEY_ENTER)
	check(out == ["load crisis"], "the first button loads the dusk")
	menu.open_down(later)
	await wait(0.1)
	out.clear()
	await click(middle(menu.page, "load:dawn"))
	check(out == ["load dawn"], "and so does the mouse")
	menu.close()
	later.day = 3
	Saves.write("dawn", later)
	_stamp("dawn", 4000)
	check((await _offer(later))[0][0] == "load:dawn", "and the next morning the new one leads again")
	# a world taken from the game before this one
	Saves.new_run()
	Saves.write("crisis", Scenes.night(27, "b", true, 1.0))
	check(await _offer(later) == [["load:last_dawn", d.to_dawn], ["load:last_crisis", d.to_dusk]], "a save of another run is never offered")
	for slot: String in Saves.SLOTS:
		Saves.discard(slot)
	menu.open_down(w)
	await wait(0.1)
	check(not menu.page.find("load:crisis").on and menu.page.focused() == "again", "without a save the second choice comes first")
	menu.close()
