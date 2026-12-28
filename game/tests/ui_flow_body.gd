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
	menu.new_eve.connect(func(n: int) -> void:
		out.append("eve %d" % n)
		menu.close())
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
	check((load("res://src/ui/panel_talk.gd") as GDScript).fill("{who} 還有 {n} 個，按 {use}", {"who": "李晨恩", "n": 3}) == "李晨恩 還有 3 個，按 " + UiLook.key("use"), "args and keys are filled in")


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
	await key(KEY_0)
	check(p._level == 0, "0 the cellars")
	await key(KEY_1)
	await click(middle(p, "page:e"))
	check(p._page == 1 and not p.find("place:dorm").is_empty(), "the tab turns to the dormitory")
	await click(middle(p, "page:e"))
	check(p._page == 2 and not p.find("place:sci").is_empty(), "and once more to the new campus")
	await click(middle(p, "page:w"))
	await click(middle(p, "page:w"))
	check(p._page == 0, "and back")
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
	check(hud.mutter.bits.size() <= 6 and hud.mutter.bits.size() > 0, "at most six at once (%d)" % hud.mutter.bits.size())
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


func test_mutter_crowd() -> void:
	## A square full of people who all have something to say: screams first, then the nearest.
	await use(Scenes.day(3, "a", 1.0))
	view.look(w, w.player.pos)
	var list: Array[Passer] = []
	for q in w.crowd:
		if list.size() < 40:
			list.append(q)
	check(list.size() == 40, "forty people (%d)" % list.size())
	for i in 40:                 # the farthest speak first and would fill every place
		list[i].pos = w.player.pos + Vector2.from_angle(i * 1.7) * (240.0 - i * 5.0)
		hud.mutter.hear(w, list[i].id, "scream0" if i in [3, 4] else "chat4", "scream" if i in [3, 4] else "mutter", list[i].pos)
	var who := hud.mutter.bits.map(func(b: UiBit) -> String: return b.who)
	check(who.size() == 6, "six at most (%d)" % who.size())
	check(list[3].id in who and list[4].id in who, "both screams stay, far as they are")
	for i in [36, 37, 38, 39]:
		check(list[i].id in who, "the nearest are heard: %d" % i)
	hud.mutter.hear(w, list[0].id, "chat4", "mutter", list[0].pos)
	check(not list[0].id in hud.mutter.bits.map(func(b: UiBit) -> String: return b.who), "somebody far away does not push in")
	hud.mutter.hear(w, list[0].id, "no_such_line", "scream", list[0].pos)
	check(hud.mutter.bits.all(func(b: UiBit) -> bool: return b.text != "no_such_line"), "a key is never shown")


func _night(seed_number := 3) -> void:
	await use(Scenes.night(seed_number, "a", false, 3.0))
	w.sick.clear()
	hud.hint.learned.clear()
	for k: String in Words.HINT:
		hud.hint.learned[k] = true
	hud.top._card_t = 99.0


func _hands() -> Array:
	return hud.body._hands.items.map(func(q: Dictionary) -> String: return q.icon)


func test_first() -> void:
	## A friend played it and walked a whole round before they noticed that there was something to do.
	await use(World.eve(4))
	hud.hint.learned.clear()
	hud._talks.clear()
	hud._drop_panel()
	hud.top._card_t = 0.0
	await wait(2.0)
	check(hud.top._goal_t < 0.2 and hud.top._goal.shown < 0.05, "what the title card hides does not count as read (%.1f s)" % hud.top._goal_t)
	check(hud.hint._now == "move", "a new game first says how to walk (%s)" % hud.hint._now)
	await wait(1.6)
	check(hud.top._goal.shown > 0.9 and hud.top._last_goal.begins_with("eve_book"), "then the task is there")
	w.player.walked += 60.0
	await wait(1.6)
	check(hud.hint._now == "map", "then where to look it up: the map (%s)" % hud.hint._now)
	hud.top._goal_t = 90.0
	hud.hint.done("map")
	await wait(1.6)
	check(hud.hint._now == "tasks", "and the list (%s)" % hud.hint._now)
	check(hud.top._goal.shown > 0.9, "a minute and a half later the task is still there")
	Eve.state(w).step = Eve.BACK
	await wait(0.5)
	check(hud.top._last_goal.begins_with("eve_bed") and hud.top._goal.want == 1.0, "and gives way to the next one when it is done")


func test_ext() -> void:
	await _night()
	hud.hint.learned.erase("ext")
	w.fires.clear()
	var th := Items.spawn(w, "ext", w.player.pos)
	th.charge = 1.0
	Act.take(w, th)
	await wait(1.6)
	check(Items.worn(w, "weapon") == th and "item_ext" in _hands(), "the extinguisher is in the hand slot")
	var q: Dictionary = hud.body._hands.items[0]
	check(q.gauge and is_equal_approx(q.bar, 1.0), "with a full gauge")
	check(hud.hint._now == "ext" and hud.hint._parts.any(func(p: Array) -> bool: return p[0] == "k" and p[1] == "strike"), "the first time a hint says which key (%s)" % hud.hint._now)
	th.charge = 0.4
	await wait(0.1)
	check(is_equal_approx(hud.body._hands.items[0].bar, 0.4), "the gauge follows the charge, not the metal")
	th.charge = 0.0
	w.events.append({"e": "spray_empty", "pos": w.player.pos})
	await wait(0.15)
	check(hud.top._near.text == "空了，還能拿來砸" and hud.top._near.want == 1.0, "empty: it says what it is still good for")
	q = hud.body._hands.items[0]
	check(not q.gauge and is_equal_approx(q.bar, th.hp / Items.full("ext")), "and shows how long the metal lasts")
	check(hud.hint.learned.has("ext") and hud.hint._now != "ext", "the hint does not come back")
	check(Words.act("ext") == "拿滅火器" and Words.act("no_such_prompt") == Words.USE_ANY, "the red box has a prompt, and an unknown one no key")


func test_pa() -> void:
	await use(Scenes.day(3, "a", 1.0))
	hud.top._card_t = 99.0
	await wait(0.3)
	w.events.append({"e": "fair_pa", "key": "calm_1", "pos": w.player.pos})
	await wait(0.4)
	check(hud.pa.shown > 0.9 and not hud.pa._loud and hud.pa._box.x < 215 and hud.pa._box.y < 40, "in the afternoon a small slip")
	check(hud.pa.position.x > UiLook.size.x * UiLook.u * 0.6, "at the side of the picture")
	check(not hud.blocks_game(), "that nobody has to read")
	await wait(5.5)
	check(hud.pa.shown == 0.0, "gone by itself")
	w.events.append({"e": "fair_pa", "key": "nothing", "pos": w.player.pos})
	await wait(0.2)
	check(hud.pa.shown == 0.0, "an unknown key says nothing")
	hud.talk.hear("cen", "cen_hungry", "near")
	hud.top.title("siren")
	w.events.append({"e": "fair_pa", "key": "wrong_0", "pos": w.player.pos})
	await wait(0.5)
	check(hud.pa.shown == 0.0, "the wrong one waits for the title to go")
	await wait(3.0)
	check(hud.pa.shown > 0.9 and hud.pa._loud, "then it is there, large")
	var r := Rect2(hud.pa.position, Vector2(hud.pa._box) * UiLook.u)
	for s in hud.talk.rows:
		check(not r.intersects(Rect2(s.position, Vector2(s.box) * UiLook.u)), "clear of the subtitles")
	check(hud.prompt.rect.size == Vector2.ZERO or not r.intersects(hud.prompt.rect), "and of the prompt")
	check(hud._busy.any(func(o: Rect2) -> bool: return o.encloses(r)), "prompts and bubbles are told where it is")
	w.events.append({"e": "dialog", "id": "start", "pos": Vector2.ZERO})
	await wait(0.5)
	check(hud.panel_name == "talk" and not hud._play.visible, "a conversation has the screen to itself")


func test_cradle() -> void:
	await _night()
	hud.hint.learned.erase("baby")
	w.flags.baby = {"state": "held", "hush": 0.9, "t": 0.0, "beat": 0.0, "near": 0.0}
	w.player.cradle = true
	await wait(1.0)
	var c: UiBit = hud.body._cradle
	check(c.shown > 0.9 and c.mood == "calm", "it sleeps")
	check(hud.hint._now == "baby", "how to hold it is said once (%s)" % hud.hint._now)
	check(not "item_can" in _hands(), "nothing to throw while both arms are full")
	w.flags.baby.hush = 0.45
	await wait(0.1)
	check(c.mood == "restless", "it stirs before it cries")
	w.flags.baby.hush = 0.1
	await wait(0.1)
	check(c.mood == "cry", "it cries")
	for q in Words.CRADLE.values():
		check(not String(q).contains("0"), "no numbers")
	w.events.append({"e": "full", "why": "baby", "pos": w.player.pos})
	await wait(0.1)
	check(hud.top._near.text == Lines.WHY.baby, "why the hands are full")
	w.events.append({"e": "heard", "kind": "baby", "pos": w.player.pos, "level": 20.0, "src": "baby"})
	await wait(0.1)
	check(hud.ears.marks.is_empty(), "no mark for the child in one's own arms")
	for k: String in ["baby_take", "baby_lay", "baby_soothe"]:
		check(Lines.ACT.has(k), "prompt " + k)
	for k: String in ["baby_take", "baby_soothe"]:
		check(Words.BUSY.has(k), "what the hands are doing: " + k)
	await wait(9.0)
	check(hud.hint.learned.has("baby"), "the hint has been read")
	w.player.cradle = false
	w.flags.baby.state = "home"
	await wait(0.4)
	check(c.shown == 0.0, "put down, the meter goes")
	w.events.append({"e": "heard", "kind": "baby", "pos": w.player.pos + Vector2(900, 0), "level": 9.0, "src": "baby"})
	await wait(0.1)
	check(hud.ears.marks.any(func(m: UiBit) -> bool: return m.kind == "baby" and m.word == "嬰兒哭聲"), "crying somewhere else is on the edge")


func test_firsts() -> void:
	## What nobody can know: once each, and never with the hints switched off.
	await _night()
	for k: String in ["alarm", "blind", "fire"]:
		hud.hint.learned.erase(k)
	w.fires.clear()
	w.events.append({"e": "car_alarm", "id": "x", "on": true, "pos": w.player.pos + Vector2(300, 0)})
	await wait(1.4)
	check(hud.hint._now == "alarm", "the car (%s)" % hud.hint._now)
	await wait(5.6)
	check(hud.hint.learned.has("alarm") and hud.hint._now == "", "said once")
	w.events.append({"e": "car_alarm", "id": "x", "on": true, "pos": w.player.pos})
	await wait(1.4)
	check(hud.hint._now == "", "and not again")
	w.events.append({"e": "sick_blind", "n": 1, "pos": w.player.pos})
	await wait(1.0)
	check(hud.hint._now == "blind", "the powder (%s)" % hud.hint._now)
	hud.hint.done("blind")
	var f := Fire.new()
	f.id = "t"
	for i in 16:                 # on a side where nothing stands in between
		f.pos = w.player.pos + Vector2.from_angle(i * TAU / 16.0) * 80.0
		if hud.hint._lit(w, f):
			break
	f.size = 0.6
	w.fires.append(f)
	await wait(1.4)
	check(hud.hint._now == "fire", "the fire (%s)" % hud.hint._now)
	var th := Items.spawn(w, "ext", w.player.pos)
	th.charge = 1.0
	Act.take(w, th)
	await wait(1.6)
	check(hud.hint._now == "fire_hold", "with the bottle in hand it says what to do (%s)" % hud.hint._now)
	w.events.append({"e": "fire_out", "by": "ext", "id": "t", "pos": f.pos})
	await wait(0.1)
	check(hud.hint.learned.has("fire"), "putting one out is proof enough")
	hud.hint.learned.erase("fire")
	Settings.data["hints"] = false
	await wait(2.0)
	check(hud.hint._now == "", "silent when hints are off")
	Settings.data.erase("hints")
	w.fires.clear()


func test_fair() -> void:
	await use(Scenes.dawn(3, ["you", "man"], "a"))
	w.flags.fair = {"all": 240, "out": 80, "seen_out": 41, "turned": 30, "down": 22}
	var s := UiFacts.fair(w)
	check(s.contains("240 人") and s.contains("你看見 41 人離開") and s.contains("不知道"), "what was seen, and that the rest is unknown: " + s)
	check(not s.contains("80") and not s.contains("30") and not s.contains("22") and not s.contains("死"), "nothing the player did not see")
	w.flags.fair.seen_out = 0
	check(not UiFacts.fair(w).contains(" 0 "), "nobody seen is said in words")
	w.flags.erase("fair")
	check(UiFacts.fair(w) == "", "an old save has no count")
	w.flags.fair = {"all": 240, "seen_out": 41}
	await sheet("recap")
	check(hud.panel._fair != "", "it is on the sheet")
	await key(KEY_ESCAPE)
	await shut("the summary")
	for k: String in ["suit_met", "suit_in", "suit_no"]:
		w.flags.erase(k)
	check(UiFacts.called(w, "suit") == Words.WHO.suit, "a stranger at first")
	w.flags.suit_in = true
	check(UiFacts.called(w, "suit") == Lines.NAMES.suit, "he told his name at the door")
	w.flags.suit_met = true
	check(UiFacts.called(w, "suit") == Words.WHO.suit, "but not to somebody who saw him")
	check(UiFacts.line(w, {"key": "suit_left", "n": 0}) != UiFacts.line(w, {"key": "suit_left", "n": 4}), "with or without what he took")


func test_keys_known() -> void:
	## Reads the simulation's own source: whatever it can send has words here.
	var src := ""
	for f in DirAccess.get_files_at("res://src/sim"):
		if f.ends_with(".gd"):
			src += FileAccess.get_file_as_string("res://src/sim/" + f)
	check(src.length() > 100000, "the source is there")
	await use(Scenes.dawn(3, ["you"], "a"))
	var re := RegEx.new()
	re.compile("w\\.note\\(\"([a-z0-9_]+)\"(?=[,)])")
	for m in re.search_all(src):
		var k := m.get_string(1)
		if k in ["done", "placed"]:            # by what it came to, checked with the sheets
			continue
		check(UiFacts.line(w, {"key": k, "clock": 700.0, "place": "clinic", "from": "man", "what": "cen", "n": 2, "left": 3.0, "with": 2}) != "", "the notebook knows " + k)
	for k: String in ["met_runner", "met_wailer", "met_breaker", "turned", "burnt"]:
		check(UiFacts.line(w, {"key": k, "clock": 700.0}) != "", "the notebook knows " + k)
	re.compile("start_work\\(w, \"([a-z_]+)\"")
	for m in re.search_all(src):
		check(Words.BUSY.has(m.get_string(1)), "busy with " + m.get_string(1))
	re.compile("noise\\((?:[^\"\\n]*), \"([a-z]+)\"")
	for m in re.search_all(src):
		check(Words.HEARD.has(m.get_string(1)), "a word for the sound " + m.get_string(1))
	for k: String in ["alarm", "wail", "baby"]:
		check(hud.ears.KIND.has(k), "a mark for the sound " + k)
	re.compile("\"why\": \"([a-z_]+)\"")
	for m in re.search_all(src):
		var k := m.get_string(1)
		check(Lines.WHY.has(k) or Words.NOTICE.has("song_" + k) or k in ["remote", "battery"], "a reason for " + k)      # those two are the player stopping the song
	re.compile("w\\.mutter\\([^,\\n]+, \"([a-z0-9_]+)\"[,)]")
	for m in re.search_all(src):
		check(Lines.mutter(m.get_string(1)) != m.get_string(1), "muttering " + m.get_string(1))
	re.compile("w\\.mutter\\([^\\n]*?\"([a-z0-9_]+)%d\"")          # and the numbered ones: at least the second of each
	for m in re.search_all(src):
		var k := m.get_string(1) + "1"
		check(Lines.mutter(k) != k, "muttering " + k)
	for key: String in ["eve_shut", "eve_no_book", "life_talk_0"]:
		hud.mutter.clear()
		hud.mutter.hear(w, "player", key, "mutter")
		check(hud.mutter.bits.size() == 1, "words over a head for " + key)
	re.compile("w\\.say\\(\"?[a-z._]+\"?, \"([a-z0-9_]+)\"[,)]")
	for m in re.search_all(src):
		check(Lines.SAY.has(m.get_string(1)), "saying " + m.get_string(1))
	var reach := FileAccess.get_file_as_string("res://src/sim/reach.gd")
	re.compile("_add\\(w, out, [^\\n]*?, \"([a-z_]+)\", \"([a-z_]+)\"(?=[,)])")
	for m in re.search_all(reach):
		check(Lines.ACT.has(m.get_string(2)), "a prompt for " + m.get_string(2))
	for k: String in Items.WEAPON.keys() + Items.WEAR.keys():
		check(Words.item(k)[0] != Words.SOMETHING, "a name for " + k)
	check(Words.name_of("nobody_known") == Words.SOMEBODY and Words.item("odd_thing")[0] == Words.SOMETHING, "unknown people and things keep their keys to themselves")


func test_map_bed() -> void:
	await _night()
	w.player.cradle = true
	await key(KEY_M)
	await wait(0.4)
	UiPen.watch = true
	UiPen.seen.clear()
	hud.panel.queue_redraw()
	await wait(0.1)
	check(UiPen.seen.any(func(q: Array) -> bool: return q[1] == Words.MAP.bed), "the map says where to put him down")
	w.player.cradle = false
	UiPen.seen.clear()
	hud.panel.queue_redraw()
	await wait(0.1)
	check(not UiPen.seen.any(func(q: Array) -> bool: return q[1] == Words.MAP.bed), "only while he is in one's arms")
	UiPen.watch = false
	await key(KEY_ESCAPE)
	await wait(0.3)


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
	check(menu.is_open() and menu.page.focused() == "eve", "without saves the first choice is the evening before")
	check(menu.page.find("load").is_empty(), "nothing to load is not offered")
	await key(KEY_ESCAPE)
	check(menu.is_open() and out.is_empty(), "Esc on the title does nothing")
	await key(KEY_ENTER)
	check(out == ["eve 0"] and menu.page == null, "the evening before")
	out.clear()
	menu.open_title()
	await wait(0.1)
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	check(out == ["new 0"] and menu.page == null, "straight to the festival")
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
