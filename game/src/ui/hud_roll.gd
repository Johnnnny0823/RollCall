extends UiBit
## The morning roll call. A loose page beside the classroom, never in the way of it: a name
## is written, someone answers, the red pen ticks the box. Or nobody does, and the box
## stays empty while a phone goes on buzzing.

const W := 196
const H := 268
const TOP := 50
const STEP := 38

var _names: Array = []        ## {who, here, t}
var _on := false
var _end := -1
var _end_t := 0.0
var _buzz := 0.0
var _clock := ""


func clear() -> void:
	_on = false
	_names.clear()
	_end = -1
	snap(0.0)


func start(clock: String) -> void:
	_clock = clock
	_names.clear()
	_end = -1
	_on = true
	speed = 3.0


func call_name(who: String, here: bool, gone := false) -> void:
	_names.append({"who": who, "here": here, "gone": gone, "t": 0.0, "out": 0.0})


func finish(n: int) -> void:
	_end = n
	_end_t = 0.0


func active() -> bool:
	return _on or shown > 0.0


func box_of(list: Array[Rect2]) -> void:
	if shown > 0.3:
		list.append(Rect2(position, Vector2(W, H) * UiLook.u))


func frame(dt: float) -> void:
	if not active():
		return
	for i in _names.size():
		var q: Dictionary = _names[i]
		q.t += dt
		if not q.here and not q.gone:         # the phone beside the page, until the next name is read
			q.out = move_toward(q.out, 1.0 if i == _names.size() - 1 and _end < 0 and q.t > 1.1 else 0.0, dt * 4.0)
	_buzz += dt
	if _end >= 0:
		_end_t += dt
		if _end_t > 4.2:
			_on = false
	want = 1.0 if _on else 0.0
	fade(dt)
	put(UiLook.size.x - W - 14, 38.0 + (1.0 - smoothstep(0.0, 1.0, shown)) * 40.0)
	queue_redraw()


static func sheet() -> Texture2D:
	return UiLook.made("roll_sheet", func() -> Texture2D: return UiArt.page(W, H, 21, true).tex())


func _draw() -> void:
	var pen := UiPen.new(self)
	for i in _names.size():
		if not _names[i].here and not _names[i].gone:
			_phone(pen, _names[i], TOP + i * STEP)
	pen.box(4, 6, W, H - 2, Color(UiLook.INK, 0.35))
	pen.tex(sheet(), 0, 0)
	pen.hand(Words.ROLL.title, 34, 20, UiLook.INK1, 18)
	pen.right(_clock, W - 16, 25, UiLook.INK4)
	for i in 5:
		var y := TOP + i * STEP
		pen.box(16, y + 38, W - 32, 1, Color(UiLook.BLUE1, 0.35))
		pen.text(str(i + 1), 17, y + 14, UiLook.PAPER3)
		pen.edge(W - 50, y + 4, 32, 30, UiLook.INK3)
		pen.box(W - 49, y + 5, 30, 28, Color(1, 1, 1, 0.35))
	for i in _names.size():
		_row(pen, _names[i], TOP + i * STEP)
	if _end >= 0:
		var a := clampf(_end_t * 2.0 - 0.6, 0.0, 1.0)
		var s: String = Words.ROLL.all if _end >= _names.size() else Words.fill(Words.ROLL.end, _end)
		pen.hand(s, 34, TOP + 5 * STEP - 4 + 2, Color(UiLook.INK1, a), 16)


func _row(pen: UiPen, q: Dictionary, y: int) -> void:
	var t: float = q.t
	var name := Words.name_of(q.who)
	var x := 34.0
	for i in name.length():      # written one character after the other
		var a := clampf((t - 0.1 - i * 0.26) * 5.0, 0.0, 1.0)
		if a > 0.0:
			pen.hand(name[i], x, y + 7 - (1.0 - a) * 2.0, Color(UiLook.INK1, a), 23)
		x += UiLook.hand_width(name[i], 23)
	if q.here:
		var a := clampf((t - 0.95) * 6.0, 0.0, 1.0)
		if a > 0.0:
			pen.hand(Words.ROLL.here, x + 13, y + 11 - (1.0 - a) * 3.0, Color(UiLook.BLUE, a), 18)
		_tick(W - 47, y + 5, clampf((t - 1.3) / 0.28, 0.0, 1.0))
	elif q.gone:           # everybody in the room knows; the box stays empty and no phone rings
		pen.hand(Words.ROLL.gone, x + 13, y + 11, Color(UiLook.INK4, clampf((t - 1.2) * 1.5, 0.0, 1.0)), 18)


func _phone(pen: UiPen, q: Dictionary, y: int) -> void:
	## Nobody answers, and after a while a phone does. It slides out from under the page.
	if q.out <= 0.0:
		return
	var z := UiLook.icon_size("ui_phone0")
	var on := fmod(q.t - 1.1, 1.5) < 0.9
	var k := float(int(_buzz * 24.0) % 2) if on and Settings.num("shake") > 0.05 else 0.0
	pen.icon("ui_phone1" if on else "ui_phone0", 2 - (z.x + 6) * smoothstep(0.0, 1.0, q.out) + k, y - 10)


func _tick(x: float, y: float, k: float) -> void:
	## Two quick strokes of a red pen.
	if k <= 0.0:
		return
	var u := UiLook.u
	var a := Vector2(x + 4, y + 14) * u
	var b := Vector2(x + 11, y + 22) * u
	var c := Vector2(x + 27, y - 1) * u
	var pts := PackedVector2Array([a, a.lerp(b, minf(1.0, k * 3.0))])
	if k > 0.33:
		pts.append(b.lerp(c, (k - 0.33) / 0.67))
	draw_polyline(pts, UiLook.RED, 3.0 * u, true)
