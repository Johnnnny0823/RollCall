extends Node
## Started by view_check.gd. Prints one line per check, "ok" or "FAIL".

var poses: ViewPoses
var view: StageView
var bad := 0


func _ready() -> void:
	_all.call_deferred()


func _all() -> void:
	poses = ViewPoses.new()
	add_child(poses)
	view = poses.view
	await get_tree().process_frame
	var want := OS.get_cmdline_user_args()
	for n: String in ["rebind", "events", "perf", "pixels", "scroll"]:
		if want.is_empty() or n in want:
			await call(n)
	print("view checks: %s" % ("all ok" if bad == 0 else "%d FAILED" % bad))
	get_tree().quit(1 if bad else 0)


func say(good: bool, what: String) -> void:
	if not good:
		bad += 1
	print("%s  %s" % ["ok  " if good else "FAIL", what])


const PHASES := ["day", "siren", "night", "dawn"]


func world(phase: String) -> World:
	match phase:
		"day":
			return Scenes.day(2, "a", 1.0)
		"night":
			return Scenes.night(6, "b", true, 12.0)
		"dawn":
			return Scenes.dawn(8, ["cen", "man"], "a")
	var siren := Scenes.day(4, "b", 1.0)
	siren.flags.tested = true
	siren.flags.place = "b"
	Story._start_siren(siren)
	return siren


func count(n: Node) -> int:
	var k := 1
	for c in n.get_children(true):
		k += count(c)
	return k


# --------------------------------------------------------------------------
func rebind() -> void:
	var sizes := {}
	var objects: Array[int] = []
	for lap in 5:
		for k: String in PHASES:
			poses.bind(world(k))
			poses.play(1.2)
			poses.bind(world(k))
			view.frame(poses.w, 1.0, 0.0)
			await get_tree().process_frame
			await get_tree().process_frame
			var live := 0
			for b in view._fx._lit + view._fx._glow:
				live += 1 if b.on else 0
			var n := count(view)
			if lap == 1:
				sizes[k] = n
			elif lap > 1 and n != sizes[k]:
				say(false, "rebind %s: %d nodes, was %d" % [k, n, sizes[k]])
			if live > 0:
				say(false, "rebind %s: %d particles survived" % [k, live])
		objects.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	say(objects[2] == objects[4], "rebind: 40 binds over four phases, nodes per phase %s, total nodes per lap %s" % [sizes, objects])


func events() -> void:
	## Every event the contract lists, with the fields it promises, in every phase.
	var kinds := {}
	for k: String in PHASES:
		poses.bind(world(k))
		var w := poses.w
		poses.play(0.3)
		var at := w.player.pos + Vector2(20, 0)
		var base := {"pos": at, "n": 3, "dir": Vector2.RIGHT, "who": "you", "kind": "speaker", "id": "base_e", "loud": 9.0, "level": 4.0, "src": "player", "g": "t", "run": true, "sneak": false,
			"hp": 0.4, "angry": true, "quiet": false, "open": true, "left": 1, "sec": 2, "vol": 2, "at": 1.0, "why": "remote", "where": "clinic", "socket": "socket_a", "wedge": "base_e", "to": at,
			"radio": false, "key": "x", "task": "clear", "home": 1, "what": "follow", "here": true, "place": "yard", "name": "duty", "delay": 0.0, "slot": "auto", "door": "base_e", "hot": true}
		var names: Array = "heard say announce step shove shove_hit shove_miss thud throw can_land empty_hand hurt down grab release plug wedge turn no_room wheel scrape bump song_start song_stop song_end song_no section volume battery_in lamp_on lamp_off lamp_out cook meal_ready ate door door_shut door_blocked locked knock unlatch unlock bang door_crack door_broken table_moved work work_stop take put load full nothing pick_next brace call obey arrive turned spotted windup lunge mate_hurt hidden arrived on_cart off_cart stumble mate_shove tired rest rest_stop saved slot_used gate_first siren flicker blackout rain_up storm dawn roll_start roll_name roll_end plan_set horn bandaged supplies sleep_no panel save".split(" ")
		for n: String in names:
			var e := base.duplicate()
			e.e = n
			view.consume([e] as Array[Dictionary], w)
			view.frame(w, 0.5, 1.0 / 60.0)
			kinds[n] = true
		for n: String in "step run cart roll table shove put voice can door bang scratch crash bump song horn knock cook growl".split(" "):
			var e := base.duplicate()
			e.e = "noise"
			e.kind = n
			view.consume([e] as Array[Dictionary], w)
			view.frame(w, 0.5, 1.0 / 60.0)
		for flag: String in ["resting", "cooking", "base_lamp", "clinic_lamp", "rolling"]:
			var had := w.is_set(flag)
			w.flags[flag] = true
			view.frame(w, 0.5, 1.0 / 60.0)
			w.flags[flag] = had
		view.dev_overlay = true
		view.frame(w, 0.5, 0.0)
		await get_tree().process_frame
		view.dev_overlay = false
	say(true, "events: %d kinds and 19 noises in four phases" % kinds.size())


# --------------------------------------------------------------------------
func perf() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	poses.bind(Scenes.night(3, "a", false, 60.0))
	var w := poses.w
	w.phase_t = 400.0
	w.rain = 1.0
	var spots: Array = []
	for i in 40:
		spots.append(Vector2(-150 + (i % 8) * 42, 26 + (i / 8) * 24))
	poses.ring_of_sick(w.speaker().pos, spots)
	poses.place(w.player, w.speaker().pos + Vector2(0, 120), Vector2.UP)
	w.battery_at("speaker").charge = 30.0
	w.flags.clinic_lamp = true
	w.flags.base_lamp = true
	w.speaker().song = 13.0
	Gear.toggle_song(w)
	var rid := get_viewport().get_viewport_rid()
	var world_rid := view._world.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(world_rid, true)
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var o := Orders.new()
	var mine: Array[float] = []
	var whole: Array[float] = []
	var sim: Array[float] = []
	var gpu: Array[float] = []
	var acc := 0.0
	var last := Time.get_ticks_usec()
	while whole.size() < 900:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1e6
		last = now
		if mine.size() > 60:
			whole.append(dt * 1000.0)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(world_rid) + RenderingServer.viewport_get_measured_render_time_gpu(rid))
		acc += minf(dt, 0.05)
		var t0 := Time.get_ticks_usec()
		while acc >= Tune.DT:
			acc -= Tune.DT
			w.tick(o)
			w.player.iframe = 1.0
			w.player.hp = 3
			w.rain = 1.0
			for s in w.sick:
				if s.group != "street" and s.mode != "gather":
					s.enter("gather")
		sim.append((Time.get_ticks_usec() - t0) / 1000.0)
		var ev := w.events.duplicate()
		w.events.clear()
		var t := Time.get_ticks_usec()
		view.consume(ev, w)
		view.frame(w, acc / Tune.DT, dt)
		mine.append((Time.get_ticks_usec() - t) / 1000.0)
	var seen := 0
	for a: StageCast.Actor in view._cast.actors.values():
		if a.kind == "sick" and a.node.visible:
			seen += 1
	print("perf at %s, %d infected drawn (%d in the world), rain %.1f, playing %s, renderer %s / %s" % [get_window().size, seen, w.sick.size(), w.rain, w.speaker().playing,
		RenderingServer.get_video_adapter_name(), RenderingServer.get_rendering_device()])
	print("     consume+frame  avg %.2f ms  p99 %.2f ms" % stats(mine))
	print("     simulation     avg %.2f ms  p99 %.2f ms" % stats(sim))
	print("     gpu            avg %.2f ms  p99 %.2f ms" % stats(gpu))
	print("     draw calls %d  nodes %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	var s := stats(whole)
	say(s[0] < 8.0, "whole frame    avg %.2f ms  p99 %.2f ms" % s)


func stats(a: Array[float]) -> Array:
	var b := a.duplicate()
	b.sort()
	var sum := 0.0
	for v in b:
		sum += v
	return [sum / b.size(), b[int(b.size() * 0.99)]]


# --------------------------------------------------------------------------
func pixels() -> void:
	## Every texel must be an exact zoom x zoom block of one colour when the camera rests.
	for n: String in ["day_stage", "night_stage", "dawn_base", "clinic"]:
		poses.pose(n)
		for i in 90:       # let the camera settle; the world stands still, the weather moves on
			view.frame(poses.w, 1.0, 1.0 / 60.0)
		view.frame(poses.w, 1.0, 0.0)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_window().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var z := view.zoom()
		var small := im.duplicate() as Image
		small.resize(im.get_width() / z, im.get_height() / z, Image.INTERPOLATE_NEAREST)
		var back := small.duplicate() as Image
		back.resize(im.get_width(), im.get_height(), Image.INTERPOLATE_NEAREST)
		var same := im.get_data() == back.get_data()
		var d := im.compute_image_metrics(back, false)
		say(same, "pixels %s at %s zoom %d: scaled by 1/%d and back is %s (largest difference %s)" % [n, im.get_size(), z, z, "identical" if same else "different", d.get("max")])


func scroll() -> void:
	## Walk at a steady speed and show 144 frames a second: the ground has to slide in even steps and
	## the walker must not tremble against the window.
	poses.bind(Scenes.day(3, "a", 1.0))
	var w := poses.w
	poses.place(w.player, Vector2(330, 610), Vector2.RIGHT)
	var o := Orders.new()
	o.move = Vector2.RIGHT
	var acc := 0.0
	var ground: Array[float] = []
	var me: Array[float] = []
	var still := Vector2(500, 600)
	for i in 420:
		acc += 1.0 / 144.0
		while acc >= Tune.DT:
			acc -= Tune.DT
			w.tick(o)
		w.events.clear()
		view.frame(w, acc / Tune.DT, 1.0 / 144.0)
		if i > 260:
			ground.append(view.to_screen(still).x)
			var at := w.player._prev.lerp(w.player.pos, acc / Tune.DT)
			me.append(view.to_screen(at.round()).x + (view._present.get_shader_parameter("mover") as Vector2).x)
	var back := 0
	var widest := 0.0
	for i in range(1, ground.size()):
		if ground[i] > ground[i - 1]:
			back += 1
		widest = maxf(widest, ground[i - 1] - ground[i])
	say(back == 0 and widest <= 3.0, "scroll: ground moved %.0f window px in %d frames, never backward, widest step %.0f" % [ground[0] - ground[-1], ground.size(), widest])
	say(me.max() - me.min() <= 2.0, "scroll: the walker stayed within %.0f window px" % (me.max() - me.min()))
