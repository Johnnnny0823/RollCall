extends SceneTree


func _init() -> void:
	for place: String in ["a", "b"]:
		var t0 := Time.get_ticks_usec()
		var w := Scenes.night(1, place, false, 25.0)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / (60.0 * 32.1)
		var modes := {}
		for s in w.sick:
			modes[s.mode] = int(modes.get(s.mode, 0)) + 1
		print("night ", place, ": %.2f ms/tick, sick %d " % [ms, w.sick.size()], modes, " cen ", w.mates.cen.mode, " door hp ", w.doors.clinic_w.hp, " clock ", Lines.clock(w.clock))
	var d := Scenes.dawn(1, ["cen", "man"])
	print("dawn ", Lines.clock(d.clock), " home ", d.flags.home_ids, " goal ", Story.goal(d))
	quit()
