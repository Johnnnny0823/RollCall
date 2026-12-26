extends SceneTree
## Night 2 in the classroom under different preparations, played by the bot from a set-up morning.
## For balancing only: the morning is written directly. ++ HOME:PREP:SEED ...
##   HOME  how many companions are back (0-3)     PREP  none, table, board, both, idle (nobody lifts a finger)

func _init() -> void:
	for job: String in OS.get_cmdline_user_args():
		var a := job.split(":")
		_night(int(a[0]), a[1], int(a[2]))
	quit()


func _night(home: int, prep: String, seed_number: int) -> void:
	var ids: Array = ["cen", "you", "man"].slice(0, home)
	var w := Scenes.dawn(seed_number, ids)
	w.flags.rolled = true
	w.flags.ate = true
	w.player.pos = w.anchor("base_center")
	w._after_load()
	if prep in ["board", "both"]:
		for id: String in ["base_e", "base_s"]:
			w.doors[id].plank = Items.BOARD
			w.doors[id].open = false
			w.doors[id].slide = 0.0
		w._dirty = true
	Days.nightfall(w)
	var first := w.day
	var low := {"base_e": 100.0, "base_s": 100.0}
	var hurt := [0]
	var b: Bot
	var script := func(k: Bot) -> void:
		b = k
		if prep in ["table", "both"]:
			for id: String in ["base_e", "base_s"]:
				(w.doors[id] as Door).broken = true
			await Plans._block(k)
			for id: String in ["base_e", "base_s"]:
				(w.doors[id] as Door).broken = false
			w._dirty = true
			await Plans._block(k)
		if prep == "idle":
			await k.until(func() -> bool: return w.phase_t > 300.0, 320.0)
		else:
			await Plans.keep_watch(k)
	var done := Drive.run(w, script, 900.0)
	var kinds := {}
	for t in done.story:
		for q: String in ["door_broken] { \"id\": \"base", "[hurt]", "[mate_hurt]", "[wave_over]"]:
			if q in t:
				kinds[q.left(12)] = int(kinds.get(q.left(12), 0)) + 1
	print("home %d %-5s seed %d: %s  hp %d  e %.0f+%.0f s %.0f+%.0f  %s  t %.0f %s" % [home, prep, seed_number, "through" if w.day > first else ("alive" if w.player.hp > 0 else "DOWN"), w.player.hp,
		w.doors.base_e.hp, w.doors.base_e.plank, w.doors.base_s.hp, w.doors.base_s.plank, kinds, w.phase_t, done.failed.left(60)])
	var still := w.sick.filter(func(s: Sick) -> bool: return s.group == "leaving")
	var near := still.filter(func(s: Sick) -> bool: return minf(s.pos.distance_to(w.doors.base_e._mid), s.pos.distance_to(w.doors.base_s._mid)) < 130.0)
	print("home %d leaving: %d still on the way, %d of them at the classroom doors, wave %d on %s" % [home, still.size(), near.size(), int(w.flags.get("wave_n", 0)), w.is_set("wave_on")])
	Drive.write(done, "siege_%d_%s_%d" % [home, prep, seed_number])
