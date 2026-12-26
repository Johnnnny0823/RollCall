class_name Pilot
extends RefCounted
## Keyboard and mouse to Orders, once per rendered frame. Held things are overwritten every
## frame; presses are only ever added, so one cannot vanish between two simulation ticks.

const CALL_HOLD := 0.35
const AIM_KEEP := 3.0        ## seconds the cursor stays in charge of aiming after it was touched
const _BUTTONS := MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE

var _taken := {}             ## action -> process frame whose press was already used
var _run_on := false
var _sneak_on := false
var _call_down := false
var _call_t := 0.0
var _mouse := Vector2.INF
var _at := Vector2.INF       ## last cursor position reported to this window
var _aim_left := 0.0
var _clicked := false        ## a mouse button was among this frame's presses
var _orders: Orders


func read(o: Orders, view: Node, dt: float) -> void:
	# `view` is a StageView; typed loosely so this file does not depend on the view's code.
	_orders = o
	_clicked = false
	_held(o)
	_edges(o)
	_call(o, dt)
	_aim(o, view, dt)


func motion(at: Vector2) -> void:
	_at = at


func reset() -> void:
	_run_on = false
	_sneak_on = false
	_call_down = false
	_mouse = Vector2.INF
	_aim_left = 0.0
	# Whatever was pressed on the way out of a panel must not act in the world.
	for a: String in Settings.BINDS:
		_taken[a] = Engine.get_process_frames()
	if _orders != null:
		var choice := _orders.choose
		_orders.clear_edges()
		_orders.choose = choice
		_orders.move = Vector2.ZERO
		_orders.run = false
		_orders.sneak = false
		_orders.use = false
		_orders.spray = false


func _tapped(action: String) -> bool:
	# "Just pressed" stays true for the whole frame, so a second read must not count it again.
	var frame := Engine.get_process_frames()
	if not Input.is_action_just_pressed(action) or _taken.get(action, -1) == frame:
		return false
	_taken[action] = frame
	var bind: Dictionary = Settings.binds[action]
	if bind.has("mouse") and bind.mouse < MOUSE_BUTTON_WHEEL_UP:
		_clicked = true
	return true


func _held(o: Orders) -> void:
	o.move = Input.get_vector("move_left", "move_right", "move_up", "move_down").normalized()
	_run_on = Settings.on("toggle_run") and _run_on != _tapped("run")
	_sneak_on = Settings.on("toggle_sneak") and _sneak_on != _tapped("sneak")
	o.run = _run_on if Settings.on("toggle_run") else Input.is_action_pressed("run")
	o.sneak = _sneak_on if Settings.on("toggle_sneak") else Input.is_action_pressed("sneak")
	o.use = Input.is_action_pressed("use")
	o.spray = Input.is_action_pressed("strike")
	o.toggle_grab = Settings.on("toggle_grab")


func _edges(o: Orders) -> void:
	o.use_hit = _tapped("use") or o.use_hit
	o.strike = _tapped("strike") or o.strike
	o.shove = _tapped("shove") or o.shove
	o.heal = _tapped("heal") or o.heal
	o.throw = _tapped("throw") or o.throw
	o.remote = _tapped("remote") or o.remote
	o.rotate = _tapped("rotate") or o.rotate
	o.next = _tapped("next_target") or o.next
	o.drop = _tapped("drop") or o.drop
	if _tapped("volume_up"):
		o.volume += 1
	if _tapped("volume_down"):
		o.volume -= 1


func _call(o: Orders, dt: float) -> void:
	if _tapped("call"):
		if _call_down:       # let go and pressed again between two frames
			o.call_tap = true
		_call_down = true
		_call_t = 0.0
	elif _call_down:
		_call_t += dt
	if not _call_down:
		return
	if _call_t >= CALL_HOLD:
		o.call_hold = true
		_call_down = false
	elif not Input.is_action_pressed("call"):
		o.call_tap = true
		_call_down = false


func _aim(o: Orders, view: Node, dt: float) -> void:
	_aim_left = maxf(0.0, _aim_left - dt)
	if view == null or _at == Vector2.INF:
		o.has_aim = false
		return
	var moved := _mouse != Vector2.INF and _at.distance_squared_to(_mouse) > 1.0
	_mouse = _at
	if moved or _clicked or Input.get_mouse_button_mask() & _BUTTONS:
		_aim_left = AIM_KEEP
	o.aim = view.to_world(_at)
	o.has_aim = _aim_left > 0.0
