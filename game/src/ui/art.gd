class_name UiArt
extends RefCounted
## The larger objects panels are made of, drawn in code at design size: paper, the spiral
## book, chalkboard, desk top, bag, phone, console, clipboard and time cards.

const LINE := Color("c8d9d7")
const MARGIN := Color("f0b8a6")
const COVER := Color("782c36")
const COVER1 := Color("a34340")
const RED2 := Color("c43c40")
const STEEL := Color("9aa9b1")
const STEEL1 := Color("eef3ec")
const STEEL0 := Color("475468")


static func _sheet(c: UiCanvas, x: int, y: int, w: int, h: int, step := 18, first := 44) -> void:
	c.round_rect(x, y, w, h, UiLook.INK, 1)
	c.round_rect(x + 1, y + 1, w - 2, h - 2, UiLook.PAPER, 1)
	c.flecks(x + 3, y + 3, w - 6, h - 6, [Color("f1e8d1"), Color("fdf8ea"), Color("efe5cc")], w * h / 260, 3)
	if step > 0:
		for yy in range(y + first, y + h - 10, step):
			c.rect(x + 6, yy, w - 12, 1, LINE)
	c.rect(x + 1, y + h - 3, w - 2, 1, UiLook.PAPER2)
	c.rect(x + 2, y + h - 2, w - 4, 1, UiLook.PAPER3)
	c.rect(x + w - 2, y + 2, 1, h - 4, UiLook.PAPER2)


static func page(w: int, h: int, salt: int, rings: bool, step := 0) -> UiCanvas:
	## One loose sheet, torn from a spiral pad when `rings` is set.
	var c := UiCanvas.new(w, h, salt)
	var top := 5 if rings else 0
	_sheet(c, 0, top, w, h - top, step)
	if rings:
		for x in range(12, w - 12, 13):
			c.rect(x, top + 5, 4, 4, UiLook.INK2)
			c.rect(x + 1, 0, 2, 9, STEEL0)
			c.rect(x + 1, 0, 1, 8, STEEL1)
			c.rect(x + 3, 1, 1, 7, UiLook.INK)
	return c


static func spread(w: int, h: int) -> UiCanvas:
	## The roll book lying open: red cloth, brass corners, a ring from somebody's cup.
	var c := UiCanvas.new(w, h, 7)
	c.round_rect(0, 0, w, h, UiLook.INK, 3)
	c.round_rect(1, 1, w - 2, h - 2, COVER, 3)
	c.rect(3, 1, w - 6, 1, COVER1)
	c.rect(1, 3, 1, h - 6, COVER1)
	c.flecks(4, 3, w - 8, h - 6, [Color("6d2731"), Color("83343d")], 260, 3)
	for i in 9:
		for q: Array in [[Color("d6a870"), 0], [Color("b37f55"), 1]]:
			var n: int = 9 - i - int(q[1])
			if n > 0:
				c.rect(2 + q[1], 2 + i, n, 1, q[0])
				c.rect(w - 2 - n - q[1], 2 + i, n, 1, q[0])
				c.rect(2 + q[1], h - 3 - i, n, 1, q[0])
				c.rect(w - 2 - n - q[1], h - 3 - i, n, 1, q[0])
	var m := w / 2
	for i in 3:          # pages underneath
		c.rect(5 + i, 6 + i, m - 12, h - 10, [UiLook.INK, UiLook.PAPER3, UiLook.PAPER2][i])
		c.rect(m + 7 - i, 6 + i, m - 12, h - 10, [UiLook.INK, UiLook.PAPER3, UiLook.PAPER2][i])
	_sheet(c, 8, 5, m - 14, h - 14, 18, 47)
	_sheet(c, m + 6, 5, m - 14, h - 14, 18, 47)
	c.rect(m + 54, 7, 1, h - 20, MARGIN)
	var stain := Color("eed9b8")
	for i in 150:
		var a := i / 150.0 * TAU
		if a > 0.5 and a < 5.6:
			c.rect(int(w - 66 + cos(a) * 17.0), int(h - 74 + sin(a) * 16.0), 2, 1, stain)
	c.fade(m - 20, 7, 13, h - 18, UiLook.PAPER2, 0.0, 0.55)
	c.fade(m + 7, 7, 13, h - 18, UiLook.PAPER2, 0.55, 0.0)
	c.rect(m - 6, 3, 12, h - 6, Color("4c1d2c"))
	c.rect(m - 6, 3, 2, h - 6, UiLook.INK)
	c.rect(m + 4, 3, 2, h - 6, UiLook.INK)
	for y in range(14, h - 18, 13):
		c.rect(m - 14, y, 4, 4, UiLook.INK2)
		c.rect(m + 10, y, 4, 4, UiLook.INK2)
		c.rect(m - 12, y + 1, 24, 2, STEEL0)
		c.rect(m - 11, y, 22, 1, STEEL)
		c.rect(m - 6, y - 1, 12, 1, STEEL1)
		c.rect(m - 12, y + 3, 24, 1, UiLook.INK)
	return c


static func board(w: int, h: int, salt := 3) -> UiCanvas:
	## Green chalkboard in a wooden frame, with a ledge.
	var c := UiCanvas.new(w, h, salt)
	c.round_rect(0, 0, w, h, UiLook.INK, 2)
	c.round_rect(1, 1, w - 2, h - 2, Color("b37f55"), 1)
	c.rect(2, 1, w - 4, 1, Color("f0d09c"))
	c.rect(2, 2, w - 4, 1, Color("d6a870"))
	c.rect(1, 3, 1, h - 6, Color("d6a870"))
	c.flecks(3, 3, w - 6, h - 6, [Color("a4714a"), Color("c08d61")], w * h / 420, 9)
	c.rect(2, h - 3, w - 4, 2, Color("885843"))
	c.rect(8, 8, w - 16, h - 22, UiLook.INK)
	c.rect(9, 9, w - 18, h - 24, Color("29574e"))
	c.smudge(10, 10, w - 20, h - 26, Color("316559"), w * h / 2600)
	c.fade(9, h - 50, w - 18, 35, Color("244d46"), 0.0, 0.5, true)
	c.rect(9, 9, w - 18, 2, Color("1f4746"))
	c.rect(9, 9, 1, h - 24, Color("1f4746"))
	c.rect(6, h - 14, w - 12, 1, UiLook.INK)       # ledge
	c.rect(6, h - 13, w - 12, 5, Color("d6a870"))
	c.rect(6, h - 13, w - 12, 1, Color("f0d09c"))
	c.rect(6, h - 8, w - 12, 1, UiLook.INK)
	var x := w - 96
	for q: Array in [[UiLook.PAPER, 13], [UiLook.YELLOW, 9], [Color("f7a38a"), 7]]:
		c.rect(x, h - 15, q[1], 3, UiLook.INK)
		c.rect(x + 1, h - 15, int(q[1]) - 2, 2, q[0])
		x += int(q[1]) + 3
	c.rect(x + 4, h - 19, 24, 7, UiLook.INK)
	c.rect(x + 5, h - 18, 22, 3, Color("4a6791"))
	c.rect(x + 5, h - 15, 22, 2, UiLook.PAPER2)
	return c


static func slip(w: int, h: int, tone: Color, salt: int) -> UiCanvas:
	## A note pinned to something, one corner lifting.
	var c := UiCanvas.new(w + 2, h + 2, salt)
	c.rect(2, 3, w, h - 1, Color(UiLook.INK, 0.35))
	c.rect(0, 0, w, h, UiLook.INK)
	c.rect(1, 1, w - 2, h - 2, tone)
	c.flecks(2, 2, w - 4, h - 4, [tone.lightened(0.18), tone.darkened(0.05)], w * h / 160, 3)
	c.rect(1, h - 2, w - 2, 1, tone.darkened(0.16))
	c.rect(w - 2, 1, 1, h - 2, tone.darkened(0.12))
	for i in 9:
		c.rect(w - 9 + i, h - 1 - i, 9 - i, 1, Color(0, 0, 0, 0) if i < 0 else Color(UiLook.INK, 0.35))
		c.rect(w - 10 + i, h - 2 - i, 1, 1, UiLook.INK)
	for i in 8:
		c.rect(w - 9 + i, h - 9, 1, 8 - i, tone.darkened(0.22))
	c.rect(w - 10, h - 10, 9, 1, UiLook.INK)
	c.rect(w - 10, h - 10, 1, 9, UiLook.INK)
	return c


static func desk(w: int, h: int, salt := 5) -> UiCanvas:
	## A classroom desk from above, with the marks years of pupils left on it.
	var c := UiCanvas.new(w, h, salt)
	c.round_rect(0, 0, w, h, UiLook.INK, 3)
	c.round_rect(1, 1, w - 2, h - 2, Color("d6a870"), 3)
	for y in range(3, h - 8, 2):
		c.flecks(3, y, w - 6, 2, [Color("cb9b63"), Color("dfb47f"), Color("c08d58")], w / 60, 46)
	for i in 3:          # knots
		var kx := c.rng.randi_range(30, w - 30)
		var ky := c.rng.randi_range(20, h - 40)
		c.disc(kx, ky, 7, 3, Color("c08d58"))
		c.disc(kx, ky, 4, 1.6, Color("a4714a"))
	c.rect(3, 1, w - 6, 1, Color("f0d09c"))
	c.rect(2, h - 9, w - 4, 7, Color("885843"))
	c.rect(2, h - 9, w - 4, 1, UiLook.INK)
	c.rect(2, h - 8, w - 4, 1, Color("b37f55"))
	return c


static func bun() -> UiCanvas:
	## A pineapple bun, sat on.
	var c := UiCanvas.new(44, 26, 11)
	c.disc(22, 21, 21, 5, UiLook.INK)
	c.disc(22, 20, 20, 4.5, UiLook.PAPER1)       # napkin
	c.disc(21, 13, 18, 10.5, UiLook.INK)
	c.disc(21, 13, 17, 9.5, Color("d6903c"))
	c.disc(20, 11, 15.5, 7.6, Color("eeb04e"))
	c.disc(17, 8, 9, 3.6, Color("fbd074"))
	for i in 5:
		c.line(8 + i * 6, 5, 4 + i * 7, 17, Color("c47a34"))
		c.line(12 + i * 6, 5, 16 + i * 5, 17, Color("c47a34"))
	c.poly(PackedVector2Array([Vector2(28, 0), Vector2(44, 0), Vector2(44, 9), Vector2(33, 6)]), Color(0, 0, 0, 0))
	c.line(28, 4, 33, 6, UiLook.INK)
	c.line(33, 6, 38, 10, UiLook.INK)
	return c


static func cup() -> UiCanvas:
	## Hot soy milk in a paper cup.
	var c := UiCanvas.new(28, 38, 12)
	c.poly(PackedVector2Array([Vector2(3, 7), Vector2(25, 7), Vector2(22, 38), Vector2(6, 38)]), UiLook.INK)
	c.poly(PackedVector2Array([Vector2(4, 8), Vector2(24, 8), Vector2(21, 37), Vector2(7, 37)]), UiLook.PAPER)
	c.poly(PackedVector2Array([Vector2(18, 8), Vector2(24, 8), Vector2(21, 37), Vector2(16, 37)]), UiLook.PAPER2)
	c.poly(PackedVector2Array([Vector2(5, 17), Vector2(23, 17), Vector2(22, 28), Vector2(6, 28)]), Color("7fc3a2"))
	c.poly(PackedVector2Array([Vector2(18, 17), Vector2(23, 17), Vector2(22, 28), Vector2(17, 28)]), Color("5aa283"))
	c.disc(12, 22.5, 3.4, 3.4, UiLook.PAPER)
	c.round_rect(1, 3, 26, 6, UiLook.INK, 1)
	c.rect(2, 4, 24, 4, UiLook.PAPER1)
	c.rect(2, 4, 24, 1, Color.WHITE)
	c.rect(10, 1, 9, 3, UiLook.INK)
	c.rect(11, 2, 7, 2, UiLook.PAPER2)
	return c


static func first_aid() -> UiCanvas:
	var c := UiCanvas.new(48, 38, 14)
	c.rect(15, 0, 18, 8, UiLook.INK)
	c.rect(17, 2, 14, 6, Color(0, 0, 0, 0))
	c.rect(16, 1, 16, 2, Color("8c2536"))
	c.round_rect(0, 6, 48, 32, UiLook.INK, 2)
	c.round_rect(1, 7, 46, 30, RED2, 2)
	c.rect(3, 7, 42, 2, Color("e56a58"))
	c.rect(1, 20, 46, 1, Color("8c2536"))
	c.rect(1, 33, 46, 4, Color("8c2536"))
	c.rect(8, 18, 6, 5, UiLook.INK)
	c.rect(9, 19, 4, 3, UiLook.PAPER2)
	c.rect(34, 18, 6, 5, UiLook.INK)
	c.rect(35, 19, 4, 3, UiLook.PAPER2)
	c.disc(24, 21, 10, 10, UiLook.INK)
	c.disc(24, 21, 9, 9, UiLook.PAPER)
	c.rect(22, 15, 4, 12, UiLook.RED)
	c.rect(18, 19, 12, 4, UiLook.RED)
	return c


static func console(w: int, h: int) -> UiCanvas:
	## The broadcast booth's zone switchboard.
	var c := UiCanvas.new(w, h, 19)
	c.round_rect(0, 0, w, h, UiLook.INK, 3)
	c.round_rect(1, 1, w - 2, h - 2, STEEL0, 3)
	c.rect(3, 1, w - 6, 2, Color("6d7d8d"))
	c.rect(3, h - 5, w - 6, 4, Color("2c3444"))
	c.flecks(4, 4, w - 8, h - 10, [Color("4d5b6f"), Color("414d60")], w * h / 180, 2)
	for q: Vector2i in [Vector2i(7, 7), Vector2i(w - 12, 7), Vector2i(7, h - 15), Vector2i(w - 12, h - 15)]:
		c.disc(q.x + 2.5, q.y + 2.5, 3.0, 3.0, UiLook.INK)
		c.disc(q.x + 2.5, q.y + 2.5, 2.0, 2.0, STEEL)
		c.line(q.x + 1, q.y + 3, q.x + 3, q.y + 1, UiLook.INK2)
	return c


static func clipboard(w: int, h: int) -> UiCanvas:
	var c := UiCanvas.new(w, h, 23)
	c.round_rect(0, 8, w, h - 8, UiLook.INK, 3)
	c.round_rect(1, 9, w - 2, h - 10, Color("885843"), 3)
	c.flecks(3, 11, w - 6, h - 16, [Color("7c4f3c"), Color("946350")], w * h / 200, 4)
	c.rect(3, 9, w - 6, 1, Color("b37f55"))
	c.rect(4, h - 3, w - 8, 1, Color("5e3a39"))
	_sheet(c, 9, 20, w - 18, h - 30, 0)
	var m := w / 2
	c.round_rect(m - 41, 4, 82, 21, UiLook.INK, 2)
	c.round_rect(m - 40, 5, 80, 19, Color("6d7d8d"), 2)
	c.rect(m - 38, 5, 76, 2, Color("c9d3d3"))
	c.rect(m - 38, 21, 76, 2, Color("475468"))
	c.round_rect(m - 13, 0, 26, 12, UiLook.INK, 2)
	c.round_rect(m - 12, 1, 24, 10, Color("9aa9b1"), 2)
	c.disc(m, 6, 3.5, 3.5, UiLook.INK)
	return c


static func timecard(w: int, h: int, broken: bool) -> UiCanvas:
	## A card for the punch clock. A damaged save is a card somebody tore.
	var c := UiCanvas.new(w, h, 29 if broken else 27)
	var tone := UiLook.PAPER1 if not broken else Color("b4a893")
	c.round_rect(0, 0, w, h, UiLook.INK, 2)
	c.round_rect(1, 1, w - 2, h - 2, tone, 2)
	c.rect(3, 1, w - 6, 1, tone.lightened(0.4))
	c.rect(1, h - 3, w - 2, 2, tone.darkened(0.14))
	c.flecks(3, 3, w - 6, h - 7, [tone.lightened(0.12), tone.darkened(0.05)], w * h / 150, 3)
	c.rect(0, 0, 14, h, UiLook.INK)
	c.rect(1, 1, 12, h - 2, Color("a34340") if not broken else UiLook.INK4)
	for y in range(5, h - 5, 7):
		c.rect(5, y, 4, 3, UiLook.INK)
	if broken:
		var x := w - 74
		for y in h:
			x += c.rng.randi_range(-2, 2)
			x = clampi(x, w - 86, w - 62)
			c.rect(x, y, 5, 1, Color(0, 0, 0, 0))
			c.dot(x - 1, y, UiLook.INK)
			c.dot(x + 5, y, UiLook.INK)
	return c


static func staff(w: int, h: int) -> UiCanvas:
	## The back of the note: five lines and the last bar of the song.
	var c := UiCanvas.new(w, h, 31)
	for i in 5:
		c.rect(0, 6 + i * 5, w, 1, UiLook.INK4)
	c.rect(w - 4, 6, 1, 21, UiLook.INK2)
	c.rect(w - 2, 6, 2, 21, UiLook.INK2)
	var x := 14
	for q: Array in [[21, false], [16, false], [11, false], [6, true]]:
		var y: int = q[0]
		c.disc(x + 3, y + 1, 4, 3, UiLook.INK1)
		if q[1]:
			c.disc(x + 3, y + 1, 2, 1.2, UiLook.PAPER)
		c.rect(x + 6 if y > 10 else x - 1, y - 14 if y > 10 else y + 1, 1, 15, UiLook.INK1)
		x += (w - 24) / 4
	return c


static func torn(w: int, h: int, dark := false) -> UiCanvas:
	## A strip torn out of a notebook, for what people say. The dark one is for a voice behind a door.
	var c := UiCanvas.new(w, h + 4, 21)
	var tone := UiLook.PAPER if not dark else Color("241f30")
	var lit := Color("fffaf0") if not dark else Color("3a3249")
	var shade := UiLook.PAPER3 if not dark else Color("15111d")
	var top := PackedInt32Array()
	var y := 3
	for x in w:                # the torn edge wanders by a pixel or two
		if c.rng.randf() < 0.22:
			y = clampi(y + c.rng.randi_range(-1, 1), 1, 5)
		top.append(y)
	for x in w:
		var a := top[x] + (2 if x < 1 or x >= w - 1 else 0)
		var b := h - (1 if x < 1 or x >= w - 1 else 0)
		if x > 3:
			c.rect(x, h, 1, 4, Color(UiLook.INK, 0.4))
		c.rect(x, a, 1, b - a, UiLook.INK)
		if x > 0 and x < w - 1:
			c.rect(x, a + 1, 1, b - a - 2, tone)
			c.rect(x, a + 1, 1, 2, lit)
	c.rect(1, h - 3, w - 2, 1, tone.darkened(0.06))
	c.rect(1, h - 2, w - 2, 1, shade)
	var flecks := [Color("f1e8d1"), Color("fdf8ea"), Color("efe5cc")] if not dark else [Color("2b2538"), Color("1f1a29")]
	c.flecks(3, 9, w - 6, h - 14, flecks, w * h / 240, 3)
	for y1 in range(31, h - 4, 18):
		c.rect(6, y1, w - 12, 1, LINE if not dark else Color("352d44"))
	c.rect(15, 8, 1, h - 11, MARGIN if not dark else Color("5a3344"))
	for i in 2:                # where it was bound
		c.disc(7.5, 21.5 + i * 22, 3.4, 3.4, UiLook.INK3 if not dark else UiLook.INK)
		c.disc(7.5, 22.0 + i * 22, 2.4, 2.4, UiLook.INK1)
	return c
