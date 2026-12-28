class_name Days
extends RefCounted
## Everything after the first night: the long day, dusk, the later nights with groups that come for
## the classroom, and the people one can still find on the campus.

const DUSK := 1040.0         ## 17:20
const DARK := 1080.0         ## 18:00
const PACE := 1.15           ## minutes per second once the roll has been called
const DOZE := 4.0            ## the afternoon is that much shorter for somebody on the bedroll
const FAR_HOME := 920.0     ## 15:20, said to somebody in the new campus
const FAR_RUN := 975.0      ## 16:15
const LAST := 3              ## the morning on which the story takes stock
## Forgotten overnight, because every day asks for them again.
const DAILY := ["rolled", "rolling", "roll_i", "roll_t", "roll_who", "ate", "breakfast_from", "plan", "horn_used", "horn", "horn_t", "meal_ready", "meal_done",
	"cold_done", "cooking", "cook_t", "shared_meal", "wave_n", "wave_t", "rest_t", "quiet_t", "once_dusk", "once_storm", "once_rain_up", "once_base_first", "once_wave_soon", "once_far_home", "once_far_run",
	"read_cen", "read_you", "read_man", "scene_t", "way", "net_call", "net_call_t", "net_call_at"]


static func morning(w: World) -> void:
	## Called by Story.sleep() after everybody has been put where the night left them.
	w.day += 1
	w.player.limber = 0.0
	w.player.stamina_max = minf(w.player.stamina_max, w.player.air_max())
	w.player.stamina = minf(w.player.stamina, w.player.stamina_max)
	for k: String in DAILY:
		w.flags.erase(k)
	for i in range(w.crowd.size() - 1, -1, -1):        # whoever was bitten has made up their mind by now
		var q := w.crowd[i]
		if q.mode in ["hit", "down"]:
			Visitors._settled(w, q)
		if q.gone or not q.role in ["zhe", "stu_a", "stu_c"] and not Clubs.keeps(q) and not InfoClub.keeps(q) and not Pals.keeps(q):
			w.crowd.remove_at(i)
	if w.day == 2:               # whatever happened in 102, this one ran and did not look back
		Cuts.cast(w, "stu_a", "stu_a", w.anchor("shower_in"))
		Cuts.cast(w, "stu_c", "stu_c", w.anchor("kit_hide"))
	for id: String in ["stu_a", "stu_c"]:
		var stu := w.passer(id)
		if stu != null:
			stu.anim = "cower"
	var zhe := w.passer("zhe")
	if zhe != null:
		zhe.anim = "work"
	Friends.morning(w)
	Clubs.morning(w)
	Pals.morning(w)
	Setup.overnight(w)
	Kinds.roam(w)
	InfoClub.morning(w)
	Baby.morning(w)
	w.fires.clear()
	w.flags.erase("alarms")
	w.player.spraying = false
	if w.day == 3 and not w.home_mates().is_empty():          # somebody went out before it got light
		for q in w.lying:
			if Visitors.in_quad(q.pos):
				q.covered = true
				w.note("covered")
	w.sick = w.sick.filter(func(s: Sick) -> bool: return s.group != "leaving" or s.tgt != "" or w.shows(s))
	for s in w.sick:
		if s.group in ["wave", "leaving"]:
			s.group = "lane"
	w.cue("day_start", w.player.pos, {"day": w.day})


# --------------------------------------------------------------------------
# Day
# --------------------------------------------------------------------------
static func step(w: World) -> void:
	## Phase "dawn" lasts from the roll call until it is dark.
	if not w.is_set("rolled"):
		w.clock = minf(w.clock + Tune.DT / 9.0, 480.0)
		return
	Friends.step(w)
	Clubs.dawn_step(w)
	InfoClub.step(w)
	w.clock += Tune.DT * PACE * (DOZE if w.is_set("resting") else 1.0)
	w.rain = 0.0
	if w.phase_t > 3.0 and w.tick_n % 60 == 0 and not w.is_set("worn_%d" % w.day):
		w.flags["worn_%d" % w.day] = true
		for id: String in ["base_e", "base_s"]:
			var d: Door = w.doors[id]
			if d.hp < 0.85 * float(w.campus.doors.filter(func(q: Dictionary) -> bool: return q.id == id)[0].hp) or d.broken:
				w.say("player", "door_worn", 5.0)
				break
	if w.is_set("resting"):
		var why := can_wait(w)
		if why != "":
			Story.stop_rest(w, why)
	if w.clock < DARK and w.tick_n % 30 == 0 and East.here(w, w.player.pos) and not w.is_set("resting"):
		if w.clock >= FAR_HOME and Story._once(w, "far_home"):          # two minutes on foot: at twenty past five it is too late to be told
			w.say("player", "far_home")
		elif w.clock >= FAR_RUN and Story._once(w, "far_run"):
			w.say("player", "far_run")
	if w.clock >= DUSK and Story._once(w, "dusk"):
		if w.is_set("resting"):
			Story.stop_rest(w, "dusk")
		w.cue("dusk", w.player.pos)
		w.cue("save", w.player.pos, {"slot": "crisis"})
		for id: String in Story.friends(w):
			if w.home(id):
				w.say(id, id + "_dusk", 0.8)
				break
	if w.clock >= DARK:
		nightfall(w)
	elif w.is_set("resting") and w.clock < DUSK - 60.0:
		scenes(w)


static func can_wait(w: World) -> String:
	## Sitting out the day in the classroom.
	if not Story.sealed(w):
		return "door"
	for s in w.sick:
		if s.delay > 0.0:
			continue
		if w.campus.in_zone(s.pos, "base"):
			return "inside"
		if s.mode in ["chase", "bang"] and s.pos.distance_to(w.player.pos) < 240.0:
			return "danger"
	return ""


static func nightfall(w: World) -> void:
	w.flags.erase("resting")
	w.flags.erase("look")
	w.phase = "night"
	w.phase_t = 0.0
	w.clock = DARK
	Clubs.dark(w)
	Pals.dark(w)
	w.flags.wave_n = 0
	w.doors.e201.latched = not (w.doors.e201 as Door).broken
	w._dirty = true
	if w.is_set("seen_t102") and w.passer("zhe") != null:
		w.flags.lit_ee2 = w.flags.get("zhe", "") != "dark"
	for s in w.sick:
		s.spent = 0.0
	w.cue("nightfall", w.player.pos, {"day": w.day})
	w.note("night_%d" % w.day, {"home": w.home_mates().size()})


# --------------------------------------------------------------------------
# Later nights
# --------------------------------------------------------------------------
static func waves(w: World) -> Array:
	## [seconds after dark, how many]. They come for the voices, so fewer people in the classroom
	## bring fewer of them, and a lamp left burning elsewhere draws part of them away.
	var more := mini(w.day - 2, 4) - maxi(0, 2 - w.home_mates().size())
	var out := [[40.0, 14 + 3 * more], [130.0, 20 + 3 * more]]
	if w.day > 2:
		out.append([215.0, 24 + 3 * more])
	if w.is_set("lit_ee2"):
		out[1][1] = maxi(8, int(out[1][1]) - 9)
	if Pals.at_home(w, "qian"):
		for row: Array in out:
			row[1] = maxi(8, int(row[1]) - Pals.DRAWN)
	return out


static func step_night(w: World) -> void:
	var t := w.phase_t
	w.clock = DARK + t / Tune.MINUTE
	InfoClub.step(w)
	w.rain = clampf(0.4 * smoothstep(150.0, 330.0, t), 0.0, 0.4)
	var list := waves(w)
	var n: int = w.flags.get("wave_n", 0)
	if n < list.size() and t > float(list[n][0]) - 9.0 and int(w.flags.get("warned", -1)) != n:
		w.flags.warned = n
		for id: String in Story.friends(w):
			if w.home(id):
				w.say(id, id + "_wave")
				break
	if n < list.size() and t > float(list[n][0]):
		_send(w, n, int(list[n][1]))
		w.flags.wave_n = n + 1
		w.flags.wave_t = t
		w.flags.wave_on = true
		Pals.drum(w)
		w.cue("wave", (w.doors.gate as Door)._mid, {"n": n + 1, "of": list.size()})
		_peek(w, n, list.size())
	if w.is_set("wave_on") and w.tick_n % 30 == 0:
		_wave_over(w, t - float(w.flags.get("wave_t", 0.0)), n)
	if w.tick_n % 30 == 0:
		_home_they_go(w)
	if w.tick_n % 60 == 0 and w.is_set("base_lamp"):       # light under the door keeps them interested
		for s in w.sick:
			if s.group == "wave" and s.mode == "bang":
				s.heat = maxf(s.heat, 5.0)
	if w.is_set("resting"):
		var why := Story.can_sleep(w)
		if why != "":
			Story.stop_rest(w, why)
		elif Story._add(w, "rest_t", Tune.DT) > 105.0 and t > 200.0:
			w.flags.erase("resting")
			Story.sleep(w)


## Of each pack this many stay on the grounds afterwards. The others go back out into the street.
const STAY := 6


static func _peek(w: World, n: int, of: int) -> void:
	## The first and the last pack of a night are seen coming through the gate, if the player is waiting for them.
	var p := w.player
	if (n > 0 and n < of - 1) or not w.campus.in_zone(p.pos, "base") or not Story.sealed(w) or p.busy != "" or p.grab != "" or p.brace != "" or w.flags.has("cut") or w.flags.has("lock") or w.flags.has("look") or Cuts.pressed(w):
		return
	Cuts.start(w, "pack")


static func _home_they_go(w: World) -> void:
	## Out through the gate and up the street, until the dark has them again.
	for i in range(w.sick.size() - 1, -1, -1):
		var s := w.sick[i]
		if s.group == "leaving" and s.tgt == "" and s.pos.x > 82.0 * 16.0 and s.pos.y < 6.0 * 16.0 and s.pos.distance_to(w.player.pos) > 420.0 and s.pos.distance_to(Visitors.eye(w)) > 420.0:
			w.sick.remove_at(i)
		elif s.group == "leaving" and s.tgt == "" and s.mode in ["idle", "drift", "bang"]:       # held up on the way: go on
			s.home = Setup.town(w, s.n)
			s.door = ""
			s.enter("shelter")
			s.drop_path()


static func _send(w: World, n: int, many: int) -> void:
	## Through the old school gate, like everybody before them, and straight for the voices.
	var lead := Kinds.wave(w.day, n)
	many -= lead.count("breaker")
	var spread: Array[int] = [0, 0]
	for i in many:
		var s := Setup._sick(w, "wave", Setup.town(w, i))
		s.calm_post = "base_e" if i % 3 != 2 else "base_s"
		var side := 0 if s.calm_post == "base_e" else 1
		var back := 20.0 + 13.0 * float(int(spread[side]) / 3)       # three at the door, the others press from behind
		spread[side] += 1
		s.home = (w.doors[s.calm_post] as Door)._mid + (Vector2(back, 0) if side == 0 else Vector2(0, back)) + Setup._jit(w, 11.0)
		s.delay = 0.1 + 0.42 * (i / 6) + w.rng.randf_range(0.0, 0.3)       # one pack, not one after the other
		s.wait = 0.0
		s.extra = i >= STAY
		s.via = Vector2(w.rng.randf_range(57.0, 75.0), w.rng.randf_range(16.6, 20.4)) * 16.0
		if i < lead.size():
			Kinds.make(s, lead[i])
			if s.kind == "runner" and w.day == 2 and not w.is_set("met_seven"):       # they have not crossed paths yet: tonight they will
				var other := Sports.seven(w)
				if other != null and not w.shows(other):
					other.role = ""
					s.role = "seven"
			if s.kind == "breaker":
				s.delay += 6.0


static func arrive(w: World, s: Sick) -> void:
	## At the classroom door. For a while it means it.
	var d: Door = w.doors[s.calm_post]
	s.goal = d._mid
	s.heat = 16.0 + 5.0 * w.day - 5.0 * maxi(0, 2 - w.home_mates().size())      # a quiet room is given up sooner
	s.mem = 20.0
	s.door = d.id
	s.tgt = ""
	s.beat = w.rng.randf_range(0.1, 0.9)
	s.enter("bang" if d.blocks() else "seek")
	s.drop_path()


static func _wave_over(w: World, since: float, n: int) -> void:
	var left := 0
	for s in w.sick:
		if s.group != "wave":
			continue
		if since > 52.0 and s.delay <= 0.0 and s.tgt == "" and s.heat <= 4.0 and s.mode in ["bang", "idle", "drift", "search"]:
			s.group = "lane"          # nothing answered; they drift off into the grounds
			s.calm_post = ""
			s.door = ""
			if s.extra and s.kind == "":
				s.group = "leaving"
				s.home = Setup.town(w, s.n)
				s.enter("shelter")
				s.drop_path()
				continue
			var post: Array = Story.DAYLIGHT[w.rng.randi() % Story.DAYLIGHT.size()]
			s.home = Vector2(post[0], post[1]) * 16.0
			s.enter("shelter")
			s.drop_path()
			continue
		left += 1
	if left == 0 and since > 12.0:
		w.flags.wave_on = false
		w.cue("wave_over", w.player.pos, {"n": n})
		for id: String in Story.friends(w):
			if w.home(id):
				w.say(id, id + "_over", 0.6)
				break


# --------------------------------------------------------------------------
# When the picture goes somewhere else
# --------------------------------------------------------------------------
static func scenes(w: World) -> void:
	## Only when the doors are shut, nothing is after anybody and the player is doing nothing else.
	if w.flags.has("cut") or w.tick_n % 10 != 0 or not Items.open(w):
		return
	var next := ""
	if w.day == 1 and not w.is_set("seen_t102"):
		next = "t102"
	elif w.day == 1 and not w.is_set("seen_showers") and w.is_set("resting"):
		next = "showers"
	elif w.day == 2 and not w.is_set("seen_canteen") and w.passer("stu_c") != null and (w.phase == "dawn" or w.phase_t < 12.0):
		next = "canteen"
	elif w.day == 2 and w.phase == "night" and not w.is_set("seen_lab_lit") and not w.is_set("seen_lab_dark") and int(w.flags.get("wave_n", 0)) >= 1 and not w.is_set("wave_on") and w.passer("zhe") != null:
		next = "lab_dark" if w.flags.get("zhe", "") == "dark" else "lab_lit"
	var p := w.player
	var still := next != "" and w.campus.in_zone(p.pos, "base") and Story.sealed(w) and p.busy == "" and p.grab == "" and p.brace == "" and not w.flags.has("lock") and not w.flags.has("look") and not _talking(w) and not Cuts.pressed(w)
	if not still:
		w.flags.scene_t = 0.0
		return
	if Story._add(w, "scene_t", Tune.DT * 10.0) > (3.0 if next == "showers" else 5.0):
		w.flags.scene_t = 0.0
		Cuts.start(w, next)


static func _talking(w: World) -> bool:
	return w.pending.any(func(q: Array) -> bool: return float(q[0]) < w.time + 2.0)


# --------------------------------------------------------------------------
# The blackboard
# --------------------------------------------------------------------------
static func plans(w: World) -> Array:
	## [pick, title, note, still open, place] for every line on the board.
	var p := Lines.PLAN
	var out := []
	for id: String in Story.friends(w):
		var m: Mate = w.mates[id]
		if not w.home(id) and not m.known_dead:
			out.append(["plan:" + id, p.find.replace("{0}", Lines.NAMES[id]), p.find_note.replace("{0}", w.campus.zone_name(m.last_place)), true, m.last_place])
	var crate: Thing = w.things.get("crate")
	var spot := "coop"
	if crate != null:
		spot = w.campus.zone_id(w.cart().pos if crate.at == "cart" else (w.player.pos if crate.at == "hand" else crate.pos))
	var fetched := crate != null and spot == "base"
	var told: String = p.supplies_note if spot == "coop" else p.supplies_out.replace("{0}", w.campus.zone_name(spot))
	out.append(["plan:supplies", p.supplies, p.supplies_done if fetched else told, not fetched, spot])
	out.append(["plan:gear", p.gear, p.gear_done if _geared(w) else p.gear_note, not _geared(w), "lockers"])
	if w.is_set("zhe_gone"):
		out.append(["plan:lab", p.lab, p.lab_gone, not w.is_set("lab_seen_after"), "e201"])
	else:
		out.append(["plan:lab", p.lab, p.lab_done if w.is_set("met_zhe") else p.lab_note, not w.is_set("met_zhe"), "e201"])
	if InfoClub.state(w) != "" or w.is_set("net_radio") or w.is_set("net_heard"):
		out.append(["plan:net", p.net, p.net_done if InfoClub.done(w) else p.net_note, not InfoClub.done(w), "e202"])
	if w.noted("pals_where") and out.size() < 7:
		var both := Pals.at_home(w, "huang") and Pals.at_home(w, "qian")
		out.append(["plan:pals", p.pals, p.pals_done if both else (p.pals_qian if Pals.at_home(w, "huang") else (p.pals_huang if Pals.at_home(w, "qian") else p.pals_note)), not both, "t301" if Pals.at_home(w, "huang") else "fitness"])
	if w.day >= 2 and out.size() < 8:
		out.append(Finds.line(w))
	out.append(["plan:door", p.door, p.door_done if _boarded(w) else p.door_note, not _boarded(w), "base"])
	if w.day >= LAST and not w.is_set("goal_done"):
		out.append(["plan:end", p.end, p.end_note, true, "base"])
	else:
		out.append(["plan:rest", p.rest, p.rest_note, true, "base"])
	return out


static func _geared(w: World) -> bool:
	if w.is_set("made_pad"):
		return true
	for th: Thing in w.things.values():
		if th.kind == "pad":
			return true
	return false


static func _boarded(w: World) -> bool:
	for id: String in ["base_e", "base_s"]:
		var d: Door = w.doors[id]
		if d.broken or (d.plank <= 0.0 and not Reach.wedge_on(w, id)):
			return false
	return true


static func check(w: World) -> void:
	## Has the thing on the board been done?
	if w.is_set("zhe_gone") and not w.is_set("lab_seen_after") and w.campus.in_zone(w.player.pos, "e201"):
		w.flags.lab_seen_after = true
		w.note("lab_after")
	var plan: String = w.flags.get("plan", "")
	if plan in ["", "rest"]:
		return
	if plan in w.mates and w.home(plan):
		done(w, "find_" + plan)
		return
	if plan in Finds.LINES:
		if Finds.finished(w, plan):
			done(w, plan)
		return
	for row: Array in plans(w):
		if row[0] == "plan:" + plan:
			if not row[3]:
				done(w, plan)
			return
	if plan in w.mates and (w.mates[plan] as Mate).known_dead:
		done(w, "lost_" + plan)


static func done(w: World, what: String) -> void:
	w.flags.plan = ""
	w.note("plan_%s_%d" % [what, w.day], {"what": what})
	w.cue("plan_done", w.player.pos, {"what": what})
	Items.gain(w, 12, "plan")


# --------------------------------------------------------------------------
# People out there
# --------------------------------------------------------------------------
static func meet(w: World, id: String) -> void:
	## E on somebody with a name.
	if not Story.quiet(w):       # nobody chats with one of them in the room
		w.mutter(w.passer(id), "breath1")
		return
	match id:
		"guard":
			w.talk("guard_day")
		"zhe":
			w.talk("zhe_day")
		"stu_a", "stu_b", "stu_c":
			if w.phase == "day":
				w.talk("stu_day")
			elif w.day == 1 and not w.is_set("seen_t102"):      # still waiting in 102
				w.talk("stu_night")
			elif id == "stu_c":
				if w.is_set("stu_c_told"):
					w.talk("can_again")
				elif not w.is_set("met_stu_c"):
					w.flags.met_stu_c = true
					w.note("met_stu_c")
					w.talk("can_found")
				else:
					w.talk("can_back")
			elif w.is_set("stu_fed"):
				w.talk("stu_again")
			elif not w.is_set("met_stu"):
				w.flags.met_stu = true
				w.note("met_stu")
				w.talk("stu_found")
			else:
				w.talk("stu_back")


static func at_lab(w: World) -> void:
	## Knocking on the door of the laboratory.
	var zhe := w.passer("zhe")
	if zhe == null or w.phase == "siren":
		return
	if w.phase == "night":
		w.say("zhe", "zhe_away", 0.6)
		return
	if not w.is_set("met_zhe"):
		w.flags.met_zhe = true
		w.note("met_zhe")
		w.talk("zhe_first")
	elif w.is_set("zhe_safe"):
		w.talk("zhe_safe")
	elif w.flags.get("zhe", "") == "":
		w.talk("zhe_ask")
	else:
		w.talk("zhe_again")


static func picked(w: World, k: String, v: String) -> void:
	match k:
		"zhe":
			if not w.is_set("met_zhe") or w.flags.get("zhe", "") != "":
				return
			if v == "dark":
				w.flags.zhe = "dark"
				w.note("zhe_dark")
				var b := Items.spawn(w, "battery", w.anchor("e201_out"), 1, "battery_zhe")
				b.charge = 16.0
				w.talk("zhe_dark")
			elif v == "light":
				w.flags.zhe = "light"
				w.note("zhe_light")
				w.talk("zhe_light")
		"can":
			if v != "bus" or w.is_set("stu_c_told"):
				return
			w.flags.stu_c_told = true
			w.note("bus_story")
			Items.give(w, "bread", 2)
			Items.give(w, "plate", 1)
			w.talk("can_bus")
		"stu":
			if v != "bread" or w.is_set("stu_fed"):
				return
			if Items.have(w, "bread") <= 0:
				w.talk("stu_none")
				return
			Items.spend(w, "bread", 1)
			w.flags.stu_fed = true
			w.note("fed_stu")
			if w.is_set("picked_lk_sport3"):       # her locker is open already
				Items.give(w, "plate", 1)
				w.talk("stu_plate")
			else:
				w.flags.picked_lk_sport3 = true
				w.talk("stu_bread")
