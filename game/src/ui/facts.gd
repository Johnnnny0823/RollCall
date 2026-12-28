class_name UiFacts
extends RefCounted
## Turns the world into sentences for the roll book, the empty seats and the recap.
## Only states what was recorded: someone who is missing is simply not back yet.


static func entry(w: World, key: String) -> Dictionary:
	for q: Dictionary in w.log_book:
		if q.key == key:
			return q
	return {}


static func zone(w: World, id: Variant) -> String:
	return w.campus.zone_name(String(id))


static func spot(w: World, id: Variant) -> String:
	## For sheets with little room: a room with a long name goes by the name of its building.
	var name := zone(w, id)
	if name.length() <= 6:
		return name
	var r := on_plan(w, String(id))
	if r.is_empty():
		return name
	return Words.MAP_SHORT.get(place_of(w, (r.r as Rect2).get_center() * 16.0), name)


static func called(w: World, id: String) -> String:
	## The students of 102 are strangers with a look until the player has met them ("met_stu" is stu_a).
	if id.begins_with("stu_") and w != null and not w.is_set("met_" + id) and not (id == "stu_a" and w.is_set("met_stu")):
		return Words.WHO.get(id, Words.name_of(id))
	if id == "suit" and not (w != null and not w.is_set("suit_met") and (w.is_set("suit_in") or w.is_set("suit_no"))):
		return Words.WHO.suit          # he gives his name only at the door, and only to somebody who has not seen him before
	return Words.name_of(id)


static func home(w: World, m: Mate) -> bool:
	return w.home(m.id)


# --------------------------------------------------------------------------
# Where somebody is, as far as the player can know
# --------------------------------------------------------------------------
static func where(w: World, id: String) -> Dictionary:
	## {text, sure}: sure is false when this is only the last time they were seen.
	var b := Words.BOOK
	if id == "player":
		return {"text": b.you, "sure": true}
	var m: Mate = w.mates[id]
	if m.known_dead:
		return {"text": Words.fill(b.dead, zone(w, m.last_place)), "sure": false}
	if m.mode == "dead":           # nobody has seen it, so the book only says what the radio did
		return {"text": Words.fill(b.silent, Lines.clock(entry(w, "silent_" + id).get("clock", m.last_clock)), zone(w, m.last_place)), "sure": false}
	if m.mode == "down":
		return {"text": Words.fill(b.down, zone(w, m.last_place)), "sure": false}
	var near := m.pos.distance_to(w.player.pos) < 330.0
	if m.mode in ["follow", "lean", "push", "ride"] and near:
		return {"text": b[m.mode], "sure": true}
	var at_home := home(w, m)
	if w.phase == "dawn" and at_home:
		return {"text": b.home, "sure": true}
	if w.phase == "day" or w.phase == "siren":
		return {"text": Words.fill(b.day, zone(w, m.last_place)), "sure": true}
	if at_home and (m.home_night or w.campus.in_zone(w.player.pos, "base")):
		var e := entry(w, "home_" + id)
		return {"text": Words.fill(b.home_at, Lines.clock(e.clock)) if w.day == 1 and not e.is_empty() and not e.get("early", false) else b.home, "sure": true}
	if absf(w.clock - m.last_clock) < 0.3 and m.last_note != "radio":
		return {"text": Words.fill(b.wait if m.mode == "wait" else b.near, zone(w, m.last_place)), "sure": true}
	var key: String = b.radio if m.last_note == "radio" else b.last
	return {"text": Words.fill(key, zone(w, m.last_place), Lines.clock(m.last_clock)), "sure": false}


static func known(w: World, id: String) -> PackedStringArray:
	## What the note on an empty seat can honestly say.
	var out := PackedStringArray()
	var k := Words.KNOWN
	for key: String in ["dead_" + id, "silent_" + id, "evacuated", "fled_" + id, "fetched_" + id, "carried_" + id, "sent_home_" + id, id + "_hid"]:
		if key == "evacuated" and id == "cen":
			continue
		var e := entry(w, key)
		if e.is_empty() or not k.has(key):
			continue
		out.append(Words.fill(k[key], zone(w, e.get("place", ""))))
		if out.size() == 2:
			break
	if out.is_empty():
		out.append(k[id])
	if id == "man":
		var m: Mate = w.mates.man
		out.append(k.wrapped if m.ankle >= 1.0 else k.lame)
	return out


# --------------------------------------------------------------------------
# One line of the log
# --------------------------------------------------------------------------
static func line(w: World, e: Dictionary) -> String:
	var t := Words.LOG
	var key: String = e.key
	var who := key.get_slice("_", key.get_slice_count("_") - 1)
	if key.begins_with("sign_"):
		return EveLines.NOTED[key.trim_prefix("sign_")]
	match key:
		"placed":
			return t["placed_" + String(e.get("place", "none"))]
		"home_cen":
			return t.home_early if e.get("early", false) else Words.fill(t.home, Words.name_of("cen"))
		"home_you", "home_man":
			return Words.fill(t.home, Words.name_of(who))
		"chorus", "horn":
			var spot := String(e.get("place", ""))
			return Words.fill(t[key], Words.INTERCOM[spot] if key == "horn" and Words.INTERCOM.has(spot) else zone(w, spot))
		"breakfast":
			return t.breakfast_none if e.get("from", "none") == "none" else Words.fill(t.breakfast, Words.name_of(e.from))
		"plan":
			var what := String(e.get("what", ""))
			if what == "supplies":
				return t.plan_supplies
			return Words.fill(t.plan_find, Words.name_of(what)) if Lines.NAMES.has(what) else Words.fill(t.plan_on, Words.plan_name(what))
		"done":
			var how := String(e.get("how", "end"))
			if how.begins_with("lost_"):
				return Words.fill(t.done_lost, Words.name_of(how.trim_prefix("lost_")))
			if how == "days":
				return ""
			return t["done_" + how] if t.has("done_" + how) else Words.fill(t.done_find, Words.name_of(how))
		"took_battery", "battery_home":
			return Words.fill(t[key], int(ceil(float(e.get("left", 0.0)))))
		"hot_meal":
			return Words.fill(t.hot_meal, int(e.with)) if int(e.get("with", 0)) > 0 else t.hot_meal_alone
		"wrapped":
			return t.wrapped_lamp if e.get("lamp", false) else t.wrapped
		"suit_left":
			return Words.fill(t.suit_took, int(e.n)) if int(e.get("n", 0)) > 0 else t.suit_left
		"cen_hid":
			return t.cen_hid_song if e.get("song", false) else t.cen_hid
	if key.begins_with("plan_"):
		var what := String(e.get("what", ""))
		if what.begins_with("lost_"):
			return Words.fill(t.done_lost, Words.name_of(what.trim_prefix("lost_")))
		return Words.fill(t.done_on, Words.plan_name(what)) if not Lines.NAMES.has(what.trim_prefix("find_")) else ""      # finding somebody has a line already
	if who.is_valid_int():                 # one of the later days
		match key.trim_suffix("_" + who):
			"night":
				return Words.fill(t.night, Words.count(int(who)))
			"slept":
				return Words.fill(t.slept_on, Words.count(int(who)))
			"rested":
				return t.rested
			"net_call":
				return Words.fill(t.net_call, Words.MAP_SHORT.get(e.get("place", ""), ""))
			"roll":
				return Words.fill(t.roll, int(e.get("n", 1)))      # the player is counted already
	for lead: String in ["down_", "silent_", "dead_", "saved_"]:
		if key.begins_with(lead) and Lines.NAMES.has(who):
			return Words.fill(t[lead.trim_suffix("_")], Words.name_of(who), zone(w, e.get("place", "")))
	for lead: String in ["fetched_", "fled_"]:
		if key.begins_with(lead):
			var spot := zone(w, e.get("place", ""))
			return Words.fill(t.fetched, spot, Words.name_of(who)) if lead == "fetched_" else Words.fill(t.fled, Words.name_of(who), spot)
	for lead: String in ["sent_home_", "found_"]:
		if key.begins_with(lead) and Lines.NAMES.has(who):
			return Words.fill(t[lead.trim_suffix("_")], Words.name_of(who))
	return t.get(key, "")


# --------------------------------------------------------------------------
# Recap
# --------------------------------------------------------------------------
static func pairs(w: World) -> Array:
	## [what was arranged in the afternoon, what came of it at night]
	var p := Words.PAIR
	var out := []
	var place := String(entry(w, "placed").get("place", w.flags.get("place", "none")))
	var loud := entry(w, "chorus")
	var night: String = p.no_chorus
	if not loud.is_empty():
		night = p.chorus_clear if w.noted("corridor_cleared") else Words.fill(p.chorus, spot(w, loud.get("place", "")))
	out.append([p[place], night])

	var cen: Mate = w.mates.cen
	if w.is_set("did_cen"):
		out.append([p.cen, p.cen_early if entry(w, "home_cen").get("early", false) else p.cen_road])
	else:
		var now := ""
		if home(w, cen):
			now = p.cen_fetched if w.noted("fetched_cen") else (p.cen_sent if w.noted("sent_home_cen") else p.cen_self)
		elif cen.known_dead:
			now = p.cen_lost
		elif cen.mode == "dead":
			now = Words.fill(p.cen_silent, spot(w, cen.last_place))
		elif w.noted("fled_cen"):
			now = Words.fill(p.cen_fled, spot(w, entry(w, "fled_cen").get("place", "")))
		elif w.noted("cen_hid"):
			now = p.cen_hid
		else:
			now = Words.fill(p.cen_out, spot(w, cen.last_place))
		out.append([p.cen_stay, now])

	var wrap := entry(w, "wrapped")
	if w.is_set("did_power"):
		out.append([p.power, p.power_lamp if wrap.get("lamp", false) else p.power_on])
	else:
		out.append([p.no_power, p.dark_done if not wrap.is_empty() else p.dark])
	if w.is_set("did_clear"):
		out.append([p.clear, p.clear_on])
	else:
		out.append([p.no_clear, p.no_clear_on])
	return out


static func rest(w: World, most: int) -> PackedStringArray:
	## Night events nobody arranged in the afternoon.
	var p := Words.PAIR
	var out := PackedStringArray()
	if w.noted("home_man"):
		out.append(p.man_ride if w.noted("carried_man") else (p.man_self if w.noted("sent_home_man") else p.man_walk))
	for m: Mate in w.mates.values():
		if m.known_dead:
			out.append(Words.fill(p.down_lost, Words.name_of(m.id), spot(w, m.last_place)))
		elif m.mode == "dead" and m.id != "cen":
			out.append(Words.fill(p.down_silent, Words.name_of(m.id), spot(w, m.last_place)))
		elif w.noted("saved_" + m.id):
			out.append(Words.fill(p.saved, Words.name_of(m.id)))
	for key: String in ["baby_home", "baby_gone", "baby_taken"]:
		if w.noted(key):
			out.append(p[key])
			break
	if w.noted("evacuated"):
		out.append(p.evacuated)
	if w.noted("hot_meal"):
		out.append(p.hot)
	elif w.noted("cold_meal"):
		out.append(p.cold)
	if w.noted("battery_home"):
		out.append(Words.fill(p.battery, int(ceil(float(entry(w, "battery_home").get("left", 0.0))))))
	if w.noted("slept"):
		out.append(p.slept)
	return out.slice(0, most)


static func fair(w: World) -> String:
	## How many were at the festival, and how many of them the player saw get away. The rest stay unknown.
	var f: Dictionary = w.flags.get("fair", {})
	var all := int(f.get("all", 0))
	if all <= 0:                    # a save from before anybody was counted
		return ""
	var out := int(f.get("seen_out", 0))
	return (Words.fill(Words.FAIR.some, all, out) if out > 0 else Words.fill(Words.FAIR.none, all)) + (Words.FAIR.rest if out < all else "")


static func later(w: World, most: int) -> PackedStringArray:
	## What became of the second day and after, most telling first.
	var p := Words.LATER_ON
	var out := PackedStringArray()
	for m: Mate in w.mates.values():
		if m.known_dead:
			out.append(Words.fill(Words.PAIR.down_lost, Words.name_of(m.id), spot(w, m.last_place)))
		elif w.noted("found_" + m.id):
			out.append(Words.fill(p.found, Words.name_of(m.id)))
	for key: String in ["suit_left", "suit_in", "suit_no"]:
		if w.noted(key):
			out.append(p[key])
			break
	if w.noted("baby_home"):
		out.append(p.baby_home)
	if w.is_set("zhe_gone"):
		out.append(p.zhe_gone)
	elif w.is_set("zhe_safe"):
		out.append(p.zhe_safe)
	elif w.noted("met_zhe"):
		out.append(p.met_zhe)
	if InfoClub.done(w):
		out.append(p.net_done)
	var came := PackedStringArray()
	var alone := PackedStringArray()          # nobody fetched them, they were simply there at dusk
	for id: String in Pals.COME:
		if Pals.at_home(w, id):
			(came if Pals.fetched(w, id) else alone).append(Words.name_of(id))
	if not came.is_empty():
		out.append(Words.fill(p.pals, "、".join(came)))
	if not alone.is_empty():
		out.append(Words.fill(p.came, "、".join(alone)))
	if w.noted("fed_stu") or w.noted("met_stu"):
		out.append(p.fed_stu if w.noted("fed_stu") else p.met_stu)
	if w.noted("bus_story") or w.noted("met_stu_c"):
		out.append(p.bus_story if w.noted("bus_story") else p.met_stu_c)
	if w.log_book.any(func(e: Dictionary) -> bool: return String(e.key).begins_with("plan_supplies")):
		out.append(p.supplies)
	for key: String in ["covered", "made_pad", "boarded", "slept_2"]:
		if w.noted(key):
			out.append(p[key])
	if out.is_empty():
		out.append(p.none)
	return out.slice(0, most)


# --------------------------------------------------------------------------
# Doors that would not open
# --------------------------------------------------------------------------
static var _tried := {}          ## door ids since this world was loaded; the world keeps "tried_<id>" if it wants to


static func fresh() -> void:
	_tried.clear()


static func tried(w: World, e: Dictionary) -> void:
	var id := String(e.get("id", "")).trim_prefix("door:")
	if not w.doors.has(id):
		id = ""
		for k: String in w.doors:
			if (w.doors[k] as Door)._mid.distance_squared_to(e.pos) < 4.0:
				id = k
				break
	if id != "":
		_tried[id] = true


static func shut_doors(w: World) -> Array:
	## Ids of the doors the player knows to be locked: tried, and still shut.
	return w.doors.keys().filter(func(id: String) -> bool:
		var d: Door = w.doors[id]
		return (_tried.has(id) or w.is_set("tried_" + id)) and d.latched and not d.broken and not d.open)


# --------------------------------------------------------------------------
# Places on the campus
# --------------------------------------------------------------------------
static func patch(w: World, id: String) -> Rect2:
	## The largest patch of a zone in tiles; door steps share its id and are smaller.
	var best := Rect2()
	for z: Dictionary in w.campus.zones:
		if z.id == id and float(z.w) * float(z.h) > best.get_area():
			best = Rect2(z.x, z.y, z.w, z.h)
	return best


static func on_plan(w: World, id: String) -> Dictionary:
	## {r, level}: a zone as it lies on the plan of the whole campus, in tiles.
	var r := patch(w, id)
	if not r.has_area():
		return {}
	var q: Dictionary = w.campus.regions[w.campus.region_of(r.get_center() * 16.0)]
	return {"r": Rect2(r.position + Vector2(q.over[0] - q.x, q.over[1] - q.y) * (0.0 if int(q.level) == 1 else 1.0), r.size), "level": int(q.level)}


static func level_of(w: World, p: Vector2) -> int:
	return int(w.campus.regions[w.campus.region_of(p)].level)


static func place_of(w: World, p: Vector2) -> String:
	## The building or ground (campus.data.places) somebody stands in, or the nearest one.
	var at := w.campus.under(p) / 16.0
	var best := ""
	var small := INF
	var close := INF
	for q: Dictionary in w.campus.data.places:
		var r := Rect2(q.x, q.y, q.w, q.h)
		var far := at.distance_to(at.clamp(r.position, r.end))
		if far < close - 0.01 or (far <= close + 0.01 and r.get_area() < small):
			close = far
			small = r.get_area()
			best = q.id
	return best


static func goal_zone(w: World) -> String:
	## Where the one-line objective asks one to go, as far as the player knows; "" for nowhere.
	var g := Story.goal(w)
	match g:
		"eve_book":
			return "db_copy"
		"eve_bed":
			return "d306"
		"eve_out":                       # the page changes once they are out of the house
			return "dorm_yard" if w.campus.indoor(w.player.pos) else "avenue"
		"place", "test":
			return w.campus.zone_id(w.speaker().pos) if g == "test" else "stage"
		"tasks":
			return "stage"
		"look_gate":
			return w.campus.zone_id(w.anchor("gate_in")) if w.campus.anchors.has("gate_in") else ""
		"rescue", "hold_missing":
			for id: String in ["you", "man", "cen", "yang"]:
				if w.mates.has(id) and not w.home(id) and not (w.mates[id] as Mate).known_dead:
					return (w.mates[id] as Mate).last_place
		"go_base", "hold", "hold_later", "hold_done", "go_sleep", "wave", "roll", "eat", "plan", "free", "rest", "dusk", "door":
			return "base"
		"pharm", "pharm_in", "sci", "sci_duty", "bell":
			return Finds.place(w, g.get_slice("_", 0))
		"net_run", "net_tell":
			return "e202"
		"race_wait", "race_run":
			return "stadium"
		"pals_huang", "pals_qian":
			return "fitness" if g == "pals_huang" else "t301"
		"supplies", "gear", "lab", "net", "pals":
			for row: Array in Story.plans(w):
				if row[0] == "plan:" + g:
					return row[4]
	if g.begins_with("help_") or g.begins_with("find_"):
		var id := g.get_slice("_", 1)
		if w.mates.has(id):
			return (w.mates[id] as Mate).last_place
	return ""
