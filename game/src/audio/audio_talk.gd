class_name AudioTalk
extends Node
## Voices without words: short syllables in time with the subtitle, one voice per person.

const REST := {"，": 0.13, "、": 0.10, "。": 0.21, "？": 0.21, "！": 0.19, "…": 0.24}
const PACE := {"cen": 0.057, "you": 0.062, "man": 0.053, "player": 0.058, "pa": 0.088,
	"guard": 0.075, "girl": 0.066, "zhe": 0.050, "stu_a": 0.052, "stu_b": 0.055, "stu_c": 0.060, "voice": 0.066}      ## seconds per character
const LONGEST := 2.7

var busy := 0.0                ## seconds of speech left, for ducking the song

var _voices: AudioVoices
var _queue: Array[Dictionary] = []
var _chime := AudioStreamPlayer.new()


func _init(room: AudioVoices) -> void:
	_voices = room
	_chime.stream = AudioBank.shared().piece("chime")
	_chime.bus = "Talk"
	_chime.volume_db = -9.0
	add_child(_chime)


func reset() -> void:
	_queue.clear()
	_chime.stop()
	busy = 0.0


func say(who: String, key: String, radio: bool) -> void:
	_drop(who)                 # nobody talks over themselves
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
	_chime.pitch_scale = 0.62 if key.begins_with("pa_ghost") else 1.0
	_chime.play()
	busy = maxf(busy, 2.6)
	_line("pa", Lines.say(key), 2.7, false)


func says(who: String) -> bool:
	for q in _queue:
		if q.who == who:
			return true
	return false


func _line(who: String, text: String, t: float, radio: bool) -> float:
	var pace: float = PACE.get(who, 0.058)
	var end := t + LONGEST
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
			last = _add(t, who, "talk_" + who, 1.06 - 0.016 * n, 0.0, radio)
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
