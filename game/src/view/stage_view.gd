class_name StageView
extends Node
## The world picture. The simulation is drawn into a small viewport where one texel is one
## world pixel; that viewport is then put on the window at a whole-number scale. It scrolls
## in window pixels, so movement is smooth while every texel stays square.
## Reads the world, never writes to it.

const STOREY := 48.0               ## how much lower the ground lies with every flight of stairs, in the picture
const BASE_VIEW := Vector2(640, 360)

var camera_lock := Vector2.INF     ## finite = hold the camera centred there
var dev_overlay := false
var thunder := 0                   ## grows by one with every lightning flash, for the sound to answer

var _art: StageArt
var _light: StageLight
var _set: StageSet
var _cast: StageCast
var _fx: StageFx
var _marks: StageMarks
var _blaze: StageBlaze
var _sport: StageSport
var _eye: StageEye
var _dev: StageDev
var _world: SubViewport
var _out: ColorRect
var _present: ShaderMaterial
var _ground_mat: ShaderMaterial
var _rain: Sprite2D
var _rain_on := -1                 ## the storey the rain was last told about
var _ground: Sprite2D
var _outside: Sprite2D

var _zoom := 2
var _window := Vector2.ZERO
var _texels := Vector2i.ZERO
var _corner := Vector2.ZERO        ## top left texel of the small viewport
var _slip := Vector2.ZERO          ## window pixels it is drawn off by
var _glide := 0.0
var _veil := 0.0                   ## fade through dark
var _veil_hold := 0.0
var _fear := 0.0                   ## how close they are, 0..1: the picture closes in
var _fear_to := 0.0
var _fear_t := 0.0


# --------------------------------------------------------------------------
# Building
# --------------------------------------------------------------------------
func _build() -> void:
	var campus := Campus.shared()
	_art = StageArt.new()
	_world = SubViewport.new()
	_world.name = "World"
	_world.disable_3d = true
	_world.gui_disable_input = true
	_world.transparent_bg = true          # the alpha channel carries the mover mark
	_world.snap_2d_transforms_to_pixel = false     # everything sits on whole texels anyway, and snapping would round away the small offsets that settle who is drawn in front
	_world.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_world)
	_light = StageLight.new(_world, _art, campus)

	_ground_mat = _light.feed(StageSet.material("ground", {"paint": _art.fitted("ground", campus), "arrows": _light.arrows, "arrows_at": Vector2(StageLight.ARROWS.position)}),
		["light_face", "light_floor", "shade", "sun", "sun_late", "sun_mix", "info", "wet", "sun_color", "sun_shadows", "clock", "film", "pool", "rain", "mirror", "panes", "arrow_glow", "streak", "streak_color", "streaks"])
	_ground = _sheet(_ground_mat)
	var layers := {}
	for k: String in ["wet", "flat", "marks", "rings", "stage", "over"]:
		layers[k] = _layer(k)
	(layers.stage as Node2D).y_sort_enabled = true
	_outside = _sheet(StageSet.material("outside", {"paint": _art.fitted("ground", campus)}))
	_rain = _sheet(_light.feed(StageSet.material("rain", {}), ["light_floor", "info", "clock", "rain"]))
	layers.glow = _layer("glow")
	_set = StageSet.new(_art, _light, campus, layers)
	_cast = StageCast.new(_art, _light, _set, layers)
	_fx = StageFx.new(_art, _light, _set, _cast, campus, layers)
	_marks = StageMarks.new(_art, _light, campus, layers.marks)
	_blaze = StageBlaze.new(_art, _light, _set, _fx, _marks, campus, layers)
	_sport = StageSport.new(_light, layers)
	_eye = StageEye.new(campus)
	_dev = StageDev.new()
	_world.add_child(_dev)

	var low := CanvasLayer.new()
	low.layer = -10
	add_child(low)
	_present = StageSet.material("present", {"world": _world.get_texture(), "sheet_a": _art.sheet("char_player"), "sheet_b": _art.sheet("char_cen"),
		"sheet_c": _art.sheet("char_you"), "sheet_d": _art.sheet("char_man"), "sheet_e": _art.sheet("char_yang")})
	_out = ColorRect.new()
	_out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_out.material = _present
	low.add_child(_out)


func _sheet(m: Material) -> Sprite2D:
	## Covers the picture wherever it is.
	var s := Sprite2D.new()
	s.texture = _art.white
	s.centered = false
	s.material = m
	_world.add_child(s)
	return s


func _layer(n: String) -> Node2D:
	var l := Node2D.new()
	l.name = n
	_world.add_child(l)
	return l


# --------------------------------------------------------------------------
# Public
# --------------------------------------------------------------------------
func bind(w: World) -> void:
	if _world == null:
		_build()
	_light.reset(w)
	_set.reset(w)
	_cast.reset()
	_fx.reset()
	_marks.reset()
	_blaze.reset()
	_eye.reset()
	_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_veil = 0.0
	_veil_hold = 0.0
	_fit()
	_follow(w, 0.0, 0.0)


func consume(events: Array[Dictionary], w: World) -> void:
	for e in events:
		if not e.has("pos"):
			continue
		_light.event(e)
		_eye.event(e)
		_marks.event(e, w)
		_cast.event(e, w)
		_fx.event(e, w)
		_blaze.event(e, w)
		match e.e:
			"dawn":
				# the clock jumps and people have moved: let the morning come up out of the dark
				_fx.reset()
				_blaze.reset()
				_veil = 1.0
				_veil_hold = 0.35
			"heard":
				_dev.heard(e)


func frame(w: World, alpha: float, dt: float) -> void:
	_fit()
	_eye.frame(w, alpha, dt, _window / _zoom, camera_lock)
	if _eye.frozen:                # the shutter closes over the last picture
		_world.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_present.set_shader_parameter("dark", maxf(_veil, _eye.dark))
		return
	_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_follow(w, alpha, dt)
	var campus := w.campus
	var here := _eye.region
	var seen := Rect2(_corner, Vector2(_texels)).grow(48.0).intersection(campus.region_rect(here))
	_fx.middle = _eye.at
	_light.aim(_corner, here, Vector2(_texels))
	_light.frame(w, dt, _eye.at, _looks_from(w, alpha))
	_set.frame(w, alpha, dt, seen, here)
	_cast.frame(w, alpha, dt, seen, here)
	_marks.frame(w, dt, seen)
	_fx.frame(w, dt, seen)
	_blaze.frame(w, dt, seen)
	_sport.frame(w, alpha, dt, _eye.at)
	_target(w)
	_cast.ghosts(w, _present, _corner)
	_world.canvas_transform = Transform2D(0.0, -_corner)
	_rain.visible = w.rain > 0.0 and w.phase == "night"
	for s: Sprite2D in [_ground, _rain, _outside]:
		s.position = _corner
		s.scale = Vector2(_texels)
	_beyond(campus, here)
	_sockets(w)
	_grade(w, dt)
	_dev.visible = dev_overlay
	if dev_overlay:
		_dev.show_world(w, seen, dt)
	thunder = _light.bolts


func _looks_from(w: World, alpha: float) -> Vector2:
	var at := w.eye()
	return at if at.is_finite() else w.player._prev.lerp(w.player.pos, alpha) + Vector2(0, -1)


func _beyond(campus: Campus, here: int) -> void:
	## Whatever part of the picture lies outside the storey it is on.
	var r := campus.region_rect(here)
	_outside.visible = not r.encloses(Rect2(_corner, Vector2(_texels)))
	var area := Vector4(r.position.x, r.position.y, r.size.x, r.size.y)
	if _rain_on != here:
		_rain_on = here
		(_rain.material as ShaderMaterial).set_shader_parameter("region", area if here > 0 else Vector4(-1e6, -1e6, 2e6, 2e6))
	if not _outside.visible:
		return
	var m := _outside.material as ShaderMaterial
	m.set_shader_parameter("region", area)
	m.set_shader_parameter("height", 0.0 if here == 0 else (int(campus.regions[here].level) - 1) * STOREY)
	m.set_shader_parameter("below", campus.under(r.position) - r.position)
	var sky: Color = _light.env.open_air
	m.set_shader_parameter("light", StageLight._v(sky + (_light.env.sun_color as Color) * 0.6))
	m.set_shader_parameter("haze", StageLight._v(Color(0.66, 0.72, 0.78).lerp(Color(0.10, 0.15, 0.29), maxf(_light.night, 1.0 - sky.g * 1.55)) + Color(0.3, 0.34, 0.45) * _light.bolt))


func to_screen(p: Vector2) -> Vector2:
	return (p - _corner) * _zoom + _slip


func to_world(p: Vector2) -> Vector2:
	return (p - _slip) / _zoom + _corner


func zoom() -> int:
	return _zoom


# --------------------------------------------------------------------------
# Camera
# --------------------------------------------------------------------------
func _fit() -> void:
	var win := get_window().size if is_inside_tree() else Vector2i(1280, 720)
	if Vector2(win) == _window or win.x < 8 or win.y < 8:
		return
	_window = Vector2(win)
	_zoom = maxi(1, int(minf(_window.x / BASE_VIEW.x, _window.y / BASE_VIEW.y)))
	_texels = Vector2i((_window / _zoom).ceil()) + Vector2i.ONE      # one spare for the slip
	_world.size = _texels
	_light.resize(_texels)
	_out.size = Vector2(_texels * _zoom)
	_present.set_shader_parameter("texels", Vector2(_texels))
	_present.set_shader_parameter("zoom", float(_zoom))


func _follow(w: World, alpha: float, dt: float) -> void:
	var view := _window / _zoom
	if dt == 0.0 and _eye.at == Vector2.ZERO:       # bind() wants a corner before the first frame
		_eye.frame(w, alpha, dt, view, camera_lock)
	var p := w.player
	var at := p._prev.lerp(p.pos, alpha)
	var half := (view * 0.5).floor()
	var moving := p.vel.length() > 1.0
	var corner := _eye.inside(_eye.at + _fx.shift(), view, _eye.region) - half
	_corner = corner.floor()
	_slip = -((corner - _corner) * _zoom).round()
	# the player and what they push keep to window pixels while the ground slides under them
	_glide = move_toward(_glide, 1.0 if moving and _eye.home and not w.is_set("resting") else 0.0, dt * 9.0)
	var spot := at.round() + (at - at.round()) * _glide
	var want := ((spot - corner) * _zoom).round()
	var have := (at.round() - _corner) * _zoom + _slip
	_present.set_shader_parameter("mover", want - have if _glide > 0.0 else Vector2.ZERO)


# --------------------------------------------------------------------------
# Small things that need more than one part
# --------------------------------------------------------------------------
func _target(w: World) -> void:
	var p := w.player
	var id := ""
	if _eye.home and p.grab == "" and p.busy == "" and p.brace == "" and p.hp > 0 and not w.is_set("resting"):
		id = Act.focus_info(w).get("id", "")
	var a: StageCast.Actor = _cast.actors.get(id)
	_set.outline(id, a.node if a != null else null)


func _sockets(w: World) -> void:
	## Both places the speaker can go light up while it is being pushed in the afternoon.
	var list := PackedVector4Array([Vector4.ZERO, Vector4.ZERO])
	if w.phase == "day" and w.player.grab == "speaker":
		var i := 0
		for k: String in ["socket_a", "socket_b"]:
			var at := w.anchor(k)
			var close := 1.0 - smoothstep(16.0, 60.0, at.distance_to(w.speaker().pos))
			list[i] = Vector4(at.x, at.y, 0.62 + 0.38 * close + 0.22 * sin(_light.env.clock * (4.0 + 5.0 * close)), 0.0)
			i += 1
	_ground_mat.set_shader_parameter("socket", list)


func _grade(w: World, dt: float) -> void:
	var goal := 0.0
	if w.is_set("resting"):
		goal = lerpf(0.30, 1.0, smoothstep(0.86, 0.95, w.rain))
	elif w.player.hp <= 0:
		goal = 0.35
	if _veil_hold > 0.0:
		_veil_hold -= dt
	else:
		_veil = move_toward(_veil, goal, dt * (0.75 if _veil > goal else 0.9))
	var g: Dictionary = _light.env.grade
	_present.set_shader_parameter("tint", StageLight._v(g.tint))
	_present.set_shader_parameter("lift", StageLight._v(g.lift))
	_present.set_shader_parameter("contrast", g.contrast)
	_present.set_shader_parameter("colorful", g.colorful)
	_fear_t -= dt
	if _fear_t <= 0.0:
		_fear_t = 0.2
		_fear_to = Dread.fear(w)
	_fear = move_toward(_fear, _fear_to, dt * (0.9 if _fear_to > _fear else 0.35))
	_present.set_shader_parameter("vignette", g.vignette + 0.30 * _fear)      # it closes in when they are near
	_present.set_shader_parameter("dark", maxf(_veil, _eye.dark))
	_present.set_shader_parameter("far", _eye.far * lerpf(1.0, 0.45, _light.night))
	_present.set_shader_parameter("hurt", _fx.hurt * 0.8)
	_present.set_shader_parameter("flash", Vector3(0.05, 0.06, 0.09) * _light.bolt)
	_out.position = _slip
