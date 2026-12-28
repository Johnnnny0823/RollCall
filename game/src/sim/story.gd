class_name Story
extends RefCounted
## The director. It watches the world and reacts; it never moves a person or an object by
## itself, apart from the night passing while the player sleeps.

const OPENING := Rect2(38.4 * 16.0, 22.3 * 16.0, 5.2 * 16.0, 2.4 * 16.0)
const FRIENDS := ["cen", "you", "man", "yang"]       ## in the order in which they are called; a save from before 0.5 has no "yang"
const DAYLIGHT := [[34.6, 10.6], [49.4, 12.6], [57.0, 10.6], [29.0, 21.8], [47.0, 21.8], [54.4, 21.6], [36.6, 26.4], [46.6, 26.6],
	[8.6, 36.6], [16.0, 38.0], [64.0, 19.6], [70.4, 19.0], [76.0, 19.8], [52.5, 41.8], [57.4, 43.6], [33.6, 44.6], [27.0, 36.0]]


static func step(w: World, o: Orders) -> void:
	if o.choose != "":
		_choice(w, o.choose)
	if Items.open(w):
		_hunger(w)
	match w.phase:
		"eve":
			Eve.step(w)
		"day":
			_day(w)
		"siren":
			Outbreak.step(w)
		"night":
			_night(w)
			Dread.step(w)
			_street_end(w)
		"dawn":
			_dawn(w)
			_street_end(w)
	Pals.step(w)


static func _street_end(w: World) -> void:
	## The street outside the east gate goes on, off the map. This is as far as anybody gets for now.
	if w.tick_n % 20 == 0 and w.player.pos.y < 6.5 * 16.0 and w.campus.in_zone(w.player.pos, "city_e") and _once(w, "street_%s%d" % [w.phase, w.day]):
		w.mutter(w.player, "street_dark" if w.phase == "night" else "street_day")


static func _hunger(w: World) -> void:
	var p := w.player
	var was := p.food
	p.food = maxf(0.0, p.food - Tune.FOOD_FALL * Tune.DT)
	for mark: float in [Tune.FOOD_LOW, 0.0]:
		if was > mark and p.food <= mark:
			w.cue("hungry", p.pos, {"empty": mark <= 0.0})


static func _first_shelter(w: World) -> void:
	## The door is shut and for the first time in an hour nothing is chasing anybody. That is
	## when the stomach speaks up, and living here begins.
	var p := w.player
	var quiet := w.campus.in_zone(p.pos, "base") and sealed(w) and p.grab == "" and p.hurt_t <= 0.0
	for s in w.sick:
		if quiet and s.delay <= 0.0 and (w.campus.in_zone(s.pos, "base") or (s.tgt == "player" and s.mode == "chase")):
			quiet = false
	if not quiet:
		w.flags.quiet_t = 0.0
		return
	if _add(w, "quiet_t", Tune.DT * 20.0) < 3.0:
		return
	Items.settle(w)
	w.say("player", "hungry", 0.9)
	for id: String in friends(w):
		if w.home(id):
			w.say(id, id + "_hungry", 3.4)
			break


static func friends(w: World) -> Array:
	return FRIENDS.filter(func(id: String) -> bool: return w.mates.has(id))


static func missing(w: World) -> int:
	## Companions who are not back and who may, as far as anybody knows, still come back.
	var n := 0
	for m: Mate in w.mates.values():
		if not w.home(m.id) and not m.known_dead:
			n += 1
	return n


static func calm(w: World) -> bool:
	## Nothing can happen to anyone here, so a player who stands still may let time run fast:
	## the wait until something is heard at the gate and the calling of names.
	var p := w.player
	if p.hp <= 0 or p.grab != "" or p.busy != "" or p.vel.length() > 6.0:
		return false
	return (w.phase == "day" and w.is_set("closing") and not w.is_set("strange")) or (w.phase == "dawn" and w.is_set("rolling"))


static func quiet(w: World) -> bool:
	## Safe enough to stand still and talk.
	if w.phase in ["day", "eve"]:
		return true
	if w.player.hurt_t > 0.0:
		return false
	for s in w.sick:         # one that wanders about behind a wall is no reason to hold one's tongue
		var far := s.pos.distance_to(w.player.pos)
		if s.delay <= 0.0 and far < 150.0 and (far < 60.0 or s.tgt == "player" or s.mode in Infected.HUNT or w.sees(w.player.pos, s.pos, false)):
			return false
	return true


static func _once(w: World, key: String) -> bool:
	if w.flags.get("once_" + key, false):
		return false
	w.flags["once_" + key] = true
	return true


static func _add(w: World, key: String, v: float) -> float:
	w.flags[key] = float(w.flags.get(key, 0.0)) + v
	return w.flags[key]


# --------------------------------------------------------------------------
# Afternoon
# --------------------------------------------------------------------------
static func _day(w: World) -> void:
	var sp := w.speaker()
	var cen: Mate = w.mates.cen
	if w.phase_t > 1.2 and _once(w, "intro"):
		if w.flags.has("signs"):              # they came here at half past six; it is four now
			w.talk("eve_gap")
		if (w.flags.get("signs", {}) as Dictionary).size() >= 4:      # what the player told them last night has not been for nothing
			(w.things.battery_spare as Thing).charge = Tune.SPARE * 3.0
			w.things["cloth_eve"] = Items.spawn(w, "cloth", w.campus.open_near(w.player.pos + Vector2(12, 14)), 1, "cloth_eve")
			w.talk("start_eve")
		else:
			w.talk("start")
	if w.player.grab == "speaker" and _once(w, "wheel"):
		w.say("cen", "cen_wheel", 2.2)
	if w.player.grab.begins_with("table") and OPENING.has_point((w.things[w.player.grab] as Thing).pos) and _once(w, "tables"):
		w.say("man", "man_tables")
	if sp.socket != w.flags.get("socket", ""):
		w.flags.socket = sp.socket
		_speaker_moved(w, sp, cen)
	if sp.playing and sp.socket != "" and not w.is_set("tested"):
		w.unsay("cen_test")
		if _add(w, "test_t", Tune.DT) > 3.2:
			w.flags.tested = true
			w.unsay("cen_test")
			w.clock = 980.0
			w.flags.gate_at = w.time + 1.3
	if w.flags.has("gate_at") and w.time > float(w.flags.gate_at):
		w.flags.erase("gate_at")
		Outbreak.odd(w, 1)
		w.say("cen", "cen_gate", 1.6)
		w.say("cen", "cen_board", 6.0)
	if w.tick_n % 30 == 0:
		recheck_tasks(w)
	if w.flags.has("closing_at") and w.time > float(w.flags.closing_at):
		w.flags.erase("closing_at")
		_start_closing(w)
	Fair.step(w)
	if w.is_set("strange"):
		Outbreak.step_day(w)
	elif w.is_set("closing"):
		_closing(w)


static func _speaker_moved(w: World, sp: Thing, cen: Mate) -> void:
	if sp.socket == "":
		if cen.mode in ["stay", "scene"] and not w.is_set("did_cen"):
			cen.enter("follow")
		return
	w.flags.place = "a" if sp.socket == "socket_a" else "b"
	Visitors.follow_speaker(w)
	if w.is_set("did_cen"):
		return
	cen.goal = w.anchor("cen_" + String(w.flags.place))
	cen._scene_speed = 70.0
	cen.enter("scene")
	if _once(w, "at_" + String(w.flags.place)):
		w.say("cen", "cen_at_" + String(w.flags.place), 0.4)
	if not w.is_set("tested"):
		w.say("cen", "cen_test", 3.4)


static func slots_left(w: World) -> int:
	return 2 - int(w.flags.get("slots_used", 0))


static func can_early(w: World) -> bool:
	return w.phase == "day" and w.is_set("tested") and not w.is_set("closing") and not w.is_set("did_cen") and slots_left(w) > 0 and not w.flags.has("closing_at")


static func early_shift(w: World) -> void:
	if not can_early(w):
		return
	var cen: Mate = w.mates.cen
	w.say("cen", "cen_early_ok")
	cen.goal = w.anchor("seat_cen")
	cen._scene_speed = 82.0
	cen.pack = 1.0
	cen.enter("scene")
	_done(w, "cen")


static func recheck_tasks(w: World) -> void:
	if w.phase != "day" or not w.is_set("tested") or w.is_set("closing") or w.flags.has("closing_at"):
		return
	if not w.is_set("did_clear") and not w.player.grab.begins_with("table"):
		var open := true
		for id: String in ["table_1", "table_2"]:
			if OPENING.has_point((w.things[id] as Thing).pos):
				open = false
		if open and w.nav.clear(w.nav.roll, Vector2(41, 21.8) * 16.0, Vector2(41, 25.3) * 16.0):
			_done(w, "clear")
	if not w.is_set("did_power") and w.battery_at("clinic") != null:
		w.say("you", "you_power", 0.4)
		_done(w, "power")


static func _done(w: World, task: String) -> void:
	if slots_left(w) <= 0:
		return
	w.flags["did_" + task] = true
	w.flags.slots_used = int(w.flags.get("slots_used", 0)) + 1
	w.clock += 42.0
	w.note("did_" + task)
	w.cue("slot_used", w.player.pos, {"task": task, "left": slots_left(w)})
	if slots_left(w) == 1:
		Outbreak.odd(w, 2)
	if slots_left(w) == 0:
		w.flags.closing_at = w.time + 5.0


static func _start_closing(w: World) -> void:
	w.flags.closing = true
	w.flags.close_t = 0.0
	w.unsay("cen_board")
	w.clock = maxf(w.clock, 1066.0)
	w.cue("announce", w.player.pos, {"key": "announce_close"})
	var i := 0
	for q in w.crowd:
		if q.lane >= 0:
			q.wait = 0.4 * (i % 12)
			i += 1


static func _closing(w: World) -> void:
	## 大西瓜 twists her ankle in the crush and 李幹機 walks over to fetch her. Both of them
	## really cross the courtyard, so the player can watch, or get in the way.
	var t := _add(w, "close_t", Tune.DT)
	var man: Mate = w.mates.man
	var you: Mate = w.mates.you
	w.clock = minf(1079.0, w.clock + Tune.DT * 0.4)
	if t > 3.0 and _once(w, "ankle"):
		man.lame = true
		w.cue("stumble", man.pos)
		w.say("man", "man_ankle")
	if t > 5.4 and _once(w, "fetch_man"):
		w.say("you", "you_going")
		you._scene_speed = 100.0
		you.goal = man.pos + Vector2(13, 3)
		you.enter("scene")
	if t > 4.0 and not w.is_set("did_cen") and _once(w, "cen_closing"):
		w.say("cen", "cen_closing", 5.0)
	if w.is_set("once_fetch_man") and not w.is_set("walking") and you.mode == "stay" and you.pos.distance_to(man.pos) < 40.0:
		w.flags.walking = true
		w.say("you", "you_got_her")
		for m: Mate in [man, you]:
			m._scene_speed = 47.0
			m.goal = w.anchor("man_bed") if m == man else w.anchor("you_clinic")
			m.enter("scene")
	if w.is_set("walking") and you.mode == "scene":
		# he keeps to her pace and her side until they are through the door
		you._scene_speed = 47.0 if you.pos.distance_to(man.pos) < 26.0 else 20.0
	if (w.campus.in_zone(man.pos, "clinic") and man.pos.x > 63.5 * 16.0 and t > 14.0) or t > 75.0:
		Outbreak.strange(w)


# --------------------------------------------------------------------------
# Blackout
# --------------------------------------------------------------------------
static func _blackout(w: World) -> void:
	w.phase = "night"
	w.phase_t = 0.0
	w.clock = 1080.0
	for x: float in [1338.0, 1384.0, 1431.0]:          # the bus out in the street has lost its windows
		w.mark("glass", Vector2(x, 112.0 + fmod(x, 17.0)))
	w.mains = false
	var sp := w.speaker()
	if sp.playing:
		sp.playing = false
		w.cue("song_stop", sp.pos, {"at": sp.song, "why": "blackout"})
	sp.song = 0.0
	w.cue("blackout", w.player.pos)
	Gear.break_door(w, w.doors.gate)
	Gear.break_door(w, w.doors.main_gate)
	for id: String in ["gate_s", "e201"]:       # whoever ran out last pulled it to; 阿哲 bolts his
		var d: Door = w.doors[id]
		d.open = false
		d.latched = id == "e201"
	w.settle()
	Setup.night_wave(w)
	Baby.begin(w)
	Clubs.night(w)
	var cen: Mate = w.mates.cen
	var place: String = w.flags.get("place", "a")
	if w.is_set("did_cen"):
		if w.campus.in_zone(cen.pos, "base"):
			cen.post = w.anchor("seat_cen")
			cen.enter("seat")
			cen.home_night = true
			w.note("home_cen", {"early": true})
		else:
			cen.enter("home")
		Gear.swing(w, w.doors.base_e, false, true, "cen")
	elif sp.socket == "":
		cen.enter("follow")
	else:
		cen.post = w.anchor("cen_" + place)
		cen.hide_at = w.anchor("cen_hide_" + place)
		cen.enter("work")
	var you: Mate = w.mates.you
	var man: Mate = w.mates.man
	if not w.is_set("back_to_care"):
		you.post = w.anchor("you_clinic")
		you.enter("care")
	man.lame = true
	man.post = w.anchor("man_bed")
	man.enter("stay")
	if w.battery_at("clinic") != null:
		w.flags.clinic_lamp = true
		w.cue("lamp_on", w.anchor("clinic_lamp"))
	w.say("you", "you_gate", 0.9)
	w.say("cen", "cen_home_wait" if w.is_set("did_cen") else "cen_battery", 16.0)


# --------------------------------------------------------------------------
# Night
# --------------------------------------------------------------------------
static func _night(w: World) -> void:
	Days.scenes(w)
	if w.tick_n % 20 == 0:
		Kinds.meet(w)
	if w.day > 1:
		Baby.night(w)
		Days.step_night(w)
		return
	var t := w.phase_t
	w.clock = 1080.0 + t / Tune.MINUTE
	w.rain = clampf(0.1 + 0.9 * smoothstep(15.0, Tune.STORM_FULL, t), 0.0, 1.0)
	var sp := w.speaker()
	var cen: Mate = w.mates.cen
	if sp.playing and sp.song > 8.4 and sp.song < 12.4 and cen.mode == "work" and _once(w, "dont_chorus"):
		w.say("cen", "cen_dont_chorus")
		w.note("cen_asked")
	if sp.playing and Tune.section(sp.song) == 2 and _once(w, "chorus"):
		w.note("chorus", {"place": w.campus.zone_id(sp.pos)})
	if w.tick_n % 20 == 0:
		_clinic_watch(w)
		if not Items.open(w):
			_first_shelter(w)
	if (t > 26.0 or w.is_set("crowded")) and _once(w, "need_cart") and w.mates.man.mode != "ride":
		w.say("you", "you_need_cart", 6.0 if w.is_set("once_trapped") else 0.0)
	open_for_knock(w)
	if w.is_set("evac"):
		_evacuate(w)
	if w.rain > 0.62 and _once(w, "rain_up"):
		w.cue("rain_up", w.player.pos)
	if w.rain >= 0.97 and _once(w, "storm"):
		w.cue("storm", w.player.pos)
		w.note("storm")
	if w.is_set("resting"):
		_resting(w)
		return
	if w.campus.in_zone(w.player.pos, "base") and t > 6.0 and _once(w, "base_first"):
		w.flags.base_clock = w.clock
		if w.campus.in_zone(cen.pos, "base"):
			w.say("cen", "cen_welcome", 0.3)


static func _clinic_watch(w: World) -> void:
	var you: Mate = w.mates.you
	var d: Door = w.doors.clinic_w
	if w.is_set("back_to_care") and (you.mode == "stay" or you.mode == "scene") and (not d.open or you.t > 2.5 or w.danger_near(d._mid, 70.0)):
		w.flags.erase("back_to_care")
		you.post = w.anchor("you_clinic")
		you.enter("care")
	if not w.campus.in_zone(you.pos, "clinic") or you.mode != "care":
		return
	var near := 0
	for s in w.sick:
		if s.delay <= 0.0 and s.pos.distance_to(d._mid) < 120.0 and s.group != "street" and s.mode != "enter":
			near += 1
	if near >= 2 and not w.is_set("crowded"):
		w.flags.crowded = true
		if _once(w, "trapped"):
			w.say("you", "you_trapped", 0.6)
		elif w.is_set("once_quiet") and _once(w, "back"):
			w.say("you", "you_back")
	elif near == 0 and w.is_set("crowded"):
		w.flags.crowded = false
		if _once(w, "quiet"):
			w.say("you", "you_quiet")
			w.note("corridor_cleared")
	var left := d.hp / d._hp_max
	if left <= 0.5 and _once(w, "crack"):
		w.say("you", "you_crack")
	var inside := false
	for s in w.sick:
		if s.delay <= 0.0 and w.campus.in_zone(s.pos, "clinic") and s.pos.x > 62.0 * 16.0:
			inside = true
	if w.campus.in_zone(w.player.pos, "clinic"):
		return         # with the player in the room they leave together, or stand and shove
	if (left <= 0.2 or d.broken or inside) and not w.is_set("evac") and not w.is_set("evac_done"):
		w.flags.evac = true
		w.flags.erase("open_for")
		w.say("you", "you_evac")
		you.goal = Vector2(71.5, 12.8) * 16.0
		you._scene_speed = 92.0
		you.enter("scene")
		var man: Mate = w.mates.man
		if man.mode in ["stay", "wait"]:
			man.goal = Vector2(70.4, 12.2) * 16.0
			man._scene_speed = Tune.LIMP_RAW * 1.3
			man.enter("scene")


static func _evacuate(w: World) -> void:
	## Out by the canopy door and over to the storeroom, on foot.
	var you: Mate = w.mates.you
	var man: Mate = w.mates.man
	var d: Door = w.doors.clinic_s
	if you.mode != "stay" or you.pos.distance_to(d._mid) > 60.0:
		return
	if d.latched:
		d.latched = false
		w._dirty = true
		w.cue("unlatch", d._mid, {"id": d.id})
	if man.pos.distance_to(you.pos) > 40.0 and man.mode in ["stay", "scene", "wait"]:
		return
	w.flags.evac = false
	w.flags.evac_done = true
	you.hide_at = w.anchor("clinic_flee")
	you.enter("flee")
	if man.mode in ["stay", "scene", "wait"]:
		man.hide_at = w.anchor("clinic_flee") + Vector2(16, 6)
		man.enter("flee")
	for m: Mate in [you, man]:
		if m.mode == "flee":
			m.last_place = "store"
			m.last_clock = w.clock
			m.last_note = "radio"
	w.note("evacuated")


static func knocked(w: World, id: String) -> void:
	var you: Mate = w.mates.you
	if id != "clinic_s" or not w.campus.in_zone(you.pos, "clinic") or you.mode != "care":
		return
	if w.danger_near((w.doors.clinic_s as Door)._mid, 90.0):
		w.say("you", "you_knock_no", 0.6)
		return
	if w.flags.has("open_for"):
		return
	w.say("you", "you_knock_ok", 0.7)
	w.flags.open_for = w.time + 0.8


static func open_for_knock(w: World) -> void:
	## 李幹機 walks to the side door, lifts the latch and goes back to his patient.
	if not w.flags.has("open_for") or w.time < float(w.flags.open_for):
		return
	var you: Mate = w.mates.you
	var d: Door = w.doors.clinic_s
	if you.mode == "care":
		you._scene_speed = 80.0
		you.goal = d._mid + Vector2(0, -16)
		you.enter("scene")
	elif you.mode == "stay" and you.pos.distance_to(d._mid) < 26.0:
		d.latched = false
		w._dirty = true
		w.cue("unlatch", d._mid, {"id": d.id})
		Gear.swing(w, d, true, true, "you")
		w.flags.erase("open_for")
		you.post = w.anchor("you_clinic")
		you.enter("care")


static func sealed(w: World) -> bool:
	for id: String in ["base_e", "base_s"]:
		var d: Door = w.doors[id]
		if not d.blocks() and not Reach.wedge_on(w, id):
			return false
	return true


static func can_sleep(w: World) -> String:
	## Empty when it is safe to lie down, otherwise the reason it is not.
	if w.phase_t < 30.0:
		return "soon"
	if w.day > 1 and (w.is_set("wave_on") or int(w.flags.get("wave_n", 0)) < Days.waves(w).size()):
		return "wave"
	if not sealed(w):
		return "door"
	for m: Mate in w.mates.values():
		if m.mode == "down" and w.campus.in_zone(m.pos, "base"):
			return "mate"
	for s in w.sick:
		if s.delay > 0.0 or s.group == "street" or s.tag != "":
			continue
		if w.campus.in_zone(s.pos, "base"):
			return "inside"
		if (s.mode == "bang" and s.door in ["base_e", "base_s"]) or (s.mode == "chase" and s.pos.distance_to(w.player.pos) < 240.0):
			return "danger"
	return ""


static func rest(w: World) -> void:
	## Lie down and let the night run. Time only passes faster (main.gd); everybody outside
	## keeps moving, and anything at the door ends the rest.
	var why := Days.can_wait(w) if w.phase == "dawn" else can_sleep(w)
	if why != "":
		w.cue("sleep_no", w.player.pos, {"why": why})
		return
	w.flags.resting = true
	if w.phase == "dawn":
		w.cue("rest", w.player.pos)
		return
	w.note("rested" if w.day == 1 else "rested_%d" % w.day, {"home": w.home_mates().size()})
	w.cue("rest", w.player.pos)


static func stop_rest(w: World, why: String) -> void:
	w.flags.erase("resting")
	w.cue("rest_stop", w.player.pos, {"why": why})


static func _resting(w: World) -> void:
	var why := can_sleep(w)
	if why != "":
		stop_rest(w, why)
	elif w.rain >= 0.96:
		w.flags.erase("resting")
		sleep(w)


static func share_meal(w: World) -> void:
	var home := w.home_mates()
	if home.is_empty():
		return
	w.say(home[0].id, "meal_" + home[0].id, 0.5)
	w.flags.shared_meal = true


static func sleep(w: World) -> void:
	## The only jump in time. Everyone stays exactly where the night left them.
	w.phase = "dawn"
	w.phase_t = 0.0
	w.clock = 400.0
	w.rain = 0.0
	w.pending.clear()
	var sp := w.speaker()
	sp.playing = false
	var b := w.battery_at("strip")
	if b != null and w.is_set("base_lamp"):
		b.charge = maxf(0.0, b.charge - 6.0)
	w.flags.clinic_lamp = false
	w.flags.cooking = false
	w.flags.erase("evac")
	w.flags.erase("open_for")
	Items.settle(w)
	w.player.food = maxf(8.0, w.player.food - 40.0)
	var home := []
	for m: Mate in w.mates.values():
		m.vel = Vector2.ZERO
		if m.mode == "down":       # eleven hours are more than anybody has
			Mates.lose(w, m)
		if m.mode == "dead":
			continue
		if w.campus.in_zone(m.pos, "base"):
			m.hp = Tune.MATE_HP
			home.append(m.id)
			m.post = w.anchor("seat_" + m.id)
			m.enter("seat")
		elif m.mode == "ride":
			m.crouch = false
		elif m.mode != "hide":
			m.hide_at = m.pos
			m.enter("hide")
			m.crouch = true
	w.flags.home_ids = home
	var posts := DAYLIGHT.duplicate()
	for s in w.sick:
		s.heat = 0.0
		s.mem = 0.0
		s.delay = 0.0
		s.beat = w.rng.randf_range(0.0, 3.0)
		if s.group != "street":
			s.calm_post = ""
			s.tgt = ""
			s.tag = ""
			s.door = ""
			s.notice = 0.0
			if s.pos.x < 88.0 * 16.0 and s.pos.y < 50.0 * 16.0:
				_drift_off(w, s, posts)
			s.home = s.pos
			s.enter("idle")
	w.player.vel = Vector2.ZERO
	w.player.stamina = w.player.stamina_max
	w.note("slept" if w.day == 1 else "slept_%d" % w.day, {"home": home, "battery": b.charge if b != null else 0.0})
	Items.gain(w, 25, "night")
	if "you" in home and w.player.hp >= Tune.HP_MAX and not w.things.has("kit_gift"):
		Setup._thing(w, "kit_gift", "kit", w.anchor("seat_player") + Vector2(14, 6))
		w.flags.kit_gift = true
	Days.morning(w)
	w.cue("dawn", w.player.pos)
	w.cue("save", w.player.pos, {"slot": "dawn"})


static func _drift_off(w: World, s: Sick, posts: Array) -> void:
	## Eleven hours pass. Each one ends up in the nearest free bit of shade it could have
	## walked to, so a night that pulled them to the stage still leaves them near the stage.
	for id: String in ["base", "clinic", "coop", "store"]:
		if w.campus.in_zone(s.pos, id):
			return
	var best := -1
	var cost := 1e9
	for i in posts.size():
		var c := Vector2(posts[i][0], posts[i][1]).distance_to(s.pos / 16.0)
		if c < cost:
			cost = c
			best = i
	if best < 0:
		return
	s.pos = Vector2(posts[best][0], posts[best][1]) * 16.0
	s._prev = s.pos
	posts.remove_at(best)


# --------------------------------------------------------------------------
# Dawn
# --------------------------------------------------------------------------
static func start_roll(w: World) -> void:
	if w.is_set("rolled") or w.is_set("rolling"):
		return
	w.flags.rolling = true
	w.flags.roll_i = -1
	w.flags.roll_t = 0.0
	w.cue("roll_start", w.player.pos)


static func _dawn(w: World) -> void:
	Days.step(w)
	if w.phase != "dawn":
		return
	if w.is_set("rolling"):
		if _add(w, "roll_t", -Tune.DT) <= 0.0:
			_next_name(w)
	var horn: float = w.flags.get("horn_t", 0.0)
	if horn > 0.0:
		w.flags.horn_t = maxf(0.0, horn - Tune.DT)
		if int(horn / 0.8) != int(float(w.flags.horn_t) / 0.8):
			w.noise(w.anchor("horn_" + String(w.flags.horn)), Tune.L_HORN, "horn", "horn")
	if w.is_set("rolled") and w.tick_n % 20 == 0:
		_check_plan(w)


static func _next_name(w: World) -> void:
	w.flags.roll_i = int(w.flags.roll_i) + 1
	var i: int = w.flags.roll_i
	var roll := friends(w) + ["player"]
	if i >= roll.size():
		w.flags.rolling = false
		w.flags.rolled = true
		w.flags.erase("roll_who")
		w.cue("roll_end", w.player.pos, {"n": w.home_mates().size() + 1})
		w.note("roll_%d" % w.day, {"n": w.home_mates().size() + 1})
		if w.day >= Days.LAST and not w.is_set("goal_done"):
			_finish(w, "days")
		return
	var who: String = roll[i]
	var here := who == "player" or w.home(who)
	var gone: bool = who != "player" and (w.mates[who] as Mate).known_dead
	w.flags.roll_who = who if here else ""
	w.flags.roll_t = 2.3 if here else 3.6
	w.cue("roll_name", w.anchor("seat_" + who), {"who": who, "here": here, "gone": gone})


static func eat_breakfast(w: World) -> void:
	w.flags.ate = true
	Items.feed(w, 60.0)
	w.player.stamina_max = minf(w.player.air_max(), w.player.stamina_max + 30.0)
	var from := "none"
	for id: String in ["man", "you", "cen"]:
		if w.home(id):
			from = id
			break
	var note := from
	if from == "man":
		if w.is_set("has_key"):
			note = "man_again"
		else:
			w.flags.has_key = true
			w.note("got_key")
	elif from == "you":
		var kit: Thing = w.things.get("kit_gift")
		if kit == null:
			note = "you_hurt"            # he keeps it for the wound he is waiting to see
		elif kit.at != "":
			note = "you_again"
	w.flags.breakfast_from = from
	w.note("breakfast", {"from": from})
	w.cue("panel", w.player.pos, {"name": "breakfast", "who": note})


static func _choice(w: World, pick: String) -> void:
	var k := pick.get_slice(":", 0)
	var v := pick.get_slice(":", 1)
	match k:
		"duty":
			if v == "finish" and w.phase == "day" and w.is_set("tested") and not w.is_set("closing"):
				w.flags.erase("closing_at")
				w.note("finished_early", {"slots": slots_left(w)})
				_start_closing(w)
		"plan":
			if w.phase == "dawn" and w.is_set("rolled"):
				if v == "end":
					if w.day >= Days.LAST:
						_finish(w, "end")
				elif not (v == "lab" and w.is_set("met_zhe") and not w.is_set("zhe_gone")):
					w.flags.plan = v
					w.flags.planned = true
					w.note("plan", {"what": v})
					w.cue("plan_set", w.player.pos, {"what": v})
		"horn":
			if w.phase == "dawn" and not w.is_set("horn_used") and w.home("cen"):
				w.flags.horn_used = true
				w.flags.horn = v
				w.flags.horn_t = 6.4
				w.note("horn", {"place": v})
				w.cue("horn", w.anchor("horn_" + v), {"place": v})
				w.noise(w.anchor("horn_" + v), Tune.L_HORN, "horn", "horn")
		"zhe", "stu", "can":
			Days.picked(w, k, v)
		"suit":
			Baby.picked(w, v)
		"sport":
			Sports.picked(w, v)
		"chess":
			Clubs.picked(w, v)
		"net":
			InfoClub.picked(w, v)
		"club":
			Clubs.chosen(w, v)
		"pal":
			Pals.picked(w, v)
		"jiahao":
			Pals.jiahao(w, v)
		"day":
			Pals.shown(w, v)
		"call":
			InfoClub.call_out(w, v)
		_:
			Items.choice(w, k, v)


static func _check_plan(w: World) -> void:
	var known: Array = w.flags.get("home_ids", [])
	for id: String in w.mates:
		if not id in known and w.home(id):
			known.append(id)
			w.flags.home_ids = known
			w.note("found_" + id)
			w.say(id, id + "_late", 0.5)
	Days.check(w)


static func plans(w: World) -> Array:
	return Days.plans(w)


static func _finish(w: World, how: String) -> void:
	if w.is_set("goal_done"):
		return
	w.flags.goal_done = true
	w.flags.ending = how
	w.note("done", {"how": how})
	w.cue("panel", w.player.pos, {"name": "recap", "delay": 0.0 if how == "end" else 2.6})


# --------------------------------------------------------------------------
# Small talk and the one-line objective
# --------------------------------------------------------------------------
static func talk(w: World, id: String) -> void:
	var base := id + "_talk"
	if w.phase == "day" and Pals.afternoon(w, id):
		return
	if w.phase == "dawn":
		base = id + "_dawn"
	elif w.phase == "night":
		base = id + "_seat"
	var i: int = w.flags.get("n_" + base, 0)
	w.flags["n_" + base] = i + 1
	var key := base + str(i % maxi(1, Lines.count(base)))
	if id == "man" and w.phase == "dawn" and w.is_set("ate") and not w.is_set("has_key"):
		w.flags.has_key = true           # she came back after breakfast, or it was not hers
		w.note("got_key_man")
		key = "man_key"
	if quiet(w):
		w.talk(key)
	else:
		w.say(id, key)


static func goal(w: World) -> String:
	## Key into Lines.GOAL; empty when nothing presses.
	match w.phase:
		"eve":
			return Eve.goal(w)
		"day":
			if Sports.goal(w) != "":
				return Sports.goal(w)
			if not w.is_set("tested"):
				return "test" if w.speaker().socket != "" else "place"
			if w.is_set("strange"):
				return "look_gate"
			return "closing" if w.is_set("closing") or w.flags.has("closing_at") else "tasks"
		"siren":
			return "panic"
		"night":
			for m: Mate in w.mates.values():
				if m.mode == "down":
					return "help_" + m.id
			var away := missing(w) > 0
			if w.campus.in_zone(w.player.pos, "base"):
				if w.day > 1:
					if w.is_set("wave_on"):
						return "wave"
					return "hold_later" if int(w.flags.get("wave_n", 0)) < Days.waves(w).size() else "hold_done"
				return "hold_missing" if away else "hold"
			if w.day > 1:
				return "go_base" if w.is_set("wave_on") or int(w.flags.get("wave_n", 0)) < Days.waves(w).size() else "go_sleep"
			return "rescue" if away else "go_base"
		"dawn":
			if not w.is_set("rolled"):
				return "" if w.is_set("rolling") else "roll"
			for m: Mate in w.mates.values():          # one went along and fell: nothing on the board is as urgent
				if m.mode == "down":
					return "help_" + m.id
			if not w.is_set("ate"):
				return "eat"
			if w.is_set("once_dusk"):
				return "dusk"
			var plan: String = w.flags.get("plan", "")
			if InfoClub.done(w) and w.is_set("net_tell") and InfoClub.within(w, w.player.pos):
				return "net_tell"
			if plan == "":
				return "plan" if not w.is_set("planned") else "free"
			if plan == "net" and InfoClub.state(w) == "run":
				return "net_run"
			if plan == "pals" and Pals.at_home(w, "huang") != Pals.at_home(w, "qian"):
				return "pals_qian" if Pals.at_home(w, "huang") else "pals_huang"
			return plan if plan in ["supplies", "gear", "lab", "net", "pals", "door", "rest"] else (Finds.goal(w, plan) if plan in Finds.LINES else "find_" + plan)
	return ""
