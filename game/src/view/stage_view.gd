class_name StageView
extends Node
## The world picture. The simulation is drawn into a small viewport where one texel is one
## world pixel; that viewport is then put on the window at a whole-number scale. It scrolls
## in window pixels, so movement is smooth while every texel stays square.
## Reads the world, never writes to it.

const MAP := Vector2(1408, 800)
const INK := Color("#120f1a")
const BASE_VIEW := Vector2(640, 360)

var camera_lock := Vector2.INF     ## finite = hold the camera centred there
var dev_overlay := false
var thunder := 0                   ## grows by one with every lightning flash, for the sound to answer

var _art: StageArt
var _light: StageLight
var _set: StageSet
var _cast: StageCast
var _fx: StageFx
var _dev: StageDev
var _world: SubViewport
var _out: ColorRect
var _present: ShaderMaterial
var _ground_mat: ShaderMaterial
var _rain: Sprite2D

var _zoom := 2
var _window := Vector2.ZERO
var _texels := Vector2i.ZERO
var _cam := Vector2.ZERO           ## what the picture is centred on
var _ahead := Vector2.ZERO
var _corner := Vector2.ZERO        ## top left texel of the small viewport
var _slip := Vector2.ZERO          ## window pixels it is drawn off by
var _glide := 0.0
var _snap := true
var _veil := 0.0                   ## fade through dark
var _veil_hold := 0.0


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

	var back := Sprite2D.new()
	back.texture = _art.white
	back.centered = false
	back.position = Vector2(-3000, -3000)
	back.scale = Vector2(8000, 8000)
	back.modulate = INK
	_world.add_child(back)
	_ground_mat = _light.feed(StageSet.material("ground", {}), ["light_face", "light_floor", "shade", "sun", "info", "wet", "sun_color", "sun_shadows", "clock", "film",
		"pool", "rain", "mirror", "panes", "arrow_glow", "streak", "streak_color", "streaks"])
	var ground := Sprite2D.new()
	ground.texture = _art.sheet("ground")
	ground.centered = false
	ground.material = _ground_mat
	_world.add_child(ground)
	var layers := {}
	for k: String in ["wet", "flat", "rings", "stage", "over"]:
		layers[k] = _layer(k)
	(layers.stage as Node2D).y_sort_enabled = true
	_rain = Sprite2D.new()
	_rain.texture = _art.white
	_rain.centered = false
	_rain.material = _light.feed(StageSet.material("rain", {}), ["light_floor", "info", "clock", "rain"])
	_world.add_child(_rain)
	layers.glow = _layer("glow")
	_set = StageSet.new(_art, _light, campus, layers)
	_cast = StageCast.new(_art, _light, _set, layers)
	_fx = StageFx.new(_art, _light, _set, _cast, campus, layers)
	_dev = StageDev.new()
	_world.add_child(_dev)

	var low := CanvasLayer.new()
	low.layer = -10
	add_child(low)
	_present = StageSet.material("present", {"world": _world.get_texture(), "sheet_a": _art.sheet("char_player"), "sheet_b": _art.sheet("char_cen"),
		"sheet_c": _art.sheet("char_you"), "sheet_d": _art.sheet("char_man")})
	_out = ColorRect.new()
	_out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_out.material = _present
	low.add_child(_out)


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
	_veil = 0.0
	_veil_hold = 0.0
	_ahead = Vector2.ZERO
	_snap = true
	_fit()
	_follow(w, 0.0, 0.0)


func consume(events: Array[Dictionary], w: World) -> void:
	for e in events:
		if not e.has("pos"):
			continue
		_light.event(e)
		_cast.event(e, w)
		_fx.event(e, w)
		match e.e:
			"dawn":
				# the clock jumps and people have moved: let the morning come up out of the dark
				_fx.reset()
				_veil = 1.0
				_veil_hold = 0.35
			"heard":
				_dev.heard(e)


func frame(w: World, alpha: float, dt: float) -> void:
	_fit()
	_follow(w, alpha, dt)
	var seen := Rect2(_corner, Vector2(_texels)).grow(48.0)
	_fx.middle = _cam
	_light.frame(w, dt, _cam)
	_set.frame(w, alpha, dt, seen)
	_cast.frame(w, alpha, dt, seen)
	_fx.frame(w, dt, seen)
	_target(w)
	_cast.ghosts(w, _present, _corner)
	_light.aim(_corner)
	_world.canvas_transform = Transform2D(0.0, -_corner)
	_rain.visible = w.rain > 0.0 and w.phase == "night"
	_rain.position = _corner
	_rain.scale = Vector2(_texels)
	_sockets(w)
	_grade(w, dt)
	_dev.visible = dev_overlay
	if dev_overlay:
		_dev.show_world(w, seen, dt)
	thunder = _light.bolts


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
	var p := w.player
	var at := p._prev.lerp(p.pos, alpha)
	var view := _window / _zoom
	var half := (view * 0.5).floor()
	var moving := p.vel.length() > 1.0
	if camera_lock.is_finite():
		_cam = _inside(camera_lock.round(), view, half)
	else:
		_ahead = _ahead.lerp(p.vel * 0.30 if moving else Vector2.ZERO, 1.0 - exp(-dt * 2.4))
		if not moving and _ahead.length() < 0.6:
			_ahead = Vector2.ZERO
		var goal := at + Vector2(0, -14) + _ahead
		if not moving and _ahead == Vector2.ZERO:
			goal = goal.round()          # come to rest on whole texels
		goal = _inside(goal, view, half)
		if _snap:
			_cam = goal.round()
		else:
			_cam = _cam.lerp(goal, 1.0 - exp(-dt * 8.5))
			if _cam.distance_to(goal) < 0.4 and not moving:
				_cam = _cam.move_toward(goal, dt * 5.0)
	_snap = false
	var corner := _cam - half + _fx.shift()
	_corner = corner.floor()
	_slip = -((corner - _corner) * _zoom).round()
	# the player and what they push keep to window pixels while the ground slides under them
	_glide = move_toward(_glide, 1.0 if moving and not w.is_set("resting") else 0.0, dt * 9.0)
	var spot := at.round() + (at - at.round()) * _glide
	var want := ((spot - corner) * _zoom).round()
	var have := (at.round() - _corner) * _zoom + _slip
	_present.set_shader_parameter("mover", want - have if _glide > 0.0 else Vector2.ZERO)


static func _inside(p: Vector2, view: Vector2, half: Vector2) -> Vector2:
	for i in 2:
		if view[i] >= MAP[i]:
			p[i] = MAP[i] * 0.5
		else:
			p[i] = clampf(p[i], half[i], MAP[i] - (view[i] - half[i]))
	return p


# --------------------------------------------------------------------------
# Small things that need more than one part
# --------------------------------------------------------------------------
func _target(w: World) -> void:
	var p := w.player
	var id := ""
	if p.grab == "" and p.busy == "" and p.brace == "" and p.hp > 0 and not w.is_set("resting"):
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
	_present.set_shader_parameter("vignette", g.vignette)
	_present.set_shader_parameter("dark", _veil)
	_present.set_shader_parameter("hurt", _fx.hurt * 0.8)
	_present.set_shader_parameter("flash", Vector3(0.05, 0.06, 0.09) * _light.bolt)
	_out.position = _slip
