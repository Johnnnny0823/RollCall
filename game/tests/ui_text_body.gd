extends Node
## Every sheet, menu page and HUD line with the longest words the game can put there, once
## with the normal keys and once with long key names. Looks for text that leaves the window or
## its sheet, text on top of other text, prompts that cover the player, and characters a font
## does not have. "++ odd" checks four unusual window sizes instead of the usual ones, "++ 1920" one.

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
	var said := OS.get_cmdline_user_args()
	for size: Vector2i in (ODD if "odd" in said else USUAL):
		if not said.is_empty() and said[0] != "odd" and not str(size.x) in said:
			continue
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
		if not is_instance_valid(q[0]):
			continue
		var n: CanvasItem = q[0]
		if not n.is_visible_in_tree() or String(q[1]).strip_edges() == "" or _faint(n):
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


func _faint(n: Node) -> bool:
	## Faded out, by itself or with whatever it hangs from.
	var a := 1.0
	while n is CanvasItem:
		a *= (n as CanvasItem).modulate.a
		n = n.get_parent()
	return a < 0.05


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
			if both.size.x > 2.0 and both.size.y > 2.0:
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
	for file: String in ["res://src/ui/words.gd", "res://src/core/lines.gd", "res://src/core/talks.gd"]:
		_collect((load(file) as GDScript).get_script_constant_map(), all)
	var campus := World.fresh(1).campus
	for z: Dictionary in campus.data.zones:
		_collect(campus.zone_name(z.id), all)
	_collect(campus.data.places, all)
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
	Scenes.four = true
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
	var args := {"place": z, "early": false, "from": "man", "what": "supplies", "how": "supplies", "left": 29.6, "with": 3, "n": 14, "lamp": false, "song": false}
	var keys := ["placed", "did_clear", "did_cen", "did_power", "finished_early", "home_cen", "home_you", "home_man", "cen_asked", "chorus", "storm", "corridor_cleared",
		"evacuated", "rested", "slept", "got_key", "breakfast", "plan", "horn", "found_cen", "found_you", "found_man", "done", "took_battery",
		"fetched_cen", "fetched_you", "fetched_man", "battery_home", "cooked", "side_door", "used_key", "carried_man", "hot_meal", "bandaged", "used_kit",
		"found_supplies", "gate_opened", "made_pad", "met_zhe", "zhe_dark", "zhe_light", "met_stu", "fed_stu", "met_stu_c", "bus_story", "night_2", "slept_2", "roll_3", "plan_gear_2", "plan_lost_cen_2", "sent_home_cen", "sent_home_you", "sent_home_man", "you_pushed", "fled_cen", "fled_you", "fled_man", "wrapped", "cen_hid",
		"baby_heard", "baby_taken", "baby_home", "baby_gone", "suit_seen", "suit_no", "suit_in", "suit_out", "suit_left", "met_runner", "met_wailer", "met_breaker", "covered", "turned", "burnt"]
	w.flags.fair = {"all": 288, "seen_out": 188}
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
	for name: String in ["book", "plan", "tasks", "recap", "duty", "intercom"]:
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
	for who: String in ["man", "you", "cen", "none", "man_again", "you_hurt", "you_again"]:
		open(away, "breakfast", who)
		judge(await shoot(), sheet_of(hud.panel))
	var together := hard(["cen", "you", "man"])
	together.flags.has_key = true
	for name: String in ["book", "plan", "tasks", "recap", "intercom"]:
		open(together, name)
		where += " all home"
		judge(await shoot(), sheet_of(hud.panel))
	together.flags.net = "done"
	together.day = 2
	for name: String in ["book", "plan", "tasks", "recap"]:
		open(together, name)
		where += " with the info club"
		judge(await shoot(), sheet_of(hud.panel))
	for phase: String in ["dawn", "night"]:
		together.phase = phase
		for used: String in ["", "union"]:
			together.flags.net_call = used
			open(together, "intercom")
			where += " of the info club, %s" % phase
			judge(await shoot(), sheet_of(hud.panel))
	hud._drop_panel()


func look_dialogs() -> void:
	## Every line anybody says to the player's face, and every set of answers.
	var w := hard([])
	hud.bind(w)
	var ids := EveLines.TALK.keys() + Talks.T.keys() + Talks.ASK.keys()
	for k: String in Lines.SAY:
		if k.contains("_talk"):
			ids.append(k)
	var longest := 0
	for id: String in ids:
		hud.panel = null
		hud._talks.clear()
		hud._talks.append({"id": id})
		hud._next_talk()
		var p: UiPage = hud.panel
		if p == null:
			wrong("talk %s has nothing to say" % id)
			continue
		p.t = 5.0
		for page: int in p.pages.size():
			p.page = page
			p._start()
			p._n = p._all
			p._written()
			p._hop = 1.0
			where = "talk %s %d" % [id, page]
			longest = maxi(longest, p._all)
			var all := await shoot(0)
			judge(all)
			var sheet := Rect2(p.base, p.extent)
			for q: Array in all:         # the name and the answers sit above the page, the words on it
				var t: Rect2 = q[1]
				if t.position.y > sheet.position.y + 12 and not sheet.grow(-4.0).encloses(t):
					wrong("\"%s\" leaves the page" % q[0])
		if not Talks.choices(id).is_empty() and p.spots.size() != Talks.choices(id).size():
			wrong("not every answer is shown")
		p.free()
	hud.panel = null
	hud.panel_name = ""
	if longest < 20:
		wrong("no long line was among them")


func look_map() -> void:
	var w := hard([])
	w.day = 2
	w.flags.plan = "lab"
	w.flags.planned = true
	for id: String in w.doors:
		w.flags["tried_" + id] = true
	for id: String in Items.spots(w):
		w.flags["searched_" + id] = true
	open(w, "map")
	var p: UiPage = hud.panel
	for k: int in 12:
		var level := k % 4
		p._near = false
		p._page = k / 4
		p.turn(level)
		p._refit()
		for q: Dictionary in w.campus.data.places:
			if p.find("place:" + String(q.id)).is_empty():
				continue
			p._near = false
			p._page = k / 4
			p._refit()
			p.focus("place:" + String(q.id))
			p.moved()
			where = "map %d %s" % [level, q.id]
			var list := (await shoot(0)).filter(func(t: Array) -> bool: return not _in_plan(p, t[1]))
			judge(list, Rect2(p.base, p.extent))
			p.closer(Vector2(q.x + q.w / 2.0, q.y + q.h / 2.0))
			p._eye = p._to
			where += " close"
			judge(await shoot(0), Rect2(p.base, p.extent))
			p.away()
	for g: String in Lines.GOAL:
		if UiLook.width(Lines.GOAL[g]) > 380:
			wrong("goal %s is too long for the line under the map" % g)
	hud._drop_panel()
	for id: String in w.doors:
		w.flags.erase("tried_" + id)


func _in_plan(p: UiPage, r: Rect2) -> bool:
	## Marks and faces on the overview may lie on a name's edge; the names are checked by themselves.
	return Rect2(Vector2(p.base) + Vector2(12, 34), Vector2(424, 254)).intersects(r)


func look_bag() -> void:
	var w := hard(["cen", "you", "man"])
	Items.settle(w)
	w.player.pos = w.anchor("base_center")
	w.player.points = 3
	for k: String in ["cloth", "tape", "wood", "scrap", "plate"]:
		var th := Items.spawn(w, k, w.anchor("stash"), 48)
		th.at = "stash"
	for k: String in Lines.ITEM:
		if Items.used(w) < Items.slots(w):
			Items.give(w, k, 1)
	for home: bool in [true, false]:
		w.player.pos = w.anchor("base_center") if home else w.anchor("socket_b")
		open(w, "bag")
		var p: UiPage = hud.panel
		for s: Dictionary in p.spots.duplicate():
			p.focus(s.id)
			where = "bag %s%s" % [s.id, " home" if home else ""]
			judge(_no_counts(await shoot(0)), Rect2(p.base, p.extent))
		# every card there is, whether or not it is carried
		for k: String in Lines.ITEM:
			for s: Dictionary in p.spots:
				if s.kind == "item":
					s.kind_of = k
					p.focus(s.id)
					break
			where = "bag card " + k
			judge(_no_counts(await shoot(0)), Rect2(p.base, p.extent))
		p._refit()
		for why: String in Lines.WHY:
			p._refuse(why)
			where = "bag why " + why
			judge(_no_counts(await shoot(0)), Rect2(p.base, p.extent))
	hud._drop_panel()


func _no_counts(list: Array) -> Array:
	## The small numbers lie on their pictures on purpose.
	return list.filter(func(q: Array) -> bool: return not String(q[0]).is_valid_int())


func look_later() -> void:
	## The blackboard and the closing sheet with everything that can be on them.
	for home: Array in [[], ["cen", "you", "man"]]:
		var w := hard(home)
		w.day = Days.LAST
		w.flags.erase("goal_done")
		w.flags.erase("ending")
		open(w, "plan")
		var p: UiPage = hud.panel
		if p.spots.size() != Story.plans(w).size() + 1:
			wrong("%d rows for %d plans" % [p.spots.size() - 1, Story.plans(w).size()])
		for s: Dictionary in p.spots.duplicate():
			p.focus(s.id)
			where = "plan " + s.id
			judge((await shoot(0)).filter(func(t: Array) -> bool: return not Rect2(Vector2(p.base) + Vector2(376, 60), Vector2(190, 100)).intersects(t[1])), Rect2(p.base, p.extent))
		w.flags.goal_done = true
		w.flags.ending = "days"
		w.flags.zhe_gone = true
		w.note("slept_2")
		open(w, "recap")
		where = "recap days %d" % home.size()
		judge(await shoot(), Rect2(hud.panel.base, hud.panel.extent))
		w.flags.erase("goal_done")
		w.flags.erase("ending")
	hud._drop_panel()


func look_scenes() -> void:
	var w := calm()
	for k: String in Lines.CAPTION:
		w.flags.cut = {"id": k, "t": 0.0}
		hud.scene.clear()
		w.events.append({"e": "cut_start", "id": k, "pos": w.player.pos})
		w.events.append({"e": "caption", "key": k, "pos": w.player.pos})
		w.events.append({"e": "say", "who": "cen", "key": "cen_dusk", "radio": true, "pos": w.player.pos})
		run(w, 5.0)
		where = "scene " + k
		judge(await shoot(0))
	w.flags.erase("cut")
	hud.talk.clear()
	run(w, 1.0)
	for q: Dictionary in w.campus.data.looks:
		w.flags.look = String(q.id)
		run(w, 0.8)
		where = "look-out " + String(q.id)
		judge(await shoot(0))
	w.flags.erase("look")
	run(w, 0.8)


func look_mutters() -> void:
	var w := calm("day")
	var some: Array[Passer] = []
	for q in w.crowd:
		if some.size() < 3:
			some.append(q)
	var keys := Lines.MUTTER.keys()
	for k: String in EveLines.FEW:
		keys.append("eve_" + k)
	for i in EveLines.MORNING.size():
		keys.append("eve_m%d" % i)
	for k: String in EveLines.SEEN:
		keys.append("sign_" + k)
	for k: String in EveLines.LIFE:
		for i in (EveLines.LIFE[k] as Array).size():
			keys.append("life_%s_%d" % [k, i])
	for k: String in EveLines.OWN:
		for i in (EveLines.OWN[k] as Array).size():
			keys.append("own_%s_%d" % [k, i])
	var texts := keys.map(func(k: String) -> String: return Lines.mutter(k))
	for tone: String in ["mutter", "wail", "scream"]:
		for i in range(0, keys.size(), 3):
			hud.mutter.clear()
			for k in 3:            # one in the middle, one at either edge of the window
				some[k].pos = w.player.pos + Vector2([0, -300, 300][k], [0, -10, 40][k])
				hud.mutter.hear(w, some[k].id, keys[mini(i + k, keys.size() - 1)], tone)
			run(w, 0.3)
			where = "%s %s" % [tone, keys[i]]
			judge((await shoot(0)).filter(func(t: Array) -> bool: return t[0] in texts))
	hud.mutter.clear()


func look_lock() -> void:
	## The dial next to lockers everywhere, with every word it can say.
	var w := calm()
	var n := 0
	for id: String in Items.spots(w):
		var at: Vector2 = Items.spots(w)[id].pos
		w.player.pos = at + Vector2(0, 14)
		view.look(w)
		w.flags.lock = {"id": id, "pins": 4, "set": 2, "at": 0.3, "speed": 0.5, "gap": 0.6, "width": 0.13, "left": 12, "x": at.x, "y": at.y}
		w.events.append({"e": "lock_start", "id": id, "pos": at})
		w.events.append({"e": ["lock_miss", "lock_set"][n % 2], "id": id, "broke": true, "n": 2, "left": 12, "pos": at})
		run(w, 0.4)
		where = "lock " + id
		judge(await shoot(0))
		if not Rect2(Vector2.ZERO, UiLook.size * UiLook.u).encloses(hud.lock.rect):
			wrong("the dial leaves the window %s" % hud.lock.rect)
		n += 1
		if n >= 24:
			break
	w.flags.erase("lock")
	hud.lock.clear()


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
	var texts: Array = Words.WAVE.values() + Words.PLAN.values().map(func(s: String) -> String: return Words.fill(Words.PLAN_DONE, s)) + [Words.fill(Words.STASHED, 48)] + Words.NOTICE.values() + Words.SLOT.values() + Words.SAVED_BAD.values() + [Words.LOADED_BACKUP, Words.SLOT_NONE,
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
		hud.top.title(phase, "18:00", Words.count(12))
		run(w, 0.5)
		where = "title card " + phase
		judge(await shoot(0))
	hud.top.clear()


func look_pa() -> void:
	## Together with everything else that is up there.
	for phase: String in ["day", "night"]:
		var w := calm(phase)
		for k: String in Lines.PA:
			hud.pa.clear()
			hud.pa.hear(k)
			hud.top._card.snap(0.0)
			hud.top.show_goal()
			hud.top.saved("")
			run(w, 0.5)
			where = "loudspeaker %s %s" % [phase, k]
			if hud.pa.shown < 0.9:
				wrong("it is not there")
			if hud.pa._lines.size() > 2:
				wrong("%d lines" % hud.pa._lines.size())
			judge(await shoot(0))
	hud.pa.clear()


func look_cradle() -> void:
	var w := calm()
	w.player.cradle = true
	for hush: float in [0.9, 0.45, 0.1]:
		w.flags.baby = {"state": "held", "hush": hush, "t": 0.0, "beat": 0.0, "near": 0.0}
		hud.talk.clear()
		hud.talk.hear("man", "man_baby_home", "radio")
		run(w, 0.6)
		where = "baby %.2f" % hush
		judge(await shoot(0))
		if hud.body._cradle.shown < 0.9:
			wrong("no meter")
	open(w, "map")
	hud._play.visible = false
	for i in 2:
		where = "map with the bed %d" % i
		judge(await shoot(), Rect2(hud.panel.base, hud.panel.extent))
		hud.panel.closer(w.campus.under(w.anchor("baby_bed")) / 16.0)
		hud.panel.step(0.01)
	hud._drop_panel()
	w.player.cradle = false
	w.flags.erase("baby")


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


func look_doors() -> void:
	## The simulation's own offer at every door of the campus, from both sides.
	var w := Scenes.dawn(9999, ["you"], "a") if not _worlds.has("doors") else (_worlds.doors as World)
	_worlds.doors = w
	hud.bind(w)
	hud._drop_panel()
	w.sick.clear()
	var idle := Orders.new()
	var none := []
	var wide := {}
	for id: String in w.doors:
		var d: Door = w.doors[id]
		var got := 0
		for way: Vector2 in [Vector2(0, 16), Vector2(0, -12), Vector2(16, 0), Vector2(-16, 0)]:
			var at := d._mid + way
			w.player.pos = at
			w.player.face = -way.normalized()
			w.player._focus = ""
			w.tick(idle)
			w.events.clear()
			var f := Act.focus_info(w)
			if f.is_empty() or f.id != id:
				continue
			got += 1
			wide[w.campus.region_of(at)] = true
			view.look(w)
			hud.prompt.clear()
			hud.prompt.mute = false       # the lock dial before this had silenced it
			for i in 12:
				hud.prompt.frame(w, view, 1.0 / 30.0, [] as Array[Rect2])
			where = "door %s" % id
			if hud.prompt.shown < 0.5:
				wrong("the prompt does not come up: %s rows, want %.1f, mute %s, id '%s', resting %s, busy '%s'" % [hud.prompt._rows.size(), hud.prompt.want, hud.prompt.mute, hud.prompt._id, w.is_set("resting"), w.player.busy])
			if not Rect2(Vector2.ZERO, UiLook.size * UiLook.u).encloses(hud.prompt.rect):
				wrong("the prompt leaves the window %s" % hud.prompt.rect)
			if hud.prompt.position.distance_to(view.to_screen(d._mid)) > 330.0 * UiLook.u:
				wrong("the prompt is nowhere near it")
			judge(await shoot(0))
		if got == 0:
			none.append(id)
	hud.prompt.clear()
	if box.size.x == 1280:
		print("%d doors, %d storeys; the simulation offers nothing at: %s" % [w.doors.size(), wide.size(), none])
	if none.size() > w.doors.size() / 4:
		wrong("too many doors without an offer")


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
			var z0: Dictionary = w.campus.regions[n % w.campus.regions.size()]      # upper storeys lie beside the ground on the map
			w.player.pos = Vector2(z0.x * 16 + 24 + (n * 137) % (int(z0.w) * 16 - 48), z0.y * 16 + 40 + (n * 211) % (int(z0.h) * 16 - 56))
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
