class_name AudioDirector
extends Node
## Plays the simulation. main.gd hands over every event and one call per frame; nothing here
## writes to the world or draws from its random numbers.
##
## What the player does is heard at once and up close. What others do is heard when the
## simulation's own wave reaches the player (`heard`), as loud as that wave still is, so the
## ear and the infected agree about what carries. The few things without a wave are judged by
## the straight line between them and the player.

## Kinds that are meant to stay silent, and why.
const SILENT := {
	"noise": "its cue or its wave is played", "section": "the song itself changes", "save": "", "saved": "", "loaded": "",
	"visitor_left": "one of forty in a crowd", "supplies": "taking the crate is the sound",
	"panel": "the page makes its own sound when it opens",
	"found": "each thing that is taken out makes its own", "xp": "a number", "ring": "the clock is a loop, see _clocks",
	"swing_miss": "the air was heard already", "sick_down": "its wave is played when the weight arrives",
	"mate_silent": "nobody announces it, that the radio stays quiet is all there is",
}
## How far an ear follows a noise that hardly reaches the infected, tiles.
const REACH := {"step": 6.5, "scratch": 6.5, "door": 7.0, "shove": 9.0, "growl": 13.0, "put": 4.0, "bump": 8.0, "crash": 24.0, "bang": 12.0, "fall": 10.0}
const FLOOR := {"t": "tile", "k": "tile", "n": "tile", "p": "tile", "d": "tile", "y": "tile", "c": "conc", "b": "conc", "e": "conc", "s": "conc",
	"r": "track", "g": "grass", "w": "wood"}
const WORK := {"unlatch": "grab", "unlock": "unlock", "clinic_plug": "wires", "eat": "eat_hot", "cold": "eat_cold", "sleep": "blanket",
	"breakfast": "eat_bread", "bandage": "bandage", "heal": "bandage", "supplies": "rummage", "board": "cloth", "bread": "cloth"}
## Work that sounds for as long as it lasts: [sound, seconds until it is asked for again].
const TOIL := {"pry": ["craft", 1.38], "search": ["rummage", 0.95], "make": ["craft", 1.38], "nail": ["hammer", 0.44], "heal": ["bandage", 1.2], "bandage": ["bandage", 1.2], "revive": ["bandage", 1.2]}
const TAKE := {"can": "can_pick", "ring": "can_pick", "kit": "cloth", "crate": "crate", "cloth": "cloth", "bandage": "cloth", "sleeve": "cloth", "pad": "cloth", "pack": "cloth"}
const PUT := {"can": "can_pick", "ring": "can_pick", "kit": "cloth", "crate": "crate", "cloth": "cloth", "bandage": "cloth", "sleeve": "cloth", "pad": "cloth", "pack": "cloth"}
const CLUB := {"bat": "club_metal"}

var voices: AudioVoices
var song: AudioSong
var places: AudioPlaces
var talk: AudioTalk
var pages: AudioPages
var world: World
var unknown := {}              ## event kinds nobody has given a sound, for the test
var counts := {}               ## event kinds seen

var _soon: Array[Dictionary] = []      ## {t, do}: things that follow a moment later
var _steps := {}               ## who -> last footfall
var _bangs := {}               ## place -> last blow
var _swings := {}              ## place -> last door movement
var _spots := {}               ## place -> who was spotted from there
var _busy: AudioVoices.Voice   ## sound of the timed action, cut when it is broken off
var _toil := 0.0               ## seconds until the work in hand is heard again
var _clock := {}               ## alarm can -> [seconds until the next pull of the bell, its voices]
var _gate := 0.0               ## seconds during which the gate is heard everywhere
var _open := false             ## a menu is up
var _tick := -1
var _still := 0.0              ## seconds since the world last moved
var _moving := 0.0             ## seconds it has moved while a menu is up: that is the title
var _speed := {}               ## thing -> smoothed px/s
var _breath := 0.0
var _in := true
var _moan := {}
var _tread := {}
var _phone := 14.0
var _cook := {"lost": 99.0, "t": 99.0}
var _line := {}                ## thing -> [seconds left, Vector2 loss]


func _init() -> void:
	name = "Audio"
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioBuses.build()
	voices = AudioVoices.new()
	song = AudioSong.new()
	places = AudioPlaces.new(voices)
	talk = AudioTalk.new(voices)
	pages = AudioPages.new(voices)
	for n: Node in [voices, song, places, talk, pages]:
		add_child(n)


func _ready() -> void:
	AudioBank.shared().warm()
	Settings.changed.connect(AudioBuses.volumes)
	AudioBuses.volumes()


func _exit_tree() -> void:
	## The mixer lets go of a stopped sound at its next step. Quitting sooner leaves the files
	## open, which the engine reports as an error.
	for n in find_children("*", "", true, false):
		if n is AudioStreamPlayer or n is AudioStreamPlayer2D:
			n.stop()
	OS.delay_msec(int(AudioClock.lag() * 1000.0) + 40)


# --------------------------------------------------------------------------
# What main.gd calls
# --------------------------------------------------------------------------
func bind(w: World) -> void:
	world = w
	voices.hush(0.06)
	song.reset()
	talk.reset()
	places.reset(w)
	_soon.clear()
	for d: Dictionary in [_steps, _bangs, _swings, _spots, _moan, _tread, _speed, _line]:
		d.clear()
	_clock.clear()
	_busy = null
	_toil = 0.0
	_gate = 0.0
	_tick = -1
	_still = 0.0
	_moving = 0.0
	_breath = 0.0
	_phone = 14.0
	_cook = {"lost": 99.0, "t": 99.0}


func menu(open: bool) -> void:
	_open = open
	_moving = 0.0
	if not open:
		places.title = false


func consume(events: Array[Dictionary], w: World) -> void:
	for e in events:
		counts[e.e] = counts.get(e.e, 0) + 1
		_event(e, w)


func frame(w: World, _view: Node, dt: float) -> void:
	AudioClock.watch()
	_time(w, dt)
	var frozen := _still > 0.12
	var fast := w.is_set("resting")
	voices.thin = fast
	if not _open:
		talk.step(w, dt)
	song.duck = lerpf(song.duck, 1.0 if talk.busy > 0.0 else 0.0, 1.0 - exp(-dt / (0.08 if talk.busy > 0.0 else 0.35)))
	song.follow(w, dt, frozen or fast)
	places.step(w, dt)
	if not frozen:
		_after(dt)
		_gate = maxf(0.0, _gate - dt)
		_rolling(w, dt)
		_machines(w, dt)
		_clocks(w, dt)
		_working(w, dt)
		_breathe(w, dt)
		_infected(w, dt)
		_waiting(w, dt)
	voices.step(dt)
	_push(w, dt)


func song_error() -> float:
	## Seconds the song in the loudspeakers is ahead of the simulation's playhead.
	return song.error


# --------------------------------------------------------------------------
# Time and menus
# --------------------------------------------------------------------------
func _time(w: World, dt: float) -> void:
	if w.tick_n != _tick:
		_tick = w.tick_n
		_still = 0.0
		_moving += dt if _open else 0.0
	else:
		_still += dt
	# A menu over a world that keeps running is the title; over a world that stands still, a pause.
	places.title = _open and _moving > 0.25 and _still < 0.3


func _push(w: World, dt: float) -> void:
	var down := w.player.hp <= 0
	var goal := 0.0
	if places.title:
		goal = 0.45
	elif _open:
		goal = 1.0
	elif down:
		goal = 0.7
	places.push = move_toward(places.push, goal, dt / (0.9 if down and not _open else 0.22))
	var k := places.push
	var dull := lerpf(AudioBuses.OPEN, 900.0, sqrt(k)) if not places.title else AudioBuses.OPEN
	AudioBuses.world.cutoff_hz = dull
	song.ceiling = dull
	var sky := lerpf(-13.0, 0.0, pow(places.sky, 0.6))      # what a roof and four walls take off the weather
	AudioBuses.push_back({"World": -15.0 * k, "Song": -9.0 * k, "Dawn": -9.0 * k, "Score": -14.0 * k, "Outdoor": sky - 9.0 * k,
		"Indoor": -9.0 * k, "Talk": -12.0 * k, "Radio": -12.0 * k})


func _later(t: float, what: Callable) -> void:
	_soon.append({"t": t, "do": what})


func _after(dt: float) -> void:
	var i := 0
	while i < _soon.size():
		_soon[i].t -= dt
		if _soon[i].t <= 0.0:
			var f: Callable = _soon[i].do
			_soon.remove_at(i)
			f.call()
		else:
			i += 1


# --------------------------------------------------------------------------
# Three ways to sound
# --------------------------------------------------------------------------
func own(sound: String, gain := 0.0, pitch := 1.0) -> AudioVoices.Voice:
	return voices.play(sound, gain, pitch)


func beside(w: World, sound: String, at: Vector2, gain := 0.0, pitch := 1.0) -> AudioVoices.Voice:
	## Close enough to touch: only left and right matter.
	return voices.place(sound, AudioEar.side(w, at), 1.0, 0, gain, pitch)


func away(w: World, sound: String, at: Vector2, reach: float, gain := 0.0, pitch := 1.0, least := 0.0) -> AudioVoices.Voice:
	## Something with a place but no wave of its own.
	var line := AudioEar.line(w, at)
	var part := maxf(least, AudioEar.share(line.x, reach))
	return voices.place(sound, AudioEar.side(w, at), part, AudioEar.dull(line.y, part), gain, pitch)


static func _cell(p: Vector2) -> Vector2i:
	return Vector2i(p.round())


func _surface(w: World, g: String, at: Vector2) -> String:
	if w.rain > 0.24 and not w.campus.indoor(at) and g != "g":
		return "wet"
	return FLOOR.get(g, "conc")


# --------------------------------------------------------------------------
# Waves that reach the player
# --------------------------------------------------------------------------
func _heard(e: Dictionary, w: World) -> void:
	var src: String = e.get("src", "")
	match e.kind:
		"song":
			song.heard(e)
			return
		"horn":
			places.horn.heard(e)
			return
		"cook":
			_cook = {"lost": e.loud - e.level if e.level > 0.0 else 99.0, "t": 0.0}
			return
		"cart":
			return             # wheels are a loop, see _rolling
	if src == "player":
		return                 # played when it happened
	var d := w.player.pos.distance_to(e.pos) / 16.0
	var line := AudioEar.line(w, e.pos)
	var reach := maxf(e.loud, REACH.get(e.kind, 0.0))
	var lost: float = e.loud - e.level if e.level > 0.0 else line.x
	var part := AudioEar.share(lost, reach)
	var walls := minf(line.y, maxf(0.0, lost - d))
	var gain := 0.0
	var pitch := 1.0
	var sound := ""
	match e.kind:
		"step":
			var q: Dictionary = _steps.get(src, {})
			sound = "step_" + _surface(w, q.get("g", "c"), e.pos)
			gain = 0.0 if q.get("run", false) else -3.0
		"growl":
			sound = "growl"
			if _spots.get(_cell(e.pos), "") == "player":
				part = maxf(part, 0.55)        # being seen is never lost in the rain
				walls = minf(walls, 4.0)
		"bang", "scratch":
			_blow(e, w, part, walls)
			return
		"crash":
			if src == "gate":
				return             # has a sound of its own, heard at once and everywhere
			sound = "break_down"
		"fall":
			_later(0.16, func() -> void: voices.place("drop_body", AudioEar.side(w, e.pos), part, AudioEar.dull(walls, part)))
			return
		"door":
			_swing(_swings.get(_cell(e.pos), {}), AudioEar.side(w, e.pos), part, AudioEar.dull(walls, part))
			return
		"shove":
			sound = "shove_hit"
			gain = -3.0
		"bump":
			sound = "cart_bump"
		"put":
			sound = "put_down"
		"voice":
			sound = "call"
		"knock":
			sound = "knock"
		_:
			sound = "thud"     # a kind of noise this file has not met yet still makes one
	voices.place(sound, AudioEar.side(w, e.pos), part, AudioEar.dull(walls, part), gain, pitch)


func _blow(e: Dictionary, w: World, part: float, walls: float) -> void:
	var q: Dictionary = _bangs.get(_cell(e.pos), {})
	var kind: String = q.get("kind", "slide")
	if kind == "gate" and _gate > 0.0:
		part = maxf(part, 0.42)
		walls = 2.0
	var side := AudioEar.side(w, e.pos)
	var dull := AudioEar.dull(walls, part)
	if e.kind == "scratch":
		if kind == "gate":
			voices.place("gate_bang", side, part, dull, -9.0, 0.94)
		else:
			voices.place("scratch", side, part, dull, 0.0, 0.86 if kind in ["metal", "shutter"] else 1.0)
		return
	var sound: String = {"metal": "bang_metal", "shutter": "bang_metal", "gate": "gate_bang", "table": "bang_table"}.get(kind, "bang_slide")
	voices.place(sound, side, part, dull, 1.5 * (1.0 - q.get("hp", 1.0)))


func _swing(q: Dictionary, side: float, part: float, dull: int) -> void:
	var opens: bool = q.get("open", true)
	var quiet: bool = q.get("quiet", false)
	match q.get("kind", "slide"):
		"metal", "gate":
			voices.place("metal_open", side, part, dull, (-11.0 if quiet else 0.0) - (0.0 if opens else 7.0), 1.0 if opens else 0.9)
		"shutter":
			voices.place("shutter", side, part, dull, -9.0 if quiet else 0.0, 1.0 if opens else 0.93)
		_:
			voices.place("slide_soft" if quiet else ("slide" if opens else "slide_in"), side, part, dull)


# --------------------------------------------------------------------------
# Events
# --------------------------------------------------------------------------
func _event(e: Dictionary, w: World) -> void:
	var at: Vector2 = e.get("pos", w.player.pos)
	match e.e:
		"heard":
			_heard(e, w)
		"noise":
			if e.kind == "door" and e.src == "player":
				_swing(_swings.get(_cell(at), {}), AudioEar.side(w, at), 1.0, 0)
			elif e.kind == "bump" and e.src == "player":
				own("cart_bump")
		# --- bodies ---
		"step":
			_steps[e.who] = e
			if e.who == "player":
				var soft: bool = e.get("sneak", false)
				own(("soft_" if soft else "step_") + _surface(w, e.g, at), 2.5 if e.get("run", false) else 0.0)
		"shove":
			own("whoosh")
		"shove_miss":
			own("cloth")
		"shove_hit":
			beside(w, "shove_hit", at, minf(3.0, 1.5 * (int(e.get("n", 1)) - 1)))
			_later(0.05, func() -> void: beside(w, "stagger", at))
		"mate_shove":
			away(w, "whoosh", at, 9.0)
			_later(0.06, func() -> void: away(w, "stagger", at + e.get("dir", Vector2.ZERO) * 14.0, 9.0))
		"thud":
			away(w, "thud", at, 10.0)
		"throw":
			own("throw")
		"can_land":
			away(w, "can_land", at, Tune.L_CAN * 1.3, -6.0 if e.get("g", "") in ["g", "r"] else 0.0, 0.92 if e.get("g", "") in ["g", "r"] else 1.0)
		"empty_hand":
			own("empty_hand")
		"hurt":
			if e.get("soaked", false):        # teeth in padding: straps and a dull knock, no voice
				own("wear", 7.0, 1.12)
				own("thud", -2.0, 1.1)
			else:
				own("hurt")
				own("thud", -5.0)
		"swing":
			# the whistle belongs to the moment the stick comes through, not to the drawing back
			var land: float = Items.WEAPON.get(e.get("kind", ""), Items.WEAPON.mop).land
			var heavy: bool = e.get("kind", "") in ["bat", "spike"]
			_later(maxf(0.0, land - 0.12), func() -> void: own("swing_heavy" if heavy else "swing"))
		"swing_hit":
			beside(w, CLUB.get(e.get("kind", ""), "club"), at, -6.0 if e.get("weak", false) else 0.0, 1.12 if e.get("kind", "") == "spear" else 1.0)
		"sick_hit":
			if e.get("left", 0.0) > 0.0:
				_later(0.07, func() -> void: away(w, "stagger", at, 9.0, -2.0))
		"down":
			own("down")
			voices.hush(0.5, true)
			own("down", -4.0, 0.9)
		"call":
			own("whisper" if w.player.sneak else "call", 0.0, 0.95 if e.get("home", false) else 1.0)
		"obey":
			var who: String = e.who
			_later(0.28, func() -> void:
				if not talk.says(who):
					away(w, "yes_" + who, at, 14.0))
		"brace":
			own("cloth", 4.0)
			own("shut_soft", 6.0)
		# --- moving things ---
		"grab":
			own("grab")
			if e.get("kind", "") == "cart":
				own("rattle", -9.0)
		"release":
			if e.get("kind", "") != "table":
				own("let_go")
			elif e.get("wedge", "") == "":
				own("table_down")
		"wedge":
			own("wedge")
		"turn":
			own("turn")
		"wheel":
			_wheel(e, w, at)
		"scrape":
			own("scrape")
		"bump":
			pass               # the noise that comes with it knows who pushed
		"plug":
			own("plug")
			if w.mains:
				_later(0.16, func() -> void: beside(w, "amp_on", at))
		# --- song ---
		"song_start":
			own("switch")
			away(w, "amp_on", at, 14.0, -5.0)
		"song_stop":
			_song_stop(e, w, at)
		"song_end":
			away(w, "amp_off", at, 12.0, -8.0)
		"song_no":
			own("switch")
			_later(0.09, func() -> void: own("dull"))
		"volume":
			own("pick", 0.0, [0.84, 1.0, 1.19][clampi(int(e.get("vol", 1)), 0, 2)])
		# --- power, lamps, food ---
		"battery_in":
			own("battery_in")
			if e.get("where", "") == "speaker":
				_later(0.35, func() -> void: away(w, "amp_on", w.speaker().pos, 10.0, -3.0))
			elif e.get("where", "") == "strip":
				_later(0.3, func() -> void: own("lamp_on"))
		"lamp_on", "lamp_off", "lamp_out":
			away(w, e.e, at, 11.0)
		"cook":
			own("cook_on")
		"meal_ready":
			away(w, "cook_done", at, 16.0)
		"ate":
			own("let_go", -3.0)
		# --- doors ---
		"door":
			_swings[_cell(at)] = e
		"door_shut":
			_shut(e, w, at)
		"door_blocked":
			away(w, "thud", at, 9.0, -7.0, 1.15)
		"locked":
			own("locked")
		"knock":
			own("knock")
		"unlatch":
			away(w, "latch", at, 8.0)
		"unlock":
			own("latch", -4.0)
		"bang":
			_bangs[_cell(at)] = e
		"door_crack":
			away(w, "crack", at, 20.0, 0.0 if e.get("left", 0.5) < 0.4 else -3.0)
		"table_moved":
			away(w, "table_moved", at, 18.0)
		"pried":
			own("let_go", 2.0, 0.8)
		"plank_broken":
			away(w, "snap", at, 22.0, 2.0)
			_later(0.09, func() -> void: away(w, "crack", at, 20.0, -3.0))
		"door_broken":
			if e.get("kind", "") == "gate":       # every other door is heard when its crash arrives
				var line := AudioEar.line(w, at)
				var part := maxf(0.62, AudioEar.share(line.x, 70.0))
				voices.place("gate_fall", AudioEar.side(w, at), part, mini(1, AudioEar.dull(line.y, part)))
		# --- hands ---
		"work":
			var toil := _toil_of(w, e.get("kind", ""))
			_toil = toil[1] if not toil.is_empty() else 0.0
			_busy = own(toil[0] if not toil.is_empty() else WORK.get(e.get("kind", ""), "cloth"))
			if e.get("kind", "") == "board":
				_later(0.42, func() -> void: own("rattle", -4.0))
		"rummage":
			beside(w, "let_go", at, -5.0, 1.2)       # the door of it; the rest is work
		"made":
			own("made")
		"make_no", "heal_no":
			own("dull")
		"wear":
			own("wear")
		"unwear":
			own("wear", -3.0, 0.9)
		"gear_broken":
			own("snap", 0.0 if e.get("slot", "") == "weapon" else -4.0, 1.0 if e.get("slot", "") == "weapon" else 0.86)
		"level":
			own("level")
		"learned":
			own("pen", 4.0)
		"settled":
			own("stomach")
		"hungry":
			own("stomach", 3.0 if e.get("empty", false) else 0.0)
		"munch":
			own("munch")
		"ring_out":
			away(w, "let_go", at, 10.0, -4.0, 1.3)   # the spring has run down
		"work_stop":
			voices.let_go(_busy, 0.1)
			_busy = null
		"take":
			own(TAKE.get(e.get("kind", ""), "take"))
		"put":
			own(PUT.get(e.get("kind", ""), "put_down"))
		"load":
			own(PUT.get(e.get("kind", ""), "put_down"))
			own("rattle", -6.0)
		"full", "nothing", "no_room", "sleep_no":
			own("dull")
		"pick_next":
			own("pick")
		"bandaged":
			own("cloth", 5.0)
		# --- infected ---
		"arrive":
			away(w, "sick_alert", at, 16.0, -5.0, 0.94)
		"turned":
			away(w, "sick_alert", at, 11.0)
		"spotted":
			_spots[_cell(at)] = e.get("who", "")
		"windup":
			away(w, "windup", at, 11.0)
		"lunge":
			away(w, "lunge", at, 12.0)
		"tired":
			away(w, "tired", at, 11.0)
		# --- companions ---
		"mate_hurt":
			away(w, "gasp_" + String(e.who), at, 20.0)
			away(w, "thud", at, 12.0, -6.0)
		"mate_down":           # worse than a bite, and never out of earshot: there is a radio
			away(w, "mate_down", at, 24.0, 0.0, 1.0, 0.35)
		"mate_up":
			away(w, "cloth", at, 9.0, 5.0)
			_later(0.12, func() -> void: own("breath_out", 6.0, 0.94))
			var up: String = e.who
			_later(0.5, func() -> void:
				if not talk.says(up):
					away(w, "yes_" + up, at, 14.0))
		"mate_dead":
			own("breath_in", 6.0, 0.9)
		"stumble":
			away(w, "thud", at, 20.0, -4.0)
			away(w, "gasp_" + String(e.get("who", "man")), at, 30.0)
		"hidden":
			away(w, "cloth", at, 7.0, 4.0)
		"arrived":
			away(w, "put_down", at, 9.0, -3.0)
		"on_cart":
			own("cloth", 5.0)
			own("rattle")
		"off_cart":
			away(w, "cloth", at, 7.0, 5.0)
			away(w, "let_go", at, 8.0)
		"say":
			talk.say(e.who, e.key, e.get("radio", false))
			if e.key == "cen_late":
				places.came_late()
		"announce":
			talk.announce(e.key)
		# --- story ---
		"slot_used":
			own("pen", 4.0)
		"gate_first":
			_gate = 9.0
			_bangs[_cell(at)] = {"kind": "gate"}
			for k: Array in [[0.0, 0.0], [0.55, -3.0], [1.35, 1.0]]:
				_later(k[0], func() -> void: away(w, "gate_bang", at, 40.0, k[1], 1.0, 0.45))
		"siren":
			places.siren()
		"flicker":
			own("lamp_off", -3.0, 0.9)
		"blackout":
			places.blackout()
		"rain_up":
			places.thunder(1)
		"storm":
			places.thunder(0, 1.0)
		"dawn":
			voices.hush(0.4)
			talk.reset()
		"rest":
			own("blanket")
		"rest_stop":
			own("cloth", 5.0)
			if e.get("why", "") != "self":
				own("breath_in", 5.0)
		"roll_start":
			own("page")
		"roll_name":
			_roll(e, w, at)
		"roll_end":
			own("page")
			places.roll_end(w)
		"plan_set":
			own("chalk")
		"horn":
			own("switch")
			places.start_horn(at)
		_:
			if not SILENT.has(e.e):
				unknown[e.e] = unknown.get(e.e, 0) + 1


func _wheel(e: Dictionary, w: World, at: Vector2) -> void:
	## The loop carries the rolling; this is the loose bolt.
	var cart: bool = e.get("kind", "") == "cart"
	if e.get("g", "") in ["g", "r"] or AudioBank.shared().rng.randf() > (0.75 if e.get("run", false) else 0.4):
		return
	away(w, "rattle", at, 9.0, (-5.0 if cart else -14.0) + (3.0 if e.get("run", false) else 0.0))


func _song_stop(e: Dictionary, w: World, at: Vector2) -> void:
	var why: String = e.get("why", "")
	song.stop(why)
	match why:
		"dead", "blackout":
			away(w, "sag", at, 20.0, -2.0)
		"battery", "no_socket":
			own("plug", -3.0)
			away(w, "amp_off", at, 14.0)
		_:
			own("switch")
			away(w, "amp_off", at, 14.0, -5.0)


func _shut(e: Dictionary, w: World, at: Vector2) -> void:
	var quiet: bool = e.get("quiet", false)
	var d: Door = w.doors.get(e.get("id", ""))
	match d._kind if d != null else "slide":
		"metal", "gate":
			away(w, "metal_shut", at, 6.0 if quiet else 16.0, -16.0 if quiet else 0.0)
		"shutter":
			pass               # its own sound ends in the thump
		_:
			away(w, "shut_soft" if quiet else "shut", at, 6.0 if quiet else 11.0)


func _roll(e: Dictionary, w: World, at: Vector2) -> void:
	## A name, a tick, an answer. Without the answer there is only the room, and somebody's
	## telephone on an empty desk.
	own("pen")
	var who: String = e.get("who", "")
	if not e.get("here", false):
		_later(1.5, func() -> void: away(w, "phone", at, 16.0))
	elif who != "player":
		_later(0.62, func() -> void: away(w, "yes_" + who, at, 18.0, 2.0))
	else:
		_later(0.62, func() -> void: own("talk_player", 2.0, 0.94))


# --------------------------------------------------------------------------
# Things that go on
# --------------------------------------------------------------------------
func _loss(w: World, key: String, at: Vector2, dt: float) -> Vector2:
	## The straight line, remembered for a tenth of a second.
	var q: Array = _line.get(key, [0.0, Vector2.ZERO])
	q[0] -= dt
	if q[0] <= 0.0:
		q[0] = 0.1
		q[1] = AudioEar.line(w, at)
	_line[key] = q
	return q[1]


func _rolling(w: World, dt: float) -> void:
	var held := w.player.grab
	for id: String in ["speaker", "cart", held]:
		if id == "" or not w.things.has(id):
			continue
		var th: Thing = w.things[id]
		var v := th.pos.distance_to(th._prev) / Tune.DT if th.at == "" else 0.0
		if v > 400.0:
			v = 0.0            # placed, not rolled
		_speed[id] = lerpf(_speed.get(id, 0.0), v, 1.0 - exp(-dt / 0.06))
		if id == held and th.kind != "table":
			continue           # already looked at under its own name
		if _speed[id] < 2.0:
			continue
		var side := AudioEar.side(w, th.pos)
		var part := 1.0
		var dull := 0
		if id != held:
			var l := _loss(w, id, th.pos, dt)
			part = AudioEar.share(l.x, 11.0)
			dull = AudioEar.dull(l.y, part)
		match th.kind:
			"speaker":
				var k: float = _speed[id] / Tune.PUSH_SPEAKER
				voices.hold(id, "roll_speaker", pow(minf(k, 1.0), 0.7), side, part, dull, 0.75 + 0.3 * k)
			"cart":
				var k: float = _speed[id] / Tune.CART_EMPTY
				var soft := w.campus.ground(th.pos) in ["g", "r"]
				var full := th.rider != "" or th.cargo != ""
				voices.hold(id, "roll_soft" if soft else ("roll_load" if full else "roll_cart"), pow(minf(k, 1.2), 0.8), side, part, dull, 0.72 + 0.36 * k)
			"table":
				voices.hold(id, "drag_table", pow(minf(_speed[id] / Tune.PUSH_TABLE, 1.0), 0.6), side, 1.0, 0, 0.85 + 0.2 * _speed[id] / Tune.PUSH_TABLE)


func _machines(w: World, dt: float) -> void:
	var sp := w.speaker()
	var bat := w.battery_at("speaker")
	var live := sp.socket != "" if w.mains else (bat != null and bat.charge > 0.05)
	if live and sp.pos.distance_squared_to(w.player.pos) < 130.0 * 130.0:
		var l := _loss(w, "hum", sp.pos, dt)
		var part := AudioEar.share(l.x, 7.0)
		voices.hold("amp", "amp_hum", 0.35 if sp.playing else 1.0, AudioEar.side(w, sp.pos), part, AudioEar.dull(l.y, part))
	_cook.t += dt
	if w.is_set("cooking"):
		var at := w.anchor("cooker")
		var l := _loss(w, "cook", at, dt)
		var lost: float = minf(l.x, _cook.lost) if _cook.t < 2.0 else l.x
		var part := AudioEar.share(lost, Tune.L_COOK)
		var rise := smoothstep(0.0, 3.0, float(w.flags.get("cook_t", 0.0)))
		voices.hold("pot", "simmer", 0.25 + 0.75 * rise, AudioEar.side(w, at), part, AudioEar.dull(l.y, part), 0.92 + 0.12 * rise)


func _clocks(w: World, dt: float) -> void:
	## An alarm can rings for as long as the world says so. One pull of the bell is a second and
	## its tail runs into the next.
	for id: String in _clock.keys():
		if not w.things.has(id) or (w.things[id] as Thing)._ring <= 0.0:
			for v: AudioVoices.Voice in _clock[id][1]:
				if v.sound == "ring":
					voices.let_go(v, 0.06)
			_clock.erase(id)
	for th: Thing in w.things.values():
		if th._ring <= 0.0:
			continue
		if not _clock.has(th.id):
			_clock[th.id] = [0.0, []]
		var q: Array = _clock[th.id]
		q[0] -= dt
		if q[0] <= 0.0:
			q[0] = maxf(0.0, q[0] + 1.0)
			q[1] = (q[1] as Array).filter(func(v: AudioVoices.Voice) -> bool: return v.p.playing)
			var v := away(w, "ring", th.pos, Tune.L_RING)
			if v != null:
				q[1].append(v)


static func _toil_of(w: World, kind: String) -> Array:
	return TOIL.get("nail" if kind == "make" and w.player.busy_on == "board" else kind, [])


func _working(w: World, dt: float) -> void:
	var toil := _toil_of(w, w.player.busy)
	if toil.is_empty():
		if _toil > 0.0:                # done or broken off: no tail beyond the work
			_toil = 0.0
			voices.let_go(_busy, 0.18)
			_busy = null
		return
	_toil -= dt
	if _toil <= 0.0:
		_toil = toil[1]
		_busy = own(toil[0])


func _breathe(w: World, dt: float) -> void:
	## Out of breath is a number the player should not have to look at.
	var p := w.player
	var need := clampf((42.0 - p.stamina) / 42.0, 0.0, 1.0)
	if p._winded:
		need = maxf(need, 0.6)
	if p.hp <= 0 or need <= 0.0 or w.phase == "day" and need < 0.3:
		_breath = 0.25
		_in = true
		return
	_breath -= dt
	if _breath <= 0.0:
		var gain := lerpf(-9.0, 1.0, need) - (7.0 if p.sneak else 0.0)
		own("breath_in" if _in else "breath_out", gain, lerpf(0.96, 1.05, need))
		_breath = lerpf(0.95, 0.44, need) * (0.9 if _in else 1.15)
		_in = not _in


func _infected(w: World, dt: float) -> void:
	## Feet and throats of whoever is near enough. Which one you hear is a matter of distance,
	## so a crowd is a few voices, not thirty.
	var bank := AudioBank.shared()
	var p := w.player.pos
	for s in w.sick:
		if s.delay > 0.0:
			continue
		var d2 := s.pos.distance_squared_to(p)
		if d2 > 210.0 * 210.0:
			continue
		var hunting := s.mode in ["chase", "recover"]
		var pace := 9.0 + s.vel.length() * 0.14
		if s.walked - float(_tread.get(s.n, 0.0)) > pace:
			_tread[s.n] = s.walked
			away(w, "shuffle", s.pos, 9.0 if hunting else 6.5, 2.0 if hunting else 0.0, 1.15 if hunting else 1.0)
		if not _moan.has(s.n):
			_moan[s.n] = bank.rng.randf_range(0.4, 6.0)
		_moan[s.n] -= dt
		if _moan[s.n] > 0.0 or s.mode in ["windup", "lunge", "stagger"]:
			continue
		if hunting:
			_moan[s.n] = bank.rng.randf_range(0.8, 1.7)
			away(w, "sick_chase", s.pos, 13.0)
		else:
			_moan[s.n] = bank.rng.randf_range(3.0, 8.5) * (1.6 if d2 > 110.0 * 110.0 else 1.0)
			away(w, "sick_idle", s.pos, 8.0, 0.0, 0.9 + 0.03 * (s.n % 7))


func _waiting(w: World, dt: float) -> void:
	## In the morning the desks of those who are missing keep ringing.
	if w.phase != "dawn" or w.is_set("rolling") or not w.campus.in_zone(w.player.pos, "base"):
		return
	_phone -= dt
	if _phone > 0.0:
		return
	_phone = AudioBank.shared().rng.randf_range(17.0, 31.0)
	for id: String in ["man", "you", "cen"]:
		if not w.campus.in_zone((w.mates[id] as Mate).pos, "base") and not w.is_set("read_" + id):
			away(w, "phone", w.anchor("seat_" + id), 15.0, -3.0)
			return
