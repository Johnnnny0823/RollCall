extends SceneTree
## How long saving holds the game, and what makes a loaded night differ from the saved one.

const Scenes := preload("res://tests/sim_scenes.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	Saves.dir = "user://save_time"
	var w := Scenes.night(1, "a", true, 20.0)
	for i in 6:
		var t0 := Time.get_ticks_usec()
		var d := w.to_dict()
		var t1 := Time.get_ticks_usec()
		Saves.settle()
		var t2 := Time.get_ticks_usec()
		Saves.write_later("quick", w)
		var t3 := Time.get_ticks_usec()
		print("to_dict %.1f ms, wait %.1f ms, write_later %.1f ms, %d keys" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, d.size()])
		for k in 3:
			await process_frame
	Saves.settle()
	Saves.discard("quick")
	quit()
