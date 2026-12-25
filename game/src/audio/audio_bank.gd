class_name AudioBank
extends RefCounted
## The sounds themselves. Short ones are cut out of a few banks, long ones are streams.
## data/audio.json says where everything is; tools/audio/build.py writes both.

const TABLE := "res://data/audio.json"
const DIR := "res://assets/audio/"
const QOA_FRAME := 2072        ## bytes of one mono block of 5120 samples in an imported WAV
const QOA_HEAD := 8

static var _shared: AudioBank

var song := {}                 ## bpm, env, env_rate, beats
var sounds := {}               ## name -> {bank, takes [[first, count]], gain, pitch, loop}
var pieces := {}               ## name -> {seconds, loop, lufs}
var rng := RandomNumberGenerator.new()      ## never the world's: sound may not change the game
var missing := {}              ## asked for but not there

var _block := 5120
var _raw := {}                 ## bank -> AudioStreamWAV
var _cut := {}                 ## "name 2" -> AudioStreamWAV
var _long := {}                ## piece -> AudioStream
var _last := {}                ## name -> take used last


static func shared() -> AudioBank:
	if _shared == null:
		_shared = AudioBank.new()
		_shared._load()
	return _shared


func _load() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	if not d is Dictionary:
		push_warning("audio: no sound table, the game stays silent")
		return
	song = d.song
	sounds = d.sfx
	pieces = d.pieces
	_block = int(d.block)


func warm() -> void:
	## Load everything now, so that no first bang costs a frame.
	for k: String in sounds:
		for i in (sounds[k].takes as Array).size():
			cut(k, i)
	for k: String in pieces:
		piece(k)


func has(sound: String) -> bool:
	return sounds.has(sound)


func gain(sound: String) -> float:
	return sounds[sound].gain if sounds.has(sound) else 0.0


func any(sound: String) -> AudioStream:
	## A take at random, but never the same twice running.
	if not sounds.has(sound):
		missing[sound] = true
		return null
	var n := (sounds[sound].takes as Array).size()
	var i := 0
	if n > 1:
		i = rng.randi_range(0, n - 2)
		if i >= int(_last.get(sound, n)):
			i += 1
	_last[sound] = i
	return cut(sound, i)


func wobble(sound: String) -> float:
	## A playback speed near 1, so repeats never line up.
	var p: float = sounds[sound].get("pitch", 0.0) if sounds.has(sound) else 0.0
	return 1.0 + rng.randf_range(-p, p)


func cut(sound: String, i: int) -> AudioStream:
	var key := "%s %d" % [sound, i]
	if _cut.has(key):
		return _cut[key]
	var s: Dictionary = sounds[sound]
	var src := _bank(s.bank)
	var out: AudioStreamWAV = null
	if src != null:
		var t: Array = s.takes[i]
		out = _slice(src, int(t[0]), int(t[1]), s.get("loop", false))
	_cut[key] = out
	return out


func piece(id: String) -> AudioStream:
	if _long.has(id):
		return _long[id]
	var path := DIR + id + ".ogg"
	var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
	if s == null:
		missing[id] = true
	elif s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = pieces.get(id, {}).get("loop", false)
	_long[id] = s
	return s


func seconds(id: String) -> float:
	return float(pieces.get(id, {}).get("seconds", 0.0))


func _bank(id: String) -> AudioStreamWAV:
	if not _raw.has(id):
		var path: String = DIR + id + ".wav"
		_raw[id] = load(path) if ResourceLoader.exists(path) else null
		if _raw[id] == null:
			missing[id] = true
	return _raw[id]


func _slice(src: AudioStreamWAV, first: int, count: int, loops: bool) -> AudioStreamWAV:
	## The engine keeps imported WAVs in blocks of 5120 samples that decode on their own.
	## Every take starts on such a block, so a take is a header plus a run of blocks. The header
	## must promise whole blocks: the decoder sizes its buffer by it and always fills a block,
	## so a smaller number writes past the end. The rest of the last block is silence anyway.
	var blocks := ceili(count / float(_block))
	var n := blocks * _block
	var out := AudioStreamWAV.new()
	out.mix_rate = src.mix_rate
	out.stereo = false
	out.format = src.format
	if src.format == AudioStreamWAV.FORMAT_QOA:
		var a := QOA_HEAD + first / _block * QOA_FRAME
		if a + blocks * QOA_FRAME > src.data.size():
			push_warning("audio: the sound table does not fit its bank, run tools/audio/build.py")
			return null
		var raw := src.data.slice(0, 4)
		raw.append_array([(n >> 24) & 255, (n >> 16) & 255, (n >> 8) & 255, n & 255])
		raw.append_array(src.data.slice(a, a + blocks * QOA_FRAME))
		out.data = raw
	elif src.format == AudioStreamWAV.FORMAT_16_BITS:
		out.data = src.data.slice(first * 2, (first + n) * 2)
	else:
		push_warning("audio: bank stored in an unknown format, sound skipped")
		return null
	if loops:
		out.loop_mode = AudioStreamWAV.LOOP_FORWARD
		out.loop_begin = 0
		out.loop_end = count
	return out
