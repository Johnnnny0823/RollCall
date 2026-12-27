class_name StageLight
extends RefCounted
## All light on the stage. Two light pictures as large as the view are painted every frame:
## `face` for whatever turns toward the camera (people, props, wall faces) and `ground` for
## the floor, which also carries the shadows people throw. Shaders multiply the art by them.
## The lamps of the buildings are painted once into a window somewhat larger than the picture and
## only dimmed after that; it is painted again when the camera leaves it, a door moves or a switch is
## thrown. Nothing here grows with the size of the campus.

const EXTRA := 48                 ## the light pictures reach this far below the view, for feet that are off screen
const PAD := 128                  ## how far the painted lamps go beyond the picture
const GRAIN := 4                  ## world pixels to one texel of the picture that says what can be seen
const OLD := Rect2i(0, 0, 88, 47)       ## tiles of the first quad: no room there is ever darkened
const ARROWS := Rect2i(480, 232, 352, 376)

## Afternoon by the clock: [minute, sky, sun, indoors, how lit the lamps look]
const DAY := [
	[966.0, Color(0.62, 0.62, 0.78), Color(0.48, 0.42, 0.20), Color(0.46, 0.45, 0.54), 0.42],
	[1022.0, Color(0.58, 0.56, 0.74), Color(0.54, 0.40, 0.15), Color(0.42, 0.40, 0.50), 0.55],
	[1066.0, Color(0.47, 0.43, 0.63), Color(0.56, 0.30, 0.08), Color(0.33, 0.31, 0.44), 0.85],
	[1080.0, Color(0.36, 0.35, 0.57), Color(0.32, 0.13, 0.04), Color(0.24, 0.23, 0.38), 1.0],
]
## The long days after that, by the clock and without a lamp anywhere: [minute, sky, sun, indoors, way of the shadows]
const LONG := [
	[500.0, Color(0.60, 0.61, 0.75), Color(0.52, 0.42, 0.21), Color(0.47, 0.47, 0.57), Vector2(-1.25, 0.42)],
	[610.0, Color(0.66, 0.68, 0.79), Color(0.47, 0.43, 0.30), Color(0.50, 0.51, 0.58), Vector2(-0.62, 0.42)],
	[720.0, Color(0.70, 0.72, 0.81), Color(0.42, 0.42, 0.35), Color(0.52, 0.53, 0.58), Vector2(0.02, 0.40)],
	[840.0, Color(0.68, 0.68, 0.79), Color(0.46, 0.43, 0.29), Color(0.50, 0.50, 0.57), Vector2(0.50, 0.43)],
	[960.0, Color(0.62, 0.62, 0.78), Color(0.49, 0.41, 0.19), Color(0.46, 0.45, 0.54), Vector2(0.90, 0.50)],
	[1015.0, Color(0.58, 0.55, 0.73), Color(0.56, 0.38, 0.13), Color(0.40, 0.38, 0.48), Vector2(1.10, 0.54)],
	[1045.0, Color(0.50, 0.44, 0.63), Color(0.54, 0.27, 0.07), Color(0.31, 0.29, 0.42), Vector2(1.45, 0.60)],
	[1064.0, Color(0.41, 0.39, 0.60), Color(0.28, 0.11, 0.04), Color(0.23, 0.24, 0.38), Vector2(1.70, 0.64)],
	[1080.0, Color(0.34, 0.39, 0.60), Color(0.0, 0.0, 0.0), Color(0.18, 0.21, 0.35), Vector2(1.80, 0.66)],
]
const GRADE_DAY := {"tint": Color(1.02, 1.0, 0.97), "lift": Color(0, 0, 0), "contrast": 0.12, "colorful": 1.06, "vignette": 0.14}
const GRADE_DAWN := {"tint": Color(1.01, 1.0, 0.99), "lift": Color(0.012, 0.012, 0.02), "contrast": 0.08, "colorful": 1.05, "vignette": 0.12}
const GRADE_NIGHT := {"tint": Color(0.98, 1.0, 1.05), "lift": Color(0.006, 0.010, 0.030), "contrast": 0.36, "colorful": 1.08, "vignette": 0.28}
const OPEN_AIR := ["street", "stadium"]      ## lamps that only burn from dusk on
const FALL := 7.0                 ## seconds in which a later night comes down
## [name, x, y, half width, half height, radius, core, color, strength]
const MAINS := [
	["tube", 432, 176, 40, 1, 128, 62, Color(0.86, 1.0, 0.93), 0.62], ["tube", 560, 176, 40, 1, 128, 62, Color(0.86, 1.0, 0.93), 0.62],
	["tube", 688, 176, 40, 1, 128, 62, Color(0.86, 1.0, 0.93), 0.62], ["tube", 816, 176, 40, 1, 128, 62, Color(0.86, 1.0, 0.93), 0.62],
	["tube", 920, 176, 30, 1, 118, 56, Color(0.86, 1.0, 0.93), 0.60],
	["base", 120, 104, 40, 1, 150, 66, Color(1.0, 0.97, 0.84), 0.66], ["base", 252, 104, 40, 1, 150, 66, Color(1.0, 0.97, 0.84), 0.66],
	["base", 120, 176, 40, 1, 140, 60, Color(1.0, 0.97, 0.84), 0.52], ["base", 252, 176, 40, 1, 140, 60, Color(1.0, 0.97, 0.84), 0.52],
	["clinic", 1060, 128, 44, 1, 160, 72, Color(0.90, 1.0, 0.98), 0.68], ["clinic", 1210, 128, 44, 1, 160, 72, Color(0.90, 1.0, 0.98), 0.68],
	["booth", 632, 74, 50, 1, 110, 50, Color(1.0, 0.88, 0.66), 0.70],
	["coop", 128, 432, 40, 1, 140, 60, Color(1.0, 0.96, 0.82), 0.62], ["coop", 70, 404, 10, 1, 60, 24, Color(0.62, 0.86, 1.0), 0.60],
	["store", 1184, 508, 1, 1, 150, 58, Color(1.0, 0.80, 0.50), 0.72],
	["stage", 656, 500, 84, 1, 128, 44, Color(1.0, 0.86, 0.62), 0.78],
	["stall", 560, 392, 58, 1, 74, 26, Color(1.0, 0.74, 0.40), 0.66], ["stall", 752, 392, 58, 1, 74, 26, Color(1.0, 0.74, 0.40), 0.66],
	["stall", 656, 380, 26, 1, 70, 26, Color(1.0, 0.78, 0.46), 0.66],
	["vend", 1000, 294, 8, 1, 66, 24, Color(1.0, 0.56, 0.50), 0.66],
	["post", 696, 310, 1, 1, 48, 16, Color(1.0, 0.62, 0.30), 0.50],
	["canopy", 1110, 330, 90, 1, 130, 60, Color(0.86, 0.94, 1.0), 0.50],
	["yard", 120, 536, 20, 1, 90, 34, Color(1.0, 0.86, 0.60), 0.50],
]
const FLAMES := 6                 ## fires, and people on fire, that give light at the same time; the nearest ones do
const BLINKERS := 4               ## and cars with their alarm on
const HORN := 1.4                 ## how often a second the lights and the horn of a car come on
const FIRE_REACH := 215.0         ## px a stall in full flames can be seen by
const PANES := {"base": 1, "clinic": 2, "booth": 3, "coop": 4}
const PANE_MAX := 16              ## as in ground.gdshader


class Lamp:
	var quads: Array[Sprite2D] = []
	var mats: Array[ShaderMaterial] = []
	var at := Vector2.INF
	var radius := 0.0
	var color := Color.BLACK
	var channel := Vector3.ZERO
	var doors := -1           ## which state of the doors its rays were cut for


class Fixed:
	## A lamp that belongs to a building or a street.
	var kind := ""            ## "mains" in the first quad, else what the map calls its group
	var region := 0
	var at := Vector2.ZERO
	var box := Vector2.ZERO
	var radius := 0.0
	var core := 0.0
	var color := Color.BLACK
	var area := Rect2()       ## all it can light
	var late := 0.0           ## minute of the clock it comes on
	var on_now := false       ## the switch
	var on := false           ## painted in the window right now
	var lamp: Lamp            ## made when the picture first gets near it


var art: StageArt
var campus: Campus
var face: SubViewport
var ground: SubViewport
var shade: SubViewport
var walls: ImageTexture
var info: ImageTexture
var depth: ImageTexture
var wet: Texture2D
var arrows: ImageTexture          ## the evacuation arrows, whose paint glows
var suns := {}
var env := {}
var region := 0                   ## the storey the picture is on
var picture := Rect2()            ## what is on the screen, world pixels
var switched := 0                 ## changes whenever a lamp of a building goes on or off

var night := 0.0                  ## 0 with the mains on .. 1 after the blackout, for things that react to the dark
var dusk := 0.0                   ## how visible lamps are
var mains := 1.0                  ## flicker and blackout act here
var bolt := 0.0                   ## lightning right now
var bolts := 0                    ## counts flashes, so sound can answer each one
var level := 0.0                  ## the speaker's meter 0..1, smoothed the way its needle would be
var glow := Color.BLACK           ## colour of the meter's light on the ground
var speaker_power := 0.0
var room_at := Vector2.ZERO       ## the indoor lamp nearest to the camera
var room_power := 0.0

var fire_at := Vector2.ZERO       ## the strongest fire near the picture: it draws shadows and bright edges
var fire_power := 0.0

var home := 0.0                   ## the lantern that says somebody is in the base classroom

var _feeds: Array = []
var _sent := {}                   ## uniforms as last handed out
var _fresh := true                ## somebody new is listening: hand out everything once
var _home_t := 0.0
var _alone_t := 0.0
var _door_state := 0
var _door_sum := -1.0
var _lamps := {}
var _stutter := 0.0               ## seconds the lamp in the room goes on failing
var _bake: Array[SubViewport] = []
var _fixed: Array[Fixed] = []
var _window := Rect2()            ## what the painted lamps cover, world pixels
var _rebake := true
var _switches := []
var _groups: Array[String] = []   ## flags that can turn a group on after the blackout
var _pane_ids: Array[String] = []
var _near: Array[Door] = []       ## doors that can matter to the light in the picture
var _near_at := Vector2.INF
var _shut := {}                   ## door -> how far it is drawn shut in the wall grid
var _wall_im: Image
var _sight: SubViewport
var _sight_mat: ShaderMaterial
var _sight_quad: Sprite2D
var _unseen: Array[Sprite2D] = []
var _unseen_mats: Array[ShaderMaterial] = []
var _fall := 0.0
var _fall_from := []
var _stamp_quads: Array[Sprite2D] = []
var _sky_mats: Array[ShaderMaterial] = []
var _sky_quads: Array[Sprite2D] = []
var _stamp := Color.BLACK
var _t := 0.0
var _dt := 0.0
var _flick := -1.0
var _shock := 99.0
var _next_bolt := 6.0
var _bolt_t := 99.0
var _song := PackedFloat32Array()
var _wet_map: Image
var _dawn_map: Image
var _song_rate := 0.0
var _lamp_shader := preload("res://shaders/lamp.gdshader")


func _init(host: SubViewport, a: StageArt, c: Campus) -> void:
	art = a
	campus = c
	for k: String in ["sun_day", "sun_dawn"]:
		suns[k] = art.fitted(k, campus)
	_grids()
	# whatever is painted first is a child of what it is needed for: the engine draws children first
	ground = _view(host, "Ground")
	face = _view(ground, "Face")
	shade = _view(ground, "Shade")
	shade.transparent_bg = true
	shade.snap_2d_transforms_to_pixel = false
	_sight = _view(face, "Sight")
	_sight_mat = StageSet.material("sight", {"walls": walls, "info": info})
	_sight_quad = _quad(_sight, _sight_mat)
	for i in 2:
		var b := _view(face, "Lamps%d" % i)
		b.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_bake.append(b)
	_fixtures()
	for v: SubViewport in [face, ground]:
		var m := StageSet.material("sky", {"info": info, "depth_map": depth})
		_sky_mats.append(m)
		_sky_quads.append(_quad(v, m))
		var s := StageSet.material("stamp", {"baked": _bake[0 if v == face else 1].get_texture()})
		_sky_mats.append(s)
		_stamp_quads.append(_quad(v, s))
		var u := StageSet.material("unseen", {"sight": _sight.get_texture(), "grain": float(GRAIN)})
		_unseen_mats.append(u)
		_unseen.append(_quad(v, u))
		_unseen.back().z_index = 10          # over every lamp
	_read_song()


func _view(parent: Node, n: String) -> SubViewport:
	var v := SubViewport.new()
	v.name = n
	v.disable_3d = true
	v.gui_disable_input = true
	v.size = Vector2i(64, 64)
	v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(v)
	return v


func _quad(parent: Node, m: Material) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = art.white
	s.centered = false
	s.material = m
	parent.add_child(s)
	return s


func _lamp_mat(on_floor: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _lamp_shader
	m.set_shader_parameter("walls", walls)
	m.set_shader_parameter("floor_pass", on_floor)
	if on_floor and shade != null:
		m.set_shader_parameter("shade", shade.get_texture())
	return m


func _place(l: Lamp, at: Vector2, radius: float, core: float, color: Color, channel: Vector3, box := Vector2.ZERO) -> void:
	l.at = at
	l.radius = radius
	l.color = color
	var half := Vector2(radius, radius) + box
	for i in l.quads.size():
		var q := l.quads[i]
		q.position = (at - half).floor()
		q.scale = (half * 2.0).ceil() + Vector2.ONE
		var m := l.mats[i]
		m.set_shader_parameter("at", at)
		m.set_shader_parameter("radius", radius)
		m.set_shader_parameter("core", core)
		m.set_shader_parameter("color", Vector3(color.r, color.g, color.b))
		m.set_shader_parameter("channel", channel)
		m.set_shader_parameter("box", box)


func resize(texels: Vector2i) -> void:
	for v: SubViewport in [face, ground, shade]:
		v.size = texels + Vector2i(0, EXTRA)
	for b in _bake:
		b.size = texels + Vector2i(0, EXTRA) + Vector2i(PAD, PAD) * 2
	_sight.size = Vector2i((Vector2(face.size) / GRAIN).ceil()) + Vector2i.ONE
	_window = Rect2()


func aim(corner: Vector2, on: int, texels: Vector2) -> void:
	## Where the picture is this frame. Everything below works on this part of the world only.
	region = on
	picture = Rect2(corner, texels + Vector2(0, EXTRA))
	for v: SubViewport in [face, ground, shade]:
		v.canvas_transform = Transform2D(0.0, -corner)
	for q in _sky_quads + _unseen:
		q.position = corner
		q.scale = Vector2(face.size)
	_sight.canvas_transform = Transform2D(Vector2(1.0 / GRAIN, 0), Vector2(0, 1.0 / GRAIN), -corner / GRAIN)
	_sight_quad.position = corner
	_sight_quad.scale = Vector2(_sight.size) * GRAIN


func feed(m: ShaderMaterial, names: Array) -> ShaderMaterial:
	## Keeps a material's uniforms in step with the light of the moment.
	_feeds.append([m, names])
	_fresh = true
	return m


# --------------------------------------------------------------------------
# What the shaders know about the building
# --------------------------------------------------------------------------
func _grids() -> void:
	var w := campus.w
	var h := campus.h
	var wall := PackedByteArray()
	var tag := PackedByteArray()
	wall.resize(w * h * 4)
	tag.resize(w * h * 4)
	var glass := _windows()
	var cells := campus.cells
	for y in h:
		for x in w:
			var i := y * w + x
			var c := cells[i]
			var up := cells[i - w] if y > 0 else Campus.VOID
			var is_face := c == Campus.FACE or (c == Campus.GLASS and up == Campus.GLASS and x != 21)
			var is_cap := c == Campus.WALL or c == Campus.VOID or (c == Campus.GLASS and not is_face)
			if c == Campus.WALL or c == Campus.FACE or c == Campus.TALL or c == Campus.VOID:
				wall[i * 4] = 255
			elif c == Campus.GLASS:
				wall[i * 4] = 76
			var down := 0
			if is_face:
				while y + down < h and (cells[i + down * w] == Campus.FACE or (cells[i + down * w] == Campus.GLASS and x != 21)):
					down += 1
			var roofed := campus.roof[i] == 1
			var at := campus.region[i]
			var front := false        # the outer wall of an upper storey, which is seen from outside
			if at > 0:
				var q: Dictionary = campus.regions[at]
				front = y >= int(q.y + q.h) - 3
			if roofed and not OLD.has_point(Vector2i(x, y)) and not front:
				wall[i * 4 + 1] = 255
			wall[i * 4 + 3] = 255
			tag[i * 4] = 1 if is_face else (2 if is_cap else 0)
			tag[i * 4 + 1] = down
			tag[i * 4 + 2] = glass.get(i, 0)
			tag[i * 4 + 3] = (127 if is_cap else 255) if roofed else 0
	_wall_im = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, wall)
	walls = ImageTexture.create_from_image(_wall_im)
	info = ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, tag))
	depth = ImageTexture.create_from_image(_daylight())
	wet = art.fitted("wet", campus)
	_wet_and_early()


func _windows() -> Dictionary:
	## Which room is behind each pane, so panes glow when that room is lit: a number for every room of
	## the first quad that has some, one for the ground floor of each building and one for each storey.
	_pane_ids = ["", "base", "clinic", "booth", "coop"]
	for b: Dictionary in campus.data.get("buildings", []):
		_pane_ids.append(b.id)
	for i in range(1, campus.regions.size()):
		_pane_ids.append(campus.regions[i].id)
	var out := {}
	for i in campus.w * campus.h:
		if campus.cells[i] != Campus.GLASS:
			continue
		var x := i % campus.w
		var y := i / campus.w
		var room := ""
		if not OLD.has_point(Vector2i(x, y)):
			if campus.region[i] > 0:
				room = campus.regions[campus.region[i]].id
			for b: Dictionary in campus.data.get("buildings", []) if campus.region[i] == 0 else []:
				if x >= b.x and y >= b.y and x < b.x + b.w and y < b.y + b.h:
					room = b.id
		elif x == 21:
			room = "base"
		else:
			for up in range(1, 6):
				var z := campus.zone_id(Vector2(x + 0.5, y - up + 0.5) * 16.0)
				if z in PANES and campus.cells[maxi(0, y - up) * campus.w + x] == Campus.FREE:
					room = z
					break
		var n := _pane_ids.find(room)
		out[i] = n if n > 0 and n < PANE_MAX else 0
	return out


func _daylight() -> Image:
	## Walks inward from the open air; windows let half through, shut rooms end up dim. An upper
	## storey gets its day through the panes of its front.
	var w := campus.w
	var h := campus.h
	var cells := campus.cells
	var cost := PackedFloat32Array()
	cost.resize(w * h)
	cost.fill(1e9)
	var ring: Array[int] = []
	for i in w * h:
		var c := cells[i]
		if c == Campus.WALL or c == Campus.FACE or c == Campus.VOID:
			continue
		var open := not campus.roof[i] and c != Campus.GLASS
		if c == Campus.GLASS and campus.region[i] > 0 and i + w < w * h:
			open = campus.region[i + w] != campus.region[i]
		if open:
			cost[i] = 0.0
			if campus.region[i] > 0 or _edge_of_roof(i):
				ring.append(i)
	while not ring.is_empty():
		var next: Array[int] = []
		for i in ring:
			var x := i % w
			for j: int in [i - w, i + w, i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1]:
				if j < 0 or j >= w * h:
					continue
				var c := cells[j]
				if c == Campus.WALL or c == Campus.FACE or c == Campus.VOID:
					continue
				var d := cost[i] + (1.3 if c == Campus.GLASS else 1.0)
				if d < cost[j]:
					cost[j] = d
					next.append(j)
		ring = next
	var out := PackedByteArray()
	out.resize(w * h)
	for i in w * h:
		var d := cost[i]
		if d > 1e8:     # a wall: borrow from beside it so the edge of a room does not darken twice
			var x := i % w
			for j: int in [i + w, i - w, i + 1 if x < w - 1 else -1, i - 1 if x > 0 else -1, i + w * 2, i + w * 3]:
				if j >= 0 and j < w * h:
					d = minf(d, cost[j])
		out[i] = int(exp(-d / 5.0) * 255.0)
	return Image.create_from_data(w, h, false, Image.FORMAT_R8, out)


func _edge_of_roof(i: int) -> bool:
	## Open ground with something roofed beside it: the only places the day walks in from.
	var w := campus.w
	for j: int in [i - w, i + w, i - 1, i + 1]:
		if j >= 0 and j < campus.roof.size() and (campus.roof[j] == 1 or campus.cells[j] == Campus.GLASS):
			return true
	return false


func _wet_and_early() -> void:
	## Small copies for the mist of the morning, and the paint of the evacuation arrows, which glows.
	_wet_map = _plain(wet)
	_wet_map.resize(_wet_map.get_width() / 4, _wet_map.get_height() / 4, Image.INTERPOLATE_NEAREST)
	_dawn_map = _plain(suns.sun_dawn)
	_dawn_map.resize(_dawn_map.get_width() / 4, _dawn_map.get_height() / 4, Image.INTERPOLATE_NEAREST)
	var pic := _plain(art.fitted("ground", campus)).get_region(ARROWS)
	var im := Image.create(ARROWS.size.x, ARROWS.size.y, false, Image.FORMAT_R8)
	for t: Vector2 in [Vector2(31.4, 36.6), Vector2(31.4, 31.4), Vector2(33.4, 26.6), Vector2(50.6, 36.6), Vector2(50.6, 31.4), Vector2(48.6, 26.6),
			Vector2(41, 25.4), Vector2(41, 21.2), Vector2(41, 15.9)]:
		var mid := Vector2i(t * 16.0) - ARROWS.position
		for y in range(mid.y - 14, mid.y + 15):
			for x in range(mid.x - 16, mid.x + 17):
				var c := pic.get_pixel(x, y)
				var paint := 0.0
				if absf(c.r - 0.933) + absf(c.g - 0.953) + absf(c.b - 0.925) < 0.12:
					paint = 1.0
				elif c.g > 0.36 and c.g < 0.58 and c.g - c.r > 0.24 and c.g - c.b > 0.04:
					paint = 0.5
				im.set_pixel(x, y, Color(paint, 0, 0))
	arrows = ImageTexture.create_from_image(im)


static func _plain(t: Texture2D) -> Image:
	var im := t.get_image()
	if im.is_compressed():
		im.decompress()
	return im


func steaming(p: Vector2) -> bool:
	## Wet ground the morning sun has reached.
	var q := Vector2i(p / 4.0)
	if q.x < 0 or q.y < 0 or q.x >= _wet_map.get_width() or q.y >= _wet_map.get_height():
		return false
	return _wet_map.get_pixelv(q).r > 0.30 and _dawn_map.get_pixelv(q).r > 0.6


# --------------------------------------------------------------------------
# Lamps of the buildings
# --------------------------------------------------------------------------
func _fixtures() -> void:
	for row: Array in MAINS:
		_fix("mains", Vector2(row[1], row[2]), Vector2(row[3], row[4]), row[5], row[6], (row[7] as Color) * float(row[8]))
	var seen := {}
	for q: Dictionary in campus.data.get("lights", []):
		var c := Color(q.color[0], q.color[1], q.color[2]) * float(q.power)
		var f := _fix(q.kind, _clear_of_wall(Vector2(q.x, q.y)), Vector2(maxf(1.0, q.hw), maxf(1.0, q.hh)), q.r, q.core, c)
		if q.kind in OPEN_AIR:           # they come on one after the other
			f.late = 1032.0 + (int(q.x) * 7 + int(q.y) * 13) % 16
		seen[q.kind] = true
		if f.region > 0:
			seen[campus.regions[f.region].id] = true
	for i in range(1, campus.regions.size()):
		_spill(i)
	for k: String in seen:
		_groups.append(k)


func _fix(kind: String, at: Vector2, box: Vector2, radius: float, core: float, c: Color) -> Fixed:
	var f := Fixed.new()
	f.kind = kind
	f.at = at
	f.box = box
	f.radius = radius
	f.core = core
	f.color = c
	f.region = campus.region_of(at)
	var half := box + Vector2(radius, radius)
	f.area = Rect2(at - half, half * 2.0)
	_fixed.append(f)
	return f


func _clear_of_wall(at: Vector2) -> Vector2:
	## A lamp drawn on a wall shines from the foot of it.
	for k in 4:
		var c := campus.cells[campus.cell_index(at)]
		if c != Campus.WALL and c != Campus.FACE and c != Campus.VOID:
			return at
		at.y += 16.0
	return at


func _spill(i: int) -> void:
	## A lit storey shows on the ground in front of the building, long before anybody has climbed up to it.
	var q: Dictionary = campus.regions[i]
	var y := int(q.y + q.h) - 1
	var x := int(q.x)
	while x < int(q.x + q.w):
		var x0 := x
		while x < int(q.x + q.w) and campus.cells[y * campus.w + x] == Campus.GLASS:
			x += 1
		if x > x0:
			var at := campus.under(Vector2((x0 + x) * 8.0, (y + 1) * 16.0)) + Vector2(0, 26 + 12 * int(q.level))
			var f := _fix(q.id, at, Vector2((x - x0) * 7.0, 6), 54.0, 26.0, Color(1.0, 0.90, 0.66) * 0.34)
			f.late = 1044.0
		x += 1


func lit(kind: String, w: World, at_region := 0) -> bool:
	## Does this group of lamps burn? `kind` "mains" are the ones that died with the power.
	if w.mains:
		return true
	return kind != "mains" and (w.is_set("lit_" + kind) or (at_region > 0 and w.is_set("lit_" + String(campus.regions[at_region].id))))


func powered(group: String, w: World, at: Vector2) -> bool:
	## Do machines and lamp posts on this wire show that they are on?
	if not group in OPEN_AIR:
		return lit(group, w)
	if w.mains:
		return w.phase == "siren" or w.clock >= 1032.0 + (int(at.x) * 7 + int(at.y) * 13) % 16
	return night > 0.4 and lit(group, w)


func _throw_switches(w: World) -> void:
	## Which lamps burn changes with the flags, the blackout and, in the evening, the clock.
	var now := [w.mains]
	if w.mains:
		now.append(clampi(int(w.clock), 1031, 1049) if w.phase == "day" else 1049)
	else:
		for k in _groups:
			now.append(w.is_set("lit_" + k))
	if now == _switches:
		return
	_switches = now
	switched += 1
	_rebake = true
	for f in _fixed:
		f.on_now = lit(f.kind, w, f.region) and (not w.mains or float(now[1]) >= f.late)


func _paint_lamps(w: World) -> void:
	_throw_switches(w)
	if not _window.encloses(picture):
		_window = Rect2(picture.position - Vector2(PAD, PAD), Vector2(_bake[0].size))
		_rebake = true
	for q in _stamp_quads:
		q.position = _window.position
		q.scale = _window.size
	if not _rebake:
		return
	_rebake = false
	var any := false
	for f in _fixed:
		var on := f.on_now and f.region == region and f.area.intersects(_window)
		any = any or on
		if not on:
			if f.lamp != null and f.on:
				for q in f.lamp.quads:
					q.visible = false
			f.on = false
			continue
		if f.lamp == null:
			f.lamp = Lamp.new()
			for i in 2:
				f.lamp.quads.append(_quad(_bake[i], _lamp_mat(i == 1)))
				f.lamp.mats.append(f.lamp.quads[i].material)
			_place(f.lamp, f.at, f.radius, f.core, f.color, Vector3.ZERO, f.box)
		f.on = true
		for q in f.lamp.quads:
			q.visible = true
		for m in f.lamp.mats:
			_leaves(m, f.at, f.radius + (0.0 if f.kind == "mains" else f.box.x))
	for q in _stamp_quads:
		q.visible = any
	for b in _bake:
		b.canvas_transform = Transform2D(0.0, -_window.position)
		b.render_target_update_mode = SubViewport.UPDATE_ONCE if any else SubViewport.UPDATE_DISABLED


func _doors_near(w: World) -> void:
	## Keeps the list of doors around the picture, and tells the wall grid how far each of them is shut.
	var mid := picture.get_center()
	if _near_at.distance_to(mid) > 40.0:
		_near_at = mid
		_near.clear()
		var wide := picture.grow(PAD + 300)
		for d: Door in w.doors.values():
			if wide.has_point(d._mid):
				_near.append(d)
	var sum := 0.0
	var news := false
	for d in _near:
		sum = sum * 3.0 + d.slide + (2.0 if d.broken else 0.0)
		if w.mains and d.slide > 0.0 and d.slide < 1.0:
			_rebake = true
		var shut := 0 if d.broken else int(clampf(1.15 - d.slide * 1.5, 0.0, 1.0) * 8.0)
		if _shut.get(d.id, 0) != shut:
			_shut[d.id] = shut
			news = true
			for c in d._cells:
				var ink := _wall_im.get_pixelv(c)
				ink.b = shut / 8.0
				_wall_im.set_pixelv(c, ink)
	if news:
		walls.update(_wall_im)
	if sum != _door_sum:
		_door_sum = sum
		_door_state += 1


func _read_song() -> void:
	var path := "res://data/audio.json"
	if not FileAccess.file_exists(path):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary and d.get("song") is Dictionary:
		var env_list: Variant = d.song.get("env")
		if env_list is Array and not env_list.is_empty():
			_song = PackedFloat32Array(env_list)
			_song_rate = float(d.song.get("env_rate", 20.0))


# --------------------------------------------------------------------------
# Every frame
# --------------------------------------------------------------------------
func reset(w: World) -> void:
	_flick = -1.0
	_shock = 99.0
	_bolt_t = 99.0
	bolt = 0.0
	level = 0.0
	mains = 1.0 if w.mains else 0.0
	home = 0.0
	_home_t = 0.0
	_alone_t = 0.0
	fire_power = 0.0
	_door_sum = -1.0
	_rebake = true
	_switches = []
	_window = Rect2()
	_near_at = Vector2.INF
	_fall = 0.0


func event(e: Dictionary) -> void:
	match e.e:
		"flicker":
			_flick = 0.0
		"blackout":
			_flick = -1.0
			_shock = 0.0
		"lamp_stutter":
			_stutter = 2.4
		"nightfall":
			_fall = FALL
			_fall_from = [env.open_air, env.indoors, env.grade]
		"door", "door_shut", "door_broken":
			_rebake = true


func frame(w: World, dt: float, middle: Vector2, from: Vector2) -> void:
	## `from` is the point the rooms of the campus are looked into from: the player, or the place of a scene.
	_t += dt
	_dt = dt
	_shock += dt
	_doors_near(w)
	_mood(w, dt)
	_speaker(w, dt)
	_rooms(w, middle)
	if _stamp.r > 0.0:
		_paint_lamps(w)
	else:
		_throw_switches(w)
		for q in _stamp_quads:
			q.visible = false
		_rebake = true
	_blazes(w, middle)
	_horns(w, middle)
	_look_in(from)
	for i in 2:
		_sky_mats[i * 2].set_shader_parameter("open_air", _v(env.open_air))
		_sky_mats[i * 2].set_shader_parameter("indoors", _v(env.indoors))
		_sky_mats[i * 2].set_shader_parameter("clock", _t)
		_sky_mats[i * 2].set_shader_parameter("clouds", lerpf(0.09, 0.20, night))
		_sky_mats[i * 2 + 1].set_shader_parameter("level", _v(_stamp))
	var news := {}
	for n: String in env:
		if _fresh or _sent.get(n) != env[n]:
			_sent[n] = env[n]
			news[n] = _v(env[n]) if env[n] is Color else env[n]
	_fresh = false
	for f: Array in _feeds:
		for n: String in f[1]:
			if news.has(n):
				(f[0] as ShaderMaterial).set_shader_parameter(n, news[n])


func _look_in(from: Vector2) -> void:
	## Only near the new buildings is there anything to hide.
	var on := region > 0
	if not on:
		for b: Dictionary in campus.data.get("buildings", []):
			on = on or picture.intersects(Rect2(b.x * 16, b.y * 16, b.w * 16, b.h * 16))
	_sight.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	for i in 2:
		_unseen[i].visible = on
		if on:
			_unseen_mats[i].set_shader_parameter("dark", _v(Color(0.66, 0.66, 0.72).lerp(Color(0.46, 0.50, 0.62), night)))
	if on:
		_sight_mat.set_shader_parameter("from", from)


static func _v(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


func _mood(w: World, dt: float) -> void:
	var sky: Color
	var sun: Color
	var inside: Color
	var dir := Vector2(0.9, 0.5)
	var mask := "sun_day"
	var film := 0.0
	var pool := 0.0
	var water := Color(0.30, 0.34, 0.46)
	var over := 0.0                  # how far the sun has gone round from the morning to the afternoon picture
	var grade := GRADE_DAY
	match w.phase:
		"day", "siren":
			var i := 0
			while i < DAY.size() - 2 and w.clock > float(DAY[i + 1][0]):
				i += 1
			var k := clampf(inverse_lerp(DAY[i][0], DAY[i + 1][0], w.clock), 0.0, 1.0)
			sky = (DAY[i][1] as Color).lerp(DAY[i + 1][1], k)
			sun = (DAY[i][2] as Color).lerp(DAY[i + 1][2], k)
			inside = (DAY[i][3] as Color).lerp(DAY[i + 1][3], k)
			dusk = lerpf(DAY[i][4], DAY[i + 1][4], k)
			night = move_toward(night, 0.0, dt)
		"eve":
			var step: int = w.flags.eve.step
			var light := step >= Eve.MORNING
			var asleep := step in [Eve.AWAKE, Eve.SLEEP]
			sky = Color(0.60, 0.62, 0.78) if light else Color(0.27, 0.33, 0.55)
			sun = Color(0.46, 0.38, 0.24) if light else Color(0, 0, 0)
			inside = Color(0.47, 0.48, 0.58) if light else (Color(0.20, 0.23, 0.38) if asleep else Color(0.44, 0.42, 0.50))
			dir = Vector2(-1.25, 0.42)
			mask = "sun_dawn"
			dusk = 0.35 if light else 1.0
			night = 0.0 if light else 1.0
			water = Color(0.62, 0.64, 0.74) if light else Color(0.23, 0.32, 0.52)
			grade = GRADE_DAWN if light else (GRADE_NIGHT if asleep else _between(GRADE_DAY, GRADE_NIGHT, 0.45))
		"dawn":
			var k := smoothstep(0.0, 150.0, w.phase_t)
			sky = Color(0.47, 0.54, 0.74).lerp(Color(0.60, 0.61, 0.75), k)
			sun = Color(0.40, 0.33, 0.24).lerp(Color(0.52, 0.42, 0.21), k)
			inside = Color(0.40, 0.44, 0.58).lerp(Color(0.47, 0.47, 0.57), k)
			dir = Vector2(-1.25, 0.42)
			mask = "sun_dawn"
			film = 0.62 * (1.0 - 0.5 * k)
			pool = 0.92 - 0.25 * k
			water = Color(0.50, 0.58, 0.74).lerp(Color(0.66, 0.66, 0.74), k)
			dusk = 0.0
			night = 0.0
			grade = GRADE_DAWN
			var late := smoothstep(480.0, 560.0, w.clock)
			if late > 0.0:                   # the roll has been called and the day goes on by the clock
				var i := 0
				while i < LONG.size() - 2 and w.clock > float(LONG[i + 1][0]):
					i += 1
				var q := clampf(inverse_lerp(LONG[i][0], LONG[i + 1][0], w.clock), 0.0, 1.0)
				sky = sky.lerp((LONG[i][1] as Color).lerp(LONG[i + 1][1], q), late)
				sun = sun.lerp((LONG[i][2] as Color).lerp(LONG[i + 1][2], q), late)
				inside = inside.lerp((LONG[i][3] as Color).lerp(LONG[i + 1][3], q), late)
				dir = dir.lerp((LONG[i][4] as Vector2).lerp(LONG[i + 1][4], q), late).snappedf(0.025)
				over = smoothstep(640.0, 790.0, w.clock)
				var dry := 1.0 - smoothstep(500.0, 660.0, w.clock)
				film *= dry
				pool = lerpf(0.0, pool, dry)
				night = smoothstep(1050.0, 1080.0, w.clock)
				grade = _between(_between(GRADE_DAWN, GRADE_DAY, late), GRADE_NIGHT, night)
		_:
			var storm := smoothstep(0.1, 1.0, w.rain)
			sky = Color(0.31, 0.38, 0.59).lerp(Color(0.26, 0.33, 0.53), storm)
			inside = Color(0.16, 0.19, 0.32)
			sun = Color(0, 0, 0)
			# eyes need a moment after the lamps die
			var used := smoothstep(0.0, 4.5, _shock)
			sky = (sky * 0.62).lerp(sky, used)
			inside = (inside * 0.5).lerp(inside, used)
			film = smoothstep(0.05, 0.3, w.rain)
			pool = smoothstep(0.10, 0.75, w.rain)
			water = Color(0.23, 0.32, 0.52)
			dusk = 0.0
			night = 1.0
			grade = GRADE_NIGHT
			if _fall > 0.0:                  # a later night: no lamps die, the last of the light just goes
				_fall = maxf(0.0, _fall - dt)
				var rest := smoothstep(0.0, 1.0, _fall / FALL)
				sky = sky.lerp(_fall_from[0], rest)
				inside = inside.lerp(_fall_from[1], rest)
				grade = _between(grade, _fall_from[2], rest)
			_storm(w, dt)
			sky += Color(0.55, 0.64, 0.92) * bolt
			inside += Color(0.10, 0.12, 0.18) * bolt
			sun = Color(0.42, 0.48, 0.62) * bolt
			water += Color(0.35, 0.40, 0.50) * bolt
	if w.phase != "night":
		bolt = 0.0
	_power(w, dt)
	_stamp = Color(1, 1, 1) * (dusk * mains) if w.mains else Color(0.42, 0.42, 0.42).lerp(Color(0.98, 0.91, 0.79), night)
	# the big campus has no lanterns, no speaker and no lit windows to go by: eyes make up for it
	var out := smoothstep(0.0, 320.0, maxf(picture.get_center().x - OLD.end.x * 16.0, picture.get_center().y - OLD.end.y * 16.0)) * night
	sky *= 1.0 + 0.30 * out
	inside *= 1.0 + 0.24 * out
	env.open_air = sky
	env.indoors = inside
	env.sun_color = sun
	env.sun_dir = dir
	env.sun = suns[mask]
	env.sun_late = suns.sun_day
	env.sun_mix = over
	env.sun_shadows = 1.0 if w.phase != "night" and night < 0.5 else 0.0
	env.film = film
	env.pool = pool
	env.rain = w.rain if w.phase == "night" else 0.0
	env.mirror = water
	env.water = Color(0.56, 0.66, 0.86) if w.phase == "night" else Color(0.72, 0.78, 0.88)
	env.clock = _t
	env.eyes = 0.62 * night
	env.rim = 1.0 if w.phase == "night" or fire_power > 0.05 else (night if w.phase == "dawn" else 0.0)
	env.arrow_glow = (0.56 + 0.04 * sin(_t * 1.7)) * (1.0 if w.phase == "night" else (night if w.phase == "dawn" else 0.0))
	env.grade = grade
	env.light_face = face.get_texture()
	env.light_floor = ground.get_texture()
	env.shade = shade.get_texture()
	env.info = info
	env.wet = wet


static func _between(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	if k <= 0.0:
		return a
	return {"tint": (a.tint as Color).lerp(b.tint, k), "lift": (a.lift as Color).lerp(b.lift, k), "contrast": lerpf(a.contrast, b.contrast, k), "colorful": lerpf(a.colorful, b.colorful, k),
		"vignette": lerpf(a.vignette, b.vignette, k)}


func _power(w: World, dt: float) -> void:
	if not w.mains:
		mains = 0.0
		return
	mains = 1.0
	if _flick < 0.0:
		return
	_flick += dt
	var steady := 1.0 - 0.6 * smoothstep(0.0, 2.4, _flick)
	var steps := [[0.0, 1.0], [0.10, 0.25], [0.18, 1.0], [0.52, 0.85], [0.58, 0.1], [0.72, 0.8], [1.05, 0.0], [1.24, 0.7], [1.55, 0.15], [1.72, 0.9], [2.0, 0.3], [2.1, 0.6], [2.28, 0.05]]
	var v := 1.0
	for s: Array in steps:
		if _flick >= float(s[0]):
			v = s[1]
	mains = lerpf(steady, v, clampf(Settings.num("flash"), 0.0, 1.0))
	if _flick > 4.0:
		_flick = -1.0


func _storm(w: World, dt: float) -> void:
	bolt = 0.0
	if w.is_set("wave_on") and w.phase_t - float(w.flags.get("wave_t", 0.0)) < 13.0:      # far lightning shows how many they are
		_next_bolt = minf(_next_bolt, 1.0 if w.phase_t - float(w.flags.get("wave_t", 0.0)) < 1.5 else 3.0)
		_next_bolt -= dt
		if _next_bolt <= 0.0:
			_next_bolt = randf_range(2.2, 3.0)
			_bolt_t = 0.0
			bolts += 1
	elif w.rain > 0.5:
		_next_bolt -= dt
		if _next_bolt <= 0.0:
			_next_bolt = randf_range(9.0, 21.0)
			_bolt_t = 0.0
			bolts += 1
	_bolt_t += dt
	if _bolt_t < 1.2:
		var k := 1.0 if _bolt_t < 0.06 else (0.25 if _bolt_t < 0.13 else (0.85 if _bolt_t < 0.19 else 0.6 * exp(-(_bolt_t - 0.19) * 5.0)))
		bolt = k * clampf(Settings.num("flash"), 0.0, 1.0)


func _speaker(w: World, dt: float) -> void:
	var sp := w.speaker()
	var want := 0.0
	if sp.playing:
		if _song.size() > 0:
			# LED meters count decibels: three per lamp
			var loud := _song[mini(int(sp.song * _song_rate), _song.size() - 1)] * float(Tune.VOLUMES[sp.vol])
			want = 1.0 + log(maxf(loud, 0.001)) / log(10.0) * 20.0 / 26.0
		else:
			var sec := Tune.section(sp.song)
			var beat := fposmod(sp.song, 0.5) / 0.5
			want = [0.42, 0.55, 1.0, 0.45][sec] * (0.62 + 0.38 * exp(-3.2 * beat)) * (0.45 + 0.55 * float(Tune.VOLUMES[sp.vol]))
		want = clampf(want, 0.08, 1.0)
	level = move_toward(level, want, dt * (9.0 if want > level else 2.2))
	var hot := smoothstep(0.45, 0.95, level)
	glow = Color(0.62, 1.0, 0.58).lerp(Color(1.0, 0.60, 0.26), hot)
	speaker_power = 0.0
	if level > 0.01 and sp.at == "":
		speaker_power = (0.20 + 0.95 * level) * lerpf(0.16, 1.0, night)
	_lamp("speaker", sp.pos + Vector2(0, 5), 260.0, 74.0, glow * (speaker_power * 1.7), Vector3(1, 0, 0) if night > 0.5 else Vector3.ZERO, w, Vector2(0, 1), 0.30)


func _rooms(w: World, middle: Vector2) -> void:
	var clinic := w.is_set("clinic_lamp") and not w.mains
	var base := w.is_set("base_lamp")
	var quiver := 1.0 + 0.02 * sin(_t * 9.0) + 0.015 * sin(_t * 23.0)
	if _stutter > 0.0:
		_stutter -= _dt
		var v := 1.0
		for q: Array in [[2.3, 0.25], [2.1, 0.9], [1.75, 0.1], [1.6, 0.7], [1.45, 0.0], [0.85, 0.35], [0.7, 0.0], [0.4, 0.6], [0.2, 1.0]]:
			if _stutter < float(q[0]):
				v = q[1]
		quiver *= lerpf(0.55, v, clampf(Settings.num("flash"), 0.0, 1.0))
	var warm := Color(1.0, 0.72, 0.38)
	var spots := {"clinic": w.anchor("clinic_lamp") + Vector2(2, 2), "base": w.anchor("base_lamp") + Vector2(2, 2)}
	var day := 1.0 if w.phase == "night" else lerpf(0.4, 1.0, night)
	_lamp("clinic", spots.clinic, 210.0, 62.0, warm * (1.5 * quiver * day if clinic else 0.0), Vector3(0, 1, 0), w)
	_lamp("base", spots.base, 230.0, 66.0, warm * (1.45 * quiver * day if base else 0.0), Vector3(0, 1, 0), w)
	_lamp("cook", w.anchor("cooker") + Vector2(0, 3), 44.0, 14.0, Color(1.0, 0.42, 0.18) * (0.7 if w.is_set("cooking") else 0.0), Vector3.ZERO, w)
	var hazard := 1.0 if fposmod(_t, 1.1) < 0.5 else 0.0          # the bus outside: its battery lasts until the morning
	_lamp("bus", Vector2(1352, 74), 132.0, 30.0, Color(1.0, 0.50, 0.10) * (1.1 * hazard if w.day <= 1 and w.phase in ["siren", "night"] else 0.0), Vector3.ZERO, w)
	_someone_home(w)
	room_power = 0.0
	if home > 0.05 and StageSet.LANTERN.distance_to(middle) < 560.0:
		room_power = 0.6 * home
		room_at = StageSet.LANTERN
	for k: String in spots:
		if (clinic if k == "clinic" else base) and (spots[k] as Vector2).distance_to(middle) < 560.0:
			room_power = day
			room_at = spots[k]
	# a little cool light that belongs to nobody, so the player never sinks into the dark
	_lamp("self", w.player.pos + Vector2(0, 10), 92.0, 40.0, Color(0.20, 0.24, 0.33) * night, Vector3.ZERO, w)
	# exit signs run on their own cells
	var green := Color(0.20, 0.95, 0.56) * (0.62 * maxf(night, 1.0 - mains if w.mains else 1.0) if w.phase != "dawn" else 0.62 * night)
	# a scene in a dark room would show nothing at all
	var eye := w.eye()
	_lamp("eye", eye if w.flags.has("cut") else Vector2.ZERO, 190.0, 90.0, Color(0.17, 0.21, 0.31) * (night if w.flags.has("cut") else 0.0), Vector3.ZERO, w)
	_lamp("exit", Vector2(736, 146), 104.0, 30.0, green, Vector3.ZERO, w)
	# the machines of the info club: they stutter while they look for a line, then they are simply on
	var net := InfoClub.state(w)
	var shine := 0.0 if not net in ["run", "done"] else (0.55 + 0.45 * flicker(_t, 7.0) if net == "run" else 0.85)
	for i in 3:
		_lamp("net%d" % i, Vector2([2516, 2640, 2736][i], [2196, 2214, 2214][i]), 118.0, 40.0, Color(0.36, 0.86, 1.0).lerp(Color(0.45, 1.0, 0.66), 1.0 if net == "done" else 0.0) * shine, Vector3.ZERO, w)
	# morning sun thrown back up by the floor it lands on
	var early := Color(0.62, 0.42, 0.22) * (0.55 * (1.0 - smoothstep(560.0, 700.0, w.clock)) if w.phase == "dawn" else 0.0)
	_lamp("bounce_a", Vector2(110, 200), 150.0, 60.0, early, Vector3.ZERO, w)
	_lamp("bounce_b", Vector2(256, 200), 150.0, 60.0, early, Vector3.ZERO, w)
	var blink := 1.0 if fposmod(_t, 2.6) < 1.1 else 0.35
	for id: String in w.mates:
		var on := w.phase == "dawn" and not w.campus.in_zone((w.mates[id] as Mate).pos, "base")
		_lamp("phone_" + id, w.anchor("seat_" + id) + Vector2(0, 2), 26.0, 9.0, Color(0.45, 0.78, 1.0) * (0.55 * blink if on else 0.0), Vector3.ZERO, w)
	_lamp("phone_stage", StageSet.LEFT_BEHIND + Vector2(0, 2), 26.0, 9.0, Color(0.45, 0.78, 1.0) * (0.55 * blink if waiting(w) else 0.0), Vector3.ZERO, w)
	var panes := PackedVector3Array([Vector3.ZERO, _pane(w, warm, base) if base or home <= 0.0 else _v(Color(0.86, 0.50, 0.20) * home), _pane(w, warm, clinic), _pane(w, Color.WHITE, false), _pane(w, Color.WHITE, false)])
	for i in range(5, PANE_MAX):
		var on := i < _pane_ids.size() and not w.mains and w.is_set("lit_" + _pane_ids[i])
		panes.append(_v(Color(0.95, 0.96, 0.82) * (0.86 * lerpf(0.3, 1.0, night))) if on else (_pane(w, Color.WHITE, false) if i < _pane_ids.size() else Vector3.ZERO))
	env.panes = panes
	_streaks(w, spots, clinic, base)


static func waiting(w: World) -> bool:
	## The guitarist never came home: at dawn her chair, her phone and a warm bag are still by the microphone.
	if w.phase != "dawn":
		return false
	var cen: Mate = w.mates.cen
	return not w.campus.in_zone(cen.pos, "base") and cen.pos.distance_to(StageSet.LEFT_BEHIND) > 46.0


static func flicker(t: float, salt: float) -> float:
	## Twelve looks a second, never regular, never quite dark.
	var k := floorf(t * 12.0) / 12.0
	return 0.86 + 0.08 * sin(k * 9.1 + salt) + 0.06 * sin(k * 23.7 + salt * 2.3) + 0.05 * sin(k * 3.3 + salt * 0.7)


static func blinks(w: World, car: String) -> bool:
	## Are the lights of this car on right now? The first flash comes with the first blast of the horn.
	var on: Dictionary = w.flags.get("alarms", {})
	return on.has(car) and fposmod((Tune.ALARM_TIME - float(on[car])) * HORN, 1.0) < 0.5


func _blazes(w: World, middle: Vector2) -> void:
	var list := []
	fire_power = 0.0
	if region == 0 and not (w.fires.is_empty() and w.sick.is_empty()):
		var wide := picture.grow(FIRE_REACH)
		for f in w.fires:
			if f.size > 0.02 and wide.has_point(f.pos):
				list.append([f.pos.distance_to(middle) / (0.35 + f.size), f.pos + Vector2(0, 5), smoothstep(0.0, 0.8, f.size) * 0.75 + 0.25 * f.size, f.pos.x])
	for s in w.sick:
		if s.burn > 0.0 and s.delay <= 0.0 and picture.grow(100.0).has_point(s.pos):
			list.append([s.pos.distance_to(middle) * 1.4, s.pos + Vector2(0, 3), 0.40 * minf(1.0, s.burn), float(s.n)])
	if list.size() > 1:
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in FLAMES:
		if i >= list.size():
			_lamp("fire%d" % i, Vector2.ZERO, 1.0, 1.0, Color.BLACK, Vector3.ZERO, w)
			continue
		var k: float = list[i][2]
		var shine := k * lerpf(1.0, flicker(_t, list[i][3]), 0.45 + 0.55 * clampf(Settings.num("flash"), 0.0, 1.0))
		if i == 0:
			fire_at = (list[i][1] as Vector2).round()
			fire_power = k
		_lamp("fire%d" % i, list[i][1], snappedf(90.0 + (FIRE_REACH - 90.0) * k, 5.0), 34.0 + 34.0 * k, Color(1.0, 0.50, 0.17) * (1.75 * shine * lerpf(0.55, 1.0, night)), Vector3(0, 0, 1) if i == 0 else Vector3.ZERO, w, Vector2.ZERO, 1.0, Vector2(12.0 * k, 0))


func _horns(w: World, middle: Vector2) -> void:
	var on: Dictionary = w.flags.get("alarms", {})
	var list := []
	if not on.is_empty() and region == 0:
		for q: Dictionary in campus.data.get("cars", []):
			if on.has(q.id) and picture.grow(170.0).has_point(Vector2(q.x, q.y)):
				list.append([Vector2(q.x, q.y).distance_to(middle), q])
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in BLINKERS:
		if i >= list.size() or not blinks(w, list[i][1].id):
			_lamp("horn%d" % i, Vector2.ZERO, 1.0, 1.0, Color.BLACK, Vector3.ZERO, w)
			continue
		var q: Dictionary = list[i][1]
		_lamp("horn%d" % i, Vector2(q.x, float(q.y) + 5.0), 124.0, 34.0, Color(1.0, 0.50, 0.10) * lerpf(0.75, 1.15, night), Vector3.ZERO, w, Vector2.ZERO, 1.0, Vector2(float(q.bw) * 0.4, 0))


func _someone_home(w: World) -> void:
	## A small lantern burns in the base at night while a companion is up in there, or once the
	## player has shut themselves in. Its windows can be read from the yard: somebody is home.
	var on := false
	var shut := false
	if w.phase == "night":
		for m: Mate in w.mates.values():
			on = on or (m.mode != "hide" and w.campus.in_zone(m.pos, "base"))
		var a: Door = w.doors.base_e
		var b: Door = w.doors.base_s
		shut = w.campus.in_zone(w.player.pos, "base") and not (a.open or a.broken or b.open or b.broken)
	_alone_t = _alone_t + _dt if shut else 0.0
	on = on or _alone_t > 2.0
	_home_t = _home_t + _dt if on else 0.0
	var want := 0.0
	if on:
		want = 1.0
		for s: Array in [[0.05, 0.0], [0.12, 0.8], [0.20, 0.15], [0.30, 0.9], [0.38, 0.45], [0.50, 0.8]]:
			if _home_t < float(s[0]):
				want = s[1]
				break
		if w.is_set("resting"):
			want *= 0.45
	home = want if on and _home_t < 0.6 else move_toward(home, want, _dt * 1.6)
	var amber := Color(1.0, 0.60, 0.25) * (home * (1.0 + 0.03 * sin(_t * 7.0) + 0.02 * sin(_t * 17.0)))
	_lamp("home", StageSet.LANTERN + Vector2(0, 2), 104.0, 34.0, amber * 1.25, Vector3(0, 1, 0), w)
	# what the glass lets out onto the yard, and the open door onto the corridor
	_lamp("home_w", Vector2(88, 276), 34.0, 20.0, amber * 0.40, Vector3.ZERO, w, Vector2.ZERO, 1.0, Vector2(30, 1))
	_lamp("home_e", Vector2(256, 276), 34.0, 20.0, amber * 0.40, Vector3.ZERO, w, Vector2.ZERO, 1.0, Vector2(38, 1))
	var out: float = (w.doors.base_e as Door).slide
	_lamp("home_door", Vector2(349, 188), 58.0, 24.0, amber * (0.45 * out), Vector3.ZERO, w)


func _pane(w: World, lamp: Color, on: bool) -> Vector3:
	if w.mains:
		return _v(Color(1.0, 0.93, 0.74) * (0.9 * mains * smoothstep(0.5, 1.0, dusk)))
	return _v(lamp * 1.05) if on and w.phase == "night" else Vector3.ZERO


func _streaks(w: World, spots: Dictionary, clinic: bool, base: bool) -> void:
	## Lamps mirrored in the wet ground.
	var at := PackedVector4Array()
	var ink := PackedVector3Array()
	var sp := w.speaker()
	if speaker_power > 0.0 and night > 0.5:
		for side: float in [-9.0, 9.0]:
			at.append(Vector4(sp.pos.x + side, sp.pos.y + 4.0, 3.0, 74.0 + 70.0 * level))
			ink.append(_v(glow * (0.35 + 0.75 * level)))
	if clinic:
		for x: float in [1064.0, 1212.0]:
			at.append(Vector4(x, 274.0, 13.0, 66.0))
			ink.append(Vector3(0.52, 0.36, 0.17))
	if base:
		for x: float in [86.0, 254.0]:
			at.append(Vector4(x, 274.0, 13.0, 62.0))
			ink.append(Vector3(0.50, 0.35, 0.17))
	elif home > 0.05:
		for x: float in [86.0, 254.0]:
			at.append(Vector4(x, 274.0, 13.0, 46.0))
			ink.append(Vector3(0.34, 0.20, 0.08) * home)
	env.streaks = at.size()
	while at.size() < 8:
		at.append(Vector4.ZERO)
		ink.append(Vector3.ZERO)
	env.streak = at
	env.streak_color = ink


func _lamp(key: String, at: Vector2, radius: float, core: float, color: Color, channel: Vector3, w: World, beam := Vector2.ZERO, back := 1.0, box := Vector2.ZERO) -> void:
	var l: Lamp = _lamps.get(key)
	var on := maxf(color.r, maxf(color.g, color.b)) > 0.004 and picture.grow_individual(radius + box.x, radius + box.y, radius + box.x, radius + box.y).has_point(at)
	if l == null:
		if not on:
			return
		l = Lamp.new()
		for i in 2:
			l.quads.append(_quad(face if i == 0 else ground, _lamp_mat(i == 1)))
			l.mats.append(l.quads[i].material)
		_lamps[key] = l
	if l.quads[0].visible != on:
		for q in l.quads:
			q.visible = on
	if not on:
		return
	at = at.round()
	var moved := l.at != at or l.radius != radius
	if moved:
		_place(l, at, radius, core, color, channel, box)
		for m in l.mats:
			m.set_shader_parameter("beam", beam)
			m.set_shader_parameter("beam_back", back)
	elif l.color != color:
		l.color = color
		for m in l.mats:
			m.set_shader_parameter("color", Vector3(color.r, color.g, color.b))
	if channel != l.channel:
		l.channel = channel
		for m in l.mats:
			m.set_shader_parameter("channel", channel)
	if moved or l.doors != _door_state:
		l.doors = _door_state
		for m in l.mats:
			_leaves(m, at, radius)


func _leaves(m: ShaderMaterial, at: Vector2, radius: float) -> void:
	## Shut doors stop light. Only the nearest few can matter to one lamp.
	var list := PackedVector4Array()
	var thin := Vector4.ZERO
	for d in _near:
		if d.broken or d.slide > 0.95 or list.size() > 3:
			continue
		if d._mid.distance_to(at) > radius + 24.0:
			continue
		var r := d._rect
		var parts: Array[Rect2] = [r]
		if d._axis == "v":
			parts = [Rect2(r.position, Vector2(r.size.x, r.size.y * (1.0 - d.slide)))]
		elif d.slide > 0.0:
			var half := r.size.x * 0.5 * (1.0 - d.slide)
			parts = [Rect2(r.position, Vector2(half, r.size.y)), Rect2(Vector2(r.end.x - half, r.position.y), Vector2(half, r.size.y))]
		for q in parts:
			if list.size() < 4:
				thin[list.size()] = {"slide": 0.16, "curtain": 0.4}.get(d._kind, 0.0)
				list.append(Vector4(q.position.x, q.position.y, q.size.x, q.size.y))
	m.set_shader_parameter("leaves", list.size())
	if list.size() > 0:
		while list.size() < 4:
			list.append(Vector4.ZERO)
		m.set_shader_parameter("leaf", list)
		m.set_shader_parameter("leaf_pass", thin)
