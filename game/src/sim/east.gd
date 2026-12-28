class_name East
extends RefCounted
## The new campus behind the dormitories, and what is different there: water one can wade through, boards that give
## one away, corn that hides whoever crouches in it, shutters that take their time, curtains, and the roll-call bell.

const EDGE := 325.0 * 16.0      ## here it begins, in px of the open ground
const WADE := 0.55              ## what is left of anybody's speed in shallow water
const DEEP := 1.8               ## what a tile of it costs a route; below the 2.5 that Nav.clear takes for a hindrance
const HALL := 1.6               ## under the roof of the swimming hall everything carries further
const L_BOARD := 8.5            ## a loose board under somebody who walks upright
const L_BELL := 16.0
const STROKES := 3
const GAP := 1.5                ## seconds from one stroke to the next
const CALL := 75.0              ## so long do they stand under it, the way there included


static func here(w: World, p: Vector2) -> bool:
	return w.campus.under(p).x > EDGE


static func step(w: World) -> void:
	_bell(w)
	Finds.step(w)


# --------------------------------------------------------------------------
# Underfoot, and doors that are not doors
# --------------------------------------------------------------------------
static func tread(w: World, p: Player, g: String, loud: float) -> float:
	match g:
		"z":
			return loud * 1.5
		"Y":
			return loud * 1.3
		"W":
			if not p.sneak:
				w.cue("creak", p.pos)
				return maxf(loud, L_BOARD)
	return loud


static func roller(d: Door) -> bool:
	## The shutters of the snack shops; the one of the co-op is as it always was.
	return d._kind == "shutter" and d.id.begins_with("k_")


static func door_loud(d: Door, usual: float, quiet: bool) -> float:
	if d._kind == "curtain":
		return 0.6 if quiet else 1.5
	return (8.0 if quiet else 12.0) if roller(d) else usual


static func door_time(d: Door, usual: float) -> float:
	return usual * (4.2 if roller(d) else 1.0)


# --------------------------------------------------------------------------
# The bell
# --------------------------------------------------------------------------
static func rung(w: World) -> bool:
	## Once a day: then the rope is up in a knot.
	return int(w.flags.get("bell_day", 0)) == w.day


static func reach(w: World, out: Array[Dictionary]) -> void:
	if w.player.pos.x < EDGE:
		return
	for i in range(out.size() - 1, -1, -1):
		var f := out[i]
		var d: Door = w.doors.get(f.id)
		if d == null or not f.text in ["open", "shut", "shut_after", "shut_soon"]:
			continue
		if d._kind == "curtain":            # nobody braces one, and nobody draws it through the wall beside it
			if absf(w.player.pos.x - d._mid.x) > d._rect.size.x / 2.0 + 8.0:
				out.remove_at(i)
			else:
				f.merge({"text": "drape_open" if f.text == "open" else "drape_shut", "hold": "", "text2": ""}, true)
		elif roller(d):
			f.text = "roller_open" if f.text == "open" else "roller_shut"
	Finds.reach(w, out)
	if not w.flags.has("bell_t"):
		Reach._spot(w, out, "roll_bell", "roll_bell", "bell", "bell_tied" if rung(w) else "bell", "", 0.0, 26.0)


static func pull(w: World) -> void:
	if rung(w):
		w.say("player", "bell_tied")
	elif w.phase == "siren":
		w.say("player", "bell_siren")
	elif w.phase == "day":
		w.say("player", "bell_day")
	else:
		Act.start_work(w, "bell", 1.4)


static func ring(w: World) -> void:
	w.flags.bell_day = w.day
	w.flags.bell_t = 0.0
	w.note("rang_bell")


static func _bell(w: World) -> void:
	if not w.flags.has("bell_t"):
		return
	var was := float(w.flags.bell_t)
	w.flags.bell_t = was + Tune.DT
	var n := int(was / GAP)
	if was > 0.0 and n == int((was - Tune.DT) / GAP):
		return
	var at := w.anchor("roll_bell")
	w.cue("roll_bell", at, {"n": n})
	w.noise(at, L_BELL, "toll", "player")
	if n == STROKES - 1:
		w.flags.erase("bell_t")
		_call(w, at)


static func _call(w: World, at: Vector2) -> void:
	## Three strokes, and every one of them in the new campus comes to answer. Not the sound does that (it would have to
	## fill the whole map), but what they remember: the bell has called them to the roll for years.
	var n := 0
	for s in w.sick:
		if s.delay > 0.0 or s.hp <= 0.0 or not here(w, s.pos) or s.group in ["street", "leaving", "wave"] \
				or s.mode in ["act", "feed", "rise", "ablaze", "wail", "pant", "dazed", "chase", "windup", "lunge", "recover", "stagger", "fallen"]:
			continue
		if s.back.x > 1e5:
			s.back = s.home
		s.goal = at
		s.ear = "roll"
		s.heat = 20.0
		s.mem = CALL
		s.door = ""
		s.calm_post = ""
		s.follow_t = 0.0
		s._jit = Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(16.0, 62.0)
		s.enter("alert")
		s.wait = w.rng.randf_range(0.2, 2.2)
		s.drop_path()
		w.cue("turned", s.pos, {"n": s.n, "to": at})
		n += 1
	w.flags.bell_n = n


static func go_back(w: World, s: Sick) -> bool:
	## Nobody read out a name: back to where it stood.
	if s.back.x > 1e5:
		return false
	s.home = s.back
	s.back = Vector2(1e6, 0)
	if s.home.distance_squared_to(s.pos) < 60.0 * 60.0 and w.campus.region_of(s.home) == w.campus.region_of(s.pos):
		return false
	s.tgt = ""
	s.door = ""
	s.notice = 0.0
	s.heat = 0.0
	s.enter("shelter")
	s.drop_path()
	return true
