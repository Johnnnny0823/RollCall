extends Node
## What the HUD costs per frame in a busy night: music, voices, sounds, a hunted player, five
## people muttering and a lock being picked, all at the same time. The second half of the run
## has a scene every now and then, and the look-out. At the end the pages are timed one by one.
## Times consume() + frame() directly, and the redraws they cause (which the engine does
## later in the same frame) by comparing stretches with the HUD shown and hidden.

const FRAMES := 2400
const BLOCK := 60
const LIMIT := 600.0       ## microseconds, average

var hud := Hud.new()
var view: Node
var w: World
var o := Orders.new()
var n := 0
var took := PackedFloat64Array()
var later := [PackedFloat64Array(), PackedFloat64Array()]
var _end := 0
var _kinds := {}
var slow: Array = []


func _ready() -> void:
	view = (load("res://src/view/stage_view.gd") as GDScript).new()
	add_child(view)
	add_child(hud)
	process_priority = 100
	hud.hint.learned.clear()
	RenderingServer.frame_pre_draw.connect(_drawn)
	_fresh()


func _fresh() -> void:
	w = Scenes.night(3, "a", false, 4.0)
	w.player.pos = w.speaker().pos + Vector2(-26, 14)
	w.player.hp = 3
	view.bind(w)
	hud.bind(w)


func _process(_dt: float) -> void:
	# a player who walks about, uses things, plays the song and gets chased
	var s := n / 60.0
	o.move = Vector2.from_angle(s * 0.7) * (1.0 if fmod(s, 5.0) < 3.0 else 0.0)
	o.run = fmod(s, 9.0) < 2.0
	o.remote = n % 480 == 100
	o.next = n % 90 == 0
	o.call_tap = n % 300 == 200 if "call_tap" in o else false
	w.tick(o)
	o.clear_edges()
	if w.player.hp <= 1:
		w.player.hp = 3
	if n % 150 == 20:
		w.events.append({"e": "say", "who": "you", "key": "you_trapped", "radio": true, "pos": w.player.pos})
	if n % 200 == 60:
		w.events.append({"e": "say", "who": "cen", "key": "cen_hides", "radio": true, "pos": w.player.pos})
	_extras()
	var ev := w.events.duplicate()
	w.events.clear()
	view.consume(ev, w)
	view.frame(w, 1.0, 1.0 / 60.0)
	for e in ev:
		_kinds[e.e] = _kinds.get(e.e, 0) + 1
	var a := Time.get_ticks_usec()
	hud.consume(ev, w, view)
	hud.frame(w, view, 1.0 / 60.0)
	var b := Time.get_ticks_usec()
	hud.visible = (n / BLOCK) % 2 == 0
	if n > 120:
		took.append(b - a)
		if b - a > 1500:
			slow.append([n, b - a, ev.map(func(e: Dictionary) -> String: return e.e)])
	n += 1
	_end = Time.get_ticks_usec()
	if n >= FRAMES:
		_report()


func _extras() -> void:
	var p := w.player.pos
	if n % 60 == 10:
		for i in mini(5, w.crowd.size()):
			var q := w.crowd[i]
			q.gone = false
			q.pos = p + Vector2(i * 40 - 80, 20 - i * 9)
			w.events.append({"e": "mutter", "who": q.id, "key": ["what0", "wail1", "scream1", "chat5", "run2"][i], "tone": ["mutter", "wail", "scream", "mutter", "scream"][i], "pos": q.pos})
	var turn := fmod(n / 240.0, 1.0)
	w.flags.lock = {"id": "x", "pins": 4, "set": 2, "at": turn, "speed": 0.5, "gap": 0.42, "width": 0.13, "left": 3, "x": p.x + 8.0, "y": p.y - 14.0}
	if n % 240 == 5:
		w.events.append({"e": "lock_start", "id": "x", "pos": p})
	if n % 80 == 40:
		w.events.append({"e": "lock_miss", "id": "x", "broke": n % 160 == 40, "left": 3, "pos": p})
	if n > FRAMES / 2 and n % 600 == 0:
		Cuts.start(w, "t102")
	if n % 600 == 120 and w.flags.has("cut"):
		Cuts.stop(w)


func _pages() -> void:
	## The world stands still under them, so they may cost more, but opening one must not be felt.
	hud.visible = true
	if w.flags.has("cut"):
		Cuts.stop(w)
	w.flags.erase("lock")
	for name: String in ["map", "bag", "book", "plan", "recap", "talk"]:
		hud._drop_panel()
		var a := Time.get_ticks_usec()
		if name == "talk":
			hud._talks.append({"id": "zhe_first"})
			hud._next_talk()
		else:
			hud._open(name, {})
		var opened := Time.get_ticks_usec() - a
		var sum := 0
		await get_tree().process_frame
		for i in 60:
			a = Time.get_ticks_usec()
			hud.frame(w, view, 1.0 / 60.0)
			sum += Time.get_ticks_usec() - a
			await get_tree().process_frame
		print("   %-6s opens in %.1f ms, then %.0f us a frame" % [name, opened / 1000.0, sum / 60.0])
	hud._drop_panel()


func _drawn() -> void:
	if _end > 0 and n > 120 and n % BLOCK > 2:
		later[0 if hud.visible else 1].append(Time.get_ticks_usec() - _end)
	_end = 0


func _mean(a: PackedFloat64Array) -> float:
	var t := 0.0
	for v in a:
		t += v
	return t / maxi(1, a.size())


func _report() -> void:
	set_process(false)
	took.sort()
	var mean := _mean(took)
	var size := get_viewport().get_visible_rect().size
	print("window %dx%d, %d frames, %d kinds of events: %s" % [size.x, size.y, took.size(), _kinds.size(), ", ".join(PackedStringArray(_kinds.keys()))])
	print("consume + frame: average %.0f us, median %.0f, 95%% %.0f, 99%% %.0f, worst %.0f" % [mean, took[took.size() / 2],
		took[int(took.size() * 0.95)], took[int(took.size() * 0.99)], took[-1]])
	later[0].sort()
	later[1].sort()
	print("redraws after it: average %.0f us with the HUD, %.0f without (median %.0f, %.0f)" % [_mean(later[0]), _mean(later[1]),
		later[0][later[0].size() / 2], later[1][later[1].size() / 2]])
	for q: Array in slow.slice(0, 8):
		print("   slow frame %d: %d us  %s" % [q[0], q[1], q[2]])
	await _pages()
	print("ui cost: ", "ok" if mean < LIMIT else "TOO SLOW", ", limit %d us" % int(LIMIT))
	get_tree().quit(0 if mean < LIMIT else 1)
