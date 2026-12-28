extends Node
## Started by audio_check.gd. Drives the director the way main.gd does, in real time where time
## matters. Prints one line per check, "ok" or "FAIL".

const TOLERANCE := 0.040

var audio: AudioDirector
var w: World
var bad := 0
var out := ""                  ## folder for recordings, "" = none

var _acc := 0.0
var _then := 0
var SR := AudioServer.get_mix_rate()
var _real := AudioServer.get_driver_name() != "Dummy" or "--as-real" in OS.get_cmdline_user_args()
var _loudest := 0.0
var _out := AudioEffectCapture.new()          # what is left for the loudspeakers
var _master := AudioEffectCapture.new()
var _song := AudioEffectCapture.new()
var _tape := PackedVector2Array()      ## the master bus since the last `roll_tape`
var _song_tape := PackedFloat32Array() ## the song bus, mono
var _marks: Array = []                 ## [name, index of the sample being heard, playhead, director's own error]
var _errors: Array[float] = []
var _open := false                     ## a panel: ticks stop, frames go on


func _ready() -> void:
	_all.call_deferred()


func _all() -> void:
	Settings.path = "user://audio_check_settings.json"
	audio = AudioDirector.new()
	add_child(audio)
	_master.buffer_length = 1.0
	_song.buffer_length = 1.0
	AudioServer.add_bus_effect(0, _master)
	if _real:                  # record everything, let nothing out
		var hush := AudioEffectAmplify.new()
		hush.volume_db = -80.0
		AudioServer.add_bus_effect(0, hush)
		AudioServer.add_bus_effect(0, _out)
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Song"), _song)
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	if i >= 0:
		out = args[i + 1]
		args.remove_at(i + 1)
		args.remove_at(i)
	var more: RefCounted = (load("res://tests/audio_check_story.gd") as GDScript).new(self)
	var fair: RefCounted = (load("res://tests/audio_check_fair.gd") as GDScript).new(self)
	for n: String in ["events", "follow", "scenes", "menus", "assets", "story", "places", "box", "fair", "crowd"]:
		if _real and n != "follow":
			continue           # the others rebuild the buses, and with them the silence
		if args.is_empty() or n in args:
			if has_method(n):
				await call(n)
			else:
				await (more if more.has_method(n) else fair).call(n)
	if _real:
		print("loudest sample let out: %.6f of 1" % _loudest)
	var gone := AudioBank.shared().missing.keys()
	say(gone.is_empty(), "every sound asked for exists %s" % [gone if gone else ""])
	print("audio checks: %s   (nobody has listened to this)" % ("all ok" if bad == 0 else "%d FAILED" % bad))
	get_tree().quit(1 if bad else 0)


func say(good: bool, what: String) -> void:
	if not good:
		bad += 1
	print("%s  %s" % ["ok  " if good else "FAIL", what])


# --------------------------------------------------------------------------
# main.gd in small
# --------------------------------------------------------------------------
func bind(world: World) -> void:
	w = world
	w.events.clear()
	audio.bind(w)
	_acc = 0.0
	_then = Time.get_ticks_usec()


func run(seconds: float, o: Orders = null, each := Callable()) -> void:
	## Real time. `o` is used for the first tick only, like a key press.
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := minf((now - _then) / 1e6, 0.1)
		_then = now
		t += dt
		if not _open:
			_acc += dt * (14.0 if w.is_set("resting") else 1.0)
			while _acc >= Tune.DT:
				_acc -= Tune.DT
				w.tick(o if o != null else Orders.new())
				o = null
		var ev := w.events.duplicate()
		w.events.clear()
		audio.consume(ev, w)
		audio.frame(w, null, dt)
		_listen()
		if each.is_valid():
			each.call(t)


func _listen() -> void:
	if _real:
		for v in _out.get_buffer(_out.get_frames_available()):
			_loudest = maxf(_loudest, absf(v.x) + absf(v.y))
			if _loudest > 0.002:
				print("FAIL  sound got out of the loudspeakers, stopped")
				get_tree().quit(1)
				set_process(false)
				return
	var n := _master.get_frames_available()
	if n > 0:
		_tape.append_array(_master.get_buffer(n))
	n = _song.get_frames_available()
	if n > 0:
		for v in _song.get_buffer(n):
			_song_tape.append((v.x + v.y) * 0.5)


func roll_tape() -> void:
	_master.clear_buffer()
	_song.clear_buffer()
	_tape.clear()
	_song_tape.clear()
	_marks.clear()


static func rms(a: PackedVector2Array, from := 0, to := -1) -> float:
	if to < 0:
		to = a.size()
	var s := 0.0
	var n := 0
	for i in range(from, mini(to, a.size()), 3):
		s += a[i].length_squared() * 0.5
		n += 1
	return linear_to_db(sqrt(s / maxi(1, n)) + 1e-9)


static func peak(a: PackedVector2Array) -> float:
	var m := 0.0
	for v in a:
		m = maxf(m, maxf(absf(v.x), absf(v.y)))
	return linear_to_db(m + 1e-9)


func keep(name: String) -> void:
	if out == "":
		return
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.stereo = true
	s.mix_rate = int(SR)
	var raw := PackedByteArray()
	raw.resize(_tape.size() * 4)
	for i in _tape.size():
		raw.encode_s16(i * 4, int(clampf(_tape[i].x, -1.0, 1.0) * 32767.0))
		raw.encode_s16(i * 4 + 2, int(clampf(_tape[i].y, -1.0, 1.0) * 32767.0))
	s.data = raw
	s.save_to_wav(out.path_join(name + ".wav"))


# --------------------------------------------------------------------------
# 1. Every kind of event
# --------------------------------------------------------------------------
func cases() -> Dictionary:
	## Contract section 5, every kind with the extras that change the sound.
	return {
		"noise": [{"loud": 4.5, "kind": "door", "src": "player"}, {"loud": 5.0, "kind": "bump", "src": "player"}, {"loud": 3.2, "kind": "step", "src": "player"}],
		"heard": _heards(),
		"say": [{"who": "cen", "key": "cen_intro", "radio": false}, {"who": "you", "key": "you_trapped", "radio": true}, {"who": "man", "key": "man_ride", "radio": false},
			{"who": "player", "key": "locked_key", "radio": false}, {"who": "cen", "key": "cen_late", "radio": false}],
		"announce": [{"key": "announce_close"}],
		"step": _steps(),
		"shove": [{"dir": Vector2.RIGHT}], "shove_hit": [{"dir": Vector2.RIGHT, "n": 1}, {"dir": Vector2.RIGHT, "n": 3}], "shove_miss": [{"dir": Vector2.RIGHT}],
		"thud": [{}], "throw": [{"to": Vector2(80, 0)}], "can_land": [{"g": "t"}, {"g": "g"}], "empty_hand": [{}],
		"hurt": [{"hp": 1, "dir": Vector2.RIGHT}, {"hp": 3, "dir": Vector2.RIGHT, "soaked": true}, {"hp": 1, "dir": Vector2.RIGHT, "soaked": false}], "down": [{}],
		"swing": _kinds(Items.WEAPON.keys(), {"dir": Vector2.RIGHT}), "swing_miss": [{"dir": Vector2.RIGHT, "kind": "mop"}],
		"swing_hit": _kinds(Items.WEAPON.keys(), {"dir": Vector2.RIGHT, "n": 1, "weak": false}) + [{"dir": Vector2.RIGHT, "kind": "bat", "n": 2, "weak": true}],
		"sick_hit": [{"n": 1, "dir": Vector2.RIGHT, "left": 0.5}, {"n": 1, "dir": Vector2.RIGHT, "left": 0.0}], "sick_down": [{"n": 1}],
		"wear": _kinds(Items.WEAR.keys(), {"slot": "body"}), "unwear": _kinds(Items.WEAR.keys(), {"slot": "body"}), "gear_broken": [{"kind": "mop", "slot": "weapon"}, {"kind": "pad", "slot": "body"}],
		"make_no": [{"why": "mats"}], "made": [{"id": "bandage"}, {"id": "board"}], "found": [{"id": "desk", "items": {"cloth": 2}}], "rummage": [{}], "creak": [{}], "roll_bell": [{"n": 0}], "cold_beep": [{}],
		"xp": [{"n": 3, "why": "search"}], "level": [{"level": 2, "points": 1}], "learned": [{"id": "arm", "n": 1}], "settled": [{}], "hungry": [{"empty": false}, {"empty": true}], "munch": [{}],
		"heal_no": [{"why": "well"}], "ring": [{}], "ring_out": [{}], "plank_broken": [{"id": "base_e"}], "pried": [{"id": "base_e"}],
		"mate_down": [{"who": "cen"}, {"who": "man"}], "mate_silent": [{"who": "cen"}], "mate_up": [{"who": "cen"}, {"who": "you"}], "mate_dead": [{"who": "man"}],
		"grab": [{"kind": "speaker"}, {"kind": "cart"}, {"kind": "table"}], "release": [{"kind": "speaker", "wedge": ""}, {"kind": "cart", "wedge": ""}, {"kind": "table", "wedge": ""}, {"kind": "table", "wedge": "base_e"}],
		"plug": [{"socket": "socket_a"}], "wedge": [{"door": "base_e"}], "turn": [{}], "no_room": [{}],
		"wheel": [{"kind": "speaker", "g": "t"}, {"kind": "cart", "g": "c", "run": true}, {"kind": "cart", "g": "g", "run": false}], "scrape": [{}], "bump": [{}],
		"song_start": [{"at": 0.0}], "song_stop": [{"at": 3.0, "why": "remote"}, {"at": 3.0, "why": "dead"}, {"at": 3.0, "why": "battery"}, {"at": 3.0, "why": "blackout"}, {"at": 3.0, "why": "no_socket"}],
		"song_end": [{}], "song_no": [{"why": "no_socket"}, {"why": "no_battery"}, {"why": "dead"}], "section": [{"sec": 2}], "volume": [{"vol": 0}, {"vol": 2}],
		"battery_in": [{"where": "speaker", "left": 20.0}, {"where": "strip", "left": 20.0}, {"where": "clinic", "left": 20.0}],
		"lamp_on": [{}], "lamp_off": [{}], "lamp_out": [{}], "cook": [{}], "meal_ready": [{}], "ate": [{"hot": true}, {"hot": false}],
		"door": [{"id": "base_e", "open": true, "quiet": false, "kind": "slide"}], "door_shut": [{"id": "base_e", "quiet": false}, {"id": "base_e", "quiet": true}, {"id": "clinic_s", "quiet": false}, {"id": "coop_s", "quiet": false}],
		"door_blocked": [{"id": "base_e"}], "locked": [{}], "knock": [{}], "unlatch": [{"id": "clinic_s"}], "unlock": [{"id": "coop_n"}],
		"bang": [{"id": "base_e", "angry": true, "hp": 0.5, "kind": "slide"}], "door_crack": [{"id": "base_e", "left": 0.5}, {"id": "base_e", "left": 0.2}], "door_broken": [{"id": "base_e", "kind": "slide"}, {"id": "gate", "kind": "gate"}], "table_moved": [{"id": "table_1"}],
		"work": _works(), "work_stop": [{"kind": "eat"}],
		"take": _kinds(things()), "put": _kinds(things()), "load": [{"kind": "battery"}, {"kind": "crate"}], "full": [{"why": "bag"}, {"why": "crate"}, {"why": "baby"}], "nothing": [{}], "pick_next": [{}], "brace": [{}],
		"call": [{"home": false, "n": 1}, {"home": true, "n": 0}], "obey": [{"who": "cen", "what": "follow"}, {"who": "you", "what": "wait"}, {"who": "man", "what": "follow"}],
		"arrive": [{"n": 1}], "turned": [{"n": 1, "to": Vector2.ZERO}], "spotted": [{"n": 1, "who": "player"}], "windup": [{"n": 1}], "lunge": [{"n": 1}], "tired": [{"n": 1}],
		"mate_hurt": [{"who": "cen"}, {"who": "you"}, {"who": "man"}], "hidden": [{"who": "cen"}], "arrived": [{"who": "cen"}], "on_cart": [{"who": "man"}], "off_cart": [{"who": "man"}], "stumble": [{"who": "man"}],
		"mate_shove": [{"who": "cen", "dir": Vector2.RIGHT}], "rest": [{}], "rest_stop": [{"why": "self"}, {"why": "door"}, {"why": "danger"}], "saved": [{"slot": "quick", "why": ""}],
		"slot_used": [{"task": "cen", "left": 1}], "gate_first": [{}], "siren": [{}], "flicker": [{}], "blackout": [{}], "rain_up": [{}], "storm": [{}], "dawn": [{}],
		"roll_start": [{}], "roll_name": [{"who": "cen", "here": true}, {"who": "you", "here": false}, {"who": "player", "here": true}], "roll_end": [{"n": 2}],
		"plan_set": [{"what": "cen"}], "horn": [{"place": "yard"}], "bandaged": [{}], "supplies": [{}], "sleep_no": [{"why": "door"}],
		# contract 7.4, and the cues of the scenes
		"odd": [{"n": 1}, {"n": 2}, {"n": 3}], "odd_far": [{}],
		"scream": [{"who": "girl", "how": "short"}, {"who": "girl", "how": "long"}, {"who": "stu_a", "how": "cut"}, {"who": "guard", "how": "short"}, {"who": "guard", "how": "long"}, {"who": "guard", "how": "cut"}],
		"bitten": [{"who": "guard"}], "turned_one": [{"n": 1, "who": "guard"}], "panic": [{"n": 12}], "bell": [{"_flags": {"bell": true}}],
		"cut_start": [{"id": "t102"}], "cut_move": [{"id": "t102", "how": "cut"}, {"id": "t102", "how": "pan"}], "cut_end": [{"id": "t102"}], "caption": [{"key": "t102"}],
		"knocking": [{"id": "t102", "kind": "person"}, {"id": "t102", "kind": "sick"}, {"id": "gate", "kind": "person"}, {"id": "lib_w", "kind": "person"}, {"id": "lib_w", "kind": "sick"}],
		"far_scream": [{"sex": "f"}, {"sex": "m"}], "pa_breath": [{}], "lamp_stutter": [{"id": "base"}], "slap": [{}], "phone_ring": [{}],
		"phone": [{}], "drip": [{}], "trays": [{}], "gate_down": [{}], "scene_dark": [{}],
		"tap": [{"who": "yang", "dir": Vector2.LEFT}], "pick": [{"kind": "book", "id": "eve_book"}],
		"eve_over": [{}], "eve_night": [{}], "eve_morning": [{}], "sign_seen": [{"id": "s1"}], "sign_noted": [{"id": "s1"}],
		"dialog": [{"id": "strange"}], "mutter": _mutters(),
		"stairs": [{"who": "player", "from": 0, "up": true}, {"who": "cen", "from": 0, "up": false}], "stairs_no": [{"why": "wheels"}], "look_on": [{"id": "terrace_e"}], "look_off": [{"id": "terrace_e"}],
		"lock_start": [{"id": "x"}], "lock_set": [{"id": "x", "n": 1}, {"id": "x", "n": 3}], "lock_miss": [{"id": "x", "broke": false, "left": 2}, {"id": "x", "broke": true, "left": 1}], "lock_open": [{"id": "x"}], "lock_stop": [{"id": "x"}],
		"stash": [{"n": 2}], "stash_no": [{}], "plan_done": [{"id": "lab"}],
		"day_start": [{"day": 2}], "dusk": [{}], "nightfall": [{"day": 2}], "wave": [{"n": 1, "of": 2}], "wave_over": [{"n": 1}],
		# contract 9.4 and 9.6
		"crash": [{}], "car_alarm": [{"id": "car_0", "on": true}, {"id": "car_0", "on": false}], "car_dead": [{"id": "car_0"}], "car_hit": [{}], "trip": [{"who": "f1"}],
		"fire_start": [{"id": "x"}], "fire_spread": [{"id": "x"}], "fire_out": [{"id": "x", "by": ""}, {"id": "x", "by": "ext"}, {"id": "x", "by": "rain"}], "sick_fire": [{"n": 1}],
		"burn": [{"who": "player"}, {"who": "cen"}, {"who": "you"}, {"who": "man"}], "ext_take": [{"id": "x"}], "spray_on": [{}], "spray_off": [{}], "spray_empty": [{}], "sick_blind": [{"n": 1}],
		"wail": [{"n": 1}], "sprint": [{"n": 1}], "pant": [{"n": 1}], "slam": [{"id": "base_e", "n": 1}, {"id": "clinic_s", "n": 1}],
		"baby_cry": [{}], "baby_hush": [{}], "baby_wakes": [{}], "baby_take": [{}], "baby_home": [{}], "baby_gone": [{}], "cover": [{"who": "f1"}],
		"fair_pa": ["calm_0", "calm_1", "calm_2", "calm_3", "calm_4", "calm_5", "calm_6", "wrong_0", "wrong_1"].map(func(k: String) -> Dictionary: return {"key": k}),
		# the sports and the clubs
		"gun": [{}], "baton": [{"team": 1}, {"team": 0, "mine": true}], "limber": [{"place": 1}], "boom": [{}, {"soft": true}], "mega": [{"to": Vector2(200, 0)}], "echo": [{}], "flash": [{}], "way": [{}], "fan": [{}], "net_on": [{}], "net_off": [{}], "net_done": [{}], "drum": [{}], "stand": [{"id": "base_e", "told": true}],
		"panel": [{"name": "duty"}], "save": [{"slot": "crisis"}], "loaded": [{"slot": "quick", "why": ""}], "visitor_left": [{}],
	}


static func things() -> Array:
	## Everything a bag can hold, from the tables the simulation itself uses.
	var all := {"battery": 1, "can": 1, "kit": 1, "crate": 1}
	for k: String in Items.WEAR.keys() + Items.MATS + Items.FOOD.keys():
		all[k] = 1
	for id: String in Items.SPOTS:
		for k: String in Items.SPOTS[id][2]:
			all[k] = 1
	for r: Dictionary in Items.RECIPES:
		if not r.id in ["mend", "board"]:
			all[r.id] = 1
	return all.keys()


static func _kinds(kinds: Array, more := {}) -> Array:
	return kinds.map(func(k: String) -> Dictionary: return {"kind": k}.merged(more))


func _heards() -> Array:
	var all := []
	for q: Array in [["step", "cen"], ["cart", "you"], ["shove", "cen"], ["put", "cen"], ["voice", "cen"], ["door", "you"], ["bang", "sick"], ["scratch", "sick"],
			["crash", "base_e"], ["bump", "you"], ["song", "speaker"], ["horn", "horn"], ["knock", "you"], ["cook", "base"], ["growl", "sick"], ["fall", "sick"], ["crash", "gate"], ["hit", "player"], ["ring", "player"],
			["alarm", "car"], ["spray", "player"], ["wail", "sick"], ["baby", "baby"], ["phone", "phone"], ["crash", "main_gate"], ["lock", "player"], ["step", "player"], ["run", "player"], ["roll", "player"], ["table", "player"], ["can", "player"]]:
		all.append({"kind": q[0], "src": q[1], "loud": 10.0, "level": 6.0})
	return all


func _steps() -> Array:
	var all := []
	var letters := {}                  # every floor the map really has, and those the contract names
	for row: Variant in Campus.shared().floor_ch:
		for ch: String in row:
			letters[ch] = true
	for g: String in "tycbrgwknpesdaiqhjoulfx":
		letters[g] = true
	letters.erase(".")
	for g: String in letters:
		all.append({"who": "player", "g": g, "run": false, "sneak": false})
		all.append({"who": "player", "g": g, "run": false, "sneak": true})
	return all


func _mutters() -> Array:
	var all := []
	for key: String in Lines.MUTTER:
		all.append({"who": "girl" if all.size() % 2 == 0 else "guard", "key": key, "tone": "scream" if key.begins_with("scream") else ("wail" if key.begins_with("wail") or key == "phone0" else "mutter")})
	return all


func _works() -> Array:
	return ["unlatch", "unlock", "board", "clinic_plug", "eat", "cold", "sleep", "breakfast", "bandage", "heal", "supplies", "search", "make", "revive", "bread"].map(func(k: String) -> Dictionary: return {"kind": k})


func _pairs() -> Dictionary:
	## Cues that wait for their wave, and what must sound when it comes: [rain, events, sound].
	var pairs := {}
	for q: Array in [["slide", true, false, "slide"], ["slide", false, false, "slide_in"], ["slide", true, true, "slide_soft"], ["metal", true, false, "metal_open"], ["shutter", true, false, "shutter"]]:
		var cue := {"e": "door", "id": "x", "open": q[1], "quiet": q[2], "kind": q[0]}
		pairs["own door %s %s" % [q[0], q[3]]] = [0.0, [cue, {"e": "noise", "kind": "door", "loud": 4.5, "src": "player"}], q[3]]
		pairs["his door %s %s" % [q[0], q[3]]] = [0.0, [cue, {"e": "noise", "kind": "door", "loud": 4.5, "src": "you"}, {"e": "heard", "kind": "door", "loud": 4.5, "level": 3.0, "src": "you"}], q[3]]
	for q: Array in [["slide", "bang_slide"], ["metal", "bang_metal"], ["shutter", "bang_metal"], ["gate", "gate_bang"], ["table", "bang_table"]]:
		var cue := {"e": "bang", "id": "x", "angry": true, "hp": 0.4, "kind": q[0]}
		pairs["angry %s" % q[0]] = [0.0, [cue, {"e": "heard", "kind": "bang", "loud": 10.0, "level": 5.0, "src": "sick"}], q[1]]
		cue = {"e": "bang", "id": "x", "angry": false, "hp": 0.9, "kind": q[0]}
		pairs["calm %s" % q[0]] = [0.0, [cue, {"e": "heard", "kind": "scratch", "loud": 2.5, "level": 1.0, "src": "sick"}], "gate_bang" if q[0] == "gate" else "scratch"]
	pairs["seen in a storm, no wave left"] = [1.0, [{"e": "spotted", "n": 1, "who": "player"}, {"e": "heard", "kind": "growl", "loud": 8.5, "level": 0.0, "src": "sick"}], "growl"]
	for q: Array in [["mop", "swing", "club"], ["bat", "swing_heavy", "club_metal"], ["spike", "swing_heavy", "club"], ["spear", "swing", "club"]]:
		pairs["%s through the air" % q[0]] = [0.0, [{"e": "swing", "dir": Vector2.RIGHT, "kind": q[0]}], q[1]]
		pairs["%s lands" % q[0]] = [0.0, [{"e": "swing_hit", "dir": Vector2.RIGHT, "kind": q[0], "n": 1, "weak": false}], q[2]]
	pairs["a body on the floor"] = [0.0, [{"e": "sick_down", "n": 1}, {"e": "heard", "kind": "fall", "loud": 5.0, "level": 3.0, "src": "sick"}], "drop_body"]
	pairs["the gate"] = [0.0, [{"e": "door_broken", "id": "gate", "kind": "gate"}, {"e": "heard", "kind": "crash", "loud": 15.0, "level": 4.0, "src": "gate"}], "gate_fall"]
	pairs["the main gate"] = [0.0, [{"e": "door_broken", "id": "main_gate", "kind": "gate"}, {"e": "heard", "kind": "crash", "loud": 15.0, "level": 4.0, "src": "main_gate"}], "gate_fall"]
	for q: Array in [["gate", "gate_open"], ["t102", "let_in"], ["lib_w", "let_in_metal"]]:
		pairs["%s opened from inside" % q[0]] = [0.0, [{"e": "door", "id": q[0], "open": true, "quiet": true, "who": "scene"}], q[1]]
	for q: Array in [["gate", "person", "knock_bars"], ["t102", "person", "knock_wood"], ["t102", "sick", "knock_sick_wood"], ["lib_w", "person", "knock_metal"], ["lib_w", "sick", "knock_sick_metal"]]:
		pairs["%s knocks at %s" % [q[1], q[0]]] = [0.0, [{"e": "knocking", "id": q[0], "kind": q[1]}], q[2]]
	for q: Array in [["girl", "f"], ["stu_a", "f"], ["stu_c", "f"], ["guard", "m"], ["stu_b", "m"], ["zhe", "m"]]:
		pairs["%s screams" % q[0]] = [0.0, [{"e": "scream", "who": q[0], "how": "cut"}], "scream_cut_" + q[1]]
	pairs["the last pick breaks"] = [0.0, [{"e": "lock_miss", "id": "x", "broke": true, "left": 0}], "pick_break"]
	var sheet: Dictionary = Campus.shared().data.spots
	for kind: String in ["locker", "cupboard"]:
		for id: String in sheet:
			if sheet[id].kind == kind:
				pairs["a %s of the big campus" % kind] = [0.0, [{"e": "rummage", "pos": Vector2(sheet[id].x, sheet[id].y)}], kind]
				break
	pairs["the extinguisher lands"] = [0.0, [{"e": "swing_hit", "dir": Vector2.RIGHT, "kind": "ext", "n": 1, "weak": false}], "club_ext"]
	pairs["the big one at an iron door"] = [0.0, [{"e": "slam", "id": "clinic_s", "n": 1}], "slam_metal"]
	pairs["the big one at a wooden door"] = [0.0, [{"e": "slam", "id": "base_e", "n": 1}], "slam"]
	pairs["the loudspeaker of the panic"] = [0.0, [{"e": "fair_pa", "key": "wrong_1"}], "pa_squeal"]
	pairs["another door"] = [0.0, [{"e": "door_broken", "id": "base_e", "kind": "slide"}, {"e": "heard", "kind": "crash", "loud": 15.0, "level": 4.0, "src": "base_e"}], "break_down"]
	pairs["padding takes a bite"] = [0.0, [{"e": "hurt", "hp": 3, "dir": Vector2.RIGHT, "soaked": true}], "wear"]
	pairs["one of ours"] = [0.0, [{"e": "mate_down", "who": "you"}], "mate_down"]
	pairs["wet ground"] = [0.8, [{"e": "step", "who": "player", "g": "c", "run": false, "sneak": false}], "step_wet"]
	pairs["wet ground, careful"] = [0.8, [{"e": "step", "who": "player", "g": "c", "run": false, "sneak": true}], "soft_wet"]
	pairs["his steps in the rain"] = [0.8, [{"e": "step", "who": "you", "g": "c", "run": true, "sneak": false}, {"e": "heard", "kind": "step", "loud": 4.5, "level": 2.0, "src": "you"}], "step_wet"]
	return pairs


func events() -> void:
	## No clock needed: the frames are handed over as fast as they can be worked out.
	print("--- events")
	var all := cases()
	var known := {}
	for path in ["res://src/sim", "res://src"]:
		for f in DirAccess.get_files_at(path):
			if not f.ends_with(".gd"):
				continue
			var text := FileAccess.get_file_as_string(path + "/" + f)
			for pat: String in ["cue\\(\"(\\w+)\"", "\"e\": \"(\\w+)\""]:
				for m in RegEx.create_from_string(pat).search_all(text):
					known[m.get_string(1)] = f
	for id: String in Cuts.SCENES:                      # the scenes have words of their own for it
		for m in RegEx.create_from_string("(?m)^\\s*cue (\\w+)").search_all(Cuts.SCENES[id]):
			known[m.get_string(1)] = "scene " + id
	var untested := known.keys().filter(func(k: String) -> bool: return not all.has(k))
	say(untested.is_empty(), "%d event kinds in the source, all in this test %s" % [known.size(), untested if untested else ""])
	var world := Scenes.day(3, "a", 0.5)
	world.sick.clear()         # nothing but the event itself may make a sound
	world.crowd.clear()
	var dumb: Array[String] = []
	var plays := 0
	var used := {}
	audio.unknown.clear()
	for kind: String in all:
		for more: Dictionary in all[kind]:
			world.events.clear()
			audio.bind(world)
			audio.voices._next.clear()
			audio.voices.seen.clear()
			var before := _sounding()
			var e := {"e": kind, "pos": world.player.pos + Vector2(20, 6)}
			e.merge(more)
			e.erase("_flags")
			for k: String in more.get("_flags", {}):
				world.flags[k] = more._flags[k]
			var batch: Array[Dictionary] = [e]
			audio.consume(batch, world)
			_ahead(world, 170 if kind in ["say", "announce", "baby_gone"] else 45)
			var after := _sounding()
			for k: String in more.get("_flags", {}):
				world.flags.erase(k)
			for s: String in audio.voices.seen:
				used[s] = true
			if not audio.voices.seen.is_empty() or after != before:
				plays += 1
			elif not AudioDirector.SILENT.has(kind) and not _elsewhere(kind, more):
				dumb.append("%s %s" % [kind, more])
	say(audio.unknown.is_empty(), "no event without a mapping %s" % [audio.unknown if audio.unknown else ""])
	say(dumb.is_empty(), "%d event variants of %d kinds: %d sounded, none silent by accident" % [_count(all), all.size(), plays])
	for q in dumb:
		print("      silent: ", q)
	print("      silent on purpose: ", ", ".join(AudioDirector.SILENT.keys()))
	var wrong: Array[String] = []
	var pairs := _pairs()
	for name: String in pairs:
		var q: Array = pairs[name]
		world.rain = q[0]
		world.phase = "night" if q[0] > 0.0 else "day"
		audio.bind(world)
		audio.voices._next.clear()
		audio.voices.seen.clear()
		var batch: Array[Dictionary] = []
		for e: Dictionary in q[1]:
			var d := {"pos": world.player.pos + Vector2(28, 6)}
			d.merge(e, true)
			batch.append(d)
		audio.consume(batch, world)
		_ahead(world, 6)
		used.merge(audio.voices.seen)
		if not audio.voices.seen.has(q[2]):
			wrong.append("%s: wanted %s, got %s" % [name, q[2], audio.voices.seen.keys()])
	say(wrong.is_empty(), "%d cues followed by their wave each play the right sound %s" % [pairs.size(), wrong if wrong else ""])
	var padded := {"e": "hurt", "pos": world.player.pos, "hp": 3, "dir": Vector2.RIGHT, "soaked": true}
	audio.voices.seen.clear()
	audio.consume([padded] as Array[Dictionary], world)
	say(not audio.voices.seen.has("hurt"), "a bite the padding took is not heard as a wound: %s" % [audio.voices.seen.keys()])
	audio.bind(world)
	audio.voices._next.clear()
	audio.voices.seen.clear()
	audio.consume([{"e": "scream", "pos": world.player.pos, "who": "girl", "how": "cut"}, {"e": "mutter", "pos": world.player.pos, "who": "girl", "key": "scream1", "tone": "scream"}] as Array[Dictionary], world)
	audio.voices._next.clear()
	_ahead(world, 10)
	say(audio.voices.seen == {"scream_cut_f": 1}, "a scream and the words over the same head are one voice: %s" % [audio.voices.seen])
	_lasting(world, used)
	var held := JSON.stringify(world.to_dict())
	for kind: String in all:
		for more: Dictionary in all[kind]:
			var e := {"e": kind, "pos": world.player.pos}.merged(more)
			e.erase("_flags")
			audio.consume([e] as Array[Dictionary], world)
	var tick := world.tick_n
	_ahead(world, 60)
	world.tick_n = tick                    # that one is ours, see _ahead
	say(JSON.stringify(world.to_dict()) == held, "the sound wrote nothing into the world (%d characters compared)" % held.length())
	var never := AudioBank.shared().sounds.keys().filter(func(s: String) -> bool: return not used.has(s))
	print("      sounds no event asks for (loops, breath, menus): ", ", ".join(never))


func _lasting(world: World, used: Dictionary) -> void:
	## What sounds for as long as the world says so: work in hand and an alarm can.
	world.rain = 0.0
	var wrong: Array[String] = []
	for q: Array in [["search", "desk", "rummage"], ["make", "bandage", "craft"], ["make", "board", "hammer"], ["heal", "x", "bandage"], ["revive", "cen", "bandage"]]:
		audio.bind(world)
		world.events.clear()
		Act.start_work(world, q[0], 9.0, q[1])
		var n := 0
		for i in 3:                    # each round is longer than one take of any of them
			audio.voices._next.clear()
			audio.voices.seen.clear()
			audio.consume(world.events.duplicate(), world)
			world.events.clear()
			_ahead(world, 45)
			n += 1 if audio.voices.seen.has(q[2]) else 0
		used.merge(audio.voices.seen)
		world.player.busy = ""
		_ahead(world, 2)
		if n < 3 or audio._busy != null or audio._toil != 0.0:
			wrong.append("%s %s: %d of 3 rounds, %s" % [q[0], q[1], n, audio.voices.seen.keys()])
	say(wrong.is_empty(), "work goes on sounding until it is done, and no longer %s" % [wrong if wrong else ""])
	audio.bind(world)
	var th := Items.spawn(world, "ring", world.player.pos + Vector2(40, 0))
	th._ring = 8.0
	audio.voices.seen.clear()
	for i in 4:
		audio.voices._next.clear()
		_ahead(world, 30)              # 1.02 s
	var rang: int = audio.voices.seen.get("ring", 0)
	world.things.erase(th.id)
	_ahead(world, 1)
	var left := 0
	for v in audio.voices._far:
		left += 1 if v.sound == "ring" and v.p.playing and v.fall == 0.0 else 0
	audio.voices.seen.clear()
	audio.voices._next.clear()
	_ahead(world, 60)
	say(rang == 4 or rang == 5, "an alarm can rings %d times in four seconds" % rang)
	say(left == 0 and not audio.voices.seen.has("ring") and audio._clock.is_empty(), "and stops when it has run down (%d voices left on)" % left)
	used.ring = true
	# the one lit room, and what is left of it when the current goes
	audio.bind(world)
	world.flags.lit_ee2 = true
	world.player.pos = world.anchor("zhe") + Vector2(30, 10)
	audio.voices.seen.clear()
	for i in 14:
		audio.voices._next.clear()
		_ahead(world, 30)
	var hum := audio.places.lab.p.playing
	var ticks: int = audio.voices.seen.get("relay", 0)
	world.flags.lit_ee2 = false
	_ahead(world, 20)
	say(hum and ticks > 0 and audio.voices.seen.has("lab_off") and audio.voices.seen.has("genny_off") and not audio.places.lab.p.playing,
		"the laboratory hums (%d relay clicks in 14 s), and stops with the switch and the generator's cough" % ticks)
	used.merge(audio.voices.seen)
	world.flags.erase("lit_ee2")


func _ahead(world: World, frames: int) -> void:
	for i in frames:
		world.tick_n += 1
		audio.frame(world, null, 0.034)


static func _count(all: Dictionary) -> int:
	var n := 0
	for k: String in all:
		n += all[k].size()
	return n


func _elsewhere(kind: String, more: Dictionary) -> bool:
	## Handled, but by something this quick pass cannot see: a wave of the player's own sound,
	## a loop that follows the thing, or a cue that waits for its wave.
	if kind == "heard":
		return more.src in ["player", "gate", "main_gate"] or more.kind in ["song", "horn", "cook", "cart", "alarm", "wail", "baby", "phone"]
	if kind == "noise":
		return more.kind == "step"
	match kind:
		"cut_move":
			return more.how == "pan"
		"door_broken":
			return more.kind != "gate"         # the crash wave is played
		"sick_hit":
			return more.left <= 0.0            # it falls, and that is heard
		"door_shut":
			return more.id == "coop_s"         # the shutter's own sound ends in the thump
		"release":
			return more.wedge != ""
	return kind in ["car_alarm", "cut_end", "door", "bang", "bump", "spotted", "wheel", "dawn", "roll_end", "work_stop"]


func _sounding() -> String:
	## Long pieces that are running, by name.
	var on := []
	for n in audio.find_children("*", "AudioStreamPlayer", true, false):
		if n.playing and n.stream is AudioStreamOggVorbis and not n.name in audio.places.beds:
			on.append(n.stream.resource_path.get_file())
	if audio.places.guitar.p.playing:
		on.append("guitar")
	for id: String in ["horn", "bell", "lab", "jam", "horde"]:           # the band plays all afternoon, whatever happens
		if (audio.places.get(id) as AudioSpot).p.playing:
			on.append(id)
	on.sort()
	return ",".join(on)


# --------------------------------------------------------------------------
# 2. The song and the playhead
# --------------------------------------------------------------------------
func press() -> Orders:
	var o := Orders.new()
	o.remote = true
	return o


func mark(name: String) -> void:
	## Which sample of the tape is in the air right now, and where the simulation says it should be.
	var heard := _song_tape.size() + int((AudioServer.get_time_since_last_mix() - AudioClock.lag()) * SR)
	_marks.append([name, heard, w.speaker().song, audio.song.position() - w.speaker().song])


func follow() -> void:
	print("--- follow (song position against Thing.song, limit %d ms)" % int(TOLERANCE * 1000))
	bind(Scenes.day(3, "a", 1.0))
	w.sick.clear()
	w.crowd.clear()
	w.player.pos = w.speaker().pos + Vector2(-20, 10)
	await run(1.0)
	roll_tape()
	await _stretch("start", press(), 2.6)
	var at := w.speaker().song
	await run(0.8, press())
	say(not w.speaker().playing, "paused at %.2f s" % at)
	var quiet := _level(_song_tape, 0.25)
	say(quiet < -70.0, "song bus silent while paused (%.0f dB)" % quiet)
	await _stretch("resume", press(), 2.6)
	# a save in the middle of the song, through JSON like the real thing
	var d: Dictionary = JSON.parse_string(JSON.stringify(w.to_dict()))
	var twin := World.from_dict(d)
	say(twin != null and twin.speaker().playing, "saved and loaded while playing at %.2f s" % w.speaker().song)
	bind(twin)
	await _stretch("load", null, 2.6)
	_open = true
	await run(0.7)
	quiet = _level(_song_tape, 0.2)
	say(quiet < -70.0, "song bus silent while a panel is open (%.0f dB)" % quiet)
	_open = false
	_then = Time.get_ticks_usec()
	await _stretch("panel closed", null, 2.0)
	OS.delay_msec(450)         # a bad frame
	await _stretch("hitch", null, 2.0)
	w.speaker().song = 12.2
	await _stretch("into the chorus", null, 2.4)
	_correlate()
	say(audio.song.jumps < 12, "%d corrections by jumping in %.0f s of song" % [audio.song.jumps, _song_tape.size() / SR])
	if out != "":
		keep("follow")


func _stretch(name: String, o: Orders, seconds: float) -> void:
	## Runs, then judges the director's own idea of its error from 0.35 s on.
	_errors.clear()
	await run(0.35, o)
	await run(seconds, null, func(t: float) -> void:
		_errors.append(audio.song.position() - w.speaker().song)
		if t > seconds * 0.5 and (_marks.is_empty() or _marks.back()[0] != name):
			mark(name))
	var worst := 0.0
	var mean := 0.0
	for v in _errors:
		worst = maxf(worst, absf(v))
		mean += v / _errors.size()
	_judge(absf(mean) < TOLERANCE and worst < TOLERANCE + 0.02, "%-16s mean %+6.1f ms, worst single frame %5.1f ms, playhead %.2f s" % [name, mean * 1000.0, worst * 1000.0, w.speaker().song])


func _judge(good: bool, what: String) -> void:
	## The stand-in driver mixes 93 ms at a time and its clock runs slow, so its timing says
	## nothing about a sound card. Judged only on a real one:
	##   sbx.py main -- --display-driver headless --audio-driver WASAPI -s res://tests/audio_check.gd ++ follow
	if _real:
		say(good, what)
	else:
		print("--    %s  (not judged: stand-in driver)" % what)


func _level(a: PackedFloat32Array, seconds: float) -> float:
	var s := 0.0
	var from := maxi(0, a.size() - int(seconds * SR))
	for i in range(from, a.size()):
		s += a[i] * a[i]
	return linear_to_db(sqrt(s / maxi(1, a.size() - from)) + 1e-9)


func _correlate() -> void:
	## The same question asked of the sound itself: cut a piece out of what was mixed at the
	## moment of each mark and look for it in song.ogg.
	var ref := PackedFloat32Array()
	var pb := (AudioBank.shared().piece("song") as AudioStreamOggVorbis).instantiate_playback()
	pb.start(0.0)
	for v in pb.mix_audio(1.0, int(30.0 * SR)):
		ref.append((v.x + v.y) * 0.5)
	const STEP := 4
	const LEN := 1400
	const FAR := 660           # steps, 60 ms each way
	for m: Array in _marks:
		var c: int = m[1] - LEN * STEP / 2
		var r0 := int(m[2] * SR) - LEN * STEP / 2
		if c < 0 or c + LEN * STEP >= _song_tape.size() or r0 - FAR * STEP < 0:
			_judge(false, "%s: not enough tape" % m[0])
			continue
		var x := PackedFloat32Array()
		var ex := 0.0
		for i in LEN:
			x.append(_song_tape[c + i * STEP])
			ex += x[i] * x[i]
		var best := -2.0
		var lag := 0
		for l in range(-FAR, FAR + 1):
			var s := 0.0
			var e := 1e-12
			var b := r0 + l * STEP
			for i in range(0, LEN, 2):
				var v := ref[b + i * STEP]
				s += x[i] * v
				e += v * v
			var q := s / sqrt(e * ex * 0.5 + 1e-12)
			if q > best:
				best = q
				lag = l
		var ms := lag * STEP / SR * 1000.0
		_judge(best > 0.6 and absf(ms) < TOLERANCE * 1000.0, "%-16s found in the recording %+5.1f ms from the playhead (match %.2f)" % [m[0], ms, best])


# --------------------------------------------------------------------------
# 3. The day, the storm, the morning
# --------------------------------------------------------------------------
func scenes() -> void:
	print("--- scenes (whole mix, dBFS)")
	audio.unknown.clear()
	audio.voices.seen.clear()
	# afternoon, walking past the stalls with the song on
	bind(Scenes.day(1, "b", 2.0))
	var o := Orders.new()
	o.remote = true
	roll_tape()
	await run(4.0, o)
	report("day", -50.0)
	# they run, the bell is struck, the lamps stutter, blackout, and the nothing after it
	var s := Scenes.day(4, "a", 1.0)
	s.flags.tested = true
	s.flags.place = "a"
	bind(s)
	await run(0.5)
	Cuts.start(w, "gate")
	Cuts.stop(w)
	roll_tape()
	var rung := [99.0, 0.0]            # first and last moment at which the bell was on
	var fell := [0.0]
	var most := [0.0]
	var hush := [99.0]                 # when the last of the many is out of hearing
	await run(Outbreak.DARK + 11.0, null, func(t: float) -> void:
		if audio.places.bell.p.playing:
			rung[0] = minf(rung[0], t)
			rung[1] = t
		if w.phase == "night" and fell[0] == 0.0:
			fell[0] = t
		most[0] = maxf(most[0], audio.places.beds.panic.now)
		if fell[0] > 0.0 and _many() > 0.03:
			hush[0] = t)
	report("panic", -50.0)
	say(absf(rung[0] - Outbreak.BELL) < 0.3 and absf(fell[0] - Outbreak.DARK) < 0.3 and rung[1] > fell[0] and rung[1] < fell[0] + 1.2,
		"the bell rings from %.1f s to %.1f s, the lights go at %.1f s; people in panic up to %.2f" % [rung[0], rung[1], fell[0], most[0]])
	var before := rms(_tape, int((fell[0] - 4.0) * SR), int((fell[0] - 0.5) * SR))
	var after := rms(_tape, int((fell[0] + 2.6) * SR), int((fell[0] + 4.0) * SR))
	say(after < before - 5.0, "after the blackout the mix falls from %.1f to %.1f dB" % [before, after])
	var last := rms(_tape, _tape.size() - int(1.5 * SR))
	say(hush[0] - fell[0] < 9.0 and _many() < 0.03, "the many are out of hearing %.1f s after the lights; at the end the mix is at %.1f dB, with %d fires and %d alarms left" % [hush[0] - fell[0], last, w.fires.size(), (w.flags.get("alarms", {}) as Dictionary).size()])
	# night near a crowd at the clinic, then the storm
	bind(Scenes.night(3, "b", false, 25.0))
	w.player.pos = w.anchor("man_stall")
	w.sick[0].pos = w.player.pos + Vector2(60, 0)
	w.sick[0].home = w.sick[0].pos
	roll_tape()
	await run(6.0)
	report("night", -55.0)
	w.phase_t = Tune.STORM_FULL - 2.0
	roll_tape()
	await run(6.0)
	report("storm", -45.0)
	# lying down: fourteen times as fast, and not fourteen times as much noise
	bind(Scenes.night(5, "a", true, 25.0))
	w.player.pos = w.anchor("bedroll")
	w.doors.base_e.open = false
	w.doors.base_e.slide = 0.0
	w._after_load()
	w.flags.resting = true
	var n0 := audio.voices.started
	roll_tape()
	await run(6.0)
	report("resting", -60.0)
	var a_second := (audio.voices.started - n0) / 6.0
	say(a_second < 5.0, "%.1f sounds a second while the night runs fast, resting %s, rain %.2f" % [a_second, w.is_set("resting"), w.rain])
	# two mornings
	for home: Array in [["cen", "you", "man"], ["man"]]:
		await _morning(home)
	say(audio.unknown.is_empty(), "no unmapped event in %d kinds that came up %s" % [audio.counts.size(), audio.unknown if audio.unknown else ""])


func _many() -> float:
	var v := 0.0
	for id: String in ["crowd", "uneasy", "panic", "fair", "stampede"]:
		v += audio.places.beds[id].now
	return v


func _morning(home: Array) -> void:
	bind(Scenes.dawn(8, home, "a"))
	w.phase_t = 3.0
	roll_tape()
	await run(2.0)
	var who := audio.places.guitar.id
	say(who == ("dawn" if "cen" in home else "metronome"), "morning with %s: %s" % [", ".join(home), who])
	Story.start_roll(w)
	var played := {}
	await run(15.0 if "cen" in home else 17.0, null, func(_t: float) -> void: played[audio.places.guitar.id] = true)
	report("dawn_" + ("full" if "cen" in home else "missing"), -60.0)
	say(w.is_set("rolled") and played.has("last_bar") == ("cen" in home), "roll call over, last bar %s" % ("played" if played.has("last_bar") else "not played"))
	if not "cen" in home:
		say(audio.places.guitar.id == "", "the metronome has been stopped")


func report(name: String, least: float) -> void:
	var r := rms(_tape)
	var p := peak(_tape)
	say(r > least and p <= -0.9, "%-13s rms %6.1f  peak %5.1f  %4.1f s   voices at once %d" % [name, r, p, _tape.size() / SR, audio.voices.busy()])
	keep(name)


# --------------------------------------------------------------------------
# 4. Menus and rebinding
# --------------------------------------------------------------------------
func menus() -> void:
	print("--- menus")
	var world := Scenes.day(1, "a", 1.0)
	bind(world)
	await run(0.3)
	var nodes := audio.find_children("*", "", true, false).size()
	var buses := AudioServer.bus_count
	for i in 25:
		audio.bind(world)
	say(Settings.changed.get_connections().size() < 6 and audio.find_children("*", "", true, false).size() == nodes, "25 rebinds leave %d nodes" % nodes)
	var second := AudioDirector.new()
	add_child(second)
	AudioServer.add_bus_effect(0, _master)
	say(AudioServer.bus_count == buses, "a second director adds no bus (%d)" % buses)
	remove_child(second)
	second.queue_free()
	var sfx := AudioServer.get_bus_index("World")
	audio.menu(true)
	_open = true
	await run(0.8)
	say(AudioServer.get_bus_volume_db(sfx) < -8.0 and not audio.places.title, "pause pushes the world back (%.1f dB), no title music" % AudioServer.get_bus_volume_db(sfx))
	audio.menu(false)
	_open = false
	await run(0.6)
	say(AudioServer.get_bus_volume_db(sfx) > -0.5, "and lets it return (%.1f dB)" % AudioServer.get_bus_volume_db(sfx))
	audio.menu(true)
	await run(1.2)
	say(audio.places.title and audio.places.beds.title.now > 0.5, "a menu over a running world is the title: music at %.2f" % audio.places.beds.title.now)
	audio.menu(false)
	await run(1.0)
	say(audio.places.beds.title.now < 0.25, "which leaves when the game starts (%.2f)" % audio.places.beds.title.now)
	var i := AudioServer.get_bus_index("Music")
	var keep_v: float = Settings.data.vol_music
	Settings.data.vol_music = 0.0
	Settings.changed.emit()
	say(AudioServer.is_bus_mute(i), "music volume 0 mutes the bus")
	Settings.data.vol_music = keep_v
	Settings.changed.emit()
	say(not AudioServer.is_bus_mute(i), "and back to %.1f dB" % AudioServer.get_bus_volume_db(i))
	# a page that knows nothing about sound
	var page := UiPage.new()
	audio.voices.seen.clear()
	add_child(page)
	page.spots = [{"id": "a", "on": true}, {"id": "b", "on": true}]
	await run(0.2)
	page.at = 1
	await run(0.1)
	page.chosen.emit("a")
	await run(0.3)
	page.queue_free()
	await run(0.3)
	say(audio.voices.seen.has("ui_move") and audio.voices.seen.has("ui_ok") and audio.voices.seen.has("ui_back"), "a menu page is heard without knowing it: %s" % [audio.voices.seen.keys()])
	var t0 := Time.get_ticks_usec()
	for k in 600:
		audio.frame(w, null, 0.016)
	print("      one frame of the director costs %.0f us" % ((Time.get_ticks_usec() - t0) / 600.0))
