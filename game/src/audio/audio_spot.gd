class_name AudioSpot
extends RefCounted
## One long piece with a place in the world: the guitar at her desk, the horn over the yard.

var p: AudioStreamPlayer2D
var id := ""
var at := Vector2.ZERO
var reach := 16.0              ## tiles
var trim := 0.0                ## dB
var bus := ""                  ## "" = by dullness, like any other sound

var _fade := 0.0
var _want := 0.0
var _tc := 0.3
var _look := 0.0
var _db := -60.0
var _side := 0.0
var _dull := 0
var _fresh := true
var _lost := Vector2(99.0, 0.0)
var _told := 99.0              ## seconds since the simulation last said how much arrives


func _init(room: AudioVoices) -> void:
	p = room.spot()


func start(piece: String, where: Vector2, reach_tiles: float, trim_db := 0.0, from := 0.0, fade := 0.0) -> void:
	id = piece
	at = where
	reach = reach_tiles
	trim = trim_db
	p.stream = AudioBank.shared().piece(piece)
	_want = 1.0
	_fade = 0.0 if fade > 0.0 else 1.0
	_tc = fade
	_fresh = true
	_look = 0.0
	_told = 99.0
	p.play(from)


func stop(seconds := 0.3) -> void:
	_want = 0.0
	_tc = seconds
	id = ""


func cut() -> void:
	p.stop()
	id = ""
	_want = 0.0
	_fade = 0.0


func heard(e: Dictionary) -> void:
	_told = 0.0
	_lost = Vector2(e.loud - e.level if e.level > 0.0 else 99.0, _lost.y)


func position() -> float:
	return p.get_playback_position() + AudioServer.get_time_since_last_mix()


func step(w: World, dt: float) -> void:
	if not p.playing:
		id = ""
		return
	_fade = move_toward(_fade, _want, dt / maxf(_tc, 0.02))
	if _fade <= 0.0 and _want <= 0.0:
		p.stop()
		return
	_look -= dt
	_told += dt
	if _look <= 0.0:
		_look = 0.12
		var line := AudioEar.line(w, at)
		_lost = Vector2(_lost.x if _told < 1.2 else line.x, line.y)
		_dull = AudioEar.dull(minf(line.y, maxf(0.0, _lost.x - w.player.pos.distance_to(at) / 16.0)), AudioEar.share(_lost.x, reach))
	var k := 1.0 if _fresh else 1.0 - exp(-dt / 0.15)
	_fresh = false
	_db = lerpf(_db, maxf(-60.0, AudioEar.db(AudioEar.share(_lost.x, reach))), k)
	_side = lerpf(_side, AudioEar.side(w, at), k)
	p.bus = bus if bus != "" else AudioVoices.BUS[_dull]
	p.position = Vector2(_side * AudioVoices.REACH, 0)
	p.volume_db = _db + trim + linear_to_db(maxf(_fade, 0.0001)) + AudioVoices.even(_side)
