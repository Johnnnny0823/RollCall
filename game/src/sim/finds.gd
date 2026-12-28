class_name Finds
extends RefCounted
## What there is to fetch in the new campus and what there is to find out: the pole of the lifeguards, sweet potatoes,
## the pharmacy, and the cold room with its book, in which somebody was two days early.

const LINES := ["pharm", "sci", "bell"]      ## what the board says about it, one after the other
const YAMS := ["yam_a", "yam_b", "yam_c"]
const COLD := 12.0           ## seconds of a battery that the lock of the cold room takes
const SPARE := Vector2(336.6, 139.4)         ## the projection room, on the second storey
const BEEP := 2.4            ## while its door stands open
const L_BEEP := 9.0
const SEEN := {"cold_log": "clue_cold", "duty_torn": "clue_duty"}
const ROOM := {"prof_phone": "prof_room"}
const SHELVES := ["med1", "med2", "med3"]


static func step(w: World) -> void:
	if w.tick_n % 30 != 0:
		return
	_beep(w)
	if w.day >= 2 and not w.is_set("proj_battery"):          # a projection room has a spare one, or the film stops
		w.flags.proj_battery = true
		Items.spawn(w, "battery", w.campus.open_near(SPARE * 16.0), 1, "battery_proj").charge = 18.0
	if w.is_set("clue_cold") and w.is_set("clue_duty"):
		_truth(w)


static func reach(w: World, out: Array[Dictionary]) -> void:
	if not Items.open(w) or w.player.grab != "":
		return
	for k: String in YAMS:
		if not w.is_set("dug_" + k):
			Reach._spot(w, out, k, k, "yam", "yam", k, 2.0, 24.0)
	if not w.is_set("pharm_key") and (w.doors.h_pharm as Door).latched:
		Reach._spot(w, out, "exam_desk", "exam_desk", "pharm_key", "net_key", "", 2.0, 33.0)          # from either side of the desk
	for k: String in SEEN:
		if not w.is_set(SEEN[k]):
			Reach._spot(w, out, k, k, "clue_east", k, k, -2.0, 28.0)
	if w.is_set("sci_truth") and not w.is_set("prof_room"):          # before that it is a telephone like any other
		Reach._spot(w, out, "prof_phone", "prof_phone", "clue_east", "prof_phone", "prof_phone", -2.0, 30.0)


static func door(w: World, d: Door) -> Array:
	## What E does at a locked door of the new campus: [verb, words]; empty when it is a lock like any other.
	if d.id == "h_pharm" and w.is_set("pharm_key"):
		return ["unlock", "unlock"]
	if d.id == "s_office" and w.is_set("clue_cold"):          # its key hung beside the book
		return ["unlock", "unlock"]
	if d._latch == "card":
		return ["card", "card" if _battery(w) != null else "card_dead"]
	return []


static func use(w: World, verb: String, arg: Variant) -> void:
	var p := w.player
	match verb:
		"yam":
			Act.start_work(w, "yam", 2.6, arg)
		"pharm_key":
			w.flags.pharm_key = true
			w.note("pharm_key")
			w.cue("rummage", w.anchor("exam_desk"))
			w.mutter(p, "pharm_key")
		"card":
			if _battery(w) == null:
				w.flags.tried_s_cold = true
				w.cue("locked", (w.doors.s_cold as Door)._mid)
				w.say("player", "card_dead")
			else:
				Act.start_work(w, "card", 1.6)
		"clue_east":
			if not Story.quiet(w):
				w.mutter(p, "breath1")
				return
			var flag: String = SEEN.get(arg, ROOM.get(arg, ""))
			w.flags[flag] = true
			w.note(flag)
			Items.gain(w, 8, "clue")
			w.talk(arg)


static func finish(w: World, kind: String, on: String) -> void:
	match kind:
		"yam":
			w.flags["dug_" + on] = true
			w.cue("rummage", w.anchor(on))
			for i in 2:
				Items.give(w, "yam", 1)
			if not w.noted("dug_yams"):
				w.note("dug_yams")
		"card":
			var b := _battery(w)
			var d: Door = w.doors.s_cold
			if b == null or not d.latched:
				return
			b.charge = maxf(0.0, b.charge - COLD)
			d.latched = false
			w._dirty = true
			w.flags.cold_on = true
			w.note("cold_open")
			w.cue("unlock", d._mid, {"id": d.id})
			Gear.swing(w, d, true, true, "player")
			w.mutter(w.player, "cold_beeps")


static func _battery(w: World) -> Thing:
	## The weakest of those in the bag that will still do it.
	var best: Thing = null
	for id: String in w.player.bag:
		var th: Thing = w.things[id]
		if th.kind == "battery" and th.charge >= COLD and (best == null or th.charge < best.charge):
			best = th
	return best


static func _beep(w: World) -> void:
	## Food and vaccines get warm: whoever leaves it open is told so, and so is everybody else in the building.
	var d: Door = w.doors.s_cold
	if not w.is_set("cold_on") or not (d.open or d.broken):
		w.flags.erase("cold_t")
		return
	var t := float(w.flags.get("cold_t", 0.0)) + 0.5
	if t < BEEP:
		w.flags.cold_t = t
		return
	w.flags.cold_t = t - BEEP
	w.cue("cold_beep", d._mid)
	w.noise(d._mid, L_BEEP, "beep", "cold")


static func _truth(w: World) -> void:
	## Two torn halves of one story. What Brown Bear read the same night makes a third.
	var bear := w.is_set("net_file")
	if w.is_set("sci_bear") or (w.is_set("sci_truth") and not bear) or not Story.quiet(w) or w.player.busy != "" or w.is_set("resting") or w.flags.has("cut"):
		return
	if w.is_set("sci_truth"):
		w.flags.sci_bear = true
		w.note("sci_bear")
		w.talk("sci_bear")
		return
	w.flags.sci_truth = true
	w.note("sci_truth")
	Items.gain(w, 20, "clue")
	w.talk("sci_truth")


# --------------------------------------------------------------------------
# The blackboard
# --------------------------------------------------------------------------
static func finished(w: World, k: String) -> bool:
	match k:
		"pharm":             # an open door heals nobody
			return SHELVES.any(func(id: String) -> bool: return w.is_set("searched_" + id))
		"sci":
			return w.is_set("clue_cold") and w.is_set("clue_duty")
		"bell":
			return East.rung(w)
	return false


static func line(w: World) -> Array:
	## The new campus gets one line: the first thing that has not been done there.
	var p := Lines.PLAN
	for k: String in LINES:
		if not finished(w, k) or k == LINES.back():
			var over := finished(w, k)
			var note := "_done" if over else ("_half" if goal(w, k) != k else "_note")
			return ["plan:" + k, p[k], p[k + note], not over, place(w, k)]
	return []


static func goal(w: World, k: String) -> String:
	## The one-line objective changes with what has been done on the way.
	match k:
		"pharm":
			return "pharm_in" if w.is_set("pharm_key") or not (w.doors.h_pharm as Door).latched else k
		"sci":
			return "sci_duty" if w.is_set("clue_cold") and not w.is_set("clue_duty") else k
	return k


static func place(w: World, k: String) -> String:
	return {"pharm": "h_exam", "pharm_in": "h_pharm", "sci": "s_cold", "sci_duty": "s_office", "bell": "bell_way"}[goal(w, k)]
