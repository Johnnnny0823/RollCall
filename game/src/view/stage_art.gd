class_name StageArt
extends RefCounted
## Finds sprites by name. A name that is in neither sheet gets a plain stand-in drawn from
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


func bit(n: String) -> Dictionary:
	## {tex, rect, pivot}
	if not _bits.has(n):
		if n == "mote":
			_bits[n] = {"tex": white, "rect": Rect2(0, 0, 1, 1), "pivot": Vector2.ZERO}
		elif n.begins_with("lantern"):
			_bits[n] = {"tex": _lantern(n == "lantern1"), "rect": Rect2(0, 0, 9, 14), "pivot": Vector2(4, 14)}
	if not _bits.has(n):
		var from := "props"
		var r: Array = Art.props.get(n, [])
		if r.is_empty():
			from = "extra"
			r = Art.extras.get(n, [])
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
	if n.begins_with("door_"):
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
