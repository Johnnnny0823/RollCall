class_name AudioBuses
extends RefCounted
## The mixer, built in code so that no resource file has to agree with it.
##
##   Master (limiter)
##     Music    <- Song (dull, pan)  Dawn  Score
##     Sfx      <- World (menu dulls it)  <- Wall, Far (fixed dullness)
##     Ambient  <- Outdoor (dull indoors)  Indoor
##     Voice    <- Talk  Radio (narrow)
##
## The four in the left column follow the player's settings; everything that belongs to the
## world hangs one level lower, where menus can push it back without touching them.

const TREE := [["Music", "Master"], ["Sfx", "Master"], ["Ambient", "Master"], ["Voice", "Master"],
	["Song", "Music"], ["Dawn", "Music"], ["Score", "Music"], ["World", "Sfx"], ["Wall", "World"], ["Far", "World"],
	["Outdoor", "Ambient"], ["Indoor", "Ambient"], ["Talk", "Voice"], ["Radio", "Voice"]]
const WORLDLY := ["Song", "Dawn", "Score", "World", "Outdoor", "Indoor", "Talk", "Radio"]
const OPEN := 20500.0

static var outdoor: AudioEffectLowPassFilter
static var world: AudioEffectLowPassFilter
static var song: AudioEffectLowPassFilter
static var song_pan: AudioEffectPanner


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
