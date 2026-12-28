extends SceneTree
## Plays whole games through the real program: main scene, key and mouse events, panels.
## Nothing here writes to the world.
## PLAN is a whole game from sim_plans.gd or one acceptance case from play_cases.gd.
##   sbx.py NAME -- --headless --fixed-fps 60 -s res://tests/play_keys.gd ++ PLAN --play --seed 1 --unattended [--shots DIR [--every S --from S]] [--until GAME_SECONDS]
## With --times the wall time of every frame is kept and summed up per part of the day (use a window, --disable-vsync and no --fixed-fps).
## With --shots (and a window instead of --headless) a picture is saved at each story beat.

const BEATS := {"slot_used": 0.4, "cut_start": 0.8, "cut_move": 0.8, "dialog": 1.0, "bell": 1.0, "wave": 2.0, "dusk": 1.5, "nightfall": 1.5, "lock_set": 0.2, "blackout": 2.0, "song_start": 6.0, "section": 1.0, "on_cart": 0.8,
	"hurt": 0.1, "door_broken": 0.3, "rest": 1.2, "dawn": 2.5, "roll_name": 1.6, "panel": 0.6, "down": 1.0, "arrived": 0.5, "wedge": 0.5}

var main: Node
var bot                     # KeyBot, loaded late: it needs the autoloads
var shots := ""
var _last := -1
var _wants: Array = []      # [seconds left, name]
var _n := 0
var _frames := 0
var _t0 := 0
var _shown := 0
var _until := INF
var _every := 0.0
var _from := 0.0
var _tick_shot := 0.0
var _times := {}            # part of the day -> frame times in ms
var _timed := false
var _before := 0
var _most := {}
var _slow: Array = []       # [ms, world time, of it the player bot, of it drawing]
var _bot_us := 0
var _draw_us := 0
var _draw_from := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--shots")
	shots = a[i + 1] if i >= 0 else ""
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	i = a.find("--until")
	_until = float(a[i + 1]) if i >= 0 else INF
	_timed = "--times" in a
	if _timed:
		RenderingServer.frame_pre_draw.connect(func() -> void: _draw_from = Time.get_ticks_usec())
		RenderingServer.frame_post_draw.connect(func() -> void: _draw_us = Time.get_ticks_usec() - _draw_from)
	i = a.find("--every")            # a picture every S seconds as the player sees them, menus included
	_every = float(a[i + 1]) if i >= 0 else 0.0
	i = a.find("--from")
	_from = float(a[i + 1]) if i >= 0 else 0.0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var script: GDScript = load("res://tests/play_bot.gd")
	if script == null or not script.can_instantiate():
		quit(2)
		return
	bot = script.new(main, root.get_node("Settings"))
	_t0 = Time.get_ticks_msec()
	var case := false
	var from: GDScript = load("res://tests/sim_plans.gd")
	for path: String in ["res://tests/play_cases.gd", "res://tests/play_days.gd", "res://tests/play_east.gd"]:
		var cases: GDScript = load(path)
		if cases != null and cases.can_instantiate() and cases.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == a[0]):
			from = cases
			case = true
	await Callable(from, a[0]).call(bot)
	if case:
		await process_frame
		_tell()
		_sum_up()
		print("CASE %s: %s  %d checks, %d failed  %s  (%.0f s of game in %.0f s)" % [a[0], "OK" if bot.failed == "" and bot.bad == 0 and bot.checks > 0 else "NO",
			bot.checks, bot.bad, bot.failed, main.world.time, (Time.get_ticks_msec() - _t0) / 1000.0])
		quit(0 if bot.failed == "" and bot.bad == 0 else 1)
		return
	for _k in (260 if shots != "" else 20):
		await process_frame
	var w: World = main.world
	var ok: bool = bot.failed == "" and w.is_set("goal_done")
	print("%s seed %d with keys: %s  %s  home %s  hp %d  game %.0f s, wall %.0f s, %d frames, %d presses" % [a[0], w.seed_value, "OK" if ok else "NO",
		bot.failed, w.flags.get("home_ids", []), w.player.hp, w.time, (Time.get_ticks_msec() - _t0) / 1000.0, _frames, bot.pressed_total])
	Drive.write(bot, "keys_%s_%d" % [a[0], w.seed_value])
	quit(0 if ok else 1)


func _process(dt: float) -> bool:
	if bot == null:
		return false
	_frames += 1
	if _timed:
		_time_it()
	if main.world.time > _until:
		_sum_up()
		print("stopped at %.0f s: %s, %d frames in %.1f s" % [main.world.time, bot.brief() if bot.has_method("brief") else "", _frames, (Time.get_ticks_msec() - _t0) / 1000.0])
		quit()
		return false
	var from := Time.get_ticks_usec()
	_play(dt)
	_bot_us = Time.get_ticks_usec() - from
	return false


func _play(dt: float) -> void:
	if main.world != bot.w:
		bot.w = main.world
	if main.world.tick_n != _last:
		_last = main.world.tick_n
		Drive.listen(bot, main.recent)
		_keep(main.recent)
		if shots != "" and _every <= 0.0:
			_watch(main.recent)
		bot.after_tick()
	bot.feed(dt)
	_tell()
	if _every > 0.0 and main.world.time >= _from:
		_tick_shot -= dt
		if _tick_shot <= 0.0:
			_tick_shot = _every
			_wants.append([0.0, "t%05.1f" % main.world.time])
	for q: Array in _wants.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			_wants.erase(q)
			_n += 1
			root.get_texture().get_image().save_png("%s/%03d_%s.png" % [shots, _n, q[1]])


func _keep(events: Array[Dictionary]) -> void:
	## Every save the game writes by itself is also kept under its day, as a place to start from.
	for e in events:
		if e.e == "saved" and String(e.get("why", "")) == "" and e.slot in ["crisis", "dawn"]:
			DirAccess.make_dir_recursive_absolute(Saves.dir + "/steps")
			DirAccess.copy_absolute("%s/%s.json" % [Saves.dir, e.slot], "%s/steps/%s_%d.json" % [Saves.dir, e.slot, main.world.day])


func _time_it() -> void:
	var now := Time.get_ticks_usec()
	var w: World = main.world
	if _before > 0 and _frames > 120:          # the first two seconds load things
		var part: String = w.phase + (" with song" if w.speaker().playing else "")
		if not _times.has(part):
			_times[part] = PackedFloat32Array()
			_most[part] = 0
		var ms := (now - _before) / 1000.0
		ms -= _bot_us / 1000.0          # the player bot looks for its way inside the frame; a person does not
		_times[part].append(ms)
		if ms > 25.0:
			_slow.append([ms, w.time, _bot_us / 1000.0, _draw_us / 1000.0])
		_most[part] = maxi(_most[part], w.sick.filter(func(s: Sick) -> bool: return s.delay <= 0.0).size() + w.crowd.filter(func(q: Passer) -> bool: return not q.gone).size())
	_before = now


func _sum_up() -> void:
	_slow.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for q: Array in _slow.slice(0, 8):
		print("TIMES slow frame %6.1f ms at %6.1f s (and the bot %.1f), of it drawing %.1f" % q)
	for part: String in _times:
		var t: PackedFloat32Array = _times[part]
		t.sort()
		var all := 0.0
		var late := 0
		for ms in t:
			all += ms
			late += 1 if ms > 1000.0 / 60.0 else 0
		print("TIMES %-16s %6d frames in %4.0f s, up to %2d walkers: average %5.2f ms, half under %5.2f, 95%% under %5.2f, 99%% under %5.2f, worst %6.1f, over 16.7 ms %.2f%%" % [part,
			t.size(), all / 1000.0, _most[part], all / t.size(), t[t.size() / 2], t[int(t.size() * 0.95)], t[int(t.size() * 0.99)], t[-1], 100.0 * late / t.size()])


func _tell() -> void:
	while _shown < bot.story.size():
		print("%5.1fs %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, bot.story[_shown]])
		_shown += 1


func _watch(events: Array[Dictionary]) -> void:
	for e in events:
		if BEATS.has(e.e):
			_wants.append([BEATS[e.e], "%s_%s" % [e.e, e.get("name", e.get("who", e.get("sec", "")))]])
