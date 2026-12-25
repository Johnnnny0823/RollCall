class_name UiCanvas
extends RefCounted
## A small pixel canvas. Paper, boards and other props are drawn on it once, in design
## pixels, and kept as textures.

var w: int
var h: int
var img: Image
var rng := RandomNumberGenerator.new()


func _init(width: int, height: int, salt := 1, fill := Color(0, 0, 0, 0)) -> void:
	w = width
	h = height
	rng.seed = salt * 7919 + width * 31 + height
	img = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(fill)


func tex() -> ImageTexture:
	return ImageTexture.create_from_image(img)


func dot(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < w and y < h:
		img.set_pixel(x, y, c)


func at(x: int, y: int) -> Color:
	return img.get_pixel(x, y) if x >= 0 and y >= 0 and x < w and y < h else Color(0, 0, 0, 0)


func rect(x: int, y: int, rw: int, rh: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, rw, rh).intersection(Rect2i(0, 0, w, h)), c)


func edge(x: int, y: int, rw: int, rh: int, c: Color) -> void:
	rect(x, y, rw, 1, c)
	rect(x, y + rh - 1, rw, 1, c)
	rect(x, y, 1, rh, c)
	rect(x + rw - 1, y, 1, rh, c)


func wash(x: int, y: int, rw: int, rh: int, c: Color) -> void:
	## Translucent rectangle over what is already there.
	var q := Rect2i(x, y, rw, rh).intersection(Rect2i(0, 0, w, h))
	if q.has_area():
		var s := Image.create_empty(q.size.x, q.size.y, false, Image.FORMAT_RGBA8)
		s.fill(c)
		img.blend_rect(s, Rect2i(Vector2i.ZERO, q.size), q.position)


func line(x0: int, y0: int, x1: int, y1: int, c: Color, thick := 1) -> void:
	var dx := absi(x1 - x0)
	var dy := -absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	while true:
		if thick == 1:
			dot(x0, y0, c)
		else:
			rect(x0 - thick / 2, y0 - thick / 2, thick, thick, c)
		if x0 == x1 and y0 == y1:
			return
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy


func disc(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(maxi(0, int(cy - ry)), mini(h, int(cy + ry) + 1)):
		var t := (y + 0.5 - cy) / ry
		if absf(t) > 1.0:
			continue
		var half := rx * sqrt(1.0 - t * t)
		var x0 := int(ceil(cx - half - 0.5))
		var x1 := int(floor(cx + half - 0.5))
		if x1 >= x0:
			rect(x0, y, x1 - x0 + 1, 1, c)


func poly(pts: PackedVector2Array, c: Color) -> void:
	var top := INF
	var low := -INF
	for p in pts:
		top = minf(top, p.y)
		low = maxf(low, p.y)
	for y in range(maxi(0, int(top)), mini(h, int(ceil(low)) + 1)):
		var hits: Array[float] = []
		var yy := y + 0.5
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			if (a.y <= yy) != (b.y <= yy):
				hits.append(a.x + (yy - a.y) / (b.y - a.y) * (b.x - a.x))
		hits.sort()
		for i in range(0, hits.size() - 1, 2):
			var x0 := int(ceil(hits[i] - 0.5))
			var x1 := int(floor(hits[i + 1] - 0.5))
			if x1 >= x0:
				rect(x0, y, x1 - x0 + 1, 1, c)


func round_rect(x: int, y: int, rw: int, rh: int, c: Color, cut := 1) -> void:
	## Rectangle with stepped corners.
	for i in cut:
		var k := cut - i
		rect(x + k, y + i, rw - k * 2, 1, c)
		rect(x + k, y + rh - 1 - i, rw - k * 2, 1, c)
	rect(x, y + cut, rw, rh - cut * 2, c)


const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]


func fade(x: int, y: int, rw: int, rh: int, c: Color, from: float, to: float, down := false) -> void:
	## Ordered-dither gradient, the pixel way to shade.
	for yy in range(maxi(0, y), mini(h, y + rh)):
		for xx in range(maxi(0, x), mini(w, x + rw)):
			var t := float(yy - y) / rh if down else float(xx - x) / rw
			if lerpf(from, to, t) > (BAYER[(yy % 4) * 4 + xx % 4] + 0.5) / 16.0:
				img.set_pixel(xx, yy, c)


func flecks(x: int, y: int, rw: int, rh: int, colors: Array, n: int, longest := 1) -> void:
	for i in n:
		var c: Color = colors[rng.randi() % colors.size()]
		var len := 1 + rng.randi() % longest
		var xx := x + rng.randi() % maxi(1, rw - len)
		rect(xx, y + rng.randi() % rh, len, 1, c)


func smudge(x: int, y: int, rw: int, rh: int, c: Color, n: int) -> void:
	## Soft blotches: chalk dust, damp, fingerprints.
	for i in n:
		var cx := x + rng.randf() * rw
		var cy := y + rng.randf() * rh
		var rx := rng.randf_range(10.0, 42.0)
		var ry := rng.randf_range(4.0, 14.0)
		for yy in range(maxi(y, int(cy - ry)), mini(y + rh, int(cy + ry))):
			for xx in range(maxi(x, int(cx - rx)), mini(x + rw, int(cx + rx))):
				var d := pow((xx - cx) / rx, 2.0) + pow((yy - cy) / ry, 2.0)
				if d < 1.0 and (1.0 - d) * 0.55 > (BAYER[(yy % 4) * 4 + xx % 4] + 0.5) / 16.0:
					img.set_pixel(xx, yy, c)


func outline(c: Color) -> void:
	var src := img.duplicate() as Image
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and src.get_pixelv(q).a > 0.0:
					img.set_pixel(x, y, c)
					break


func map(rows: Array, keys: Dictionary, x := 0, y := 0) -> void:
	for j in rows.size():
		var row: String = rows[j]
		for i in row.length():
			var c: Variant = keys.get(row[i])
			if c != null:
				dot(x + i, y + j, c)


func stamp(src: UiCanvas, x: int, y: int) -> void:
	img.blend_rect(src.img, Rect2i(0, 0, src.w, src.h), Vector2i(x, y))
