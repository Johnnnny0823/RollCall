extends UiPage
## Settings on a clipboard: faders for amounts, switches for the rest.

const LEFT := ["vol_master", "vol_music", "vol_sfx", "vol_ambient", "vol_voice", "shake", "flash"]
const RIGHT := ["fullscreen", "captions", "sound_icons", "toggle_grab", "toggle_run", "toggle_sneak"]
const ROW := 20
const TOP := 52
const GAP := 34
const WIDE := 240


func _init() -> void:
	extent = Vector2i(560, 292)
	linear = true
	ring = false


func layout() -> void:
	var y := TOP
	for i in LEFT.size():
		if i == 5:
			y += GAP
		spot(LEFT[i], 26, y, WIDE, ROW - 1, "slider", {"pad": 104, "tail": 30})
		y += ROW
	y = TOP
	for i in RIGHT.size():
		if i == 1:
			y += GAP
		spot(RIGHT[i], 294, y, WIDE, ROW - 1, "switch")
		y += ROW
	spot("keys", 294, 252, 126, 21)
	spot("back", 434, 252, 100, 21)


func press(s: Dictionary) -> void:
	match s.kind:
		"switch":
			_put(s.id, not Settings.on(s.id))
		"button":
			chosen.emit(s.id)


func nudge(s: Dictionary, way_x: int) -> void:
	_put(s.id, clampf(snappedf(Settings.num(s.id) + way_x * 0.05, 0.05), 0.0, 1.0))


func set_value(s: Dictionary, v: float) -> void:
	_put(s.id, snappedf(v, 0.05))


func _go(d: Vector2i) -> void:
	# A switch answers left and right as well, the way a real one would.
	if d.x != 0 and at < spots.size() and spots[at].kind == "switch":
		_put(spots[at].id, d.x > 0)
		return
	if d.x != 0 and is_on("keys"):
		focus("back")
		return
	if d.x != 0 and is_on("back"):
		focus("keys")
		return
	super(d)


static func _put(k: String, v: Variant) -> void:
	if Settings.has_method("put"):
		Settings.call("put", k, v)
	else:
		Settings.data[k] = v
		Settings.changed.emit()


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen, 0.66)
	var x := base.x
	var y := base.y
	pen.box(x + 5, y + 16, extent.x, extent.y - 8, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("set", func() -> Texture2D: return UiArt.clipboard(560, 292).tex()), x, y)
	_head(pen, Words.SET.sound, x + 26, y + TOP - 19)
	_head(pen, Words.SET.shake_head, x + 26, y + TOP - 19 + 5 * ROW + GAP)
	_head(pen, Words.SET.picture, x + 294, y + TOP - 19)
	_head(pen, Words.SET.help, x + 294, y + TOP - 19 + ROW + GAP)
	var note: String = Words.SET_NOTE.get(focused(), "")
	if note != "":
		pen.icon_mid("ui_ear" if at < 5 or at in [8, 9] else "ui_eye", x + 34, y + 262)
		pen.text(note, x + 46, y + 257, UiLook.INK3)
	for s in spots:
		match s.kind:
			"slider":
				_fader(pen, s)
			"switch":
				_switch(pen, s)
	for id: String in ["keys", "back"]:
		var s := find(id)
		tab(pen, s, Words.SET.keys if id == "keys" else Words.MENU.back, "yellow" if id == "keys" else "cream", id.length())
		if is_on(id):
			frame_focus(pen, s, UiLook.RED)
	foot(pen, [["=← →", Words.SET.change], ["pause", Words.MENU.back]])


func _head(pen: UiPen, s: String, x: int, y: int) -> void:
	pen.text(s, x, y, UiLook.RED0)
	pen.box(x + UiLook.width(s) + 6, y + 5, WIDE - UiLook.width(s) - 6, 1, UiLook.PAPER2)


func _row(pen: UiPen, s: Dictionary) -> bool:
	var r: Rect2i = s.r
	var hot := is_on(s.id)
	if hot:
		pen.box(r.position.x - 6, r.position.y, r.size.x + 12, r.size.y, Color(UiLook.YELLOW, 0.6))
		pen.box(r.position.x - 6, r.position.y, 3, r.size.y, UiLook.RED)
	pen.text(Words.SET[s.id], r.position.x, r.position.y + 4, UiLook.INK1)
	return hot


func _fader(pen: UiPen, s: Dictionary) -> void:
	_row(pen, s)
	var r: Rect2i = s.r
	var x := r.position.x + 104
	var y := r.position.y + 9
	var w := r.size.x - 134
	var v := Settings.num(s.id)
	for i in 11:
		pen.box(x + i * w / 10, y + 5, 1, 2 if i % 5 else 3, UiLook.PAPER3)
	pen.box(x - 2, y - 1, w + 5, 4, UiLook.INK2)
	pen.box(x - 1, y, int(w * v), 2, UiLook.ORANGE)
	var k := x + int(round(w * v))
	pen.box(k - 5, y - 6, 11, 13, UiLook.INK)
	pen.box(k - 4, y - 5, 9, 11, UiLook.INK4)
	pen.box(k - 4, y - 5, 9, 2, UiLook.PAPER2)
	pen.box(k, y - 5, 1, 11, UiLook.PAPER)
	pen.right(str(int(round(v * 100.0))), r.end.x, r.position.y + 4, UiLook.INK3)


func _switch(pen: UiPen, s: Dictionary) -> void:
	_row(pen, s)
	var r: Rect2i = s.r
	var on := Settings.on(s.id)
	var tap := String(s.id).begins_with("toggle_")
	var word: String = (Words.SET.tap if on else Words.SET.hold) if tap else (Words.SET.on if on else Words.SET.off)
	var x := r.end.x - 32
	var y := r.position.y + 3
	pen.right(word, x - 7, r.position.y + 4, UiLook.INK1 if on else UiLook.INK4)
	pen.box(x + 1, y, 30, 13, UiLook.INK)
	pen.box(x, y + 1, 32, 11, UiLook.INK)
	pen.box(x + 1, y + 1, 30, 11, UiLook.GREEN if on else UiLook.INK3)
	var k := x + (17 if on else 1)
	pen.box(k, y + 1, 14, 11, UiLook.PAPER if on else UiLook.PAPER3)
	pen.box(k, y + 1, 14, 1, Color.WHITE if on else UiLook.PAPER2)
	pen.box(k, y + 10, 14, 2, UiLook.PAPER2 if on else UiLook.INK4)
	pen.box(k + 5, y + 4, 1, 5, UiLook.INK4)
	pen.box(k + 8, y + 4, 1, 5, UiLook.INK4)
