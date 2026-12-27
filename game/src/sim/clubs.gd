class_name Clubs
extends RefCounted
## The stalls of the clubs. In the afternoon each of them has one thing to say or to show; afterwards each has left
## one thing behind that is of use once: a loud box, paper that flashes, a megaphone. The two from the board games
## come over themselves on the second morning. Whoever ignores all of them misses nothing they need.

const T := 16.0
## id, who, look, x, y, facing (-1 left, 1 right, 0 down)
const CAST := [["magic", "magician", 0, 53.4, 84.0, 0], ["go", "go_head", 27, 51.2, 92.4, 1], ["chess", "chess_head", 24, 53.4, 92.4, -1],
	["net", "net_head", 22, 75.4, 84.4, 1], ["dance", "dance_head", 25, 25.6, 29.4, 0], ["d0", "", 23, 24.0, 28.4, 0], ["d1", "", 19, 27.2, 28.4, 0], ["d2", "", 26, 25.6, 27.2, 0]]
const TOSS := ["can", "ring", "boom", "flash", "mega"]       ## what the throw key uses
const LEFT := {"boom": ["dance", 1], "flash": ["magic", 2], "mega": ["cheer", 1]}
const BOOM_T := 24.0                     ## seconds the box plays
const BOOM_FAR := 104.0                  ## it is heavy: no further than this
const L_BOOM := 34.0
const FLASH_R := 88.0
const MEGA_FAR := 300.0                  ## where the voice seems to come from
const L_MEGA := 30.0
const CHEER := Vector2(185.0, 32.4)
const SEATS := {"go": Vector2(9.2, 11.4), "chess": Vector2(11.0, 11.4)}
const DOOR := "base_s"                   ## the one they lean against


# --------------------------------------------------------------------------
# The afternoon
# --------------------------------------------------------------------------
static func fill(w: World) -> void:
	w.flags.clubs = true
	for d: Array in CAST:
		_put(w, d[0], d[1], d[2], Vector2(d[3], d[4]) * T, Vector2(d[5], 1.0 if int(d[5]) == 0 else 0.0))


static func _put(w: World, id: String, who: String, look: int, at: Vector2, face: Vector2) -> Passer:
	var q := Passer.new()
	q.id = "c_" + id
	q.who = who
	q.look = look
	q.role = {"magician": "magician", "net_head": "net_red"}.get(who, "")          # the president with the curls does not like crowds
	q.pos = w.campus.open_near(at)
	q.post = q.pos
	q._prev = q.pos
	q._n = w.crowd.size()
	q.face = face
	q.safe = who != ""
	q.enter("act")
	q.anim = "idle"
	w.crowd.append(q)
	return q


static func person(w: World, id: String) -> Passer:
	return w.passer("c_" + id)


static func step(w: World) -> void:
	## Called all through the afternoon, also in a game saved before there were clubs.
	if not w.is_set("clubs"):
		fill(w)
	if w.tick_n % 30 != 0:
		return
	var on := fmod(w.time, 46.0) < 34.0          # they have to breathe as well
	for id: String in ["dance", "d0", "d1", "d2"]:
		var q := person(w, id)
		if q != null and q.mode == "act":
			q.anim = "dance" if on else "idle"
			q.face = Vector2.DOWN
	if w.tick_n % 120 == 0 and on:
		var q := person(w, "dance")
		if q != null and q.pos.distance_to(w.player.pos) < 190.0:
			w.cue("boom", q.pos + Vector2(26, 0), {"soft": true})


static func outbreak(w: World) -> void:
	## Nobody goes on dancing.
	for q in w.crowd:
		if q.id.begins_with("c_") and q.mode == "act":
			q.enter("stand")
			q.post = q.pos


static func night(w: World) -> void:
	## What they could not take along lies where they were.
	for kind: String in LEFT:
		var at: Vector2 = CHEER * T if LEFT[kind][0] == "cheer" else _place(LEFT[kind][0]) + Vector2(18, 6)
		for i in int(LEFT[kind][1]):
			Items.spawn(w, kind, w.campus.open_near(at + Vector2(12 * i, 0)), 1, "left_%s%d" % [kind, i])
	if w.is_set("magic_pocket"):          # the best trick is the one nobody has noticed yet
		w.flags.magic_pocket = false
		Items.give(w, "flash", 1)
		w.note("magic_pocket")
		w.mutter(w.player, "magic_pocket")


static func _place(id: String) -> Vector2:
	for d: Array in CAST:
		if d[0] == id:
			return Vector2(d[3], d[4]) * T
	return Vector2.ZERO


# --------------------------------------------------------------------------
# Talking
# --------------------------------------------------------------------------
static func reach(w: World, out: Array[Dictionary]) -> void:
	if not w.phase in ["day", "dawn", "night"]:
		return
	for q in w.crowd:
		if q.gone or q.who == "" or not q.id.begins_with("c_") or not q.mode in ["stand", "act"]:
			continue
		var d := q.pos.distance_to(w.player.pos)
		if d < 30.0 and w.sees(w.player.pos, q.pos, false):
			Reach._add(w, out, "p_" + q.id, q.pos, d, -9.0, "club", "chat", "", "", q.id)


static func meet(w: World, id: String) -> void:
	var q := w.passer(id)
	if q == null:
		return
	q.face = (w.player.pos - q.pos).normalized()
	if w.phase != "day":
		_later(w, q)
		return
	match q.who:
		"magician":
			w.talk("club_magic2" if not _first(w, "magic") else ("club_magic" if w.is_set("eve_magic") else "club_magic0"))
		"dance_head":
			w.talk("club_dance" if _first(w, "dance") else "club_dance2")
		"net_head":
			InfoClub.stall(w)
		"go_head":
			_go(w)
		"chess_head":
			_chess(w)


static func cheer(w: World) -> void:
	w.talk("club_cheer" if _first(w, "cheer") else "club_cheer2")


static func chosen(w: World, v: String) -> void:
	## A small thing to do at every stall. What comes of it is small as well, and shows later.
	match v:
		"sleeve":                          # seen through: he gives the card back, and something with it
			w.flags.magic_pocket = true
			w.note("club_sleeve")
			w.talk("club_magic_yes")
		"card":
			w.talk("club_magic_no")
		"dance":
			w.flags.dance_tip = true
			w.note("club_danced")
			w.talk("club_danced")
		"yell":
			w.flags.mega_full = true
			w.note("club_yelled")
			w.talk("club_yelled")
		"go":
			w.note("club_played")
			Items.gain(w, 10, "go")
			w.talk("club_played")
		"aside", "fries":
			InfoClub.told(w, v)
		"watch":
			_answer(w, "dance", "club_watch")
		"nogo":
			_answer(w, "go", "club_nogo")
		"quiet":
			var q := Sports.who(w, "j0")
			if q != null:
				w.mutter(q, "club_sore")


static func _answer(w: World, id: String, key: String) -> void:
	var q := person(w, id)
	if q != null:
		w.mutter(q, key)


static func _first(w: World, k: String) -> bool:
	if w.is_set("club_" + k):
		return false
	w.flags["club_" + k] = true
	w.note("club_" + k)
	return true


static func _go(w: World) -> void:
	match w.flags.get("chess", ""):
		"":
			w.flags.chess = "go"
			w.talk("club_go")
		"both":
			w.flags.chess = "peace"
			w.note("chess_peace")
			w.talk("club_peace")
			var c := person(w, "chess")
			if c != null and c.mode == "act":          # comes over at last, with his own stool
				c.post = w.campus.open_near(_place("go") + Vector2(24, 4))
				c.going = true
				c.drop_path()
		"peace":
			w.talk("club_peace2")
		_:
			w.talk("club_go2")


static func _chess(w: World) -> void:
	match w.flags.get("chess", ""):
		"":
			w.talk("club_chess0")
		"go":
			w.talk("club_chess")
		"peace":
			w.talk("club_peace3")
		_:
			w.talk("club_chess2")


static func picked(w: World, v: String) -> void:
	if v == "tell" and w.flags.get("chess", "") == "go":
		w.flags.chess = "both"


# --------------------------------------------------------------------------
# The second morning and after
# --------------------------------------------------------------------------
static func keeps(q: Passer) -> bool:
	return q.id in ["c_go", "c_chess"] and not q.gone and q.mode == "act"


static func morning(w: World) -> void:
	## They have sat in the library all night. The one with the route comes in any case; both of them stay if they are friends again.
	var both: bool = w.flags.get("chess", "") == "peace"
	if w.day == 2:
		for id: String in ["go", "chess"]:
			var old := person(w, id)
			if old != null:
				w.crowd.erase(old)
		_put(w, "go", "go_head", 27, SEATS.go * T, Vector2.RIGHT)
		if both:
			_put(w, "chess", "chess_head", 24, SEATS.chess * T, Vector2.LEFT)
		w.note("chess_came" if both else "go_came")
	else:
		_seat(w)


static func _seat(w: World) -> void:
	for id: String in SEATS:
		var q := person(w, id)
		if q != null and keeps(q):
			_walk(w, q, SEATS[id] * T)


static func _walk(w: World, q: Passer, to: Vector2) -> void:
	q.anim = "idle"
	q.post = w.campus.open_near(to)
	q.going = true
	q.drop_path()


static func dawn_step(w: World) -> void:
	## Without his friend he does not stay the night.
	if w.day != 2 or w.tick_n % 30 != 0 or w.clock < Days.DUSK or person(w, "chess") != null:
		return
	var q := person(w, "go")
	if q != null and q.mode == "act":
		w.mutter(q, "go_leaves")
		q.enter("leave")
		q.drop_path()


static func dark(w: World) -> void:
	## At nightfall the two of them put their backs against the southern door.
	var d: Door = w.doors[DOOR]
	var i := 0
	for id: String in SEATS:
		var q := person(w, id)
		if q != null and keeps(q):
			_walk(w, q, d._mid + Vector2(-9 + 18 * i, -15))
			i += 1


static func holding(w: World, id: String) -> bool:
	if id != DOOR or w.phase != "night":
		return false
	for k: String in SEATS:
		var q := person(w, k)
		if q == null or not keeps(q) or q.pos.distance_to((w.doors[DOOR] as Door)._mid) > 34.0:
			return false
	return true


static func _later(w: World, q: Passer) -> void:
	if q.who == "chess_head":
		w.talk("chess_night" if w.phase == "night" else "chess_day")
		return
	if w.phase == "night":
		w.talk("go_night")
		return
	var to := _goal(w)
	if not to.is_finite():
		w.talk("go_plan")
		return
	var way := quiet(w, w.player.pos if w.campus.region_of(w.player.pos) == 0 else (w.doors.base_e as Door)._mid, to)
	if way.is_empty():
		w.talk("go_plan")
		return
	w.flags.way = way
	w.note("go_way")
	w.talk("go_way")
	w.cue("way", w.player.pos)


static func _goal(w: World) -> Vector2:
	## Where today's plan leads, as a point.
	var plan: String = w.flags.get("plan", "")
	var zone := ""
	if plan == "" or plan in ["door", "rest"]:
		return Vector2.INF
	for row: Array in Story.plans(w):
		if row[0] == "plan:" + plan:
			zone = row[4]
	if zone == "" and w.mates.has(plan):
		zone = (w.mates[plan] as Mate).last_place
	for q: Dictionary in w.campus.zones:
		if q.id == zone:
			return w.campus.open_near(Vector2(float(q.x) + q.w / 2.0, float(q.y) + q.h / 2.0) * T)
	return Vector2.INF


static func quiet(w: World, from: Vector2, to: Vector2) -> Array:
	## The way that keeps furthest from the infected as they stand now, as points in tiles, every few steps one.
	var c := w.campus
	if c.region_of(to) != 0:
		to = c.way(0, c.region_of(to))
	var g := w.nav.walk
	var cells := {}
	for s in w.sick:
		if s.hp <= 0.0 or c.region_of(s.pos) != 0:
			continue
		var m := Vector2i(s.pos / T)
		for y in range(-7, 8):
			for x in range(-7, 8):
				var far := Vector2(x, y).length()
				var p := m + Vector2i(x, y)
				if far < 7.5 and g.is_in_boundsv(p):
					cells[p] = float(cells.get(p, 0.0)) + 9.0 * (1.0 - far / 7.5)
	for p: Vector2i in cells:
		g.set_point_weight_scale(p, g.get_point_weight_scale(p) + cells[p])
	var path := w.nav.path(g, from, to)
	for p: Vector2i in cells:
		w.nav._weigh(p)
	var out := []
	for i in path.size():
		if i % 3 == 0 or i == path.size() - 1:
			out.append([snappedf(path[i].x / T, 0.1), snappedf(path[i].y / T, 0.1)])
	return out


# --------------------------------------------------------------------------
# What they left behind
# --------------------------------------------------------------------------
static func shout(w: World, th: Thing, to: Vector2) -> void:
	## The megaphone is not thrown: the voice comes back from wherever it is pointed at.
	var p := w.player
	var d := (to - p.pos).limit_length(MEGA_FAR)
	w.flags.mega = {"x": p.pos.x + d.x, "y": p.pos.y + d.y, "t": 0.0}
	if w.is_set("mega_full"):             # new batteries: it lasts for a second shout
		w.flags.mega_full = false
	else:
		p.bag.erase(th.id)
		w.things.erase(th.id)
	p.throw_t = 0.36
	p.face = d.normalized()
	w.cue("mega", p.pos, {"to": p.pos + d})
	w.note("used_mega")


static func tools(w: World) -> void:
	## Every tick at night and by day: the echo of the megaphone.
	if not w.flags.has("mega"):
		return
	var m: Dictionary = w.flags.mega
	var was: float = m.t
	m.t = was + Tune.DT
	for at: float in [0.05, 1.3, 2.6]:
		if was < at and m.t >= at:
			var to := Vector2(m.x, m.y)
			w.noise(to, L_MEGA, "mega", "player")
			w.cue("echo", to)
	if m.t > 2.7:
		w.flags.erase("mega")


static func landed(w: World, th: Thing) -> bool:
	## True when it is used up.
	if th.kind == "boom":
		th._ring = BOOM_T * (1.5 if w.is_set("dance_tip") else 1.0)
		w.note("used_boom")
		return false
	if th.kind != "flash":
		return false
	w.cue("flash", th.pos)
	var n := 0
	for s in w.sick:
		if s.hp > 0.0 and s.delay <= 0.0 and s.pos.distance_to(th.pos) < FLASH_R and w.sees(th.pos, s.pos, false):
			if s.blind <= 0.0:
				w.cue("sick_blind", s.pos, {"n": s.n})
			s.blind = Tune.BLIND
			s.tgt = ""
			s.notice = 0.0
			if s.mode in ["chase", "windup", "lunge", "recover", "wail", "pant"]:
				s.enter("dazed")
			n += 1
	if n > 0:
		w.note("used_flash")
	return true
