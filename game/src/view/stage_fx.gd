class_name StageFx
extends RefCounted
## Short-lived things: dust, splashes, splinters, sparks, sound rings, marks over heads,
## music notes, steam, leaves, and the shaking of the camera. All of it comes from pools,
## so nothing is created while the game runs and nothing survives a new world.

const LIT := 170
const GLOW := 130
const RINGS := 22
const FELT := ["crash", "hurt", "down", "flicker", "blackout", "swing", "swing_miss", "swing_hit"]        ## these always count, wherever the picture is
const EAR := 120.0                ## px beyond the picture where things still raise dust
const PAPER := Color(0.98, 0.94, 0.82)
const ALARM := Color(1.0, 0.42, 0.26)
const PADDING := Color(0.50, 0.64, 0.92)      ## what flies off a vest or a sleeve
const IRON := Color(0.72, 0.76, 0.84)
const DUST := {"t": Color(0.90, 0.84, 0.74), "y": Color(0.92, 0.86, 0.72), "c": Color(0.78, 0.74, 0.76), "b": Color(0.80, 0.77, 0.80), "r": Color(0.90, 0.56, 0.46),
	"g": Color(0.66, 0.70, 0.46), "w": Color(0.80, 0.66, 0.50), "k": Color(0.92, 0.84, 0.66), "W": Color(0.80, 0.66, 0.50), "m": Color(0.66, 0.50, 0.38), "Y": Color(0.66, 0.50, 0.38), "z": Color(0.80, 0.90, 0.92), "n": Color(0.86, 0.94, 0.90), "p": Color(0.86, 0.90, 0.92), "e": Color(0.80, 0.76, 0.72), "d": Color(0.86, 0.80, 0.74)}


class Bit:
	var node: Sprite2D
	var on := false
	var glow := false
	var at := Vector2.ZERO        ## point on the ground below it
	var z := 0.0
	var vel := Vector2.ZERO
	var up := 0.0
	var fall := 0.0
	var drag := 0.0
	var t := 0.0
	var life := 1.0
	var rect := Rect2()
	var pivot := Vector2.ZERO
	var cells := 1
	var bounce := 0.0
	var sway := 0.0
	var alpha := 1.0
	var fade := 0.35
	var spin := 0.0
	var who: StageCast.Actor = null
	var pop := 0.0


class Ring:
	var node: Sprite2D
	var t := 0.0
	var life := 0.0
	var size := 0.0
	var alpha := 1.0


var trauma := 0.0
var hurt := 0.0                   ## red edges after a hit
var middle := Vector2.ZERO        ## centre of the picture

var _art: StageArt
var _light: StageLight
var _set: StageSet
var _cast: StageCast
var _campus: Campus
var _lit: Array[Bit] = []
var _glow: Array[Bit] = []
var _rings: Array[Ring] = []
var _next_lit := 0
var _next_glow := 0
var _next_ring := 0
var _ring_mats: Array[ShaderMaterial] = []
var _swoosh: Array[ImageTexture] = []
var _slash: Array[ImageTexture] = []
var _thrust: ImageTexture
var _moths: Array[Sprite2D] = []
var _t := 0.0
var _quota := 0
var _timers := {}
var _seen := Rect2()
var _rng := RandomNumberGenerator.new()


func _init(a: StageArt, l: StageLight, s: StageSet, c: StageCast, campus: Campus, layers: Dictionary) -> void:
	_art = a
	_light = l
	_set = s
	_cast = c
	_campus = campus
	var mat := l.feed(StageSet.material("fx", {}), ["light_floor", "sun_color"])
	for i in LIT:
		_lit.append(_bit(layers.stage, mat, false))
	for i in GLOW:
		_glow.append(_bit(layers.glow, null, true))
	for i in 3:
		_ring_mats.append(StageSet.material("ring", {"style": i}))
	for i in RINGS:
		var r := Ring.new()
		r.node = Sprite2D.new()
		r.node.texture = a.white
		r.node.visible = false
		(layers.rings as Node2D).add_child(r.node)
		_rings.append(r)
	for i in 3:
		_swoosh.append(_crescent(i))
		_slash.append(_arc(i))
	_thrust = _streak()
	for i in 6:
		var m := Sprite2D.new()
		m.visible = false
		m.material = mat
		(layers.glow as Node2D).add_child(m)
		_moths.append(m)


func _bit(parent: Node, m: Material, glow: bool) -> Bit:
	var b := Bit.new()
	b.glow = glow
	b.node = Sprite2D.new()
	b.node.visible = false
	b.node.material = m
	parent.add_child(b.node)
	return b


static func _crescent(k: int) -> ImageTexture:
	## The sweep of a two-handed push, opening to the right.
	var im := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	var r1 := 13.0 + k * 3.0
	var thick := [5.0, 4.0, 2.0][k] as float
	for y in 40:
		for x in 40:
			var d := Vector2(x - 19.5, y - 19.5)
			var a := absf(d.angle())
			if a < 0.95 and d.length() < r1 and d.length() > r1 - thick * cos(a * 1.5):
				im.set_pixel(x, y, Color(1.0, 0.97, 0.86, 0.9 if a < 0.6 else 0.55))
	return ImageTexture.create_from_image(im)


static func _arc(k: int) -> ImageTexture:
	## The way of a swung stick, opening to the right: thin where it started, at the bottom,
	## and brightest at the top, where it has just been.
	var im := Image.create(84, 84, false, Image.FORMAT_RGBA8)
	var r := 35.0 - k * 1.5
	for y in 84:
		for x in 84:
			var d := Vector2(x - 41.5, y - 41.5)
			var along := (1.45 - d.angle()) / 2.65            # 0 at the bottom end .. 1 at the top end
			if along < 0.0 or along > 1.0 or d.length() > r or d.length() < r - 5.5 * along * (1.0 - 0.28 * k):
				continue
			im.set_pixel(x, y, Color(1.0, 0.97, 0.86, 0.20 + 0.60 * floorf(along * 4.0) / 4.0))
	return ImageTexture.create_from_image(im)


static func _streak() -> ImageTexture:
	var im := Image.create(34, 5, false, Image.FORMAT_RGBA8)
	for y in 5:
		for x in 34:
			if absf(y - 2.0) <= 2.4 * x / 34.0:
				im.set_pixel(x, y, Color(1.0, 0.97, 0.86, 0.20 + 0.60 * floorf(x / 8.5) / 4.0))
	return ImageTexture.create_from_image(im)


func reset() -> void:
	for b in _lit + _glow:
		b.on = false
		b.node.visible = false
		b.who = null
	for r in _rings:
		r.life = 0.0
		r.node.visible = false
	for m in _moths:
		m.visible = false
	trauma = 0.0
	hurt = 0.0
	_timers.clear()


# --------------------------------------------------------------------------
# Making things
# --------------------------------------------------------------------------
func _take(glow: bool, n: String, at: Vector2, cells := 1) -> Bit:
	var pool := _glow if glow else _lit
	var b: Bit
	if glow:
		b = pool[_next_glow]
		_next_glow = (_next_glow + 1) % pool.size()
	else:
		b = pool[_next_lit]
		_next_lit = (_next_lit + 1) % pool.size()
	b.on = true
	b.at = at
	b.z = 0.0
	b.vel = Vector2.ZERO
	b.up = 0.0
	b.fall = 0.0
	b.drag = 0.0
	b.t = 0.0
	b.life = 0.5
	b.cells = cells
	b.bounce = 0.0
	b.sway = 0.0
	b.alpha = 1.0
	b.fade = 0.35
	b.spin = 0.0
	b.who = null
	b.pop = 0.0
	var s := b.node
	_art.dress(s, n)
	b.rect = s.region_rect
	b.pivot = -s.offset
	if cells > 1:
		b.rect.size.x /= cells
		s.region_rect = b.rect
	s.rotation = 0.0
	s.scale = Vector2.ONE
	s.flip_h = false
	s.flip_v = false
	s.modulate = Color.WHITE
	return b


func dust(at: Vector2, n: int, size := 1.0, speed := 14.0, wait := 0.0) -> void:
	var c: Color = DUST.get(_campus.ground(at), Color(0.85, 0.82, 0.78))
	for i in n:
		var b := _take(false, "fx_dust", at + Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-1.5, 1.5)), 6)
		b.vel = Vector2.from_angle(_rng.randf() * TAU) * Vector2(speed, speed * 0.6) * _rng.randf_range(0.3, 1.0)
		b.up = _rng.randf_range(2.0, 9.0)
		b.drag = 3.0
		b.life = _rng.randf_range(0.34, 0.55)
		b.alpha = 0.62 * size
		b.t = -wait
		b.node.modulate = c
		b.node.flip_h = _rng.randf() < 0.5


func splash(at: Vector2, big := false) -> void:
	var b := _take(false, "fx_splash", at, 4)
	b.life = 0.26
	b.alpha = 0.95
	b.node.modulate = Color(1.5, 1.7, 2.0)
	if big:
		for i in 3:
			var d := _take(false, "drop0", at)
			d.vel = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(16.0, 34.0)
			d.up = _rng.randf_range(34.0, 62.0)
			d.fall = 260.0
			d.life = 0.42
			d.node.modulate = Color(1.4, 1.6, 1.9)


func chips(kind: String, at: Vector2, n: int, dir := Vector2.ZERO, force := 60.0, tint := Color.WHITE) -> void:
	## splinter, glass, confetti, leaf: solid bits that fly, fall and lie still for a while
	for i in n:
		var b := _take(false, "%s%d" % [kind, _rng.randi() % 4], at + Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-2, 2)))
		b.z = _rng.randf_range(6.0, 26.0)
		b.vel = (dir + Vector2.from_angle(_rng.randf() * TAU) * 0.8) * force * _rng.randf_range(0.25, 1.0)
		b.up = _rng.randf_range(10.0, 90.0)
		b.fall = 330.0
		b.drag = 1.4
		b.bounce = 0.36
		b.spin = _rng.randf_range(-14.0, 14.0)
		b.life = _rng.randf_range(1.1, 2.4)
		b.fade = 0.2
		b.node.modulate = tint


func sparks(at: Vector2, n: int, height := 8.0, force := 46.0) -> void:
	for i in n:
		var b := _take(true, "spark%d" % (_rng.randi() % 4), at)
		b.z = height
		b.vel = Vector2.from_angle(_rng.randf() * TAU) * force * _rng.randf_range(0.3, 1.0)
		b.up = _rng.randf_range(10.0, 60.0)
		b.fall = 190.0
		b.drag = 1.5
		b.life = _rng.randf_range(0.25, 0.6)


func hit(at: Vector2, height: float, tint := Color.WHITE) -> void:
	var b := _take(true, "fx_hit", at, 4)
	b.z = height
	b.life = 0.20
	b.fade = 0.0
	b.node.modulate = tint


func ring(at: Vector2, tiles: float, style: int, c: Color, alpha: float) -> void:
	if alpha <= 0.01 or _quota <= 0:
		return
	_quota -= 1
	var r := _rings[_next_ring]
	_next_ring = (_next_ring + 1) % _rings.size()
	r.t = 0.0
	r.size = tiles * 16.0
	r.life = 0.34 + tiles * 0.014
	r.alpha = alpha
	r.node.material = _ring_mats[style]
	r.node.position = at.round()
	r.node.modulate = c
	r.node.visible = true
	r.node.scale = Vector2(6, 6)


func mark(who: String, n: String, life := 0.9) -> void:
	var a: StageCast.Actor = _cast.actors.get(who)
	if a == null or a.clear < 0.35:
		return
	for old in _glow:
		if old.on and old.who == a:
			old.on = false
			old.node.visible = false
	var b := _take(true, n, a.at)
	b.who = a
	b.z = 42.0
	b.life = life
	b.fade = 0.25
	b.pop = 1.0


func shake(k: float, at := Vector2.INF) -> void:
	if at.is_finite():
		k *= clampf(1.15 - at.distance_to(middle) / 460.0, 0.0, 1.0)
	trauma = clampf(trauma + k, 0.0, 1.0)


func shift() -> Vector2:
	var k := trauma * trauma * 5.0 * Settings.num("shake")
	return Vector2(sin(_t * 61.0) + 0.6 * sin(_t * 97.0 + 1.0), sin(_t * 73.0 + 2.0) + 0.6 * sin(_t * 113.0)) * k * 0.62


# --------------------------------------------------------------------------
# Every frame
# --------------------------------------------------------------------------
func frame(w: World, dt: float, seen: Rect2) -> void:
	_t += dt
	_seen = seen
	_quota = 8
	trauma = maxf(0.0, trauma - dt * 1.9)
	hurt = maxf(0.0, hurt - dt * 1.5) if w.player.hp > 0 else minf(1.0, hurt + dt)
	for b in _lit:
		if b.on:
			_move(b, dt)
	for b in _glow:
		if b.on:
			_move(b, dt)
	for r in _rings:
		if r.life > 0.0:
			r.t += dt
			var k := r.t / r.life
			if k >= 1.0:
				r.life = 0.0
				r.node.visible = false
				continue
			var d := roundf(r.size * (1.0 - pow(1.0 - k, 2.2))) * 2.0 + 4.0
			r.node.scale = Vector2(d, d)
			r.node.modulate.a = r.alpha * (1.0 - k * k)
	if dt > 0.0:
		_air(w, dt)


func _move(b: Bit, dt: float) -> void:
	b.t += dt
	if b.t < 0.0:            # its turn has not come yet
		b.node.visible = false
		return
	if b.t >= b.life:
		b.on = false
		b.who = null
		b.node.visible = false
		return
	var k := b.t / b.life
	b.vel *= exp(-b.drag * dt)
	b.at += b.vel * dt
	b.up -= b.fall * dt
	b.z += b.up * dt
	if b.z < 0.0:
		b.z = 0.0
		if b.bounce > 0.0 and b.up < -24.0:
			b.up *= -b.bounce
			b.vel *= 0.6
			b.spin *= 0.5
		else:
			b.up = 0.0
			b.vel *= exp(-9.0 * dt)
			b.spin = 0.0
	var s := b.node
	var at := b.at
	if b.who != null:
		at = b.who.at
		b.at = at
	if b.sway > 0.0:
		at.x += sin(b.t * 2.6 + b.life * 7.0) * b.sway
	s.visible = _seen.has_point(at)
	if b.cells > 1:
		s.region_rect.position.x = b.rect.position.x + b.rect.size.x * mini(int(k * b.cells), b.cells - 1)
	if b.glow:
		s.position = Vector2(roundf(at.x), roundf(at.y - b.z))
	else:                # sorts by the ground below it and is drawn higher
		s.position = Vector2(roundf(at.x), roundf(at.y) + 0.4)
		s.offset = -b.pivot - Vector2(0, roundf(b.z))
	if b.spin != 0.0:    # quarter turns keep the pixels square
		s.flip_h = int(b.t * absf(b.spin)) % 2 == 0
		s.flip_v = int(b.t * absf(b.spin) * 0.7) % 2 == 0
	if b.pop > 0.0:      # springs up, settles
		var e := minf(b.t / 0.16, 1.0)
		var size := 1.0 + 0.45 * sin(e * PI)
		s.scale = Vector2(size, size)
		s.position.y -= roundf(3.0 * sin(minf(b.t * 6.0, PI)))
	s.modulate.a = b.alpha * (1.0 if b.fade <= 0.0 else clampf((1.0 - k) / b.fade, 0.0, 1.0))


func _due(key: String, every: float, dt: float) -> bool:
	var v: float = float(_timers.get(key, _rng.randf() * every)) - dt
	if v > 0.0:
		_timers[key] = v
		return false
	_timers[key] = every * _rng.randf_range(0.7, 1.3)
	return true


func _air(w: World, dt: float) -> void:
	## What drifts through the picture on its own.
	var sp := w.speaker()
	if sp.playing and _light.level > 0.1 and _seen.has_point(sp.pos) and _due("note", lerpf(0.62, 0.20, _light.level), dt):
		var b := _take(true, "note%d" % (_rng.randi() % 4), sp.pos + Vector2(_rng.randf_range(-16, 16), 2))
		b.z = 34.0
		b.up = _rng.randf_range(16.0, 26.0)
		b.vel = Vector2(_rng.randf_range(-16, 16), 0)
		b.sway = 4.0
		b.life = 1.7
		b.fade = 0.5
		b.node.modulate = _light.glow.lerp(Color.WHITE, 0.55)
	for q: Array in [["banyan", Vector2(832, 316), 46.0, 104.0], ["flame", Vector2(488, 300), 34.0, 78.0]]:
		if _seen.has_point(q[1]) and _due(q[0], 1.9 if w.rain < 0.4 else 0.8, dt):
			var b := _take(false, "leaf%d" % (_rng.randi() % (2 if q[0] == "banyan" else 4)), (q[1] as Vector2) + Vector2(_rng.randf_range(-1, 1) * float(q[2]), _rng.randf_range(4, 26)))
			b.z = float(q[3]) * _rng.randf_range(0.45, 0.8)
			b.up = -15.0 - 30.0 * w.rain
			b.vel = Vector2(11.0 + 26.0 * w.rain, 3.0)
			b.sway = 5.0
			b.spin = 2.2
			b.life = b.z / absf(b.up) + 1.4
			b.fade = 0.2
	if w.phase == "dawn" and not w.is_set("ate") and _due("bread", 0.30, dt):
		_steam((_campus.anchors.breakfast as Vector2) + Vector2(11 + _rng.randf_range(-4, 4), 4), 12.0)
	if StageLight.waiting(w) and _due("bag", 0.36, dt):
		_steam(StageSet.LEFT_BEHIND + Vector2(19 + _rng.randf_range(-3, 3), 2), 13.0)
	if w.phase == "dawn" and w.clock < 640.0:
		_morning(dt)
	if w.is_set("cooking") and _due("pot", 0.24, dt):
		_steam((_campus.anchors.cooker as Vector2) + Vector2(_rng.randf_range(-4, 4), 1), 19.0)
	elif w.is_set("meal_ready") and _due("pot", 0.5, dt):
		_steam((_campus.anchors.cooker as Vector2) + Vector2(_rng.randf_range(-3, 3), 1), 19.0)
	var p := w.player
	if p.busy in ["search", "make"] and _due("hands", 0.32, dt):
		if p.busy_on == "board":
			chips("splinter", p.pos + p.face * 12.0, 1, Vector2.ZERO, 22.0)
		else:
			dust(p.pos + p.face * 9.0, 1, 0.55, 8.0)
	_flutter(w)


func _morning(dt: float) -> void:
	## Mist lifting off wet ground in the sun, and dust turning in the light of the classroom windows.
	for i in 3:
		if _due("mist%d" % i, 0.30, dt):
			var at := _seen.position + Vector2(_rng.randf(), _rng.randf()) * _seen.size
			if _light.steaming(at) and not _campus.indoor(at):
				var b := _take(false, "fx_steam", at, 6)
				b.up = _rng.randf_range(5.0, 8.0)
				b.vel = Vector2(_rng.randf_range(-7.0, -2.0), 0)
				b.life = _rng.randf_range(2.2, 3.4)
				b.alpha = 0.30
				b.sway = 2.0
				b.node.flip_h = _rng.randf() < 0.5
	if _due("mote", 0.16, dt):
		var at := Vector2(_rng.randf_range(40, 132) if _rng.randf() < 0.45 else _rng.randf_range(196, 286), _rng.randf_range(176, 218))
		if _seen.has_point(at):
			var b := _take(true, "mote", at)
			b.z = _rng.randf_range(4.0, 26.0)
			b.up = _rng.randf_range(-3.0, 3.5)
			b.vel = Vector2(_rng.randf_range(-4.0, 4.0), 0)
			b.sway = 3.0
			b.life = _rng.randf_range(2.0, 4.0)
			b.fade = 0.5
			b.alpha = 0.7
			b.node.modulate = Color(1.0, 0.92, 0.70)


func _steam(at: Vector2, height: float) -> void:
	var b := _take(false, "fx_steam", at, 6)
	b.z = height
	b.up = 9.0
	b.life = 1.5
	b.alpha = 0.9
	b.sway = 1.4
	b.node.modulate = Color(1.5, 1.46, 1.38)
	b.node.flip_h = _rng.randf() < 0.5


func _flutter(w: World) -> void:
	## Moths round whatever is still lit at night.
	var lamps: Array[Vector2] = []
	if w.phase == "night":
		if w.is_set("clinic_lamp"):
			lamps.append(w.anchor("clinic_lamp") + Vector2(4, -22))
		if w.is_set("base_lamp"):
			lamps.append(w.anchor("base_lamp") + Vector2(4, -22))
		lamps.append(Vector2(736, 122))
	for i in _moths.size():
		var m := _moths[i]
		m.visible = i / 2 < lamps.size()
		if not m.visible:
			continue
		var c := lamps[i / 2]
		var k := _t * (1.7 + 0.31 * i) + i * 2.1
		_art.dress(m, "moth%d" % (int(_t * 14.0 + i) % 2))
		m.position = (c + Vector2(sin(k * 1.3) * 13.0 + sin(k * 3.1) * 4.0, cos(k * 1.7) * 8.0 + sin(k * 2.3) * 3.0)).round()


# --------------------------------------------------------------------------
# Events
# --------------------------------------------------------------------------
func event(e: Dictionary, w: World) -> void:
	var at: Vector2 = e.pos
	var near := _seen.has_point(at)
	var wet: bool = float(_light.env.get("film", 0.0)) > 0.25 and not _campus.indoor(at)
	if e.e == "noise":
		_noise(e, w)
		return
	if not near and not e.e in FELT and not _seen.grow(EAR).has_point(at):
		if e.e == "door_broken" and e.get("kind", "") == "gate" and _campus.region_of(at) == _campus.region_of(middle):
			shake(0.45)              # everybody on the campus feels this one
		return
	if w.is_set("resting") and _rng.randf() < 0.9:
		return            # fourteen ticks go by in one frame while someone sleeps
	match e.e:
		"step":
			if not near:
				return
			var foot := at + Vector2(_rng.randf_range(-3, 3), 1)
			if _campus.ground(at) == "z":
				splash(foot, e.run or not e.sneak)
			elif wet and _campus.ground(at) != "g":
				splash(foot, e.run)
			elif e.run:
				dust(foot, 1, 0.8)
			elif not e.sneak and _rng.randf() < 0.35:
				dust(foot, 1, 0.42, 6.0)
			if _campus.ground(at) == "g" and _rng.randf() < 0.25:
				chips("leaf", foot, 1, Vector2.ZERO, 14.0)
		"wheel":
			if near:
				for x: float in [-9.0, 9.0]:
					if wet or _campus.ground(at) == "z":
						splash(at + Vector2(x, 2))
					else:
						dust(at + Vector2(x, 2), 1, 0.7, 8.0)
		"splash":
			for i in 4:
				splash(at + Vector2(_rng.randf_range(-7, 7), _rng.randf_range(-3, 4)), true)
		"creak":
			dust(at, 2, 0.6, 7.0)
		"roll_bell":
			dust(at + Vector2(0, -6), 3, 0.5, 9.0)
			shake(0.12, at)
		"scrape":
			if near:
				dust(at + Vector2(-13, 7), 1, 0.9, 8.0)
				dust(at + Vector2(13, 7), 1, 0.9, 8.0)
		"bump":
			dust(at, 4, 1.0, 22.0)
			sparks(at, 3, 6.0, 30.0)
			shake(0.20, at)
		"grab", "release":
			dust(at + Vector2(0, 4), 2, 0.7)
		"plug":
			sparks(at + Vector2(0, 2), 12, 4.0, 52.0)
			ring(at, 2.4, 0, Color(1.0, 0.84, 0.44), 0.9)
			dust(at, 3)
			shake(0.12, at)
		"battery_in", "lamp_on":
			sparks(at, 5, 12.0, 26.0)
		"lamp_out", "lamp_off":
			_steam(at, 18.0)
		"wedge":
			dust(at + Vector2(-13, 6), 2, 1.0, 16.0)
			dust(at + Vector2(13, 6), 2, 1.0, 16.0)
			shake(0.16, at)
		"table_moved":
			dust(at, 6, 1.0, 30.0)
			shake(0.34, at)
		"shove":
			_sweep(at, e.dir, 1.0)
			dust(at - (e.dir as Vector2) * 5.0, 1, 0.8, 12.0)
		"shove_hit":
			hit(at + Vector2(0, 2), 17.0)
			sparks(at, 4, 17.0, 60.0)
			dust(at, 3, 1.0, 26.0)
			shake(0.34 + 0.06 * int(e.n), at)
		"mate_shove":
			_sweep(at, e.dir, 0.8)
			hit(at + (e.dir as Vector2) * 13.0, 16.0)
			dust(at + (e.dir as Vector2) * 13.0, 2, 0.9, 18.0)
			shake(0.18, at)
		"swing":
			dust(at - (e.dir as Vector2) * 5.0, 1, 0.7, 12.0)
		"swing_miss":          # comes at the moment the blow would have landed
			_cut(at - (e.dir as Vector2) * 16.0, e.dir, e.kind, 0.7)
		"swing_hit":
			_cut(at - (e.dir as Vector2) * 18.0, e.dir, e.kind, 1.0)
			shake(0.18 if e.weak else 0.30 + 0.08 * int(e.n), at)
		"sick_hit":
			hit(at + Vector2(0, 2), 18.0)
			sparks(at, 3, 18.0, 56.0)
			dust(at, 2, 1.0, 24.0)
		"sick_down":           # dust when the weight arrives, not before
			dust(at, 7, 1.0, 26.0, 0.20)
			shake(0.10, at)
		"bitten":
			hit(at, 20.0, Color(0.92, 0.50, 0.46))
			dust(at, 5, 0.9, 24.0, 0.16)
			shake(0.16, at)
		"gate_down":
			dust(at, 8, 1.1, 40.0)
			shake(0.40, at)
		"crash":
			sparks(at + Vector2(-24, 0), 26, 12.0, 90.0)
			chips("glass", at + Vector2(-14, 2), 3, Vector2.RIGHT, 90.0)
			chips("splinter", at + Vector2(-28, 2), 12, Vector2.RIGHT, 80.0, Color(0.9, 0.5, 0.42))
			for k in 3:
				dust(at + Vector2(-28 + 20 * k, 2), 6, 1.2, 48.0, 0.08 * k)
			shake(0.95)
		"car_hit":
			sparks(at, 6, 12.0, 40.0)
			shake(0.16, at)
		"trip":
			dust(at, 5, 1.0, 26.0, 0.12)
		"slam":
			dust(at, 7, 1.1, 40.0)
			shake(0.40, at)
		"sprint":
			dust(at, 4, 1.0, 26.0)
		"burn":
			sparks(at, 8, 14.0, 46.0)
		"ext_take":
			sparks(at + Vector2(0, 4), 3, 12.0, 18.0)
		"thud":
			dust(at, 4, 1.0, 24.0)
			hit(at, 14.0)
			shake(0.20, at)
		"throw":
			dust(at, 1, 0.5)
		"can_land":
			if wet:
				splash(at, true)
			else:
				dust(at, 2, 0.8, 16.0)
			sparks(at, 2, 3.0, 20.0)
		"hurt":
			if e.get("soaked", false):         # the padding took it: a knock, and no red
				hit(at, 17.0, Color(0.74, 0.88, 1.0))
				chips("splinter", at, 4, e.dir, 46.0, PADDING)
				dust(at, 3, 1.0, 26.0)
				shake(0.36)
				return
			hurt = 1.0
			hit(at, 18.0, Color(1.0, 0.62, 0.52))
			dust(at, 3, 1.0, 26.0)
			shake(0.62)
		"down":
			dust(at, 7, 1.0, 22.0)
			shake(0.5)
		"mate_hurt":
			hit(at, 18.0, Color(1.0, 0.62, 0.52))
			shake(0.24, at)
		"mate_down":
			dust(at, 6, 1.0, 22.0, 0.22)
			shake(0.42, at)
		"mate_up":
			sparks(at, 6, 20.0, 18.0)
			dust(at, 2, 0.8, 12.0)
		"gear_broken":
			if e.slot == "weapon":
				chips("splinter", at + w.player.face * 10.0, 7, w.player.face, 60.0)
				shake(0.16)
			else:
				chips("splinter", at, 8, Vector2.ZERO, 60.0, PADDING)
		"made":
			sparks(at, 5, 20.0, 18.0)
		"level":
			sparks(at, 8, 30.0, 22.0)
		"rummage":
			dust(at + Vector2(0, 2), 2, 0.7, 10.0)
		"stumble":
			dust(at, 5, 1.0, 20.0)
		"door", "door_shut", "door_blocked":
			if near:
				dust(at + Vector2(0, 3), 1 if e.get("quiet", false) else 3, 0.6, 12.0)
		"bang":
			if near:
				dust(at + Vector2(_rng.randf_range(-12, 12), -2), 2 if e.angry else 1, 0.7, 12.0)
				var d: Door = w.doors.get(e.id)
				if e.angry and (d != null and d.plank > 0.0 or float(e.hp) < 0.7 and e.kind != "gate"):
					chips("splinter", at, 1, Vector2.ZERO, 26.0)
			if e.angry:
				shake(0.13, at)
		"door_crack":
			chips("splinter", at, 5, Vector2.ZERO, 44.0)
			chips("glass", at, 5, Vector2.ZERO, 44.0)
			shake(0.24, at)
		"plank_broken":
			chips("splinter", at, 14, Vector2.ZERO, 84.0)
			dust(at, 7, 1.0, 34.0)
			shake(0.42, at)
		"flash":
			for k in 3:
				hit(at + Vector2(-10 + 10 * k, -4 * (k % 2)), 12.0 + 6.0 * k)
			ring(at, 5.4, 0, Color(1.0, 0.98, 0.9), 0.9)
			ring(at, 3.0, 0, Color(1.0, 0.9, 0.7), 0.8)
			sparks(at, 26, 14.0, 90.0)
			shake(0.12, at)
		"boom":
			if near:
				chips("note", at + Vector2(0, -8), 1, Vector2(0, -1), 26.0)
				ring(at, 2.2, 0, Color(1.0, 0.78, 0.45), 0.30)
		"mega":
			ring(at + Vector2(0, -12), 1.6, 0, Color(1.0, 0.9, 0.6), 0.7)
		"echo":
			ring(at, 4.0, 0, Color(1.0, 0.86, 0.5), 0.55)
		"door_broken" when e.get("kind", "") == "gate":
			sparks(at, 22, 20.0, 88.0)
			chips("splinter", at, 14, Vector2.LEFT, 90.0, IRON)
			for k in 4:
				dust(at + Vector2(-6.0 * k, -14.0 + 10.0 * k), 8, 1.25, 44.0, 0.12 * k)
			shake(0.85)
		"door_broken":
			chips("splinter", at, 13, Vector2.ZERO, 92.0)
			chips("glass", at, 9, Vector2.ZERO, 80.0)
			dust(at, 12, 1.0, 46.0)
			shake(0.62, at)
		"unlatch", "unlock":
			sparks(at, 4, 14.0, 20.0)
		"gate_first":
			dust(at, 5, 0.9, 20.0)
			shake(0.40, at)
		"lunge":
			dust(at, 3, 0.9, 26.0)
		"turned":
			mark("sick_%d" % int(e.n), "mark_hear")
		"spotted":
			mark("sick_%d" % int(e.n), "mark_seen", 1.1)
			if near:
				shake(0.10, at)
		"tired":
			mark("sick_%d" % int(e.n), "mark_ask")
		"song_start":
			if w.phase == "day":
				chips("confetti", at + Vector2(-30, -6), 9, Vector2(0.1, -0.2), 70.0)
				chips("confetti", at + Vector2(30, -6), 9, Vector2(-0.1, -0.2), 70.0)
		"section":
			if int(e.sec) == 2:
				chips("confetti", at, 16 if w.phase == "day" else 0, Vector2(0, -0.2), 110.0)
		"flicker":
			sparks(Vector2(696, 300), 14, 16.0, 44.0)
			shake(0.10)
		"blackout":
			sparks(Vector2(696, 300), 18, 16.0, 60.0)
			shake(0.36)
		"take", "put", "load":
			if near:
				sparks(at, 2, 8.0, 14.0)
		"roll_name":
			for i in 3:
				dust(Vector2(124 + i * 4, 48), 1, 0.7, 5.0)
		"bandaged", "ate":
			sparks(at, 6, 26.0, 18.0)
		"supplies":
			dust(at, 3, 0.8)


func _sweep(at: Vector2, dir: Vector2, size: float) -> void:
	for i in 3:
		var b := _take(true, "spark3", at + dir * (3.0 + i * 3.0))
		var s := b.node
		s.texture = _swoosh[i]
		s.region_enabled = false
		s.offset = Vector2(-20, -20)
		b.pivot = Vector2(20, 20)
		b.z = 14.0
		b.life = 0.07 + i * 0.06
		b.fade = 0.5
		b.alpha = (0.95 - i * 0.22) * size
		s.rotation = dir.angle()


func _cut(at: Vector2, dir: Vector2, kind: String, size: float) -> void:
	## What the eye keeps of a blow that has just gone through.
	var thrust := kind in ["spear", "pole"]
	for i in 2 if thrust else 3:
		var b := _take(true, "spark3", at + (dir * (22.0 + i * 8.0) if thrust else Vector2.ZERO))
		var s := b.node
		s.texture = _thrust if thrust else _slash[i]
		s.region_enabled = false
		b.pivot = s.texture.get_size() * 0.5
		s.offset = -b.pivot.floor()
		b.z = 12.0
		b.life = 0.08 + i * 0.06
		b.fade = 0.6
		b.alpha = (0.62 - i * 0.19) * size
		s.rotation = dir.angle()
		s.flip_v = StageCast.turned(dir) < 0.0


func _noise(e: Dictionary, w: World) -> void:
	## The ring grows as far as the sound would carry over open ground.
	var loud: float = e.loud
	var kind: String = e.kind
	if not _seen.grow(loud * 16.0).has_point(e.pos):
		return
	match kind:
		"song":
			var hot := smoothstep(12.0, 44.0, loud)
			ring(e.pos, loud, 2, Color(1.0, 0.86, 0.52).lerp(Color(1.0, 0.56, 0.30), hot), 0.30 + 0.34 * hot)
		"horn":
			ring(e.pos, loud, 2, Color(0.86, 0.94, 1.0), 0.6)
		"bang", "crash", "growl":
			ring(e.pos, minf(loud, 12.0), 1, ALARM, 0.62)
		"alarm":                      # everybody hears it; the ring only says where it is
			ring(e.pos, 11.0, 2, Color(1.0, 0.66, 0.24), 0.42)
		"wail":
			ring(e.pos, 17.0, 1, ALARM, 0.85)
			ring(e.pos, 11.0, 1, ALARM, 0.6)
		"baby":
			ring(e.pos, 4.5, 0, Color(0.86, 0.92, 1.0), 0.40)
		"spray":
			ring(e.pos, minf(loud, 6.0), 0, PAPER, 0.22)
		"scratch":
			ring(e.pos, loud, 1, ALARM, 0.34)
		"step", "run":
			if w.phase != "day":
				var mine: bool = e.src == "player"
				ring(e.pos, loud, 0, PAPER, clampf(0.05 + 0.055 * loud, 0.0, 0.52) * (1.0 if mine else 0.5))
		_:
			if w.phase != "day" or loud >= 9.0:
				ring(e.pos, loud, 0, PAPER if kind != "cook" else Color(1.0, 0.80, 0.50), clampf(0.16 + 0.045 * loud, 0.0, 0.66))
