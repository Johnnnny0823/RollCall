class_name UiPage
extends Node2D
## A sheet the player can work with: it draws itself, moves its focus with the arrow keys,
## the walking keys or the mouse, and says what was chosen. Menu pages and the panels
## inside the game share it, so they all behave the same way.

signal chosen(id: String)

var spots: Array[Dictionary] = []      ## {id, r (design px), kind, on, ...}
var at := 0                            ## index of the focused spot
var t := 0.0                           ## seconds since it opened
var leaving := -1.0                    ## counts up while it closes
var live := true
var base := Vector2i.ZERO              ## top left of the object, design px
var extent := Vector2i(600, 330)
var ring := true                       ## draw the default focus frame
var full := false                      ## the page covers the window instead of floating
var linear := false                    ## up and down simply walk through the list
var asking := {}                       ## a yes/no question laid over the page: {text, id, yes, no}

var _stamp := -1
var _drag := -1
var _mouse := false                    ## last used the mouse
var _pulse := 0.0


func open() -> void:
	t = 0.0
	leaving = -1.0
	_refit()
	at = _first()


func _refit() -> void:
	_stamp = UiLook.stamp
	if full:
		extent = UiLook.size
	base = Vector2i((UiLook.size - extent) / 2)
	if not full:           # leave the last line of the window to the key help
		base.y = maxi(6, mini(base.y, UiLook.size.y - 28 - extent.y))
	var keep: String = spots[at].id if at < spots.size() and at >= 0 else ""
	spots.clear()
	if asking.is_empty():
		layout()
	else:
		var y := (extent.y - 126) / 2 + 90
		spot("yes", extent.x / 2 - 120, y, 110, 21)
		spot("no", extent.x / 2 + 10, y, 110, 21)
	for i in spots.size():
		if spots[i].id == keep:
			at = i
	at = clampi(at, 0, maxi(0, spots.size() - 1))
	queue_redraw()


func layout() -> void:
	## Fill `spots`. Called on opening and whenever the window or the keys change.
	pass


func step(dt: float) -> void:
	## Called every frame by whoever shows the page.
	if _stamp != UiLook.stamp:
		_refit()
	t += dt
	_pulse += dt
	if leaving >= 0.0:
		leaving += dt
	var k := clampf(t / 0.16, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	if leaving >= 0.0:
		k = 1.0 - clampf(leaving / 0.11, 0.0, 1.0)
	modulate.a = k
	var y := roundf((1.0 - k) * 14.0) * UiLook.u
	if position.y != y:
		position.y = y
	tick(dt)
	queue_redraw()


func tick(_dt: float) -> void:
	pass


func question(text: String, id: String, yes: String, no: String) -> void:
	asking = {"text": text, "id": id, "yes": yes, "no": no, "from": focused()}
	_refit()
	focus("no")            # the harmless answer is the one under the cursor


func _answer(yes: bool) -> void:
	var q := asking
	asking = {}
	_refit()
	focus(q.from)
	if yes:
		chosen.emit(q.id)


func draw_question(pen: UiPen) -> void:
	## Call last in _draw.
	if asking.is_empty():
		return
	var x := base.x + (extent.x - 300) / 2
	var y := base.y + (extent.y - 126) / 2
	pen.box(-4, -20, UiLook.size.x + 8, UiLook.size.y + 40, Color(UiLook.INK, 0.5))
	pen.tex(UiLook.made("ask", func() -> Texture2D: return UiArt.slip(300, 126, UiLook.PAPER, 8).tex()), x, y)
	pen.tape(x + 120, y - 6, 60, 13, "cream", 3)
	var list := UiLook.block(asking.text, 256, 17)
	pen.hand_lines(list, x + 22, y + (28 if list.size() < 3 else 16), UiLook.INK1, 17, 24)
	tab(pen, find("yes"), asking.yes, "red", 4)
	tab(pen, find("no"), asking.no, "cream", 7)
	if not ring:
		frame_focus(pen, spots[at])
	foot(pen, [["=← →", Words.PICK], ["use", Words.MENU.yes], ["pause", asking.no]])


func leave() -> void:
	if leaving < 0.0:
		leaving = 0.0
		live = false


func gone() -> bool:
	return leaving > 0.11


func spot(id: String, x: int, y: int, w: int, h: int, kind := "button", more := {}) -> void:
	## Coordinates are relative to `base`.
	var d := {"id": id, "r": Rect2i(base.x + x, base.y + y, w, h), "kind": kind, "on": true}
	d.merge(more, true)
	spots.append(d)


func find(id: String) -> Dictionary:
	for s in spots:
		if s.id == id:
			return s
	return {}


func focus(id: String) -> void:
	for i in spots.size():
		if spots[i].id == id:
			at = i


func focused() -> String:
	return spots[at].id if at >= 0 and at < spots.size() else ""


func is_on(id: String) -> bool:
	return focused() == id


func _first() -> int:
	for i in spots.size():
		if spots[i].on:
			return i
	return 0


# --------------------------------------------------------------------------
# Input
# --------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if not live or not visible or t < 0.05:
		return
	if handle(event):
		get_viewport().set_input_as_handled()


func handle(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		var p := (event as InputEventMouseMotion).position / UiLook.u
		if _drag >= 0:
			_slide(_drag, p)
			return true
		var i := _under(p)
		if i >= 0 and (i != at or not _mouse):
			_mouse = true
			at = i
			moved()
		return true
	if event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		var p := b.position / UiLook.u
		if b.button_index == MOUSE_BUTTON_LEFT:
			if b.pressed:
				_mouse = true
				var i := _under(p)
				if i >= 0:
					at = i
					if spots[i].kind == "slider":
						_drag = i
						_slide(i, p)
					else:
						_choose(spots[i])
			else:
				_drag = -1
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			wheel(-1)
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			wheel(1)
		return true
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed:
			return false
		var d := _way(k)
		if d != Vector2i.ZERO:
			_mouse = false
			_go(d)
			return true
		if k.echo:
			return false
		if _accepts(k):
			_mouse = false
			if at < spots.size() and spots[at].on:
				_choose(spots[at])
			return true
	return false


func _choose(s: Dictionary) -> void:
	if asking.is_empty():
		press(s)
	else:
		_answer(s.id == "yes")


static func _way(k: InputEventKey) -> Vector2i:
	match k.keycode if k.keycode != KEY_NONE else k.physical_keycode:
		KEY_UP: return Vector2i.UP
		KEY_DOWN: return Vector2i.DOWN
		KEY_LEFT: return Vector2i.LEFT
		KEY_RIGHT: return Vector2i.RIGHT
	for q: Array in [["move_up", Vector2i.UP], ["move_down", Vector2i.DOWN], ["move_left", Vector2i.LEFT], ["move_right", Vector2i.RIGHT]]:
		if InputMap.has_action(q[0]) and k.is_action(q[0]):
			return q[1]
	return Vector2i.ZERO


static func _accepts(k: InputEventKey) -> bool:
	var c := k.keycode if k.keycode != KEY_NONE else k.physical_keycode
	return c in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] or (InputMap.has_action("use") and k.is_action("use"))


func _under(p: Vector2) -> int:
	for i in range(spots.size() - 1, -1, -1):
		if spots[i].on and Rect2(spots[i].r).has_point(p):
			return i
	return -1


func _go(d: Vector2i) -> void:
	if spots.is_empty():
		return
	if spots[at].kind == "slider" and d.x != 0:
		nudge(spots[at], d.x)
		return
	if linear and d.y != 0 and asking.is_empty():
		for i in range(1, spots.size() + 1):
			var j := posmod(at + d.y * i, spots.size())
			if spots[j].on:
				at = j
				moved()
				return
	var from := Rect2(spots[at].r)
	var best := -1
	var cost := INF
	for wrap in 2:          # nothing that way: come round from the far side
		for i in spots.size():
			if i == at or not spots[i].on:
				continue
			var q := Rect2(spots[i].r)
			var to := q.get_center() - from.get_center()
			var along := to.x * d.x + to.y * d.y
			var gap := _gap(from.position.x, from.end.x, q.position.x, q.end.x) if d.y != 0 else _gap(from.position.y, from.end.y, q.position.y, q.end.y)
			var off := absf(to.y if d.x != 0 else to.x)
			if wrap == 0 and along < 2.0:
				continue
			if wrap == 1 and (along > -2.0 or gap > 0.0):
				continue
			var v := along + gap * 4.0 + off * 0.35
			if v < cost:
				cost = v
				best = i
		if best >= 0:
			break
	if best >= 0:
		at = best
		moved()


static func _gap(a0: float, a1: float, b0: float, b1: float) -> float:
	return maxf(0.0, maxf(b0 - a1, a0 - b1))


func _slide(i: int, p: Vector2) -> void:
	var r := Rect2(spots[i].r)
	var x0: float = r.position.x + spots[i].get("pad", 0)
	set_value(spots[i], clampf((p.x - x0) / maxf(1.0, r.end.x - x0 - spots[i].get("tail", 0)), 0.0, 1.0))


# --------------------------------------------------------------------------
# For the pages themselves
# --------------------------------------------------------------------------
func press(s: Dictionary) -> void:
	chosen.emit(s.id)


func nudge(_s: Dictionary, _way_x: int) -> void:
	pass


func set_value(_s: Dictionary, _v: float) -> void:
	pass


func wheel(_way_y: int) -> void:
	pass


func moved() -> void:
	_pulse = 0.0


func back() -> bool:
	## Esc inside the page. False lets the owner close it.
	if asking.is_empty():
		return false
	_answer(false)
	return true


func frame_focus(pen: UiPen, s: Dictionary, col := UiLook.YELLOW) -> void:
	## The focus mark: four corners, like the framing marks taped on a stage floor.
	var r: Rect2i = s.r
	var g := 3 + (1 if fmod(_pulse, 1.0) < 0.5 else 0)
	var n := 7
	for q: Array in [[r.position.x - g, r.position.y - g, 1, 1], [r.end.x + g, r.position.y - g, -1, 1], [r.position.x - g, r.end.y + g, 1, -1], [r.end.x + g, r.end.y + g, -1, -1]]:
		var x: int = q[0]
		var y: int = q[1]
		for ink: Array in [[1, UiLook.INK], [0, col]]:
			var o: int = ink[0]
			pen.box(x + o if q[2] > 0 else x - n + o, (y if q[3] > 0 else y - 2) + o, n, 2, ink[1])
			pen.box((x if q[2] > 0 else x - 2) + o, y + o if q[3] > 0 else y - n + o, 2, n, ink[1])


func veil(pen: UiPen, a := 0.62) -> void:
	pen.box(-4, -20, UiLook.size.x + 8, UiLook.size.y + 40, Color(UiLook.INK, a))


func tab(pen: UiPen, s: Dictionary, label: String, tone := "cream", salt := 3) -> void:
	## A choice written on tape. It lifts a little when it has the focus.
	var r: Rect2i = s.r
	var hot := spots.find(s) == at
	var dead: bool = not s.on
	var up := 1 if hot else 0
	pen.box(r.position.x + 3, r.position.y + r.size.y, r.size.x - 4, 2 if hot else 1, Color(UiLook.INK, 0.35))
	pen.tape(r.position.x, r.position.y - up, r.size.x, r.size.y, tone if not dead else "black", salt, 1.0 if not dead else 0.55)
	var ink: Color = (UiLook.TAPES[tone] as Array)[3] if not dead else UiLook.INK4
	pen.middle(label, r.position.x + r.size.x / 2.0, r.position.y - up + (r.size.y - 11) / 2, ink)
	if hot and ring:
		frame_focus(pen, s)


func strip(pen: UiPen, s: Dictionary, salt: int) -> void:
	## A choice on a list: tape stuck to the picture. The one under the cursor is pulled out.
	var r: Rect2i = s.r
	var hot := spots.find(s) == at and asking.is_empty()
	var x := r.position.x + (8 if hot else 0)
	var tone := "yellow" if hot else "cream"
	pen.box(x + 3, r.end.y, r.size.x - 3, 2, Color(UiLook.INK, 0.4))
	pen.tape(x, r.position.y, r.size.x, r.size.y, tone if s.on else "black", 3 + salt * 2, 1.0 if s.on else 0.6)
	pen.text(s.label, x + 12, r.position.y + 5, UiLook.INK1 if s.on else UiLook.INK4)
	if hot:
		pen.icon_mid("ui_magnet0", x - 7, r.position.y + r.size.y / 2)
	var note: String = s.get("note", "")
	if note != "" and (hot or not s.on or s.get("tell", false)):       # "tell": the notes are what sets two choices apart
		pen.rimmed(note, r.end.x + 18, r.position.y + 5, UiLook.PAPER if hot else (UiLook.CHALK1 if s.on else UiLook.INK4), UiLook.INK)


func shade(pen: UiPen, wide: int, a: float) -> void:
	## Darkness that thins out to the right, so words on the left can be read over anything.
	var n := wide / 4
	for i in n:
		var k := 1.0 - i / float(n)
		pen.box(i * 4 - 2, -20, 4, UiLook.size.y + 40, Color(UiLook.INK, a * k * k * (3.0 - 2.0 * k)))


func foot(pen: UiPen, list: Array) -> void:
	## Key help along the bottom edge of the screen: [action, word] pairs.
	var wide := 0
	for q: Array in list:
		wide += UiLook.width(q[1]) + UiLook.cap_width(UiLook.key(q[0]) if not String(q[0]).begins_with("=") else String(q[0]).substr(1)) + 18
	pen.box(UiLook.size.x - 8 - wide, UiLook.size.y - 27, wide + 2, 22, Color(UiLook.INK, 0.72))
	pen.box(UiLook.size.x - 9 - wide, UiLook.size.y - 26, wide + 4, 20, Color(UiLook.INK, 0.72))
	var x := UiLook.size.x - 14
	for i in range(list.size() - 1, -1, -1):
		var q: Array = list[i]
		var label := UiLook.key(q[0]) if not String(q[0]).begins_with("=") else String(q[0]).substr(1)
		x -= UiLook.width(q[1])
		pen.rimmed(q[1], x, UiLook.size.y - 21, UiLook.PAPER, UiLook.INK)
		x -= UiLook.cap_width(label) + 4
		pen.cap(label, x, UiLook.size.y - 23)
		x -= 14
