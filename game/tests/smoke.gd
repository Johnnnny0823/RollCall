extends SceneTree
## Quick look at the simulation: runs a few minutes with an idle player and prints timings.


func _init() -> void:
	var w := World.fresh(1)
	var o := Orders.new()
	var t0 := Time.get_ticks_usec()
	for i in 60 * 20:
		w.tick(o)
		w.events.clear()
	print("day idle 20 s: %.2f ms/tick" % ((Time.get_ticks_usec() - t0) / 1000.0 / 1200.0))
	print("player ", w.player.pos / 16.0, " cen ", w.mates.cen.pos / 16.0, " ", w.mates.cen.mode)
	quit()
