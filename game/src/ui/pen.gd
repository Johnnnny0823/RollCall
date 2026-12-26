class_name UiPen
extends RefCounted
## Draws on a node in design pixels. Everything lands on the shared grid; type is asked for
## at its real size, so nothing is ever scaled after it was rasterised.

static var watch := false          ## tests only: remember every piece of text and where it went
static var seen: Array = []        ## [node, text, rect in design px on that node]

var c: CanvasItem
var u := 2


func _init(node: CanvasItem) -> void:
	c = node
	u = UiLook.u


func box(x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2(roundf(x * u), roundf(y * u), roundf(w * u), roundf(h * u)), col)


func edge(x: float, y: float, w: float, h: float, col: Color) -> void:
	box(x, y, w, 1, col)
	box(x, y + h - 1, w, 1, col)
	box(x, y + 1, 1, h - 2, col)
	box(x + w - 1, y + 1, 1, h - 2, col)


# --------------------------------------------------------------------------
# Type
# --------------------------------------------------------------------------
func text(s: String, x: float, y: float, col: Color, k := 1) -> int:
	## Pixel type; y is the top of a Chinese character (11 px tall at k = 1).
	if watch:
		seen.append([c, s, Rect2(x, y, UiLook.width(s, k), 11 * k)])
	c.draw_string(UiLook.pix(), Vector2(roundf(x * u), roundf((y + 9 * k) * u)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12 * k * u, col)
	return UiLook.width(s, k)


func rimmed(s: String, x: float, y: float, col: Color, rim: Color, k := 1) -> int:
	## Pixel type with a one-pixel rim, for words that sit straight on the world.
	for d: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		c.draw_string(UiLook.pix(), Vector2(roundf((x + d.x) * u), roundf((y + d.y + 9 * k) * u)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12 * k * u, rim)
	return text(s, x, y, col, k)


func right(s: String, x: float, y: float, col: Color, k := 1) -> int:
	var w := UiLook.width(s, k)
	text(s, x - w, y, col, k)
	return w


func middle(s: String, x: float, y: float, col: Color, k := 1) -> int:
	var w := UiLook.width(s, k)
	text(s, floorf(x - w / 2.0), y, col, k)
	return w


func hand(s: String, x: float, y: float, col: Color, px := 14) -> int:
	## Handwriting; y is the top of the letters.
	if watch:
		seen.append([c, s, Rect2(x, y, UiLook.hand_width(s, px), px)])
	c.draw_string(UiLook.pen(), Vector2(roundf(x * u), roundf((y + px * 0.84) * u)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px * u, col)
	return UiLook.hand_width(s, px)


func hand_middle(s: String, x: float, y: float, col: Color, px := 14) -> int:
	var w := UiLook.hand_width(s, px)
	hand(s, x - w / 2.0, y, col, px)
	return w


func hand_lines(lines: PackedStringArray, x: float, y: float, col: Color, px := 14, step := 18) -> float:
	for s in lines:
		hand(s, x, y, col, px)
		y += step
	return y


func lines(list: PackedStringArray, x: float, y: float, col: Color, step := 16) -> float:
	for s in list:
		text(s, x, y, col)
		y += step
	return y


# --------------------------------------------------------------------------
# Pictures
# --------------------------------------------------------------------------
func tex(t: Texture2D, x: float, y: float, tint := Color.WHITE, k := 1.0) -> void:
	c.draw_texture_rect(t, Rect2((Vector2(x, y) * u).round(), t.get_size() * u * k), false, tint)


func icon(name: String, x: float, y: float, tint := Color.WHITE, k := 1.0) -> void:
	var s := UiLook.sprite(name)
	if not s.is_empty():
		var r: Rect2 = s[1]
		c.draw_texture_rect_region(s[0], Rect2((Vector2(x, y) * u).round(), r.size * u * k), r, tint)


func icon_mid(name: String, x: float, y: float, tint := Color.WHITE, k := 1.0) -> void:
	## Centred on x, y whatever its size, still on the grid.
	var z := Vector2(UiLook.icon_size(name)) * k
	icon(name, floorf(x - z.x / 2.0), floorf(y - z.y / 2.0), tint, k)


func nine(name: String, x: int, y: int, w: int, h: int, tint := Color.WHITE) -> void:
	## Stretch a small framed sprite by its middle row and column.
	var s := UiLook.sprite(name)
	var t: Texture2D = s[0]
	var r: Rect2 = s[1]
	var lx := int(r.size.x - 1) / 2
	var ly := int(r.size.y - 1) / 2
	var rx := int(r.size.x) - lx - 1
	var ry := int(r.size.y) - ly - 1
	var cols := [[0, lx, 0, lx], [lx, 1, lx, w - lx - rx], [lx + 1, rx, w - rx, rx]]
	var rows := [[0, ly, 0, ly], [ly, 1, ly, h - ly - ry], [ly + 1, ry, h - ry, ry]]
	for b: Array in rows:
		for a: Array in cols:
			if a[3] > 0 and b[3] > 0:
				c.draw_texture_rect_region(t, Rect2((x + a[2]) * u, (y + b[2]) * u, a[3] * u, b[3] * u),
						Rect2(r.position + Vector2(a[0], b[0]), Vector2(a[1], b[1])), tint)


# --------------------------------------------------------------------------
# Objects
# --------------------------------------------------------------------------
func gauge(x: int, y: int, wide: int, k: float) -> void:
	## Pressure left in a bottle: pale, in steps, so it does not read as wear.
	box(x, y, wide, 4, UiLook.INK1)
	var n := int(ceil((wide - 2) * clampf(k, 0.0, 1.0)))
	box(x + 1, y + 1, n, 2, Color("bfe3ee") if k > 0.25 else UiLook.RED)
	for i in range(1, 4):
		box(x + 1 + (wide - 2) * i / 4, y + 1, 1, 2, UiLook.INK1)


func cap(label: String, x: int, y: int, down := false) -> int:
	## A key, or the mouse button the action is on. 15 px tall.
	var m := UiLook.mouse_icon(label)
	if m != "":
		var z := UiLook.icon_size(m)
		icon(m, x, y + (15 - z.y) / 2)
		return z.x
	var w := UiLook.cap_width(label)
	if UiLook.has_sprite("ui_key"):
		nine("ui_key", x, y, w, 15)
	else:
		box(x + 1, y, w - 2, 15, UiLook.INK)
		box(x, y + 1, w, 13, UiLook.INK)
		box(x + 1, y + 1, w - 2, 13, UiLook.PAPER3)
		box(x + 1, y + 1, w - 2, 11 if not down else 12, UiLook.PAPER)
		box(x + 1, y + 1, w - 2, 1, Color.WHITE)
	text(label, x + (w - UiLook.width(label)) / 2 + (1 if label.length() == 1 else 0), y + 1, UiLook.INK1)
	return w


func rich(list: Array, x: int, y: int, col: Color) -> int:
	## Words and keys on one line; y is the top of the letters.
	var from := x
	for i in list.size():
		var p: Array = list[i]
		match p[0]:
			"t":
				x += text(p[1], x, y, col)
			"k":
				x += cap(UiLook.key(p[1]), x, y - 2)
			"i":
				var z := UiLook.icon_size(p[1])
				icon(p[1], x, y + (11 - z.y) / 2)
				x += z.x
		if i < list.size() - 1:
			x += UiLook.gap(list, i)
	return x - from


func tape(x: int, y: int, w: int, h: int, tone := "cream", salt := 1, alpha := 1.0) -> void:
	## A torn strip of tape. The ends are ragged by up to two pixels.
	var q: Array = UiLook.TAPES[tone]
	var base: Color = q[0]
	var lit: Color = q[1]
	var dark: Color = q[2]
	base.a = alpha
	lit.a = alpha
	dark.a = alpha
	var rim := UiLook.INK
	rim.a = 0.55 * alpha
	box(x + 3, y - 1, w - 6, 1, rim)
	box(x + 3, y + h, w - 5, 1, rim)
	box(x + 2, y, w - 4, h, base)
	for j in h:
		var a := UiLook.rough(j, salt)
		var b := UiLook.rough(j, salt + 5)
		if a < 2:
			box(x + a, y + j, 2 - a, 1, base)
		if b < 2:
			box(x + w - 2, y + j, 2 - b, 1, base)
		box(x + a - 1, y + j, 1, 1, rim)
		box(x + w - b, y + j, 1, 1, rim)
	box(x + 2, y, w - 4, 1, lit)
	box(x + 2, y + h - 1, w - 4, 1, dark)
	var crease := dark
	crease.a = 0.28 * alpha
	for i in range(1, w / 23 + 1):
		var cx := x + (i * 23 + UiLook.rough(i, salt + 2) * 7) % maxi(1, w - 8) + 4
		box(cx, y + 1 + UiLook.rough(i, salt) * 2, 1, h - 5, crease)


func dart(x: float, y: float, dir: Vector2, col: Color, rim: Color, r := 6.0) -> void:
	## Shows a direction: long, with a notch, so the point cannot be mistaken.
	var d := dir.normalized()
	var n := Vector2(-d.y, d.x)
	var o := Vector2(x, y) * u
	for q: Array in [[1.9, rim], [0.0, col]]:
		var e: float = q[0] * u
		var g := r * u
		c.draw_colored_polygon(PackedVector2Array([o + d * (g * 1.25 + e * 1.4), o - d * (g * 0.8 + e * 0.7) + n * (g * 0.72 + e),
				o - d * (g * 0.3 + e * 0.4 if e == 0.0 else g * 0.3 + e), o - d * (g * 0.8 + e * 0.7) - n * (g * 0.72 + e)]), q[1])


func arrow(x: float, y: float, dir: Vector2, col: Color, rim: Color, r := 5.0) -> void:
	## A solid arrow head that can point anywhere, on the output grid.
	var d := dir.normalized()
	var n := Vector2(-d.y, d.x)
	var o := Vector2(x, y) * u
	for pass_n in 2:
		var g := (r + (1.6 if pass_n == 0 else 0.0)) * u
		c.draw_colored_polygon(PackedVector2Array([o + d * g, o - d * g * 0.55 + n * g * 0.86, o - d * g * 0.55 - n * g * 0.86]), rim if pass_n == 0 else col)
