class_name StageCast
extends RefCounted
## Everybody on two feet. Picks animation, direction and frame from the simulation, steps
## walk cycles by distance so feet do not slide, and fades out the infected nobody can see.

const FRAME := Vector2(32, 42)
const FEET := Vector2(16, 38)
## Pixels of ground covered by one frame of each cycle.
const STRIDE := {"walk": 4.5, "run": 6.0, "sneak": 3.5, "push": 5.0, "limp": 4.5, "carry": 4.5}


class Actor:
	var id := ""
	var kind := ""
	var sheet := ""                 ## key into Art.anims
	var node: Sprite2D
	var mirror: Sprite2D
	var spot: Sprite2D
	var hold: Sprite2D              ## what they carry
	var casts: Array[Sprite2D] = []
	var at := Vector2.ZERO          ## feet, as drawn
	var anim := ""
	var cycle := 0.0
	var walked := 0.0
	var still := 1.0                ## seconds since they last moved
	var t := 0.0                    ## seconds in this animation
	var dir := 0
	var left := false
	var clear := 0.0
	var want := 1.0
	var flat := 0.0
	var want_flat := 0.0
	var flash := 0.0
	var tell := 0.0
	var squash := 0.0
	var jolt := Vector2.ZERO
	var act := ""                   ## short performance on top of the simulation: shove, slump
	var act_t := 0.0
	var act_dir := Vector2.DOWN
	var beat := 0.0
	var hit_t := 9.0                ## since their fists last landed
	var lie := 0.0
	var veil := 0.0                 ## how far they are hidden by furniture
	var tick := 0
	var fx := Color(0, 0, 0, 0)
	var way := Vector2(0, -1)       ## the side that catches the light
	var shown := true               ## new sprites start out visible, so the first look has to hide them
	var drawn := []                 ## everything the picture was last built from


var actors := {}
var mover := ""                     ## what the camera follows: the player and whatever is attached

var _art: StageArt
var _light: StageLight
var _set: StageSet
var _stage: Node2D
var _wet: Node2D
var _mat_human: ShaderMaterial
var _mat_sick: ShaderMaterial
var _mat_mover: ShaderMaterial
var _mat_friend: ShaderMaterial
var _tells: Array[Sprite2D] = []
var _tick := 0
var _t := 0.0
var _dt := 0.0
var _seen := Rect2()


func _init(a: StageArt, l: StageLight, s: StageSet, layers: Dictionary) -> void:
	_art = a
	_light = l
	_set = s
	_stage = layers.stage
	_wet = layers.wet
	var lit := ["light_face", "light_floor", "sun", "sun_color", "sun_dir", "rim"]
	_mat_human = l.feed(StageSet.material("body", {"sun_mode": 1}), lit)
	_mat_sick = l.feed(StageSet.material("body", {"sun_mode": 1}), lit + ["eyes"])
	_mat_mover = l.feed(StageSet.material("body_mover", {"sun_mode": 1}), lit)
	_mat_friend = l.feed(StageSet.material("body_mover", {"sun_mode": 1, "mark": 0.875}), lit)
	var red := StageSet.material("edge", {"ink": Color(1.0, 0.36, 0.26)})
	for i in 3:
		var e := Sprite2D.new()
		e.centered = false
		e.region_enabled = true
		e.material = red
		e.visible = false
		_stage.add_child(e)
		_tells.append(e)


func reset() -> void:
	for a: Actor in actors.values():
		_free(a)
	actors.clear()


func _free(a: Actor) -> void:
	for n: Node in [a.node, a.mirror, a.spot, a.hold]:
		n.queue_free()
	for c in a.casts:
		c.queue_free()


func _actor(b: Body, kind: String, skin: String) -> Actor:
	var a: Actor = actors.get(b.id)
	if a == null:
		a = Actor.new()
		a.id = b.id
		a.kind = kind
		a.sheet = "sick" if kind == "sick" else ("crowd" if kind == "passer" else "human")
		var tex := _art.sheet(skin)
		a.node = _sprite(tex, _stage, _mat_sick if kind == "sick" else _mat_human)
		a.mirror = _sprite(tex, _wet, _set.mat_mirror)
		a.mirror.scale.y = -1.0
		a.spot = _set.spot(b.pos, 18, 7, 0.40)
		a.hold = Sprite2D.new()
		a.hold.visible = false
		_stage.add_child(a.hold)
		for i in 2:
			a.casts.append(_set.shadow_sprite())
		a.walked = b.walked
		a.clear = 0.0 if kind == "sick" else 1.0
		a.want = a.clear
		a.at = b.pos
		a.tick = _tick
		actors[b.id] = a
	a.tick = _tick
	return a


func _sprite(tex: Texture2D, parent: Node, m: Material) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = 8
	s.vframes = maxi(1, int(tex.get_height() / FRAME.y))
	s.centered = false
	s.offset = -FEET
	s.material = m
	parent.add_child(s)
	return s


# --------------------------------------------------------------------------
# Every frame
# --------------------------------------------------------------------------
func frame(w: World, alpha: float, dt: float, seen: Rect2) -> void:
	_tick += 1
	_t += dt
	_dt = dt
	_seen = seen
	_player(w, alpha)
	for id: String in w.mates:
		_mate(w, w.mates[id], alpha)
	for s in w.sick:
		if s.delay <= 0.0:
			_sick(w, s, alpha)
	for q in w.crowd:
		if not q.gone:
			_passer(w, q, alpha)
	for id: String in actors.keys():
		var a: Actor = actors[id]
		if a.tick != _tick:
			_free(a)
			actors.erase(id)
	_show_tells(w)


func _step(a: Actor, b: Body, alpha: float) -> bool:
	## Shared bookkeeping. True while they are actually covering ground.
	a.at = b._prev.lerp(b.pos, alpha)
	var went := clampf(b.walked - a.walked, 0.0, 14.0)
	a.walked = b.walked
	a.still = 0.0 if went > 0.03 else a.still + _dt
	a.cycle += went / float(STRIDE.get(a.anim, 4.5))
	a.t += _dt
	a.flash = maxf(0.0, a.flash - _dt * 7.0)
	a.squash = move_toward(a.squash, 0.0, _dt * 6.0)
	a.jolt = a.jolt.lerp(Vector2.ZERO, 1.0 - exp(-_dt * 16.0))
	if a.act != "":
		a.act_t += _dt
	return a.still < 0.07


func _turn(a: Actor, f: Vector2) -> void:
	## Four directions out of a free angle, sticky near the diagonals.
	var ax := absf(f.x)
	var ay := absf(f.y)
	var side := a.dir == 2
	if side and ay > ax * 1.3:
		side = false
	elif not side and ax > ay * 1.15:
		side = true
	if side:
		a.dir = 2
		if ax > 0.05:
			a.left = f.x < 0.0
	else:
		a.dir = 1 if f.y < 0.0 else 0


func _play(a: Actor, anim: String, frame_n: int, lift := 0.0, sort := 0.0) -> void:
	var def: Dictionary = Art.anims[a.sheet][anim]
	if a.anim != anim:
		a.anim = anim
		a.t = 0.0
	var visible := a.clear > 0.01 and _seen.has_point(a.at)
	if not visible:
		if a.shown:
			a.shown = false
			a.drawn = []
			for n: Sprite2D in [a.node, a.spot, a.mirror, a.casts[0], a.casts[1]]:
				n.visible = false
		return
	a.shown = true
	var dir := a.dir if int(def.dirs) > 1 else 0
	var cell := Vector2i(posmod(frame_n, int(def.n)), int(def.row) + dir)
	var flip := a.left and (dir == 2 or int(def.dirs) == 1)
	var foot := a.at.round()
	var off := -FEET + a.jolt.round() - Vector2(0, roundf(lift))
	var film: bool = _light.env.film > 0.0 and lift < 2.0
	var now := [cell, flip, foot, off, sort, a.squash, a.clear, a.flash, a.flat, a.tell, film, _set.lamps]
	if now == a.drawn:
		return                 # most people stand on the same texel for several frames
	a.drawn = now
	var s := a.node
	s.visible = true
	a.spot.visible = lift < 2.0
	a.mirror.visible = film
	s.frame_coords = cell
	s.flip_h = flip
	s.position = foot + Vector2(0, sort)
	s.offset = off
	s.scale = Vector2(1.0 + a.squash * 0.10, 1.0 - a.squash * 0.16)
	s.modulate.a = a.clear
	var fx := Color(a.flash, a.flat, a.tell, 0.0)
	if fx != a.fx:
		a.fx = fx
		s.set_instance_shader_parameter("fx", fx)
	var way := _lamp_side(foot)
	if flip:
		way.x = -way.x
	if way != a.way:
		a.way = way
		s.set_instance_shader_parameter("lamp_way", Color(way.x, way.y, 0.0, 0.0))
	a.spot.position = foot + Vector2(0, -1)
	a.spot.modulate.a = a.clear
	if a.mirror.visible:
		a.mirror.frame_coords = cell
		a.mirror.flip_h = flip
		a.mirror.position = foot
		a.mirror.offset = off
		a.mirror.modulate.a = a.clear
	_set.throw_shadows(a.casts, s, foot, 34.0, false, a.clear * (1.0 - a.flat))


func _lamp_side(foot: Vector2) -> Vector2:
	## Eight directions, so the lit edge is always exactly one texel wide.
	if _light.night > 0.5:
		var d := Vector2.ZERO
		if _light.speaker_power > 0.02:
			d = _set.speaker_at - foot
		if (d == Vector2.ZERO or d.length() > 230.0) and _light.room_power > 0.02:
			d = _light.room_at - foot
		if d != Vector2.ZERO and d.length() < 250.0:
			d = d.normalized()
			return Vector2(signf(d.x) if absf(d.x) > 0.38 else 0.0, signf(d.y) if absf(d.y) > 0.38 else 0.0)
	return Vector2(0, -1)


func _loop(a: Actor, fps: float) -> int:
	return int(a.t * fps)


# --------------------------------------------------------------------------
# The player
# --------------------------------------------------------------------------
func _player(w: World, alpha: float) -> void:
	var p := w.player
	var a := _actor(p, "player", "char_player")
	a.node.material = _mat_mover
	a.spot.material = _set.mat_spot_mover
	var going := _step(a, p, alpha)
	var resting := w.is_set("resting")
	a.lie = move_toward(a.lie, 1.0 if resting else 0.0, _dt * 2.6)
	if a.lie > 0.0:
		a.at = a.at.lerp(w.anchor("bedroll") + Vector2(1, 0), smoothstep(0.0, 1.0, a.lie))
	_turn(a, p.face)
	var load := _load(w)
	var flicker := p.iframe > 0.0 and p.hp > 0 and fposmod(p.iframe, 0.18) < 0.09
	a.flash = maxf(a.flash, 0.38 * Settings.num("flash") if flicker else 0.0)
	if p.hp <= 0:
		_play(a, "down", 0 if a.anim != "down" or a.t < 0.18 else 1)
	elif a.lie > 0.6:
		_play(a, "down", int(_t * 0.7), 0.0, 1.0)
	elif resting:
		_play(a, "sit", 0)
	elif p.hurt_t > 0.0:
		_play(a, "hurt", 0 if p.hurt_t > 0.13 else 1)
	elif p.shove_t > 0.0:
		var e := Tune.SHOVE_TIME - p.shove_t
		_play(a, "shove", 1 if e < 0.05 else (2 if e < 0.18 else (3 if e < 0.27 else 0)))
	elif p.throw_t > 0.0:
		var e := 0.36 - p.throw_t
		_play(a, "throw", 1 if e < 0.04 else (2 if e < 0.18 else 3))
	elif p.grab != "":
		_play(a, "push", int(a.cycle))
	elif p.brace != "":
		_play(a, "push", 0)
	elif p.busy != "":
		if p.busy in ["eat", "cold", "breakfast", "sleep"]:
			_play(a, "sit", _loop(a, 3.0))
		else:
			_play(a, "work", _loop(a, 7.0))
	elif load in ["crate", "battery"]:
		_play(a, "carry", int(a.cycle) if going else 0)
	elif going:
		_play(a, "sneak" if p.sneak else ("run" if p.running else "walk"), int(a.cycle))
	elif p.sneak:
		_play(a, "sneak", 1)
	else:
		_play(a, "idle", _loop(a, 3.2))
	_carry(a, load, _mat_mover)


func _load(w: World) -> String:
	for k: String in ["crate", "battery", "kit", "can"]:
		if w.held(k) != null:
			return k
	return ""


func _carry(a: Actor, what: String, m: Material) -> void:
	var s := a.hold
	s.visible = what != "" and a.node.visible and a.anim in ["idle", "walk", "run", "sneak", "carry", "work"]
	if not s.visible:
		return
	_art.dress(s, "bread_crate" if what == "crate" else what)
	s.material = m
	var side := -1.0 if a.left else 1.0
	var big := what in ["crate", "battery"]
	var at := Vector2(0, -8) if a.dir != 2 else Vector2(9 * side, -9)
	if not big:       # small things hang from one hand
		at = Vector2(8, -8) if a.dir == 0 else (Vector2(-8, -8) if a.dir == 1 else Vector2(3 * side, -8))
	var behind := a.dir == 1
	s.position = a.node.position + Vector2(0, -0.05 if behind else 0.05)
	s.offset += at + Vector2(0, -(int(a.cycle) % 4) / 2)
	s.scale = Vector2.ONE


# --------------------------------------------------------------------------
# Companions
# --------------------------------------------------------------------------
func _mate(w: World, m: Mate, alpha: float) -> void:
	var a := _actor(m, "mate", "char_" + m.id)
	var going := _step(a, m, alpha)
	var with_player := false
	# someone in hiding has to be found with the player's own eyes
	if m.mode != "hide":
		a.want = 1.0
	elif (_tick + m.id.hash()) % 7 == 0:
		a.want = 1.0 if m.pos.distance_to(w.player.pos) < 40.0 or w.sees(w.player.pos, m.pos, false) else 0.0
	a.clear = move_toward(a.clear, a.want, _dt * 4.0)
	_turn(a, m.face)
	if a.act == "shove" and a.act_t < 0.34:
		_turn(a, a.act_dir)
		_play(a, "shove", 1 if a.act_t < 0.03 else (2 if a.act_t < 0.18 else 3))
	elif m.mode == "ride":
		var cart: StageSet.Piece = _set.pieces.get("cart")
		if cart != null:
			with_player = w.player.grab == "cart"
			a.at = cart.node.position + Vector2.from_angle(w.cart().head) * Vector2(2.0, 1.2)
		_play(a, "sit", _loop(a, 1.6), 3.0, 0.4)
	elif m.mode == "push":
		_play(a, "push", int(a.cycle))
	elif w.flags.get("roll_who", "") == m.id:
		_play(a, "raise", mini(_loop(a, 9.0), 2))
	elif going:
		var fast := m.vel.length() > 78.0
		_play(a, "limp" if m.lame or m.mode == "lean" and m.id == "man" else ("run" if fast else ("sneak" if m.crouch else "walk")), int(a.cycle))
	elif m.mode == "seat":
		_turn(a, Vector2.UP if w.phase == "dawn" and not w.is_set("rolled") else Vector2.DOWN)
		_play(a, "sit", _loop(a, 1.2))
	elif m.mode == "work" or m.mode == "care" and _needs_care(w, m):
		_play(a, "work", _loop(a, 6.0))
	elif m.crouch or m.mode == "hide":
		_play(a, "sneak", 1)
	elif m.id == "man" and m.lame and m.pos.distance_to(w.anchor("man_bed")) < 14.0:
		_turn(a, Vector2.DOWN)
		_play(a, "sit", _loop(a, 1.2))
	elif w.phase == "day" and m.id != "man" and a.still > 5.0 and fposmod(a.still, 11.0) < 6.0:
		_play(a, "phone", _loop(a, 1.6))
	else:
		_play(a, "idle", _loop(a, 3.0))
	a.node.material = _mat_mover if with_player else (_mat_friend if a.clear > 0.99 else _mat_human)


static func _needs_care(w: World, m: Mate) -> bool:
	var man: Mate = w.mates.man
	return man.lame and man.ankle < 1.0 and man.pos.distance_to(m.pos) < 46.0


func ghosts(w: World, m: ShaderMaterial, corner: Vector2) -> void:
	## Tells the last shader where the player and their company are, so it can draw them through cover.
	var at := PackedVector4Array()
	var cell := PackedVector2Array()
	for id: String in ["player", "cen", "you", "man"]:
		var a: Actor = actors.get(id)
		if a == null:
			at.append(Vector4.ZERO)
			cell.append(Vector2.ZERO)
			continue
		var along: bool = id == "player" or (w.mates[id] as Mate).mode in ["follow", "lean", "push", "ride"]
		a.veil = move_toward(a.veil, 1.0 if along and a.node.visible and _set.hides(a.at) else 0.0, _dt * 7.0)
		var p := a.node.position + a.node.offset - corner
		at.append(Vector4(roundf(p.x), roundf(p.y), a.veil, 1.0 if a.node.flip_h else 0.0))
		cell.append(Vector2(a.node.frame_coords) * FRAME)
	m.set_shader_parameter("ghost", at)
	m.set_shader_parameter("ghost_cell", cell)


# --------------------------------------------------------------------------
# Infected
# --------------------------------------------------------------------------
func _sick(w: World, s: Sick, alpha: float) -> void:
	var a := _actor(s, "sick", "sick_c%d" % (s.look % 6))
	var going := _step(a, s, alpha)
	if (_tick + s.n) % 6 == 0 or a.t == 0.0:
		_look(w, s, a)
	a.clear = move_toward(a.clear, a.want, _dt * (6.0 if a.want > a.clear else 3.2))
	a.flat = move_toward(a.flat, a.want_flat, _dt * 5.0)
	a.tell = move_toward(a.tell, 0.0, _dt * 5.0)
	a.hit_t += _dt
	if s.beat > a.beat + 0.3:
		a.hit_t = 0.0
	a.beat = s.beat
	_turn(a, s.face)
	if a.act == "slump" and a.act_t < 1.1:
		_play(a, "stagger", 2)
		return
	match s.mode:
		"windup":
			# leans back, trembles harder and harder, and turns red
			var k := clampf(s.t / Tune.WINDUP, 0.0, 1.0)
			a.tell = 0.10 + 0.42 * k * (0.55 + 0.45 * sin(s.t * 46.0))
			a.jolt = Vector2(roundf(sin(s.t * 58.0) * (0.6 + k)), 0) - s.face * 2.0 * k
			_play(a, "windup", mini(int(k * 3.0), 2))
		"lunge":
			a.tell = 0.22
			_play(a, "lunge", mini(int(s.t / Tune.LUNGE * 3.0), 2))
		"recover":
			if s.t < 0.28:
				_play(a, "lunge", 2)
			else:
				_play(a, "idle", 2 + int(s.t * 5.0) % 3)
		"stagger":
			_play(a, "stagger", 0 if s.t < 0.10 else (1 if s.t < maxf(0.24, s.wait * 0.6) else 2))
		"alert":
			_play(a, "alert", 0 if s.t < 0.07 else (1 if s.t < 0.26 else 2))
		"gather":
			a.jolt.x = roundf(sin(_t * TAU * 1.0 + s.n) * 0.9)
			_play(a, "alert" if fposmod(s.t + s.n, 3.0) < 0.5 else "idle", _loop(a, 3.0))
		"bang":
			if going and s.beat > 0.4:
				_play(a, "walk", int(a.cycle))
			else:
				_play(a, "bang", 1 if a.hit_t < 0.09 else (2 if a.hit_t < 0.24 else (0 if s.beat < 0.24 else 3)))
		"chase":
			_play(a, "run" if going else "alert", int(a.cycle) if going else 2)
		_:
			if going:
				_play(a, "walk", int(a.cycle))
			else:
				_play(a, "idle", _loop(a, 3.4) + s.n)


func _look(w: World, s: Sick, a: Actor) -> void:
	## Fades instead of popping. On the glass, with the lamp lit behind the player, only an
	## outline shows. The street is seen through the bars of the gate.
	var on := w.shows(s)
	var flat := false
	if on and w.is_set("base_lamp") and w.campus.in_zone(w.player.pos, "base"):
		flat = not w.sees(w.player.pos, s.pos, false)
	elif not on and s.group == "street":
		on = w.player.pos.distance_to(s.pos) < 420.0 and w.sees(w.player.pos, (w.doors.gate as Door)._mid + Vector2(-14, 0), false)
	a.want = 1.0 if on else 0.0
	if on:
		a.want_flat = 1.0 if flat else 0.0
		if a.clear < 0.05:
			a.flat = a.want_flat


func _show_tells(w: World) -> void:
	var i := 0
	for s in w.sick:
		if i < _tells.size() and s.mode == "windup" and actors.has(s.id):
			var a: Actor = actors[s.id]
			if a.node.visible and a.clear > 0.5:
				var r := Rect2(Vector2(a.node.frame_coords) * FRAME, FRAME)
				var e := _tells[i]
				e.visible = true
				e.texture = a.node.texture
				e.region_rect = r.grow(1.0)
				e.offset = a.node.offset - Vector2.ONE
				e.flip_h = a.node.flip_h
				e.position = a.node.position + Vector2(0, 0.2)
				e.set_instance_shader_parameter("region", Color(r.position.x, r.position.y, r.size.x, r.size.y))
				i += 1
	while i < _tells.size():
		_tells[i].visible = false
		i += 1


# --------------------------------------------------------------------------
# Festival visitors
# --------------------------------------------------------------------------
func _passer(w: World, q: Passer, alpha: float) -> void:
	var a := _actor(q, "passer", "crowd_c%d" % (q.look % 6))
	var going := _step(a, q, alpha)
	a.clear = 1.0
	_turn(a, q.face)
	if going:
		_play(a, "run" if q.vel.length() > 80.0 else "walk", int(a.cycle))
		return
	var sp := w.speaker()
	var near := sp.playing and q.pos.distance_to(sp.pos) < 200.0
	if near:
		# half of them cannot keep still
		var bob := absf(sin((sp.song * 2.0 + (q.id.hash() % 3) * 0.08) * PI)) * (2.4 if q.id.hash() % 2 == 0 else 1.0)
		_play(a, "idle" if q.id.hash() % 3 else "work", _loop(a, 5.0), bob if light_music() else 0.0)
	elif q.helper and w.is_set("tested") == false:
		_play(a, "work", _loop(a, 4.0))
	else:
		_play(a, "idle", _loop(a, 2.6) + q.id.hash() % 4)


func light_music() -> bool:
	return _light.level > 0.15


# --------------------------------------------------------------------------
# Events
# --------------------------------------------------------------------------
func event(e: Dictionary, w: World) -> void:
	var at: Vector2 = e.pos
	match e.e:
		"step":
			# bring the cycle onto its contact frame at every footfall
			var a: Actor = actors.get(e.who)
			if a != null and a.anim in STRIDE:
				var k := roundf(a.cycle / 4.0) * 4.0
				if absf(k - a.cycle) < 1.3:
					a.cycle = k
		"shove_hit":
			_struck(w, at, 46.0, 1.0, e.dir)
		"mate_shove":
			var a: Actor = actors.get(e.who)
			if a != null:
				a.act = "shove"
				a.act_t = 0.0
				a.act_dir = e.dir
			_struck(w, at, 40.0, 0.7, e.dir)
		"hurt":
			var a: Actor = actors.get("player")
			if a != null:
				a.flash = 1.0
				a.squash = 0.8
		"mate_hurt":
			var a: Actor = actors.get(e.who)
			if a != null:
				a.flash = 1.0
				a.squash = 0.8
		"tired":
			var a: Actor = actors.get("sick_%d" % int(e.n))
			if a != null:
				a.act = "slump"
				a.act_t = 0.0
				a.squash = 0.5
		"thud":
			for s in w.sick:
				if s.pos.distance_to(at) < 3.0 and actors.has(s.id):
					actors[s.id].squash = 1.0
		"windup":
			var a: Actor = actors.get("sick_%d" % int(e.n))
			if a != null:
				a.squash = 0.6


func _struck(w: World, at: Vector2, reach: float, power: float, dir: Vector2) -> void:
	for s in w.sick:
		if s.delay <= 0.0 and s.mode == "stagger" and s.t < 0.06 and s.pos.distance_to(at) < reach and actors.has(s.id):
			var a: Actor = actors[s.id]
			a.flash = power
			a.squash = power
			a.jolt = dir * 3.0 * power
