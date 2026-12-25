extends Node2D
## Two ways of looking elsewhere. In a scene two black bars close in, the place is written in the
## lower one and a key can be held to hurry. At a window only its frame is there, and the way back.

const TOP := 30
const FOOT := 44
const SPEED := 26.0           ## letters of the caption a second

var bars := Bars.new()
var note := Note.new()
var pane := Pane.new()


class Bars extends UiBit:
	func _draw() -> void:
		var pen := UiPen.new(self)
		var z := UiLook.size
		var k := smoothstep(0.0, 1.0, shown)
		var a := roundf(TOP * k)
		var b := roundf(FOOT * k)
		pen.box(-2, -2, z.x + 4, a + 2, UiLook.INK)
		pen.box(-2, z.y - b, z.x + 4, b + 4, UiLook.INK)
		pen.box(-2, a, z.x + 4, 1, Color(UiLook.INK, 0.5))
		pen.box(-2, z.y - b - 1, z.x + 4, 1, Color(UiLook.INK, 0.5))


class Note extends UiBit:
	var time := ""
	var text := ""
	var n := 0
	var t := 99.0
	var keys: Array = []
	var fast := false
	var glow := 0.0

	func _draw() -> void:
		var pen := UiPen.new(self)
		var z := UiLook.size
		var y := z.y - FOOT + 11
		if text != "":
			var w := UiLook.width(time) + 12
			pen.box(18, y, w, 20, UiLook.INK2)
			pen.box(19, y + 1, w - 2, 18, Color("2b1a22"))
			pen.text(time, 24, y + 4, UiLook.ORANGE1)
			pen.text(text.left(n), 18 + w + 9, y + 4, UiLook.PAPER)
			if n < text.length():
				pen.box(18 + w + 10 + UiLook.width(text.left(n)), y + 4, 5, 11, UiLook.PAPER2)
		var x := z.x - 18 - UiLook.parts_width(keys)
		pen.rich(keys, x, y + 4, UiLook.YELLOW if fast else UiLook.INK4)
		if fast:
			for i in 2:
				pen.arrow(x - 20 + i * 9, y + 10, Vector2.RIGHT, UiLook.YELLOW, UiLook.INK, 4.5)


class Pane extends UiBit:
	## The window somebody leans on. Slim, so that there is something to see through it.
	var keys: Array = []
	var name_ := ""

	func _draw() -> void:
		var pen := UiPen.new(self)
		var z := UiLook.size
		pen.tex(UiLook.made("pane%d_%d" % [z.x, z.y], func() -> Texture2D: return _frame(z.x, z.y).tex()), 0, 0)
		var w := UiLook.parts_width(keys) + 16
		pen.tape(z.x - 30 - w, z.y - 25, w, 19, "cream", 4)
		pen.rich(keys, z.x - 22 - w, z.y - 21, UiLook.INK1)
		if name_ != "":
			pen.text(name_, 32, z.y - 20, UiLook.PAPER2)

	static func _frame(w: int, h: int) -> UiCanvas:
		var c := UiCanvas.new(w, h, 31)
		var wood := Color("3b3546")
		var lit := Color("5a5468")
		for i in 26:           # the room behind is dark, and so are the edges
			var a := 0.5 * pow(1.0 - i / 26.0, 2.0)
			var g := Rect2i(11 + i, 9 + i, w - 22 - i * 2, h - 38 - i * 2)
			c.edge(g.position.x, g.position.y, g.size.x, g.size.y, Color(UiLook.INK, a))
		for q: Array in [[0, 0, w, 9], [0, 0, 11, h], [w - 11, 0, 11, h], [0, h - 29, w, 29]]:
			c.rect(q[0], q[1], q[2], q[3], wood)
		c.edge(10, 8, w - 20, h - 36, UiLook.INK)
		c.edge(9, 7, w - 18, h - 34, lit)
		c.rect(0, h - 28, w, 2, Color("767085"))       # the sill catches the light
		c.rect(0, h - 26, w, 1, UiLook.INK2)
		c.rect(0, h - 3, w, 3, UiLook.INK2)
		c.flecks(2, h - 24, w - 4, 20, [Color("443d50"), Color("332d3d")], w / 5, 14)
		for x: int in [w / 3, w * 2 / 3]:               # where the sashes meet, only hinted at
			c.rect(x - 3, 0, 6, 13, wood)
			c.rect(x - 3, 0, 1, 13, lit)
			c.rect(x - 3, 13, 6, 1, UiLook.INK)
			c.rect(x - 3, h - 34, 6, 6, wood)
			c.rect(x - 3, h - 35, 6, 1, UiLook.INK)
		c.rect(w / 3 + 7, h - 32, 14, 4, UiLook.INK)      # a latch
		c.rect(w / 3 + 8, h - 31, 12, 2, UiArt.STEEL)
		return c


func _ready() -> void:
	for n: UiBit in [pane, bars, note]:
		add_child(n)
		n.snap(0.0)


func clear() -> void:
	for n: UiBit in [pane, bars, note]:
		n.snap(0.0)
	note.text = ""
	note.t = 99.0


func running(w: World) -> bool:
	return w.flags.has("cut")


func caption(w: World, key: String) -> void:
	note.text = Lines.caption(key)
	note.time = Lines.clock(w.clock)
	note.n = 0
	note.t = 0.0


func frame(w: World, dt: float, hurried: bool) -> void:
	var cut := running(w)
	bars.want = 1.0 if cut else 0.0
	bars.speed = 2.6 if cut else 3.4
	if bars.shown != bars.want or bars.says("bars"):
		bars.queue_redraw()
	bars.fade(dt)
	bars.modulate.a = 1.0                   # they move instead of fading
	if cut or note.shown > 0.0:
		note.t += dt
		note.n = mini(int(maxf(0.0, note.t - 0.35) * SPEED), note.text.length())
		note.want = 1.0 if cut and bars.shown > 0.9 else 0.0
		note.speed = 6.0
		note.fast = hurried
		if note.says("%s %s %d %s" % [note.time, note.text, note.n, hurried]):
			note.keys = UiLook.parts(Words.SCENE.hurry)
		note.fade(dt)
		if note.shown <= 0.0 and not cut:
			note.text = ""
	var look: String = w.flags.get("look", "") if not cut else ""
	pane.want = 1.0 if look != "" else 0.0
	pane.speed = 5.0
	if look != "" and pane.says(look):
		pane.keys = UiLook.parts(Words.LOOK.stop)
		pane.name_ = ""
		var zone := w.campus.zone_name(w.campus.zone_id(w.eye())) if w.eye().is_finite() else ""
		if zone != "":
			pane.name_ = Words.fill(Words.LOOK.view, zone)
	pane.fade(dt)
