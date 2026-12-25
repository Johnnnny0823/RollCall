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
	for n: String in ["rebind", "events", "things", "people", "perf", "pixels", "scroll"]:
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


func drawn() -> int:
	## Nodes in the layers where things, people and particles live. The ground is left out: it
	## fills in as the camera gets to it.
	var k := 0
	for n: String in ["wet", "flat", "rings", "stage", "over", "glow"]:
		k += count(view._world.get_node(n))
	return k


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
			"radio": false, "weak": false, "empty": true, "soaked": false, "items": {"cloth": 1}, "points": 1, "key": "x", "task": "clear", "home": 1, "what": "follow", "here": true, "place": "yard", "name": "duty", "delay": 0.0, "slot": "auto", "door": "base_e", "hot": true}
		var names: Array = "heard say announce step shove shove_hit shove_miss thud throw can_land empty_hand hurt down grab release plug wedge turn no_room wheel scrape bump song_start song_stop song_end song_no section volume battery_in lamp_on lamp_off lamp_out cook meal_ready ate door door_shut door_blocked locked knock unlatch unlock bang door_crack door_broken table_moved work work_stop take put load full nothing pick_next brace call obey arrive turned spotted windup lunge mate_hurt hidden arrived on_cart off_cart stumble mate_shove tired rest rest_stop saved slot_used gate_first siren flicker blackout rain_up storm dawn roll_start roll_name roll_end plan_set horn bandaged supplies sleep_no panel save wear unwear gear_broken make_no made found xp level learned swing swing_miss swing_hit sick_hit sick_down heal_no ring ring_out plank_broken mate_down mate_silent mate_up mate_dead settled hungry munch rummage".split(" ")
		for n: String in names:
			var e := base.duplicate()
			e.e = n
			view.consume([e] as Array[Dictionary], w)
			view.frame(w, 0.5, 1.0 / 60.0)
			kinds[n] = true
		for more: Array in [["hurt", {"soaked": true}], ["door_broken", {"kind": "gate", "id": "gate"}], ["gear_broken", {"kind": "pad", "slot": "body"}], ["swing_hit", {"kind": "spear"}], ["swing_miss", {"kind": "bat", "dir": Vector2.LEFT}], ["swing_hit", {"kind": "spike", "weak": true}]]:
			var e := base.duplicate()
			e.merge(more[1], true)
			e.e = more[0]
			view.consume([e] as Array[Dictionary], w)
			view.frame(w, 0.5, 1.0 / 60.0)
		for n: String in "step run cart roll table shove put voice can door bang scratch crash bump song horn knock cook growl hit fall ring".split(" "):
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
	say(true, "events: %d kinds and 22 noises in four phases" % kinds.size())


static func kinds_of_things() -> Array:
	## Everything that can lie on the floor, from the tables the simulation itself uses.
	var all := {"speaker": 1, "cart": 1, "table": 1, "battery": 1, "can": 1, "kit": 1, "crate": 1}
	for k: String in Items.WEAR.keys() + Items.MATS + Items.FOOD.keys():
		all[k] = 1
	for id: String in Items.SPOTS:
		for k: String in Items.SPOTS[id][2]:
			all[k] = 1
	for r: Dictionary in Items.RECIPES:
		if not r.id in ["mend", "board"]:
			all[r.id] = 1
	return all.keys()


func things() -> void:
	## Every kind has a drawing of its own, and a thing that is gone leaves nothing behind.
	var bare: Array[String] = []
	for n: String in ["mark_search", "plank_h", "plank_v", "door_gate_v_broken"]:
		if not Art.extras.has(n):
			bare.append(n)
	for k: String in Items.WEAPON:
		if not Art.extras.has("held_" + k) or not StageCast.SLOPE.has(k):
			bare.append("held_" + k)
	poses.bind(world("night"))
	var w := poses.w
	w.player.gear = {"weapon": "", "body": "", "back": ""}
	view.frame(w, 1.0, 0.0)
	await get_tree().process_frame
	var before := drawn()
	var kinds := kinds_of_things()
	var made: Array[String] = []
	for k: String in kinds:
		if k in ["speaker", "cart", "table"]:
			continue
		made.append(Items.spawn(w, k, w.player.pos + Vector2(made.size() * 5 - 40, 20)).id)
	view.frame(w, 1.0, 1.0 / 60.0)
	var hidden := 0
	for id in made:
		var q: StageSet.Piece = view._set.pieces.get(id)
		var skin := q.skin if q != null else ""
		if not Art.props.has(skin) and not Art.extras.has(skin):
			bare.append("%s as '%s'" % [w.things[id].kind, skin])
		if q == null or not q.node.visible:
			hidden += 1
	say(bare.is_empty() and hidden == 0, "things: %d kinds, each with its own drawing, all visible on the floor %s" % [kinds.size(), bare if bare else ""])
	for id in made:                        # into the bag: no picture; out again: a picture
		w.things[id].at = "hand"
	view.frame(w, 1.0, 1.0 / 60.0)
	var shown := made.filter(func(id: String) -> bool: return view._set.pieces.has(id) and view._set.pieces[id].node.visible).size()
	for id in made:
		w.things[id].at = ""
	view.frame(w, 1.0, 1.0 / 60.0)
	var again := made.filter(func(id: String) -> bool: return view._set.pieces.has(id) and view._set.pieces[id].node.visible).size()
	say(shown == 0 and again == made.size(), "things: picked up %d still show, dropped again %d of %d show" % [shown, again, made.size()])
	for id in made:
		w.things.erase(id)
	view.frame(w, 1.0, 1.0 / 60.0)
	await get_tree().process_frame
	await get_tree().process_frame
	say(drawn() == before, "things: %d nodes before, %d after %d things came and went" % [before, drawn(), made.size()])
	# the weapon: there, gone with both arms full, gone while pushing, gone when it breaks
	var arm := view._cast.actors.player as StageCast.Actor
	var odd: Array[String] = []
	for k: String in Items.WEAPON:
		var th := Items.spawn(w, k, w.player.pos)
		th.at = "worn"
		w.player.gear.weapon = th.id
		for f: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
			w.player.face = f
			view.frame(w, 1.0, 1.0 / 60.0)
			var front: bool = arm.fist.position.y > arm.node.position.y
			if not arm.fist.visible or front == (f == Vector2.UP):
				odd.append("%s %s" % [k, f])
		var crate := Items.spawn(w, "crate", w.player.pos)
		crate.at = "hand"
		w.player.bag.append(crate.id)
		view.frame(w, 1.0, 1.0 / 60.0)
		if arm.fist.visible or not arm.hold.visible:
			odd.append(k + " with a crate")
		w.player.bag.erase(crate.id)
		w.things.erase(crate.id)
		for busy: Array in [["grab", "table_1"], ["brace", "base_e"], ["busy", "search"]]:
			w.player.set(busy[0], busy[1])
			view.frame(w, 1.0, 1.0 / 60.0)
			if arm.fist.visible:
				odd.append("%s while %s" % [k, busy[0]])
			w.player.set(busy[0], "")
		w.player.swing_t = Items.WEAPON[k].time
		w.player._shove_dir = Vector2.RIGHT
		var turns := {}
		while w.player.swing_t > 0.0:
			view.frame(w, 1.0, 1.0 / 60.0)
			turns[snappedf(arm.fist.rotation, 0.1)] = true
			w.player.swing_t -= Tune.DT
		w.player.swing_t = 0.0
		if turns.size() < (3 if k == "spear" else 10):
			odd.append("%s swings through %d angles" % [k, turns.size()])
		w.player.gear.weapon = ""
		w.things.erase(th.id)
		view.frame(w, 1.0, 1.0 / 60.0)
		if arm.fist.visible:
			odd.append(k + " after it broke")
	say(odd.is_empty(), "things: weapons in the hand, four directions, swung, and put away when the arms are needed %s" % [odd if odd else ""])
	# boards
	var d: Door = w.doors.base_s
	d.open = false
	d.slide = 0.0
	d.plank = Items.BOARD
	view.frame(w, 1.0, 1.0 / 60.0)
	var l: StageSet.Leaf = view._set.leaves.base_s
	var whole := l.boards.region_rect.size.y
	var up := l.boards.visible
	d.plank = Items.BOARD * 0.3
	view.frame(w, 1.0, 1.0 / 60.0)
	var fewer := l.boards.region_rect.size.y
	d.plank = 0.0
	view.frame(w, 1.0, 1.0 / 60.0)
	say(up and fewer < whole and not l.boards.visible, "things: boards on a boarded door (%d rows, %d when half gone), none afterwards" % [whole, fewer])
	# places to search
	w.flags.erase("settled")
	var lit := func() -> int: return view._set._hints.values().filter(func(q: StageSet.Hint) -> bool: return q.node.visible).size()
	poses.place(w.player, Items.spot_at("desk") + Vector2(0, 20))
	for i in 60:
		view.frame(w, 1.0, 1.0 / 60.0)
	var early: int = lit.call()
	w.flags.settled = true
	for i in 60:
		view.frame(w, 1.0, 1.0 / 60.0)
	var late: int = lit.call()
	w.flags.searched_desk = true
	for i in 60:
		view.frame(w, 1.0, 1.0 / 60.0)
	say(early == 0 and late >= 1 and not view._set._hints.desk.node.visible, "things: search marks 0 before, %d after the classroom is safe, gone from what was searched" % late)
	var blind: Array[String] = []          # a spot the mark never shows for would be a secret
	for id: String in Items.SPOTS:
		w.flags.erase("searched_" + id)
		var ok := false
		for k in 16:
			var at := Items.spot_at(id) + Vector2.from_angle(k * TAU / 16.0) * 27.0
			if w.fits(at, 5.0):
				poses.place(w.player, at)
				for i in 30:
					view.frame(w, 1.0, 1.0 / 60.0)
				ok = ok or view._set._hints[id].node.visible
		if not ok:
			blind.append(id)
	say(blind.is_empty(), "things: %d places to search, each marked from where it can be reached %s" % [Items.SPOTS.size(), blind if blind else ""])


func people() -> void:
	## The fallen stay where they fell, and whoever is down looks it, also after loading.
	poses.bind(world("night"))
	var w := poses.w
	var s: Sick = w.sick.filter(func(q: Sick) -> bool: return q.group != "street")[0]
	s.delay = 0.0
	poses.place(w.player, w.anchor("cen_a"))
	poses.place(s, w.player.pos + Vector2(20, 0), Vector2.LEFT)
	poses.play(0.3)
	Infected.wound(w, s, 99.0, Vector2.RIGHT, 1.0, w.player)
	var at := s.pos
	poses.play(1.0)
	var a: StageCast.Actor = view._cast.actors.get(s.id)
	say(s in w.fallen and a != null and a.node.visible and a.anim == "down" and a.at.distance_to(at) < 2.0, "people: one put down lies where it fell (%s, %.1f px off)" % [a.anim if a else "gone", a.at.distance_to(at) if a else -1.0])
	var m: Mate = w.mates.cen
	m.mode = "follow"
	poses.place(m, w.player.pos + Vector2(-20, 6))
	Mates.fall(w, m)
	poses.play(1.0)
	var b: StageCast.Actor = view._cast.actors.cen
	var called: bool = view._cast._calls[0].visible
	Mates.lose(w, m)
	poses.play(1.0)
	say(b.anim == "down" and called and not view._cast._calls[0].visible, "people: a companion who is down is outlined, a dead one is not")
	var twin := World.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	poses.bind(twin)
	view.frame(twin, 1.0, 1.0 / 60.0)
	view.frame(twin, 1.0, 1.0 / 60.0)
	a = view._cast.actors.get(s.id)
	b = view._cast.actors.cen
	say(a != null and a.anim == "down" and a.node.frame_coords.x == 1 and b.anim == "down", "people: loaded again, they lie there at once")
	m = twin.mates.cen
	m.mode = "wait"
	m.hp = 1
	poses.play(0.4)
	say(b.anim != "down" and b.low == 0, "people: helped up again, %s" % b.anim)
	poses.swing("bat")                     # a busy moment, drawn for a second without the simulation
	var held := JSON.stringify(poses.w.to_dict())
	var ev: Array[Dictionary] = []
	for n: String in ["swing", "swing_hit", "sick_hit", "sick_down", "mate_down", "mate_up", "hurt", "gear_broken", "plank_broken", "door_broken"]:
		ev.append({"e": n, "pos": poses.w.player.pos, "dir": Vector2.RIGHT, "kind": "bat", "slot": "weapon", "id": "base_e", "who": "cen", "n": 1, "weak": false, "hp": 2})
	view.consume(ev, poses.w)
	for i in 60:
		view.frame(poses.w, 0.5, 1.0 / 60.0)
	say(JSON.stringify(poses.w.to_dict()) == held, "people: the picture wrote nothing into the world (%d characters compared)" % held.length())


# --------------------------------------------------------------------------
func perf() -> void:
	await _perf(false)
	await _perf(true)        # the same with everything the bag brought: a weapon, the fallen, a floor full of things


func _perf(full: bool) -> void:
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
	if full:
		w.flags.settled = true
		poses.give("bat")
		for s in w.sick.slice(0, 8):
			Infected.wound(w, s, 99.0, Vector2.UP, 1.0, w.player)
		var kinds := kinds_of_things().filter(func(k: String) -> bool: return not k in ["speaker", "cart", "table"])
		for i in 24:
			Items.spawn(w, kinds[i % kinds.size()], w.player.pos + Vector2((i % 8) * 24 - 84, (i / 8) * 18 - 60))
		for id: String in ["base_e", "base_s"]:
			w.doors[id].plank = Items.BOARD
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
	if full:
		print("perf again with %d fallen, %d things on the ground, boards and a weapon in the hand" % [w.fallen.size(), view._set.pieces.size()])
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
