extends Node
## Pictures of every part of the interface over a plain campus. Started by ui_shot.gd.

const KEEP := "D:/AI-Workspace/scratch/RollCall/ui/test_user"

var out := ""
var only: PackedStringArray = []
var hud: Hud
var menu: Menu
var view: Node
var real := false            ## drawn by the game's own StageView
var w: World
var done := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "user://"
	only = a[1].split(",") if a.size() > 1 and a[1] != "all" else PackedStringArray()
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.make_dir_recursive_absolute(KEEP)
	Settings.path = KEEP + "/settings.json"      # the player's own files stay out of this
	DirAccess.remove_absolute(Settings.path)
	Settings.reload()
	Saves.dir = KEEP + "/saves"
	real = not "fake" in a and ResourceLoader.exists("res://src/view/stage_view.gd")
	_all()


func _on(name: String) -> bool:
	return only.is_empty() or name in only


func _all() -> void:
	seed(7)
	await get_tree().process_frame
	view = (load("res://src/view/stage_view.gd") as GDScript).new() if real else UiFakeView.new()
	add_child(view)
	hud = Hud.new()
	add_child(hud)
	menu = Menu.new()
	add_child(menu)
	for m in get_script().get_script_method_list():
		var n: String = m.name
		if n.begins_with("shot_") and _on(n.trim_prefix("shot_")):
			await call(n)
	print("pictures: ", done, "  view: ", "StageView" if real else "stand-in")
	get_tree().quit(0)


# --------------------------------------------------------------------------
# Tools
# --------------------------------------------------------------------------
func use(world: World, where := Vector2.INF) -> void:
	w = world
	w.events.clear()
	menu.close()
	hud.visible = true
	hud.bind(w)
	hud.top._card_t = 99.0
	if real:
		view.bind(w)
		view.camera_lock = where
	else:
		view.look(w, where)


func look(where := Vector2.INF) -> void:
	if real:
		view.camera_lock = where
	else:
		view.look(w, where)


func play(seconds: float, o: Orders = null, tick := true) -> void:
	## Real ticks, real events, sixty HUD frames a second.
	if o == null:
		o = Orders.new()
	for i in int(seconds * 60.0):
		if tick and not hud.blocks_game():
			w.tick(o)
			o.clear_edges()
		var ev := w.events.duplicate()
		w.events.clear()
		if real:
			view.consume(ev, w)
		hud.consume(ev, w, view)
		if real:
			view.frame(w, 1.0, 1.0 / 60.0)
		hud.frame(w, view, 1.0 / 60.0)
	if not real:
		view.look(w, view.at)


func still(seconds: float) -> void:
	await play(seconds, null, false)


func snap(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	var win := get_viewport().get_visible_rect().size
	var file := "%s/%s_%d.png" % [out, name, int(win.y)]
	get_viewport().get_texture().get_image().save_png(file)
	done += 1


func wait(frames: int) -> void:
	## The menu keeps its own time; under it the HUD is called with none.
	for i in frames:
		hud.frame(w, view, 0.0)
		await get_tree().process_frame


func teach(all := true) -> void:
	hud.hint.learned.clear()
	if all:
		for k: String in Words.HINT:
			hud.hint.learned[k] = true


# --------------------------------------------------------------------------
# Scenes
# --------------------------------------------------------------------------
func shot_prompt() -> void:
	teach()
	use(Scenes.day(3, "a", 1.0), Vector2(640, 520))
	w.player.pos = w.speaker().pos + Vector2(-22, 8)
	w.player.face = Vector2.RIGHT
	await play(0.6)
	hud.talk.clear()
	await still(0.3)
	await snap("prompt_day")
	use(Scenes.night(3, "a", false, 8.0), Vector2(640, 520))
	w.sick.clear()
	w.player.pos = w.speaker().pos + Vector2(-22, 8)
	w.player.face = Vector2.RIGHT
	for th: Thing in w.things.values():      # something else within reach, so F has work
		if th.kind == "can":
			th.pos = w.player.pos + Vector2(-9, 5)
			break
	await play(0.5)
	hud.talk.clear()
	await play(0.5)
	await snap("prompt")
	hud.top.near(Lines.WHY.full)
	await still(0.2)
	await snap("prompt_near")


func shot_bed() -> void:
	teach()
	use(Scenes.night(3, "a", true, 22.0), Vector2(200, 150))
	w.sick.clear()
	w.doors.base_e.open = false
	w.doors.base_s.open = false
	w._dirty = true
	w.player.pos = w.anchor("bedroll") + Vector2(12, 4)
	w.player.face = Vector2.LEFT
	await play(0.5)
	hud.talk.clear()
	hud.top._goal_t = 99.0
	await play(0.4)
	await snap("bed")
	var o := Orders.new()
	o.use = true
	o.use_hit = true
	await play(1.0, o)
	await snap("bed_hold")
	await play(1.2, o)
	o.use = false
	for i in 30:
		await play(0.2, o)
	await snap("rest")
	w.flags.erase("resting")
	w.events.append({"e": "rest_stop", "why": "danger", "pos": w.player.pos})
	w.events.append({"e": "saved", "slot": "quick", "why": "", "pos": w.player.pos})
	await still(0.6)
	await snap("rest_stop")
	w.events.append({"e": "saved", "slot": "quick", "why": "unwritable", "pos": w.player.pos})
	await still(0.6)
	await snap("save_failed")


func shot_heal() -> void:
	teach()
	use(Scenes.night(3, "a", false, 8.0))
	w.sick.clear()
	w.player.pos = Vector2(700, 600)
	w.player.hp = 1
	for th: Thing in w.things.values():
		if th.kind == "kit":
			th.at = "hand"
			w.player.bag.append(th.id)
			break
	look(w.player.pos)
	await play(0.8)
	hud.talk.clear()
	await play(0.3)
	await snap("heal")


func shot_talk() -> void:
	teach()
	use(Scenes.night(3, "a", false, 26.0))
	w.player.pos = Vector2(760, 610)
	look(w.player.pos)
	hud.talk.clear()
	hud.ears.clear()
	for i in 3:
		w.events.append({"e": "heard", "kind": "bang", "level": 9.0, "loud": 18.0, "src": "sick", "pos": Vector2(1290, 312)})
	w.events.append({"e": "heard", "kind": "can", "level": 7.0, "loud": 9.0, "src": "can", "pos": Vector2(700, 640)})
	w.events.append({"e": "heard", "kind": "song", "level": 14.0, "loud": 44.0, "src": "speaker", "pos": Vector2(616, 340)})
	w.events.append({"e": "heard", "kind": "growl", "level": 5.0, "loud": 8.5, "src": "sick", "pos": Vector2(1180, 700)})
	w.events.append({"e": "heard", "kind": "step", "level": 2.0, "loud": 4.0, "src": "cen", "pos": Vector2(240, 640)})
	w.events.append({"e": "say", "who": "you", "key": "you_trapped", "radio": true, "pos": Vector2.ZERO})
	w.events.append({"e": "say", "who": "cen", "key": "cen_dont_chorus", "radio": false, "pos": Vector2.ZERO})
	await play(0.6, null, false)
	await snap("talk")
	hud.talk.clear()
	w.events.append({"e": "announce", "key": "announce_close", "pos": Vector2.ZERO})
	w.events.append({"e": "say", "who": "man", "key": "man_talk1", "radio": false, "pos": Vector2.ZERO})
	await play(0.6, null, false)
	await snap("talk_pa")


func shot_night() -> void:
	teach()
	use(Scenes.night(3, "a", false, 20.0))
	w.player.pos = w.speaker().pos + Vector2(-24, 8)
	w.player.hp = 2
	w.player.stamina = 40.0
	w.player.stamina_max = 74.0
	var o := Orders.new()
	o.remote = true
	await play(1.0, o)
	w.speaker().song = 15.0
	await play(0.4)
	await snap("night")
	hud.remote.complain("no_battery")
	await still(0.3)
	await snap("night_why")


func _talk(id: String, args := {}) -> void:
	w.events.append({"e": "dialog", "id": id, "args": args, "pos": Vector2.ZERO})
	await still(0.5)


func shot_dialog() -> void:
	teach()
	use(Scenes.day(3, "a", 1.0), Vector2(640, 520))
	await _talk("start")
	await snap("dialog_typing")
	await still(1.6)
	await snap("dialog_line")
	(hud.panel as UiPage).call("forward")
	(hud.panel as UiPage).call("forward")
	await still(2.2)
	(hud.panel as UiPage).call("forward")
	await still(2.0)
	await snap("dialog_answer")
	# one line in each of the three moods, and the longest line of all
	var found := {}
	for id: String in Talks.T:
		for q: Array in Talks.lines(id):
			if q[0] in ["cen", "you", "man"] and not found.has(q[1]) and String(q[2]).length() > 12:
				found[q[1]] = id
			if String(q[2]).length() > String(found.get("words", "")).length():
				found.words = q[2]
				found.long = id
	for mood: String in ["calm", "glad", "tense", "long"]:
		if not found.has(mood):
			continue
		hud._drop_panel()
		await _talk(found[mood])
		var p: UiPage = hud.panel
		for i in p.pages.size():
			if (mood == "long" and p.pages[i].text == found.words) or (mood != "long" and p.pages[i].mood == mood and p.pages[i].who != "player"):
				p.page = i
				break
		p._start()
		await still(2.6)
		await snap("dialog_" + mood)
	hud._drop_panel()
	use(Scenes.dawn(3), Vector2(640, 520))
	await _talk("zhe_first")
	await still(1.6)
	await snap("dialog_voice")
	for i in 3:
		(hud.panel as UiPage).call("forward")
		(hud.panel as UiPage).call("forward")
	await still(3.0)
	await snap("dialog_choice")


func shot_canteen() -> void:
	## The girl in the canteen kitchen: her scene, her face and what she can be asked.
	teach()
	use(Scenes.dawn(3))
	w.day = 2
	Cuts.start(w, "canteen")
	await play(1.6)
	await snap("canteen_scene")
	Cuts.stop(w)
	use(Scenes.dawn(3))
	w.flags.met_stu_c = true
	w.player.pos = w.anchor("kit_hide") + Vector2(-22, 10)
	look(w.player.pos)
	await _talk("can_found")
	var p: UiPage = hud.panel
	p.page = p.pages.size() - 1
	p._left = "stu_c"
	p._right = "player"
	p._start()
	await still(2.6)
	await snap("canteen_choice")
	hud._drop_panel()


func shot_left() -> void:
	## What they still say, and somebody who is not there at all.
	teach()
	use(Scenes.night(5, "a", false, 12.0))
	var d: Door = w.doors.clinic_s
	d.open = false
	d.slide = 0.0
	w.settle()
	w.player.pos = d._mid + Vector2(0, -52)
	w.player._prev = w.player.pos
	for i in 5:
		var s := w.sick[i]
		s.delay = 0.0
		s.tag = "pose"
		s.pos = d._mid + Vector2(-70 + 34 * i, 24 + 9 * (i % 3))
		s._prev = s.pos
		s.enter("idle")
	await play(1.0)
	for q: Array in [[0, "last0"], [4, "last3"]]:
		w.events.append({"e": "mutter", "who": w.sick[q[0]].id, "key": q[1], "tone": "left", "through": true, "pos": w.sick[q[0]].pos})
	await play(0.8)
	await snap("left_canopy")
	await play(3.0)
	w.events.append({"e": "knocking", "id": "clinic_w", "kind": "person", "pos": (w.doors.clinic_w as Door)._mid})
	w.events.append({"e": "mutter", "who": "", "key": "door2", "tone": "left", "through": true, "pos": (w.doors.clinic_w as Door)._mid + Vector2(-14, 0)})
	await play(0.8)
	await snap("left_door")


func shot_mutter() -> void:
	teach()
	use(Scenes.day(3, "a", 1.0))
	w.flags.tested = true
	for q: Dictionary in w.campus.data.places:       # out in the open, where everybody can be seen
		if q.id == "avenue":
			w.player.pos = Vector2(q.x + q.w * 0.5, q.y + q.h * 0.72) * 16.0
	look(w.player.pos)
	w.crowd.sort_custom(func(a: Passer, b: Passer) -> bool: return a.pos.distance_squared_to(w.player.pos) < b.pos.distance_squared_to(w.player.pos))
	var at := [Vector2(-130, -14), Vector2(-60, 26), Vector2(60, -26), Vector2(20, 34), Vector2(140, 14)]
	var say := [["what0", "mutter"], ["wail1", "wail"], ["scream1", "scream"], ["chat4", "mutter"], ["scream0", "scream"]]
	for i in 5:
		w.crowd[i].pos = w.player.pos + at[i]
		w.crowd[i].gone = false
		w.events.append({"e": "mutter", "who": w.crowd[i].id, "key": say[i][0], "tone": say[i][1], "pos": w.crowd[i].pos})
	await play(0.35, null, false)
	await snap("mutter")


func shot_scene() -> void:
	teach()
	use(Scenes.dawn(3))
	w.clock = 1123.0
	Cuts.start(w, "t102")
	await play(1.0)
	await snap("scene_caption")
	hud.hurried = true
	await play(0.8)
	w.events.append({"e": "say", "who": "cen", "key": "cen_down", "radio": true, "pos": Vector2.ZERO})
	await play(0.5)
	await snap("scene_hurried")
	hud.hurried = false


func shot_look() -> void:
	teach()
	use(Scenes.dawn(3))
	var q: Dictionary = w.campus.looks[0]
	w.player.pos = q.pos
	w.flags.look = q.id
	await play(1.0, null, false)
	await snap("look")


func shot_lock() -> void:
	teach()
	use(Scenes.dawn(3))
	var all := Items.spots(w)
	for id: String in all:
		if all[id].kind == "locker":
			var at: Vector2 = all[id].pos
			w.player.pos = at + Vector2(-6, 16)
			w.flags.lock = {"id": id, "pins": 4, "set": 1, "at": 0.1, "speed": 0.5, "gap": 0.42, "width": 0.13, "left": 3, "x": at.x, "y": at.y}
			break
	w.events.append({"e": "lock_start", "id": w.flags.lock.id, "pos": w.player.pos})
	await still(0.6)
	await snap("lock")
	w.flags.lock.at = 0.42
	w.flags.lock.set = 2
	w.events.append({"e": "lock_set", "id": w.flags.lock.id, "n": 2, "pos": w.player.pos})
	await still(0.1)
	await snap("lock_hit")
	w.flags.lock.at = 0.7
	w.events.append({"e": "lock_miss", "id": w.flags.lock.id, "broke": true, "left": 2, "pos": w.player.pos})
	await still(0.2)
	await snap("lock_break")


func shot_east() -> void:
	teach()
	Scenes.four = true
	use(Scenes.dawn(3, ["you", "man"], "a"), Vector2(250, 180))
	w.flags.rolled = true
	await _panel("map", "")
	hud.panel._page = 2
	hud.panel._refit()
	await still(0.3)
	await snap("map_new")
	hud.panel._page = 1
	for k: int in [1, 0, 3]:
		hud.panel.turn(k)
		hud.panel._refit()
		await still(0.3)
		await snap("east_%d" % k)
	hud.back()
	await still(0.3)
	await _panel("book", "")
	await snap("book_four")
	hud.back()
	await still(0.3)
	await _panel("tasks", "")
	await snap("tasks_four")
	hud.back()
	await still(0.3)
	Scenes.four = false
	w.day = 2
	w.flags.ate = true
	w.flags.planned = true
	for q: Array in [["pharm", "", "place:health"], ["pharm", "pharm_key", "place:lake"], ["sci", "searched_med1", "place:farm"], ["sci", "clue_cold", "place:sci"], ["bell", "clue_duty", "place:bell_way"]]:
		w.flags.plan = q[0]
		if q[1] != "":
			w.flags[q[1]] = true
		w.player.pos = Vector2(474.0, 76.0) * 16.0 if q[0] != "bell" else Vector2(502.0, 71.4) * 16.0
		hud.toggle_map()
		await still(0.7)
		hud.panel.focus(q[2])
		hud.panel.moved()
		await still(0.5)
		await snap("goal_%s_%s" % [q[0], q[2].get_slice(":", 1)])
		hud.back()
		await still(0.3)
		await _panel("tasks", "")
		hud.panel.focus("plan:" + String(q[0]))
		await still(0.2)
		await snap("tasks_%s_%s" % [q[0], q[2].get_slice(":", 1)])
		hud.back()
		await still(0.3)


func shot_bear() -> void:
	## Brown Bear, alone with the player and with company.
	teach()
	use(Scenes.dawn(3), Vector2(640, 520))
	for row: Array in [["net_crowd", 1.0, "bear_red"], ["net_ask", 2.0, "bear_calm"]]:
		await _talk(row[0])
		if row[1] > 1.0:
			for i in 4:
				(hud.panel as UiPage).call("forward")
		await still(3.0)
		await snap(row[2])
		hud._drop_panel()


func shot_map() -> void:
	teach()
	use(Scenes.dawn(3))
	w.day = 2
	w.flags.rolled = true
	w.flags.ate = true
	w.flags.planned = true
	w.flags.plan = "lab"
	w.player.pos = w.anchor("socket_b") + Vector2(20, 30)
	w.mates.you.mode = "wait"
	w.mates.you.pos = Vector2(150, 78) * 16.0
	w.mates.you.last_place = "lib_hall"
	w.mates.you.last_clock = 700.0
	var k := 0
	for id: String in Items.spots(w):
		if k % 3 == 0:
			w.flags["searched_" + id] = true
		k += 1
	w.flags.tried_lib_desk = true
	w.flags.tried_e202 = true
	hud.toggle_map()
	await still(0.9)
	await snap("map")
	hud.panel.focus("place:lib")
	hud.panel.moved()
	await still(0.2)
	await snap("map_pick")
	hud.panel.call("closer", Vector2(172, 90))
	await still(0.4)
	await snap("map_near")
	hud.panel.call("turn", 2)
	hud.panel.call("closer", Vector2(100, 108))
	await still(0.4)
	await snap("map_near2")
	hud.panel.call("away")
	await still(0.2)
	await snap("map_floor2")
	hud._drop_panel()
	w.flags.way = Clubs.quiet(w, (w.doors.base_e as Door)._mid, w.anchor("e201_out"))      # drawn by the head of the go club
	hud.toggle_map()
	await still(0.9)
	await snap("map_way")
	hud._drop_panel()


func shot_days() -> void:
	teach()
	use(Scenes.dawn(3))
	w.day = 2
	w.events.append({"e": "day_start", "day": 2, "pos": Vector2.ZERO})
	await play(0.6, null, false)
	await snap("day_start")
	hud.top.clear()
	w.clock = 1040.0
	w.events.append({"e": "dusk", "pos": Vector2.ZERO})
	await play(0.6, null, false)
	await snap("dusk")
	hud.top.clear()
	w.phase = "night"
	w.clock = 1080.0
	w.events.append({"e": "nightfall", "day": 2, "pos": Vector2.ZERO})
	await play(0.6, null, false)
	await snap("nightfall")
	hud.top.clear()
	w.events.append({"e": "wave", "n": 1, "of": 3, "pos": Vector2.ZERO})
	await play(0.6, null, false)
	await snap("wave")


func shot_hands() -> void:
	teach()
	use(Scenes.night(5, "b", false, 20.0))
	w.sick.clear()
	w.player.hp = 3
	var th := w.battery_at("speaker")
	th.at = "hand"
	w.player.bag = [th.id]
	for t: Thing in w.things.values():
		if t.kind == "can" and w.player.bag.size() < 2:
			t.at = "hand"
			w.player.bag.append(t.id)
	await play(0.5)
	await snap("hands")


func _fill(kinds: Array) -> void:
	for k: String in kinds:
		Act.take(w, Items.spawn(w, k, w.player.pos, 3 if k in Items.MATS else 1))
	w.events.clear()


func shot_bag() -> void:
	teach()
	use(Scenes.night(5, "b", false, 20.0))
	w.sick.clear()
	hud.toggle_bag()
	await still(0.6)
	await snap("bag_empty")
	hud._drop_panel()
	_fill(["bat", "pad", "can", "can", "bandage"])
	await play(0.5)
	hud.toggle_bag()
	await still(0.6)
	await snap("bag_first")
	hud._drop_panel()
	w.player.pos = w.anchor("base_center")
	Items.settle(w)
	w.player.xp = 34
	Items.gain(w, 22, "make")
	_fill(["pack", "cloth", "tape", "wood", "scrap", "bread", "mop", "spike", "ring", "sleeve"])
	w.player.hp = 2
	w.player.stamina_max = 74.0
	w.things[w.player.gear.weapon].hp = 9.0
	await play(0.5)
	hud.toggle_bag()
	await still(0.6)
	await snap("bag_open")
	hud.panel.focus("make:spear")
	await still(0.2)
	await snap("bag_make")
	hud.panel.focus("make:pad")
	await still(0.2)
	await snap("bag_lack")
	hud.panel.focus("learn:hand")
	await still(0.2)
	await snap("bag_learn")
	hud.panel.focus("make:board")
	hud.panel.press(hud.panel.find("make:board"))
	await still(0.2)
	await snap("bag_refuse")
	hud._drop_panel()
	# the box at home: empty, then filled and counted in
	w.sick.clear()
	hud.toggle_bag()
	hud.panel.focus("stash:all")
	await still(0.4)
	await snap("box_empty")
	var full: Array = w.player.bag.duplicate()      # everything is missing: each with its place
	w.player.bag = []
	hud.panel._refit()
	hud.panel.focus("make:pad")
	await still(0.3)
	await snap("lack_three")
	w.player.bag = full
	hud.panel._refit()
	Items.stow(w)
	for k: String in ["plate", "wood", "tape"]:
		var th := Items.spawn(w, k, w.anchor("stash"), 4)
		th.at = "stash"
	_fill(["pick", "plate"])
	w.player.gear.body = ""
	hud.panel._refit()
	hud.panel.focus("make:pad")
	await still(0.3)
	await snap("box_pad")
	hud.panel.focus("unwear:body")
	await still(0.2)
	await snap("box_armour")
	hud._drop_panel()


func shot_fixes() -> void:
	## What the independent check of 0.2 found, set up again.
	teach()
	# the corner the visitors leave by, in the afternoon and during the panic
	use(Scenes.day(1, "a", 1.0), Vector2(400, 690))
	w.player.pos = Vector2(420, 680)
	await play(0.6)
	await snap("fix_side_gate_day")
	w.flags.tested = true
	Cuts.start(w, "gate")
	Cuts.stop(w)
	await play(5.0)
	await snap("fix_side_gate_siren")
	# captions over a fight
	use(Scenes.night(2, "a", false, 0.0), Vector2(320, 520))
	w.player.pos = Vector2(330, 520)
	w.player.face = Vector2.DOWN
	var n := 0
	for s in w.sick:
		s.delay = 1e6
		if n < 2:
			s.delay = 0.0
			s.pos = w.player.pos + Vector2(-12 + n * 24, 22)
			s._prev = s.pos
			s.enter("windup")
			s.tgt = "player"
		n += 1
	await play(0.1)
	hud.ears.hear(w, view, "growl", w.player.pos + Vector2(0, 22), 12.0, "sick")
	hud.ears.hear(w, view, "fall", w.player.pos + Vector2(10, 4), 12.0, "sick")
	await still(0.4)
	await snap("fix_caption_fight")
	# the bag before the shelter, with an empty weapon slot under the cursor
	use(Scenes.night(2, "a", false, 0.0), Vector2(320, 520))
	_fill(["can", "pack", "pad"])
	for th: Thing in w.things.values():
		if th.kind in ["pack", "pad"] and th.id in w.player.bag:
			Items.wear(w, th)
	for th: Thing in w.things.values():
		if th.id == w.player.gear.weapon:
			w.player.gear.weapon = ""
	await play(0.1)
	hud.toggle_bag()
	await still(0.6)
	hud.panel.focus("unwear:weapon")
	await still(0.2)
	await snap("fix_bag_slot")
	hud._drop_panel()
	# the longest lines of the roll book
	use(Scenes.night(2, "a", false, 0.0), Vector2(320, 520))
	w.player.pos = Vector2(330, 520)
	var man: Mate = w.mates.man
	man.pos = w.anchor("man_stall")
	man.mode = "dead"
	man.last_place = "store"
	man.last_clock = 1111.0
	w.note("silent_man")
	var you: Mate = w.mates.you
	you.mode = "hide"
	you.pos = Vector2(1200, 330)
	you.last_place = "canopy"
	you.last_clock = 1092.0
	you.last_note = "seen"
	hud.toggle_book()
	await still(0.8)
	await snap("fix_book")
	hud._drop_panel()


func shot_body() -> void:
	teach()
	use(Scenes.night(5, "b", false, 20.0))
	w.sick.clear()
	_fill(["bat", "pad", "can", "can", "bandage"])
	w.player.stamina = 40.0
	w.player.stamina_max = 78.0
	await play(0.8)
	await snap("body_night")
	Items.settle(w)
	w.player.xp = 20
	Items.gain(w, 10, "sick")
	await play(0.8)
	await snap("body_open")
	Items.gain(w, 40, "sick")
	await play(3.5)
	await snap("body_level")


func shot_down() -> void:
	teach()
	use(Scenes.night(5, "b", false, 20.0))
	w.sick.clear()
	w.player.pos = w.mates.you.pos + Vector2(40, 10)
	Mates.fall(w, w.mates.you)
	await play(1.2)
	await snap("down_near")
	w.player.pos = w.anchor("cart_start") + Vector2(-4, 14)
	w.mates.you.bleed = 22.0
	await play(4.0)
	await snap("down_far")
	# the player's own fall, with each of the two saves the newest one
	for q: Array in [["crisis", 1, 1075.0, "night"], ["dawn", 2, 440.0, "dawn"], ["crisis", 3, 1040.0, "dawn"]]:
		for slot: String in Saves.SLOTS:
			Saves.discard(slot)
		var d := Scenes.night(5, "b", false, 20.0) if q[3] == "night" else Scenes.dawn(5, ["you"], "b")
		d.day = q[1]
		d.clock = q[2]
		if q[1] == 3:              # both saves of the day
			Saves.write("dawn", Scenes.dawn(5, ["you"], "b"))
		Saves.write(q[0], d)
		w.day = q[1]
		menu.open_down(w)
		await wait(40)
		await snap("fallen_%s_%d" % [q[0], q[1]])
		menu.close()


func shot_keys() -> void:
	teach()
	use(World.fresh(4), Vector2(1024, 520))
	await play(0.3)
	menu.open_pause()
	menu._show("keys")
	await wait(20)
	await snap("keys")
	menu.close()


func _quiet_night(at := "socket_a") -> void:
	teach()
	use(Scenes.night(5, "b", false, 20.0))
	w.sick.clear()
	w.player.hp = 3
	w.player.pos = w.anchor(at) + Vector2(-24, 20)


func _fire(at: Vector2) -> void:
	var f := Fire.new()
	f.id = "shot"
	f.pos = at
	f.size = 0.8
	w.fires.append(f)


func shot_ext() -> void:
	_quiet_night()
	hud.hint.learned.erase("ext")
	var th := Items.spawn(w, "ext", w.player.pos)
	th.charge = 0.7
	Act.take(w, th)
	await still(1.6)
	await snap("ext_hint")
	th.charge = 0.0
	w.events.append({"e": "spray_empty", "pos": w.player.pos})
	await still(0.4)
	await snap("ext_empty")
	teach()
	for q: Dictionary in w.campus.data.get("ext", []):
		w.player.bag.erase(th.id)
		w.player.gear.erase("weapon")
		w.things.erase(th.id)
		hud.top.clear()
		w.player.pos = w.campus.open_near(Vector2(q.x, q.y + 10.0))
		w.player.face = Vector2.UP
		hud.hint.clear()
		await play(0.5)
		if Act.focus_info(w).get("id", "") == "ext_" + String(q.id):
			break
	await snap("ext_box")
	_fill(["ext", "mop"])
	hud.toggle_bag()
	await still(0.5)
	await snap("ext_bag")
	hud._drop_panel()


func shot_pa() -> void:
	teach()
	use(Scenes.day(3, "a", 1.0))
	w.flags.tested = true
	w.player.pos = w.speaker().pos + Vector2(-22, 8)
	w.events.append({"e": "fair_pa", "key": "calm_4", "pos": w.player.pos})
	await still(0.8)
	await snap("pa_calm")
	hud.pa.clear()
	for k: String in ["wrong_0", "wrong_1"]:
		hud.talk.hear("cen", "cen_hungry", "near")
		w.events.append({"e": "fair_pa", "key": k, "pos": w.player.pos})
		await still(0.9)
		await snap("pa_" + k)
		hud.pa.clear()


func shot_cradle() -> void:
	_quiet_night()
	hud.hint.learned.erase("baby")
	w.player.cradle = true
	for q: Array in [["calm", 0.85], ["restless", 0.45], ["cry", 0.12]]:
		w.flags.baby = {"state": "held", "hush": q[1], "t": 0.0, "beat": 0.0, "near": 0.0}
		if q[0] == "restless":
			w.events.append({"e": "full", "why": "baby", "pos": w.player.pos})
		if q[0] == "cry":
			hud.talk.hear("man", "man_baby_home", "near")
		await still(1.6 if q[0] == "calm" else 0.7)
		await snap("cradle_" + q[0])
	hud.toggle_map()
	await still(0.6)
	await snap("map_bed")
	hud.panel.closer(w.campus.under(w.anchor("baby_bed")) / 16.0)
	await still(0.3)
	await snap("map_bed_near")
	hud._drop_panel()
	w.player.cradle = false


func shot_firsts() -> void:
	_quiet_night()
	hud.hint.learned.erase("alarm")
	w.events.append({"e": "car_alarm", "id": "x", "on": true, "pos": w.player.pos + Vector2(500, 0)})
	w.events.append({"e": "heard", "kind": "alarm", "level": 20.0, "src": "car", "pos": w.player.pos + Vector2(500, 0)})
	w.events.append({"e": "heard", "kind": "wail", "level": 20.0, "src": "sick", "pos": w.player.pos + Vector2(-500, 60)})
	w.events.append({"e": "heard", "kind": "baby", "level": 9.0, "src": "baby", "pos": w.player.pos + Vector2(100, -600)})
	await still(1.3)
	await snap("hint_alarm")
	hud.hint.done("alarm")
	hud.hint.learned.erase("fire")
	_fire(w.player.pos + Vector2(50, 30))
	await still(1.6)
	await snap("hint_fire")
	hud.hint.done("fire")
	hud.hint.learned.erase("blind")
	w.fires.clear()
	w.events.append({"e": "sick_blind", "n": 0, "pos": w.player.pos})
	await still(1.3)
	await snap("hint_blind")


func shot_fair() -> void:
	_dawn()
	_log_a_day()
	w.flags.fair = {"all": 240, "out": 90, "seen_out": 41, "turned": 20, "down": 30}
	for q: Array in [["baby_heard", {}], ["baby_taken", {}], ["baby_home", {}], ["met_runner", {}], ["suit_seen", {}], ["suit_in", {}], ["met_wailer", {}], ["met_breaker", {}], ["suit_left", {"n": 5}], ["covered", {}]]:
		w.note(q[0], q[1])
	w.flags.rolled = true
	await _panel("recap", "")
	await still(2.6)
	await snap("recap_fair")
	hud._drop_panel()
	w.day = 3
	w.flags.ending = "days"
	for q: Array in [["found_cen", {}], ["met_zhe", {}], ["fed_stu", {}], ["made_pad", {}], ["boarded", {}]]:
		w.note(q[0], q[1])
	await _panel("recap", "")
	await still(2.6)
	await snap("recap_fair_days")
	hud._drop_panel()
	await _panel("book", "")
	await still(0.6)
	for i: int in hud.panel._pages.size():
		hud.panel._page = i
		hud.panel._refit()
		await snap("book_new_%d" % (i + 1))
	hud._drop_panel()
	await _talk("suit_door")
	await still(1.0)
	await snap("suit_talk")
	hud._drop_panel()


func shot_hint() -> void:
	teach(false)
	use(World.fresh(4), Vector2(1024, 520))
	hud.top.title("day")
	await play(1.0)
	await snap("title_day")
	await play(3.4)
	await snap("hint_move")
	teach(false)
	hud.hint.learned["move"] = true
	w.player.pos = w.speaker().pos + Vector2(-26, 6)
	hud.hint.clear()
	await play(2.0)
	await snap("hint_push")


func shot_news() -> void:
	teach()
	use(Scenes.day(3, "a", 1.0), Vector2(640, 520))
	w.flags.tested = true
	w.clock += 42.0
	w.events.append({"e": "slot_used", "task": "clear", "left": 1, "pos": Vector2.ZERO})
	await play(0.5)
	await snap("news")


func shot_book() -> void:
	teach()
	use(Scenes.night(3, "a", false, 40.0))
	_log_a_day()
	hud.toggle_book()
	await still(0.5)
	await snap("book")
	hud.panel.wheel(-1)
	await still(0.1)
	await snap("book_prev")


func shot_rules() -> void:
	## What the one who read too much had written down, and what became of it.
	teach()
	use(Scenes.dawn(4, ["cen", "you", "man"], "a"))
	w.flags.rules = true
	_log_a_day()
	w.note("fan_book", {})
	hud.toggle_book()
	await still(0.5)
	await snap("rules_tab")
	hud._drop_panel()
	await _panel("rules", "")
	await still(0.6)
	await snap("rules")
	hud._drop_panel()
	w.flags.net_file = true
	await _panel("rules", "")
	await still(0.6)
	await snap("rules_checked")
	hud._drop_panel()
	for q: Array in [["day_cen", "man"], ["net_secret", ""]]:
		w.talk(q[0])
		await still(1.6)
		await snap("talk_" + q[0])
		hud._talks.clear()
		hud._drop_panel()


func shot_duty() -> void:
	teach()
	use(Scenes.day(3, "a", 1.0))
	w.flags.tested = true
	w.flags.did_clear = true
	w.flags.slots_used = 1
	w.events.append({"e": "panel", "name": "duty", "who": "", "pos": Vector2.ZERO})
	await still(0.5)
	await snap("duty")
	hud.panel._choose(hud.panel.find("finish"))
	await still(0.2)
	await snap("duty_ask")


func shot_roll() -> void:
	teach()
	use(Scenes.dawn(3, ["you", "man"], "a"), Vector2(250, 180))
	w.player.pos = Vector2(170, 92)
	w.events.append({"e": "roll_start", "pos": w.player.pos})
	hud.top._card_t = 99.0
	w.events.append({"e": "roll_name", "who": "cen", "here": false, "pos": w.anchor("seat_cen")})
	await play(2.6, null, false)
	await snap("roll_first")
	w.events.append({"e": "roll_name", "who": "you", "here": true, "pos": Vector2.ZERO})
	await play(2.3, null, false)
	w.events.append({"e": "roll_name", "who": "man", "here": true, "pos": Vector2.ZERO})
	await play(2.3, null, false)
	w.events.append({"e": "roll_name", "who": "player", "here": true, "pos": Vector2.ZERO})
	await play(2.0, null, false)
	w.events.append({"e": "roll_end", "n": 3, "pos": Vector2.ZERO})
	await play(1.2, null, false)
	await snap("roll")


func _dawn(home := ["you", "man"]) -> void:
	use(Scenes.dawn(3, home, "a"), Vector2(250, 180))
	w.flags.rolled = true
	_log_a_day()


func shot_clue() -> void:
	teach()
	_dawn(["you"])
	await _panel("clue", "cen")
	await snap("clue")
	hud.back()
	await still(0.3)
	await _panel("clue", "man")
	await snap("clue_man")


func shot_breakfast() -> void:
	teach()
	_dawn()
	for who: String in ["man", "you", "cen", "none"]:
		await _panel("breakfast", who)
		await still(1.4)
		await snap("breakfast_" + who)
		hud.back()
		await still(0.3)


func shot_tasks() -> void:
	teach()
	_dawn(["you"])
	w.flags.plan = "cen"
	await _panel("tasks", "")
	await snap("tasks_dawn")
	hud.panel.focus(hud.panel.spots[1].id)
	await still(0.3)
	await snap("tasks_dawn_row")
	hud._drop_panel()
	w.phase = "night"
	await _panel("tasks", "")
	await snap("tasks_night")
	hud._drop_panel()
	w.phase = "day"
	w.flags.did_clear = true
	await _panel("tasks", "")
	await snap("tasks_day")


func shot_plan() -> void:
	teach()
	_dawn(["you"])
	w.flags.plan = "cen"
	await _panel("plan", "")
	await snap("plan")
	hud._drop_panel()
	_later(2, ["you"])
	w.mates.cen.last_place = "biz_1f"
	await _panel("plan", "")
	hud.panel.focus(hud.panel.spots[1].id)
	await still(0.3)
	await snap("plan_day2")
	for i in hud.panel.spots.size():
		if hud.panel.spots[i].get("place", "") == "e201":
			hud.panel.focus(hud.panel.spots[i].id)
			break
	await still(0.3)
	await snap("plan_far")


func shot_intercom() -> void:
	teach()
	_dawn(["cen", "you"])
	await _panel("intercom", "")
	hud.panel.focus("horn:stage")
	await still(0.2)
	await snap("intercom")
	hud._drop_panel()
	w.flags.net = "done"
	w.day = 2
	w.phase = "night"
	await _panel("intercom", "")
	hud.panel.focus("call:union")
	await still(0.2)
	await snap("intercom_net")


func shot_recap() -> void:
	teach()
	_dawn(["you", "man"])
	await _panel("recap", "")
	await still(2.0)
	await snap("recap")
	hud._drop_panel()
	_later(3, ["cen", "you", "man"])
	for q: Array in [["found_cen", {}], ["met_zhe", {}], ["fed_stu", {}], ["made_pad", {}], ["plan_supplies_2", {"what": "supplies"}], ["slept_2", {}], ["boarded", {}]]:
		w.note(q[0], q[1])
	w.flags.zhe_safe = true
	w.flags.ending = "days"
	await _panel("recap", "")
	await still(2.6)
	await snap("recap_days")
	hud._drop_panel()
	_later(3, ["man"])
	w.mates.cen.mode = "dead"
	w.mates.cen.known_dead = true
	w.flags.zhe_gone = true
	w.note("met_stu")
	w.flags.ending = "days"
	await _panel("recap", "")
	await still(2.6)
	await snap("recap_days_few")
	hud._drop_panel()
	_later(4, ["man"])                                     # everything at once: people far away, everybody fetched, the line open
	for id: String in w.mates:
		if id != "man":
			w.mates[id].last_place = "e202"
	w.flags.net = "done"
	for id: String in Pals.COME:
		w.flags["pal_" + id] = "home"
	w.flags.pal_alone_su = true
	for key: String in ["found_man", "baby_home", "bus_story", "fed_stu", "met_zhe", "suit_left"]:
		w.note(key)
	w.flags.ending = "days"
	await _panel("recap", "")
	await still(2.6)
	await snap("recap_days_full")


func _later(day: int, home: Array) -> void:
	## A later morning, the roll called.
	_dawn(home)
	w.day = day
	w.clock = 520.0
	w.flags.rolled = true
	w.flags.erase("plan")


func _write_saves() -> void:
	for slot: String in Saves.SLOTS:
		Saves.discard(slot)
	Saves.write("crisis", Scenes.night(12, "a", false, 1.0))
	Saves.write("dawn", Scenes.dawn(12, ["you", "man"], "a"))
	Saves.new_run()
	Saves.write("crisis", Scenes.night(27, "b", true, 2.0))
	Saves.write("quick", Scenes.night(27, "b", true, 40.0))
	var f := FileAccess.open(Saves.dir + "/last_crisis.json", FileAccess.WRITE)
	f.store_string("{ torn")
	f.close()


func shot_menu() -> void:
	use(World.fresh(9), Vector2(41.5, 25.6) * 16.0)
	await play(4.0)
	hud.visible = false
	for slot: String in Saves.SLOTS:
		Saves.discard(slot)
	menu.open_title()
	await wait(80)
	await snap("title_first")
	_write_saves()
	menu.open_title()
	await wait(80)
	await snap("title")
	menu._chosen("load")
	await wait(30)
	await snap("load")
	menu._step_back()
	menu._chosen("set")
	menu.page.focus("vol_music")
	await wait(30)
	await snap("set")
	menu._chosen("keys")
	menu.page.focus("shove")
	menu.page._choose(menu.page.find("shove"))
	await wait(30)
	await snap("keys_wait")
	var k := InputEventKey.new()
	k.pressed = true
	k.physical_keycode = KEY_E
	k.keycode = KEY_E
	menu.page.handle(k)
	await wait(10)
	await snap("keys")
	Settings.reset_keys()
	menu._step_back()
	menu._step_back()
	menu._chosen("about")
	await wait(30)
	await snap("about")
	menu._chosen("licence")
	await wait(30)
	await snap("licence")
	menu.close()


func shot_pause() -> void:
	teach()
	_write_saves()
	use(Scenes.night(3, "a", false, 12.0))
	await play(0.6)
	menu.open_pause()
	await wait(30)
	await snap("pause")
	Saves.discard("last_crisis")
	Saves.discard("last_dawn")
	menu._chosen("load")
	await wait(20)
	await snap("load_one")
	menu._step_back()
	menu.page._choose(menu.page.find("quit"))
	await wait(20)
	await snap("pause_ask")
	menu.close()
	w.player.hp = 0
	w.flags.down_place = "courtyard"
	w.flags.down_clock = w.clock
	menu.open_down(w)
	await wait(40)
	await snap("down")
	menu.close()


func _panel(name: String, who: String) -> void:
	w.events.append({"e": "panel", "name": name, "who": who, "pos": Vector2.ZERO})
	await still(0.6)


func _log_a_day() -> void:
	w.log_book.clear()
	var c := 1085.0
	for q: Array in [["placed", {"place": "a"}], ["did_clear", {}], ["did_cen", {}], ["home_cen", {"early": true}], ["cen_asked", {}], ["chorus", {"place": "stage"}],
			["corridor_cleared", {}], ["wrapped", {"lamp": false}], ["fetched_you", {"place": "clinic"}], ["carried_man", {}], ["fled_cen", {"place": "service"}],
			["battery_home", {"left": 11.2}], ["home_man", {}], ["home_you", {}], ["hot_meal", {"with": 2}], ["slept", {"home": 2, "battery": 3.0}],
			["breakfast", {"from": "man"}], ["got_key", {}], ["plan", {"what": "cen"}]]:
		var d := {"key": q[0], "clock": c}
		d.merge(q[1])
		w.log_book.append(d)
		c += 3.0


func shot_first() -> void:
	## What somebody sees who has never played: twenty seconds into the first evening, and a minute later.
	teach(false)
	use(World.eve(4))
	await play(0.4)
	hud._talks.clear()
	hud._drop_panel()
	await play(12.0)
	hud._talks.clear()
	hud._drop_panel()
	await still(1.0)
	await snap("first_a")
	w.player.walked += 60.0
	await play(4.0)
	hud._talks.clear()
	hud._drop_panel()
	await still(1.0)
	await snap("first_b")
	await play(60.0)
	hud._talks.clear()
	hud._drop_panel()
	await still(1.0)
	await snap("first_c")


func shot_eve() -> void:
	## The evening before: the sheets have their own words, and nobody is called a voice behind a door.
	teach()
	use(World.eve(4))
	await play(0.4)
	hud._talks.clear()
	hud._drop_panel()
	await still(0.4)
	hud.toggle_book()
	await still(0.5)
	await snap("eve_nobook")
	for q: String in ["tasks", "bag", "map"]:
		hud._toggle(q)
		await still(0.9)
		await snap("eve_" + q)
		if q == "map":
			hud.panel.call("turn", 0)
			await still(0.3)
			await snap("eve_map0")
		hud._drop_panel()
	w.player.pos = Vector2(233.0, 88.0) * 16.0
	await play(14.0)
	await snap("eve_talk")
	Eve.state(w).step = Eve.BACK
	hud._toggle("map")
	await still(0.9)
	await snap("eve_map3")
	hud._drop_panel()
	w.flags.resting = true
	await still(1.2)
	await snap("eve_rest")
	w.flags.erase("resting")
	for id: String in ["eve_s1", "eve_s7", "eve_s10"]:
		await _talk(id)
		(hud.panel as UiPage).call("forward")
		(hud.panel as UiPage).call("forward")
		await still(1.8)
		await snap("eve_say_" + id)
		hud._drop_panel()
	for id: String in ["eve_washer", "eve_net"]:
		await _talk(id)
		(hud.panel as UiPage).call("forward")
		if id == "eve_washer":
			(hud.panel as UiPage).call("forward")
		await still(1.8)
		await snap("eve_say_" + id)
		hud._drop_panel()
	w = World.eve(4)
	Eve._wake(w)
	w.player.pos = Vector2(238.0, 186.0) * 16.0
	Eve.state(w).t = 9.0
	use(w)
	await play(1.0)
	hud._drop_panel()
	hud._talks.clear()
	await still(0.6)
	w.mutter(w.player, "eve_shut")
	await play(0.6)
	await snap("eve_abed")
	w.player.pos = Vector2(320.0, 193.5) * 16.0
	use(w)
	await play(1.0)
	await snap("eve_steel")
	Eve._rise(w)
	w.player.pos = Vector2(147.5, 206.0) * 16.0
	use(w)
	await play(2.0)
	await snap("eve_206")
	hud._toggle("tasks")
	await still(0.9)
	await snap("eve_tasks_day")
	hud._drop_panel()
