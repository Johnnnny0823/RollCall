extends SceneTree
## First check of the core loop: day set-up at A, siren, cart rescue, door shut, roll call.


func _init() -> void:
	var w := World.fresh(1)
	var t0 := Time.get_ticks_msec()
	var b := Drive.run(w, _play)
	print("\n".join(b.story))
	print("result ", "FAIL " + b.failed if b.failed != "" else "done", " ", b.state(), "  %.1f s wall, %.2f ms/tick" % [(Time.get_ticks_msec() - t0) / 1000.0, float(Time.get_ticks_msec() - t0) / w.tick_n])
	Drive.write(b, "core90")
	quit()


func _play(b: Bot) -> void:
	var w := b.w
	await b.wait(1.0)
	if not await b.push_speaker(w.anchor("socket_a")):
		return
	b.say("speaker at " + w.speaker().socket)
	await b.press("remote")
	await b.until(func() -> bool: return w.is_set("tested"), 8.0)
	await b.press("remote")
	b.say("tested, slots %d" % Story.slots_left(w))
	o_choose(b, "duty:finish")
	await b.until(func() -> bool: return w.phase == "night", 120.0)
	b.say("night")


func o_choose(b: Bot, what: String) -> void:
	b.o.choose = what
