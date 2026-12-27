class_name AudioTalk
extends Node
## Voices without words: short syllables in time with the subtitle, one voice per person.

const REST := {"，": 0.13, "、": 0.10, "。": 0.21, "？": 0.21, "！": 0.19, "…": 0.24}
const PACE := {"cen": 0.057, "you": 0.062, "man": 0.053, "player": 0.058, "pa": 0.088,
	"guard": 0.075, "girl": 0.066, "zhe": 0.050, "stu_a": 0.052, "stu_b": 0.055, "stu_c": 0.060, "voice": 0.066, "suit": 0.056, "pa_t": 0.066}      ## seconds per character
const LONGEST := 2.7

var busy := 0.0                ## seconds of speech left, for ducking the song

var _voices: AudioVoices
var _queue: Array[Dictionary] = []
var _chime := AudioStreamPlayer.new()
var _choke := -1.0             ## seconds until the chime is cut off, -1 = it may finish


func _init(room: AudioVoices) -> void:
	_voices = room
	_chime.stream = AudioBank.shared().piece("chime")
	_chime.bus = "Talk"
	_chime.volume_db = -9.0
	add_child(_chime)


func reset() -> void:
	_queue.clear()
	_chime.stop()
	_choke = -1.0
	busy = 0.0


func say(who: String, key: String, radio: bool) -> void:
	_drop(who)                 # nobody talks over themselves
	if who == "yang":                   # signs, or a message arrives: no voice
		if Lines.say(key).begins_with("（訊息）"):
			_add(0.02, who, "radio_in", 1.5, -6.0, true)
		return
	var t := 0.02
	if radio:
		_add(t, who, "radio_in", 1.0, 0.0, true)
		t += 0.12
	t = _line(who, Lines.say(key), t, radio)
	if radio:
		_add(t + 0.08, who, "radio_out", 1.0, 0.0, true)


func murmur(who: String, voice: String, text: String, pitch := 1.0) -> void:
	## Somebody in the crowd, heard from where they stand: a few syllables in a borrowed voice.
	_drop(who)
	var t := 0.05
	for i in clampi(text.length() / 2, 2, 6):
		_add(t, who, "talk_" + voice, pitch * (1.05 - 0.02 * i), -5.0, false)
		t += PACE.get(voice, 0.056) * 2.0


func announce(key: String) -> void:
	## Four notes, a breath, then the loudspeakers of the whole campus.
	_drop("pa")
	_ring(0.62 if key.begins_with("pa_ghost") else 1.0)
	busy = maxf(busy, 2.6)
	_line("pa", Lines.say(key), 2.7, false)


func fair_pa(key: String, text: String) -> void:
	## The loudspeakers of the fair. `calm_`: somebody who smiles while speaking. `wrong_`: the same person
	## an hour later; the microphone is picked up too fast, and put down before the sentence is over.
	_drop("pa")
	if key.begins_with("race"):         # the microphone at the field is on all the time, nobody rings first
		_line("pa", text, 0.1, false, 4.2, 1.16)
		return
	if not key.begins_with("wrong"):
		_ring(1.06)
		_line("pa", text, 2.5, false, 4.2, 1.07)
		return
	var t := 0.1
	if key.ends_with("0"):         # the chime is started, and stopped after its second note
		_ring(1.0)
		_choke = 0.78
		t = 0.85
	else:
		_chime.stop()
	_add(t, "pa", "pa_squeal", 1.0, 0.0, false)
	t = _line("pa", text.left(maxi(4, text.length() * 3 / 4)), t + 0.75, false, 3.4, 1.0, "pa_t")
	_add(t + 0.03, "pa", "pa_drop", 1.0, 0.0, false)
	busy = maxf(busy, t + 0.5)


func _ring(pitch: float) -> void:
	_choke = -1.0
	_chime.volume_db = -9.0
	_chime.pitch_scale = pitch
	_chime.play()
	busy = maxf(busy, 2.6)


func says(who: String) -> bool:
	for q in _queue:
		if q.who == who:
			return true
	return false


func _line(who: String, text: String, t: float, radio: bool, longest := LONGEST, high := 1.0, voice := "") -> float:
	if voice == "":
		voice = who
	var pace: float = PACE.get(voice, 0.058)
	var end := t + longest
	var n := 0                 # characters since the last pause
	var last := {}
	for ch in text:
		if REST.has(ch):
			if not last.is_empty() and ch == "？":
				last.pitch = 1.13
			elif not last.is_empty() and ch == "！":
				last.gain = 2.5
			t += REST[ch]
			n = 0
			continue
		if n % 2 == 0:         # one syllable for two characters reads as speech; one each rattles
			last = _add(t, who, "talk_" + voice, high * (1.06 - 0.016 * n), 0.0, radio)
		n += 1
		t += pace
		if t > end:
			break
	busy = maxf(busy, t)
	return t


func _add(t: float, who: String, sound: String, pitch: float, gain: float, radio: bool) -> Dictionary:
	var q := {"t": t, "who": who, "sound": sound, "pitch": pitch, "gain": gain, "radio": radio}
	_queue.append(q)
	return q


func _drop(who: String) -> void:
	_queue = _queue.filter(func(q: Dictionary) -> bool: return q.who != who)


func step(w: World, dt: float) -> void:
	busy = maxf(0.0, busy - dt)
	if _choke > 0.0:
		_choke -= dt
	elif _choke > -1.0:            # not a cut: a hand on the button, and a cut would click
		_chime.volume_db -= 900.0 * dt
		if _chime.volume_db < -60.0:
			_chime.stop()
			_choke = -1.0
	var i := 0
	while i < _queue.size():
		var q := _queue[i]
		q.t -= dt
		if q.t > 0.0:
			i += 1
			continue
		_queue.remove_at(i)
		if q.t < -0.25:
			continue           # a hitch: better a gap than a burst
		var b := w.person(q.who)
		if q.radio or b == null or b == w.player:
			_voices.play(q.sound, q.gain, q.pitch, "Radio" if q.radio else "Talk")
		else:
			var line := AudioEar.line(w, b.pos)
			_voices.place(q.sound, AudioEar.side(w, b.pos), AudioEar.share(line.x, 22.0), 0, q.gain, q.pitch, "Talk")
