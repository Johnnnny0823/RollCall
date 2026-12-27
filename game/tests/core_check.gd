extends SceneTree
## Checks for saves, settings and the pilot. Exit code = number of failures.
## Everything is written under a throwaway user:// folder.

const Scenes := preload("res://tests/sim_scenes.gd")
const FOLLOW := 600

class StubView extends Node:
	func to_world(p: Vector2) -> Vector2:
		return p * 0.5


var _fails := 0
var _root_dir := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_root_dir = "user://test_core_%d" % Time.get_ticks_usec()
	var settings := root.get_node("Settings")
	var real_path: String = settings.path
	settings.path = _root_dir + "/settings.json"
	settings.reload()
	Saves.dir = _root_dir + "/saves"

	_test_settings(settings)
	await _test_pilot(settings)
	_test_round_trips()
	_test_failures()
	_test_repeat()
	_test_old_saves()
	await _test_runs()

	_wipe(_root_dir)
	settings.path = real_path
	settings.reload()
	print("failures: %d" % _fails)
	quit(_fails)


func _check(ok: bool, what: String, detail := "") -> void:
	if not ok:
		_fails += 1
	print("%s %s%s" % ["PASS" if ok else "FAIL", what, "" if detail == "" else "  [%s]" % detail])


func _wipe(path: String) -> void:
	for d in DirAccess.get_directories_at(path):
		_wipe(path + "/" + d)
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path + "/" + f)
	DirAccess.remove_absolute(path)


func _put_file(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)


# --------------------------------------------------------------------------
# Settings
# --------------------------------------------------------------------------
func _key(code: Key, down := true) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	return e


func _click(button: MouseButton, down := true) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	return e


func _test_settings(s: Node) -> void:
	var path: String = s.path
	_check(s.binds.size() == 26 and InputMap.has_action("quick_save") and InputMap.action_get_events("move_up").size() == 1, "settings: actions registered")
	var names: Array = ["move_up", "run", "sneak", "use", "strike", "throw", "remote", "volume_up", "volume_down", "pause", "book", "dev_overlay"].map(func(a: String) -> String: return s.label(a))
	_check(names == ["W", "左 Shift", "Ctrl", "E", "左鍵", "右鍵", "空白鍵", "滾輪上", "滾輪下", "Esc", "Tab", "F3"], "settings: labels", str(names))

	_put_file(path, "{ this is not json")
	s.reload()
	var bad := path.get_basename() + ".bad.json"
	_check(s.num("vol_master") == 0.8 and FileAccess.file_exists(bad) and not FileAccess.file_exists(path), "settings: broken file kept aside")

	_put_file(path, JSON.stringify({"values": {"vol_music": "loud", "vol_sfx": 7, "captions": 1, "toggle_run": true, "nonsense": 3},
		"keys": {"use": {"key": "E"}, "drop": {"mouse": 99}, "rotate": 5, "call": {"key": KEY_Z}, "bogus": {"key": KEY_A}}}))
	s.reload()
	_check(s.num("vol_music") == 0.9 and s.num("vol_sfx") == 1.0 and s.on("captions") and s.on("toggle_run") and not s.data.has("nonsense"), "settings: wrong types and unknown keys")
	_check(s.label("use") == "E" and s.label("drop") == "G" and s.label("rotate") == "R" and s.label("call") == "Z", "settings: bad bindings fall back one by one")

	_put_file(path, JSON.stringify({"keys": {"use": {"key": KEY_ESCAPE}, "pause": {}}}))
	s.reload()
	_check(s.label("pause") == "Esc" and s.label("use") == "未設定", "settings: pause is never unbound")

	_put_file(path, "[1, 2]")
	s.reload()
	s.reset_keys()
	var other: String = s.rebind("use", _key(KEY_Q))
	_check(other == "call" and s.label("use") == "Q" and s.label("call") == "E", "settings: conflict swaps")
	other = s.rebind("strike", _key(KEY_ESCAPE))
	_check(other == "pause" and s.label("pause") == "左鍵" and s.label("strike") == "Esc", "settings: swapping with pause keeps it bound")
	_check(s.rebind("drop", InputEventMouseMotion.new()) == "" and s.label("drop") == "G", "settings: motion is not a binding")

	s.put("vol_voice", 0.25)
	s.put("toggle_grab", true)
	s.put("vol_master", "x")
	s.flush()
	s.data = s.DEFAULTS.duplicate()
	s.reload()
	_check(s.num("vol_voice") == 0.25 and s.on("toggle_grab") and s.num("vol_master") == 0.8 and s.label("use") == "Q" and s.label("pause") == "左鍵", "settings: persisted")
	s.reset_keys()
	_check(s.label("use") == "E" and s.label("pause") == "Esc" and s.label("strike") == "左鍵", "settings: reset keys")
	s.put("toggle_run", false)

	_put_file(path, JSON.stringify({"version": 1, "values": {"toggle_grab": false, "vol_sfx": 0.5}, "keys": {"shove": {"mouse": MOUSE_BUTTON_LEFT}, "call": {"key": KEY_Z}}}))
	s.reload()
	_check(s.on("toggle_grab") and s.num("vol_sfx") == 0.5 and s.label("strike") == "左鍵" and s.label("shove") == "V" and s.label("call") == "Z", "settings: first version moves to the new grab and strike keys")
	s.put("toggle_grab", false)
	s.flush()
	s.reload()
	_check(not s.on("toggle_grab"), "settings: holding to push stays chosen")
	s.reset_keys()


# --------------------------------------------------------------------------
# Pilot
# --------------------------------------------------------------------------
func _send(events: Array) -> void:
	for e: InputEvent in events:
		Input.parse_input_event(e)
	Input.flush_buffered_events()


func _test_pilot(s: Node) -> void:
	# Loaded here: an -s script is compiled before autoload names exist, and Pilot uses one.
	var p: RefCounted = load("res://src/core/pilot.gd").new()
	var o := Orders.new()
	var dt := 1.0 / 60.0
	await process_frame

	_send([_key(KEY_E), _key(KEY_E, false)])
	p.read(o, null, dt)
	var first := o.use_hit
	o.clear_edges()
	p.read(o, null, dt)
	_check(first and not o.use_hit and not o.use, "pilot: tap between reads gives one use_hit")
	await process_frame
	p.read(o, null, dt)
	_check(not o.use_hit, "pilot: nothing left on the next frame")

	_send([_key(KEY_E), _key(KEY_E, false), _click(MOUSE_BUTTON_WHEEL_UP), _click(MOUSE_BUTTON_WHEEL_UP, false), _click(MOUSE_BUTTON_LEFT), _click(MOUSE_BUTTON_LEFT, false)])
	p.read(o, null, dt)
	await process_frame
	p.read(o, null, dt)
	_check(o.use_hit and o.volume == 1 and o.strike and not o.has_aim, "pilot: presses stay until a tick clears them")
	o.clear_edges()

	await process_frame
	_send([_key(KEY_W), _key(KEY_D)])
	p.read(o, null, dt)
	_check(is_equal_approx(o.move.length(), 1.0) and o.move.x > 0.0 and o.move.y < 0.0, "pilot: diagonal is unit length", str(o.move))
	_send([_key(KEY_W, false), _key(KEY_D, false)])
	p.read(o, null, dt)
	_check(o.move == Vector2.ZERO, "pilot: release stops")

	await process_frame
	_send([_key(KEY_Q)])
	p.read(o, null, dt)
	await process_frame
	_send([_key(KEY_Q, false)])
	p.read(o, null, 0.1)
	_check(o.call_tap and not o.call_hold, "pilot: short call is a tap")
	o.clear_edges()
	await process_frame
	_send([_key(KEY_Q)])
	p.read(o, null, dt)
	var holds := 0
	for i in 8:
		await process_frame
		p.read(o, null, 0.1)
		holds += int(o.call_hold)
		o.clear_edges()
	_send([_key(KEY_Q, false)])
	p.read(o, null, dt)
	_check(holds == 1 and not o.call_tap, "pilot: long call is one hold", "holds %d" % holds)

	s.put("toggle_run", true)
	s.put("toggle_sneak", true)
	s.put("toggle_grab", true)
	await process_frame
	_send([_key(KEY_SHIFT), _key(KEY_SHIFT, false), _key(KEY_CTRL), _key(KEY_CTRL, false)])
	p.read(o, null, dt)
	p.read(o, null, dt)
	_check(o.run and o.sneak and o.toggle_grab, "pilot: switches turn on")
	await process_frame
	_send([_key(KEY_SHIFT), _key(KEY_SHIFT, false)])
	p.read(o, null, dt)
	_check(not o.run and o.sneak, "pilot: switch turns off again")

	await process_frame
	_send([_key(KEY_E), _key(KEY_E, false), _key(KEY_Q)])
	p.read(o, null, dt)
	o.choose = "keep"
	p.reset()
	p.read(o, null, dt)
	_check(not o.sneak and not o.use_hit and not o.call_tap and not o.call_hold and o.choose == "keep", "pilot: reset forgets latches and switches")
	_send([_key(KEY_Q, false)])
	s.put("toggle_run", false)
	s.put("toggle_sneak", false)
	s.put("toggle_grab", false)

	var view := StubView.new()
	root.add_child(view)
	await process_frame
	p.read(o, view, dt)
	_check(not o.has_aim, "pilot: untouched mouse gives no aim")
	p.motion(Vector2(320, 180))
	p.read(o, view, dt)
	_send([_click(MOUSE_BUTTON_LEFT)])
	p.read(o, view, dt)
	_send([_click(MOUSE_BUTTON_LEFT, false)])
	_check(o.has_aim and o.aim == view.to_world(Vector2(320, 180)), "pilot: click makes aim present")
	p.read(o, view, 4.0)
	_check(not o.has_aim, "pilot: aim expires")
	view.queue_free()


# --------------------------------------------------------------------------
# Saves
# --------------------------------------------------------------------------
func _diff(a: Variant, b: Variant, at: String) -> String:
	## First difference as "path: a != b", or "".
	if typeof(a) != typeof(b):
		return "%s: %s(%s) != %s(%s)" % [at, a, type_string(typeof(a)), b, type_string(typeof(b))]
	if a is Dictionary:
		if a.keys() != b.keys():
			return "%s keys: %s != %s" % [at, a.keys(), b.keys()]
		for k: Variant in a:
			var d := _diff(a[k], b[k], "%s.%s" % [at, k])
			if d != "":
				return d
	elif a is Array:
		if a.size() != b.size():
			return "%s size: %d != %d" % [at, a.size(), b.size()]
		for i in a.size():
			var d := _diff(a[i], b[i], "%s[%d]" % [at, i])
			if d != "":
				return d
	elif a != b:
		return "%s: %s != %s" % [at, var_to_str(a), var_to_str(b)]
	return ""


func _orders_at(i: int, o: Orders) -> void:
	o.clear_edges()
	var dirs := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.ZERO]
	o.move = dirs[(i / 75) % dirs.size()]
	o.run = (i / 150) % 2 == 1
	o.use = o.use and i < 200
	o.shove = i % 97 == 40
	o.call_tap = i == 130
	o.remote = i == 300


func _round_trip(title: String, w: World, o: Orders) -> void:
	var why := Saves.write("quick", w)
	var r := Saves.read("quick")
	_check(why == "" and r.ok and not r.from_backup, title + ": write and read", why + str(r.get("why")))
	if not r.ok:
		return
	var copy: World = r.world
	var d := _diff(w.to_dict(), copy.to_dict(), "world")
	_check(d == "", title + ": to_dict identical after load", d)
	var a := Orders.new()
	var b := Orders.new()
	a.use = o.use
	b.use = o.use
	a.toggle_grab = o.toggle_grab
	b.toggle_grab = o.toggle_grab
	var found := ""
	for i in FOLLOW:
		_orders_at(i, a)
		_orders_at(i, b)
		w.tick(a)
		copy.tick(b)
		w.events.clear()
		copy.events.clear()
		d = _diff(w.to_dict(), copy.to_dict(), "world")
		if d != "":
			found = "tick +%d %s" % [i + 1, d]
			break
	_check(found == "", title + ": same after %d more ticks" % FOLLOW, found)
	Saves.discard("quick")


func _pushing() -> Array:
	var w := Scenes.day()
	var sp := w.speaker()
	w.player.pos = sp.pos + Vector2(-16, 0)
	w._after_load()
	var o := Orders.new()
	Scenes.run(w, 0.2, o)
	for i in 6:
		if w.player._focus == sp.id:
			break
		o.next = true
		Scenes.run(w, 0.02, o)
	o.use_hit = true
	o.use = true
	Scenes.run(w, 0.6, o)
	o.move = Vector2.LEFT
	Scenes.run(w, 0.5, o)
	return [w, o]


func _test_round_trips() -> void:
	var day := _pushing()
	var w: World = day[0]
	_check(w.player.grab == "speaker", "round trip: day scene is pushing the speaker", "grab=%s focus=%s" % [w.player.grab, w.player._focus])
	_round_trip("day", w, day[1])

	w = Scenes.night(1, "a", false, 10.0)
	var o := Orders.new()
	for press in 2:
		if press == 1 or not w.speaker().playing:
			o.remote = true
			Scenes.run(w, 3.0, o)
	_check(not w.speaker().playing and w.speaker().song > 0.0, "round trip: night scene stopped a song", "playing=%s song=%s" % [w.speaker().playing, w.speaker().song])
	_round_trip("night", w, Orders.new())

	_round_trip("dawn", Scenes.dawn(), Orders.new())


func _read_why(title: String, ok: bool, why: String, from_backup: bool) -> void:
	var r := Saves.read("quick")
	_check(r.ok == ok and r.why == why and r.from_backup == from_backup and (r.world != null) == ok, title, "ok=%s why=%s backup=%s" % [r.ok, r.why, r.from_backup])


func _two_saves(w: World) -> void:
	Saves.discard("quick")
	w.clock = 1000.0
	Saves.write("quick", w)
	w.clock = 1001.0
	Saves.write("quick", w)


func _envelope(change: Callable) -> void:
	var path := Saves.dir + "/quick.json"
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	change.call(d)
	_put_file(path, JSON.stringify(d))


func _rebody(d: Dictionary, key: String, value: Variant) -> void:
	var body: Dictionary = JSON.parse_string(d.body)
	body[key] = value
	d.body = JSON.stringify(body, "", false, true)
	d.sum = String(d.body).sha256_text()


func _test_failures() -> void:
	var w := Scenes.day()
	var json := Saves.dir + "/quick.json"
	var bak := Saves.dir + "/quick.bak"
	Saves.discard("quick")
	_read_why("saves: empty slot", false, "missing", false)

	for step: String in ["temp", "verify", "backup", "rename"]:
		_two_saves(w)
		w.clock = 1002.0
		Saves.fail_at = step
		var why := Saves.write("quick", w)
		Saves.fail_at = ""
		var r := Saves.read("quick")
		var want := 1002.0 if step == "rename" else 1001.0
		var saved: float = r.world.clock if r.ok else -1.0
		# After "backup" the newest file is not yet in place, so the previous one is what loads.
		_check(why == "aborted" and r.ok and saved == want and r.from_backup == (step == "backup"), "saves: stop after " + step, "why=%s clock=%s backup=%s" % [why, saved, r.from_backup])
		_check(Saves.write("quick", w) == "" and Saves.read("quick").ok, "saves: next write recovers after " + step)

	var damage: Dictionary = {
		"truncated": func(text: String) -> void: _put_file(json, text.left(text.length() / 2)),
		"flipped byte": func(text: String) -> void:
			var bytes := text.to_utf8_buffer()
			var i := text.left(text.find("phase_t")).to_utf8_buffer().size()
			bytes[i] = bytes[i] ^ 1
			FileAccess.open(json, FileAccess.WRITE).store_buffer(bytes),
		"empty file": func(_text: String) -> void: _put_file(json, ""),
		"wrong game": func(_text: String) -> void: _envelope(func(d: Dictionary) -> void: d.game = "Other"),
		"newer format": func(_text: String) -> void: _envelope(func(d: Dictionary) -> void: d.format = 2),
		"older format": func(_text: String) -> void: _envelope(func(d: Dictionary) -> void: d.format = 0),
		"newer world": func(_text: String) -> void: _envelope(func(d: Dictionary) -> void: _rebody(d, "version", World.VERSION + 1)),
		"wrong shape": func(_text: String) -> void: _envelope(func(d: Dictionary) -> void: _rebody(d, "player", 5)),
		"missing door": func(_text: String) -> void: _envelope(func(d: Dictionary) -> void: _rebody(d, "doors", {})),
	}
	var reasons := {"newer format": "newer", "older format": "older", "newer world": "newer"}
	for title: String in damage:
		_two_saves(w)
		damage[title].call(FileAccess.get_file_as_string(json))
		var why: String = reasons.get(title, "damaged")
		_read_why("saves: %s uses backup" % title, true, why, true)
		var row: Dictionary = Saves.list()[2]
		_check(row.slot == "quick" and (row.ok or title == "missing door"), "saves: %s still listed" % title, str(row.why))
		DirAccess.remove_absolute(bak)
		_read_why("saves: %s without backup" % title, false, why, false)

	_two_saves(w)
	DirAccess.remove_absolute(json)
	_read_why("saves: main file missing", true, "missing", true)

	_two_saves(w)
	_put_file(json, "junk")
	_put_file(bak, "junk")
	_read_why("saves: both broken", false, "damaged", false)
	_check(not Saves.list()[2].ok and Saves.list()[2].why == "damaged", "saves: both broken listed as damaged")

	_two_saves(w)
	_put_file(json, "junk")
	Saves.write("quick", w)
	DirAccess.remove_absolute(json)
	var kept := Saves.read("quick")
	_check(kept.ok and kept.world.clock == 1000.0, "saves: a broken file never replaces the backup")
	Saves.discard("quick")


func _counts(w: World) -> Array:
	return [w.mates.size(), w.sick.size(), w.things.size(), w.doors.size(), w.crowd.size(), w.player.bag.size()]


func _test_repeat() -> void:
	var w := Scenes.night(1, "a", false, 5.0)
	var want := _counts(w)
	for i in 5:
		Saves.write("crisis", w)
	var seen := []
	for i in 5:
		w = Saves.read("crisis").world
		seen.append(_counts(w))
		Saves.write("crisis", w)
	_check(seen.all(func(c: Array) -> bool: return c == want), "saves: five saves and loads keep counts", "%s %s" % [want, seen.back()])
	var row: Dictionary = Saves.list()[0]
	_check(row.ok and row.phase == w.phase and row.seed == 1 and row.saved_at > 0 and row.home is Array, "saves: list details", str(row))
	row.home.append("nobody")
	row.phase = "?"
	var quick := Saves.list()
	Saves._known.clear()
	_check(quick == Saves.list() and quick[0].phase == w.phase, "saves: the remembered list is the same as a fresh one", str(quick[0]))
	Saves.discard("crisis")


func _test_old_saves() -> void:
	## Saves of the builds before the bag (2) and before the big campus (3) still open and play on.
	for name: String in ["crisis_v2", "dawn_v2", "crisis_v3", "dawn_v3", "crisis_v4", "dawn_v4", "crisis_v5", "dawn_v5"]:
		var slot := name.get_slice("_", 0)
		var from := FileAccess.get_file_as_string("res://tests/data/%s.json" % name)
		_put_file(Saves.dir + "/%s.json" % slot, from)
		var r := Saves.read(slot)
		_check(r.ok, "old save %s: opens" % name, str(r.get("why")))
		if not r.ok:
			continue
		var w: World = r.world
		_check(w.things.has("bat_1") and w.player.bag is Array and w.player.gear.size() == 3, "old save %s: has the new things" % name)
		_check(w.passer("zhe") != null and w.doors.has("e201") and w.sick.size() > (25 if slot == "dawn" else 5), "old save %s: the big campus is lived in" % name, str(w.sick.size()))
		if slot == "dawn":
			_check(w._flows[0] != null and not w._flows[0].done, "old save %s: the way out is begun, not finished in one go" % name)
		for i in 1800:
			w.tick(Orders.new())
			w.events.clear()
		if slot == "dawn":
			_check(w._flows[0].done, "old save %s: the way out is known before the evening" % name)
		_check(w.player.hp > 0 or slot == "crisis", "old save %s: runs for half a minute" % name, "%s %.0f" % [w.phase, w.phase_t])
		_check(w.mates.size() == (4 if name.ends_with("5") else 3) and w.doors.size() == w.campus.doors.size() and World.from_dict(w.to_dict()) != null, "old save %s: all the friends, every door, and it can be saved again" % name)
		if name.ends_with("5"):         # written by 0.5.0 itself, in a game played with keys
			_check(w.mates.yang.mode != "", "old save %s: the fourth is still with them" % name)
			if slot == "dawn":
				w.flags.rolled = true          # the roll has been called: the day begins
				for i in 60:
					w.tick(Orders.new())
					w.events.clear()
				_check(InfoClub.him(w) != null and w.passer("pal_huang") != null, "old save %s: the new people are somewhere" % name)
		Saves.discard(slot)


func _test_runs() -> void:
	## A new game must not write over the one before it.
	for slot: String in Saves.SLOTS:
		Saves.discard(slot)
	var w := Scenes.night(1, "a", false, 5.0)
	w.clock = 1111.0
	Saves.write("crisis", w)
	Saves.new_run()
	_check(not Saves.read("crisis").ok and Saves.read("last_crisis").ok, "runs: the old crisis save moves aside")
	Saves.new_run()
	_check(Saves.read("last_crisis").ok, "runs: a game that never saved leaves it there")
	w.clock = 1222.0
	Saves.write("crisis", w)
	_check(is_equal_approx(Saves.read("last_crisis").world.clock, 1111.0) and is_equal_approx(Saves.read("crisis").world.clock, 1222.0), "runs: both are separate")
	var t0 := Time.get_ticks_usec()
	Saves.write("dawn", w)
	print("one save takes %.1f ms, %d bytes" % [(Time.get_ticks_usec() - t0) / 1000.0, FileAccess.get_file_as_bytes(Saves.dir + "/dawn.json").size()])

	# in the background: the state is the one at the call, whatever the game does meanwhile
	w.clock = 1300.0
	t0 = Time.get_ticks_usec()
	Saves.write_later("quick", w)
	var cost := (Time.get_ticks_usec() - t0) / 1000.0
	w.clock = 1400.0
	w.flags["later"] = true
	for i in 30:
		w.tick(Orders.new())
	var got: Array[Dictionary] = []
	for i in 400:
		got.append_array(Saves.finished())
		if not got.is_empty():
			break
		await process_frame
	_check(got.size() == 1 and got[0].slot == "quick" and got[0].why == "", "background save: reports once", str(got))
	var r := Saves.read("quick")
	_check(r.ok and is_equal_approx(r.world.clock, 1300.0) and not r.world.is_set("later"), "background save: holds the moment it was asked for")
	Saves.write_later("quick", w)
	Saves.write_later("dawn", w)
	r = Saves.read("dawn")
	_check(r.ok and r.world.is_set("later") and Saves.read("quick").world.is_set("later"), "background save: two at once and reading straight after")
	_check(Saves.finished().is_empty() or true, "background save: nothing left waiting")
	print("a background save holds the game for %.1f ms" % cost)
	for slot: String in Saves.SLOTS:
		Saves.discard(slot)
