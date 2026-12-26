extends Node
## Started by audio_cost.gd. The Dummy driver mixes 93 ms at a time and everybody who touches the
## sound waits for it, so its worst frames say nothing about a real card. On a real driver
## nothing gets out: the master bus is muted, what is left is turned down by 80 dB, and the
## run stops the moment either is not so. Prove that first on the Dummy driver with ++ --as-real.

const FRAMES := 480

var audio: AudioDirector
var _real := AudioServer.get_driver_name() != "Dummy" or "--as-real" in OS.get_cmdline_user_args()
var _out := AudioEffectCapture.new()
var _loudest := 0.0


func _ready() -> void:
	_all.call_deferred()


func _all() -> void:
	Settings.path = "user://audio_cost_settings.json"
	audio = AudioDirector.new()
	add_child(audio)
	if _real:
		_out.buffer_length = 1.0
		var hush := AudioEffectAmplify.new()
		hush.volume_db = -80.0
		AudioServer.add_bus_effect(0, hush)
		AudioServer.add_bus_effect(0, _out)
		AudioServer.set_bus_mute(0, true)
	await get_tree().process_frame
	await _look("day, among the stalls", Scenes.day(1, "b", 2.0))
	var w := Scenes.day(4, "a", 1.0)
	w.flags.tested = true
	Cuts.start(w, "gate")
	Cuts.stop(w)
	Scenes.run(w, 4.0)
	await _look("people running", w)
	w = Scenes.night(3, "b", false, 25.0)
	await _look("night, quiet corner", w)
	w = Scenes.night(3, "b", false, 25.0)
	var n := 0
	for s in w.sick:
		if s.delay <= 0.0 and s.group != "street" and n < 24:
			s.pos = w.player.pos + Vector2.from_angle(n * 0.7) * (70.0 + 5.0 * n)
			s.home = s.pos
			n += 1
	await _look("night, %d infected near" % n, w)
	await _look("morning", Scenes.dawn(8, ["cen", "you", "man"], "a"))
	print("driver %s, loudest sample left before the mute: %.6f of 1" % [AudioServer.get_driver_name(), _loudest])
	get_tree().quit(0)


func _silent() -> bool:
	if not _real:
		return true
	for v in _out.get_buffer(_out.get_frames_available()):
		_loudest = maxf(_loudest, absf(v.x) + absf(v.y))
	if AudioServer.is_bus_mute(0) and _loudest < 0.002:
		return true
	print("stopped: the sound was not silenced any more")
	get_tree().quit(1)
	return false


func _look(name: String, w: World) -> void:
	audio.bind(w)
	var all: Array[int] = []
	for i in FRAMES:
		if not _silent():
			return
		w.tick(Orders.new())
		var ev := w.events.duplicate()
		w.events.clear()
		var t0 := Time.get_ticks_usec()
		audio.consume(ev, w)
		audio.frame(w, null, 1.0 / 60.0)
		all.append(Time.get_ticks_usec() - t0)
		if i % 4 == 0:
			await get_tree().process_frame
	var sum := 0
	for v in all:
		sum += v
	all.sort()
	print("%-26s middle %4d us   mean %4d us   one in twenty over %4d us   worst %5d us   (yardstick %d us, %d infected, %d people)" % [
		name, all[FRAMES / 2], sum / FRAMES, all[FRAMES * 95 / 100], all[-1], _yardstick(), w.sick.size(), w.crowd.size()])


static func _yardstick() -> int:
	var best := 1 << 30
	for k in 5:
		var t0 := Time.get_ticks_usec()
		var x := 0.0
		for i in 2000:
			x += sqrt(i) * 0.5
		best = mini(best, Time.get_ticks_usec() - t0)
	return best
