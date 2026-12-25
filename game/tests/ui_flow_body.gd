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


func _ready() -> void:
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
	for m in get_script().get_script_method_list():
		var n: String = m.name
		if n.begins_with("test_"):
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
	for who: String in ["man", "you", "cen", "none"]:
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
	await click(middle(hud.panel, "plan:end"))
	check(out == ["pick plan:end"], "end of the day by mouse")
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
	for slot: String in Saves.SLOTS:
		Saves.discard(slot)
	menu.open_down(w)
	await wait(0.1)
	check(not menu.page.find("load:crisis").on and menu.page.focused() == "again", "without a save the second choice comes first")
	menu.close()
