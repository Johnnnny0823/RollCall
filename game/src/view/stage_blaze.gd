class_name StageBlaze
extends RefCounted
## The evening of the fair: flames, smoke, the white powder of the extinguishers, steam, papers in the
## air and balloons that nobody holds any more. The light of it is made in StageLight, what is left
## of the stalls in StageSet. Everything here comes out of two pools that never grow.

const PUFFS := 220
const SMOKES := 90               ## these hang over roofs and awnings
const TONGUES := 64
const HIGH := 24                 ## flames on top of an awning
const SMOKE := Color(0.62, 0.56, 0.58)
const SOOT := Color(0.40, 0.36, 0.40)
const POWDER := Color(1.02, 1.00, 0.97)
const STEAM := Color(1.10, 1.12, 1.16)


class Puff:
	var node: Sprite2D
	var on := false
	var at := Vector2.ZERO       ## point on the ground below it
	var z := 0.0
	var vel := Vector2.ZERO
	var up := 0.0
	var drag := 0.0
	var wind := 0.0
	var t := 0.0
	var life := 1.0
	var from := 6.0              ## width when it is new, and at the end
	var to := 16.0
	var alpha := 1.0
	var salt := 0
	var size := -1


var _art: StageArt
var _light: StageLight
var _set: StageSet
var _fx: StageFx
var _marks: StageMarks
var _campus: Campus
var _puffs: Array[Puff] = []
var _next := 0
var _smokes: Array[Puff] = []
var _next_smoke := 0
var _tops: Array[Sprite2D] = []
var _used_top := 0
var _tongues: Array[Sprite2D] = []
var _used := 0
var _clouds := []                ## [variant][step] -> texture
var _names := ["fire_a", "fire_b", "fire_c", "fire_d", "fire_e", "fire_f"]
var _small := ["fire_low_a", "fire_low_b", "fire_low_c", "fire_low_d"]
var _due := {}
var _t := 0.0
var _seen := Rect2()
var _rng := RandomNumberGenerator.new()


func _init(a: StageArt, l: StageLight, s: StageSet, f: StageFx, m: StageMarks, c: Campus, layers: Dictionary) -> void:
	_art = a
	_light = l
	_set = s
	_fx = f
	_marks = m
	_campus = c
	_rng.seed = 11
	for v in 3:
		var row := []
		for i in 14:
			row.append(_cloud(6 + i * 2, v))
		_clouds.append(row)
	var mat := l.feed(StageSet.material("fx", {}), ["light_floor", "sun_color"])
	for i in PUFFS:
		var p := Puff.new()
		p.node = Sprite2D.new()
		p.node.visible = false
		p.node.centered = false
		p.node.material = mat
		(layers.stage as Node2D).add_child(p.node)
		_puffs.append(p)
	for i in SMOKES:
		var p := Puff.new()
		p.node = Sprite2D.new()
		p.node.visible = false
		p.node.centered = false
		p.node.material = mat
		_smokes.append(p)
	for i in TONGUES + HIGH:
		var t := Sprite2D.new()
		t.visible = false
		(layers.stage if i < TONGUES else layers.over as Node2D).add_child(t)
		(_tongues if i < TONGUES else _tops).append(t)
	for p in _smokes:
		(layers.over as Node2D).add_child(p.node)


static func _cloud(w: int, v: int) -> ImageTexture:
	## A ragged round cloud in three tones, lighter at the top.
	var im := Image.create(w, w, false, Image.FORMAT_RGBA8)
	for y in w:
		for x in w:
			var d := Vector2((x + 0.5) / w - 0.5, (y + 0.5) / w - 0.5) * 2.0
			var a := d.angle()
			var edge := 0.82 + 0.10 * sin(a * 3.0 + v * 2.1) + 0.08 * sin(a * 5.0 + v * 4.0 + w)
			if d.length() < edge:
				var tone := 1.0 if d.y + d.x * 0.4 < -0.15 else (0.88 if d.y < 0.35 else 0.76)
				im.set_pixel(x, y, Color(tone, tone, tone, 1.0 if d.length() < edge * 0.74 else 0.55))
	return ImageTexture.create_from_image(im)


func reset() -> void:
	for p in _puffs + _smokes:
		p.on = false
		p.node.visible = false
	for t in _tongues + _tops:
		t.visible = false
	_used_top = 0
	_used = 0
	_due.clear()


func puff(at: Vector2, z: float, c: Color, alpha: float, from: float, to: float, life: float, high := false) -> Puff:
	var p: Puff
	if high:
		p = _smokes[_next_smoke]
		_next_smoke = (_next_smoke + 1) % SMOKES
	else:
		p = _puffs[_next]
		_next = (_next + 1) % PUFFS
	p.on = true
	p.at = at
	p.z = z
	p.vel = Vector2.ZERO
	p.up = 0.0
	p.drag = 0.0
	p.wind = 0.0
	p.t = 0.0
	p.life = life
	p.from = from
	p.to = to
	p.alpha = alpha
	p.salt = _rng.randi() % 3
	p.size = -1
	p.node.modulate = c
	p.node.flip_h = _rng.randf() < 0.5
	return p


func _every(key: String, gap: float, dt: float) -> int:
	## How many are due this frame.
	var v := float(_due.get(key, 0.0)) + dt
	var n := int(v / gap)
	_due[key] = v - n * gap
	return mini(n, 6)


# --------------------------------------------------------------------------
# Every frame
# --------------------------------------------------------------------------
func frame(w: World, dt: float, seen: Rect2) -> void:
	_t += dt
	_seen = seen
	_used = 0
	_used_top = 0
	_fires(w, dt)
	_ablaze(w, dt)
	for i in range(_used, TONGUES):
		if not _tongues[i].visible:
			break
		_tongues[i].visible = false
	for i in range(_used_top, HIGH):
		_tops[i].visible = false
	if dt > 0.0:
		_powder(w, dt)
		_street(w, dt)
		_stampede(w, dt)
		_balloons()
	for p in _puffs:
		if p.on:
			_move(p, dt)
	for p in _smokes:
		if p.on:
			_move(p, dt)


func _move(p: Puff, dt: float) -> void:
	p.t += dt
	if p.t >= p.life:
		p.on = false
		p.node.visible = false
		return
	var k := p.t / p.life
	p.vel *= exp(-p.drag * dt)
	p.at += (p.vel + Vector2(p.wind * k, 0)) * dt
	p.z = maxf(0.0, p.z + p.up * dt)
	var size := clampi(int((lerpf(p.from, p.to, 1.0 - (1.0 - k) * (1.0 - k)) - 6.0) / 2.0), 0, 13)
	if size != p.size:
		p.size = size
		p.node.texture = _clouds[p.salt][size]
		p.node.offset = Vector2(-3 - size, -3 - size)
	p.node.visible = _seen.has_point(p.at)
	p.node.position = Vector2(roundf(p.at.x), roundf(p.at.y) + 0.6)
	p.node.offset.y = -3.0 - size - roundf(p.z)
	p.node.modulate.a = p.alpha * clampf(k * 8.0, 0.3, 1.0) * clampf((1.0 - k) * 1.8, 0.0, 1.0)


func _tongue(at: Vector2, z: float, small: bool, salt: int, sort := 0.7, top := false) -> void:
	if _used_top >= HIGH if top else _used >= TONGUES:
		return
	var s := _tops[_used_top] if top else _tongues[_used]
	if top:
		_used_top += 1
	else:
		_used += 1
	var list: Array = _small if small else _names
	var key := "%s %d" % [list[(int(_t * 11.0) + salt * 5) % list.size()], int(z)]
	if key != s.get_meta("key", ""):
		s.set_meta("key", key)
		_art.dress(s, key.get_slice(" ", 0))
		s.offset.y -= int(z)
	s.position = at.round() + Vector2(0, sort)
	s.flip_h = salt % 2 == 1
	s.visible = true


func _fires(w: World, dt: float) -> void:
	var near := _seen.grow(50.0)
	var many := 0
	for f in w.fires:
		if near.has_point(f.pos):
			many += 1
	for f in w.fires:
		if not near.has_point(f.pos) or f.size <= 0.0:
			continue
		var salt := int(f.pos.x)
		var across := f.wide * clampf(0.35 + f.size, 0.0, 1.0)
		var n := maxi(1, int(across / 13.0))
		for i in n:
			var x := (i + 0.5) / n * across - across * 0.5
			var k := sin(salt + i * 2.4) * 0.5 + 0.5        # some of them are always ahead
			_tongue(f.pos + Vector2(x, 0), 1.0, f.size < 0.22 + 0.5 * k, salt + i)
			if f.size > 0.35 + 0.25 * k:
				_tongue(f.pos + Vector2(x * 0.92 + 4.0, 0), 13.0 + 5.0 * k, false, salt + i * 3 + 1, 0.6)
			if f.size > 0.60 + 0.25 * k:
				_tongue(f.pos + Vector2(x * 0.8 - 3.0, 0), 28.0 + 6.0 * k, k < 0.35, salt + i * 7 + 2, 0.5)
		var q: StageSet.Stand = _set.stands.get(f.id)
		if q != null and not q.roofs.is_empty() and f.size > 0.45:      # the cloth above it has caught as well
			for i in n:
				var k := sin(salt + i * 1.7) * 0.5 + 0.5
				if f.size > 0.45 + 0.30 * k:
					_tongue(f.pos + Vector2((i + 0.5) / n * across - across * 0.5 + 3.0, 0), 33.0 + 22.0 * k, f.size < 0.70 + 0.2 * k, salt + i * 5, 0.0, true)
		if dt <= 0.0:
			continue
		for i in _every(f.id, 0.16 * maxf(1.0, many * 0.5) / (0.3 + f.size), dt):
			var p := puff(f.pos + Vector2(_rng.randf_range(-0.4, 0.4) * across, -2), 18.0 + 24.0 * f.size, SMOKE if _rng.randf() < 0.5 else SOOT, 0.62, 9.0, 32.0, _rng.randf_range(2.2, 3.4), true)
			p.up = _rng.randf_range(22.0, 34.0)
			p.wind = 26.0 + 22.0 * w.rain
			p.vel.x = _rng.randf_range(-5.0, 5.0)
		for i in _every(f.id + "s", 0.22 / (0.2 + f.size), dt):
			ember(f.pos + Vector2(_rng.randf_range(-0.45, 0.45) * across, 0), 14.0 + 20.0 * f.size)


func ember(at: Vector2, z: float) -> void:
	var b := _fx._take(true, "spark%d" % (1 + _rng.randi() % 3), at)
	b.z = z
	b.up = _rng.randf_range(26.0, 58.0)
	b.vel = Vector2(_rng.randf_range(-10.0, 22.0), 0)
	b.sway = 3.0
	b.life = _rng.randf_range(0.7, 1.7)
	b.fade = 0.5


func _ablaze(w: World, dt: float) -> void:
	for s in w.sick:
		if s.burn <= 0.0 or s.delay > 0.0 or not _seen.has_point(s.pos):
			continue
		var a: StageCast.Actor = _fx._cast.actors.get(s.id)
		if a == null or a.clear < 0.3:
			continue
		_tongue(a.at + Vector2(0, 0), 15.0, false, s.n * 3 + 1, -0.4)        # behind the head
		_tongue(a.at + Vector2(-5, 0), 3.0, true, s.n)
		_tongue(a.at + Vector2(5, 0), 6.0, true, s.n + 1)
		_tongue(a.at + Vector2(1, 0), 12.0, true, s.n + 2)
		if dt > 0.0:
			for i in _every(s.id, 0.11, dt):
				var p := puff(a.at + Vector2(_rng.randf_range(-4, 4), -1), 26.0, SOOT, 0.55, 6.0, 20.0, 1.5, true)
				p.up = 26.0
				p.wind = 20.0
				ember(a.at, 18.0)


func _powder(w: World, dt: float) -> void:
	var p := w.player
	if not p.spraying:
		return
	var from := p.pos + p.face * Vector2(15, 11)
	for i in _every("spray", 0.0062, dt):
		var way := p.face.rotated(_rng.randf_range(-0.34, 0.34))
		var q := puff(from + way * _rng.randf_range(0.0, 5.0), 9.0, POWDER, 0.92, 6.0, 25.0, _rng.randf_range(0.45, 0.78))
		q.vel = way * Vector2(1.0, 0.86) * _rng.randf_range(125.0, 185.0)
		q.drag = 2.7
		q.up = _rng.randf_range(-6.0, 9.0)
	for i in _every("haze", 0.09, dt):
		var q := puff(from + p.face.rotated(_rng.randf_range(-0.5, 0.5)) * _rng.randf_range(26.0, 62.0), 9.0, POWDER, 0.26, 16.0, 32.0, _rng.randf_range(2.6, 4.6))
		q.up = -2.4
		q.vel = p.face * 9.0
		q.wind = 5.0
	for i in _every("floor", 0.22, dt):
		var at := from + p.face.rotated(_rng.randf_range(-0.4, 0.4)) * _rng.randf_range(18.0, 58.0)
		if _campus.cells[_campus.cell_index(at)] == Campus.FREE:
			_marks.leave("powder", at)


func _street(w: World, dt: float) -> void:
	## The car in the wall steams until the morning.
	if not w.flags.has("crash") or w.day > 1 or not w.phase in ["siren", "night"]:
		return
	var at := Vector2(w.flags.crash[0], w.flags.crash[1])
	if _seen.has_point(at):
		for i in _every("bonnet", 0.20, dt):
			var p := puff(at + Vector2(-22 + _rng.randf_range(-5, 5), 1), 20.0, STEAM, 0.55, 6.0, 22.0, 1.9, true)
			p.up = 21.0
			p.wind = 16.0


func _stampede(w: World, dt: float) -> void:
	## Whatever people had in their hands. More of it the more of them are running.
	if w.phase != "siren" and w.phase != "night" or w.crowd.is_empty():
		return
	var some: Passer = null
	var n := 0
	for q in w.crowd:
		if q.mode == "flee" and _seen.has_point(q.pos) and not _campus.indoor(q.pos):
			n += 1
			if _rng.randi() % n == 0:
				some = q
	if some == null:
		return
	for i in _every("paper", 4.5 / minf(n, 24.0), dt):
		sheet(some.pos, 20.0)


func sheet(at: Vector2, z: float) -> void:
	var b := _fx._take(false, "paper%d" % (_rng.randi() % 4), at)
	b.z = z
	b.up = _rng.randf_range(14.0, 40.0)
	b.fall = 34.0
	b.vel = Vector2(_rng.randf_range(-26.0, 34.0), _rng.randf_range(-12.0, 12.0))
	b.drag = 0.7
	b.sway = 6.0
	b.spin = _rng.randf_range(3.0, 6.0)
	b.life = _rng.randf_range(3.0, 5.0)
	b.fade = 0.2


func _balloons() -> void:
	for q in _set.let_go:
		if _seen.has_point(q.at):
			var b := _fx._take(false, q.skin, q.at)
			b.up = 20.0
			b.fall = -13.0
			b.vel = Vector2(_rng.randf_range(5.0, 15.0), 0)
			b.sway = 5.0
			b.life = 7.5
			b.fade = 0.12
	_set.let_go.clear()


# --------------------------------------------------------------------------
# Events
# --------------------------------------------------------------------------
func burst(at: Vector2, z: float, c: Color, n: int, speed: float, life: float, alpha := 0.7) -> void:
	for i in n:
		var p := puff(at + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-2, 2)), z, c, alpha, 8.0, 28.0, life * _rng.randf_range(0.7, 1.2))
		p.vel = Vector2.from_angle(_rng.randf() * TAU) * Vector2(speed, speed * 0.5) * _rng.randf_range(0.3, 1.0)
		p.drag = 2.4
		p.up = _rng.randf_range(8.0, 30.0)


func event(e: Dictionary, w: World) -> void:
	var at: Vector2 = e.pos
	if not _seen.grow(60.0).has_point(at):
		return
	match e.e:
		"fire_start", "fire_spread":
			for i in 10:
				ember(at + Vector2(_rng.randf_range(-16, 16), 0), 12.0)
			burst(at, 14.0, SMOKE, 6, 30.0, 1.4)
		"fire_out":
			var white: bool = e.get("by", "") != ""
			for x: float in [-20.0, 0.0, 20.0]:
				burst(at + Vector2(x, 0), 10.0, STEAM if white else SMOKE, 7 if white else 4, 26.0, 2.2)
		"sick_fire":
			burst(at, 14.0, SMOKE, 4, 24.0, 1.0)
		"sick_blind":
			burst(at, 20.0, POWDER, 5, 26.0, 1.2, 0.8)
		"spray_empty":
			burst(w.player.pos + w.player.face * 14.0, 9.0, POWDER, 4, 14.0, 0.8, 0.5)
		"crash":
			for x: float in [-26.0, -10.0, 8.0]:
				burst(at + Vector2(x, 2), 6.0, STEAM, 8, 62.0, 1.5)
		"bitten", "trip":
			for i in 2:
				sheet(at, 18.0)
