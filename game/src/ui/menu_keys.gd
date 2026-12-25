extends UiPage
## Key bindings. Choose an action, press the new key. A key that was in use changes places
## with the old one, and the page says so.

const ROW := 18
const WIDE := 250

var _wait := ""            ## action waiting for a key
var _note := ""
var _good := true


func _init() -> void:
	extent = Vector2i(560, 312)
	ring = false


func layout() -> void:
	var n := (Words.ACTION.size() + 1) / 2
	for i in Words.ACTION.size():
		spot(Words.ACTION[i][0], 20 + (i / n) * 266, 46 + (i % n) * ROW, WIDE, ROW - 1, "key", {"label": Words.ACTION[i][1]})
	spot("reset", 296, 268, 116, 21)
	spot("back", 426, 268, 100, 21)


func press(s: Dictionary) -> void:
	match s.id:
		"back":
			chosen.emit("back")
		"reset":
			if Settings.has_method("reset_keys"):
				Settings.call("reset_keys")
			_tell(Words.KEYSET.reset_done, true)
		_:
			_wait = s.id
			_note = ""


func back() -> bool:
	if _wait != "":
		_wait = ""
		return true
	return super()


func handle(event: InputEvent) -> bool:
	if _wait == "":
		return super(event)
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if k.keycode == KEY_ESCAPE or k.physical_keycode == KEY_ESCAPE:
				_wait = ""
			else:
				_bind(k)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_bind(event)
	return true


func _bind(event: InputEvent) -> void:
	var id := _wait
	_wait = ""
	if not Settings.has_method("rebind"):
		return
	var same := InputMap.has_action(id) and event.is_action(id)
	var was := UiLook.key(id)
	var other := String(Settings.call("rebind", id, event))
	var now := UiLook.key(id)
	var k := Words.KEYSET
	if other != "":
		_tell(Words.fill(k.taken, now, _name(other), UiLook.key(other)), true)
	elif same:
		_tell(Words.fill(k.same, _name(id), now), true)
	elif now == was:
		_tell(Words.fill(k.locked, UiLook.key("pause")), false)
	else:
		_tell(Words.fill(k.done, _name(id), now), true)


func _tell(s: String, good: bool) -> void:
	_note = s
	_good = good


static func _name(id: String) -> String:
	for q: Array in Words.ACTION:
		if q[0] == id:
			return q[1]
	return Words.OTHER_ACTION


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen, 0.66)
	var x := base.x
	var y := base.y
	pen.box(x + 5, y + 16, extent.x, extent.y - 8, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("keys", func() -> Texture2D: return UiArt.clipboard(560, 312).tex()), x, y)
	pen.text(Words.KEYSET.title, x + 20, y + 28, UiLook.RED0)
	pen.box(x + 24 + UiLook.width(Words.KEYSET.title), y + 33, 516 - UiLook.width(Words.KEYSET.title), 1, UiLook.PAPER2)
	for s in spots:
		if s.kind == "key":
			_key(pen, s)
	for id: String in ["reset", "back"]:
		tab(pen, find(id), Words.KEYSET.reset if id == "reset" else Words.MENU.back, "cream", id.length())
		if is_on(id):
			frame_focus(pen, find(id), UiLook.RED)
	var say: String = _note if _note != "" else Words.KEYSET.hint
	if _wait != "":
		say = "%s　%s" % [Words.KEYSET.wait, Words.KEYSET.cancel]
	var list := UiLook.block(say, 262)
	pen.lines(list, x + 22, y + (266 if list.size() > 1 else 273), UiLook.RED0 if not _good or _wait != "" else UiLook.INK3, 15)


func _key(pen: UiPen, s: Dictionary) -> void:
	var r: Rect2i = s.r
	var hot := is_on(s.id)
	if hot:
		pen.box(r.position.x, r.position.y, r.size.x, r.size.y, Color(UiLook.YELLOW, 0.6))
		pen.box(r.position.x, r.position.y, 3, r.size.y, UiLook.RED)
	pen.box(r.position.x + 6, r.end.y, r.size.x - 12, 1, Color(UiLook.PAPER2, 0.7))
	pen.text(s.label, r.position.x + 10, r.position.y + 3, UiLook.INK1)
	if _wait == s.id:
		if fmod(t, 0.7) < 0.45:
			pen.right("？", r.end.x - 12, r.position.y + 3, UiLook.RED)
		return
	var label := UiLook.key(s.id)
	pen.cap(label, r.end.x - 8 - UiLook.cap_width(label), r.position.y + 1)
