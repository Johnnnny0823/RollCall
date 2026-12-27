class_name AudioVoices
extends Node
## Everything short, and every loop that sits on an object. Voices are pooled, a sound may
## only come so often and so many at once, and the least important one gives way.

const NEAR := 10               ## the player's own body, hands and menus: no direction, no delay
const FAR := 22                ## things with a place in the world
const CROWD := 8               ## of the far ones, for people without a name: the faintest of them gives way
const REACH := 1000.0          ## distance in the panning room that means "all the way left"
const BUS := ["Room", "Wall", "Far"]
const CROWD_DIP := 9.0         ## dB that single voices of the crowd give way to a warning, and so do its beds
const LOOP_DIP := 6.0          ## and alarms and fires
## Made with their room, their distance or their stairwell in them: no second echo, no second filter.
const MADE := {"odd_1": 1, "odd_2": 1, "odd_3": 1, "odd_far": 1, "drip": 1, "phone_tile": 1, "stairs": 1, "scene_dark": 1, "step_bathroom": 1, "soft_bathroom": 1,
	"crash": 1, "fire_start": 1, "fire_spread": 1, "wail": 1, "pram_rock": 1, "hawker": 1, "pa_squeal": 1, "pa_drop": 1}
## What must be heard through anything: [seconds, how far the others step back, 1 = the usual way]. See `dip`.
const WARN := {
	"growl": [0.7, 1.0], "windup": [0.5, 1.0], "lunge": [0.4, 1.0], "hurt": [0.4, 0.8], "sprint": [0.9, 1.0], "bitten": [0.5, 0.7],
	"crack": [0.5, 1.0], "break_down": [1.3, 1.1], "gate_fall": [2.0, 1.2], "snap": [0.35, 0.8], "slam": [0.9, 1.1], "slam_metal": [0.9, 1.1],
	"bang_slide": [0.3, 0.8], "bang_metal": [0.3, 0.8], "bang_table": [0.3, 0.8], "gate_bang": [0.3, 0.7],
	"gasp_cen": [0.6, 1.0], "gasp_you": [0.6, 1.0], "gasp_man": [0.6, 1.0], "mate_down": [1.6, 1.3], "crash": [2.0, 1.0], "fire_start": [1.4, 0.7],
	"wail": [3.0, 1.7], "baby_cry": [2.0, 0.6], "pa_squeal": [0.8, 0.8],
}
## name -> [least seconds between two, most at once, rank]. Rank decides who gives way.
const RULE := {
	"growl": [0.45, 2, 8], "lunge": [0.12, 2, 8], "windup": [0.12, 2, 8], "hurt": [0.2, 1, 9], "down": [1.0, 1, 9],
	"break_down": [0.3, 2, 9], "crack": [0.2, 2, 8], "gate_bang": [0.25, 2, 6], "bang_slide": [0.16, 3, 7], "bang_metal": [0.16, 3, 7],
	"bang_table": [0.16, 2, 7], "scratch": [0.5, 2, 6], "shove_hit": [0.06, 2, 7], "thud": [0.08, 2, 6], "stagger": [0.15, 2, 5],
	"sick_alert": [0.35, 2, 6], "sick_chase": [0.22, 3, 6], "sick_idle": [0.8, 3, 2], "shuffle": [0.09, 4, 2], "tired": [0.4, 2, 5],
	"rattle": [0.22, 2, 2], "scrape": [0.28, 2, 3], "cart_bump": [0.18, 2, 5], "can_land": [0.1, 2, 6], "cloth": [0.12, 2, 1],
	"dull": [0.12, 1, 3], "ui_move": [0.03, 2, 5], "ui_ok": [0.05, 1, 6], "ui_back": [0.05, 1, 6], "pen": [0.05, 2, 4], "phone": [1.2, 2, 5],
	"swing": [0.1, 2, 6], "swing_heavy": [0.1, 2, 6], "club": [0.06, 2, 8], "club_metal": [0.06, 2, 8], "drop_body": [0.12, 2, 7], "snap": [0.12, 2, 7],
	"gate_fall": [1.0, 1, 9], "mate_down": [0.4, 2, 9], "ring": [0.03, 4, 7], "hammer": [0.12, 2, 5], "craft": [0.3, 1, 4], "wear": [0.15, 2, 4],
	"level": [0.6, 1, 6], "stomach": [1.0, 1, 4], "munch": [0.4, 1, 4], "made": [0.2, 1, 5],
	# people
	"scream_short_f": [0.35, 2, 9], "scream_short_m": [0.35, 2, 9], "scream_long_f": [0.6, 2, 9], "scream_long_m": [0.6, 2, 9], "scream_cut_f": [0.3, 2, 9], "scream_cut_m": [0.3, 2, 9],
	"wail_f": [1.2, 1, 7], "wail_m": [1.2, 1, 7], "sob_f": [1.2, 1, 6], "sob_m": [1.2, 1, 6], "startled_f": [0.25, 2, 6], "startled_m": [0.25, 2, 6],
	"pant_f": [0.7, 2, 3], "pant_m": [0.7, 2, 3], "held_f": [0.8, 1, 7], "held_m": [0.8, 1, 7], "shout_f": [0.22, 3, 6], "shout_m": [0.22, 3, 6],
	"ask_f": [0.4, 2, 4], "ask_m": [0.4, 2, 4], "plead_f": [0.8, 1, 7], "plead_m": [0.8, 1, 7],
	# how it begins
	"heart": [0.3, 2, 6], "slap": [0.5, 1, 8], "pa_breath": [2.0, 1, 8], "left_f": [0.8, 2, 6], "left_m": [0.8, 2, 6],
	"odd_1": [1.0, 1, 9], "odd_2": [1.0, 1, 9], "odd_3": [1.0, 1, 9], "odd_far": [1.0, 1, 9], "gate_open": [0.5, 1, 8], "gate_down": [0.5, 1, 9], "bitten": [0.15, 2, 8],
	"turned_one": [0.8, 2, 8], "knock_wood": [0.3, 1, 8], "knock_metal": [0.3, 1, 8], "knock_bars": [0.3, 1, 8], "knock_sick_wood": [0.3, 2, 8], "knock_sick_metal": [0.3, 2, 8],
	"let_in": [0.4, 1, 8], "let_in_metal": [0.4, 1, 8], "drip": [0.12, 2, 5], "phone_tile": [1.0, 1, 8], "lab_off": [0.5, 1, 8], "genny_off": [0.5, 1, 8], "relay": [0.3, 1, 3], "scene_dark": [1.0, 1, 9],
	# hands
	"lock_start": [0.2, 1, 6], "lock_set": [0.05, 2, 7], "lock_miss": [0.1, 1, 7], "lock_open": [0.2, 1, 7], "lock_stop": [0.2, 1, 5], "pick_break": [0.1, 1, 7],
	"locker": [0.2, 1, 6], "cupboard": [0.2, 1, 6], "stash": [0.2, 1, 6], "stairs": [0.8, 2, 6], "look_on": [0.2, 1, 5], "look_off": [0.2, 1, 5],
	"talk_blip": [0.035, 2, 5], "talk_next": [0.05, 1, 6], "talk_choice": [0.1, 1, 6],
	"beat": [0.5, 2, 6], "mega": [0.3, 2, 8], "flash": [0.2, 2, 8], "gun": [0.3, 1, 7], "fan": [0.6, 2, 6], "net_on": [0.3, 1, 7], "net_done": [0.5, 1, 7], "drum": [0.5, 1, 7], "stand": [0.5, 1, 8],
	"roll_bell": [0.6, 3, 9], "creak": [0.2, 2, 7], "cold_beep": [0.5, 1, 7], "queue": [0.8, 1, 6], "duck": [0.8, 2, 3], "splash": [0.3, 2, 6], "corn": [0.12, 2, 4],
	# the day of the fair
	"crash": [1.0, 1, 9], "car_dead": [0.3, 2, 6], "trip": [0.18, 3, 5], "fire_start": [0.5, 2, 8], "fire_spread": [0.3, 2, 6], "fire_out": [0.3, 2, 6], "sick_fire": [0.4, 2, 8], "burn": [0.2, 2, 8],
	"ext_take": [0.2, 1, 6], "club_ext": [0.06, 2, 8], "spray_on": [0.12, 1, 7], "spray_off": [0.12, 1, 6], "spray_empty": [0.3, 1, 7], "slam": [0.3, 2, 9], "slam_metal": [0.3, 2, 9],
	"cover": [0.5, 1, 6], "bundle": [0.3, 1, 7], "pram_rock": [2.0, 1, 9], "pa_squeal": [1.0, 1, 8], "pa_drop": [1.0, 1, 8],
	"wail": [0.8, 2, 9], "sprint": [0.3, 2, 8], "wheeze": [0.6, 2, 6], "choke": [0.3, 2, 7], "baby_cry": [1.5, 1, 8], "baby_coo": [0.8, 1, 7],
	"laugh_f": [0.7, 2, 3], "laugh_m": [0.7, 2, 3], "kids": [0.8, 2, 3], "hawker": [5.0, 1, 4], "calling_f": [1.1, 2, 6], "calling_m": [1.1, 2, 6],
	"breath_in": [0.3, 1, 3], "breath_out": [0.3, 1, 3], "knock": [0.4, 2, 6], "crate": [0.12, 2, 4], "radio_in": [0.1, 1, 6], "radio_out": [0.1, 1, 6],
}
const PLAIN := [0.045, 3, 4]

var thin := false              ## the night is running fast: let only the odd sound through
var started := 0               ## for tests
var refused := 0
var seen := {}                 ## name -> times played, for tests
var dip := 0.0                 ## 0 = the crowd is as loud as it is, 1 = it has stepped back for a warning, more for the worst of them

var _near: Array[Voice] = []
var _far: Array[Voice] = []
var _loops := {}               ## key -> Loop
var _next := {}                ## name -> msec
var _any := 0
var _hold := 0.0               ## seconds the warning still needs the room
var _deep := 0.0
var _room: SubViewport
var _bank: AudioBank


class Voice extends RefCounted:
	var p: Node
	var sound := ""
	var rank := 0
	var born := 0              ## msec
	var fall := 0.0            ## dB per second while it is being let go
	var level := 0.0
	var crowd := 0.0           ## share of a voice from the crowd, 0 for all others


class Loop extends RefCounted:
	var p: AudioStreamPlayer2D
	var sound := ""
	var now := 0.0
	var want := 0.0
	var gain := 0.0
	var pan := 0.0
	var pitch := 1.0
	var up := 0.05
	var down := 0.09
	var bus := 0
	var held := false
	var soft := false          ## steps back for warnings


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bank = AudioBank.shared()
	# Panning happens in a small room of its own, so that neither the game's camera nor its
	# canvas scale can move the listener.
	_room = SubViewport.new()
	_room.name = "PanningRoom"
	_room.size = Vector2i(2, 2)
	_room.size_2d_override = Vector2i(int(REACH), int(REACH))
	_room.world_2d = World2D.new()
	_room.audio_listener_enable_2d = true
	_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_room)
	var ears := AudioListener2D.new()
	_room.add_child(ears)
	ears.make_current()
	for i in NEAR:
		var v := Voice.new()
		v.p = AudioStreamPlayer.new()
		add_child(v.p)
		_near.append(v)
	for i in FAR:
		var v := Voice.new()
		v.p = spot()
		_far.append(v)


func spot() -> AudioStreamPlayer2D:
	## A player in the panning room: position.x / REACH is left to right.
	var p := AudioStreamPlayer2D.new()
	p.attenuation = 0.0
	p.max_distance = 1e9
	p.panning_strength = 1.0 / maxf(0.01, ProjectSettings.get_setting("audio/general/2d_panning_strength", 0.5))
	_room.add_child(p)
	return p


# --------------------------------------------------------------------------
# One-shots
# --------------------------------------------------------------------------
func play(sound: String, gain := 0.0, pitch := 1.0, bus := "Room") -> Voice:
	## At once and in the middle of the head: what the player does with their own hands.
	var v := _claim(_near, sound)
	if v == null:
		return null
	var p := v.p as AudioStreamPlayer
	p.stream = _bank.any(sound)
	p.bus = "World" if MADE.has(sound) and bus == "Room" else bus
	v.level = _bank.gain(sound) + gain
	p.volume_db = v.level
	_warn(sound, 1.0)
	p.pitch_scale = pitch * _bank.wobble(sound)
	p.play()
	return v


func place(sound: String, side: float, share: float, dull := 0, gain := 0.0, pitch := 1.0, bus := "", crowd := false) -> Voice:
	## Somewhere in the world. `share` is how much of it survived the way. crowd: one of the many. They
	## share a few voices, rank below everything that means something, and step back for it.
	if share <= 0.0:
		return null
	var v := _claim(_far, sound, share if crowd else 0.0)
	if v == null:
		return null
	var p := v.p as AudioStreamPlayer2D
	p.stream = _bank.any(sound)
	p.bus = bus if bus != "" else ("World" if dull == 0 and MADE.has(sound) else BUS[dull])
	p.position = Vector2(side * REACH, 0)
	v.level = _bank.gain(sound) + gain + AudioEar.db(share) + even(side)
	p.volume_db = v.level - (CROWD_DIP * dip if crowd else 0.0)
	if not crowd:
		_warn(sound, share)
	p.pitch_scale = pitch * _bank.wobble(sound)
	p.play()
	return v


func move(v: Voice, side: float, share: float, gain := 0.0) -> void:
	## A long one whose mouth, or whose listener, walks on.
	if v == null or v.fall > 0.0:
		return
	v.level = _bank.gain(v.sound) + gain + AudioEar.db(share) + even(side)
	v.p.volume_db = v.level
	v.p.position = Vector2(side * REACH, 0)


func _warn(sound: String, share: float) -> void:
	var q: Array = WARN.get(sound, [])
	if q.is_empty() or share < 0.2:
		return                 # far away it is news, not a warning
	var deep: float = q[1] * smoothstep(0.1, 0.5, share)
	if deep >= _deep or _hold <= 0.0:
		_deep = deep
	_hold = maxf(_hold, q[0])


static func even(side: float) -> float:
	## The engine pans linearly and halves the middle; this keeps the power the same all round.
	return linear_to_db(2.0 / sqrt(1.0 + side * side))


func _claim(list: Array[Voice], sound: String, crowd := 0.0) -> Voice:
	var now := Time.get_ticks_msec()
	if not _bank.has(sound):
		_bank.any(sound)            # notes it as missing
		return null
	var rule: Array = RULE.get(sound, PLAIN)
	var rank: int = mini(rule[2], 3) if crowd > 0.0 else rule[2]
	var turn := sound if list == _far else "own " + sound          # somebody else's step never swallows the player's
	if now < int(_next.get(turn, 0)) or (thin and now < _any and rank < 7):
		refused += 1
		return null
	var free: Voice = null
	var worst: Voice = null
	var same: Voice = null
	var count := 0
	var many := 0
	var faint: Voice = null
	for v in list:
		if not v.p.playing:
			if free == null:
				free = v
			continue
		if v.sound == sound and v.fall == 0.0:
			count += 1
			if same == null or v.born < same.born:
				same = v
		if v.crowd > 0.0 and v.fall == 0.0:
			many += 1
			if faint == null or v.crowd < faint.crowd:
				faint = v
		if worst == null or v.rank < worst.rank or (v.rank == worst.rank and v.born < worst.born):
			worst = v
	var pick := free
	if crowd > 0.0 and many >= CROWD:
		if faint.crowd > crowd:
			refused += 1
			return null
		pick = faint
	elif count >= rule[1]:
		if crowd > 0.0 and same.crowd == 0.0:
			refused += 1       # somebody with a name is not cut short by the many
			return null
		pick = same
	elif pick == null:
		if worst.rank > rank:
			refused += 1
			return null
		pick = worst
	_next[turn] = now + int(rule[0] * 1000.0 * (4.0 if thin else 1.0))
	_any = now + 350
	started += 1
	seen[sound] = seen.get(sound, 0) + 1
	pick.sound = sound
	pick.rank = rank
	pick.crowd = crowd
	pick.born = now
	pick.fall = 0.0
	return pick


func let_go(v: Voice, seconds := 0.08) -> void:
	if v != null and v.p.playing:
		v.fall = 60.0 / maxf(seconds, 0.01)


func hush(seconds := 0.1, keep_loops := false) -> void:
	for v in _near + _far:
		let_go(v, seconds)
	if not keep_loops:
		for k: String in _loops:
			_loops[k].want = 0.0
			_loops[k].down = seconds * 0.4


func busy() -> int:
	var n := 0
	for v in _near + _far:
		n += 1 if v.p.playing else 0
	return n


# --------------------------------------------------------------------------
# Loops on things. Whoever wants one says so every frame; when nobody does, it fades.
# --------------------------------------------------------------------------
func hold(key: String, sound: String, amount: float, side := 0.0, share := 1.0, dull := 0, pitch := 1.0, soft := false) -> void:
	var id := key + ":" + sound
	var l: Loop = _loops.get(id)
	if l == null:
		if amount <= 0.0 or not _bank.has(sound):
			return
		l = Loop.new()
		l.p = spot()
		l.p.stream = _bank.cut(sound, 0)
		l.sound = sound
		l.gain = _bank.gain(sound)
		_loops[id] = l
	l.held = true
	l.want = amount * (db_to_linear(AudioEar.db(share)) if share > 0.0 else 0.0)
	l.pan = side
	l.pitch = pitch
	l.up = 0.05
	l.down = 0.09
	l.bus = dull
	l.soft = soft


func step(dt: float) -> void:
	_hold -= dt
	var goal := _deep if _hold > 0.0 else 0.0
	dip = lerpf(dip, goal, 1.0 - exp(-dt / (0.03 if goal > dip else 0.45)))
	if dip < 0.002 and goal == 0.0:
		dip = 0.0
	for v in _near + _far:
		if v.crowd > 0.0 and v.fall == 0.0 and v.p.playing:
			v.p.volume_db = v.level - CROWD_DIP * dip
		if v.fall > 0.0 and v.p.playing:
			v.level -= v.fall * dt
			v.p.volume_db = v.level
			if v.level < -70.0:
				v.p.stop()
				v.fall = 0.0
	for id: String in _loops.keys():
		var l: Loop = _loops[id]
		if not l.held:
			l.want = 0.0
		l.held = false
		l.now = lerpf(l.now, l.want, 1.0 - exp(-dt / (l.up if l.want > l.now else l.down)))
		if l.now < 0.0015 and l.want <= 0.0:
			l.now = 0.0
			if l.p.playing:
				l.p.stop()
			elif l.soft:           # cars and fires come and go; their players do not pile up
				l.p.queue_free()
				_loops.erase(id)
			continue
		l.p.bus = BUS[l.bus]
		l.p.position = l.p.position.lerp(Vector2(l.pan * REACH, 0), 1.0 - exp(-dt / 0.08))
		l.p.pitch_scale = lerpf(l.p.pitch_scale, l.pitch, 1.0 - exp(-dt / 0.12))
		l.p.volume_db = l.gain + linear_to_db(maxf(l.now, 0.0001)) + even(l.pan) - (LOOP_DIP * dip if l.soft else 0.0)
		if not l.p.playing:
			l.p.play(_bank.rng.randf() * l.p.stream.get_length() * 0.9)


func loops_on() -> int:
	var n := 0
	for id: String in _loops:
		n += 1 if _loops[id].p.playing else 0
	return n


func loop_level(key: String) -> float:
	var most := 0.0
	for id: String in _loops:
		if id.begins_with(key + ":"):
			most = maxf(most, _loops[id].now)
	return most
