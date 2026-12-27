extends Node
## The program around the simulation: one clock, one world, and the order in which the
## picture, the interface and the sound hear about it.
##
## Boot arguments after `++`, for tests and captures:
##   --play  --seed N  --load SLOT  --saves DIR  --unattended (no pause when focus is lost)

const LONGEST := 0.1             ## a hitch slows the game down instead of skipping ahead
const BUDGET_US := 9000          ## most time per frame spent on ticks
const HURRY_US := 14000          ## the same while time is being skipped: one frame of sixty, nearly all of it
const REST_SPEED := 14.0         ## how much faster the night passes for someone lying down
const HURRY := 6.0               ## the same for a player holding the hurry key while nothing can happen
const LISTEN := 2.6              ## seconds at normal speed after somebody speaks
const STOPS := {"shove_hit": 0.05, "hurt": 0.09, "door_broken": 0.06, "mate_hurt": 0.03, "swing_hit": 0.045, "sick_down": 0.06, "mate_down": 0.08}
const DOWN_WAIT := 2.4
const TITLE_SPOT := Vector2(41.5, 25.6) * 16.0

var world: World
var orders := Orders.new()
var pilot := Pilot.new()
var view := StageView.new()
var hud := Hud.new()
var menu := Menu.new()
var audio := AudioDirector.new()
var playing := false             ## false while the title is up and the campus idles behind it
var unattended := false
var recent: Array[Dictionary] = []     ## last frame's events, for tests that watch

var _idle := Orders.new()
var _acc := 0.0
var _stop := 0.0
var _listen := 0.0
var _down := -1.0
var _was_open := false
var _was_blocked := false


func _ready() -> void:
	get_tree().auto_accept_quit = true
	Art.warm()
	UiLook.pix()
	UiLook.pen()
	for n: Node in [view, hud, menu, audio]:
		add_child(n)
	hud.pick.connect(_picked)
	hud.ask.connect(_asked)
	menu.new_game.connect(new_game)
	menu.new_eve.connect(new_eve)
	menu.load_game.connect(load_game)
	menu.resume.connect(_resume)
	menu.to_title.connect(title)
	menu.quit.connect(func() -> void: get_tree().quit())
	_boot(OS.get_cmdline_user_args())


func _boot(a: PackedStringArray) -> void:
	unattended = "--unattended" in a
	var saves := _arg(a, "--saves")
	if saves != "":
		Saves.dir = saves
	var slot := _arg(a, "--load")
	if slot != "" and load_game(slot):
		return
	if "--eve" in a:
		new_eve(int(_arg(a, "--seed")))
	elif "--play" in a:
		new_game(int(_arg(a, "--seed")))
	else:
		title()


static func _arg(a: PackedStringArray, key: String) -> String:
	var i := a.find(key)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else ""


# --------------------------------------------------------------------------
# Which world is running
# --------------------------------------------------------------------------
func title() -> void:
	_enter(World.fresh(randi() % 9000 + 1), false)
	view.camera_lock = TITLE_SPOT
	menu.open_title()


func new_game(seed_number: int) -> void:
	Saves.new_run()
	_enter(World.fresh(seed_number if seed_number > 0 else randi() % 9999 + 1), true)


func new_eve(seed_number: int) -> void:
	## From the evening before.
	Saves.new_run()
	_enter(World.eve(seed_number if seed_number > 0 else randi() % 9999 + 1), true)


func load_game(slot: String) -> bool:
	var r := Saves.read(slot)
	if not r.ok:
		return false          # the menu lists why; whatever was running goes on
	_enter(r.world, true)
	if r.from_backup:
		world.cue("loaded", world.player.pos, {"slot": slot, "why": r.why})
	return true


func _enter(w: World, play: bool) -> void:
	world = w
	playing = play
	_acc = 0.0
	_stop = 0.0
	_listen = 0.0
	_down = -1.0
	view.camera_lock = Vector2.INF
	hud.visible = play
	if play:
		menu.close()
	orders.clear_edges()
	pilot.reset()
	view.bind(w)
	hud.bind(w)
	audio.bind(w)


func _resume() -> void:
	menu.close()
	pilot.reset()


func _picked(choice: String) -> void:
	if hud.panel == null or not hud.panel.live:
		orders.choose = choice
		return
	_idle.choose = choice          # the bag stays open, so the world takes one step for the sheet to show it
	world.tick(_idle)
	_idle.clear_edges()


func _asked(what: String) -> void:
	match what:
		"retry_crisis":
			load_game("crisis")
		"restart_same":
			new_game(world.seed_value)
		"restart_new":
			new_game(0)
		"title":
			title()


# --------------------------------------------------------------------------
# Every frame
# --------------------------------------------------------------------------
func _process(dt: float) -> void:
	dt = minf(dt, LONGEST)
	_keys()
	var open := menu.is_open()
	if open != _was_open:
		_was_open = open
		audio.menu(open)
	var blocked := hud.blocks_game()
	if blocked != _was_blocked:
		_was_blocked = blocked
		pilot.reset()
	var running := not playing or not (open or blocked)
	if playing and running:
		pilot.read(orders, view, dt)
	if running:
		_run(dt)
	var ev := world.events.duplicate()
	world.events.clear()
	_react(ev)
	recent = ev
	view.consume(ev, world)
	if playing:
		hud.consume(ev, world, view)
	audio.consume(ev, world)
	var still := dt if running else 0.0
	view.frame(world, clampf(_acc / Tune.DT, 0.0, 1.0), still)
	if playing:
		hud.frame(world, view, dt if not open else 0.0)
	audio.frame(world, view, dt)
	if _down > 0.0 and not open:
		_down -= dt
		if _down <= 0.0:
			menu.open_down(world)


func _run(dt: float) -> void:
	if _stop > 0.0:
		_stop -= dt
		return
	_listen -= dt
	var pace := 1.0
	if playing and world.flags.has("cut"):
		pace = HURRY if Input.is_action_pressed("use") or Input.is_physical_key_pressed(KEY_ENTER) else 1.0
	elif world.is_set("resting") and _listen <= 0.0:
		pace = REST_SPEED
	elif playing and Input.is_action_pressed("hurry") and Story.calm(world):
		pace = HURRY
	hud.set("hurried", pace == HURRY)
	_acc += dt * pace
	var end := Time.get_ticks_usec() + (HURRY_US if pace == HURRY else BUDGET_US)
	while _acc >= Tune.DT:
		_acc -= Tune.DT
		world.tick(orders if playing else _idle)
		orders.clear_edges()
		if Time.get_ticks_usec() > end or (pace == HURRY and not world.flags.has("cut") and not Story.calm(world)):
			_acc = 0.0
	_acc = maxf(_acc, 0.0)


func _react(ev: Array[Dictionary]) -> void:
	## What the program itself does about events. Hit-stop skips ticks, so the outcome of a
	## fight never depends on it.
	var more: Array[Dictionary] = []
	for e in ev:
		match e.e:
			"save":
				Saves.write_later(e.slot, world)
			"say":
				_listen = LISTEN
			"eve_over":
				_enter.call_deferred(World.after(world), true)
			"down":
				_down = DOWN_WAIT
		if STOPS.has(e.e):
			_stop = maxf(_stop, STOPS[e.e] * Settings.num("shake"))
	for r in Saves.finished():
		more.append({"e": "saved", "pos": world.player.pos, "slot": r.slot, "why": r.why})
	ev.append_array(more)


func _keys() -> void:
	if not playing or menu.is_open():
		return
	if Input.is_action_just_pressed("pause"):
		if not hud.back():
			pause()
	elif Input.is_action_just_pressed("book"):
		hud.toggle_book()
	elif Input.is_action_just_pressed("bag"):
		hud.toggle_bag()
	elif Input.is_action_just_pressed("map") and hud.has_method("toggle_map"):
		hud.call("toggle_map")
	elif Input.is_action_just_pressed("tasks"):
		hud.toggle_tasks()
	elif Input.is_action_just_pressed("dev_overlay"):
		view.dev_overlay = not view.dev_overlay
	elif Input.is_action_just_pressed("quick_save") and world.flags.has("cut"):
		hud.top.news(Words.NOTICE.save_wait)
	elif Input.is_action_just_pressed("quick_save") and world.player.hp > 0 and not hud.blocks_game() and not world.flags.has("cut"):
		world.cue("save", world.player.pos, {"slot": "quick"})


func pause() -> void:
	if playing and not menu.is_open() and _down < 0.0:
		menu.open_pause()
		pilot.reset()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pilot.motion((event as InputEventMouse).position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and world != null and not unattended:
		pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		pilot.reset()
	elif what == NOTIFICATION_EXIT_TREE:
		Saves.settle()
