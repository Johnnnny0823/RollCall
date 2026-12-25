class_name Locks
extends RefCounted
## Picking a lock: a needle runs round a dial and E has to come down while it is inside the notch.
## One notch per pin. A miss is heard and wears the pick; three of them break it.

const WEAR := 3


static func pins(w: World, id: String) -> int:
	## id is a place out of Items.spots, or "door:" and the id of a door.
	if id.begins_with("door:"):
		var d: Door = w.doors[id.trim_prefix("door:")]
		return 2 if d.latched and not d.broken else 0
	return Items.lock_of(w, id)


static func begin(w: World, id: String, at: Vector2) -> void:
	if Items.at_hand(w, "pick") <= 0:
		if id.begins_with("door:"):
			w.flags["tried_" + id.trim_prefix("door:")] = true
		w.cue("locked", at)
		w.say("player", "need_pick")
		return
	w.player.vel = Vector2.ZERO
	w.flags.lock = {"id": id, "pins": pins(w, id), "set": 0, "at": 0.0, "speed": 0.5, "gap": 0.0, "width": 0.2, "left": Items.at_hand(w, "pick"), "x": at.x, "y": at.y}
	_next(w)
	w.cue("lock_start", at, {"id": id})


static func _next(w: World) -> void:
	var k: Dictionary = w.flags.lock
	k.gap = wrapf(float(k.at) + w.rng.randf_range(0.4, 0.85), 0.0, 1.0)
	k.speed = 0.5 + 0.07 * int(k.set)
	k.width = 0.19 - 0.02 * int(k.pins) + 0.022 * int(w.player.skill.hand)


static func step(w: World, o: Orders) -> void:
	var k: Dictionary = w.flags.lock
	var at := Vector2(k.x, k.y)
	if o.move.length() > 0.4 or w.player.hurt_t > 0.0 or w.player.hp <= 0 or w.player.pos.distance_to(at) > 60.0:
		w.flags.erase("lock")
		w.cue("lock_stop", at, {"id": k.id})
		return
	k.at = fmod(float(k.at) + float(k.speed) * Tune.DT, 1.0)
	if not o.use_hit:
		return
	var off := absf(wrapf(float(k.at) - float(k.gap), -0.5, 0.5))
	if off <= float(k.width) * 0.5:
		k.set = int(k.set) + 1
		w.noise(at, 1.5, "lock", "player")
		if int(k.set) >= int(k.pins):
			_open(w, k.id, at)
			return
		w.cue("lock_set", at, {"id": k.id, "n": k.set})
		_next(w)
		return
	var worn := int(w.flags.get("pick_wear", 0)) + 1
	var broke := worn >= WEAR
	w.flags.pick_wear = 0 if broke else worn
	if broke:
		Items.spend(w, "pick", 1)
	k.left = Items.at_hand(w, "pick")
	w.noise(at, 5.0, "lock", "player")
	w.cue("lock_miss", at, {"id": k.id, "broke": broke, "left": k.left})
	if int(k.left) <= 0:
		w.flags.erase("lock")
		w.cue("lock_stop", at, {"id": k.id})


static func _open(w: World, id: String, at: Vector2) -> void:
	w.flags.erase("lock")
	w.cue("lock_open", at, {"id": id})
	Items.gain(w, 5, "lock")
	if id.begins_with("door:"):
		var d: Door = w.doors[id.trim_prefix("door:")]
		d.latched = false
		w._dirty = true
		Gear.swing(w, d, true, true, "player")
		return
	w.flags["picked_" + id] = true
	Act.start_work(w, "search", 1.0, id)
