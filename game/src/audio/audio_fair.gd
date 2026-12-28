class_name AudioFair
extends RefCounted
## The day of the anniversary and what becomes of it: laughter between the stalls, cars that nobody
## switches off, fire, the extinguisher, the stronger ones among the infected, and the pram.
## A part of the director, which hands over the events of contract 9.4 and one call per frame.

const ALARM_REACH := 62.0      ## tiles
const ALARMS := 4              ## that many at once; the rest are lost among them
const FIRES := 3
const TORCHES := 2             ## infected in flames
const AROUND := 0.75           ## an alarm finds its way round houses: what arrives at least, close by
const PATTERNS := 5
const TUNING := [1.0, 0.89, 1.12]        ## two cars of one make are still told apart

var d: AudioDirector

var _cars := {}                ## id -> middle
var _cry: AudioVoices.Voice    ## the child, as long as one breath lasts
var _cry_at := Vector2.ZERO
var _cry_near := false         ## it is in the player's arms
var _slams := {}               ## place -> msec; the blow that comes with it is the same one
var _single := 2.0             ## seconds until somebody laughs, calls or sells something


func _init(director: AudioDirector) -> void:
	d = director


func reset(w: World) -> void:
	_cars.clear()
	for q: Dictionary in w.campus.data.get("cars", []):
		_cars[q.id] = Cars.middle(q)
	_cry = null
	_slams.clear()
	_single = 2.0


func event(e: Dictionary, w: World, at: Vector2) -> bool:
	## True when it was one of these.
	match e.e:
		# --- cars ---
		"crash":
			d.away(w, "crash", at, 90.0, 0.0, 1.0, 0.5)
		"car_alarm":
			pass               # a loop for as long as the world says so, see _alarms
		"car_dead":
			d.away(w, "car_dead", at, 20.0)
		"car_hit":
			d.away(w, "bang_metal", at, 24.0, -3.0, 1.15)
		# --- people ---
		"trip":
			d.many(w, "trip", at, 16.0)
			var who: String = e.get("who", "")
			d._later(0.12, func() -> void: d.many(w, "startled_" + AudioDirector.voice_of(w, who), at, 20.0, 0.0, AudioDirector.pitch_of(w, who)))
		"fan":
			d.away(w, "fan", at, InfoClub.L_FAN)
		"net_on":
			d.away(w, "net_on", at, 16.0)
		"net_off":
			d.away(w, "net_on", at, 16.0, -3.0, 0.7)
		"net_done":
			d.own("net_done")
		"drum":
			d.away(w, "drum", at, 26.0)
		"stand":
			d.away(w, "stand", at, 22.0)
		"gun":
			d.away(w, "gun", at, 70.0)
		"boom":
			if at.distance_to(AudioEar.at) < 24.0 * 16.0:
				d.places.tune = 2.6                # a little longer than one bar, so it does not come up between two
			d.away(w, "beat", at, 24.0 if e.get("soft", false) else Clubs.L_BOOM, -8.0 if e.get("soft", false) else 0.0)
		"mega":
			d.own("mega")
		"echo":
			d.away(w, "mega", at, Clubs.L_MEGA, -5.0)
		"flash":
			d.away(w, "flash", at, 26.0)
		"baton":
			d.away(w, "slap", at, 12.0, -6.0, 1.2)
		"fair_pa":
			d.talk.fair_pa(e.key, Lines.pa(e.key))
		"cover":
			d.away(w, "cover", at, 14.0)
		# --- fire ---
		"fire_start":
			d.away(w, "fire_start", at, 45.0)
		"fire_spread":
			d.away(w, "fire_spread", at, 30.0)
		"fire_out":
			d.away(w, "fire_out", at, 16.0, 0.0 if e.get("by", "") != "" else -5.0)
		"sick_fire":
			d.away(w, "sick_fire", at, 26.0)
		"burn":
			if e.get("who", "player") == "player":
				d.own("burn")  # the voice comes with `hurt`
			else:
				d.away(w, "burn", at, 16.0)
				d.away(w, "gasp_" + String(e.who), at, 20.0)
		# --- the extinguisher ---
		"ext_take":
			d.own("ext_take")
		"spray_on", "spray_off", "spray_empty":
			d.own(e.e)
		"sick_blind":
			d.away(w, "choke", at, 14.0)
		# --- what some of them have become ---
		"wail":
			var line := AudioEar.line(w, at, 95.0)
			var part := maxf(0.42, AudioEar.share(line.x, 95.0))
			d.voices.place("wail", AudioEar.side(w, at), part, mini(1, AudioEar.dull(line.y, part)))
		"sprint":
			d.away(w, "sprint", at, 20.0)
		"pant":
			d.away(w, "wheeze", at, 14.0)
		"slam":
			var door: Door = w.doors.get(e.get("id", ""))
			_slams[AudioDirector._cell(at)] = Time.get_ticks_msec()
			d.away(w, "slam_metal" if door != null and door._kind in ["metal", "shutter", "gate"] else "slam", at, 40.0, 0.0, 1.0, 0.15)
		# --- the pram ---
		"baby_cry":
			_cries(w, at)
		"baby_hush":
			d.voices.let_go(_cry, 0.7)
			_cry = null
			d._later(0.5, func() -> void: d.beside(w, "baby_coo", at, -3.0))
		"baby_wakes":
			d.away(w, "baby_coo", at, 14.0, 2.0, 1.05)
		"baby_take":
			d.voices.let_go(_cry, 0.35)
			_cry = null
			d.own("bundle")
			d._later(0.7, func() -> void: d.own("baby_coo", -3.0))
		"baby_home":
			d.voices.let_go(_cry, 0.5)
			_cry = null
			d.own("bundle", -2.0, 0.94)
		"baby_gone":           # in the middle of a breath, and then not even the wind
			d.voices.let_go(_cry, 0.12)
			_cry = null
			d.places.still = 1.0
			d._later(1.9, func() -> void: d.away(w, "pram_rock", at, 60.0, 0.0, 1.0, 0.35))
		_:
			return false
	return true


func slammed(at: Vector2) -> bool:
	return Time.get_ticks_msec() - int(_slams.get(AudioDirector._cell(at), -9999)) < 700


func step(w: World, dt: float) -> void:
	_alarms(w, dt)
	_fires(w, dt)
	_spray(w)
	_child(w)
	_life(w, dt)


# --------------------------------------------------------------------------
# Loops
# --------------------------------------------------------------------------
func _around(w: World, key: String, at: Vector2, reach: float, dt: float, least := AROUND) -> Vector2:
	## Share and dullness. Over roofs and round corners a little of it always gets through.
	var l := d._loss(w, key, at, dt, reach, 0.3)          # neither of them moves
	var far := AudioEar.at.distance_to(AudioEar.seems(w, at)) / 16.0
	var straight := AudioEar.share(l.x, reach)
	var part := maxf(straight, least * AudioEar.share(far, reach))
	return Vector2(part, AudioEar.dull(l.y, part))


static func _nearest(all: Array, most: int) -> Array:
	## of [distance squared, ...]
	if all.size() > 1:
		all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return all.slice(0, most)


func _alarms(w: World, dt: float) -> void:
	var on: Dictionary = w.flags.get("alarms", {})
	if on.is_empty():
		return
	var all := []
	for id: String in on:
		if _cars.has(id):
			var far := AudioEar.at.distance_squared_to(_cars[id])
			if far < pow(ALARM_REACH * 16.0, 2.0):
				all.append([far, id])
	all = _nearest(all, ALARMS)
	var each := pow(maxf(1.0, all.size()), -0.35)
	for q: Array in all:
		var id: String = q[1]
		var n := absi(id.get_slice("_", 1).to_int())
		var k := _around(w, id, _cars[id], ALARM_REACH, dt)
		d.voices.hold("alarm " + id, "alarm_%d" % (n % PATTERNS), each, AudioEar.side(w, _cars[id]), k.x, int(k.y), TUNING[(n / PATTERNS) % 3], true)


func _fires(w: World, dt: float) -> void:
	var all := []
	for f in w.fires:
		all.append([AudioEar.at.distance_squared_to(f.pos), f])
	for q: Array in _nearest(all, FIRES):
		var f: Fire = q[1]
		var reach := 22.0 + 14.0 * f.size
		var k := _around(w, "fire " + f.id, f.pos, reach, dt, 0.18)
		var high := smoothstep(0.25, 0.85, f.size)
		var side := AudioEar.side(w, f.pos)
		d.voices.hold("fire " + f.id, "fire_low", smoothstep(0.0, 0.3, f.size) * (1.0 - 0.7 * high), side, k.x, int(k.y), 1.0, true)
		d.voices.hold("fire " + f.id, "fire_high", high, side, k.x, int(k.y), 1.0, true)
	all = []
	for s in d.places.close:
		if s.burn > 0.0:
			all.append([AudioEar.at.distance_squared_to(s.pos), s])
	for q: Array in _nearest(all, TORCHES):
		var s: Sick = q[1]
		var k := _around(w, "torch %d" % s.n, s.pos, 16.0, dt, 0.0)
		d.voices.hold("torch %d" % s.n, "fire_low", 0.8, AudioEar.side(w, s.pos), k.x, int(k.y), 1.2, true)


func _spray(w: World) -> void:
	## Full it roars, and one hears how little is left.
	if not w.player.spraying or AudioEar.elsewhere:
		return
	var th := Items.worn(w, "weapon")
	var left := th.charge if th != null else 0.0
	var full := smoothstep(0.08, 0.55, left)
	var pitch := lerpf(0.84, 1.0, sqrt(clampf(left, 0.0, 1.0)))
	d.voices.hold("spray", "spray", full, 0.0, 1.0, 0, pitch, true)
	d.voices.hold("spray", "spray_thin", (1.0 - full) * smoothstep(-0.05, 0.12, left), 0.0, 1.0, 0, pitch, true)


# --------------------------------------------------------------------------
# The child
# --------------------------------------------------------------------------
func _cries(w: World, at: Vector2) -> void:
	## The world says every second or two that it cries. A breath is longer than that and is let finish.
	_cry_at = at
	if _cry != null and _cry.sound == "baby_cry" and _cry.p.playing and _cry.fall == 0.0:
		return
	_cry_near = w.player.cradle
	var k := _cry_share(w)
	_cry = d.voices.place("baby_cry", AudioEar.side(w, at), k.x, int(k.y), -5.0 if _cry_near else 0.0)


func _cry_share(w: World) -> Vector2:
	if _cry_near and not AudioEar.elsewhere:
		return Vector2(1.0, 0.0)
	var line := AudioEar.line(w, _cry_at, 40.0)
	var part := maxf(0.12, AudioEar.share(line.x, 40.0))
	return Vector2(part, AudioEar.dull(line.y, part))


func _child(w: World) -> void:
	## It is carried about, or the player walks away from it: the voice follows.
	if _cry == null:
		return
	if _cry.sound != "baby_cry" or not _cry.p.playing:
		_cry = null
		return
	if _cry_near:
		_cry_at = w.player.pos
	if Engine.get_process_frames() % 4 == 0 or _cry_near:
		var k := _cry_share(w)
		d.voices.move(_cry, AudioEar.side(w, _cry_at), k.x, -5.0 if _cry_near else 0.0)


# --------------------------------------------------------------------------
# Before anybody knows
# --------------------------------------------------------------------------
func _life(w: World, dt: float) -> void:
	## Single voices out of the crowd, from people who are really there.
	if w.phase != "day" or d.places.strollers.is_empty():
		_single = maxf(_single, 0.8)
		return
	_single -= dt
	if _single > 0.0:
		return
	var rng := AudioBank.shared().rng
	var calm := 1.0 - d.places.worried()
	_single = rng.randf_range(1.2, 4.2) / maxf(0.2, calm)
	if rng.randf() > calm + 0.1:
		return                     # they have stopped laughing
	var all := d.places.strollers
	var q: Passer = all[rng.randi() % all.size()]
	if rng.randf() < 0.2:          # those who have something to sell do not wait for their turn
		for k in all:
			if k.kind == "vendor":
				q = k
				break
	if q.gone or q.mode == "act":
		return
	match q.kind:
		"child":
			d.many(w, "kids", q.pos, 22.0, 0.0, 1.0)
		"vendor":
			d.many(w, "hawker", q.pos, 28.0)
		"parent" when rng.randf() < 0.35:
			d.many(w, "calling_" + AudioDirector.sex_of(q), q.pos, 22.0, -7.0, 0.97 * AudioDirector.height_of(q.id))
		"band", "press", "mascot":
			pass
		_:
			d.many(w, "laugh_" + AudioDirector.sex_of(q), q.pos, 18.0, 0.0, AudioDirector.height_of(q.id))
