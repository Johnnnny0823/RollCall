extends Node
## Started by audio_cost.gd.

const FRAMES := 480

var audio: AudioDirector


func _ready() -> void:
	_all.call_deferred()


func _all() -> void:
	Settings.path = "user://audio_cost_settings.json"
	audio = AudioDirector.new()
	add_child(audio)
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
	get_tree().quit(0)


func _look(name: String, w: World) -> void:
	audio.bind(w)
	var all: Array[int] = []
	for i in FRAMES:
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
