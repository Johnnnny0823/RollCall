extends SceneTree
## Plays whole games through the real program: main scene, key and mouse events, panels.
## Nothing here writes to the world.
## PLAN is a whole game from sim_plans.gd or one acceptance case from play_cases.gd.
##   sbx.py NAME -- --headless --fixed-fps 60 -s res://tests/play_keys.gd ++ PLAN --play --seed 1 --unattended [--shots DIR [--every S --from S]] [--until GAME_SECONDS]
## With --shots (and a window instead of --headless) a picture is saved at each story beat.

const BEATS := {"slot_used": 0.4, "gate_first": 1.2, "siren": 1.0, "blackout": 2.0, "song_start": 6.0, "section": 1.0, "on_cart": 0.8,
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
	var cases: GDScript = load("res://tests/play_cases.gd")
	var case := cases != null and cases.can_instantiate() and cases.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == a[0])
	await Callable(cases if case else load("res://tests/sim_plans.gd"), a[0]).call(bot)
	if case:
		await process_frame
		_tell()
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
	if main.world.time > _until:
		print("stopped at %.0f s: %s, %d frames in %.1f s" % [main.world.time, bot.brief() if bot.has_method("brief") else "", _frames, (Time.get_ticks_msec() - _t0) / 1000.0])
		quit()
		return false
	if main.world != bot.w:
		bot.w = main.world
	if main.world.tick_n != _last:
		_last = main.world.tick_n
		Drive.listen(bot, main.recent)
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
	return false


func _tell() -> void:
	while _shown < bot.story.size():
		print("%5.1fs %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, bot.story[_shown]])
		_shown += 1


func _watch(events: Array[Dictionary]) -> void:
	for e in events:
		if BEATS.has(e.e):
			_wants.append([BEATS[e.e], "%s_%s" % [e.e, e.get("name", e.get("who", e.get("sec", "")))]])
