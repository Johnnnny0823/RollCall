class_name AudioVoices
extends Node
## Everything short, and every loop that sits on an object. Voices are pooled, a sound may
## only come so often and so many at once, and the least important one gives way.

const NEAR := 10               ## the player's own body, hands and menus: no direction, no delay
const FAR := 22                ## things with a place in the world
const REACH := 1000.0          ## distance in the panning room that means "all the way left"
const BUS := ["Room", "Wall", "Far"]
## Made with their room, their distance or their stairwell in them: no second echo, no second filter.
const MADE := {"odd_1": 1, "odd_2": 1, "odd_3": 1, "odd_far": 1, "drip": 1, "phone_tile": 1, "stairs": 1, "scene_dark": 1, "step_bathroom": 1, "soft_bathroom": 1}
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
	"breath_in": [0.3, 1, 3], "breath_out": [0.3, 1, 3], "knock": [0.4, 2, 6], "crate": [0.12, 2, 4], "radio_in": [0.1, 1, 6], "radio_out": [0.1, 1, 6],
}
const PLAIN := [0.045, 3, 4]

var thin := false              ## the night is running fast: let only the odd sound through
var started := 0               ## for tests
var refused := 0
var seen := {}                 ## name -> times played, for tests

var _near: Array[Voice] = []
var _far: Array[Voice] = []
var _loops := {}               ## key -> Loop
var _next := {}                ## name -> msec
var _any := 0
var _room: SubViewport
var _bank: AudioBank


class Voice extends RefCounted:
	var p: Node
	var sound := ""
	var rank := 0
	var born := 0              ## msec
	var fall := 0.0            ## dB per second while it is being let go
	var level := 0.0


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
	p.pitch_scale = pitch * _bank.wobble(sound)
	p.play()
	return v


func place(sound: String, side: float, share: float, dull := 0, gain := 0.0, pitch := 1.0, bus := "") -> Voice:
	## Somewhere in the world. `share` is how much of it survived the way.
	if share <= 0.0:
		return null
	var v := _claim(_far, sound)
	if v == null:
		return null
	var p := v.p as AudioStreamPlayer2D
	p.stream = _bank.any(sound)
	p.bus = bus if bus != "" else ("World" if dull == 0 and MADE.has(sound) else BUS[dull])
	p.position = Vector2(side * REACH, 0)
	v.level = _bank.gain(sound) + gain + AudioEar.db(share) + even(side)
	p.volume_db = v.level
	p.pitch_scale = pitch * _bank.wobble(sound)
	p.play()
	return v


static func even(side: float) -> float:
	## The engine pans linearly and halves the middle; this keeps the power the same all round.
	return linear_to_db(2.0 / sqrt(1.0 + side * side))


func _claim(list: Array[Voice], sound: String) -> Voice:
	var now := Time.get_ticks_msec()
	if not _bank.has(sound):
		_bank.any(sound)            # notes it as missing
		return null
	var rule: Array = RULE.get(sound, PLAIN)
	var turn := sound if list == _far else "own " + sound          # somebody else's step never swallows the player's
	if now < int(_next.get(turn, 0)) or (thin and now < _any and rule[2] < 7):
		refused += 1
		return null
	var free: Voice = null
	var worst: Voice = null
	var same: Voice = null
	var count := 0
	for v in list:
		if not v.p.playing:
			if free == null:
				free = v
			continue
		if v.sound == sound and v.fall == 0.0:
			count += 1
			if same == null or v.born < same.born:
				same = v
		if worst == null or v.rank < worst.rank or (v.rank == worst.rank and v.born < worst.born):
			worst = v
	var pick := free
	if count >= rule[1]:
		pick = same
	elif pick == null:
		if worst.rank > rule[2]:
			refused += 1
			return null
		pick = worst
	_next[turn] = now + int(rule[0] * 1000.0 * (4.0 if thin else 1.0))
	_any = now + 350
	started += 1
	seen[sound] = seen.get(sound, 0) + 1
	pick.sound = sound
	pick.rank = rule[2]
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
func hold(key: String, sound: String, amount: float, side := 0.0, share := 1.0, dull := 0, pitch := 1.0) -> void:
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


func step(dt: float) -> void:
	for v in _near + _far:
		if v.fall > 0.0 and v.p.playing:
			v.level -= v.fall * dt
			v.p.volume_db = v.level
			if v.level < -70.0:
				v.p.stop()
				v.fall = 0.0
	for id: String in _loops:
		var l: Loop = _loops[id]
		if not l.held:
			l.want = 0.0
		l.held = false
		l.now = lerpf(l.now, l.want, 1.0 - exp(-dt / (l.up if l.want > l.now else l.down)))
		if l.now < 0.0015 and l.want <= 0.0:
			l.now = 0.0
			if l.p.playing:
				l.p.stop()
			continue
		l.p.bus = BUS[l.bus]
		l.p.position = l.p.position.lerp(Vector2(l.pan * REACH, 0), 1.0 - exp(-dt / 0.08))
		l.p.pitch_scale = lerpf(l.p.pitch_scale, l.pitch, 1.0 - exp(-dt / 0.12))
		l.p.volume_db = l.gain + linear_to_db(maxf(l.now, 0.0001)) + even(l.pan)
		if not l.p.playing:
			l.p.play(_bank.rng.randf() * l.p.stream.get_length() * 0.9)


func loop_level(key: String) -> float:
	var most := 0.0
	for id: String in _loops:
		if id.begins_with(key + ":"):
			most = maxf(most, _loops[id].now)
	return most
