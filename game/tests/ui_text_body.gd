extends Node
## Every sheet, menu page and HUD line with the longest words the game can put there, once
## with the normal keys and once with long key names. Looks for text that leaves the window or
## its sheet, text on top of other text, prompts that cover the player, and characters a font
## does not have. "++ odd" checks four unusual window sizes instead of the usual ones.

const USUAL := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const ODD := [Vector2i(1366, 768), Vector2i(1280, 700), Vector2i(1920, 1200), Vector2i(3440, 1440)]
const KEEP := "D:/AI-Workspace/scratch/RollCall/ui/test_text"

var box: SubViewport
var hud: Hud
var menu: Menu
var view: UiFakeView
var bad := 0
var drawn := 0
var tight := {}            ## smallest gap to the edge of the window, per place
var where := ""
var _worlds := {}          ## making one takes seconds of simulation, so they are shared


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(KEEP)
	Settings.path = KEEP + "/settings.json"
	DirAccess.remove_absolute(Settings.path)
	Settings.reload()
	Saves.dir = KEEP + "/saves"
	_all()


func _all() -> void:
	_glyphs()
	for size: Vector2i in (ODD if "odd" in OS.get_cmdline_user_args() else USUAL):
		for longest: bool in [false, true]:
			await _build(size, longest)
			for m in get_script().get_script_method_list():
				var n: String = m.name
				if n.begins_with("look_"):
					await call(n)
			box.queue_free()
			await get_tree().process_frame
		print("%-12s %d design px grid, %dx%d, %d texts so far" % ["%dx%d" % [size.x, size.y], UiLook.u, UiLook.size.x, UiLook.size.y, drawn])
	Settings.reset_keys()
	var list := tight.keys()
	list.sort_custom(func(a: String, b: String) -> bool: return tight[a][0] < tight[b][0])
	print("closest to the edge of the window:")
	for k: String in list.slice(0, 5):
		print("   %.1f px  %s  %s" % [tight[k][0], k, tight[k][1]])
	print("ui text: %d texts checked, %d problems" % [drawn, bad])
	get_tree().quit(1 if bad > 0 else 0)


func _build(size: Vector2i, longest: bool) -> void:
	box = SubViewport.new()
	box.size = size
	add_child(box)
	view = UiFakeView.new()
	box.add_child(view)
	view.visible = false            # only asked where things are
	hud = Hud.new()
	box.add_child(hud)
	menu = Menu.new()
	box.add_child(menu)
	Settings.reset_keys()
	if longest:            # keys with long names everywhere
		var codes := [KEY_PAGEUP, KEY_PAGEDOWN, KEY_SCROLLLOCK, KEY_BACKSPACE, KEY_CAPSLOCK, KEY_KP_ENTER, KEY_PRINT, KEY_KP_MULTIPLY, KEY_KP_SUBTRACT,
			KEY_KP_ADD, KEY_KP_PERIOD, KEY_NUMLOCK, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_SEMICOLON, KEY_APOSTROPHE, KEY_BACKSLASH, KEY_QUOTELEFT]
		for i in Words.ACTION.size():
			var e := InputEventKey.new()
			e.pressed = true
			e.physical_keycode = codes[i % codes.size()]
			if Words.ACTION[i][0] != "pause":
				Settings.rebind(Words.ACTION[i][0], e)
	await get_tree().process_frame


func wrong(what: String) -> void:
	bad += 1
	if bad <= 60:
		print("  WRONG  %dx%d %s: %s" % [box.size.x, box.size.y, where, what])


# --------------------------------------------------------------------------
# Looking
# --------------------------------------------------------------------------
func shoot(frames := 1) -> Array:
	## Everything written in one fresh frame: [text, rect in design px of the window]
	for i in frames:
		await get_tree().process_frame
	UiPen.watch = true
	UiPen.seen.clear()
	_again(hud)
	_again(menu)
	await get_tree().process_frame
	UiPen.watch = false
	var out: Array = []
	var known := {}
	for q: Array in UiPen.seen:
		var n: CanvasItem = q[0]
		if n == null or not n.is_visible_in_tree() or String(q[1]).strip_edges() == "":
			continue
		var r: Rect2 = q[2]
		r.position += n.get_global_transform().origin / UiLook.u
		var tag := "%s %s" % [q[1], r]
		if not known.has(tag):
			known[tag] = true
			out.append([q[1], r])
	UiPen.seen.clear()
	drawn += out.size()
	return out


func _again(n: Node) -> void:
	if n is CanvasItem:
		(n as CanvasItem).queue_redraw()
	for k in n.get_children():
		_again(k)


func judge(list: Array, sheet := Rect2()) -> void:
	var win := Rect2(Vector2.ZERO, UiLook.size)
	for q: Array in list:
		var r: Rect2 = q[1]
		var gap := minf(minf(r.position.x, r.position.y), minf(win.end.x - r.end.x, win.end.y - r.end.y))
		if not tight.has(where) or gap < tight[where][0]:
			tight[where] = [gap, q[0]]
		if gap < 4.0:
			wrong("\"%s\" %.0f px from the edge of the window" % [q[0], gap])
		if sheet.has_area() and r.position.y < win.end.y - 26.0 and not sheet.grow(-6.0).encloses(r):
			wrong("\"%s\" leaves its sheet %s" % [q[0], r])
	for i in list.size():
		for j in i:
			var both: Rect2 = (list[i][1] as Rect2).intersection(list[j][1])
			if both.size.x > 2.0 and both.size.y > 3.0:
				wrong("\"%s\" and \"%s\" overlap by %.0fx%.0f" % [list[j][0], list[i][0], both.size.x, both.size.y])


func sheet_of(p: UiPage) -> Rect2:
	return Rect2() if p.full or p == menu.page and menu.page_name == "load" else Rect2(p.base, p.extent)


# --------------------------------------------------------------------------
# Characters
# --------------------------------------------------------------------------
func _glyphs() -> void:
	where = "fonts"
	box = SubViewport.new()
	var all := {}
	for file: String in ["res://src/ui/words.gd", "res://src/core/lines.gd"]:
		_collect((load(file) as GDScript).get_script_constant_map(), all)
	var campus := World.fresh(1).campus
	for z: Dictionary in campus.data.zones:
		_collect(campus.zone_name(z.id), all)
	for a: String in Settings.BINDS:
		_collect(Settings.label(a), all)
	var pix := ""
	var pen := ""
	for ch: String in all:
		if ch in "|\n{}" or ch.unicode_at(0) < 33:
			continue
		if not UiLook.pix().has_char(ch.unicode_at(0)):
			pix += ch
		if not UiLook.pen().has_char(ch.unicode_at(0)):
			pen += ch
	print("%d different characters; missing from Cubic 11: [%s]  from Iansui: [%s]" % [all.size(), pix, pen])
	if pix + pen != "":
		wrong("characters without a glyph")
	box.free()


func _collect(v: Variant, into: Dictionary) -> void:
	if v is String:
		for ch: String in v:
			into[ch] = true
	elif v is Dictionary:
		for k: Variant in v:
			_collect(v[k], into)
	elif v is Array:
		for k: Variant in v:
			_collect(k, into)


# --------------------------------------------------------------------------
# The longest day anybody could have
# --------------------------------------------------------------------------
func far_zone(w: World) -> String:
	var best := "base"
	for z: Dictionary in w.campus.data.zones:
		if w.campus.zone_name(z.id).length() > w.campus.zone_name(best).length():
			best = z.id
	return best


func hard(home: Array) -> World:
	if not _worlds.has(home.size()):
		_worlds[home.size()] = _hard(home)
	return _worlds[home.size()]


func _hard(home: Array) -> World:
	var w := Scenes.dawn(9999, home, "a")
	w.flags.rolled = true
	var z := far_zone(w)
	for m: Mate in w.mates.values():
		if not m.id in home:
			m.last_place = z
			m.last_clock = 1438.0
	w.log_book.clear()
	var args := {"place": z, "early": false, "from": "man", "what": "supplies", "how": "supplies", "left": 29.6, "with": 3, "lamp": false, "song": false}
	var keys := ["placed", "did_clear", "did_cen", "did_power", "finished_early", "home_cen", "home_you", "home_man", "cen_asked", "chorus", "storm", "corridor_cleared",
		"evacuated", "rested", "slept", "got_key", "breakfast", "plan", "horn", "found_cen", "found_you", "found_man", "done", "took_battery",
		"fetched_cen", "fetched_you", "fetched_man", "battery_home", "cooked", "side_door", "used_key", "carried_man", "hot_meal", "bandaged", "used_kit",
		"found_supplies", "sent_home_cen", "sent_home_you", "sent_home_man", "you_pushed", "fled_cen", "fled_you", "fled_man", "wrapped", "cen_hid"]
	for i in keys.size():
		var e := {"key": keys[i], "clock": 1080.0 + i * 7}
		e.merge(args)
		if keys[i] == "placed":
			e.place = "a"
		w.log_book.append(e)
	return w


func open(w: World, name: String, who := "") -> void:
	where = name + (" " + who if who != "" else "")
	hud.bind(w)
	view.look(w)
	hud.panel = null
	hud._open(name, {"who": who})
	hud.panel.t = 5.0
	hud.panel.step(0.01)


func look_sheets() -> void:
	var away := hard([])
	for name: String in ["book", "plan", "recap", "duty", "intercom"]:
		open(away, name)
		if name == "book":
			for page: int in hud.panel._pages.size():
				hud.panel._page = page
				hud.panel._refit()
				where = "book %d" % page
				judge(await shoot(), sheet_of(hud.panel))
		judge(await shoot(), sheet_of(hud.panel))
	open(away, "duty")
	hud.panel._choose(hud.panel.find("finish"))
	hud.panel.question(Words.fill(Words.DUTY.ask, 2), "x", Words.DUTY.yes, Words.DUTY.no)
	where = "duty question"
	var list: Array = (await shoot()).filter(func(q: Array) -> bool: return (q[1] as Rect2).intersects(_slip()))
	judge(list.slice(-5))
	for who: String in ["cen", "you", "man"]:
		open(away, "clue", who)
		judge(await shoot(), sheet_of(hud.panel))
	for who: String in ["man", "you", "cen", "none"]:
		open(away, "breakfast", who)
		judge(await shoot(), sheet_of(hud.panel))
	var together := hard(["cen", "you", "man"])
	together.flags.has_key = true
	for name: String in ["book", "plan", "recap", "intercom"]:
		open(together, name)
		where += " all home"
		judge(await shoot(), sheet_of(hud.panel))
	hud._drop_panel()


func _slip() -> Rect2:
	return Rect2((Vector2(UiLook.size) - Vector2(300, 126)) / 2.0, Vector2(300, 126))


func look_menu() -> void:
	for slot: String in Saves.SLOTS:
		Saves.discard(slot)
	Saves.write("crisis", hard(["cen", "you", "man"]))
	Saves.write("dawn", hard(["cen", "you", "man"]))
	Saves.write("quick", hard(["cen", "you", "man"]))
	Saves.new_run()
	Saves.write("crisis", hard(["cen", "you", "man"]))
	var fallen := calm()
	hud.visible = false
	for name: String in ["title", "pause", "set", "keys", "about", "licence", "load", "down"]:
		menu._world = fallen
		menu._world.flags.down_place = far_zone(menu._world)
		menu._world.flags.down_clock = 1438.0
		menu._under.clear()
		menu._show(name)
		where = name
		menu.page.t = 5.0
		judge(await shoot(), sheet_of(menu.page))
		match name:
			"load":
				for why: String in Words.LOAD_BAD:
					for q: Dictionary in menu.page._cards:
						q.ok = false
						q.why = why
					where = "load " + why
					menu.page._note = Words.LOAD.failed
					judge(await shoot(1), sheet_of(menu.page))
			"set":
				for s in menu.page.spots:
					menu.page.focus(s.id)
					where = "set " + s.id
					judge(await shoot(1), sheet_of(menu.page))
			"keys":
				for a: Array in Words.ACTION:
					for b: Array in Words.ACTION:
						if a != b and (a[1] as String).length() + (b[1] as String).length() > 9:
							menu.page._tell(Words.fill(Words.KEYSET.taken, UiLook.key(a[0]), b[1], UiLook.key(b[0])), true)
							where = "keys " + a[0] + " " + b[0]
							judge(await shoot(0), sheet_of(menu.page))
				menu.page._wait = "use"
				menu.page._note = ""
				where = "keys waiting"
				judge(await shoot(), sheet_of(menu.page))
			"pause":
				for s: String in [Words.MENU.ask_title, Words.MENU.ask_quit]:
					menu.page.question(s, "x", Words.MENU.yes, Words.MENU.no)
					where = "pause question"
					judge(await shoot())
			"title", "down":
				menu.page.failed("x")
				where = name + " failed"
				judge(await shoot())
	menu.close()
	hud.visible = true


# --------------------------------------------------------------------------
# HUD
# --------------------------------------------------------------------------
func run(w: World, seconds: float) -> void:
	for i in int(seconds * 30.0):
		var ev := w.events.duplicate()
		w.events.clear()
		hud.consume(ev, w, view)
		hud.frame(w, view, 1.0 / 30.0)


func calm(phase := "night") -> World:
	if not _worlds.has(phase):
		_worlds[phase] = Scenes.night(9999, "a", false, 2.0) if phase == "night" else Scenes.day(9999, "a", 1.0)
	var w: World = _worlds[phase]
	w.sick.clear()
	w.events.clear()
	hud.bind(w)
	hud._drop_panel()
	hud.top._card_t = 99.0
	for k: String in Words.HINT:
		hud.hint.learned[k] = true
	view.look(w)
	return w


func look_talk() -> void:
	## All lines at once would take minutes, so each pair goes straight into the two strips.
	var w := calm()
	var keys := Lines.SAY.keys()
	for i in range(0, keys.size(), 2):
		hud.talk.clear()
		for k: String in [keys[i], keys[mini(i + 1, keys.size() - 1)]]:
			var who: String = k.get_slice("_", 0)
			hud.talk.hear("pa" if who == "announce" else (who if Lines.NAMES.has(who) else "you"), k, "pa" if who == "announce" else "radio")
		run(w, 0.4)
		where = "subtitle " + keys[i]
		judge(await shoot(0))
		for r in hud.talk.rows:
			if r.lines.size() > 2:
				wrong("%d lines in one subtitle" % r.lines.size())
	hud.talk.clear()


func look_top() -> void:
	var w := calm()
	var texts: Array = Words.NOTICE.values() + Words.SLOT.values() + Words.SAVED_BAD.values() + [Words.LOADED_BACKUP, Words.SLOT_NONE,
		Words.fill(Words.SLOT_LEFT, 2), Words.fill(Words.PLAN_SET, Words.PLAN.supplies), Words.fill(Words.HORN_ON, "雨棚"), Words.fill(Words.DOOR_BROKEN, "教室側門")]
	for s: String in texts:
		w.clock += 6.0
		hud.top._news_t = 99.0
		hud.top._news.snap(0.0)
		hud.top._queue.clear()
		hud.top.news(s)
		hud.top.near(s)
		hud.top.saved("")
		hud.top.show_goal()
		run(w, 0.4)
		where = "news " + s
		judge(await shoot(0))
	for g: String in Lines.GOAL:      # the longest objective next to the clock and the widest news
		var parts := UiLook.parts(Lines.GOAL[g], 2)
		if 12 + UiLook.parts_width(parts) + 21 > UiLook.size.x - 12 - 45 - 8:
			wrong("objective %s reaches the clock" % g)
	for phase: String in Words.TITLE:
		hud.top.clear()
		hud.top.title(phase)
		run(w, 0.5)
		where = "title card " + phase
		judge(await shoot(0))
	hud.top.clear()


func look_remote() -> void:
	var w := calm()
	for why: String in ["no_socket", "no_battery", "dead"]:
		hud.remote.complain(why)
		run(w, 0.3)
		where = "remote " + why
		judge(await shoot(0))
		if hud.remote.shown < 0.5:
			wrong("the remote is not there")
	hud.remote._why_t = 0.0
	var sp := w.speaker()
	for at: float in [0.0, 0.2, 3.0, 5.5, 13.5, 20.0, 27.0]:
		sp.song = at
		sp.playing = at > 0.0
		run(w, 0.3)
		where = "remote at %.1f" % at
		judge(await shoot(0))
	sp.playing = false


func look_hints() -> void:
	var w := calm()
	for k: String in Words.HINT:
		hud.hint._now = k
		hud.hint._t = 0.0
		hud.hint._look = 999
		hud.hint._said = ""
		hud.hint.want = 1.0
		for i in 12:
			hud.hint._look = 999
			hud.hint.frame(w, 1.0 / 30.0)
		where = "hint " + k
		judge(await shoot(0))
	hud.hint.clear()


func look_prompts() -> void:
	## Every prompt with the player and the target anywhere on the campus: on screen, and
	## never on top of the player.
	var w := calm()
	var p := hud.prompt
	var n := 0
	var least := INF
	for key: String in Lines.ACT:
		for far: Vector2 in [Vector2(14, 0), Vector2(-14, 0), Vector2(0, 14), Vector2(0, -16)]:
			n += 1
			w.player.pos = Vector2(40 + (n * 137) % 1330, 60 + (n * 211) % 710)
			view.look(w)
			var hold: bool = key in ["push_speaker", "push_cart", "push_table", "brace", "sleep", "sleep_away"]
			var info := {"id": "bed", "pos": w.player.pos + far, "tap": "" if hold else "x", "hold": "x", "text": "" if hold else key,
				"text2": key if hold else "push_speaker", "arg": 30}
			if key == "sleep_no":
				info.arg = "door"
			p._kind = ["speaker", "cart", "table", "mate", "door", "spot", "small"][n % 7]
			p._to = info.pos
			p._at = info.pos
			p._many = true
			p._rows = p._offer(w, info)
			p._resize()
			p._place(w, view, [] as Array[Rect2])
			var u := float(UiLook.u)
			var win := Rect2(Vector2.ZERO, Vector2(UiLook.size) * u)
			where = "prompt " + key
			if not win.encloses(p.rect):
				wrong("leaves the window %s" % p.rect)
			var me := view.to_screen(w.player.pos)
			var z := view.zoom()
			var core := Rect2(me.x - 7.0 * z, me.y - 32.0 * z, 14.0 * z, 32.0 * z)
			var both := core.intersection(p.rect)
			if both.has_area():
				wrong("covers the player by %.0fx%.0f at %s, target %s" % [both.size.x, both.size.y, w.player.pos, far])
			least = minf(least, UiLook.size.x - p._box.x)
			for r: Dictionary in p._rows:
				if r.w > 330:
					wrong("strip %d px wide" % r.w)
	p.clear()
