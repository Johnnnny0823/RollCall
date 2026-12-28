class_name ViewPoses
extends Node
## Poses the world for pictures and view checks. Simulation and picture run together, so
## particles, fades and doors are where they would really be. Not proof of anything about play.

const LOCK := Vector2(41, 27) * 16.0

var view: StageView
var w: World


func _init() -> void:
	view = StageView.new()
	add_child(view)


func all() -> Dictionary:
	return {"eve_room": eve_room, "eve_next": eve_next, "eve_lounge": eve_lounge, "eve_bath": eve_bath, "eve_games": eve_games, "eve_net": eve_net, "eve_corridor": eve_corridor, "eve_court": eve_court, "eve_fever": eve_fever, "eve_awake": eve_awake, "eve_dawn": eve_dawn, "eve_lobby": eve_lobby, "eve_window": eve_window, "eve_copy": eve_copy,
		"sport_relay": sport.bind("relay", 21.0, Sports.lap(0.04)), "sport_hand": sport.bind("relay", 23.6, Sports.lap(0.5)), "sport_tug": sport.bind("tug", 20.0, Sports.TUG * 16.0 + Vector2(0, 60)), "sport_dash": sport.bind("dash", 17.6, Vector2(176, 36) * 16.0), "sport_wait": sport.bind("relay", 13.0, Sports.CAP * 16.0 + Vector2(0, 30), true), "sport_seven": sport_seven, "club_magic": club.bind(Vector2(51.5, 85.5)), "club_go": club.bind(Vector2(52.4, 94.0)), "club_dance": club.bind(Vector2(27.0, 31.5)), "club_map": club_map, "club_flash": club_flash, "club_net": club.bind(Vector2(78.4, 85.4)), "club_left": club_left, "net_room": net_room.bind(""), "net_run": net_room.bind("run"), "net_done": net_room.bind("done"),
		"new_lake": new_day.bind(Vector2(382, 30)), "new_queue": new_day.bind(Vector2(471, 73.5)), "new_snack": new_day.bind(Vector2(379, 103.5)), "new_avenue": new_day.bind(Vector2(400.5, 78)), "new_pool": new_day.bind(Vector2(478, 32)),
		"new_wade": new_two.bind("wade"), "new_bell": new_two.bind("bell"), "new_pole": new_two.bind("pole"), "new_cold": new_two.bind("cold"), "new_ward": new_two.bind("ward"), "new_pharm": new_two.bind("pharm"), "new_farm": new_two.bind("farm"), "new_prof": new_two.bind("prof"), "new_hall": new_two.bind("hall"),
		"new_road": new_two.bind("road"), "new_roller": new_two.bind("roller"), "new_swim": new_two.bind("swim"), "new_signs": new_two.bind("signs"), "new_sky": new_two.bind("sky"), "new_corn": new_two.bind("corn"), "new_deep": new_two.bind("deep"), "new_start": new_two.bind("start"), "new_guard": new_two.bind("guard"), "new_entry": new_two.bind("entry"), "new_up": new_two.bind("up"), "new_hut": new_two.bind("hut"), "new_exam": new_two.bind("exam"),
		"pal_home": pal_home, "pal_door": pal_home.bind(true), "pal_huang": pal_hiding.bind("huang"), "pal_qian": pal_hiding.bind("qian"), "pal_jiahao": pal_hiding.bind("jiahao"), "pal_su": pal_hiding.bind("su"), "pal_wei": pal_hiding.bind("wei"), "pal_zhan": pal_hiding.bind("zhan"), "pal_follow": pal_follow, "fan_run": fan.bind(1.9), "fan_book": fan.bind(6.0),
		"day_stage": day_stage, "night_stage": night_stage, "dawn_base": dawn_base, "corridor": corridor, "clinic": clinic, "cart": cart, "barricade": barricade,
		"home": home, "yard": yard, "stalls": stalls, "push": push, "shove": shove, "tell": tell, "hurt": hurt, "throw": throw_can, "flicker": flicker,
		"blackout": blackout, "bolt": bolt, "rest": rest, "roll": roll, "glass": glass, "siege": siege, "pack_1": pack.bind(1.6), "pack_2": pack.bind(4.2), "pack_3": pack.bind(8.6), "pack_4": pack.bind(16.0), "siege_day": siege.bind(true), "base_day": base_day, "down": down, "dev": dev, "hidden": hidden, "doors": doors, "lock_day": lock_day, "lock_night": lock_night, "lock_dawn": lock_dawn,
		"armed_down": armed.bind("mop", Vector2.DOWN), "armed_up": armed.bind("bat", Vector2.UP), "armed_left": armed.bind("spike", Vector2.LEFT), "armed_right": armed.bind("spear", Vector2.RIGHT),
		"swing": swing, "swing_mop": swing.bind("mop"), "thrust": swing.bind("spear"), "windup": windup, "fallen": fallen, "mate_down": mate_down, "boarded": boarded, "floor_items": floor_items, "gate_down": gate_down, "search": search, "soaked": soaked, "ringing": ringing,
		"avenue": avenue, "avenue_night": avenue_night, "teach_night": teach_night, "storey_day": storey_day, "storey_night": storey_night, "storey_lit": storey_lit, "terrace": terrace, "terrace_night": terrace_night,
		"stairs": stairs, "scene": scene, "scene_lab": scene_lab, "scene_gate": scene_gate, "look": look, "look_day": look_day, "dusk2": dusk2, "noon2": noon2, "morning2": morning2, "union_day": union_day, "library": library,
		"gym": gym, "field": field, "scene_showers": scene_showers, "scene_dark": scene_dark, "biz_day": biz_day, "ee_day": ee_day, "main_gate": main_gate, "hold": hold, "panic": panic, "marks": marks, "people": people,
		"street": street, "street_noon": street.bind(true), "canopy": canopy, "canopy_dark": canopy.bind(false), "print": hand_print,
		"fair_day": fair_day, "fair_avenue": fair_day.bind(Vector2(620, 1450)), "stampede": stampede, "stampede_avenue": stampede.bind(Vector2(620, 1450), 4.0), "panic_late": stampede.bind(Vector2(620, 1450), 12.0), "lying": lying, "covered": lying.bind(true), "bitten": rise.bind(0.0), "rise": rise.bind(0.15), "rise_mid": rise.bind(0.9), "rise_done": rise.bind(1.5),
		"fire": fire, "fire_night": fire.bind(true), "burnt": burnt, "alarm": alarm, "alarm_off": alarm.bind(0.45), "crash": crash, "crash_night": crash.bind(true), "ext_box": ext_box, "ext_hand": ext_hand, "spray": spray, "spray_after": spray.bind(1.3), "spray_fire": spray_fire,
		"pram": pram, "cradle": cradle, "baby_home": baby_home, "runner": kind_of.bind("runner", "pant"), "wailer": kind_of.bind("wailer", "wail"), "breaker": kind_of.bind("breaker", "bang"), "burning": burning, "people_modes": people_modes}


func pose(n: String) -> void:
	view.camera_lock = Vector2.INF
	view.dev_overlay = false
	seed(7)
	(all()[n] as Callable).call()


# --------------------------------------------------------------------------
func bind(world: World) -> void:
	w = world
	w.events.clear()
	w.player.hp = Tune.HP_MAX              # standing about while a scene is set up is enough to be bitten
	w.player.hurt_t = 0.0
	view.bind(w)


func play(seconds: float, o: Orders = null, keep := "") -> void:
	## Runs simulation and picture together, so particles and fades are where they would be.
	if o == null:
		o = Orders.new()
	for i in int(seconds * 60.0):
		w.tick(o)
		o.clear_edges()
		if keep != "":           # hold the crowd in one mode, looking at the speaker
			for s in w.sick:
				if s.group != "street" and s.delay <= 0.0 and s.mode != keep:
					s.enter(keep)
					s.notice = 0.0
					s.goal = w.speaker().pos
		var ev := w.events.duplicate()
		w.events.clear()
		if keep != "":
			ev = ev.filter(func(e: Dictionary) -> bool: return e.e != "spotted" and e.get("kind", "") != "growl")
		view.consume(ev, w)
		view.frame(w, 1.0, Tune.DT)


func place(b: Body, at: Vector2, face := Vector2.DOWN) -> void:
	b.pos = at
	b._prev = at
	b.vel = Vector2.ZERO
	b.face = face
	b.drop_path()


func ring_of_sick(at: Vector2, spots: Array, mode := "gather") -> void:
	var i := 0
	for s in w.sick:
		if s.group == "street" or i >= spots.size():
			continue
		s.delay = 0.0
		place(s, at + spots[i])
		s.face = (at - s.pos).normalized()
		s.home = s.pos
		s.goal = at
		s.mem = 12.0
		s.heat = 20.0
		s.ear = "song"
		s.enter(mode)
		i += 1


func day_stage() -> void:
	bind(Scenes.day(3, "a", 6.0))
	place(w.player, Vector2(588, 578), Vector2.RIGHT)
	Gear.toggle_song(w)
	play(2.2)


func home() -> void:
	## Two came back; no desk lamp, only the lantern.
	bind(Scenes.night(5, "a", true, 70.0))
	w.phase_t = 200.0
	place(w.mates.you, w.anchor("seat_you"))
	w.mates.you.enter("seat")
	place(w.player, Vector2(150, 190), Vector2.RIGHT)
	play(2.6)


func yard() -> void:
	## The same windows from outside.
	home()
	place(w.player, Vector2(190, 322), Vector2.UP)
	play(1.4)


func stalls() -> void:
	## Behind the counters and under the roofs, where somebody could get lost.
	bind(Scenes.day(3, "a", 1.0))
	view.camera_lock = LOCK
	place(w.player, Vector2(560, 384), Vector2.RIGHT)
	place(w.mates.you, Vector2(596, 378), Vector2.LEFT)
	w.mates.you.enter("follow")
	play(1.2)


func push() -> void:
	## The speaker, almost at the socket in front of the stage.
	bind(Scenes.day(3, "a", 1.0))
	var sp := w.speaker()
	sp.pos = w.anchor("socket_a") + Vector2(66, 6)
	sp._prev = sp.pos
	sp.socket = ""
	place(w.player, sp.pos + Vector2(15, 0), Vector2.LEFT)
	Gear.grab(w, w.player, sp)
	var o := Orders.new()
	o.move = Vector2.LEFT
	o.use = true
	play(0.7, o)


func _yard_fight() -> void:
	bind(Scenes.night(3, "a", false, 30.0))
	w.rain = 0.8
	w.phase_t = 300.0
	place(w.player, Vector2(604, 640), Vector2.RIGHT)
	ring_of_sick(w.player.pos, [Vector2(21, 2), Vector2(19, 14), Vector2(-60, -26), Vector2(-92, 20)], "chase")
	for s in w.sick:
		s.seen = w.player.pos
	view.bind(w)


func shove() -> void:
	_yard_fight()
	play(0.2)
	var o := Orders.new()
	o.shove = true
	o.aim = w.player.pos + Vector2(40, 8)
	o.has_aim = true
	play(0.17, o)


func tell() -> void:
	## One of them is about to jump.
	_yard_fight()
	for s in w.sick:
		if s.pos.distance_to(w.player.pos) < 30.0:
			s.enter("windup")
	play(0.3)


func hurt() -> void:
	_yard_fight()
	Act.hurt(w, w.player.pos + Vector2(20, 4))
	play(0.10)


func throw_can() -> void:
	_yard_fight()
	place(w.player, Vector2(560, 610), Vector2.RIGHT)
	for t: Thing in w.things.values():
		if t.kind == "can" and w.player.bag.is_empty():
			Act.take(w, t)
	var o := Orders.new()
	o.throw = true
	o.aim = w.player.pos + Vector2(150, -20)
	o.has_aim = true
	play(0.36, o)


# --------------------------------------------------------------------------
# What came with the bag
# --------------------------------------------------------------------------
func give(kind: String) -> Thing:
	## Into the fist, onto the body, or into the bag.
	var th := Items.spawn(w, kind, w.player.pos)
	Act.take(w, th)
	return th


func _brawl() -> void:
	## The same fight on the running track, where no chair stands in front of anybody.
	_yard_fight()
	var by := Vector2(700, 604) - w.player.pos
	for b: Body in [w.player as Body] + w.sick.filter(func(s: Sick) -> bool: return s.pos.distance_to(w.player.pos) < 120.0):
		place(b, b.pos + by, b.face)
	w.player.iframe = 9.0
	view.bind(w)


func _calm() -> void:
	## Without the blinking of somebody who was just bitten.
	w.player.iframe = 0.0
	w.player.hurt_t = 0.0
	view._cast.actors.player.flash = 0.0
	view.frame(w, 1.0, 0.001)


func armed(kind: String, dir: Vector2) -> void:
	## Walking through the lamplight with something in the hand.
	bind(Scenes.night(5, "a", false, 12.0))
	w.phase_t = 200.0
	for s in w.sick:
		s.delay = 9999.0
	place(w.player, Vector2(700, 590) - dir * 22.0, dir)
	give(kind)
	var o := Orders.new()
	o.move = dir
	play(0.62, o)


func swing(kind := "spike") -> void:
	## The blow has just landed.
	_brawl()
	give(kind)
	play(0.2)
	var o := Orders.new()
	o.strike = true
	o.aim = w.player.pos + Vector2(40, 8)
	o.has_aim = true
	play(float(Items.WEAPON[kind].land) + 0.05, o)
	_calm()


func windup() -> void:
	## Drawn back, just before it comes round.
	_brawl()
	give("bat")
	play(0.2)
	var o := Orders.new()
	o.strike = true
	o.aim = w.player.pos + Vector2(40, 8)
	o.has_aim = true
	play(float(Items.WEAPON.bat.land) * 0.6, o)
	_calm()


func fallen() -> void:
	## Two of them will not get up again; one more is still coming.
	_brawl()
	give("bat")
	play(0.1)
	var i := 0
	for s in w.sick.duplicate():
		if i < 2 and s.pos.distance_to(w.player.pos) < 40.0:
			Infected.wound(w, s, 99.0, (s.pos - w.player.pos).normalized(), 1.0, w.player)
			i += 1
	play(0.9)
	_calm()


func mate_down() -> void:
	## 李幹機 is down between two of the fallen, 大西瓜 did not make it, 李晨恩 is on her feet.
	fallen()
	place(w.mates.you, w.player.pos + Vector2(-34, 18), Vector2.RIGHT)
	place(w.mates.man, w.player.pos + Vector2(-70, -12), Vector2.LEFT)
	place(w.mates.cen, w.player.pos + Vector2(-14, -26), Vector2.DOWN)
	w.mates.cen.enter("wait")
	Mates.fall(w, w.mates.you)
	Mates.fall(w, w.mates.man)
	Mates.lose(w, w.mates.man)
	for s in w.sick:
		s.delay = 9999.0
	w.player.iframe = 9.0
	play(1.4)
	_calm()


func boarded() -> void:
	## Both doors of the classroom nailed shut, the front one already missing two boards.
	barricade()
	w.things.table_3.pos = Vector2(250, 120)
	w.things.table_3.wedge = ""
	for id: String in ["base_e", "base_s"]:
		var d: Door = w.doors[id]
		d.open = false
		d.slide = 0.0
		d.plank = Items.BOARD if id == "base_s" else Items.BOARD * 0.48
	w.settle()
	place(w.player, Vector2(250, 214), Vector2.DOWN)
	give("spear")
	play(1.0)


func floor_items() -> void:
	bind(Scenes.night(5, "a", true, 70.0))
	w.phase_t = 200.0
	w.flags.base_lamp = true
	w.things.battery_spare.at = "strip"
	w.things.battery_spare.charge = 20.0
	var i := 0
	for k: String in ["mop", "bat", "spike", "spear", "sleeve", "pad", "pack", "cloth", "tape", "wood", "scrap", "bandage", "ring", "bread", "can", "kit"]:
		Items.spawn(w, k, Vector2(120 + (i % 6) * 30, 180 + (i / 6) * 22))
		i += 1
	place(w.player, Vector2(200, 160), Vector2.DOWN)
	play(1.0)


func gate_down() -> void:
	## The moment after the blackout, seen from beside the gate.
	flicker()
	place(w.player, Vector2(1210, 330), Vector2.RIGHT)
	view.bind(w)
	for i in 240:
		if (w.doors.gate as Door).broken:
			break
		play(0.034)
	play(0.24)


func search() -> void:
	bind(Scenes.night(5, "a", false, 12.0))
	var b: Thing = w.things.battery_spare
	b.at = "clinic"
	b.charge = 20.0
	w.flags.clinic_lamp = true
	w.flags.settled = true
	place(w.player, Vector2(1216, 112), Vector2.UP)
	play(1.6)


func soaked() -> void:
	_brawl()
	give("pad")
	play(0.12)
	w.player.iframe = 0.0
	Act.hurt(w, w.player.pos + Vector2(20, 4))
	play(0.08)


func ringing() -> void:
	_brawl()
	var th := Items.spawn(w, "ring", w.player.pos + Vector2(46, 26))
	th._ring = 8.0
	play(0.5)
	_calm()


func flicker() -> void:
	bind(Scenes.day(3, "a", 1.0))
	place(w.player, Vector2(620, 600), Vector2.UP)
	w.flags.tested = true
	w.flags.place = "a"
	Cuts.start(w, "gate")
	Cuts.stop(w)
	w.phase_t = 8.4
	play(1.25)


func blackout() -> void:
	flicker()
	play(2.2)


func bolt() -> void:
	night_stage()
	view._light._next_bolt = 0.0
	play(0.05, null, "gather")


func rest() -> void:
	bind(Scenes.night(5, "a", true, 70.0))
	w.phase_t = 200.0
	for id: String in ["you", "man"]:
		place(w.mates[id], w.anchor("seat_" + id))
		w.mates[id].post = w.mates[id].pos
		w.mates[id].enter("seat")
	for k: String in ["base_e", "base_s"]:
		w.doors[k].open = false
		w.doors[k].slide = 0.0
	for s in w.sick:
		if s.group != "street":
			place(s, Vector2(700, 600))
			s.enter("idle")
	w.settle()
	place(w.player, w.anchor("bedroll") + Vector2(6, 12), Vector2.UP)
	Story.rest(w)
	play(2.0)


func roll() -> void:
	bind(Scenes.dawn(3, ["cen", "you", "man"], "a"))
	place(w.player, Vector2(196, 96), Vector2.DOWN)
	play(1.0)
	Story.start_roll(w)
	play(2.9)


func glass() -> void:
	## The desk lamp is lit: whoever is outside shows as a shape on the panes.
	barricade()
	place(w.player, Vector2(200, 200), Vector2.DOWN)
	var i := 0
	for s in w.sick:
		if s.group != "street" and s.delay <= 0.0 and s.mode != "bang":
			place(s, Vector2(100 + i * 34, 296 + (i % 3) * 7), Vector2.UP)
			s.enter("idle")
			i += 1
	play(1.0)


func pack(after: float) -> void:
	## The first pack of the second night, some seconds after it set out.
	barricade()
	w.sick.clear()
	w.crowd.clear()
	Days.nightfall(w)
	w.day = 2
	w.flags.wave_n = 1
	w.phase_t = 129.0
	place(w.player, Vector2(196, 180), Vector2.RIGHT)
	play(1.0 + after)


func siege(by_day := false) -> void:
	## No desk lamp: from anywhere in the room one still notices who is at the windows and the doors.
	if by_day:
		bind(Scenes.dawn(3, ["cen"], "a"))
		w.flags.rolled = true
		w.clock = 660.0
		w.doors.base_e.open = false
		w.doors.base_s.open = false
		w._dirty = true
	else:
		barricade()
		w.flags.erase("base_lamp")
	place(w.player, Vector2(150, 150), Vector2.DOWN)
	var spots := [Vector2(110, 292), Vector2(158, 298), Vector2(182, 290), Vector2(262, 300), Vector2(364, 176), Vector2(372, 194), Vector2(420, 190), Vector2(240, 330)]
	for i in spots.size():
		var s := w.sick[i]
		s.delay = 0.0
		s.tag = "pose"
		place(s, spots[i], Vector2.LEFT if spots[i].x > 340 else Vector2.UP)
		s.enter("idle")
	play(1.2)


func base_day() -> void:
	bind(Scenes.day(3, "a", 1.0))
	place(w.player, Vector2(196, 210), Vector2.UP)
	play(1.0)


func down() -> void:
	_yard_fight()
	w.player.hp = 1
	Act.hurt(w, w.player.pos + Vector2(20, 4))
	play(1.4)


func dev() -> void:
	corridor()
	view.dev_overlay = true
	w.noise(w.player.pos, 6.0, "run", "player")
	play(0.2)


func hidden() -> void:
	## Behind the stage backdrop with company.
	bind(Scenes.night(3, "a", false, 30.0))
	view.camera_lock = LOCK
	place(w.player, Vector2(620, 432), Vector2.RIGHT)
	place(w.mates.you, Vector2(590, 428), Vector2.RIGHT)
	w.mates.you.enter("follow")
	place(w.mates.cen, Vector2(700, 380), Vector2.LEFT)
	w.mates.cen.enter("follow")
	play(1.0)


func doors() -> void:
	bind(Scenes.day(3, "a", 1.0))
	view.camera_lock = Vector2(270, 330)
	w.doors.base_s.open = true
	w.doors.coop_s.hp = 30.0
	w.doors.coop_n.broken = true
	place(w.player, Vector2(168, 262), Vector2.DOWN)
	play(1.0)


func lock_day() -> void:
	bind(Scenes.day(3, "a", 6.0))
	view.camera_lock = LOCK
	place(w.player, Vector2(588, 578), Vector2.RIGHT)
	Gear.toggle_song(w)
	play(2.2)


func _behind_doors(seconds: float) -> World:
	## The crowd walks in from the gate while everybody who could be bitten is shut in at the base,
	## which is also outside the locked picture. Whoever is wanted elsewhere is put there later.
	var q := Scenes.night(3, "a", false, 0.0)
	for id: String in ["base_e", "base_s"]:
		q.doors[id].open = false
		q.doors[id].slide = 0.0
	place(q.player, q.anchor("bedroll"))
	for m: Mate in q.mates.values():
		m.post = q.anchor("seat_" + m.id)     # they go back to it on their own
		place(m, m.post)
		m.enter("seat")
	q._after_load()
	while q.phase == "siren":
		q.tick(Orders.new())
	Scenes.run(q, seconds)
	q.player.hp = Tune.HP_MAX
	return q


func _whole() -> void:
	## Says so when a picture that is meant to be calm is not.
	var hurt: Array = w.mates.values().filter(func(m: Mate) -> bool: return not m.up())
	print("     player hp %d in %s, %s companions down, %d fallen, speaker %s" % [w.player.hp, w.campus.zone_id(w.player.pos), hurt.map(func(m: Mate) -> String: return m.id), w.fallen.size(), w.speaker().playing])


func night_stage() -> void:
	bind(_behind_doors(60.0))
	place(w.mates.cen, w.anchor("cen_hide_a"))
	w.mates.cen.enter("hide")
	_gathered(Vector2(600, 672))


func _gathered(at: Vector2) -> void:
	w.phase_t = 250.0
	place(w.player, at, Vector2.UP)
	ring_of_sick(w.speaker().pos, [Vector2(-52, 26), Vector2(-26, 44), Vector2(6, 38), Vector2(36, 50), Vector2(62, 22), Vector2(-88, 50), Vector2(94, 48), Vector2(18, 72), Vector2(-120, 24), Vector2(128, 14)])
	w.speaker().song = 14.0
	w.battery_at("speaker").charge = 30.0
	Gear.toggle_song(w)
	var o := Orders.new()
	o.sneak = true
	play(2.4, o, "gather")


func lock_night() -> void:
	bind(_behind_doors(60.0))
	view.camera_lock = LOCK
	w.player.iframe = 99.0
	_gathered(Vector2(600, 672))           # just below the picture: infected nobody can see are not drawn
	play(0.5, null, "gather")
	_whole()


func lock_dawn() -> void:
	## 李晨恩 did not come home: her chair, her phone and a warm bag are by the microphone.
	var q := _behind_doors(30.0)
	place(q.mates.cen, q.anchor("cen_hide_b"))
	Story.sleep(q)
	Scenes.run(q, 0.5)
	bind(q)
	view.camera_lock = LOCK
	w.phase_t = 90.0
	play(3.0)
	_whole()


func dawn_base() -> void:
	bind(Scenes.dawn(3, ["you", "man"], "a"))
	place(w.player, Vector2(196, 96), Vector2.DOWN)
	w.phase_t = 60.0
	play(2.5)


func corridor() -> void:
	bind(Scenes.night(5, "a", false, 40.0))
	place(w.player, Vector2(770, 206), Vector2.RIGHT)
	var spots := [Vector2(956, 170), Vector2(960, 186), Vector2(952, 200), Vector2(900, 190), Vector2(862, 168)]
	var i := 0
	for s in w.sick:
		if s.group != "street" and i < spots.size():
			s.delay = 0.0
			place(s, spots[i], Vector2.RIGHT)
			s.home = s.pos
			s.enter("bang" if i < 3 else "idle")
			s.door = "clinic_w" if i < 3 else ""
			s.calm_post = "clinic_w" if i < 3 else ""
			s.wait = 9.0
			i += 1
	play(1.6)


func clinic() -> void:
	bind(Scenes.night(5, "a", false, 12.0))
	var b: Thing = w.things.battery_spare
	b.at = "clinic"
	b.charge = 20.0
	w.flags.clinic_lamp = true
	place(w.player, Vector2(1150, 176), Vector2.LEFT)
	play(1.6)


func cart() -> void:
	bind(Scenes.night(5, "a", false, 70.0))
	w.phase_t = 200.0
	var c := w.cart()
	c.pos = Vector2(738, 272)
	c._prev = c.pos
	c.head = PI
	c._prev_head = PI
	c.rider = "man"
	w.mates.man.enter("ride")
	place(w.mates.you, Vector2(770, 296), Vector2.LEFT)
	w.mates.you.enter("follow")
	place(w.player, c.pos + Vector2(19, 0), Vector2.LEFT)
	w.player.grab = "cart"
	var i := 0
	for s in w.sick:
		if s.group != "street" and s.delay <= 0.0:
			place(s, [Vector2(436, 196), Vector2(820, 190), Vector2(420, 420), Vector2(880, 200)][i % 4] + Vector2((i / 4) * 26, (i % 3) * 9), Vector2.LEFT)
			s.home = s.pos
			s.enter("idle")
			i += 1
	var o := Orders.new()
	o.move = Vector2(-1, 0)
	o.use = true
	play(1.3, o)


func barricade() -> void:
	bind(Scenes.night(5, "a", true, 70.0))
	w.phase_t = 200.0
	var b: Thing = w.things.battery_spare
	b.at = "strip"
	b.charge = 20.0
	w.flags.base_lamp = true
	for id: String in ["you", "man"]:
		place(w.mates[id], w.anchor("seat_" + id))
		w.mates[id].post = w.mates[id].pos
		w.mates[id].enter("seat")
	var t: Thing = w.things.table_3
	var d: Door = w.doors.base_e
	d.open = false
	d.slide = 0.0
	d.hp = 44.0
	t.pos = d._mid + Vector2(-11.6, 0)
	t._prev = t.pos
	t.v = 1
	t.wedge = "base_e"
	w.settle()
	place(w.player, Vector2(300, 190), Vector2.RIGHT)
	var spots := [Vector2(360, 170), Vector2(362, 188), Vector2(358, 202), Vector2(420, 180)]
	var i := 0
	for s in w.sick:
		if s.group != "street" and i < spots.size():
			s.delay = 0.0
			place(s, spots[i], Vector2.LEFT)
			s.home = s.pos
			s.heat = 12.0
			s.mem = 9.0
			s.goal = Vector2(300, 190)
			s.enter("bang")
			s.door = "base_e"
			i += 1
	play(1.6)


# --------------------------------------------------------------------------
# The big campus
# --------------------------------------------------------------------------
func some_lamps() -> void:
	## The map's own lamps are used as soon as it has any. Until then a few stand in, so that
	## there is something to look at and to check.
	var d := Campus.shared().data
	if not (d.lights as Array).is_empty() or d.has("test_lamps"):
		return
	d.test_lamps = true
	var white := [1.0, 0.95, 0.84]
	for x in range(9, 58, 9):
		for q: Array in [["teach", x + 10, 74], ["teach", x + 2, 146], ["teach", x + 63, 146], ["teach", x + 10, 66], ["teach", x + 2, 138]]:
			d.lights.append({"kind": q[0], "x": q[1] * 16, "y": q[2] * 16 + 8, "hw": 26, "hh": 3, "r": 96, "core": 34, "color": white, "power": 0.62})
	for x in range(5, 54, 9):
		for q: Array in [["biz", x + 2, 168], ["biz", x + 10, 114], ["ee", x + 77, 114], ["ee", x + 124, 146], ["ee", x + 124, 138]]:
			d.lights.append({"kind": q[0], "x": q[1] * 16, "y": q[2] * 16 + 8, "hw": 26, "hh": 3, "r": 96, "core": 34, "color": white, "power": 0.62})
	for x in range(12, 200, 14):
		for y: int in [87, 95]:
			d.lights.append({"kind": "street", "x": x * 16, "y": y * 16, "hw": 3, "hh": 3, "r": 100, "core": 24, "color": [1.0, 0.80, 0.50], "power": 0.8})


func _day_world(clock: float, n := 3) -> World:
	some_lamps()
	var q := Scenes.day(n, "a", 1.0)
	q.clock = clock
	return q


func _night_world(calm := true) -> World:
	some_lamps()
	var q := _behind_doors(8.0)
	q.phase_t = 260.0
	q.rain = 0.4
	if calm:
		for s in q.sick:
			if s.group != "street":
				place(s, Vector2(700, 600))
				s.enter("idle")
	return q


func _some_sick(spots: Array, face := Vector2.UP, mode := "idle") -> void:
	var i := 0
	for s in w.sick:
		if s.group != "street" and i < spots.size():
			s.delay = 0.0
			place(s, spots[i], face)
			s.home = s.pos
			s.wait = 9.0
			s.enter(mode)
			i += 1


func avenue() -> void:
	bind(_day_world(985.0))
	place(w.player, Vector2(1560, 1456), Vector2.RIGHT)
	play(1.6)


func avenue_night() -> void:
	bind(_night_world())
	place(w.player, Vector2(1560, 1456), Vector2.RIGHT)
	_some_sick([Vector2(1700, 1440), Vector2(1740, 1500), Vector2(1450, 1400)], Vector2.LEFT)
	play(1.0)


func teach_night() -> void:
	## In the corridor of the teaching building. Somebody runs past outside, others stand there.
	bind(_night_world())
	place(w.player, Vector2(420, 1200), Vector2.DOWN)
	var out := outside()
	_some_sick([out[0], out[out.size() / 2], out[-1], Vector2(640, 1210), Vector2(300, 1040)])
	var q := Passer.new()
	q.id = "runner"
	q.look = 2
	q.mode = "flee"
	place(q, out[out.size() / 3], Vector2.RIGHT)
	w.crowd.append(q)
	play(1.0)


func outside() -> Array:
	## Places out of doors that the player can see from where they stand, from left to right.
	var all := []
	for y in range(-9, 11):
		for x in range(-17, 18):
			var at := w.player.pos + Vector2(x, y) * 16.0
			if not w.campus.indoor(at) and w.fits(at, 6.0) and w.sees(w.player.pos, at, false) and w.campus.region_of(at) == w.campus.region_of(w.player.pos):
				all.append(at)
	all.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return all


func storey_day() -> void:
	bind(_day_world(985.0))
	place(w.player, Vector2(470, 2350), Vector2.DOWN)
	play(1.4)


func storey_night() -> void:
	bind(_night_world())
	place(w.player, Vector2(470, 2350), Vector2.DOWN)
	_some_sick([Vector2(640, 2340), Vector2(300, 2200)])
	play(1.0)


func storey_lit() -> void:
	## Upstairs in the only building with light.
	bind(_night_world())
	w.flags.lit_ee2 = true
	place(w.player, Vector2(2130, 2345), Vector2.UP)
	play(1.0)


func terrace() -> void:
	bind(_day_world(985.0))
	place(w.player, Vector2(1790, 2310), Vector2.DOWN)
	play(1.4)


func terrace_night() -> void:
	bind(_night_world())
	place(w.player, Vector2(1790, 2310), Vector2.DOWN)
	play(1.0)


func stairs() -> void:
	## A moment after the dark: just arrived upstairs.
	bind(_day_world(985.0))
	place(w.player, Vector2(656, 1008), Vector2.UP)
	play(0.6)
	var up := Orders.new()
	up.move = Vector2(0, -1)
	play(0.5, up)
	play(0.7)


func scene() -> void:
	bind(_night_world())
	place(w.player, w.anchor("bedroll") + Vector2(10, 12), Vector2.DOWN)
	play(0.4)
	Cuts.start(w, "t102")
	play(5.0)


func scene_lab() -> void:
	bind(_night_world())
	w.flags.lit_ee2 = true
	place(w.player, w.anchor("bedroll") + Vector2(10, 12), Vector2.DOWN)
	play(0.4)
	Cuts.start(w, "lab_lit")
	play(4.4)


func scene_showers() -> void:
	bind(_night_world())
	place(w.player, w.anchor("bedroll") + Vector2(10, 12), Vector2.DOWN)
	play(0.4)
	Cuts.start(w, "showers")
	play(6.4)


func scene_dark() -> void:
	bind(_night_world())
	place(w.player, w.anchor("bedroll") + Vector2(10, 12), Vector2.DOWN)
	play(0.4)
	Cuts.start(w, "lab_dark")
	play(4.6)


func biz_day() -> void:
	bind(_day_world(985.0))
	place(w.player, Vector2(600, 1850), Vector2.DOWN)
	play(1.0)


func ee_day() -> void:
	bind(_day_world(985.0))
	place(w.player, Vector2(1580, 1850), Vector2.DOWN)
	play(1.0)


func main_gate() -> void:
	bind(_day_world(985.0))
	place(w.player, Vector2(300, 1450), Vector2.RIGHT)
	play(1.0)


func hold() -> void:
	## Companions lean on the door next to the player.
	barricade()
	place(w.player, Vector2(300, 178), Vector2.RIGHT)
	var t: Thing = w.things.table_3
	t.wedge = ""
	t.pos = Vector2(120, 214)
	t._prev = t.pos
	w.doors.base_e.hp = 90.0
	w.settle()
	for m: Array in [["cen", -9.0], ["you", 9.0]]:
		var q: Mate = w.mates[m[0]]
		var d: Door = w.doors.base_e
		place(q, d._mid + Vector2(-15, m[1]), Vector2.RIGHT)
		q.brace = "base_e"
		q.enter("hold")
	play(0.8)


func scene_gate() -> void:
	bind(_day_world(1076.0))
	place(w.player, Vector2(700, 300), Vector2.DOWN)
	play(0.4)
	Cuts.start(w, "gate")
	play(3.0)


func look() -> void:
	bind(_night_world())
	place(w.player, Vector2(416, 2350), Vector2.DOWN)
	_some_sick([Vector2(500, 1400), Vector2(620, 1430), Vector2(440, 1460), Vector2(700, 1380)], Vector2.LEFT)
	play(0.4)
	w.flags.look = "teach2_look"
	w.cue("look_on", w.eye(), {"id": "teach2_look"})
	play(3.4)


func look_day() -> void:
	bind(_day_world(985.0))
	place(w.player, Vector2(1880, 2256), Vector2.RIGHT)
	play(0.4)
	w.flags.look = "terrace_e"
	w.cue("look_on", w.eye(), {"id": "terrace_e"})
	play(3.4)


func _second_day(clock: float, at: Vector2) -> void:
	some_lamps()
	var q := Scenes.dawn(3, ["cen", "you", "man"], "a")
	q.flags.rolled = true
	q.flags.ate = true
	q.clock = clock
	q.phase_t = 300.0
	bind(q)
	place(w.player, at, Vector2.RIGHT)
	play(1.6)


func dusk2() -> void:
	_second_day(1058.0, Vector2(620, 600))


func noon2() -> void:
	_second_day(725.0, Vector2(620, 600))


func morning2() -> void:
	_second_day(560.0, Vector2(620, 600))


func union_day() -> void:
	bind(_day_world(985.0))
	place(w.player, Vector2(1640, 1200), Vector2.DOWN)
	play(1.0)


func library() -> void:
	bind(_day_world(985.0))
	place(w.player, Vector2(2780, 1480), Vector2.DOWN)
	play(1.0)


func gym() -> void:
	bind(_day_world(985.0))
	place(w.player, Vector2(1900, 420), Vector2.DOWN)
	play(1.0)


func field() -> void:
	bind(_day_world(985.0))
	place(w.player, Vector2(2760, 420), Vector2.DOWN)
	play(1.0)


func panic() -> void:
	bind(_day_world(1078.0))
	place(w.player, Vector2(330, 700), Vector2.UP)
	play(0.2)
	Cuts.start(w, "gate")
	Cuts.stop(w)
	play(5.0)


func marks() -> void:
	bind(_day_world(985.0))
	place(w.player, Vector2(588, 578), Vector2.RIGHT)
	var i := 0
	for k: String in ["blood", "blood", "blood", "drag", "papers", "papers", "glass", "bag", "shoe", "phone"]:
		w.mark(k, Vector2(480 + (i % 5) * 46, 560 + i / 5 * 40))
		i += 1
	play(0.6)


func street(noon := false) -> void:
	## The street outside the east gate, and those who come down it.
	if noon:
		bind(_day_world(985.0))
	else:
		bind(Scenes.night(5, "a", false, 20.0))
	view.camera_lock = Vector2(1330, 190)
	place(w.player, Vector2(1335, 330), Vector2.UP)
	if not noon:
		var spots := [Vector2(1332, 34), Vector2(1352, 46), Vector2(1330, 58), Vector2(1340, 110), Vector2(1370, 150), Vector2(1335, 210)]
		for i in spots.size():
			w.sick[i].delay = 0.0
			w.sick[i].tag = "pose"
			place(w.sick[i], spots[i], Vector2.DOWN)
			w.sick[i].enter("idle")
	play(1.2)


func canopy(lamp := true) -> void:
	## Behind the clinic's side door with a crowd on the other side.
	bind(Scenes.night(5, "a", false, 12.0))
	var d: Door = w.doors.clinic_s
	d.open = false
	d.slide = 0.0
	if lamp:
		var b: Thing = w.things.battery_spare
		b.at = "clinic"
		b.charge = 20.0
		w.flags.clinic_lamp = true
	w.settle()
	place(w.player, d._mid + Vector2(0, -52), Vector2.DOWN)
	for i in 8:
		w.sick[i].delay = 0.0
		w.sick[i].tag = "pose"
		place(w.sick[i], d._mid + Vector2(-46 + 13 * i, 18 + 9 * (i % 3)), Vector2.UP)
		w.sick[i].enter("idle")
	play(1.6)


func hand_print() -> void:
	## Somebody was at the classroom window.
	siege()
	for x: float in [104.0, 232.0]:
		w.mark("hand", Vector2(x, 278.0))
	play(1.6)


func people() -> void:
	## Every movement a passer-by or an infected person can be asked for, side by side.
	bind(_day_world(985.0))
	view.camera_lock = Vector2(700, 610)
	place(w.player, Vector2(700, 700), Vector2.UP)
	var roles := ["guard", "girl", "zhe", "stu_a", "stu_b", "stu_c", "", "nobody_drew_this"]
	var acts := ["idle", "work", "knock", "cower", "peek", "sit", "fall", "no_such_movement"]
	w.crowd.clear()
	for i in roles.size():
		var q := Passer.new()
		q.id = "test_%d" % i
		q.role = roles[i]
		q.look = i
		q.mode = "act"
		q.anim = acts[i]
		place(q, Vector2(570 + i * 36, 560), Vector2.DOWN)
		q.post = q.pos
		w.crowd.append(q)
	for i in 2:
		var q := Passer.new()
		q.id = "test_down_%d" % i
		q.mode = ["hit", "down"][i]
		place(q, Vector2(570 + i * 44, 600), Vector2.DOWN)
		w.crowd.append(q)
	var k := 0
	for s in w.sick:
		if k >= 8:
			s.delay = 99.0
			continue
		s.delay = 0.0
		s.role = "girl" if k == 0 else ("nobody_drew_this" if k == 7 else "")
		place(s, Vector2(570 + k * 36, 650), Vector2.DOWN)
		s.anim = ["idle", "knock", "windup", "bang", "no_such_movement", "alert", "stagger", "idle"][k]
		s.enter(["act", "act", "act", "act", "act", "rise", "feed", "act"][k])
		k += 1
	for i in 40:
		view.consume([], w)
		view.frame(w, 1.0, Tune.DT)


# --------------------------------------------------------------------------
# The day of the fair
# --------------------------------------------------------------------------
const COURT := Vector2(656, 410)


func fair_day(at := COURT) -> void:
	bind(_day_world(1000.0))
	place(w.player, w.campus.open_near(at), Vector2.DOWN)
	play(2.0)


func stampede(at := COURT, seconds := 7.0) -> void:
	## Everybody runs. Nothing in here is arranged.
	bind(_day_world(1078.0))
	w.flags.tested = true
	w.flags.place = "a"
	place(w.player, w.campus.open_near(at + Vector2(0, 40)), Vector2.UP)
	Cuts.start(w, "gate")
	Cuts.stop(w)
	w.player.iframe = 0.0
	for i in int(seconds / 0.5):
		w.player.iframe = 9.0
		w.player.hp = Tune.HP_MAX
		play(0.5)


func _alone(at: Vector2, night := true) -> void:
	bind(_night_world() if night else _day_world(1078.0))
	w.rain = 0.0
	for s in w.sick:
		s.delay = 1e6
	if night:
		w.crowd.clear()
	else:
		w.phase = "siren"
		w.flags.bell = true
	w.lying.clear()
	w.fires.clear()
	place(w.player, w.campus.open_near(at), Vector2.RIGHT)
	w.player.iframe = 0.0


func body(n: int, look_n: int, at: Vector2, face := Vector2.LEFT) -> Passer:
	var q := Passer.new()
	q.id = "body_%d" % n
	q.look = look_n
	place(q, at, face)
	return q


func lying(sheets := false) -> void:
	_alone(Vector2(640, 620))
	if sheets:
		w.phase = "dawn"
		w.day = 3
		w.clock = 480.0
	var i := 0
	for v: Array in [[6, -90, -10], [12, -52, 26], [16, -20, -30], [9, 40, -18], [13, 74, 22], [3, 110, -8], [15, 20, 50]]:
		var q := body(i, v[0], w.player.pos + Vector2(v[1], v[2]), Vector2.LEFT if i % 2 else Vector2.RIGHT)
		q.mode = "down"
		q.covered = sheets
		w.lying.append(q)
		w.mark("blood", q.pos)
		w.mark(["bag", "shoe", "papers", "phone"][i % 4], q.pos + Vector2(12, 10))
		i += 1
	play(1.6)


func rise(after := 0.15) -> void:
	## One was bitten in front of everybody and gets up again.
	_alone(Vector2(640, 620), false)
	w.crowd.clear()
	var q := body(0, 7, w.player.pos + Vector2(48, 4), Vector2.LEFT)
	q.mode = "down"
	q.wait = 0.6
	q.turns = true
	w.crowd.append(q)
	for s in w.sick:
		s.group = "field"
	play(0.45)
	while w.sick.all(func(s: Sick) -> bool: return s.mode != "rise") and after > 0.0:
		play(0.034)
	play(after)


func blaze(id: String, size: float) -> Fire:
	Fires.light(w, id)
	var f: Fire = w.fires.back()
	f.size = size
	return f


func fire(dark := false) -> void:
	_alone(Vector2(420, 400), dark)
	w.player.iframe = 0.0
	blaze("stall_1", 1.0)
	blaze("stall_0", 0.30)
	if dark:
		for i in 3:
			w.sick[i].delay = 0.0
			w.sick[i].tag = "pose"
			place(w.sick[i], Vector2(330 + 34 * i, 420 + 14 * i), Vector2.RIGHT)
			w.sick[i].enter("idle")
	play(3.0)


func burnt() -> void:
	_alone(Vector2(420, 400), false)
	w.phase = "dawn"
	w.day = 2
	w.clock = 560.0
	w.flags.burnt_stall_1 = true
	w.flags.burnt_stall_0 = true
	view.bind(w)
	play(1.0)


func car(near: Vector2) -> Dictionary:
	var best: Dictionary = w.campus.data.cars[0]
	for q: Dictionary in w.campus.data.cars:
		if Vector2(q.x, q.y).distance_to(near) < Vector2(best.x, best.y).distance_to(near):
			best = q
	return best


func alarm(more := 0.0) -> void:
	_alone(Vector2(530, 925))
	var q := car(Vector2(530, 894))
	place(w.player, w.campus.open_near(Vector2(q.x + 34, q.y + 26)), Vector2.UP)
	Cars.set_off(w, q)
	play(1.55 + more)


func crash(late := false) -> void:
	_alone(w_crash() + Vector2(50, 60), late)
	Outbreak.crash(w)
	play(3.0 if late else 0.22)


func w_crash() -> Vector2:
	return Campus.shared().anchors.crash


func ext_box() -> void:
	_alone(Vector2(364, 176))
	var id: String = w.campus.data.ext[0].id
	place(w.player, w.campus.open_near(Vector2(w.campus.data.ext[0].x + 26, w.campus.data.ext[0].y + 26)), Vector2.UP)
	w.flags.ext_open = {id: true}
	play(0.6)


func ext_hand() -> void:
	_alone(Vector2(640, 620))
	var th := give("ext")
	th.charge = 1.0
	play(0.5)


func spray(after := 0.0) -> void:
	_alone(Vector2(640, 620), false)
	w.crowd.clear()
	give("ext").charge = 1.0
	w.player.iframe = 0.0
	for i in 2:
		var s := w.sick[i]
		s.delay = 0.0
		s.tag = "pose"
		place(s, w.player.pos + Vector2(44 + 40 * i, -6 + 26 * i), Vector2.LEFT)
		s.enter("idle")
	var o := Orders.new()
	o.spray = true
	o.has_aim = true
	o.aim = w.player.pos + Vector2(80, -4)
	play(0.7, o)
	o.spray = false
	if after > 0.0:
		play(after, o)


func spray_fire() -> void:
	_alone(Vector2(592, 420))
	w.player.iframe = 0.0
	blaze("stall_1", 0.9)
	give("ext").charge = 1.0
	place(w.player, w.campus.open_near(Vector2(572, 424)), Vector2.UP)
	play(1.5)
	var o := Orders.new()
	o.spray = true
	o.has_aim = true
	o.aim = Vector2(592, 376)
	play(0.6, o)


func pram() -> void:
	_alone(w_pram() + Vector2(-44, 12))
	Baby.begin(w)
	w.flags.baby.state = "cry"
	w.flags.baby.t = 0.0
	play(1.9)


func w_pram() -> Vector2:
	return Campus.shared().anchors.pram


func cradle() -> void:
	pram()
	Baby.take(w)
	var o := Orders.new()
	o.move = Vector2.RIGHT
	play(0.5, o)


func baby_home() -> void:
	home()
	place(w.player, w.campus.open_near(w.anchor("baby_bed") + Vector2(24, 12)), Vector2.LEFT)
	w.flags.baby = {"state": "home", "hush": 0.8, "t": 0.0, "beat": 0.0, "near": 0.0}
	play(0.6)


func kind_of(kind: String, mode: String) -> void:
	_alone(Vector2(640, 640))
	w.player.iframe = 0.0
	for i in 3:
		var s := w.sick[i]
		s.delay = 0.0
		s.tag = "pose"
		place(s, w.player.pos + Vector2(-50 + 50 * i, -46), [Vector2.DOWN, Vector2.RIGHT, Vector2.DOWN][i])
		Kinds.make(s, kind)
	for i in 50:
		w.sick[0].mode = "idle"
		w.sick[1].mode = "chase" if mode != "bang" else "bang"
		w.sick[1].walked += 1.5
		w.sick[2].mode = mode
		w.sick[2].t = i / 60.0 + 0.4
		view.consume([], w)
		view.frame(w, 1.0, Tune.DT)


func burning() -> void:
	_alone(Vector2(640, 620))
	w.player.iframe = 0.0
	for i in 2:
		var s := w.sick[i]
		s.delay = 0.0
		s.tag = "pose"
		place(s, w.player.pos + Vector2(50 - 110 * i, -26), Vector2.LEFT)
		if i == 0:
			Fires.ignite(w, s)
		else:
			s.enter("idle")
	play(1.0)


func people_modes() -> void:
	## From the left: tripped, hiding, staring, bitten, running, a child running, the man in the suit.
	_alone(Vector2(640, 640), false)
	w.crowd.clear()
	var i := 0
	for v: Array in [["trip", 8, ""], ["hide", 13, ""], ["gape", 6, ""], ["hit", 14, ""], ["flee", 16, ""], ["flee", 10, ""], ["hide", 0, "suit"]]:
		var q := body(i, v[1], w.player.pos + Vector2(-130 + 42 * i, -44), Vector2.LEFT if i % 2 else Vector2.RIGHT)
		q.role = v[2]
		q.mode = v[0]
		w.crowd.append(q)
		i += 1
	for k in 24:
		for q in w.crowd:
			q.t = k / 60.0
			if q.mode == "flee":
				q.walked += 1.9
				q.vel = q.face * 110.0
		view.consume([], w)
		view.frame(w, 1.0, Tune.DT)


func _eve(x: float, y: float, step := Eve.FETCH, sec := 2.0) -> void:
	var e := World.eve(4)
	if step >= Eve.AWAKE:
		Eve._wake(e)
	if step >= Eve.MORNING:
		Eve._rise(e)
	e.player.pos = e.campus.open_near(Vector2(x, y) * 16.0)
	e.player._prev = e.player.pos
	if e.mates.has("yang") and step != Eve.AWAKE:
		var m: Mate = e.mates.yang
		m.pos = e.campus.open_near(e.player.pos + Vector2(20, 8))
		m._prev = m.pos
	bind(e)
	play(sec)


func eve_room() -> void:
	_eve(256.6, 204.0)


func eve_next() -> void:
	_eve(239.0, 205.6)


func eve_lounge() -> void:
	_eve(238.0, 88.4)


func eve_bath() -> void:
	_eve(118.0, 184.0)


func eve_games() -> void:
	_eve(238.0, 185.0)


func eve_net() -> void:
	_eve(68.0, 207.6)


func eve_corridor() -> void:
	_eve(255.0, 194.6)


func eve_court() -> void:
	_eve(229.0, 112.0)


func eve_fever() -> void:
	_eve(147.5, 206.6)


func eve_awake() -> void:
	_eve(256.0, 208.0, Eve.AWAKE, 3.0)


func eve_dawn() -> void:
	_eve(266.0, 116.0, Eve.MORNING, 4.0)


func eve_lobby() -> void:
	_eve(266.0, 95.4, Eve.MORNING, 3.0)


func eve_window() -> void:
	_eve(150.0, 206.6, Eve.MORNING, 2.0)


func eve_copy() -> void:
	_eve(84.0, 194.6)


func sport(ev: String, sec: float, at: Vector2, mine := false) -> void:
	## The afternoon on the big field, `sec` after the call.
	var f := World.fresh(4)
	f.player.pos = f.campus.open_near(at)
	f.player._prev = f.player.pos
	bind(f)
	play(0.1)
	Sports._next(f, ev)
	if mine:
		Sports.join(f)
	for i in int((sec - 1.0) * 60.0):
		f.tick(Orders.new())
		f.events.clear()
	play(1.0)


func sport_seven() -> void:
	kind_of("runner", "pant")
	for s in w.sick:
		if s.kind == "runner":
			s.role = "seven"
	play(0.05)


func club(at: Vector2) -> void:
	bind(World.fresh(4))
	place(w.player, w.campus.open_near(at * 16.0), Vector2.UP)
	play(3.0)


func club_flash() -> void:
	night_stage()
	var th := Items.spawn(w, "flash", w.player.pos + Vector2(40, 0))
	w.player.bag.append(th.id)
	th.at = "player"
	var o := Orders.new()
	o.throw = true
	o.aim = w.player.pos + Vector2(60, 10)
	o.has_aim = true
	play(0.02, o)
	o.throw = false
	play(0.34, o)


func club_left() -> void:
	night_stage()
	for i in 3:
		Items.spawn(w, ["boom", "mega", "flash"][i], w.campus.open_near(w.player.pos + Vector2(-24 + 24 * i, 20)))
	play(0.3)


func club_map() -> void:
	bind(Scenes.dawn(4, ["cen", "you", "man"], "a"))
	w.day = 1
	w.flags.chess = "peace"
	Days.morning(w)
	w.phase = "dawn"
	w.flags.rolled = true
	play(1.0)
	var q := Clubs.person(w, "go")
	place(w.player, w.campus.open_near(q.pos + Vector2(14, 16)), Vector2.UP)
	play(0.5)


func _pals_day() -> void:
	bind(Scenes.dawn(4, ["cen", "you", "man"], "a"))
	w.flags.friends = true
	w.day = 2
	w.clock = 640.0
	Days.morning(w)
	w.phase = "dawn"
	w.flags.rolled = true
	Pals.morning(w)


func pal_home(night := false) -> void:
	_pals_day()
	for who: String in Pals.COME:
		var q := w.passer("pal_" + who)
		q.pos = w.campus.open_near(Pals.AT[who][2] * 16.0)
		q._prev = q.pos
		Pals._arrive(w, q)
	place(w.player, w.campus.open_near(Vector2(9.0, 11.0) * 16.0), Vector2.RIGHT)
	if night:
		w.flags.jiahao = "told"
		w.phase = "night"
		w.clock = 1200.0
		for who: String in ["huang", "jiahao"]:
			Pals._post(w, w.passer("pal_" + who))
	play(4.0)


func pal_hiding(who: String) -> void:
	_pals_day()
	w.sick.clear()
	var q := w.passer("pal_" + who)
	place(w.player, w.campus.open_near(q.pos + Vector2(26, 14)), q.pos - w.player.pos)
	play(1.2)


func pal_follow() -> void:
	_pals_day()
	var q := w.passer("pal_huang")
	place(w.player, w.campus.open_near(Vector2(60.0, 52.0) * 16.0), Vector2.LEFT)
	q.pos = w.player.pos + Vector2(34, 2)
	q._prev = q.pos
	q.mode = "tag"
	w.flags.pal_huang = "come"
	play(0.8)


func fan(at: float) -> void:
	bind(Scenes.day(3, "a", 1.0))
	w.flags.tested = true
	w.flags.place = "a"
	place(w.player, w.campus.open_near(Vector2(72, 24) * 16.0), Vector2.RIGHT)
	Cuts.start(w, "gate")
	Cuts.stop(w)
	place(w.player, w.campus.open_near(Vector2(72, 24) * 16.0), Vector2.RIGHT)
	play(at)


func net_room(how: String) -> void:
	bind(Scenes.dawn(4, ["cen", "you", "man"], "a"))
	w.day = 1
	Days.morning(w)
	w.phase = "dawn"
	w.flags.rolled = true
	w.flags.net = how
	if how == "done":
		w.clock = 1000.0
	place(w.player, w.campus.open_near(InfoClub.him(w).pos + Vector2(26, 14)), Vector2.LEFT)
	play(1.5)


func new_day(at: Vector2) -> void:
	## The new campus on the afternoon of the festival.
	bind(World.fresh(5))
	place(w.player, w.campus.open_near(at * 16.0), Vector2.DOWN)
	play(6.0)


func new_two(what: String) -> void:
	## And on the second day.
	bind(Scenes.dawn(4, ["cen", "you", "man"], "a"))
	w.day = 1
	Days.morning(w)
	w.phase = "dawn"
	w.flags.rolled = true
	w.flags.ate = true
	w.clock = 640.0
	var at: Vector2 = {"wade": Vector2(384, 40) * 16.0, "bell": w.anchor("roll_bell") + Vector2(-90, 70), "pole": w.anchor("pool_pole") + Vector2(0, 22), "cold": w.anchor("cold_log") + Vector2(0, 14),
		"ward": Vector2(490, 67) * 16.0, "pharm": w.anchor("pharm_in"), "farm": w.anchor("yam_a"), "prof": w.anchor("prof_phone") + Vector2(0, 14), "hall": Vector2(346, 70) * 16.0,
		"road": Vector2(240, 53) * 16.0, "roller": Vector2(386.5, 101.6) * 16.0, "swim": Vector2(478, 19) * 16.0, "signs": Vector2(470, 82) * 16.0, "sky": Vector2(398, 147) * 16.0, "corn": Vector2(492, 97) * 16.0,
		"deep": Vector2(349.7, 24.4) * 16.0, "start": Vector2(450, 18) * 16.0, "guard": Vector2(492.5, 37) * 16.0, "entry": Vector2(367, 70) * 16.0, "up": Vector2(366, 139) * 16.0, "hut": Vector2(350.5, 12) * 16.0, "exam": Vector2(482.7, 67.2) * 16.0}[what]
	match what:
		"wade":
			for y: int in range(20, 46):
				for x: int in range(350, 415):
					if w.campus.ground(Vector2(x + 0.5, y + 0.5) * 16.0) == "z" and w.campus.ground(Vector2(x + 3.5, y + 0.5) * 16.0) == "z":
						at = Vector2(x + 1.5, y + 0.5) * 16.0
		"pole":
			Items.wear(w, w.things.pole_1)
			w.sick.clear()
		"cold":
			(w.doors.s_cold as Door).latched = false
			(w.doors.s_cold as Door).open = true
			w.sick.clear()
		"ward":
			(w.doors.drape2 as Door).open = true
			w._dirty = true
			w.sick = w.sick.filter(func(s: Sick) -> bool: return s.pos.distance_to(w.anchor("h_queue")) < 90.0)
		"roller":
			for id: String in ["k_noodle", "k_drink", "k_lunch"]:
				(w.doors[id] as Door).open = id == "k_noodle"
				(w.doors[id] as Door).slide = 0.0 if id != "k_noodle" else 1.0
			w._dirty = true
		"pharm", "farm", "prof", "hall":
			w.sick.clear()
	place(w.player, w.campus.open_near(at), Vector2.RIGHT if what in ["wade", "bell"] else Vector2.UP)
	if what == "bell":
		w.sick = w.sick.filter(func(s: Sick) -> bool: return East.here(w, s.pos))
		for i in w.sick.size():
			w.sick[i].pos = w.campus.open_near(w.anchor("roll_bell") + Vector2.from_angle(i * 0.7) * (150.0 + 9.0 * i))
		East.ring(w)
		place(w.player, w.campus.open_near(at), Vector2.RIGHT)
		play(5.2)
		return
	play(1.4)
