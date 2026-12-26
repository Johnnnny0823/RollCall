class_name AudioBuses
extends RefCounted
## The mixer, built in code so that no resource file has to agree with it.
##
##   Master (limiter)
##     Music    <- Song (dull, pan)  Dawn  Score
##     Sfx      <- World (menu dulls it)  <- Room (the echo of where the ear is)  <- Wall, Far (fixed dullness)
##     Ambient  <- Outdoor (dull indoors)  <- Mob (many people at once; steps back for warnings)
##              <- Indoor
##     Voice    <- Talk (the same echo)  Radio (narrow)
##
## A sound that was made with its room in it goes to World and skips the echo.
##
## The four in the left column follow the player's settings; everything that belongs to the
## world hangs one level lower, where menus can push it back without touching them.

const TREE := [["Music", "Master"], ["Sfx", "Master"], ["Ambient", "Master"], ["Voice", "Master"],
	["Song", "Music"], ["Dawn", "Music"], ["Score", "Music"], ["World", "Sfx"], ["Room", "World"], ["Wall", "Room"], ["Far", "Room"],
	["Outdoor", "Ambient"], ["Mob", "Outdoor"], ["Indoor", "Ambient"], ["Talk", "Voice"], ["Radio", "Voice"]]
const WORLDLY := ["Song", "Dawn", "Score", "World", "Outdoor", "Indoor", "Talk", "Radio"]
const OPEN := 20500.0
## What a kind of room gives back: size, damping, how much, delay of the first answer in ms, spread, thinned below.
const ROOMS := {
	"none": [0.30, 0.60, 0.0, 12.0, 0.6, 0.10],
	"street": [0.72, 0.75, 0.045, 85.0, 1.0, 0.25],        ## the fronts of two buildings answer, late and little
	"small": [0.22, 0.62, 0.10, 4.0, 0.4, 0.15],
	"class": [0.44, 0.52, 0.15, 11.0, 0.7, 0.12],
	"corridor": [0.62, 0.34, 0.24, 16.0, 0.5, 0.10],
	"tiled": [0.55, 0.10, 0.36, 7.0, 0.6, 0.12],
	"dining": [0.70, 0.42, 0.20, 24.0, 0.9, 0.10],
	"hall": [0.93, 0.30, 0.34, 62.0, 1.0, 0.06],
	"books": [0.34, 0.92, 0.05, 9.0, 0.5, 0.20],
	"lab": [0.48, 0.36, 0.17, 9.0, 0.6, 0.15],
}

static var outdoor: AudioEffectLowPassFilter
static var world: AudioEffectLowPassFilter
static var song: AudioEffectLowPassFilter
static var song_pan: AudioEffectPanner
static var room := "none"      ## whose echo is heard

static var _echo: Array[AudioEffectReverb] = []
static var _echo_at: Array[Vector2i] = []       ## bus and place of each, to switch them off when nothing comes back
static var _wet := 0.0


static func build() -> void:
	## May run again: existing buses are taken over, so a second director adds nothing.
	for row: Array in TREE:
		var i := AudioServer.get_bus_index(row[0])
		if i < 0:
			AudioServer.add_bus()
			i = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, row[0])
		AudioServer.set_bus_send(i, row[1])
		_clear(i)
	_clear(0)
	var top := AudioEffectHardLimiter.new()
	top.ceiling_db = -1.0
	top.release = 0.12
	AudioServer.add_bus_effect(0, top)
	outdoor = _low("Outdoor", OPEN)
	world = _low("World", OPEN)
	song = _low("Song", OPEN)
	_low("Wall", 1900.0)
	_low("Far", 750.0)
	_echo.clear()
	_echo_at.clear()
	room = "none"
	_wet = 0.0
	for bus: String in ["Room", "Talk"]:
		var e := AudioEffectReverb.new()
		e.dry = 1.0
		e.wet = 0.0
		_on(bus, e)
		_echo.append(e)
		var i := AudioServer.get_bus_index(bus)
		_echo_at.append(Vector2i(i, AudioServer.get_bus_effect_count(i) - 1))
		AudioServer.set_bus_effect_enabled(i, _echo_at[-1].y, false)
	song_pan = AudioEffectPanner.new()
	_on("Song", song_pan)
	var thin := AudioEffectHighPassFilter.new()        # a headset's little speaker
	thin.cutoff_hz = 520.0
	_on("Radio", thin)
	_low("Radio", 2900.0)
	var grit := AudioEffectDistortion.new()
	grit.mode = AudioEffectDistortion.MODE_OVERDRIVE
	grit.drive = 0.35
	grit.post_gain = -3.0
	_on("Radio", grit)


static func _clear(i: int) -> void:
	while AudioServer.get_bus_effect_count(i) > 0:
		AudioServer.remove_bus_effect(i, 0)


static func _on(bus: String, fx: AudioEffect) -> void:
	AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), fx)


static func _low(bus: String, hz: float) -> AudioEffectLowPassFilter:
	var f := AudioEffectLowPassFilter.new()
	f.cutoff_hz = hz
	f.resonance = 0.5
	_on(bus, f)
	return f


static func echo(kind: String, dt: float) -> void:
	## Called every frame with the room the ear is in. The old echo dies away before the room
	## changes its size: a reverb whose size jumps while it rings can be heard doing so.
	var goal: float = ROOMS[kind][2] if kind == room else 0.0
	if _wet == goal and kind == room:
		return
	_wet = move_toward(_wet, goal, dt * 1.6)
	if kind != room and _wet <= 0.0:
		room = kind
		for e in _echo:
			e.room_size = ROOMS[kind][0]
			e.damping = ROOMS[kind][1]
			e.predelay_msec = ROOMS[kind][3]
			e.predelay_feedback = 0.18 if kind in ["corridor", "hall", "street"] else 0.05
			e.spread = ROOMS[kind][4]
			e.hipass = ROOMS[kind][5]
	for i in _echo.size():
		_echo[i].wet = _wet
		AudioServer.set_bus_effect_enabled(_echo_at[i].x, _echo_at[i].y, _wet > 0.0)


static func volumes() -> void:
	for row: Array in [["Master", "vol_master"], ["Music", "vol_music"], ["Sfx", "vol_sfx"], ["Ambient", "vol_ambient"], ["Voice", "vol_voice"]]:
		var v := clampf(Settings.num(row[1]), 0.0, 1.0)
		var i := AudioServer.get_bus_index(row[0])
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(pow(v, 1.5), 0.0001)))


static func push_back(db: Dictionary) -> void:
	## Extra dB for buses of the world, by name.
	for bus: String in db:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), db[bus])
