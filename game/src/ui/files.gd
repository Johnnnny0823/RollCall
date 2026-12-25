class_name UiFiles
extends RefCounted
## What the menu knows about save files. Works without the save module and never opens a
## world: a damaged file is only described.

const PATH := "res://src/core/saves.gd"


static func list() -> Array:
	if not ResourceLoader.exists(PATH):
		return []
	var got: Variant = (load(PATH) as GDScript).call("list")
	return got if got is Array else []


static func any() -> bool:
	return list().any(there)


static func there(q: Dictionary) -> bool:
	return q.ok or q.get("why", "") != "missing"


static func old(q: Dictionary) -> bool:
	## From the game before this one.
	return String(q.slot).begins_with("last_")


static func readable(slot: String) -> bool:
	return list().any(func(q: Dictionary) -> bool: return q.slot == slot and q.ok)


static func newest() -> Dictionary:
	var best := {}
	for q: Dictionary in list():
		if q.ok and (best.is_empty() or stamp(q) > stamp(best)):
			best = q
	return best


static func retries(w: World) -> Array[Dictionary]:
	## The saves the page after falling offers, newest first: on the first day the one from before
	## the blackout, later the dusk and the morning, because somebody who went into the night
	## unprepared needs the day back. A world taken from the game before finds its own files there.
	for aside: bool in [false, true]:
		var out: Array[Dictionary] = []
		for q: Dictionary in list():
			var slot := String(q.slot).trim_prefix("last_")
			if q.ok and old(q) == aside and slot in ["dawn", "crisis"] and int(q.get("seed", -1)) == w.seed_value:
				out.append(q)
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return stamp(a) > stamp(b) or (stamp(a) == stamp(b) and String(a.slot).ends_with("crisis") and not String(b.slot).ends_with("crisis")))
		if not out.is_empty():
			return out if w.day > 1 else out.slice(0, 1)
	return []


static func day(q: Dictionary) -> int:
	## 0 while the list of saves does not say.
	return int(q.get("day", 0))


static func part(q: Dictionary) -> String:
	## Phase "dawn" lasts from the roll call until dark, so the clock says which part of the day it is.
	var phase := String(q.get("phase", ""))
	var clock := float(q.get("clock", 0.0))
	if phase == "dawn" and clock >= Days.DUSK - 1.0:
		phase = "dusk"
	elif phase == "dawn" and clock > 485.0:
		phase = "light"
	elif phase == "night" and day(q) > 1:
		phase = "dark"
	return Words.PHASE.get(phase, "")


static func stamp(q: Dictionary) -> int:
	var at: Variant = q.get("saved_at", 0)
	return int(at) if at is int or at is float else 0


static func when(q: Dictionary) -> String:
	## Date and time on the player's own clock.
	if stamp(q) <= 0:
		return ""
	var d := Time.get_datetime_dict_from_unix_time(stamp(q) + int(Time.get_time_zone_from_system().bias) * 60)
	return "%d/%d %02d:%02d" % [d.month, d.day, d.hour, d.minute]


static func told(q: Dictionary) -> String:
	## "停電之後　18:24", from the second day on "第二天　傍晚　17:20"
	var s := "%s　%s" % [part(q), Lines.clock(float(q.get("clock", 0.0)))]
	return Words.fill(Words.DAY, Words.count(day(q))) + "　" + s if day(q) > 1 else s


static func home(q: Dictionary) -> String:
	var names := PackedStringArray()
	var h: Variant = q.get("home", [])
	if h is Array:
		for id: Variant in h:
			names.append(Words.name_of(String(id)))
	return Words.LOAD.alone if names.is_empty() else Words.fill(Words.LOAD.home, "、".join(names))
