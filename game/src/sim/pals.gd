class_name Pals
extends RefCounted
## People with a name, once it has happened: the one who knew all the rules, the one who is sure that
## his name is a compliment, and the five from the dormitory who slept in the cellar and went off in
## different directions. Three of them can be brought to the classroom, and each is of use there.
## Nobody of them is ever killed for good by a bite on the way: they tear loose, and hide again.

const T := 16.0
## who -> [hiding place from the second morning on, what they do there, chair in the classroom, facing]
const AT := {
	"huang": [Vector2(108.0, 10.5), "cower", Vector2(16.6, 11.4), Vector2.LEFT],
	"qian": [Vector2(70.5, 137.5), "sit", Vector2(14.0, 12.2), Vector2.UP],
	"jiahao": [Vector2(64.0, 64.6), "cower", Vector2(3.6, 8.2), Vector2.RIGHT],
	"su": [Vector2(171.0, 101.6), "study", Vector2.ZERO, Vector2.DOWN],
	"wei": [Vector2(90.0, 66.5), "idle", Vector2.ZERO, Vector2.DOWN],
	"zhan": [Vector2(57.0, 105.0), "sit", Vector2.ZERO, Vector2.DOWN],
}
const COME := ["huang", "qian", "jiahao"]
const GIFT := {"su": ["bandage", 1], "wei": ["bread", 2], "zhan": ["pick", 2]}
const DRUM := Vector2(41.0, 27.0)      ## the pots behind the stage
const DRAWN := 4                       ## that many of each pack go and look for the drummer
const CATCH_UP := 116.0
const SLEEVES := 2
const NERVE := 25.0          ## seconds in peace until one of those frights is forgotten
const STAYS := 20.0
const FAN_CALL := 0.8                  ## seconds after the scene at the gate


static func state(w: World, who: String) -> String:
	## "" in hiding, come, wait, way (on the way to the classroom alone), home, lost (gone until tomorrow)
	return String(w.flags.get("pal_" + who, ""))


static func at_home(w: World, who: String) -> bool:
	return state(w, who) == "home" and w.passer("pal_" + who) != null


static func fetched(w: World, who: String) -> bool:
	## Whether the player went and got them, or they came through the door by themselves.
	return not w.is_set("pal_alone_" + who)


static func keeps(q: Passer) -> bool:
	return q.id.begins_with("pal_") and not q.gone and q.mode in ["act", "tag"]


# --------------------------------------------------------------------------
# The afternoon
# --------------------------------------------------------------------------
static func afternoon(w: World, id: String) -> bool:
	## Each of the four has one thing to show, before it all begins.
	if not w.is_set("once_intro") or w.is_set("day_" + id) or w.is_set("closing") or w.is_set("strange") or not EveLines.TALK.has("day_" + id):
		return false
	w.flags["day_" + id] = true
	w.talk("day_" + id)
	return true


static func shown(w: World, v: String) -> void:
	## What the player answered, and what came of it.
	var id := v.get_slice("_", 0)
	if w.is_set("did_day_" + id):
		return
	w.flags["did_day_" + id] = true
	w.talk("day_" + v)
	w.note("day_" + id)
	match v:
		"cen_a":
			Items.give(w, "tape", 1)
		"you_a":
			Items.give(w, "bandage", 1)
		"man_a", "man_b":
			Items.give(w, "bread", 1)
		"yang_a", "yang_b":
			w.flags.signed = true          # he need not think twice about how to say it any more
		_:
			Items.gain(w, 10, "taught")


static func jiahao(w: World, v: String) -> void:
	if w.flags.has("jiahao"):
		return
	w.flags.jiahao = "told" if v == "tell" else "kept"
	w.talk("jiahao_" + String(w.flags.jiahao))
	w.note("jiahao_" + String(w.flags.jiahao))


static func fair_talk(w: World, again: bool) -> String:
	if not w.flags.has("jiahao") or not again:
		return "fair_jiahao"
	return "fair_jiahao_t" if w.flags.jiahao == "told" else "fair_jiahao_k"


# --------------------------------------------------------------------------
# Rule number one
# --------------------------------------------------------------------------
static func outbreak(w: World) -> void:
	## Called when it starts. One of them runs the wrong way with a loud voice, the other one looks for company.
	var j := w.passer("f_jiahao")
	if j != null and not j.gone:
		j.safe = true
		j.fate = "east"
		Visitors.run(w, j)
		w.mutter(j, "jiahao_lead", "scream")
	var q := w.passer("f_manga")
	if q == null or q.gone or q.mode in ["hit", "down"]:
		return
	q.enter("act")
	q.anim = "idle"
	q.going = false
	q.drop_path()
	w.flags.fan = "call"


static func _fan(w: World) -> void:
	var f: String = w.flags.get("fan", "")
	if f == "dead" and w.phase == "night" and Story._once(w, "fan_left"):
		_leave(w)
	if f == "" or f == "dead":
		return
	var q := w.passer("f_manga")
	if q == null or q.gone:
		w.flags.fan = "dead"
		return
	var p := w.player
	var t: float = Story._add(w, "fan_t", Tune.DT)
	var near := q.pos.distance_to(p.pos) < 150.0 and w.sees(p.pos, q.pos, false)
	match f:
		"call":
			if t < FAN_CALL:
				return
			if near or t > 14.0:
				w.flags.fan = "tell"
				w.flags.fan_t = 0.0
				q.going = false
				w.mutter(q, "fan_rule1", "scream")
				_hunter(w, q)
				return
			if Story._once(w, "fan_call"):
				w.mutter(q, "fan_call", "scream")
			if w.tick_n % 20 == 0 or not q.going:        # wherever the player is running to
				q.post = w.campus.open_near(p.pos + (q.pos - p.pos).limit_length(70.0))
				q.speed = 122.0
				q.going = true
		"tell":
			q.turn_to(p.pos - q.pos, 0.3)
			if t > 1.9:
				w.flags.fan = "run"
				w.flags.fan_t = 0.0
				var away := (q.pos - p.pos).normalized()
				q.post = w.campus.open_near(q.pos + away * 64.0)      # no further than the player can see
				q.speed = 90.0
				q.going = true
				q.drop_path()
				w.mutter(q, "fan_rule4", "scream")
		"run":
			var s := Cuts.infected(w, "fan")
			if s == null:
				_hunter(w, q)
				s = Cuts.infected(w, "fan")
			if s != null:
				s.goal = q.pos
				s.going = true
				if s.pos.distance_to(q.pos) < 17.0 or t > 5.0 and s.pos.distance_to(q.pos) < 60.0:
					s.tag = "fed"
					s.going = false
					Visitors.caught(w, q, s)
					s.wait = STAYS             # it does not look up again before the player is gone
					_fell(w, q)
					return
			if t > 9.0:                 # nobody anywhere near: it happens where nobody sees it
				if s != null:
					s.tag = ""
					s.going = false
					s.enter("idle")
				Visitors._unseen(w, q)
				_fell(w, q)


static func _leave(w: World) -> void:
	## With the lights out it goes where all the others go. Left sitting there, it would get up in the way of the cart.
	var s := Cuts.infected(w, "fed")
	if s == null:
		return
	s.tag = ""
	if s.mode == "feed":
		s.enter("enter")
		s.wait = 0.0
		s.drop_path()


static func _hunter(w: World, q: Passer) -> void:
	## The nearest one that is not after the player already.
	var best: Sick = null
	for s in w.sick:
		if s.delay > 0.0 or s.hp <= 0.0 or s.tag != "" or s.tgt == "player" or s.kind != "" or w.campus.region_of(s.pos) != w.campus.region_of(q.pos) or s.pos.distance_to(q.pos) > 700.0:
			continue
		if best == null or s.pos.distance_squared_to(q.pos) < best.pos.distance_squared_to(q.pos):
			best = s
	if best == null:
		return
	best.tag = "fan"
	if best.group == "street":       # one of those who are pressing in
		best.group = "field"
		best.calm_post = ""
		best.home = q.pos
	best.enter("act")
	best.anim = "idle"
	best.goal = q.pos
	best.pace = 158.0
	best.going = true
	best.drop_path()


static func _fell(w: World, q: Passer) -> void:
	w.flags.fan = "dead"
	q.turns = false            # stays where he is, with a sheet over him on the third morning
	q.going = false
	Items.spawn(w, "notes", w.campus.open_near(q.pos + (w.player.pos - q.pos).limit_length(26.0)), 1, "notes")      # it slid out of the crowd round him
	var d := q.pos.distance_to(w.player.pos)
	if d < 420.0 and w.campus.region_of(q.pos) == w.campus.region_of(w.player.pos):
		w.note("fan_dead" if d < 330.0 and w.sees(w.player.pos, q.pos, false) else "fan_heard")


static func book(w: World, id: String) -> void:
	## Ten rules in the handwriting of somebody who was sure.
	w.things.erase(id)
	w.flags.rules = true
	w.note("fan_book")
	InfoClub.checked(w)
	w.cue("take", w.player.pos, {"kind": "notes", "n": 1})
	if Story.quiet(w):
		w.cue("panel", w.player.pos, {"name": "rules"})


# --------------------------------------------------------------------------
# From the second morning on
# --------------------------------------------------------------------------
static func morning(w: World) -> void:
	if w.day < 2 or not w.is_set("friends"):
		return
	w.flags.pals_in = true
	for who: String in AT:
		var q := w.passer("pal_" + who)
		if state(w, who) == "home" and q != null:
			q.enter("act")
			_walk(w, q, AT[who][2] * T)
			continue
		if q != null:
			w.crowd.erase(q)
		w.flags.erase("pal_" + who)
		q = Friends._put(w, who, w.campus.open_near(AT[who][0] * T))
		q.id = "pal_" + who
		q.face = AT[who][3]
		q.enter("act")
		q.anim = AT[who][1]


static func step(w: World) -> void:
	if w.phase in ["siren", "night"] and w.day <= 1:
		_fan(w)
	if w.day < 2 or not w.phase in ["dawn", "night"]:
		return
	if not w.is_set("pals_in"):          # a day that was saved before they were there
		morning(w)
	_shut(w)
	for q in w.crowd:
		if q.gone or not q.id.begins_with("pal_"):
			continue
		match state(w, q.who):
			"come":
				_follow(w, q)
			"way":
				_alone(w, q)
			"home":
				_sit(w, q)
			"":
				if q.who == "jiahao":
					_mirror(w, q)


static func _follow(w: World, q: Passer) -> void:
	var p := w.player
	if w.campus.in_zone(q.pos, "base") and w.campus.in_zone(p.pos, "base"):
		_arrive(w, q)
		return
	_shove(w, q)
	var d := q.pos.distance_to(p.pos)
	var hunted := _hunted(w, q)
	if d < (17.0 if hunted else 30.0) and w.sees(q.pos, p.pos, false):
		Walk.brake(q)
		q.turn_to(p.pos - q.pos, 0.1)
		return
	Walk.go(w, q, p.pos, CATCH_UP if hunted or p.running or d > 80.0 else 72.0, w.nav.walk, 14.0 if hunted else 22.0, 0.6)
	_doors(w, q)


static func _hunted(w: World, q: Passer) -> bool:
	for s in w.sick:
		if s.tgt == q.id and s.mode in ["chase", "windup", "lunge", "recover"]:
			return true
	return false


static func _shove(w: World, q: Passer) -> void:
	## Like the companions: now and then somebody who comes too close is pushed away.
	if w.time < float(w.flags.get("pal_arm_" + q.who, 0.0)):
		return
	for s in w.sick:
		if s.delay > 0.0 or not s.mode in ["chase", "windup"] or s.pos.distance_squared_to(q.pos) > 25.0 * 25.0 or not w.sees(q.pos, s.pos, false):
			continue
		var dir := (s.pos - q.pos).normalized()
		w.flags["pal_arm_" + q.who] = w.time + 3.6
		q.turn_to(dir, 1.0)
		Infected.knock(w, s, dir, 0.9, q)
		w.cue("mate_shove", q.pos, {"who": q.id, "dir": dir})
		w.noise(q.pos, Tune.L_SHOVE, "shove", q.id)
		return


static func _doors(w: World, q: Passer) -> void:
	## Open what is in the way.
	if q.vel.length_squared() < 40.0:
		return
	var ahead := q.pos + q.vel.normalized() * 13.0
	for d: Door in w.doors.values():
		if not d.broken and not d.open and not d.latched and d.plank <= 0.0 and d._mid.distance_squared_to(q.pos) < 44.0 * 44.0 and Campus.circle_rect(ahead, 7.0, d._rect) != Vector2.ZERO and not Reach.barred(w, d):
			Gear.swing(w, d, true, true, q.id)


static func _walk(w: World, q: Passer, to: Vector2) -> void:
	q.anim = "idle"
	q.post = w.campus.open_near(to)
	q.speed = 58.0
	q.going = true
	q.t = 0.0
	q.drop_path()


static func _arrive(w: World, q: Passer) -> void:
	w.flags["pal_" + q.who] = "home"
	w.flags.erase("pal_hit_" + q.who)
	q.safe = true
	q.enter("act")
	w.note("pal_" + q.who)
	w.mutter(q, q.who + "_home")
	if w.phase == "night":
		_post(w, q)
	else:
		_walk(w, q, AT[q.who][2] * T)
	if at_home(w, "huang") and at_home(w, "qian") and w.flags.get("plan", "") == "pals":
		Days.done(w, "pals")


static func _sit(w: World, q: Passer) -> void:
	if q.going or q.anim != "idle" or w.phase == "night" and q.who != "qian":
		return
	q.face = AT[q.who][3]
	q.anim = "sit"


static func slips(w: World, q: Passer, s: Sick) -> bool:
	## Twice it is only a sleeve, the third time is enough of an answer: they run and hide where they were before.
	if not q.id.begins_with("pal_"):
		return false
	Infected.knock(w, s, (s.pos - q.pos).normalized(), 1.0, q)
	s.tgt = ""
	w.cue("bump", q.pos)
	if state(w, q.who) in ["come", "wait"]:
		var had: Array = w.flags.get("pal_hit_" + q.who, [0, -9.0])
		if w.time - float(had[1]) < Tune.MATE_SAFE:      # still busy tearing loose from the one before
			return true
		var n := maxi(0, int(had[0]) - int((w.time - float(had[1])) / NERVE))
		if n < SLEEVES:
			w.flags["pal_hit_" + q.who] = [n + 1, w.time]
			w.mutter(q, "pal_hit", "scream")
			return true
	w.flags.erase("pal_hit_" + q.who)
	w.flags["pal_" + q.who] = "lost"
	q.safe = true
	q.enter("idle")
	Visitors.run(w, q)
	w.mutter(q, "pal_run", "scream")
	return true


# --------------------------------------------------------------------------
# Talking
# --------------------------------------------------------------------------
static func reach(w: World, out: Array[Dictionary]) -> void:
	if not w.phase in ["dawn", "night"] or w.day < 2:
		return
	for q in w.crowd:
		if q.gone or not q.id.begins_with("pal_") or not q.mode in ["act", "tag"]:
			continue
		var d := q.pos.distance_to(w.player.pos)
		if d > 30.0 or not w.sees(w.player.pos, q.pos, false):
			continue
		match state(w, q.who):
			"come":
				Reach._add(w, out, "p_" + q.id, q.pos, d, 9.0, "pal", "pal_wait", "", "", q.id)
			"wait":
				Reach._add(w, out, "p_" + q.id, q.pos, d, -2.0, "pal", "pal_go", "", "", q.id)
			"way":
				pass
			_:
				Reach._add(w, out, "p_" + q.id, q.pos, d, 5.0 if at_home(w, q.who) else -6.0, "pal", "chat", "", "", q.id)


static func meet(w: World, id: String) -> void:
	var q := w.passer(id)
	if q == null:
		return
	q.face = (w.player.pos - q.pos).normalized()
	match state(w, q.who):
		"come":
			w.flags["pal_" + q.who] = "wait"
			q.enter("act")
			q.anim = "cower"
			q.vel = Vector2.ZERO
			w.mutter(q, "pal_ok")
			return
		"wait":
			_join(w, q)
			return
	if not Story.quiet(w):
		w.mutter(q, "breath1")
		return
	if state(w, q.who) == "home":
		w.talk(_at_home_talk(w, q.who))
		return
	var first := not w.is_set("pal_met_" + q.who)
	w.flags["pal_met_" + q.who] = true
	if not first:
		w.talk("again_" + q.who)
		return
	w.talk("found_jiahao_t" if q.who == "jiahao" and w.flags.get("jiahao", "") == "told" else "found_" + q.who)
	w.note("pal_met_" + q.who)
	if GIFT.has(q.who):
		Items.give(w, GIFT[q.who][0], GIFT[q.who][1])


static func _at_home_talk(w: World, who: String) -> String:
	var when := "night_" if w.phase == "night" else "home_"
	if who != "jiahao":
		return when + who
	if not w.flags.has("jiahao"):
		return "jiahao_ask"
	return when + ("jiahao_t" if w.flags.jiahao == "told" else "jiahao_k")


static func picked(w: World, v: String) -> void:
	var q := w.passer("pal_" + v)
	if v in COME and q != null and state(w, v) == "":
		_join(w, q)


static func _join(w: World, q: Passer) -> void:
	w.flags["pal_" + q.who] = "come"
	q.enter("tag")
	q.anim = "idle"
	q.going = false
	q.drop_path()
	w.mutter(q, q.who + "_come")


# --------------------------------------------------------------------------
# What they are good for
# --------------------------------------------------------------------------
static func dark(w: World) -> void:
	## At nightfall two of them know where they belong.
	for q in w.crowd:
		if q.id.begins_with("pal_") and state(w, q.who) == "home":
			_post(w, q)


static func door_of(w: World, who: String) -> String:
	if who == "huang":
		return "base_e"
	if who == "jiahao" and w.flags.get("jiahao", "") == "told":
		return "base_s" if at_home(w, "huang") else "base_e"
	return ""


static func _post(w: World, q: Passer) -> void:
	var d: Door = w.doors.get(door_of(w, q.who))
	if d == null:
		_walk(w, q, AT[q.who][2] * T)
	else:
		_walk(w, q, d._mid + (Vector2(-16, 0) if d.id == "base_e" else Vector2(0, -29)))
		q.speed = 84.0


static func holding(w: World, id: String) -> bool:
	if w.phase != "night":
		return false
	for who: String in ["huang", "jiahao"]:
		if at_home(w, who) and door_of(w, who) == id and w.passer("pal_" + who).pos.distance_to((w.doors[id] as Door)._mid) < 36.0:
			return true
	return false


static func drum(w: World) -> void:
	## A pack sets out, and far away behind the stage somebody seems to be playing the drums.
	if at_home(w, "qian"):
		w.mutter(w.passer("pal_qian"), "qian_drum")
		w.cue("drum", DRUM * T)


static func last_stand(w: World, d: Door) -> bool:
	## Once, when a door of the classroom is about to give way. Whichever way he understands his name, that moment is his.
	if w.phase != "night" or w.day < 2 or not d.id in ["base_e", "base_s"] or w.is_set("stood") or not at_home(w, "jiahao"):
		return false
	w.flags.stood = true
	var told: bool = w.flags.get("jiahao", "") == "told"
	var q := w.passer("pal_jiahao")
	d.hp = d._hp_max * 0.4
	_walk(w, q, d._mid + (Vector2(-14, 0) if d.id == "base_e" else Vector2(0, -14)))
	q.speed = 110.0
	for s in w.sick:
		if s.delay <= 0.0 and s.hp > 0.0 and s.pos.distance_to(d._mid) < 100.0 and not w.campus.in_zone(s.pos, "base"):
			s.vel = (s.pos - d._mid).normalized() * 130.0
			s.wait = 3.4
			s.tgt = ""
			s.door = ""
			s.enter("stagger")
	w.mutter(q, "jiahao_hold" if told else "jiahao_shine", "scream")
	w.say("jiahao", "jiahao_after_t" if told else "jiahao_after_k", 2.6)
	w.note("jiahao_stood" if told else "jiahao_shone")
	w.cue("stand", d._mid, {"id": d.id, "told": told})
	return true


static func _mirror(w: World, q: Passer) -> void:
	## Heard through the door of the washroom. And before it gets dark he comes along by himself.
	if w.tick_n % 420 == 0 and q.pos.distance_to(w.player.pos) < 190.0 and q.pos.distance_to(w.player.pos) > 40.0 and not w.is_set("pal_met_jiahao"):
		w.mutter(q, "jiahao_mirror")
	if w.phase == "dawn" and w.clock >= Days.DUSK:
		w.flags.pal_jiahao = "way"
		_walk(w, q, AT.jiahao[2] * T)
		q.speed = 104.0


static func _alone(w: World, q: Passer) -> void:
	_doors(w, q)
	if w.campus.in_zone(q.pos, "base"):
		w.flags["pal_alone_" + q.who] = true
		_arrive(w, q)
		var d: Door = w.doors.base_e if q.pos.distance_to((w.doors.base_e as Door)._mid) < q.pos.distance_to((w.doors.base_s as Door)._mid) else w.doors.base_s
		if d._mid.distance_to(w.player.pos) > 24.0:
			w.flags.pal_shut = d.id
	elif q.t > 75.0:           # tables behind the doors, or nobody let him in
		w.flags.pal_jiahao = "lost"
		q.gone = true


static func _shut(w: World) -> void:
	## Whoever came in by himself closes the door again as soon as nobody stands in it.
	var id: String = w.flags.get("pal_shut", "")
	if id == "" or w.tick_n % 15 != 0:
		return
	var d: Door = w.doors[id]
	for b in w.bodies():
		if b.pos.distance_to(d._mid) < 24.0 and (not b is Sick or (b as Sick).delay <= 0.0):
			return
	w.flags.erase("pal_shut")
	Gear.swing(w, d, false, true, "pal_jiahao")
