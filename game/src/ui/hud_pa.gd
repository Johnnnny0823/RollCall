extends UiBit
## What the loudspeakers on the campus say. In the afternoon a small slip under the clock that
## nobody has to read; on the evening it all goes wrong larger, in the middle, and falling apart.

const NARROW := 180        ## width of the words, design px
const WIDE := 400

var wait := false          ## a title is up: keep quiet until it has gone

var _lines := PackedStringArray()
var _box := Vector2i.ZERO
var _key := ""
var _loud := false
var _t := 99.0
var _life := 0.0
var _next := ""


func clear() -> void:
	_t = 99.0
	_life = 0.0
	_next = ""
	_key = ""
	_said = ""
	snap(0.0)


func hear(key: String) -> void:
	if Lines.PA.has(key):
		_next = key


func box_of(list: Array[Rect2], unit := 0) -> void:
	## unit 0: output pixels, 1: design pixels.
	if shown > 0.1:
		var u := float(UiLook.u)
		var r := Rect2(position / u, _box).grow(3.0)
		list.append(r if unit == 1 else Rect2(r.position * u, r.size * u))


func frame(_w: World, dt: float, low: int) -> void:
	if _next != "" and not wait and shown <= 0.0:
		_key = _next
		_next = ""
		_loud = _key.begins_with("wrong")
		_life = clampf(1.6 + Lines.pa(_key).length() * 0.16, 3.0, 6.0)
		_t = 0.0
		_measure()
	_t += dt
	want = 1.0 if _t < _life and not wait and _next == "" else 0.0
	speed = 6.0
	fade(dt)
	if shown <= 0.0:
		return
	if says("%s %d" % [_key, int(_t * 9.0) if _loud else 0]):
		_measure()
	if _loud:
		put((UiLook.size.x - _box.x) / 2, 40)
	else:
		put(UiLook.size.x - 12 - _box.x, low)


func _measure() -> void:
	var k := 2 if _loud else 1
	_lines = UiLook.block(Lines.pa(_key), WIDE if _loud else NARROW, 0, k)
	var wide := 0
	for s in _lines:
		wide = maxi(wide, UiLook.width(s, k))
	_box = Vector2i(wide + 44, _lines.size() * 26 + 8) if _loud else Vector2i(wide + 28, _lines.size() * 14 + 5)


func _draw() -> void:
	var pen := UiPen.new(self)
	if _loud:
		_broken(pen)
		return
	pen.box(1, 0, _box.x - 2, _box.y, Color(UiLook.INK1, 0.72))
	pen.box(0, 1, _box.x, _box.y - 2, Color(UiLook.INK1, 0.5))
	pen.icon("ui_snd_horn", 6, 3)
	pen.lines(_lines, 22, 3, UiLook.CHALK, 14)


func _broken(pen: UiPen) -> void:
	## Torn bands instead of a frame, and letters that slip and drop out for a moment.
	var beat := int(_t * 9.0)
	for y in range(0, _box.y, 3):
		var out := UiLook.rough(y + beat, 7) * 3
		pen.box(out, y, _box.x - out - UiLook.rough(y + beat, 3) * 3, 3, Color("2a1220", 0.88) if y % 2 else Color("1d0f1a", 0.88))
	pen.icon("ui_snd_horn", 7, 8 + beat % 2)
	var n := 0
	for i in _lines.size():
		var s := _lines[i]
		var x := 26
		for ch in s:
			var at := posmod(hash(n * 31 + beat / 2), 100)
			var y := 6 + i * 26 + (at % 3 - 1 if at < 34 else 0)
			if at < 22:                    # the same letter once more, beside itself
				draw_string(UiLook.pix(), Vector2(x + 3, y + 18) * pen.u, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 24 * pen.u, Color(UiLook.RED, 0.75))
			pen.text(ch, x, y, Color("f3c9b8", 0.45 if at > 93 else 1.0), 2)
			x += UiLook.width(ch, 2)
			n += 1
	for i in 5:                        # what is missing of the picture
		var at := posmod(hash(i * 57 + beat), 1000)
		pen.box(8 + at % maxi(1, _box.x - 60), at % (_box.y - 3), 14 + at % 30, 1, Color("1d0f1a"))
