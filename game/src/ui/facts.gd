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
		return {"text": Words.fill(b.home_at, Lines.clock(e.clock)) if not e.is_empty() and not e.get("early", false) else b.home, "sure": true}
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
			return t.plan_supplies if e.get("what", "") == "supplies" else Words.fill(t.plan_find, Words.name_of(e.get("what", "")))
		"done":
			var how := String(e.get("how", "end"))
			if how.begins_with("lost_"):
				return Words.fill(t.done_lost, Words.name_of(how.trim_prefix("lost_")))
			return t["done_" + how] if t.has("done_" + how) else Words.fill(t.done_find, Words.name_of(how))
		"took_battery", "battery_home":
			return Words.fill(t[key], int(ceil(float(e.get("left", 0.0)))))
		"hot_meal":
			return Words.fill(t.hot_meal, int(e.with)) if int(e.get("with", 0)) > 0 else t.hot_meal_alone
		"wrapped":
			return t.wrapped_lamp if e.get("lamp", false) else t.wrapped
		"cen_hid":
			return t.cen_hid_song if e.get("song", false) else t.cen_hid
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
		night = p.chorus_clear if w.noted("corridor_cleared") else Words.fill(p.chorus, zone(w, loud.get("place", "")))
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
			now = Words.fill(p.cen_silent, zone(w, cen.last_place))
		elif w.noted("fled_cen"):
			now = Words.fill(p.cen_fled, zone(w, entry(w, "fled_cen").get("place", "")))
		elif w.noted("cen_hid"):
			now = p.cen_hid
		else:
			now = Words.fill(p.cen_out, zone(w, cen.last_place))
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
			out.append(Words.fill(p.down_lost, Words.name_of(m.id), zone(w, m.last_place)))
		elif m.mode == "dead" and m.id != "cen":
			out.append(Words.fill(p.down_silent, Words.name_of(m.id), zone(w, m.last_place)))
		elif w.noted("saved_" + m.id):
			out.append(Words.fill(p.saved, Words.name_of(m.id)))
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
