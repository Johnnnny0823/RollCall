class_name StageLight
extends RefCounted
## All light on the stage. Two light pictures as large as the view are painted every frame:
## `face` for whatever turns toward the camera (people, props, wall faces) and `ground` for
## the floor, which also carries the shadows people throw. Shaders multiply the art by them.
## The building's own lamps are painted once into a full map picture and only dimmed after that.

const EXTRA := 48                 ## the light pictures reach this far below the view, for feet that are off screen
const MAP := Vector2(1408, 800)

## Afternoon by the clock: [minute, sky, sun, indoors, how lit the lamps look]
const DAY := [
	[966.0, Color(0.62, 0.62, 0.78), Color(0.48, 0.42, 0.20), Color(0.46, 0.45, 0.54), 0.42],
	[1022.0, Color(0.58, 0.56, 0.74), Color(0.54, 0.40, 0.15), Color(0.42, 0.40, 0.50), 0.55],
	[1066.0, Color(0.47, 0.43, 0.63), Color(0.56, 0.30, 0.08), Color(0.33, 0.31, 0.44), 0.85],
	[1080.0, Color(0.36, 0.35, 0.57), Color(0.32, 0.13, 0.04), Color(0.24, 0.23, 0.38), 1.0],
]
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
const PANES := {"base": 1, "clinic": 2, "booth": 3, "coop": 4}


class Lamp:
	var quads: Array[Sprite2D] = []
	var mats: Array[ShaderMaterial] = []
	var at := Vector2.INF
	var radius := 0.0
	var color := Color.BLACK
	var channel := Vector3.ZERO
	var doors := -1           ## which state of the doors its rays were cut for


var art: StageArt
var campus: Campus
var face: SubViewport
var ground: SubViewport
var shade: SubViewport
var walls: ImageTexture
var info: ImageTexture
var depth: ImageTexture
var wet: ImageTexture
var suns := {}
var env := {}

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

var home := 0.0                   ## the lantern that says somebody is in the base classroom

var _feeds: Array = []
var _sent := {}                   ## uniforms as last handed out
var _fresh := true                ## somebody new is listening: hand out everything once
var _home_t := 0.0
var _alone_t := 0.0
var _door_state := 0
var _door_sum := -1.0
var _lamps := {}
var _bake: Array[SubViewport] = []
var _baked: Array[Lamp] = []
var _rebake := true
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
	_grids()
	for k: String in ["sun_day", "sun_dawn"]:
		suns[k] = art.sheet(k)
	face = _view(host, "Face")
	ground = _view(host, "Ground")
	shade = _view(ground, "Shade")
	shade.transparent_bg = true
	shade.snap_2d_transforms_to_pixel = false
	for i in 2:
		var b := _view(host, "Lamps%d" % i)
		b.size = Vector2i(MAP)
		b.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_bake.append(b)
	for row: Array in MAINS:
		var l := Lamp.new()
		for i in 2:
			l.quads.append(_quad(_bake[i], _lamp_mat(i == 1)))
			l.mats.append(l.quads[i].material)
		_place(l, Vector2(row[1], row[2]), row[5], row[6], (row[7] as Color) * float(row[8]), Vector3.ZERO, Vector2(row[3], row[4]))
		_baked.append(l)
	for v: SubViewport in [face, ground]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/sky.gdshader")
		m.set_shader_parameter("info", info)
		m.set_shader_parameter("depth_map", depth)
		_sky_mats.append(m)
		_sky_quads.append(_quad(v, m))
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/stamp.gdshader")
		s.set_shader_parameter("baked", _bake[0 if v == face else 1].get_texture())
		_sky_mats.append(s)
		var q := _quad(v, s)
		q.scale = MAP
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


func aim(corner: Vector2) -> void:
	for v: SubViewport in [face, ground, shade]:
		v.canvas_transform = Transform2D(0.0, -corner)
	for q in _sky_quads:
		q.position = corner
		q.scale = Vector2(face.size)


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
	var wall := Image.create(w, h, false, Image.FORMAT_R8)
	var tag := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var glass := _windows()
	for y in h:
		for x in w:
			var c := campus.cells[y * w + x]
			var up := campus.cells[(y - 1) * w + x] if y > 0 else Campus.VOID
			var is_face := c == Campus.FACE or (c == Campus.GLASS and up == Campus.GLASS and x != 21)
			var is_cap := c == Campus.WALL or c == Campus.VOID or (c == Campus.GLASS and not is_face)
			var solid := 0.0
			match c:
				Campus.WALL, Campus.FACE, Campus.TALL, Campus.VOID:
					solid = 1.0
				Campus.GLASS:
					solid = 0.3
			wall.set_pixel(x, y, Color(solid, 0, 0))
			var down := 0
			if is_face:
				while y + down < h and (campus.cells[(y + down) * w + x] == Campus.FACE or (campus.cells[(y + down) * w + x] == Campus.GLASS and x != 21)):
					down += 1
			var roof := 1.0 if campus.roof[y * w + x] else 0.0
			if is_cap:
				roof *= 0.5
			tag.set_pixel(x, y, Color8(1 if is_face else (2 if is_cap else 0), down, glass.get(Vector2i(x, y), 0), int(roof * 255.0)))
	walls = ImageTexture.create_from_image(wall)
	info = ImageTexture.create_from_image(tag)
	depth = ImageTexture.create_from_image(_daylight())
	wet = ImageTexture.create_from_image(_wet())


func _windows() -> Dictionary:
	## Which room is behind each pane, so panes glow when that room is lit.
	var out := {}
	for y in campus.h:
		for x in campus.w:
			if campus.cells[y * campus.w + x] != Campus.GLASS:
				continue
			var room := ""
			for up in range(1, 6):
				var z := campus.zone_id(Vector2(x + 0.5, y - up + 0.5) * 16.0)
				if z in PANES and campus.cells[maxi(0, y - up) * campus.w + x] == Campus.FREE:
					room = z
					break
			if x == 21:
				room = "base"
			out[Vector2i(x, y)] = PANES.get(room, 0)
	return out


func _daylight() -> Image:
	## Walks inward from the open air; windows let half through, shut rooms end up dim.
	var w := campus.w
	var h := campus.h
	var cost := PackedFloat32Array()
	cost.resize(w * h)
	cost.fill(1e9)
	var ring: Array[int] = []
	for i in w * h:
		var c := campus.cells[i]
		if not campus.roof[i] and c != Campus.WALL and c != Campus.FACE and c != Campus.VOID and c != Campus.GLASS:
			cost[i] = 0.0
			ring.append(i)
	while not ring.is_empty():
		var next: Array[int] = []
		for i in ring:
			var x := i % w
			for j: int in [i - w, i + w, i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1]:
				if j < 0 or j >= w * h:
					continue
				var c := campus.cells[j]
				if c == Campus.WALL or c == Campus.FACE or c == Campus.VOID:
					continue
				var d := cost[i] + (1.3 if c == Campus.GLASS else 1.0)
				if d < cost[j]:
					cost[j] = d
					next.append(j)
		ring = next
	var im := Image.create(w, h, false, Image.FORMAT_R8)
	for y in h:
		for x in w:
			var d := cost[y * w + x]
			if d > 1e8:     # a wall: borrow from beside it so the edge of a room does not darken twice
				for q: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 2), Vector2i(0, 3)]:
					var xx := x + q.x
					var yy := y + q.y
					if xx >= 0 and yy >= 0 and xx < w and yy < h:
						d = minf(d, cost[yy * w + xx])
			im.set_pixel(x, y, Color(exp(-d / 5.0), 0, 0))
	return im


func _wet() -> Image:
	## Red: where water stands. Green: the paint of the evacuation arrows, which glows.
	var im := art.sheet("wet").get_image()
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_R8)        # by way of one channel, so green starts out empty
	im.convert(Image.FORMAT_RG8)
	var pic := art.sheet("ground").get_image()
	if pic.is_compressed():
		pic.decompress()
	for t: Vector2 in [Vector2(31.4, 36.6), Vector2(31.4, 31.4), Vector2(33.4, 26.6), Vector2(50.6, 36.6), Vector2(50.6, 31.4), Vector2(48.6, 26.6),
			Vector2(41, 25.4), Vector2(41, 21.2), Vector2(41, 15.9)]:
		var mid := Vector2i(t * 16.0)
		for y in range(mid.y - 14, mid.y + 15):
			for x in range(mid.x - 16, mid.x + 17):
				var c := pic.get_pixel(x, y)
				var paint := 0.0
				if absf(c.r - 0.933) + absf(c.g - 0.953) + absf(c.b - 0.925) < 0.12:
					paint = 1.0
				elif c.g > 0.36 and c.g < 0.58 and c.g - c.r > 0.24 and c.g - c.b > 0.04:
					paint = 0.5
				im.set_pixel(x, y, Color(im.get_pixel(x, y).r, paint, 0))
	_wet_map = im
	_dawn_map = art.sheet("sun_dawn").get_image()
	if _dawn_map.is_compressed():
		_dawn_map.decompress()
	return im


func steaming(p: Vector2) -> bool:
	## Wet ground the morning sun has reached.
	if p.x < 0.0 or p.y < 0.0 or p.x >= MAP.x or p.y >= MAP.y:
		return false
	return _wet_map.get_pixelv(Vector2i(p)).r > 0.30 and _dawn_map.get_pixelv(Vector2i(p)).r > 0.6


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
	_door_sum = -1.0
	_rebake = true


func event(e: Dictionary) -> void:
	match e.e:
		"flicker":
			_flick = 0.0
		"blackout":
			_flick = -1.0
			_shock = 0.0
		"door", "door_shut", "door_broken":
			_rebake = true


func frame(w: World, dt: float, middle: Vector2) -> void:
	_t += dt
	_dt = dt
	_shock += dt
	var sum := 0.0
	for d: Door in w.doors.values():
		sum = sum * 3.0 + d.slide + (2.0 if d.broken else 0.0)
	if sum != _door_sum:
		_door_sum = sum
		_door_state += 1
	_mood(w, dt)
	_speaker(w, dt)
	_rooms(w, middle)
	if _rebake and w.mains:
		_rebake = false
		for l in _baked:
			for m in l.mats:
				_leaves(m, w, l.at, l.radius)
		for b in _bake:
			b.render_target_update_mode = SubViewport.UPDATE_ONCE
	for d: Door in w.doors.values():
		if w.mains and d.slide > 0.0 and d.slide < 1.0:
			_rebake = true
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
	var grade := {"tint": Color(1.02, 1.0, 0.97), "lift": Color(0, 0, 0), "contrast": 0.12, "colorful": 1.06, "vignette": 0.14}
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
			grade = {"tint": Color(1.01, 1.0, 0.99), "lift": Color(0.012, 0.012, 0.02), "contrast": 0.08, "colorful": 1.05, "vignette": 0.12}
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
			grade = {"tint": Color(0.98, 1.0, 1.05), "lift": Color(0.006, 0.010, 0.030), "contrast": 0.36, "colorful": 1.08, "vignette": 0.28}
			_storm(w, dt)
			sky += Color(0.55, 0.64, 0.92) * bolt
			inside += Color(0.10, 0.12, 0.18) * bolt
			sun = Color(0.42, 0.48, 0.62) * bolt
			water += Color(0.35, 0.40, 0.50) * bolt
	if w.phase != "night":
		bolt = 0.0
	_power(w, dt)
	_stamp = Color(1, 1, 1) * (dusk * mains)
	env.open_air = sky
	env.indoors = inside
	env.sun_color = sun
	env.sun_dir = dir
	env.sun = suns[mask]
	env.sun_shadows = 1.0 if w.phase != "night" else 0.0
	env.film = film
	env.pool = pool
	env.rain = w.rain if w.phase == "night" else 0.0
	env.mirror = water
	env.water = Color(0.56, 0.66, 0.86) if w.phase == "night" else Color(0.72, 0.78, 0.88)
	env.clock = _t
	env.eyes = 0.62 * night
	env.rim = 1.0 if w.phase == "night" else 0.0
	env.arrow_glow = 0.0 if w.phase != "night" else 0.56 + 0.04 * sin(_t * 1.7)
	env.grade = grade
	env.light_face = face.get_texture()
	env.light_floor = ground.get_texture()
	env.shade = shade.get_texture()
	env.info = info
	env.wet = wet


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
	if w.rain > 0.5:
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
	var warm := Color(1.0, 0.72, 0.38)
	var spots := {"clinic": w.anchor("clinic_lamp") + Vector2(2, 2), "base": w.anchor("base_lamp") + Vector2(2, 2)}
	var day := 1.0 if w.phase == "night" else 0.4
	_lamp("clinic", spots.clinic, 210.0, 62.0, warm * (1.5 * quiver * day if clinic else 0.0), Vector3(0, 1, 0), w)
	_lamp("base", spots.base, 230.0, 66.0, warm * (1.45 * quiver * day if base else 0.0), Vector3(0, 1, 0), w)
	_lamp("cook", w.anchor("cooker") + Vector2(0, 3), 44.0, 14.0, Color(1.0, 0.42, 0.18) * (0.7 if w.is_set("cooking") else 0.0), Vector3.ZERO, w)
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
	var green := Color(0.20, 0.95, 0.56) * (0.62 * maxf(night, 1.0 - mains if w.mains else 1.0) if w.phase != "dawn" else 0.0)
	_lamp("exit", Vector2(736, 146), 104.0, 30.0, green, Vector3.ZERO, w)
	# morning sun thrown back up by the floor it lands on
	var early := Color(0.62, 0.42, 0.22) * (0.55 if w.phase == "dawn" else 0.0)
	_lamp("bounce_a", Vector2(110, 200), 150.0, 60.0, early, Vector3.ZERO, w)
	_lamp("bounce_b", Vector2(256, 200), 150.0, 60.0, early, Vector3.ZERO, w)
	var blink := 1.0 if fposmod(_t, 2.6) < 1.1 else 0.35
	for id: String in w.mates:
		var on := w.phase == "dawn" and not w.campus.in_zone((w.mates[id] as Mate).pos, "base")
		_lamp("phone_" + id, w.anchor("seat_" + id) + Vector2(0, 2), 26.0, 9.0, Color(0.45, 0.78, 1.0) * (0.55 * blink if on else 0.0), Vector3.ZERO, w)
	_lamp("phone_stage", StageSet.LEFT_BEHIND + Vector2(0, 2), 26.0, 9.0, Color(0.45, 0.78, 1.0) * (0.55 * blink if waiting(w) else 0.0), Vector3.ZERO, w)
	env.panes = PackedVector3Array([Vector3.ZERO, _pane(w, warm, base) if base or home <= 0.0 else _v(Color(0.86, 0.50, 0.20) * home), _pane(w, warm, clinic), _pane(w, Color.WHITE, false), _pane(w, Color.WHITE, false)])
	_streaks(w, spots, clinic, base)


static func waiting(w: World) -> bool:
	## The guitarist never came home: at dawn her chair, her phone and a warm bag are still by the microphone.
	if w.phase != "dawn":
		return false
	var cen: Mate = w.mates.cen
	return not w.campus.in_zone(cen.pos, "base") and cen.pos.distance_to(StageSet.LEFT_BEHIND) > 46.0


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
	var on := maxf(color.r, maxf(color.g, color.b)) > 0.004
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
			_leaves(m, w, at, radius)


func _leaves(m: ShaderMaterial, w: World, at: Vector2, radius: float) -> void:
	## Shut doors stop light. Only the nearest few can matter to one lamp.
	var list := PackedVector4Array()
	var thin := Vector4.ZERO
	for d: Door in w.doors.values():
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
				thin[list.size()] = 0.16 if d._kind == "slide" else 0.0
				list.append(Vector4(q.position.x, q.position.y, q.size.x, q.size.y))
	m.set_shader_parameter("leaves", list.size())
	if list.size() > 0:
		while list.size() < 4:
			list.append(Vector4.ZERO)
		m.set_shader_parameter("leaf", list)
		m.set_shader_parameter("leaf_pass", thin)
