class_name StageArt
extends RefCounted
## Finds sprites by name. A name that is in none of the sheets gets a plain stand-in drawn from
## the palette, so a drawing that is late never stops the game.

const INK := Color("#241d2d")

var _bits := {}
var _sheets := {}
var _ovals := {}
var white: ImageTexture


func _init() -> void:
	var im := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	white = ImageTexture.create_from_image(im)


func sheet(n: String) -> Texture2D:
	if not _sheets.has(n):
		var path := "res://assets/art/%s.png" % n
		_sheets[n] = load(path) if ResourceLoader.exists(path) else white
	return _sheets[n]


func fitted(n: String, campus: Campus) -> Texture2D:
	## A picture of the whole campus. While the painter has not caught up with the plan, what is
	## missing is filled in from the plan itself, one flat colour for each kind of floor.
	var size := Vector2i(campus.w, campus.h) * 16
	var tex := sheet(n)
	if tex.get_size() == Vector2(size):
		return tex
	push_warning("%s.png is %s, the campus is %s" % [n, tex.get_size(), size])
	var im := Image.create(size.x, size.y, false, Image.FORMAT_RGB8 if n == "ground" else Image.FORMAT_L8)
	var ink := {"t": "#c9b7a0", "y": "#dccf9f", "c": "#a39a9d", "b": "#a89f9f", "r": "#c4573f", "g": "#6f9455", "w": "#a86f43", "W": "#9a6238", "z": "#7fb0b8", "m": "#7c5a44", "Y": "#6f8a3c", "k": "#c8a77c", "n": "#b8d0c8", "p": "#bcc8cc", "e": "#9b8f8a", "s": "#6c6a78",
		"d": "#b9a894", "a": "#6f6d7a", "i": "#b98a72", "q": "#4d7f98", "h": "#c98f55", "j": "#5a6474", "o": "#7c6a86", "u": "#a9c6cc", "l": "#7a5a50", "f": "#b9c2c6"}
	for y in campus.h:
		for x in campus.w:
			var i := y * campus.w + x
			var c := campus.cells[i]
			var paint := Color.BLACK
			match n:
				"ground":
					paint = Color(ink.get(campus.floor_ch[y][x], "#1b1724")).lightened(0.04 if (x + y) % 2 else 0.0)
					if c == Campus.WALL:
						paint = Color("#625969")
					elif c == Campus.FACE:
						paint = Color("#d8cbb4")
					elif c == Campus.GLASS:
						paint = Color("#3f6685")
					elif c == Campus.TALL:
						paint = Color("#3e6b45")
				"sun_day", "sun_dawn":
					paint = Color.BLACK if campus.roof[i] or c == Campus.FACE else Color.WHITE
			im.fill_rect(Rect2i(x * 16, y * 16, 16, 16), paint)
	if tex != white:
		var old := tex.get_image()
		if old.is_compressed():
			old.decompress()
		old.convert(im.get_format())
		im.blit_rect(old, Rect2i(0, 0, mini(old.get_width(), 88 * 16), mini(old.get_height(), 47 * 16)), Vector2i.ZERO)
	_sheets[n] = ImageTexture.create_from_image(im)
	return _sheets[n]


func has(n: String) -> bool:
	return Art.props.has(n) or Art.extras.has(n) or Art.place.has(n)


func bit(n: String) -> Dictionary:
	## {tex, rect, pivot}
	if not _bits.has(n):
		if n == "mote":
			_bits[n] = {"tex": white, "rect": Rect2(0, 0, 1, 1), "pivot": Vector2.ZERO}
		elif n.begins_with("paper") and n.length() == 6:
			_bits[n] = {"tex": _paper(n.hash()), "rect": Rect2(0, 0, 5, 6), "pivot": Vector2(2, 3)}
		elif n.begins_with("shards"):
			_bits[n] = {"tex": _shards(n.hash()), "rect": Rect2(0, 0, 34, 14), "pivot": Vector2(17, 7)}
		elif n.begins_with("powder"):
			_bits[n] = {"tex": _dusting(n.hash()), "rect": Rect2(0, 0, 30, 16), "pivot": Vector2(15, 8)}
		elif n.begins_with("puddle"):
			_bits[n] = {"tex": _puddle(n.hash()), "rect": Rect2(0, 0, 26, 12), "pivot": Vector2(13, 6)}
		elif n == "window_open":
			_bits[n] = {"tex": _window_open(), "rect": Rect2(0, 0, 48, 56), "pivot": Vector2(24, 17)}
		elif n.begins_with("lantern"):
			_bits[n] = {"tex": _lantern(n == "lantern1"), "rect": Rect2(0, 0, 9, 14), "pivot": Vector2(4, 14)}
	if not _bits.has(n):
		var from := "props"
		var r: Array = Art.props.get(n, [])
		if r.is_empty():
			from = "extra"
			r = Art.extras.get(n, [])
		if r.is_empty():
			from = "place"
			r = Art.place.get(n, [])
		if r.is_empty() or sheet(from) == white:
			_bits[n] = _stand_in(n)
		else:
			_bits[n] = {"tex": sheet(from), "rect": Rect2(r[0], r[1], r[2], r[3]), "pivot": Vector2(r[4], r[5])}
	return _bits[n]


func dress(s: Sprite2D, n: String) -> void:
	var b := bit(n)
	s.texture = b.tex
	s.region_enabled = true
	s.region_rect = b.rect
	s.centered = false
	s.offset = -(b.pivot as Vector2)


func crop(s: Sprite2D, n: String, part: Rect2, at: Vector2) -> void:
	## Shows only `part` of a sprite, its corner landing on `at` relative to the node.
	var b := bit(n)
	s.texture = b.tex
	s.region_enabled = true
	s.region_rect = Rect2((b.rect as Rect2).position + part.position, part.size)
	s.centered = false
	s.offset = at


func oval(w: int, h: int, strength: float) -> Texture2D:
	## Two-step dark ellipse for the contact shadow under feet and legs.
	var key := Vector3i(w, h, int(strength * 100.0))
	if not _ovals.has(key):
		var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
		im.fill(Color(0, 0, 0, 0))
		for y in h:
			for x in w:
				var d := Vector2((x + 0.5) / w - 0.5, (y + 0.5) / h - 0.5).length() * 2.0
				if d < 1.0:
					im.set_pixel(x, y, Color(0, 0, 0, strength if d < 0.72 else strength * 0.5))
		_ovals[key] = ImageTexture.create_from_image(im)
	return _ovals[key]


static func _paper(salt: int) -> ImageTexture:
	## A programme or a flyer in the air.
	var im := Image.create(5, 6, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(0, 0, 4 + salt % 2, 5 + salt / 3 % 2), Color("#f4ead2"))
	im.fill_rect(Rect2i(1, 1, 2, 1), Color("#c43c40") if salt / 7 % 2 else Color("#5b86a8"))
	im.fill_rect(Rect2i(1, 3, 3, 1), Color("#a79a94"))
	return ImageTexture.create_from_image(im)


static func _shards(salt: int) -> ImageTexture:
	## Crumbs of a window, two or three bigger pieces among them.
	var im := Image.create(34, 14, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = salt
	for i in 34:
		var way := Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf())
		var at := Vector2i(int(17.0 + way.x * 15.0), int(7.0 + way.y * 5.5))
		im.set_pixelv(at, Color("#e8f6f4") if i % 3 == 0 else Color("#9cc2cc"))
		if i % 6 == 0:
			im.fill_rect(Rect2i(at, Vector2i(3, 1)), Color("#bfdfe2"))
			im.set_pixelv(at + Vector2i(1, 1), Color("#7fa6b4"))
	return ImageTexture.create_from_image(im)


static func _dusting(salt: int) -> ImageTexture:
	## What an extinguisher leaves on the floor.
	var im := Image.create(30, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 30:
			var d := Vector2((x + 0.5) / 15.0 - 1.0, (y + 0.5) / 8.0 - 1.0).length()
			if d < 0.95 and (x * 7 + y * 13 + x * y + salt % 97) % 10 < int(9.0 * (1.05 - d)):
				im.set_pixel(x, y, Color(0.96, 0.95, 0.91, 0.75))
	return ImageTexture.create_from_image(im)


static func _window_open() -> ImageTexture:
	## One window of the dormitory wide open, over the painted shut one: two leaves swung into the
	## room, the gap in the wall and in the front, and a curtain the wind has pulled out of it.
	var im := Image.create(48, 56, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 0))
	var dark := Color("1b1830")
	im.fill_rect(Rect2i(4, 14, 40, 7), dark)                  # the gap seen from above
	im.fill_rect(Rect2i(4, 21, 40, 1), Color("8f848c"))
	im.fill_rect(Rect2i(3, 31, 42, 15), Color("33564c"))      # and in the front
	im.fill_rect(Rect2i(4, 32, 40, 13), dark)
	for y in 13:
		for q: Array in [[4 - y / 4, 1], [43 + y / 4, -1]]:
			var x: int = q[0]
			im.set_pixel(x, 14 - y, Color("b9dbe6"))
			im.set_pixel(x + int(q[1]), 14 - y, Color("5f8f78"))
	for y in range(9, 55):
		var from := 15.0 + sin(y * 0.21) * 2.6 + y * 0.10
		var wide := 13.0 + sin(y * 0.13 + 1.0) * 2.0 + (3.0 if y > 44 else 0.0)
		if y > 52 and int(from) % 2 == 0:
			wide -= 4.0
		for x in range(int(from), int(from + wide)):
			var fold := sin((x - from) * 1.15 + y * 0.09)
			var c := Color("f0e4c6") if fold > 0.2 else Color("cfc0a8") if fold > -0.6 else Color("a0929a")
			im.set_pixel(x, y, c.darkened(0.22) if y in range(14, 21) or y in range(31, 36) else c)
	return ImageTexture.create_from_image(im)


static func _puddle(salt: int) -> ImageTexture:
	## Water on a floor: a ragged pool with a light rim on one side, and a few drops.
	var im := Image.create(26, 12, false, Image.FORMAT_RGBA8)
	for y in 12:
		for x in 26:
			var p := Vector2((x + 0.5) / 13.0 - 1.0, (y + 0.5) / 6.0 - 1.0)
			var edge := 0.72 + 0.12 * sin(p.angle() * 3.0 + salt % 7) + 0.07 * sin(p.angle() * 5.0 + salt % 5)
			if p.length() < edge:
				im.set_pixel(x, y, Color(0.72, 0.88, 0.94, 0.85) if p.length() > edge - 0.17 and p.y < 0.0 else Color(0.42, 0.62, 0.74, 0.62))
	for i in 3:
		im.fill_rect(Rect2i(1 + (salt / (i + 1)) % 23, [0, 10, 11][i], 2, 1), Color(0.55, 0.75, 0.84, 0.8))
	return ImageTexture.create_from_image(im)


static func _lantern(lit: bool) -> ImageTexture:
	## The camping lantern in the base classroom: k frame, m tin, h shine, g glass, f flame.
	var rows := ["...kkk...", "..k...k..", "..k...k..", ".kmmmmmk.", ".kmhhmmk.", "..kkkkk..", "..kgggk..", ".kggfggk.", ".kgfffgk.", ".kggfggk.", "..kgggk..", ".kkkkkkk.", ".kmhmmmk.", ".kkkkkkk."]
	var ink := {"k": INK, "m": Color("#8c2536"), "h": Color("#e56a58"), "g": Color("#ffc163") if lit else Color("#4d6779"), "f": Color("#fff6d6") if lit else Color("#6d7d8d")}
	var im := Image.create(9, 14, false, Image.FORMAT_RGBA8)
	for y in 14:
		for x in 9:
			if ink.has(rows[y][x]):
				im.set_pixel(x, y, ink[rows[y][x]])
	return ImageTexture.create_from_image(im)


# --------------------------------------------------------------------------
# Stand-ins
# --------------------------------------------------------------------------
func _stand_in(n: String) -> Dictionary:
	var im: Image
	var pivot := Vector2(-1, -1)
	if (n.begins_with("door_metal_v") or n.begins_with("door_metal_h2")) and Art.extras.has(n.replace("metal", "slide")):
		return _iron(n)
	if n.begins_with("blood") or n == "drag_mark":
		im = _stain(n)
		pivot = Vector2(im.get_size()) / 2.0
	elif n.begins_with("door_"):
		im = _door(n)
	elif n.begins_with("lintel"):
		im = _slab(16 if n.ends_with("v3") else (32 if n.ends_with("2") else 48), 48 if n.ends_with("v3") else 16, Color("#625969"))
	else:
		var paint := {"mark_hear": "#fad676", "mark_seen": "#e56a58", "mark_ask": "#c9d3d3", "note": "#fad676", "confetti": "#ef7a30",
			"leaf": "#5f9a4a", "splinter": "#b37f55", "glass": "#c6e3e6", "spark": "#fff0b4", "drop": "#86b7ce", "moth": "#e8ddc7"}
		var c := Color("#c9d3d3")
		for k: String in paint:
			if n.begins_with(k):
				c = Color(paint[k])
		im = _slab(7, 11, c) if n.begins_with("mark") else _slab(5 if n.begins_with("note") else 3, 5 if n.begins_with("note") else 3, c)
		if not n.begins_with("mark"):
			pivot = Vector2(im.get_size()) / 2.0
	if pivot.x < 0.0:
		pivot = Vector2(im.get_width() / 2.0, im.get_height())
	return {"tex": ImageTexture.create_from_image(im), "rect": Rect2(Vector2.ZERO, im.get_size()), "pivot": pivot.floor()}


func _iron(n: String) -> Dictionary:
	## The steel doors of the big campus seen from the side, and the narrow ones of the dormitory: the classroom door in the red of the other steel doors.
	var from := bit(n.replace("metal", "slide"))
	var im := (from.tex as Texture2D).get_image()
	if im.is_compressed():
		im.decompress()
	im = im.get_region(Rect2i(from.rect))
	im.convert(Image.FORMAT_RGBA8)
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a > 0.0 and c.g > c.r and c.g - c.b > -0.12 and not n.contains("_crack"):
				im.set_pixel(x, y, Color.from_hsv(0.985, 0.62, clampf(c.v * 0.80, 0.14, 0.62), c.a))
	return {"tex": ImageTexture.create_from_image(im), "rect": Rect2(Vector2.ZERO, im.get_size()), "pivot": from.pivot}


static func _stain(n: String) -> Image:
	## Dark, flat and small: what happened here is told, not shown.
	var size: Vector2i = {"blood_a": Vector2i(20, 11), "blood_b": Vector2i(28, 14), "drag_mark": Vector2i(56, 10)}.get(n, Vector2i(34, 16))
	var im := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var salt := n.hash() % 97
	for y in size.y:
		for x in size.x:
			var u := Vector2((x + 0.5) / size.x - 0.5, (y + 0.5) / size.y - 0.5) * 2.0
			var edge := 0.80 + 0.17 * sin(u.angle() * 3.0 + salt) + 0.10 * sin(u.angle() * 7.0 + salt * 2.0)
			var on := u.length() < edge
			if n == "drag_mark":
				on = absf(u.y - 0.25 * sin(u.x * 3.0 + salt)) < 0.42 * (1.0 - 0.45 * (u.x + 1.0) * 0.5) and (x * 7 + y * 13 + salt) % 9 > int(3.0 * (u.x + 1.0))
			if on:
				im.set_pixel(x, y, Color(0.35, 0.09, 0.11, 0.80) if u.length() < edge * 0.68 else Color(0.29, 0.08, 0.11, 0.62))
	return im


static func _slab(w: int, h: int, c: Color) -> Image:
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(INK)
	if w > 2 and h > 2:
		im.fill_rect(Rect2i(1, 1, w - 2, h - 2), c)
		im.fill_rect(Rect2i(1, 1, w - 2, 1), c.lightened(0.25))
		im.fill_rect(Rect2i(1, h - 2, w - 2, 1), c.darkened(0.25))
	return im


static func _door(n: String) -> Image:
	var tall := n.contains("_v")
	var w := 8 if tall else (32 if n.contains("h2") else 48)
	var h := 48 if tall else 32
	var c := Color("#5fa78c")
	if n.contains("metal"):
		c = Color("#8c2536")
	elif n.contains("shutter") or n.contains("gate"):
		c = Color("#6d7d8d")
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	if n.contains("_crack"):
		var deep := 5 if n.ends_with("2") else 3
		for k in deep:
			for i in 9:
				im.set_pixel((w / 2 + (i * (k - 1)) / 2 + k * 5) % w, (h / 3 + i + k * 4) % h, INK)
		return im
	if n.contains("_broken"):
		for k in 7:
			im.fill_rect(Rect2i((k * 7) % maxi(1, w - 5), h - 4 - (k % 3) * 2, 5, 2), c.darkened(0.1 * (k % 3)))
		return im
	im = _slab(w, h, c)
	if not tall and not n.contains("shutter"):
		im.fill_rect(Rect2i(w / 2 - 1, 1, 2, h - 2), INK)
		for x: int in [4, w / 2 + 3]:
			im.fill_rect(Rect2i(x, 5, w / 2 - 7, 10), Color("#35506b"))
	elif n.contains("shutter"):
		for y in range(3, h - 2, 3):
			im.fill_rect(Rect2i(1, y, w - 2, 1), c.darkened(0.25))
	return im
