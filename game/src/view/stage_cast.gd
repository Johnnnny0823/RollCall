class_name StageCast
extends RefCounted
## Everybody on two feet. Picks animation, direction and frame from the simulation, steps
## walk cycles by distance so feet do not slide, and fades out the infected nobody can see.

const FRAME := Vector2(32, 42)
const FEET := Vector2(16, 38)
## Pixels of ground covered by one frame of each cycle.
const STRIDE := {"walk": 4.5, "run": 6.0, "sneak": 3.5, "push": 5.0, "limp": 4.5, "carry": 4.5}
const LOW := 12                     ## px by which somebody on the ground sorts further back
## Where the hand with the weapon is in each frame, from the feet: seen from the front (from
## behind it is the same on the other side), and from the side.
const FIST := {
	"walk": [[[-7, -8], [-7, -8], [-7, -10], [-7, -10], [-7, -10], [-7, -10], [-7, -10], [-7, -9]], [[-5, -9], [-4, -9], [-1, -10], [1, -10], [2, -9], [1, -9], [0, -10], [-3, -10]]],
	"run": [[[-7, -7], [-7, -8], [-7, -10], [-7, -10], [-7, -10], [-7, -10], [-7, -10], [-7, -8]], [[-7, -10], [-5, -10], [0, -11], [8, -11], [9, -10], [6, -10], [0, -11], [-5, -11]]],
	"idle": [[[-7, -10], [-7, -9], [-7, -9], [-7, -10]], [[-1, -10], [-1, -9], [-1, -9], [-1, -10]]],
	"sneak": [[[-5, -9]], [[3, -10]]],
	"any": [[[-7, -9]], [[1, -10]]],
}
## How a weapon is carried: its angle from the front, where up is -PI / 2, and from the side.
const SLOPE := {"mop": [-1.96, -0.60], "bat": [-2.05, -0.72], "spike": [-2.05, -0.72], "spear": [-1.86, -0.34], "pole": [-1.80, -0.30], "ext": [0.0, 0.0]}


## What to show when a sheet has no such movement: the next best one, and so on.
const INSTEAD := {
	"read": "work", "guitar": "sit", "dance": "work", "lift": "work", "floor": "sit", "towel": "idle", "play": "sit", "wash": "work",
	"wail": "alert", "pant": "stagger", "knock": "bang", "bang": "work", "cower": "crouch", "crouch": "sneak", "peek": "alert", "alert": "idle", "fall": "lie", "lie": "down", "down": "sit", "sit": "idle",
	"rise": "stagger", "stagger": "hurt", "hurt": "idle", "feed": "eat", "eat": "work", "work": "idle", "windup": "alert", "lunge": "run", "run": "walk", "sneak": "sit",
	"limp": "walk", "push": "walk", "carry": "walk", "shove": "work", "throw": "work", "raise": "idle", "phone": "idle", "walk": "idle",
}
const LYING := ["down", "fall", "feed", "rise"]        ## these are drawn from one side only
const FPS := {"read": 0.8, "eat": 2.2, "guitar": 5.0, "dance": 6.0, "lift": 3.0, "floor": 0.9, "lie": 0.8, "towel": 1.4, "play": 2.6, "wash": 3.0, "idle": 2.8, "work": 5.0, "knock": 7.0, "peek": 1.6, "cower": 3.0, "feed": 4.0, "phone": 1.6, "sit": 1.4, "bang": 6.0, "alert": 5.0, "windup": 5.0, "lunge": 8.0, "raise": 6.0, "wail": 7.0, "pant": 3.4}
const BITE := 0.17                  ## seconds the leap onto somebody takes in the picture
const TURNING := 0.34               ## how long they still look alive once they begin to move
const RISE := 1.6                   ## seconds the simulation gives them to get up
const DEEP := 7.0                   ## px of somebody that stand below the surface of shallow water
const FAR := 90.0                   ## px beyond the picture at which nobody is looked after any more


class Actor:
	var id := ""
	var rows := 99                  ## how many the sheet really has
	var kind := ""
	var sheet := ""                 ## key into Art.anims
	var raised := 0.0               ## px above the floor, asleep in a bunk
	var deep := 0.0                 ## px of them that are under water
	var sunk := 0.0                 ## the same as drawn: whole px, and none while they lie
	var node: Sprite2D
	var mirror: Sprite2D
	var spot: Sprite2D
	var cover: Sprite2D             ## the sheet somebody has laid over them
	var breed := ""                 ## what kind of infected the sheet was chosen for
	var hold: Sprite2D              ## what they carry
	var fist: Sprite2D              ## the weapon in the player's hand
	var casts: Array[Sprite2D] = []
	var at := Vector2.ZERO          ## feet, as drawn
	var anim := ""                  ## the movement they are shown in
	var asked := ""                 ## the one that was wanted
	var def := {}                   ## its entry in Art.anims
	var cycle := 0.0
	var walked := 0.0
	var still := 1.0                ## seconds since they last moved
	var t := 0.0                    ## seconds in this animation
	var dir := 0
	var left := false
	var slip := Vector2.ZERO        ## how far the picture is behind a sudden step in the simulation
	var keep := 0.0                 ## seconds for which they still show that side
	var turned := false             ## drawn the other way round: the wall is on their left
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
	var low := 0                    ## LOW while on the ground
	var shine := 0.0                ## extra light, for whoever has to be found in the dark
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
var _calls: Array[Sprite2D] = []    ## outlines of companions who are down
var _tick := 0
var _t := 0.0
var _dt := 0.0
var _seen := Rect2()
var _wide := Rect2()
var _last := Vector2.INF
var _missing := {}
var _popping := false               ## bodies that begin to exist right here do fade in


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
	var warm := StageSet.material("edge", {"ink": Color(1.0, 0.80, 0.46)})
	for i in 7:
		var e := Sprite2D.new()
		e.centered = false
		e.region_enabled = true
		e.material = red if i < 3 else warm
		e.visible = false
		_stage.add_child(e)
		(_tells if i < 3 else _calls).append(e)


func reset() -> void:
	for a: Actor in actors.values():
		_free(a)
	actors.clear()


func _free(a: Actor) -> void:
	for n: Node in [a.node, a.mirror, a.spot, a.hold, a.fist, a.cover]:
		if n != null:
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
		var tex := _skin(skin, a.sheet, b.id.hash())
		a.rows = int(tex.get_height() / FRAME.y)
		a.node = _sprite(tex, _stage, _mat_sick if kind == "sick" else _mat_human)
		a.mirror = _sprite(tex, _wet, _set.mat_mirror)
		a.mirror.scale.y = -1.0
		a.spot = _set.spot(b.pos, 18, 7, 0.40)
		a.hold = Sprite2D.new()
		a.hold.visible = false
		_stage.add_child(a.hold)
		if kind == "player":
			a.fist = Sprite2D.new()
			a.fist.visible = false
			a.fist.material = _mat_mover
			_stage.add_child(a.fist)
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


static func skin_of(b: Body, kind := "") -> String:
	## Name of the sheet for a visitor or an infected.
	if b is Sick:
		if (b as Sick).role == "seven" and kind == "runner":
			return "sick_seven"
		return "sick_" + (kind if kind != "" else ((b as Sick).role if (b as Sick).role != "" else "c%d" % (b as Sick).look))
	var q := b as Passer
	return "crowd_" + (q.role if q.role != "" else "c%d" % q.look)


func _dress(a: Actor, skin: String, sheet: String, m: Material) -> void:
	## Other clothes for somebody who is already there.
	a.sheet = sheet
	var tex := _skin(skin, sheet, a.id.hash())
	a.rows = int(tex.get_height() / FRAME.y)
	for s: Sprite2D in [a.node, a.mirror]:
		s.frame = 0
		s.texture = tex
		s.vframes = a.rows
	a.node.material = m
	a.asked = ""
	a.anim = ""
	a.drawn = []


func _became(who: String, n: int) -> void:
	## The one who was bitten stands up as one of them: the same actor goes on, so nothing can blink.
	var a: Actor = actors.get(who)
	var id := "sick_%d" % n
	if a == null or actors.has(id):
		return
	actors.erase(who)
	a.id = id
	a.kind = "sick"
	a.act = "turning"
	a.clear = 1.0
	a.want = 1.0
	actors[id] = a


func _skin(want: String, kind: String, salt: int) -> Texture2D:
	## A named person whose own clothes are not drawn yet borrows some.
	if not ResourceLoader.exists("res://assets/art/%s.png" % want) and want.get_slice("_", 1).trim_prefix("c").is_valid_int():
		var look := want.get_slice("_", 1).trim_prefix("c").to_int()
		return _art.sheet("%s_c%d" % [want.get_slice("_", 0), look % 6])
	if ResourceLoader.exists("res://assets/art/%s.png" % want):
		return _art.sheet(want)
	if not _missing.has(want):
		_missing[want] = true
		push_warning("no sheet %s" % want)
	return _art.sheet("sick_c%d" % (salt % 6) if kind == "sick" else ("crowd_c%d" % (salt % 6) if kind == "crowd" else "char_player"))


static func able(sheet: String, anim: String, rows := 99) -> String:
	## The movement itself, or what comes closest among those this sheet has.
	var all: Dictionary = Art.anims[sheet]
	var n := anim
	for i in 9:
		if all.has(n) and int(all[n].row) + int(all[n].dirs) <= rows:
			return n
		n = INSTEAD.get(n, "idle")
	return "idle"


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
func frame(w: World, alpha: float, dt: float, seen: Rect2, here: int) -> void:
	_tick += 1
	_t += dt
	_dt = dt
	_seen = seen
	_wide = seen.grow(FAR)
	_popping = _dt > 0.0 and _moved(seen)
	_player(w, alpha)
	for id: String in w.mates:
		_mate(w, w.mates[id], alpha)
	for s in w.sick:
		if s.delay <= 0.0 and _wide.has_point(s.pos):
			_sick(w, s, alpha)
	for s in w.fallen:
		if _wide.has_point(s.pos):
			_fallen(w, s, alpha)
	for q in w.crowd:
		if q.gone or not _wide.has_point(q.pos):
			continue
		var a: Actor = actors.get(q.id)
		if a != null and not a.shown and not _seen.has_point(q.pos):      # ready beside the picture; nothing to draw yet
			a.tick = _tick
			a.at = q.pos
			a.walked = q.walked
			continue
		_passer(w, q, alpha)
	for q in w.lying:
		if _wide.has_point(q.pos):
			_lies(w, q, alpha)
	for id: String in actors.keys():
		var a: Actor = actors[id]
		if a.tick != _tick:
			_free(a)
			actors.erase(id)
	_show_tells(w)


func _moved(seen: Rect2) -> bool:
	## True while the picture stays about where it was: whoever is new now came into being here.
	var from := _last
	_last = seen.get_center()
	return from.distance_to(_last) < 24.0


static func _wades(campus: Campus, p: Vector2) -> bool:
	## In the water with both feet. On its edge the picture is already grass and stones.
	for d: Vector2 in [Vector2(0, 10), Vector2(-7, 2), Vector2(7, 2)]:
		if not campus.wet(p + d):
			return false
	return campus.shallow[campus.cell_index(p)] == 1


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
	var campus := _set.campus
	a.deep = move_toward(a.deep, DEEP if _wades(campus, b.pos) else 0.0, _dt * 60.0)
	return a.still < 0.07


func _turn(a: Actor, f: Vector2) -> void:
	## Four directions out of a free angle, sticky near the diagonals.
	if a.keep > 0.0:
		a.keep -= _dt
		return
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
	if a.asked != anim:
		a.asked = anim
		anim = able(a.sheet, anim, a.rows)
		a.def = Art.anims[a.sheet][anim]
		if a.anim != anim:
			a.anim = anim
			a.t = 0.0
	var def := a.def
	var visible := a.clear > 0.01 and _seen.has_point(a.at)
	if not visible:
		if a.shown:
			a.shown = false
			a.drawn = []
			for n: Sprite2D in [a.node, a.spot, a.mirror, a.casts[0], a.casts[1]]:
				n.visible = false
			if a.cover != null:
				a.cover.visible = false
		return
	a.shown = true
	var dir := a.dir if int(def.dirs) > 1 else 0
	var cell := Vector2i(posmod(frame_n, int(def.n)), int(def.row) + dir)
	var flip := a.left and (dir == 2 or int(def.dirs) == 1) or a.turned and dir != 2
	var foot := a.at.round()
	var off := -FEET + a.jolt.round() - Vector2(0, roundf(lift))
	off.y += a.low - a.raised
	var sunk := roundf(a.deep) if a.low == 0 and lift < 2.0 else 0.0
	off.y += sunk
	var film: bool = _light.env.film > 0.0 and lift < 2.0 and a.low == 0 and sunk == 0.0
	var now := [cell, flip, foot, off, sort, a.squash, a.clear, a.flash, a.flat, a.tell, film, _set.lamps, a.shine]
	if now == a.drawn:
		return                 # most people stand on the same texel for several frames
	a.drawn = now
	var s := a.node
	s.visible = true
	a.spot.visible = lift < 2.0 and sunk == 0.0
	a.mirror.visible = film
	s.frame_coords = cell
	s.flip_h = flip
	s.position = foot + Vector2(0, sort - a.low) + Vector2(0, (3.0 if a.raised > 0.0 else 0.0))
	s.offset = off - Vector2(0, 3.0 if a.raised > 0.0 else 0.0)
	s.scale = Vector2(1.0 + a.squash * 0.10, 1.0 - a.squash * 0.16)
	s.modulate.a = a.clear
	var fx := Color(a.flash, a.flat, a.tell, a.shine)
	if fx != a.fx:
		a.fx = fx
		s.set_instance_shader_parameter("fx", fx)
	var way := _lamp_side(foot)
	if flip:
		way.x = -way.x
	if way != a.way or sunk != a.sunk:
		a.way = way
		a.sunk = sunk
		s.set_instance_shader_parameter("lamp_way", Color(way.x, way.y, sunk, 0.0))
	a.spot.position = foot + Vector2(0, -1)
	a.spot.texture = _art.oval(18, 7, 0.40) if a.low == 0 else _art.oval(30, 11, 0.40)
	a.spot.offset = Vector2(-9, -3) if a.low == 0 else Vector2(-15, -11)
	a.spot.modulate.a = a.clear
	if a.mirror.visible:
		a.mirror.frame_coords = cell
		a.mirror.flip_h = flip
		a.mirror.position = foot
		a.mirror.offset = off
		a.mirror.modulate.a = a.clear
	_set.throw_shadows(a.casts, s, foot, 34.0, false, a.clear * (1.0 - a.flat) if a.low == 0 and sunk == 0.0 else 0.0)


func _lamp_side(foot: Vector2) -> Vector2:
	## Eight directions, so the lit edge is always exactly one texel wide.
	if _light.fire_power > 0.08 and foot.distance_squared_to(_light.fire_at) < 190.0 * 190.0:
		var d := (_light.fire_at - foot).normalized()
		return Vector2(signf(d.x) if absf(d.x) > 0.38 else 0.0, signf(d.y) if absf(d.y) > 0.38 else 0.0)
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
		a.at = a.at.lerp((Eve.BED if w.phase == "eve" else w.anchor("bedroll")) + Vector2(1, 0), smoothstep(0.0, 1.0, a.lie))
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
	elif p.swing_t > 0.0:
		# both hands on it: back, through, and slowly home
		_turn(a, p._shove_dir)
		var e := _swung(w, 1.0)
		var m := _weapon(w)
		_play(a, "shove", 1 if e < m.land * 0.62 else (2 if e < m.land + 0.12 else (3 if e < m.time - 0.10 else 0)))
	elif p.shove_t > 0.0:
		var e := Tune.SHOVE_TIME - p.shove_t
		_play(a, "shove", 1 if e < 0.05 else (2 if e < 0.18 else (3 if e < 0.27 else 0)))
	elif p.spraying:                  # leaning into it with both hands
		a.jolt = -p.face * (0.6 if fposmod(_t, 0.10) < 0.05 else 0.0)
		_play(a, "shove", 2)
	elif p.throw_t > 0.0:
		var e := 0.36 - p.throw_t
		_play(a, "throw", 1 if e < 0.04 else (2 if e < 0.18 else 3))
	elif p.grab != "":
		_play(a, "push", int(a.cycle))
	elif p.brace != "":
		_play(a, "push", 0)
	elif p.busy != "":
		if p.busy in ["eat", "cold", "breakfast", "sleep", "bread"]:
			_play(a, "sit", _loop(a, 3.0))
		else:
			_play(a, "work", _loop(a, 7.0))
	elif load in ["crate", "battery", "baby_held"]:
		_play(a, "carry", int(a.cycle) if going else 0)
	elif going:
		_play(a, "sneak" if p.sneak else ("run" if p.running else "walk"), int(a.cycle))
	elif p.sneak:
		_play(a, "sneak", 1)
	else:
		_play(a, "idle", _loop(a, 3.2))
	_carry(a, load, _mat_mover)
	_wield(w, a, alpha)


func _load(w: World) -> String:
	## The crate takes both arms. Anything else is only in the hands while no weapon is; then
	## it stays in the bag.
	if w.player.cradle:
		return "baby_held"
	if w.held("crate") != null:
		return "crate"
	if Act.armed(w) != null:
		return ""
	for k: String in ["battery", "kit", "boom", "mega", "flash", "ring", "can"]:
		if w.held(k) != null:
			return k
	return ""


func _carry(a: Actor, what: String, m: Material) -> void:
	var s := a.hold
	s.visible = what != "" and a.node.visible and a.anim in ["idle", "walk", "run", "sneak", "carry", "work"]
	if not s.visible:
		return
	_art.dress(s, {"crate": "bread_crate", "ring": "thing_ring", "boom": "thing_boom", "mega": "thing_mega", "flash": "thing_flash"}.get(what, what))
	s.material = m
	var side := -1.0 if a.left else 1.0
	var big := what in ["crate", "battery", "baby_held"]
	var at := Vector2(0, -8) if a.dir != 2 else Vector2(9 * side, -9)
	if what == "baby_held":           # held against the chest
		at = Vector2(0, -7) if a.dir != 2 else Vector2(6 * side, -7)
	if not big:       # small things hang from one hand
		at = Vector2(8, -8) if a.dir == 0 else (Vector2(-8, -8) if a.dir == 1 else Vector2(3 * side, -8))
	var behind := a.dir == 1
	s.position = a.node.position + Vector2(0, -0.05 if behind else 0.05)
	s.offset += at + Vector2(0, a.sunk - (int(a.cycle) % 4) / 2)
	s.scale = Vector2.ONE


static func _weapon(w: World) -> Dictionary:
	## A stick that broke on the last blow leaves the arms to finish the move without it.
	var th := Act.armed(w)
	return Items.WEAPON.get(th.kind if th != null else "mop")


static func _swung(w: World, alpha: float) -> float:
	## Seconds since the swing began.
	return _weapon(w).time - w.player.swing_t + (alpha - 1.0) * Tune.DT


static func turned(dir: Vector2) -> float:
	## Which way round a swing goes: over the shoulder and down for the picture's right and
	## left, from the right hand across for the other two.
	return -1.0 if absf(dir.x) > absf(dir.y) and dir.x > 0.0 else 1.0


func _wield(w: World, a: Actor, alpha: float) -> void:
	## The weapon in the fist. Its node stands where the feet are, so that it is lit and sorted
	## like the body; the offset brings the grip to the hand and undoes the turn.
	var p := w.player
	var th := Act.armed(w)
	var s := a.fist
	s.visible = th != null and a.node.visible and p.hp > 0 and p.grab == "" and p.brace == "" and p.busy == "" and a.lie <= 0.0 and not w.is_set("resting")
	if not s.visible:
		return
	var side := a.dir == 2
	var hands: Array = FIST.get(a.anim, FIST.any)[1 if side else 0]
	var at: Array = hands[a.node.frame_coords.x % hands.size()]
	var grip := Vector2(at[0], at[1])
	var angle: float = SLOPE[th.kind][1 if side else 0]
	if a.dir == 1 or side and a.left:       # seen from behind, or facing left: the mirror image
		grip.x = -grip.x
		angle = PI - angle
	if p.swing_t > 0.0:
		var e := _swung(w, alpha)
		var m: Dictionary = Items.WEAPON[th.kind]
		var d := p._shove_dir
		var turn := 0.0
		var arms := 0.0                 # how far they are stretched
		var back: float = m.land * 0.62
		var past: float = m.land + 0.05
		if th.kind in ["spear", "pole"]:
			arms = lerpf(0.6, -0.4, clampf(e / back, 0.0, 1.0)) if e < back else lerpf(-0.4, 1.6, clampf((e - back) / (m.land - back), 0.0, 1.0))
		elif e < back:
			var k := sin(clampf(e / back, 0.0, 1.0) * PI * 0.5)
			turn = lerpf(1.0, 2.15, k)
			arms = lerpf(0.6, 0.2, k)
		else:
			var k := clampf((e - back) / (past - back), 0.0, 1.0)
			turn = lerpf(2.15, -1.2, k)
			arms = lerpf(0.2, 1.0, minf(1.0, k * 1.6))
		var out := Vector2(0, -12 if side else (-13 if a.dir == 1 else -10)) + d * Vector2(9, 8 if th.kind in ["spear", "pole"] else 4) * arms
		var home := maxf(1.0 - e / 0.06, smoothstep(m.time - 0.14, m.time, e))      # out of the way it is carried, and back
		angle = lerp_angle(d.angle() + turn * turned(d), angle, home)
		grip = out.lerp(grip, home)
	grip = grip.round()
	if th.kind == "ext":
		_bottle(p, a, s, angle, grip)
		return
	_art.dress(s, "held_" + th.kind)
	var flip := -1.0 if cos(angle) < 0.0 else 1.0        # its bright side stays up
	var un := grip.rotated(-angle)
	s.offset += Vector2(un.x, un.y * flip)
	s.rotation = angle
	s.scale = Vector2(1.0, flip)
	s.position = a.node.position + Vector2(0, (-0.05 if a.dir == 1 else 0.05) + a.sunk)


func _bottle(p: Player, a: Actor, s: Sprite2D, angle: float, grip: Vector2) -> void:
	## An extinguisher hangs upright from one hand, is held in front while it sprays, and is swung by its neck.
	_art.dress(s, "thing_ext")
	s.scale = Vector2(-1.0 if a.left else 1.0, 1.0)
	s.rotation = 0.0
	if p.swing_t > 0.0:
		s.rotation = angle + PI * 0.5
		s.scale = Vector2.ONE
		s.offset = grip.rotated(-s.rotation) + Vector2(-7, -13)
	elif p.spraying:
		var out := p.face * Vector2(12, 7)
		s.offset += Vector2(out.x * s.scale.x, out.y + 2.0).round()
	else:
		s.offset += Vector2(grip.x * s.scale.x, grip.y + 10.0).round()
	s.position = a.node.position + Vector2(0, -0.05 if a.dir == 1 else 0.05)


# --------------------------------------------------------------------------
# Companions
# --------------------------------------------------------------------------
func _mate(w: World, m: Mate, alpha: float) -> void:
	var a := _actor(m, "mate", "char_" + m.id)
	var going := _step(a, m, alpha)
	a.hit_t += _dt
	var with_player := false
	# someone in hiding has to be found with the player's own eyes
	if m.mode != "hide":
		a.want = 1.0
	elif (_tick + m.id.hash()) % 7 == 0:
		a.want = 1.0 if m.pos.distance_to(w.player.pos) < 40.0 or w.sees(w.player.pos, m.pos, false) else 0.0
	a.clear = move_toward(a.clear, a.want, _dt * 4.0)
	if not m.up():
		_down(m, a)
		return
	a.low = 0
	a.shine = 0.0
	a.flat = 0.0
	var bunk := Eve.bunk(w, m.id)
	a.raised = 0.0
	if not bunk.is_empty():
		a.at = bunk[0]
		a.raised = bunk[1]
		_play(a, "down", int(_t * 0.6 + m.id.hash() % 3))
		return
	_turn(a, m.face)
	if w.phase == "eve" and m.id == "yang" and int(Eve.state(w).step) == Eve.AWAKE:
		_play(a, "sit", 0)
	elif a.act == "rise" and a.act_t < 0.4 and not going:
		_play(a, "sneak", 1)
	elif a.act == "shove" and a.act_t < 0.34:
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
	elif m.mode == "hold" and not going:       # shoulder to the door; every blow on it goes through them
		a.jolt += m.face * (0.5 + 0.5 * sin(_t * 9.0 + m.id.hash() % 7)) * 0.4
		_play(a, "push", 1 if a.hit_t < 0.10 else (2 if a.hit_t < 0.22 else 0))
	elif w.flags.get("roll_who", "") == m.id:
		_play(a, "raise", mini(_loop(a, 9.0), 2))
	elif going:
		var fast := m.vel.length() > 78.0
		_play(a, "limp" if m.lame or m.mode == "lean" and m.id == "man" else ("run" if fast else ("sneak" if m.crouch else "walk")), int(a.cycle))
	elif m.mode == "seat":
		_turn(a, Vector2.UP if w.phase == "dawn" and not w.is_set("rolled") else Vector2.DOWN)
		_play(a, "sit", _loop(a, 1.2))
	elif m.mode in ["work", "tend"] or m.mode == "care" and _needs_care(w, m):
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


func _down(m: Mate, a: Actor) -> void:
	## On the ground and breathing, shorter as it runs out; or not breathing any more.
	var gone := m.mode == "dead"
	a.left = m.face.x < 0.0
	a.node.material = _mat_friend if a.clear > 0.99 else _mat_human
	if a.act == "fall" and a.act_t < 0.14:
		a.low = 0
		_play(a, "hurt", 0)
		return
	a.low = LOW
	a.flat = move_toward(a.flat, 0.20 if gone else 0.0, _dt * 0.4)
	a.shine = move_toward(a.shine, 0.0 if gone else 0.16, _dt * 0.4)
	var pace := 1.5 if m.bleed < 25.0 else 2.6
	_play(a, "down", 1 if gone or fposmod(_t, pace) > pace * 0.42 else 0)


static func _needs_care(w: World, m: Mate) -> bool:
	var man: Mate = w.mates.man
	return man.lame and man.ankle < 1.0 and man.pos.distance_to(m.pos) < 46.0


func ghosts(w: World, m: ShaderMaterial, corner: Vector2) -> void:
	## Tells the last shader where the player and their company are, so it can draw them through cover.
	var at := PackedVector4Array()
	var cell := PackedVector2Array()
	for id: String in ["player", "cen", "you", "man", "yang"]:
		var a: Actor = actors.get(id)
		if a == null:
			at.append(Vector4.ZERO)
			cell.append(Vector2.ZERO)
			continue
		var along: bool = id == "player" or (w.mates[id] as Mate).mode in ["follow", "lean", "push", "ride", "down"]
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
	var new := not actors.has(s.id)
	var a: Actor = actors[s.id] if not new else _actor(s, "sick", skin_of(s, s.kind))
	a.tick = _tick
	if a.breed != s.kind or a.act == "turning" and (s.mode != "rise" or s.t > TURNING):
		if a.act == "turning":
			a.act = ""
		if not new:
			_dress(a, skin_of(s, s.kind), "sick", _mat_sick)
		a.breed = s.kind
	var was := a.at
	var going := _step(a, s, alpha)
	if (_tick + s.n) % 6 == 0 or a.t == 0.0 or new:
		_look(w, s, a)
		if s.pos.y < 66.0 and w.campus.in_zone(s.pos, "city_e"):        # out of the dark at the end of the street
			a.want = minf(a.want, smoothstep(18.0, 62.0, s.pos.y))
	if new and (not _popping or s.role != "" or s.mode == "rise" or w.flags.has("cut")):
		# the picture came to them and they were there all the time, or somebody turned in plain sight
		a.clear = a.want
	a.low = LOW if s.mode in ["rise", "feed"] and s.mode in Art.anims.sick else 0
	a.clear = move_toward(a.clear, a.want, _dt * (6.0 if a.want > a.clear else 3.2))
	a.flat = move_toward(a.flat, a.want_flat, _dt * 5.0)
	a.tell = move_toward(a.tell, 0.0, _dt * 5.0)
	a.hit_t += _dt
	if s.beat > a.beat + 0.3:
		a.hit_t = 0.0
	a.beat = s.beat
	if s.blind > 0.0:                 # white all over, and slowly less so
		a.flash = maxf(a.flash, 0.50 * smoothstep(0.0, 1.2, s.blind))
	_turn(a, s.face)
	if a.act == "slump" and a.act_t < 1.1:
		_play(a, "stagger", 2)
		return
	match s.mode:
		"act":
			if going and s.anim in ["idle", "walk", "run", "alert"] or s.going and going:
				_play(a, "run" if s.vel.length() > 80.0 else "walk", int(a.cycle))
			else:
				_act(a, s.anim, s.n)
		"rise":
			# lies there, twitches, and gets up too fast
			var k := clampf(s.t / RISE, 0.0, 1.0)
			var n: int = Art.anims.sick[able("sick", "rise", a.rows)].n
			if a.act == "turning":           # still in the clothes and the colour of a living person
				a.left = s.face.x < 0.0
				a.low = LOW
				a.jolt.x = roundf(sin(_t * 41.0 + s.n)) if fposmod(s.t, 0.16) < 0.08 and s.t > 0.12 else 0.0
				_play(a, "down", 1)
				return
			a.left = s.face.x < 0.0
			a.dir = 2                        # and goes on facing the side it got up to
			a.keep = 0.35
			a.low = LOW if k < 0.75 else 0
			a.jolt.x = roundf(sin(_t * 41.0 + s.n)) if k < 0.45 and fposmod(_t * 1.7 + s.n * 0.3, 1.0) < 0.35 else a.jolt.x
			_play(a, "rise", mini(int(maxf(0.0, k - 0.30) / 0.70 * n), n - 1))
		"feed":
			if s.t < BITE:               # the simulation is there in one step; the picture leaps
				if a.anim != "lunge" and not new:
					a.slip = was - a.at
				a.slip *= exp(-_dt * 22.0)
				a.at += a.slip
				a.low = 0
				_play(a, "lunge", mini(int(s.t / BITE * 3.0), 2))
				return
			a.jolt.y = 1.0 if fposmod(_t * 2.3 + s.n * 0.4, 1.0) < 0.25 else 0.0
			_play(a, "feed", _loop(a, FPS.feed))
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
		"ablaze":                            # runs without knowing where, arms wide
			a.jolt.x = roundf(sin(_t * 37.0 + s.n) * 0.8)
			if fposmod(_t * 1.9 + s.n * 0.37, 1.0) < 0.30:
				_play(a, "stagger", 1)
			else:
				_play(a, "run", int(a.cycle))
		"dazed":                             # hands before the face
			a.jolt.x = roundf(sin(s.t * 21.0 + s.n) * 0.6)
			_play(a, "knock" if a.dir == 2 else "windup", _loop(a, 5.0))
		"wail":
			var n: int = Art.anims.sick[able("sick", "wail", a.rows)].n
			a.dir = 0                        # it screams at everybody
			a.jolt.x = roundf(sin(_t * 70.0)) if s.t > 0.6 and s.t < 2.0 else 0.0
			_play(a, "wail", mini(int(s.t * 5.0), n - 1) if s.t < 0.6 else maxi(0, n - 1 - int(_t * 9.0) % 2))
		"pant":
			_play(a, "pant", _loop(a, FPS.pant))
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


func _fallen(w: World, s: Sick, alpha: float) -> void:
	## Put down for good. They fall away from the blow, stay there, and sink into the dark.
	var new := not actors.has(s.id)
	var a: Actor = actors[s.id] if not new else _actor(s, "sick", skin_of(s, s.kind))
	a.tick = _tick
	_step(a, s, alpha)
	a.want = 1.0 if _in_sight(w, s.pos, a, s.n) else 0.0
	a.clear = a.want if new else move_toward(a.clear, a.want, _dt * 6.0)
	a.tell = 0.0
	if a.act == "fall" and a.act_t < 0.12:
		_turn(a, s.face)
		_play(a, "stagger", 1)
		return
	a.left = s.face.x < 0.0
	a.low = LOW
	a.flat = move_toward(a.flat, 0.26, _dt * 0.6)
	_play(a, "down", 0 if a.act == "fall" and a.act_t < 0.22 else 1, 3.0 if a.act == "fall" and a.act_t < 0.17 else 0.0)


func _look(w: World, s: Sick, a: Actor) -> void:
	## Fades instead of popping. At night whoever is behind glass is only an outline; by day the
	## windows of the room show them plainly. The street is seen through the bars of the gate.
	var on := w.shows(s)
	var flat := false
	if on and w.phase in ["night", "siren"] and not w.eye().is_finite():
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
				_ring(_tells[i], a)
				i += 1
	while i < _tells.size():
		_tells[i].visible = false
		i += 1
	i = 0
	for m: Mate in w.mates.values():       # whoever can still be helped up
		var e := _calls[i]
		i += 1
		var a: Actor = actors.get(m.id)
		e.visible = false
		if m.mode == "down" and a != null and a.node.visible and a.low > 0:
			_ring(e, a)
			e.modulate.a = 0.42 + 0.34 * sin(_t * (6.4 if m.bleed < 25.0 else 3.2))


func _ring(e: Sprite2D, a: Actor) -> void:
	var r := Rect2(Vector2(a.node.frame_coords) * FRAME, FRAME)
	e.visible = true
	e.texture = a.node.texture
	e.region_rect = r.grow(1.0)
	e.offset = a.node.offset - Vector2.ONE
	e.flip_h = a.node.flip_h
	e.position = a.node.position + Vector2(0, 0.2)
	e.set_instance_shader_parameter("region", Color(r.position.x, r.position.y, r.size.x, r.size.y))


func _act(a: Actor, anim: String, salt := 0) -> void:
	## Somebody doing one thing on the spot, in a scene or at a job.
	var n := able(a.sheet, anim, a.rows)
	match anim:
		"cower":                      # small, against the wall, and shaking
			a.jolt.x = roundf(sin(_t * 33.0 + salt) * 0.62)
			_play(a, "cower", _loop(a, FPS.cower))
		"fall":
			_play(a, "fall", mini(_loop(a, 9.0), int(Art.anims[a.sheet][n].n) - 1))
		"down":
			_play(a, "down", 1)
		"windup", "lunge", "raise":   # held at the end instead of starting over
			_play(a, anim, mini(_loop(a, FPS[anim]), int(Art.anims[a.sheet][n].n) - 1))
		"walk", "run":
			_play(a, anim, int(a.cycle))
		"peek":                       # drawn leaning round an edge on the right
			a.turned = _solid(a.at + Vector2(-13, -4)) and not _solid(a.at + Vector2(13, -4))
			_play(a, anim, _loop(a, FPS.peek))
			a.turned = false
		_:
			_play(a, anim, _loop(a, FPS.get(anim, 4.0)) + (salt if n == "idle" else 0))


func _solid(p: Vector2) -> bool:
	return _light.campus.cells[_light.campus.cell_index(p)] in [Campus.WALL, Campus.FACE, Campus.TALL]


func _in_sight(w: World, at: Vector2, a: Actor, salt: int) -> bool:
	## People in the rooms of the big campus are only seen by who can look into the room. The old
	## quad and the open ground always show everybody, and a scene shows all of its place.
	if a.t > 0.0 and (_tick + salt) % 7 != 0 and actors.has(a.id) and a.drawn != []:
		return a.want > 0.5
	if not w.campus.indoor(at) or StageSet.QUAD.has_point(at):
		return true
	if w.eye().is_finite():
		return true
	return w.player.pos.distance_to(at) < 40.0 or w.sees(w.player.pos, at, false)


# --------------------------------------------------------------------------
# Festival visitors
# --------------------------------------------------------------------------
func _passer(w: World, q: Passer, alpha: float) -> void:
	var new := not actors.has(q.id)
	var a: Actor = actors[q.id] if not new else _actor(q, "passer", skin_of(q))
	a.tick = _tick
	if a.breed != q.role:          # the same person, only their ears are red now
		if not new:
			_dress(a, skin_of(q), "crowd", _mat_human)
		a.breed = q.role
	var going := _step(a, q, alpha)
	var salt := q.id.hash() % 97
	a.want = 1.0 if _in_sight(w, q.pos, a, salt) else 0.0
	a.clear = a.want if new else move_toward(a.clear, a.want, _dt * 5.0)
	a.low = 0
	_turn(a, q.face)
	match q.mode:
		"hit":
			a.left = q.face.x < 0.0
			if new or a.act != "fall":
				a.act = "fall"
				a.act_t = 9.0 if new else 0.0
				a.squash = 0.0 if new else 0.7
			if a.act_t < 0.10:
				_play(a, "idle", 0)
				return
			a.low = LOW
			var n: int = Art.anims.crowd[able("crowd", "fall", a.rows)].n
			_play(a, "fall", mini(int((a.act_t - 0.10) * 11.0), n - 1))
			return
		"down":
			a.left = q.face.x < 0.0
			a.low = LOW
			_play(a, "down", 1)
			return
		"trip":                       # full length, and up again
			a.left = q.face.x < 0.0
			a.low = LOW if q.t > 0.10 else 0
			var n: int = Art.anims.crowd[able("crowd", "fall", a.rows)].n
			_play(a, "fall", mini(int(q.t * 13.0), n - 1) if q.t < 0.62 else maxi(0, n - 1 - int((q.t - 0.62) * 13.0)))
			return
		"hide":
			_act(a, "cower", salt)
			return
	a.act = ""
	if going:
		var fast := q.vel.length() > 80.0
		if q.mode == "flee":          # they look back, stumble, do not run like athletes
			a.jolt.x = roundf(sin(a.cycle * 0.8 + salt) * 0.7)
		_play(a, "run" if fast else "walk", int(a.cycle))
		return
	if q.mode == "act":
		a.low = LOW if q.anim in ["fall", "down"] else 0
		a.raised = q.raised
		_act(a, q.anim if q.anim != "" else "idle", salt)
		return
	if q.mode in ["gape", "flee"]:
		_play(a, "peek" if q.mode == "gape" and salt % 3 == 0 else "idle", _loop(a, 4.0) + salt % 4)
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


func _lies(w: World, q: Passer, alpha: float) -> void:
	## Did not get up. The same actor as while it happened, so nobody can say when it was decided.
	var new := not actors.has(q.id)
	var a: Actor = actors[q.id] if not new else _actor(q, "passer", skin_of(q))
	a.tick = _tick
	_step(a, q, alpha)
	a.want = 1.0 if _in_sight(w, q.pos, a, q.id.hash() % 97) else 0.0
	a.clear = a.want if new else move_toward(a.clear, a.want, _dt * 5.0)
	a.left = q.face.x < 0.0
	a.low = LOW
	_play(a, "down", 1)
	if q.covered and a.cover == null:
		a.cover = Sprite2D.new()
		_art.dress(a.cover, "body_cover")
		a.cover.material = _set.mat_prop
		_stage.add_child(a.cover)
	if a.cover != null:
		a.cover.visible = q.covered and a.node.visible
		a.cover.flip_h = a.left
		a.cover.position = a.node.position + Vector2(0, 0.1)
		a.cover.offset = Vector2(-22 if a.left else -17, a.low - 14)      # a foot looks out
		a.cover.modulate.a = a.clear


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
				a.flash = 0.4 if e.get("soaked", false) else 1.0
				a.squash = 0.8
		"sick_hit":
			var a: Actor = actors.get("sick_%d" % int(e.n))
			if a != null:
				a.flash = 0.55 * Settings.num("flash")
				a.squash = 1.0
				a.jolt = e.dir * 5.0
		"turned_one":
			_became(e.get("who", ""), int(e.n))
		"bitten":
			var a: Actor = actors.get(e.get("who", ""))
			if a != null:
				a.flash = 0.5 * Settings.num("flash")
		"sick_down":
			_perform("sick_%d" % int(e.n), "fall")
		"mate_down":
			_perform(e.who, "fall")
		"mate_up":
			_perform(e.who, "rise")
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
		"knocking":                   # the hand meets the door when one hears it
			for a: Actor in actors.values():
				if a.anim == "knock" and a.at.distance_to(at) < 60.0:
					a.t = 1.0 / FPS.knock
		"bang":
			for m: Mate in w.mates.values():
				var a: Actor = actors.get(m.id)
				if a != null and m.mode == "hold" and m.brace == e.get("id", ""):
					a.hit_t = 0.0
					a.jolt = -m.face * (3.0 if e.get("angry", false) else 1.6)
					a.squash = 0.45 if e.get("angry", false) else 0.2
		"windup":
			var a: Actor = actors.get("sick_%d" % int(e.n))
			if a != null:
				a.squash = 0.6


func _perform(id: String, act: String) -> void:
	var a: Actor = actors.get(id)
	if a != null:
		a.act = act
		a.act_t = 0.0


func _struck(w: World, at: Vector2, reach: float, power: float, dir: Vector2) -> void:
	for s in w.sick:
		if s.delay <= 0.0 and s.mode == "stagger" and s.t < 0.06 and s.pos.distance_to(at) < reach and actors.has(s.id):
			var a: Actor = actors[s.id]
			a.flash = power
			a.squash = power
			a.jolt = dir * 3.0 * power
