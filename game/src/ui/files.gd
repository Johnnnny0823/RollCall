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
	## "停電之後　18:24"
	return "%s　%s" % [Words.PHASE.get(q.get("phase", ""), ""), Lines.clock(float(q.get("clock", 0.0)))]


static func home(q: Dictionary) -> String:
	var names := PackedStringArray()
	var h: Variant = q.get("home", [])
	if h is Array:
		for id: Variant in h:
			names.append(Words.name_of(String(id)))
	return Words.LOAD.alone if names.is_empty() else Words.fill(Words.LOAD.home, "、".join(names))
