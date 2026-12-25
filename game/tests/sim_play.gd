extends SceneTree
## Plays whole games through Orders on the bare simulation.
##   sbx.py NAME -- --headless -s res://tests/sim_play.gd ++ PLAN [SEED ...]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var plan := a[0] if a.size() > 0 else "a_all_home"
	var quiet := "--quiet" in a
	Drive.live = "--live" in a
	var bad := 0
	var table := PackedStringArray()
	for q in (a.slice(1) if a.size() > 1 else PackedStringArray(["1"])):
		if not q.is_valid_int():
			continue
		var w := World.fresh(int(q))
		var t0 := Time.get_ticks_msec()
		var b := Drive.run(w, Callable(Plans, plan))
		if not quiet:
			print("\n".join(b.story))
		var ok := b.failed == "" and w.is_set("goal_done")
		bad += 0 if ok else 1
		table.append("%s seed %s: %s  %s  home %s  hp %d  game %.0f s, wall %.1f s, %.2f ms/tick" % [plan, q, "OK" if ok else "NO", b.failed, w.flags.get("home_ids", []), w.player.hp, w.time, (Time.get_ticks_msec() - t0) / 1000.0, float(Time.get_ticks_msec() - t0) / w.tick_n])
		Drive.write(b, "%s_%s" % [plan, q])
	print("\n".join(table))      # last, because the runner cuts the middle out of long output
	quit(bad)
