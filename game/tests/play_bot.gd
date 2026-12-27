class_name KeyBot
extends Bot
## The same bot, but its hands are a keyboard and a mouse: every wish becomes real input
## events for the running program, which has to turn them back into Orders by itself.

signal framed

const TAPS := {"strike": "strike", "heal": "heal", "shove": "shove", "throw": "throw", "remote": "remote", "rotate": "rotate", "next": "next_target", "drop": "drop"}

var main: Node
var binds: Dictionary
var cursor := Vector2(640, 360)
var log_input := false
var pressed_total := 0
var checks := 0
var bad := 0
var _held := {}
var _lift: Array[String] = []       ## released on the next frame
var _call_left := 0.0
var _panel_t := 0.0
var _picking := false
var hands_off := false        ## the case answers conversations itself
var _answer := ""             ## what to say when a conversation asks; "" = the last answer, which decides nothing
var _talk_t := 0.0


func _init(program: Node, settings: Node) -> void:
	super(program.world)
	main = program
	binds = settings.binds
	o.toggle_grab = settings.on("toggle_grab")


func feed(dt: float) -> void:
	## Called once per rendered frame, before the program reads the keyboard.
	framed.emit()
	for a in _lift:
		_hand(a, false)
	_lift.clear()
	if main.hud.blocks_game() or main.menu.is_open():
		for a: String in ["move_up", "move_down", "move_left", "move_right", "run", "sneak", "use"]:
			_hand(a, false)
		o.clear_edges()
		if String(main.hud.panel_name) == "talk":
			if not hands_off:
				_read_on(dt)
			return
		_panel_t += dt
		if not _picking and main.hud.blocks_game() and _panel_t > 0.7 and String(main.hud.panel_name) != "recap":
			tap_key("pause")
			_panel_t = 0.0
		return
	_panel_t = 0.0
	_hand("move_left", o.move.x < -0.35)
	_hand("move_right", o.move.x > 0.35)
	_hand("move_up", o.move.y < -0.35)
	_hand("move_down", o.move.y > 0.35)
	_hand("run", o.run)
	_hand("sneak", o.sneak)
	if o.has_aim:
		point(main.view.to_screen(o.aim))
	if o.use_hit:
		_hand("use", false)
		_hand("use", true)
		if not o.use:
			_lift.append("use")
	else:
		_hand("use", o.use)
	for k: String in TAPS:
		if o.get(k):
			tap_key(TAPS[k])
	if o.volume != 0:
		tap_key("volume_up" if o.volume > 0 else "volume_down")
	if o.call_tap:
		tap_key("call")
	if o.call_hold:
		_call_left = 0.45
	if _call_left > 0.0:
		_call_left -= dt
		_hand("call", _call_left > 0.0)
	o.clear_edges()
	o.has_aim = false


func _read_on(dt: float) -> void:
	## Reads a conversation at a brisk pace and answers with the number keys.
	_talk_t += dt
	var p: Node = main.hud.panel
	if p == null or _talk_t < 0.45 or not p.live:
		return
	_talk_t = 0.0
	if not p.asking_now():
		_key(KEY_ENTER)
		return
	var n: int = p.answers.size() - 1
	for i in p.answers.size():
		if String(p.answers[i][1]) == _answer:
			n = i
	_answer = ""
	_key((KEY_1 + n) as Key)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var k := InputEventKey.new()
		k.physical_keycode = code
		k.keycode = code
		k.pressed = down
		Input.parse_input_event(k)
	pressed_total += 1


func reply(id: String, what: String) -> bool:
	_answer = what
	if not await tap(id, 1.0):
		return false
	for _i in 900:
		await framed
		if not main.hud.blocks_game():
			break
	return true


func tap_key(action: String) -> void:
	if _held.get(action, false):
		_hand(action, false)
	_hand(action, true)
	_lift.append(action)


func _hand(action: String, down: bool) -> void:
	if _held.get(action, false) == down:
		return
	_held[action] = down
	var b: Dictionary = binds[action]
	if b.has("key"):
		var k := InputEventKey.new()
		k.physical_keycode = b.key
		k.keycode = b.key
		k.pressed = down
		Input.parse_input_event(k)
	elif b.has("mouse"):
		_button(b.mouse, down)
	if down:
		pressed_total += 1


func _button(index: int, down: bool) -> void:
	var m := InputEventMouseButton.new()
	m.button_index = index as MouseButton
	m.pressed = down
	m.position = cursor
	m.global_position = cursor
	Input.parse_input_event(m)


func point(at: Vector2) -> void:
	if at.distance_to(cursor) < 0.5:
		return
	var m := InputEventMouseMotion.new()
	m.relative = at - cursor
	m.position = at
	m.global_position = at
	cursor = at
	Input.parse_input_event(m)


# --------------------------------------------------------------------------
# Panels, worked with the mouse
# --------------------------------------------------------------------------
func page() -> Node:
	return main.menu.page if main.menu.page != null else main.hud.panel


func strike(code: Key) -> void:
	## Any key at all, bound or not.
	for down: bool in [true, false]:
		var k := InputEventKey.new()
		k.physical_keycode = code
		k.keycode = code
		k.pressed = down
		Input.parse_input_event(k)
		await framed


func check(ok: bool, what: String, detail := "") -> void:
	checks += 1
	bad += 0 if ok else 1
	say("%s %s%s" % ["PASS" if ok else "FAIL", what, "" if detail == "" else "  [%s]" % detail])


func click(id: String) -> bool:
	for _i in 90:
		var now := page()
		if now != null and now.t > 0.25 and now.live:
			var s: Dictionary = now.find(id)
			if not s.is_empty() and s.on:
				point(Vector2(Rect2(s.r).get_center()) * UiLook.u)
				await framed
				_button(MOUSE_BUTTON_LEFT, true)
				await framed
				_button(MOUSE_BUTTON_LEFT, false)
				await framed
				return true
		await framed
	return fail("no button %s on the open page (%s %s)" % [id, main.menu.page_name, main.hud.panel_name])


func choose(what: String) -> bool:
	var kind := what.get_slice(":", 0)
	if kind in ["make", "stash", "unstash", "wear", "use"]:
		return await _from_bag(what)
	var spot: Array = {"duty": ["duty_board", "duty"], "plan": ["blackboard", "board"], "horn": ["intercom", "intercom"], "call": ["intercom", "intercom"]}[kind]
	if not await go(w.anchor(spot[0]) + (Vector2(0, 16) if not kind in ["horn", "call"] else Vector2.ZERO), 14.0):
		return false
	_picking = true
	halt()
	if not await target(spot[1]):
		_picking = false
		return fail("could not reach the panel for " + what)
	o.use_hit = true           # the world stands still from here on, so count frames, not ticks
	for _i in 60:
		await framed
		if main.hud.panel != null:
			break
	var ok := false
	if what == "duty:finish":
		ok = await click("finish") and await click("yes")
	else:
		ok = await click(what)
	for _i in 60:
		if not main.hud.blocks_game():
			break
		await framed
	for _i in 4:             # the order is taken by the next step of the world
		await ticked
	_picking = false
	return ok


func _from_bag(what: String) -> bool:
	## The bag page: open it with its key, find the button, click it, close it again.
	_picking = true
	halt()
	tap_key("bag")
	for _i in 60:
		await framed
		if main.hud.panel != null:
			break
	var ok := await click(what)
	if main.hud.panel != null and main.hud.panel.leaving < 0.0:
		tap_key("bag")
	for _i in 60:
		if not main.hud.blocks_game():
			break
		await framed
	for _i in 4:             # the order is taken by the next step of the world
		await ticked
	_picking = false
	return ok
