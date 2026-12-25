class_name AudioPlaces
extends Node
## Where you are and what time it is: weather, rooms, the crowd, sirens, the night, the morning.
## Everything is worked out from the state of the world, so a loaded game sounds like the one
## that was saved. Events only trigger what happens once.

const QUIET := 1.7             ## seconds of nothing after the power goes
const BAR := 3.0               ## seconds, dawn guitar and metronome
const CALM_DRONE := 0.55

var beds := {}
var guitar: AudioSpot          ## or the metronome, when nobody is there to play
var horn: AudioSpot
var sky := 1.0                 ## how much of the outside reaches the player
var danger := 0.0
var title := false
var push := 0.0                ## 0..1, a menu or a fall pushes the world back

var _voices: AudioVoices
var _bank: AudioBank
var _once: Array[AudioStreamPlayer] = []
var _siren: AudioStreamPlayer
var _look := 0.0
var _open := 1.0
var _threat := 0.0
var _crowd := 0.0
var _thunder := 0.0
var _flick := 0.0
var _flick_on := 1.0
var _hum := 0.0
var _last := ""                ## what the guitar does next: "" plays on, "end" resolves, "stop" just ends
var _bar_at := -1.0
var _late := -1.0
var _phase := ""


func _init(room: AudioVoices) -> void:
	_voices = room
	_bank = AudioBank.shared()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for row: Array in [["day", "Outdoor"], ["crowd", "Outdoor"], ["wind", "Outdoor"], ["rain_light", "Outdoor"], ["rain_heavy", "Outdoor"],
			["birds", "Outdoor"], ["rain_roof", "Indoor"], ["room", "Indoor"], ["drone", "Score"], ["tension", "Score"], ["title", "Music"]]:
		var b := AudioBed.new(row[0], row[1])
		beds[row[0]] = b
		add_child(b.p)
	beds.title.anywhere = false
	beds.title.up = 0.5
	beds.title.down = 0.5
	beds.tension.up = 0.9
	beds.tension.down = 2.6
	for i in 4:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_once.append(p)
	_siren = AudioStreamPlayer.new()
	_siren.stream = _bank.piece("siren")
	_siren.bus = "Outdoor"
	add_child(_siren)
	guitar = AudioSpot.new(_voices)
	guitar.bus = "Dawn"
	horn = AudioSpot.new(_voices)


# --------------------------------------------------------------------------
# Taking over a world
# --------------------------------------------------------------------------
func reset(w: World) -> void:
	for p in _once:
		p.stop()
	_siren.stop()
	guitar.cut()
	horn.cut()
	_last = ""
	_bar_at = -1.0
	_late = -1.0
	_phase = w.phase
	_look = 0.0
	_measure(w)
	sky = _open
	_threat = 0.0
	danger = 0.0
	_thunder = 9.0
	for id: String in beds:
		if id != "title":
			beds[id].cut()
	if w.phase == "day" and w.phase_t < 1.0:
		once("bell", "Outdoor", -20.0)
	if w.phase == "siren":
		siren(w.phase_t)
	elif w.phase == "night" and w.phase_t < _bank.seconds("siren") - 7.0:
		siren(w.phase_t + 6.0)
	var left: float = w.flags.get("horn_t", 0.0)
	if w.phase == "dawn" and left > 0.5:
		horn.start("horn", w.anchor("horn_" + String(w.flags.horn)), Tune.L_HORN, -2.0, 6.4 - left, 0.1)


func once(id: String, bus: String, gain := 0.0, from := 0.0, pitch := 1.0) -> void:
	for p in _once:
		if not p.playing:
			p.stream = _bank.piece(id)
			p.bus = bus
			p.volume_db = gain
			p.pitch_scale = pitch
			p.play(from)
			return


# --------------------------------------------------------------------------
# Things that happen once
# --------------------------------------------------------------------------
func siren(from := 0.0) -> void:
	_siren.volume_db = -3.0
	_siren.play(from)


func blackout() -> void:
	once("blackout", "Indoor", -1.0)


func thunder(i: int, gain := 0.0) -> void:
	once("thunder_%d" % i, "Outdoor", gain - 1.0, 0.0, _bank.rng.randf_range(0.92, 1.04))
	_thunder = _bank.rng.randf_range(14.0, 32.0)


func start_horn(at: Vector2) -> void:
	horn.start("horn", at, Tune.L_HORN, -2.0)


func roll_end(w: World) -> void:
	## She waits for the bar line and plays the note she has kept back. Without her the
	## clockwork ticks one bar more and is stopped.
	if guitar.p.playing:
		var at := fposmod(guitar.position(), BAR)
		_bar_at = BAR - at + (BAR if BAR - at < 0.25 else 0.0)
		_last = "end" if _cen_home(w) else "stop"


func came_late() -> void:
	## She walks in after the roll: the bar is still owed.
	_late = 3.4


func _cen_home(w: World) -> bool:
	return w.campus.in_zone((w.mates.cen as Mate).pos, "base")


# --------------------------------------------------------------------------
# Every frame
# --------------------------------------------------------------------------
func step(w: World, dt: float) -> void:
	_look -= dt
	if _look <= 0.0:
		_look = 0.15
		_measure(w)
	sky = lerpf(sky, _open, 1.0 - exp(-dt / 0.3))
	danger = lerpf(danger, _threat, 1.0 - exp(-dt / (0.5 if _threat > danger else 2.5)))
	if w.phase != _phase:
		_phase = w.phase
		_changed()
	var room := 1.0 - sky
	var t := w.phase_t
	var night := w.phase == "night"
	var rest := w.is_set("resting")
	for id: String in ["rain_light", "rain_heavy", "rain_roof", "wind"]:
		# while the night runs fast the storm swells in its own time
		beds[id].up = 3.0 if rest else 1.2
		beds[id].down = 0.32 if w.phase == "dawn" else (3.0 if rest else 1.2)
	var r := w.rain if night else 0.0
	beds.rain_light.want = smoothstep(0.03, 0.40, r) * (1.0 - 0.5 * smoothstep(0.55, 0.95, r))
	beds.rain_heavy.want = pow(smoothstep(0.25, 1.0, r), 1.15)
	beds.rain_roof.want = smoothstep(0.06, 0.9, r) * smoothstep(0.02, 0.45, room)
	var quiet := smoothstep(QUIET, 7.0, t) if night else 1.0
	match w.phase:
		"day":
			beds.wind.want = 0.0
		"siren":
			beds.wind.want = 0.10 + 0.05 * t
		"night":
			beds.wind.want = quiet * (0.75 + 0.35 * smoothstep(0.1, 0.35, r) - 0.65 * smoothstep(0.45, 0.95, r))
		_:
			beds.wind.want = 0.12
	var hot := 1.0 if w.phase == "day" else (maxf(0.0, 1.0 - t / 3.5) if w.phase == "siren" else 0.0)
	beds.day.want = hot
	beds.crowd.want = _crowd * (1.0 if w.phase == "day" else maxf(0.0, 1.0 - t / 5.0) if w.phase == "siren" else 0.0)
	beds.birds.want = smoothstep(1.0, 4.0, t) if w.phase == "dawn" else 0.0
	beds.room.want = room * quiet
	var deep := smoothstep(20.0, 45.0, t) if night else 0.0
	beds.drone.want = deep * (CALM_DRONE + 0.35 * danger - 0.25 * room)
	beds.tension.want = pow(danger, 1.3) * (1.0 if night else 0.75) * (quiet if night else 1.0)
	beds.title.want = 1.0 if title else 0.0
	for id: String in beds:
		beds[id].step(dt)
	_outside(w, dt)
	_mains(w, dt)
	_morning(w, dt)
	horn.step(w, dt)
	if night and w.rain > 0.66 and not rest:
		_thunder -= dt
		if _thunder <= 0.0:
			thunder(_bank.rng.randi_range(1, 2), _bank.rng.randf_range(-9.0, -2.0))
	elif rest:
		_thunder = maxf(_thunder, 6.0)


func _measure(w: World) -> void:
	## The slower questions, a few times a second.
	var p := w.player.pos
	var o := AudioEar.openness(w, p)
	if o < 1.0:                # an open door lets the weather in
		for d: Door in w.doors.values():
			var far := d._mid.distance_to(p)
			if far < 170.0 and not d.blocks():
				o = minf(0.75, o + 0.35 * (1.0 - far / 170.0))
	_open = o
	var n := 0.0
	for q in w.crowd:
		if not q.gone:
			n += maxf(0.0, 1.0 - q.pos.distance_to(p) / 330.0)
	_crowd = minf(1.0, sqrt(n / 5.0)) if n > 0.0 else 0.0
	var worst := 0.0
	for s in w.sick:
		if s.delay > 0.0 or s.group == "street":
			continue
		var far := s.pos.distance_to(p)
		if far > 260.0:
			continue
		var v := 0.0
		if s.mode in ["chase", "windup", "lunge", "recover", "stagger"]:
			v = 1.0 if s.tgt == "player" else 0.55
		elif s.mode in ["alert", "seek", "search", "bang"]:
			v = 0.38
		elif s.notice > 0.2:
			v = 0.5 * s.notice
		worst = maxf(worst, v * smoothstep(260.0, 60.0, far))
	_threat = worst if w.player.hp > 0 else 0.0


func _changed() -> void:
	if _phase == "night":      # everything electric stops within a breath
		for id: String in ["day", "crowd", "wind", "room"]:
			beds[id].cut()
	elif _phase == "dawn":
		_siren.stop()
		for p in _once:
			p.stop()


func _outside(w: World, dt: float) -> void:
	## The same weather, heard through whatever is between it and the player.
	var hz := 700.0 * pow(30.0, pow(sky, 0.8))
	AudioBuses.outdoor.cutoff_hz = minf(minf(hz, AudioBuses.OPEN), lerpf(AudioBuses.OPEN, 1100.0, sqrt(push)))
	if _siren.playing:
		_siren.volume_db = -3.0


func _mains(w: World, dt: float) -> void:
	## Fluorescent tubes. Before the end they stutter, then they are gone.
	var on := 0.0
	var pitch := 1.0
	if w.mains:
		on = smoothstep(0.35, 0.95, 1.0 - sky)
	elif w.is_set("base_lamp") and w.campus.in_zone(w.player.pos, "base"):
		on = 0.4
	if w.phase == "siren" and w.phase_t > 3.6:
		_flick -= dt
		if _flick <= 0.0:
			_flick = _bank.rng.randf_range(0.04, 0.22)
			_flick_on = 0.0 if _flick_on > 0.0 else _bank.rng.randf_range(0.8, 1.6)
			if _flick_on > 0.0:
				_voices.play("lamp_off", -9.0, _bank.rng.randf_range(1.1, 1.5))
		on = maxf(on, 0.35) * _flick_on
		pitch = 1.0 - 0.05 * (w.phase_t - 3.6)
	_hum = on
	_voices.hold("tubes", "lights", on, 0.0, 1.0, 0, pitch)


func _morning(w: World, dt: float) -> void:
	if w.phase == "dawn" and not w.is_set("rolled") and _last == "":
		var want := "dawn" if _cen_home(w) else "metronome"
		if guitar.id != want and w.phase_t > 3.4:
			if guitar.p.playing:
				guitar.cut()
			guitar.start(want, w.anchor("seat_cen") + Vector2(0, -8), 17.0, 0.0 if want == "dawn" else 3.0)
	if _late > 0.0:
		_late -= dt
		if _late <= 0.0 and w.phase == "dawn":
			guitar.start("last_bar", w.anchor("seat_cen") + Vector2(0, -8), 17.0)
	if _bar_at > 0.0:
		_bar_at -= dt
		if _bar_at <= 0.0:
			if _last == "end":
				guitar.start("last_bar", guitar.at, 17.0)
			else:
				guitar.stop(0.05)
	guitar.step(w, dt)
