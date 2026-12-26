extends UiBit
## Lying on the mat while the night runs past: heavy eyelids, the clock turning between
## them, and always the way back up.

const TOP := 34
const FOOT := 58

var _clock := ""
var _line: String = Words.REST.line
var _keys: Array = []


func clear() -> void:
	snap(0.0)


func frame(w: World, dt: float) -> void:
	want = 1.0 if w.is_set("resting") else 0.0
	speed = 2.6 if want > 0.0 else 6.0
	var was := shown
	fade(dt)
	if shown <= 0.0:
		return
	modulate.a = 1.0          # the lids move instead of fading
	if w.is_set("resting"):
		_clock = Lines.clock(w.clock)
		_line = Words.REST.eve if w.phase == "eve" else (Words.REST.line if w.phase == "night" else Words.REST.day)
	if says(_clock + _line):
		_keys = UiLook.parts(Words.REST.up) if w.phase != "eve" else []       # tonight one sleeps until something happens
	if shown != was:
		queue_redraw()


func _draw() -> void:
	var pen := UiPen.new(self)
	var z := UiLook.size
	var k := smoothstep(0.0, 1.0, shown)
	var a := roundf(TOP * k)
	var b := roundf(FOOT * k)
	for i in 6:      # soft edge, one design pixel at a time
		pen.box(0, a + i * 2, z.x, 2, Color(UiLook.INK, 0.75 - i * 0.12))
		pen.box(0, z.y - b - 2 - i * 2, z.x, 2, Color(UiLook.INK, 0.75 - i * 0.12))
	pen.box(0, 0, z.x, a, UiLook.INK)
	pen.box(0, z.y - b, z.x, b, UiLook.INK)
	var y := z.y - b + 13
	var wide := 92 + UiLook.width(_line) + 26 + UiLook.parts_width(_keys)
	var x := (z.x - wide) / 2
	pen.box(x, y, 78, 30, UiLook.INK2)
	pen.box(x + 1, y + 1, 76, 28, Color("2b1a22"))
	pen.middle(_clock, x + 40, y + 5, UiLook.ORANGE1, 2)
	pen.text(_line, x + 92, y + 10, UiLook.PAPER)
	pen.rich(_keys, x + 92 + UiLook.width(_line) + 26, y + 10, UiLook.PAPER2)
