class_name AudioSong
extends Node
## The festival song coming out of the speaker. The simulation owns the playhead, because
## everything that listens in this game listens to that number, so the sound follows it: a
## slight change of speed for small errors, a short cross-fade to the right place for real ones.

const BUS := "Song"
const JUMP := 0.028            ## s of average error that is worth a jump
const JUMP_NOW := 0.060        ## s of momentary error that is
const FADE := 0.022            ## s of cross-fade between the two players
const VOLUME := [-9.0, -4.0, 0.0]
const TRIM := -3.0

var on := false
var error := 0.0               ## heard position minus playhead, smoothed
var jumps := 0
var duck := 0.0                ## 0..1, somebody is talking
var bend := 1.0
var ceiling := 20000.0         ## menus dull the song from here

var _decks: Array[AudioStreamPlayer] = []
var _gain: Array[float] = [0.0, 0.0]
var _aim: Array[float] = [0.0, 0.0]
var _pace: Array[float] = [1.0, 1.0]       ## fade speed per second, per deck
var _cur := 0
var _age := 0.0
var _off := 0.0                ## how long the error has been too big
var _sag := -1.0               ## seconds into losing power
var _level := -60.0
var _walls := 0.0
var _side := 0.0
var _look := 0.0
var _path := Vector2.ZERO
var _told := {"t": 99.0, "lost": 99.0, "at": 0.0}     ## last word from the simulation's own wave
var _fresh := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.stream = AudioBank.shared().piece("song")
		p.bus = BUS
		add_child(p)
		_decks.append(p)


func reset() -> void:
	for p in _decks:
		p.stop()
	on = false
	_sag = -1.0
	_told.t = 99.0
	_fresh = true
	duck = 0.0


func heard(e: Dictionary) -> void:
	## The wave found its own way round the corners; that beats any straight line.
	if e.loud > 0.0:
		_told = {"t": 0.0, "lost": e.loud - e.level if e.level > 0.0 else 99.0, "at": 0.0}


func moved() -> void:
	## The ear is suddenly somewhere else; the last wave was not meant for it.
	_look = 0.0
	_told.t = 99.0


func follow(w: World, dt: float, quiet: bool) -> void:
	## quiet = time stands still or runs too fast to follow.
	var sp := w.speaker()
	if sp == null:
		return
	var want := sp.playing and not quiet
	if want and not on:
		start(sp.song)
	elif on and not want:
		on = false
		_let(0.05)
	if on:
		_steer(sp.song, dt)
	_place(w, sp, dt)
	_fades(dt)


# --------------------------------------------------------------------------
# Where in the song
# --------------------------------------------------------------------------
func position() -> float:
	## What is coming out of the loudspeakers right now.
	return _decks[_cur].get_playback_position() + AudioServer.get_time_since_last_mix() - AudioClock.lag()


func start(at: float) -> void:
	on = true
	_sag = -1.0
	error = 0.0
	_seek(at, true)


func stop(why: String) -> void:
	if not on and _sag < 0.0:
		return
	on = false
	if why in ["dead", "blackout"]:
		_sag = 0.0
		_let(0.9)
	else:
		_let(0.03)


func _seek(at: float, first := false) -> void:
	## The other deck takes over at the place where the playhead will be once it is audible.
	var old := _cur
	_cur = 1 - _cur
	var p := _decks[_cur]
	p.pitch_scale = 1.0
	var from := at + AudioClock.ahead()
	if from >= AudioBank.shared().seconds("song") - 0.02:
		_aim[old] = 0.0
		_aim[_cur] = 0.0
		return
	_gain[_cur] = 1.0 if first and from < 0.1 else 0.0       # the opening note keeps its attack
	_aim[_cur] = 1.0
	_pace[_cur] = 1.0 / FADE
	_aim[old] = 0.0
	_pace[old] = 1.0 / FADE
	p.volume_db = _level + linear_to_db(maxf(_gain[_cur], 0.0001))
	p.play(maxf(0.0, from))
	_age = 0.0
	_off = 0.0


func _steer(at: float, dt: float) -> void:
	_age += dt
	if _age < AudioClock.lag() + 0.06:
		return
	var p := _decks[_cur]
	if not p.playing:
		return
	var now := position() - at
	error = now if _age < 0.25 else lerpf(error, now, 1.0 - exp(-dt / 0.18))
	_off = _off + dt if absf(now) > JUMP_NOW else 0.0
	if _off > 0.05 or (_age > 0.4 and absf(error) > JUMP):
		jumps += 1
		_seek(at)
		error = 0.0
		return
	bend = clampf(1.0 - error * 0.35, 0.993, 1.007)
	p.pitch_scale = bend


# --------------------------------------------------------------------------
# From where, and through what
# --------------------------------------------------------------------------
func _place(w: World, sp: Thing, dt: float) -> void:
	_look -= dt
	_told.t += dt
	if _look <= 0.0 or _fresh:
		_look = 0.09
		_path = AudioEar.line(w, sp.pos)
		if _told.t < 1.6 and _told.lost < 90.0 and not AudioEar.elsewhere:
			# corrected for how far the player has walked since
			if _told.at == 0.0:
				_told.at = sp.pos.distance_to(AudioEar.at) / 16.0
			var lost: float = _told.lost + sp.pos.distance_to(AudioEar.at) / 16.0 - _told.at
			if lost < _path.x:
				_path = Vector2(lost, minf(_path.y, maxf(0.0, lost - (_path.x - _path.y))))
	# a moment ahead, so that the chorus arrives at its own level instead of growing into it
	var loud: float = Tune.SONG[Tune.section(minf(sp.song + 0.1, Tune.SONG_LEN - 0.01))][3] * Tune.VOLUMES[sp.vol]
	var goal: float = maxf(-60.0, AudioEar.db(AudioEar.share(_path.x, loud), 26.0)) + VOLUME[sp.vol] + TRIM - 3.5 * duck
	goal -= 10.0 * log(1.0 + _side * _side) / log(10.0)       # the panner adds the far channel to the near one
	var k := 1.0 if _fresh else 1.0 - exp(-dt / 0.12)
	_level = lerpf(_level, goal, k)
	_walls = lerpf(_walls, _path.y + maxf(0.0, _path.x - 14.0) * 0.12, k)
	_side = lerpf(_side, AudioEar.side(w, sp.pos), k)
	_fresh = false
	AudioBuses.song.cutoff_hz = minf(AudioEar.cutoff(_walls), ceiling)
	AudioBuses.song_pan.pan = _side


func _let(seconds: float) -> void:
	for i in 2:
		_aim[i] = 0.0
		_pace[i] = 1.0 / seconds


func _fades(dt: float) -> void:
	if _sag >= 0.0:            # the amplifier runs out of breath
		_sag += dt
		_decks[_cur].pitch_scale = clampf(1.0 - _sag * 0.95, 0.22, 1.0)
	for i in 2:
		_gain[i] = move_toward(_gain[i], _aim[i], _pace[i] * dt)
		var p := _decks[i]
		if not p.playing:
			continue
		if _gain[i] <= 0.0 and _aim[i] <= 0.0:
			p.stop()
			if i == _cur:
				_sag = -1.0
			continue
		p.volume_db = _level + linear_to_db(maxf(_gain[i], 0.0001))
