class_name Drive
extends RefCounted
## Runs a bot script against the bare simulation, faster than real time.


static var live := false      ## print the story as it happens, to see where a run hangs


static func run(w: World, script: Callable, limit := 2400.0) -> Bot:
	## `script` is a coroutine taking the bot. Ends when it returns or the time is up.
	var b := Bot.new(w)
	var done := [false]
	var shown := 0
	var body := func() -> void:
		await script.call(b)
		done[0] = true
	body.call()
	while not done[0] and w.time < limit:
		w.tick(b.o)
		b.o.clear_edges()
		listen(b, w.events)
		w.events.clear()
		b.after_tick()
		if live:
			while shown < b.story.size():
				print(b.story[shown])
				shown += 1
	if not done[0]:
		b.fail("script did not finish")
	b.halt()
	return b


static func listen(b: Bot, events: Array[Dictionary]) -> void:
	for e in events:
		match e.e:
			"say":
				b.story.append("%6.1f %s   %s%s: %s" % [b.w.time, Lines.clock(b.w.clock), Lines.NAMES.get(e.who, e.who), "(無線電)" if e.radio else "", Lines.say(e.key)])
			"door":
				if String(e.id).begins_with("base") or e.id == "clinic_w":
					b.story.append("%6.1f %s   [door %s] open %s" % [b.w.time, Lines.clock(b.w.clock), e.id, e.open])
			"door_broken", "door_crack", "hurt", "down", "song_start", "song_stop", "song_end", "blackout", "siren", "wedge", "plug", "slot_used", \
			"lamp_out", "table_moved", "hidden", "on_cart", "off_cart", "arrived", "wave", "wave_over", "nightfall", "dusk", "plan_done", "bell", "bitten", "made", "mate_hurt", "panel", "roll_name", "roll_end", "rain_up", "storm", "save", "sleep_no", "dawn", "door_blocked", "song_no", "spotted":
				var more: Dictionary = e.duplicate()
				more.erase("e")
				more.erase("pos")
				if e.e == "hurt" or e.e == "mate_hurt":
					var near := []
					for s in b.w.sick:
						if s.delay <= 0.0 and s.pos.distance_to(b.w.player.pos) < 170.0:
							near.append("%d %s %s>%s@%d" % [s.n, s.group, s.mode, s.tgt, int(s.pos.distance_to(b.w.player.pos))])
					more["at"] = "%s (%.1f, %.1f)" % [b.w.campus.zone_id(b.w.player.pos), b.w.player.pos.x / 16.0, b.w.player.pos.y / 16.0]
					more["st"] = int(b.w.player.stamina)
					more["near"] = near
				b.story.append("%6.1f %s   [%s] %s" % [b.w.time, Lines.clock(b.w.clock), e.e, more if not more.is_empty() else ""])


static func write(b: Bot, name: String) -> void:
	var dir := OS.get_environment("ROLLCALL_OUT")
	if dir == "":
		dir = "D:/AI-Workspace/test-output/RollCall/sim"
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir + "/" + name + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"trail": b.trail, "marks": b.marks, "failed": b.failed, "state": b.state(), "log_book": b.w.log_book, "seed": b.w.seed_value}))
	f = FileAccess.open(dir + "/" + name + ".txt", FileAccess.WRITE)
	f.store_string("\n".join(b.story))
