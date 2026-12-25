extends SceneTree
## What the sound costs: microseconds per frame of AudioDirector.frame in five moments of the
## game, middle value of many frames, next to a fixed piece of work that shows how busy the
## machine is.
##   sbx.py audiocost --timeout 200 -- --headless -s res://tests/audio_cost.gd

var _on := false


func _process(_dt: float) -> bool:
	if not _on:
		_on = true
		root.add_child((load("res://tests/audio_cost_body.gd") as GDScript).new())
	OS.delay_msec(4)
	return false
