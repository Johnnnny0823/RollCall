class_name Friends
extends RefCounted
## People with a name who are not companions: the others from the dormitory, three old classmates
## from other schools who came for the festival, and some whom everybody on this floor knows.
## The first two groups look after themselves and get away. On the second morning the three
## come by, say who is where, and go on alone.

const T := 16.0
## [who, x, y, facing, gets away]
const FAIR := [["huang", 58.5, 36.5, 1, true], ["qian", 60.5, 37.0, -1, true], ["wei", 46.0, 24.5, 1, true], ["su", 30.5, 31.5, -1, true], ["zhan", 54.5, 21.5, 1, true],
	["liao", 70.5, 30.5, -1, true], ["ke", 72.0, 31.5, -1, true], ["niao", 70.0, 32.0, 1, true],
	["jiahao", 49.5, 32.5, -1, false], ["manga", 74.5, 21.0, 1, false], ["believer", 76.0, 25.5, -1, false]]
const THREE := ["liao", "ke", "niao"]
const SHEET := ["huang", "qian", "wei", "su", "zhan", "liao", "ke", "niao", "jiahao", "manga", "believer"]
const GIFT := [["wood", 3], ["cloth", 2], ["bread", 1]]


static func fair(w: World) -> void:
	for d: Array in FAIR:
		var q := _put(w, d[0], w.campus.open_near(Vector2(d[1], d[2]) * T))
		q.face = Vector2(d[3], 0)
		q.safe = d[4]
		q.enter("stand")


static func _put(w: World, who: String, at: Vector2) -> Passer:
	var q := Passer.new()
	q.id = "f_" + who
	q.who = who
	q.role = who if ResourceLoader.exists("res://assets/art/crowd_%s.png" % who) else ""
	q.look = absi(who.hash()) % 6
	q.pos = at
	q.post = at
	q._prev = at
	q._n = w.crowd.size()
	w.crowd.append(q)
	return q


static func reach(w: World, out: Array[Dictionary]) -> void:
	if not w.phase in ["day", "dawn"]:
		return
	for q in w.crowd:
		if q.gone or not q.id.begins_with("f_") or not q.mode in ["stand", "idle", "act"]:
			continue
		var d := q.pos.distance_to(w.player.pos)
		if d < 27.0 and w.sees(w.player.pos, q.pos, false):
			Reach._add(w, out, "p_" + q.id, q.pos, d, 4.0, "friend", "chat", "", "", q.id)


static func meet(w: World, id: String) -> void:
	var q := w.passer(id)
	if q == null:
		return
	q.face = (w.player.pos - q.pos).normalized()
	if w.phase == "day":
		var again := w.is_set("chat_" + q.who)
		w.flags["chat_" + q.who] = true
		if q.who == "jiahao":
			w.talk(Pals.fair_talk(w, again))
			return
		var more := "fair_%s2" % q.who
		w.talk(more if again and EveLines.TALK.has(more) else "fair_" + q.who)
		return
	if not w.is_set("three_told"):
		w.flags.three_told = w.time
		w.note("three")
		w.note("pals_where")
		w.talk("three_morning")
		for i in GIFT.size():
			Items.spawn(w, GIFT[i][0], w.campus.open_near(q.pos + Vector2(-14 + 14 * i, 14)), GIFT[i][1], "three_%d" % i)
	else:
		w.talk("three_bye")


static func morning(w: World) -> void:
	if w.day != 2 or not w.is_set("friends"):
		return
	var d: Door = w.doors.base_e
	for i in THREE.size():
		var q := _put(w, THREE[i], w.campus.open_near(d._mid + Vector2(34 + 14 * i, -8 + 12 * (i % 2))))
		q.safe = true
		q.face = Vector2.LEFT
		q.enter("act")
		q.anim = "idle"


static func step(w: World) -> void:
	## They wait for the player, not for long after they have said what they came for; at dusk they go in any case.
	if w.phase != "dawn" or w.day != 2 or w.tick_n % 30 != 0:
		return
	var told: float = w.flags.get("three_told", -1.0)
	if (told < 0.0 or w.time - told < 25.0) and w.clock < Days.DUSK - 60.0:
		return
	for id: String in THREE:
		var q := w.passer("f_" + id)
		if q != null and not q.gone and q.mode == "act":
			q.enter("leave")
			q.drop_path()
