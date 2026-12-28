extends Node
## Started by view_check.gd. Prints one line per check, "ok" or "FAIL".

var poses: ViewPoses
var view: StageView
var bad := 0
var ears := Ears.new()


class Ears extends Logger:
	## Hears every error the engine reports while the checks run.
	var heard: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, _trace: Array[ScriptBacktrace]) -> void:
		if type != Logger.ERROR_TYPE_WARNING:
			heard.append("%s:%d %s %s %s" % [file, line, function, code, rationale])


func _ready() -> void:
	OS.add_logger(ears)
	_all.call_deferred()


func _all() -> void:
	poses = ViewPoses.new()
	add_child(poses)
	view = poses.view
	await get_tree().process_frame
	var want := OS.get_cmdline_user_args()
	for n: String in ["pictures", "rebind", "events", "things", "people", "roles", "regions", "scenes", "windows", "water", "leaves", "jump", "ground", "rises", "alarms", "burnt", "pools", "bystanders", "panic", "perf", "pixels", "scroll"]:
		if want.is_empty() or n in want:
			ears.heard.clear()
			view.camera_lock = Vector2.INF
			await call(n)
			say(ears.heard.is_empty(), "%s: no errors %s" % [n, ears.heard.slice(0, 4) if ears.heard else ""])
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
	Cuts.start(siren, "gate")
	Cuts.stop(siren)
	return siren


func drawn() -> int:
	## Nodes in the layers where things, people and particles live. The ground is left out: it
	## fills in as the camera gets to it.
	var k := 0
	for n: String in ["wet", "flat", "marks", "rings", "stage", "over", "glow"]:
		k += count(view._world.get_node(n))
	return k


func count(n: Node) -> int:
	var k := 1
	for c in n.get_children(true):
		k += count(c)
	return k


# --------------------------------------------------------------------------
func pictures() -> void:
	## Everything is read ahead: nobody who walks into view may hold a frame for the disk.
	Art.warm()
	for i in 1200:
		if Art.ready_now():
			break
		await get_tree().process_frame
	var late: Array[String] = []
	for f in ResourceLoader.list_directory(Art.PICTURES):
		if f.ends_with(".png") and not (Art._kept.get(Art.PICTURES + f) is Texture2D and ResourceLoader.has_cached(Art.PICTURES + f)):
			late.append(f)
	say(Art.ready_now() and Art._kept.size() > 80 and late.is_empty(), "pictures: all %d are there ahead of time %s" % [Art._kept.size(), late])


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
			"radio": false, "weak": false, "empty": true, "soaked": false, "day": 2, "of": 3, "from": at, "items": {"cloth": 1}, "points": 1, "key": "x", "task": "clear", "home": 1, "what": "follow", "here": true, "place": "yard", "name": "duty", "delay": 0.0, "slot": "auto", "door": "base_e", "hot": true}
		var names: Array = "heard say announce step shove shove_hit shove_miss thud throw can_land empty_hand hurt down grab release plug wedge turn no_room wheel scrape bump song_start song_stop song_end song_no section volume battery_in lamp_on lamp_off lamp_out cook meal_ready ate door door_shut door_blocked locked knock unlatch unlock bang door_crack door_broken table_moved work work_stop take put load full nothing pick_next brace call obey arrive turned spotted windup lunge mate_hurt hidden arrived on_cart off_cart stumble mate_shove tired rest rest_stop saved slot_used gate_first siren flicker blackout rain_up storm dawn roll_start roll_name roll_end plan_set horn bandaged supplies sleep_no panel save wear unwear gear_broken make_no made found xp level learned swing swing_miss swing_hit sick_hit sick_down heal_no ring ring_out plank_broken mate_down mate_silent mate_up mate_dead settled hungry munch rummage odd panic bell knocking bitten stairs stairs_no cut_start cut_end look_on look_off gate_down odd_far wave wave_over dusk nightfall day_start fire_start fire_spread fire_out sick_fire sick_blind burn crash car_hit car_alarm trip slam sprint ext_take spray_empty turned_one baby_take baby_lay baby_soothe wail".split(" ")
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
		for n: String in "step run cart roll table shove put voice can door bang scratch crash bump song horn knock cook growl hit fall ring alarm wail baby spray".split(" "):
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
		if not (_has(k) if k == "ext" else Art.extras.has("held_" + k)) or not StageCast.SLOPE.has(k):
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
		if not view._art.has(skin):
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
		if turns.size() < (3 if k in ["spear", "pole"] else 10):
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
	await _walk(false)       # along the avenue in the afternoon
	await _walk(true)        # and at night in the rain
	var bytes := 0
	for v: SubViewport in view._light._bake:
		bytes += v.size.x * v.size.y * 4
	print("     baked lamps: %d pictures of %s, %.1f MB" % [view._light._bake.size(), view._light._bake[0].size, bytes / 1048576.0])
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
	w.sick.resize(mini(w.sick.size(), 20))        # as many as when the first numbers were taken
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
	print("     consume+frame  avg %.2f ms  p99 %.2f ms  worst %.2f ms" % stats(mine.slice(60)))
	print("     simulation     avg %.2f ms  p99 %.2f ms  worst %.2f ms" % stats(sim))
	print("     gpu            avg %.2f ms  p99 %.2f ms  worst %.2f ms" % stats(gpu))
	print("     draw calls %d  nodes %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	var s := stats(whole)
	say(s[0] < 8.0, "whole frame    avg %.2f ms  p99 %.2f ms  worst %.2f ms" % s)


func _walk(night: bool) -> void:
	## The part of the view alone, while the camera travels down the whole avenue.
	poses.bind(poses._night_world() if night else poses._day_world(985.0))
	var w := poses.w
	if night:
		w.rain = 1.0
	poses.place(w.player, Vector2(300, 1456), Vector2.RIGHT)
	var rid := get_viewport().get_viewport_rid()
	var world_rid := view._world.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(world_rid, true)
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var o := Orders.new()
	o.move = Vector2.RIGHT
	o.run = true
	var mine: Array[float] = []
	var whole: Array[float] = []
	var gpu: Array[float] = []
	var acc := 0.0
	var last := Time.get_ticks_usec()
	for n in 960:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1e6
		last = now
		if n > 60:
			whole.append(dt * 1000.0)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(world_rid) + RenderingServer.viewport_get_measured_render_time_gpu(rid))
		if dt > 0.025 and n > 4:
			print("     slow frame %d: %.1f ms at x %d" % [n, dt * 1000.0, w.player.pos.x])
		acc += minf(dt, 0.05)
		while acc >= Tune.DT:
			acc -= Tune.DT
			w.tick(o)
			w.player.hp = Tune.HP_MAX
			w.player.pos.x += 3.0            # faster than anybody runs
		var ev := w.events.duplicate()
		w.events.clear()
		var t := Time.get_ticks_usec()
		view.consume(ev, w)
		view.frame(w, acc / Tune.DT, dt)
		if n > 60:
			mine.append((Time.get_ticks_usec() - t) / 1000.0)
	print("perf on the avenue %s at %s, from x 300 to %d" % ["at night" if night else "by day", get_window().size, w.player.pos.x])
	print("     consume+frame  avg %.2f ms  p99 %.2f ms  worst %.2f ms" % stats(mine))
	print("     gpu            avg %.2f ms  p99 %.2f ms  worst %.2f ms" % stats(gpu))
	print("     draw calls %d  nodes %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	var s := stats(whole)
	say(s[0] < 8.0, "whole frame    avg %.2f ms  p99 %.2f ms  worst %.2f ms" % s)


func stats(a: Array[float]) -> Array:
	var b := a.duplicate()
	b.sort()
	var sum := 0.0
	for v in b:
		sum += v
	return [sum / b.size(), b[int(b.size() * 0.99)], b[-1]]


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


# --------------------------------------------------------------------------
# The big campus
# --------------------------------------------------------------------------
func shot() -> Image:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_window().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


func picture() -> Rect2:
	## The part of the world inside the window.
	return Rect2(view.to_world(Vector2.ZERO), Vector2(get_window().size) / view.zoom())


func settle(n := 40) -> void:
	for i in n:
		view.frame(poses.w, 1.0, 1.0 / 60.0)


func regions() -> void:
	## In every corner of every storey: the camera keeps to the storey as far as it is larger than the
	## picture, and whatever lies beyond is covered. The cover is painted flat here and looked for.
	poses.bind(poses._day_world(985.0))
	var w := poses.w
	var c := w.campus
	var cover := view._outside.material as ShaderMaterial
	for i in c.regions.size():
		var r := c.region_rect(i)
		var off := 0.0
		var leaks := 0
		var eaten := 0
		var covered := 0
		for corner: Vector2 in [r.position + Vector2(20, 60), Vector2(r.end.x - 20, r.position.y + 60), Vector2(r.position.x + 20, r.end.y - 60), r.end - Vector2(20, 60), r.get_center()]:
			poses.place(w.player, corner)
			view._eye.reset()
			settle(3)
			cover.set_shader_parameter("plain", Vector3(1, 0, 1))
			var im := await shot()
			cover.set_shader_parameter("plain", Vector3(-1, -1, -1))
			var p := picture()
			for k in 2:
				if r.size[k] >= p.size[k]:
					off = maxf(off, maxf(r.position[k] - p.position[k], p.end[k] - r.end[k]))
			var z := view.zoom()
			for y in range(3, im.get_height() - 3, 5):
				for x in range(3, im.get_width() - 3, 7):
					var at := view.to_world(Vector2(x, y))
					var d := maxf(maxf(r.position.x - at.x, at.x - r.end.x), maxf(r.position.y - at.y, at.y - r.end.y))
					var ink := im.get_pixel(x, y)
					var pink := ink.r > 0.35 and ink.b > 0.35 and ink.g < 0.16 and ink.r - ink.g > 0.4
					if d > 1.5 / z + 1.0:
						covered += 1
						leaks += 0 if pink else 1
					elif d < -1.0:
						eaten += 1 if pink else 0
		say(off <= 1.0 and leaks == 0 and eaten == 0, "regions: %s, five places, %.1f px over the edge, %d samples beyond it all covered but %d, %d inside covered by mistake" % [c.regions[i].id, off, covered, leaks, eaten])
	# up the stairs: a short dark, and never a jump in plain sight
	for s: Dictionary in c.stairs:
		poses.place(w.player, s.a_out)
		view._eye.reset()
		settle(30)
		poses.place(w.player, s.a)
		w.hop(w.player)
		var seen := await _travel(w, 60)
		say(seen.dark >= 0.99 and seen.jump < 24.0 and seen.time > 0.1 and seen.time < 0.36 and c.region_of(picture().get_center()) == c.region_of(w.player.pos), "regions: stairs %s, dark for %.2f s, largest visible step %.0f px" % [s.id, seen.time, seen.jump])


func _travel(w: World, frames: int, tick := false) -> Dictionary:
	## Lets the picture run and watches what the player would see.
	var out := {"dark": 0.0, "time": 0.0, "jump": 0.0, "from": picture().get_center()}
	var last := picture().get_center()
	var hidden := false
	for i in frames:
		if tick:
			w.tick(Orders.new())
		var ev := w.events.duplicate()
		w.events.clear()
		view.consume(ev, w)
		view.frame(w, 1.0, 1.0 / 60.0)
		if i % 12 == 0:
			await get_tree().process_frame
		var d: float = view._present.get_shader_parameter("dark")
		out.dark = maxf(out.dark, d)
		out.time += 1.0 / 60.0 if d > 0.35 else 0.0
		var now := picture().get_center()
		if d < 0.97 and not hidden:
			out.jump = maxf(out.jump, now.distance_to(last))
		hidden = d >= 0.97
		last = now
	return out


func scenes() -> void:
	for id: String in ["t102", "showers", "lab_dark", "lab_lit"]:
		poses.bind(poses._night_world())
		var w := poses.w
		w.flags.lit_ee2 = id == "lab_lit"
		poses.place(w.player, w.anchor("bedroll") + Vector2(10, 12))
		settle()
		var home := picture()
		Cuts.start(w, id)
		var there := await _travel(w, 45, true)
		var at := w.eye()
		var here := picture()
		say(there.dark >= 0.99 and there.jump < 24.0 and here.grow(-40.0).has_point(at), "scenes: %s, picture moved %.0f px behind %.2f s of dark, largest visible step %.0f px, the place is in the middle third or as near as its storey lets it" % [id, home.get_center().distance_to(here.get_center()), there.time, there.jump])
		var blind: Array[String] = []
		for q: Passer in w.crowd:
			if q.mode == "act" and not q.gone and here.has_point(q.pos) and not (view._cast.actors.has(q.id) and view._cast.actors[q.id].clear > 0.9):
				blind.append(q.role)
		for s: Sick in w.sick:
			if s.tag != "" and here.has_point(s.pos) and not (view._cast.actors.has(s.id) and view._cast.actors[s.id].clear > 0.9):
				blind.append(s.tag)
		say(blind.is_empty() and view._light._window.encloses(view._light.picture), "scenes: %s, everybody in it shown at once, lamps ready %s" % [id, blind if blind else ""])
		var end := {"dark": 0.0, "jump": 0.0, "time": 0.0}
		var t := 0.0
		while w.flags.has("cut") and t < 60.0:
			end = await _travel(w, 60, true)
			t += 1.0
		var after := await _travel(w, 60, true)
		say(not w.flags.has("cut") and maxf(end.jump, after.jump) < 24.0 and maxf(end.dark, after.dark) >= 0.99 and picture().has_point(w.player.pos) and view._eye.dark == 0.0, "scenes: %s, back at the player after %.0f s, largest visible step %.0f px" % [id, t, maxf(end.jump, after.jump)])
	# a camera that glides
	poses.bind(poses._night_world())
	var w := poses.w
	settle()
	w.flags.cut = {"id": "t102", "t": 0.0, "i": 0, "wait": 99.0, "cam": [700.0, 1080.0]}
	w.cue("cut_move", w.eye(), {"how": "cut"})
	await _travel(w, 60)
	w.flags.cut.cam = [900.0, 1080.0]
	w.cue("cut_move", w.eye(), {"how": "pan"})
	var pan := await _travel(w, 150)
	say(pan.dark == 0.0 and pan.jump < 14.0 and absf(picture().get_center().x - 900.0) < 14.0, "scenes: a pan of 200 px without any dark, at most %.1f px in a frame" % pan.jump)
	w.cue("scene_dark", w.eye())
	var out := await _travel(w, 30)
	var stays := await _travel(w, 60)
	w.flags.erase("cut")
	w.cue("cut_end", w.player.pos)
	await _travel(w, 60)
	say(out.dark >= 0.99 and stays.jump == 0.0 and stays.time > 0.95 and view._eye.dark == 0.0, "scenes: one that ends in the dark stays dark until it is over")
	# out of every window that can be looked out of
	var wrong: Array[String] = []
	var step := 0.0
	for q: Dictionary in w.campus.looks:
		poses.place(w.player, q.pos)
		view._eye.reset()
		settle(20)
		w.flags.look = q.id
		w.cue("look_on", w.eye(), {"id": q.id})
		var go := await _travel(w, 260)
		var near := picture().grow(-20.0).has_point(q.at) and w.campus.region_of(picture().get_center()) == 0
		var far: float = view._eye.far
		var shaded: float = view._present.get_shader_parameter("far")      # less at night, when it is dark anyway
		w.flags.erase("look")
		w.cue("look_off", w.player.pos, {"id": q.id})
		var back := await _travel(w, 80)
		step = maxf(step, maxf(go.jump, back.jump))
		if not near or far < 0.99 or shaded < 0.4 or go.dark < 0.99 or not picture().has_point(w.player.pos) or view._present.get_shader_parameter("far") > 0.0:
			wrong.append(q.id)
	say(wrong.is_empty() and step < 24.0, "scenes: %d windows to look out of, down to the ground and back, largest visible step %.0f px %s" % [w.campus.looks.size(), step, wrong if wrong else ""])


func windows() -> void:
	## Whoever stands at a window of a ground floor sees who is right outside it, infected or not.
	poses.bind(poses._night_world())
	var w := poses.w
	var c := w.campus
	var s: Sick = w.sick.filter(func(q: Sick) -> bool: return q.group != "street")[0]
	var man := Passer.new()
	man.id = "runner"
	man.mode = "gape"
	w.crowd.append(man)
	s.delay = 0.0
	for b: Dictionary in c.data.buildings:
		var tried := 0
		var blind: Array[Vector2] = []
		var x := int(b.x)
		while x < int(b.x + b.w):
			for y in range(int(b.y), int(b.y + b.h)):
				var i := y * c.w + x
				if c.cells[i] != Campus.GLASS or c.cells[i - c.w] == Campus.GLASS:
					continue
				var deep := 1
				while c.cells[i + deep * c.w] == Campus.GLASS:
					deep += 1
				var inside := Vector2(x + 0.5, y - 1.0) * 16.0
				var out := Vector2(x + 0.5, y + deep + 1.0) * 16.0
				if not c.indoor(inside) or c.indoor(out) or not w.fits(inside, 5.0) or not w.fits(out, 5.0):
					continue
				tried += 1
				poses.place(w.player, inside, Vector2.DOWN)
				poses.place(s, out, Vector2.UP)
				poses.place(man, out + Vector2(3, 0), Vector2.UP)
				view._eye.reset()
				settle(26)
				var a: StageCast.Actor = view._cast.actors.get(s.id)
				var p: StageCast.Actor = view._cast.actors.get("runner")
				if a == null or p == null or a.clear < 0.9 or p.clear < 0.9 or not a.node.visible or not p.node.visible:
					blind.append(out)
			x += 1
		say((tried > 0 or b.id in ["ducks", "snack"]) and blind.is_empty(), "windows: %s, looked out at %d places, %d of them blind %s" % [b.id, tried, blind.size(), blind.slice(0, 5) if blind else ""])


func water() -> void:
	## Whoever stands in it stands in it: up to the edge of the deep part, and not on the grass beside it.
	poses.bind(poses._day_world(985.0))
	var w := poses.w
	var edge := 0
	for at: Vector2 in [Vector2(349.7, 24.4), Vector2(373.8, 11.7)]:
		poses.place(w.player, at * 16.0, Vector2.DOWN)
		settle(20)
		edge += 1 if view._cast.actors["player"].sunk >= 7.0 else 0
	poses.place(w.player, w.anchor("roll_bell") + Vector2(0, 40), Vector2.DOWN)
	settle(20)
	say(edge == 2 and view._cast.actors["player"].sunk == 0.0, "water: legs under the surface beside the deep part (%d of 2), and dry on land" % edge)


func leaves() -> void:
	## Every door of the map shut, open and broken: something is drawn for each, and nothing of it is a stand-in.
	poses.bind(poses._day_world(985.0))
	var w := poses.w
	var kinds := {}
	var wrong: Array[String] = []
	for id: String in w.doors:
		var d: Door = w.doors[id]
		poses.place(w.player, d._mid + Vector2(0, 30))
		view._eye.reset()
		var l: StageSet.Leaf = view._set.leaves.get(id)
		if l == null:
			wrong.append(id + " has none")
			continue
		kinds["%s %s %d" % [d._kind, d._axis, d._cells.size()]] = true
		for state: String in ["shut", "open", "broken"]:
			d.broken = state == "broken"
			d.slide = 1.0 if state == "open" else 0.0
			d.hp = d._hp_max
			settle(2)
			var parts := l.parts.filter(func(s: Sprite2D) -> bool: return s.is_visible_in_tree() and s.region_rect.get_area() > 0.0)
			var area := 0.0
			for s: Sprite2D in parts:
				area += s.region_rect.get_area()
			var full := l.size.x * l.size.y
			var good := l.wreck.is_visible_in_tree() == (state == "broken") and parts.is_empty() == (state == "broken")
			if state == "shut":
				good = good and area > full * 0.95
			elif state == "open":
				good = good and (area < full * 0.4 or l.cloth)      # a curtain hangs together at the side
			if not good or l.wreck.region_rect.get_area() <= 0.0:
				wrong.append("%s %s" % [id, state])
		d.broken = false
		if not view._art.has(l.full) and not l.full.begins_with("door_metal_v") and l.full != "door_metal_h2" or not view._art.has(l.full + "_broken") and not l.full.begins_with("door_metal_v") and not l.cloth and l.full != "door_metal_h2":
			wrong.append(l.full + " is not drawn")
	say(wrong.is_empty() and view._set.leaves.size() == w.doors.size(), "leaves: %d doors of %d kinds, shut, open and broken %s" % [w.doors.size(), kinds.size(), wrong if wrong else ""])
	print("     %s" % [kinds.keys()])
	var bare: Array[String] = []
	for p: Dictionary in w.campus.data.props:
		if not view._art.has(p.s) and not view._art.has(p.s + str(int(p.get("v", 0)))) and not p.s in bare:
			bare.append(p.s)
	say(bare.is_empty(), "leaves: %d pieces of furniture, all of them drawn %s" % [w.campus.data.props.size(), bare if bare else ""])


func roles() -> void:
	## Sheets and movements nobody has drawn: something stands there all the same.
	poses.pose("people")
	var shown := 0
	var gone: Array[String] = []
	for a: StageCast.Actor in view._cast.actors.values():
		if a.id.begins_with("test_") or a.kind == "sick":
			if a.node.visible and a.node.texture != null and a.node.frame_coords.y < a.node.vframes:
				shown += 1
			else:
				gone.append("%s %s %.1f" % [a.id, a.anim, a.clear])
	var all := 10 + mini(8, poses.w.sick.size())
	say(shown == all and gone.is_empty(), "roles: %d of %d people shown, among them some without a sheet and some without the movement %s" % [shown, all, gone if gone else ""])
	var gaps: Array[String] = []
	for kind: String in ["crowd", "sick", "human"]:
		for n: String in StageCast.INSTEAD:
			if not Art.anims[kind].has(StageCast.able(kind, n)):
				gaps.append("%s %s" % [kind, n])
			if not Art.anims[kind].has(StageCast.able(kind, n, 9)):
				gaps.append("%s %s in a short sheet" % [kind, n])
	say(gaps.is_empty(), "roles: every movement leads to one that is there, even in a sheet of nine rows %s" % [gaps if gaps else ""])


func jump() -> void:
	## The camera is somewhere else from one frame to the next: the first picture there has all its light.
	for night: bool in [false, true]:
		poses.bind(poses._night_world() if night else poses._day_world(1060.0))
		var w := poses.w
		w.rain = 0.0
		if night:
			for k in view._light._groups:
				w.flags["lit_" + k] = true
		view.camera_lock = Vector2(500, 1200)
		poses.place(w.player, Vector2(60, 60))
		settle()
		await shot()
		for to: Vector2 in [Vector2(2500, 1200), Vector2(2130, 2250), Vector2(700, 500)]:
			view.camera_lock = to
			view.frame(w, 1.0, 0.0)
			var first := await shot()
			for i in 6:
				view.frame(w, 1.0, 0.0)
				await get_tree().process_frame
			view._light._rebake = true
			view.frame(w, 1.0, 0.0)
			var later := await shot()
			var d := first.compute_image_metrics(later, false)
			var bright := 0.0
			for y in range(0, later.get_height(), 40):
				for x in range(0, later.get_width(), 40):
					bright += later.get_pixel(x, y).get_luminance()
			say(float(d.max) <= 2.0, "jump: to %s %s, first picture against the settled one: largest difference %s, mean brightness %.2f" % [to, "at night" if night else "at dusk", d.max, bright / (later.get_height() / 40.0) / (later.get_width() / 40.0)])
	view.camera_lock = Vector2.INF


# --------------------------------------------------------------------------
# The evening of the fair
# --------------------------------------------------------------------------
func ground() -> void:
	## Whoever lies there is drawn, once, exactly where the simulation has them, and the sheet on top.
	for sheets: bool in [false, true]:
		poses.lying(sheets)
		var w := poses.w
		for i in 24:
			var q: Passer = poses.body(100 + i, i % 18, w.player.pos + Vector2(-400 + 37 * i, 46 + (i % 5) * 16))
			q.mode = "down"
			q.covered = sheets
			w.lying.append(q)
		poses.play(0.5)
		var inside := 0
		var there := 0
		var under := 0
		var off := 0.0
		for q in w.lying:
			if not view._light.picture.has_point(q.pos):
				continue
			inside += 1
			var a: StageCast.Actor = view._cast.actors.get(q.id)
			if a != null and a.node.visible and a.anim == "down":
				there += 1
				off = maxf(off, (a.node.position + Vector2(0, a.low)).distance_to(q.pos))        # LOW only sorts them further back
				under += 1 if a.cover != null and a.cover.visible else 0
		say(inside > 12 and there == inside and off < 1.5 and under == (inside if sheets else 0), "ground: %d of %d lying in the picture are drawn (%d in the world), at most %.1f px off, %d covered" % [there, inside, w.lying.size(), off, under])
	var hidden := 0
	for a: StageCast.Actor in view._cast.actors.values():
		hidden += 1 if a.id.begins_with("body_") else 0
	poses.w.lying.clear()
	poses.play(0.2)
	var left := view._cast.actors.keys().filter(func(id: String) -> bool: return id.begins_with("body_")).size()
	say(hidden > 0 and left == 0, "ground: %d actors before, %d after they are carried away" % [hidden, left])


func rises() -> void:
	## The bitten one gets up: same place, same look, same picture in the frame it happens.
	for turn_n in 18:
		poses.rise(0.0)
		var w := poses.w
		var q: Passer = null
		for v in w.crowd:
			if v.id == "body_0":
				q = v
		q.look = turn_n
		if turn_n in [10, 11]:       # children never turn
			continue
		poses.play(0.02)
		var a: StageCast.Actor = view._cast.actors.body_0
		var before := {}
		var o := Orders.new()
		var next: StageCast.Actor = null
		for i in 90:
			before = {"at": a.node.position + a.node.offset, "row": a.node.frame_coords, "tex": a.node.texture, "flip": a.node.flip_h, "node": a.node}
			w.tick(o)
			var ev := w.events.duplicate()
			w.events.clear()
			view.consume(ev, w)
			view.frame(w, 1.0, Tune.DT)
			for e: Dictionary in ev:
				if e.e == "turned_one":
					next = view._cast.actors.get("sick_%d" % e.n)
			if next != null:
				break
		if next == null:
			say(false, "rises: look %d never got up" % turn_n)
			continue
		var jump_px: float = (next.node.position + next.node.offset).distance_to(before.at)
		var same: bool = next.node == before.node and next.node.visible and next.node.texture == before.tex and next.node.frame_coords == before.row and next.node.flip_h == before.flip
		poses.play(0.6)
		var turned: bool = next.kind == "sick" and next.anim == "rise" and next.node.texture != before.tex
		if jump_px >= 1.0 or not same or not turned or turn_n == 0:
			say(jump_px < 1.0 and same and turned and not view._cast.actors.has("body_0"), "rises: look %d moved %.2f px, same picture %s, one of them afterwards %s" % [turn_n, jump_px, same, turned])


func alarms() -> void:
	poses.alarm()
	var w := poses.w
	var id: String = w.flags.alarms.keys()[0]
	var q: StageSet.Car = view._set.cars[id]
	var lit := 0
	var apart := 0
	var flashes := 0
	var was := false
	for i in 120:
		poses.play(1.0 / 60.0)
		var lamp := false
		for k in StageLight.BLINKERS:
			var l: StageLight.Lamp = view._light._lamps.get("horn%d" % k)
			lamp = lamp or horn_lit(l, q.at)
		var sprite: bool = q.node.region_rect == view._art.bit(q.lit).rect
		apart += 1 if lamp != sprite else 0
		lit += 1 if sprite else 0
		flashes += 1 if sprite and not was else 0
		was = sprite
	say(apart == 0 and lit > 40 and lit < 80 and flashes in [2, 3], "alarms: %d of 120 frames lit, %d flashes in 2 s, lamp and sprite apart in %d" % [lit, flashes, apart])
	w.flags.alarms.erase(id)
	poses.play(1.0 / 60.0)
	var on := 0
	for k in StageLight.BLINKERS:
		on += 1 if horn_lit(view._light._lamps.get("horn%d" % k), q.at) else 0
	say(on == 0 and q.node.region_rect == view._art.bit(q.plain).rect, "alarms: dark one frame after it has stopped")


func burnt() -> void:
	## Everything that burned is still black after saving and loading, the wreck still in the wall.
	poses.burnt()
	var w := poses.w
	Outbreak.crash(w)
	var again := World.from_dict(w.to_dict())
	poses.bind(again)
	poses.play(0.2)
	var wrong := []
	for id: String in view._set.stands:
		var q: StageSet.Stand = view._set.stands[id]
		var black: bool = q.node.region_rect == view._art.bit("stall_burnt").rect or q.node.region_rect == view._art.bit("tent_burnt").rect
		if black != again.is_set("burnt_" + id) or q.scorch.visible != black:
			wrong.append(id)
	say(wrong.is_empty() and view._set.stands.size() > 40, "burnt: %d stalls and tents as the save says %s" % [view._set.stands.size(), wrong])
	say(view._set._wreck.size() == 4 and view._set._wreck[0].visible, "burnt: the car stands in the wall")
	poses.bind(world("day"))
	poses.play(0.1)
	var black := 0
	for q: StageSet.Stand in view._set.stands.values():
		black += 1 if q.burnt else 0
	say(black == 0 and not view._set._wreck[0].visible, "burnt: nothing of it in another game")


func pools() -> void:
	## Two hundred fires, bursts of powder and crashes leave no node behind.
	poses.spray()
	var w := poses.w
	poses.play(0.5)
	var n := drawn()
	var at := w.player.pos
	for i in 200:
		for k: String in ["fire_start", "fire_out", "sick_blind", "crash", "spray_empty"]:
			view.consume([{"e": k, "pos": at + Vector2(i % 40 - 20, 0), "by": "you", "n": 1, "id": "x"}] as Array[Dictionary], w)
		view.frame(w, 1.0, Tune.DT)
	poses.play(8.0)
	var on := 0
	for p in view._blaze._puffs + view._blaze._smokes:
		on += 1 if p.on else 0
	say(drawn() <= n + 12 and on < 40, "pools: %d nodes before 200 bursts, %d after, %d clouds still in the air" % [n, drawn(), on])


func bystanders() -> void:
	## Every look and kind has its own sheet and every state is drawn with something.
	var lost := []
	for i in 18:
		if not ResourceLoader.exists("res://assets/art/crowd_c%d.png" % i):
			lost.append("crowd_c%d" % i)
		if not i in [10, 11] and not ResourceLoader.exists("res://assets/art/sick_c%d.png" % i):
			lost.append("sick_c%d" % i)
	say(lost.is_empty(), "bystanders: sheets missing %s" % [lost])
	poses._alone(Vector2(640, 620), false)
	var w := poses.w
	w.crowd.clear()
	var shown := {}
	for look_n in 18:
		var q: Passer = poses.body(look_n, look_n, w.player.pos + Vector2(20, 0))
		w.crowd = [q] as Array[Passer]
		for m: String in ["idle", "stand", "gape", "flee", "trip", "hide", "hit", "down"]:
			q.mode = m
			q.t = 0.3
			view.frame(w, 1.0, Tune.DT)
			var a: StageCast.Actor = view._cast.actors.get(q.id)
			shown[m] = a.anim if a != null else "nothing"
	say(shown.trip == "fall" and shown.hide == "cower" and shown.down == "down" and not "nothing" in shown.values(), "bystanders: %s" % [shown])
	w.crowd.clear()
	var s := w.sick[0]
	s.delay = 0.0
	poses.place(s, w.player.pos + Vector2(30, 0), Vector2.LEFT)
	var how := {}
	for kind: String in ["", "runner", "wailer", "breaker"]:
		s.kind = kind
		for m: String in ["idle", "chase", "wail", "pant", "ablaze", "dazed", "bang", "lunge", "down"]:
			s.mode = m
			s.burn = 2.0 if m == "ablaze" else 0.0
			s.blind = 2.0 if m == "dazed" else 0.0
			s.t = 0.3
			view.frame(w, 1.0, Tune.DT)
			how[m] = view._cast.actors[s.id].anim
		var tex: Texture2D = view._cast.actors[s.id].node.texture
		if kind != "" and not kind in tex.resource_path:
			say(false, "bystanders: %s is drawn with %s" % [kind, tex.resource_path])
	say(how.wail == "wail" and how.pant == "pant", "bystanders: infected %s" % [how])


func panic() -> void:
	## Frame times while everybody runs, stalls burn and cars howl.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for where: Array in [["courtyard", Vector2(560, 640)], ["avenue", Vector2(620, 1450)]]:
		poses.stampede(where[1], 3.0)
		var w := poses.w
		for id: String in view._set.stands:
			if view._light.picture.has_point(view._set.stands[id].at) and w.fires.size() < 6:
				poses.blaze(id, 0.8)
		for q: Dictionary in w.campus.data.cars.slice(0, 6):
			Cars.set_off(w, q)
		var rid := get_viewport().get_viewport_rid()
		var world_rid := view._world.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(world_rid, true)
		RenderingServer.viewport_set_measure_render_time(rid, true)
		var o := Orders.new()
		var mine: Array[float] = []
		var sim: Array[float] = []
		var gpu: Array[float] = []
		var whole: Array[float] = []
		var acc := 0.0
		var last := Time.get_ticks_usec()
		var most := 0
		while whole.size() < 700:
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
				w.player.iframe = 1.0
				w.player.hp = Tune.HP_MAX
				w.tick(o)
			sim.append((Time.get_ticks_usec() - t0) / 1000.0)
			var ev := w.events.duplicate()
			w.events.clear()
			var t := Time.get_ticks_usec()
			view.consume(ev, w)
			view.frame(w, acc / Tune.DT, dt)
			mine.append((Time.get_ticks_usec() - t) / 1000.0)
			if mine.size() % 50 == 0:
				var seen := 0
				for a: StageCast.Actor in view._cast.actors.values():
					seen += 1 if a.node.visible else 0
				most = maxi(most, seen)
		var v := stats(mine.slice(60))
		var g := stats(gpu)
		print("panic at %s, %s: %d people in the world, up to %d drawn, %d fires, %d alarms" % [get_window().size, where[0], w.crowd.size(), most, w.fires.size(), w.flags.get("alarms", {}).size()])
		print("     consume+frame  avg %.2f ms  p99 %.2f ms  worst %.2f ms" % v)
		print("     simulation     avg %.2f ms  p99 %.2f ms  worst %.2f ms" % stats(sim))
		print("     gpu            avg %.2f ms  p99 %.2f ms  worst %.2f ms" % g)
		var all := stats(whole)
		print("     whole frame    avg %.2f ms  p99 %.2f ms  worst %.2f ms" % all)
		say(v[1] < 8.3 and all[0] < 16.7, "panic %s: the view takes at most half a frame (p99 %.2f ms), a whole frame is under 16.7 ms on average%s" % [where[0], v[1], "" if all[1] < 16.7 else "; but p99 of the whole frame is %.1f ms" % all[1]])


func horn_lit(l: StageLight.Lamp, at: Vector2) -> bool:
	return l != null and l.quads[0].visible and l.at.distance_to(at) < 12.0


func _has(k: String) -> bool:
	## An extinguisher looks the same in the hand as on the floor.
	return Art.extras.has("thing_" + k) or Art.place.has("thing_" + k) or Art.props.has("thing_" + k)
