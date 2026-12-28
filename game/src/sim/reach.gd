class_name Reach
extends RefCounted
## What the player could use right now. One sorted list feeds the prompt on screen,
## the E key and the tests, so the prompt can never promise something else.
## Each entry: id, pos, score (lower wins), tap / hold (verbs), text / text2 (label keys), arg.


static func list(w: World) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if w.phase == "eve":
		Eve.reach(w, out)
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score < b.score)
		return out
	_things(w, out)
	_mates(w, out)
	_doors(w, out)
	_spots(w, out)
	_people(w, out)
	East.reach(w, out)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score < b.score)
	return out


static func _add(w: World, out: Array[Dictionary], id: String, at: Vector2, dist: float, bias: float, tap: String, text: String, hold := "", text2 := "", arg: Variant = "") -> void:
	var p := w.player
	var to := at - p.pos
	var facing := 0.0 if to.length() < 6.0 else p.face.dot(to.normalized())
	out.append({"id": id, "pos": at, "score": dist - facing * 7.0 + bias, "tap": tap, "text": text, "hold": hold, "text2": text2, "arg": arg})


static func _movable(w: World, out: Array[Dictionary], th: Thing, dist: float, bias: float, tap: String, text: String, push: String, arg: Variant = "") -> void:
	## Things on wheels and tables. With a tap that takes hold, the other use is a long press;
	## for a player who prefers holding the key down it is the other way round.
	if w.player.latch:
		_add(w, out, th.id, th.pos, dist, bias, "push", push, tap, text, arg)
	else:
		_add(w, out, th.id, th.pos, dist, bias, tap, text, "push", push, arg)


static func _things(w: World, out: Array[Dictionary]) -> void:
	var p := w.player
	for th: Thing in w.things.values():
		if th.at != "" or th._fly_t >= 0.0 or th._ring > 0.0 or th.kind == "pram":
			continue
		var d := th.pos.distance_to(p.pos)
		if d > 46.0:
			continue
		match th.kind:
			"speaker":
				if d < Tune.REACH + 4.0:
					var tap := ""
					var text := ""
					var arg := 0
					if not w.mains:
						var b := w.battery_at("speaker")
						if b != null:
							tap = "take_battery"
							text = "take_battery"
							arg = int(ceil(b.charge))
						elif w.held("battery") != null:
							tap = "load_battery"
							text = "load_battery"
							arg = int(ceil(w.held("battery").charge))
					_movable(w, out, th, d - 9.0, 0.0, tap, text, "push_speaker", arg)
			"cart":
				var h := Vector2.from_angle(th.head)
				var near := minf(p.pos.distance_to(th.pos + h * 8.0), p.pos.distance_to(th.pos - h * 12.0))
				if near < Tune.REACH:
					var tap := ""
					var text := ""
					var load := _cart_load(w)
					if th.rider != "":
						tap = "unload"
						text = "unload"
					elif th.cargo != "":
						tap = "take_cargo"
						text = "take_cargo_" + (w.things[th.cargo] as Thing).kind
					elif load != null:
						tap = "load_cargo"
						text = "load_cargo_" + load.kind
					# somebody waiting to be helped on is why the empty cart is here
					var man: Mate = w.mates.man
					var wanted := man.pos.distance_to(p.pos) <= 30.0 and man.mode in ["stay", "lean", "follow", "wait", "home"] and w.phase != "day" and _can_board(w, man)
					_movable(w, out, th, near - 8.0, 40.0 if wanted else 0.0, tap, text, "push_cart")
			"table":
				var q := th.rect()
				var c := Vector2(clampf(p.pos.x, q.position.x, q.end.x), clampf(p.pos.y, q.position.y, q.end.y))
				if c.distance_to(p.pos) < 13.0 and not p.sneak:
					_movable(w, out, th, c.distance_to(p.pos), 5.0, "", "", "push_table")
			"notes":
				if d < 22.0:
					_add(w, out, th.id, th.pos, d, -2.0, "notes", "notes")
			_:
				if d < 20.0:
					_add(w, out, th.id, th.pos, d, -2.0, "pick", "pick_" + th.kind, "", "", int(ceil(th.charge)) if th.kind == "battery" else th.n)


static func _people(w: World, out: Array[Dictionary]) -> void:
	## Visitors have a word to say in the afternoon, people with a name at any time.
	var p := w.player
	if w.phase == "siren":
		return
	Friends.reach(w, out)
	Sports.reach(w, out)
	Clubs.reach(w, out)
	InfoClub.reach(w, out)
	Pals.reach(w, out)
	for q in w.crowd:
		if q.gone or absf(q.pos.x - p.pos.x) > 30.0 or absf(q.pos.y - p.pos.y) > 30.0 or q.mode in ["hit", "down", "flee", "leave", "gape"]:
			continue
		var d := q.pos.distance_to(p.pos)
		if d > 28.0 or not w.sees(p.pos, q.pos, false):
			continue
		if q.id.begins_with("f_") or q.id.begins_with("sp_") or q.id.begins_with("c_") or q.id.begins_with("pal_") or q.id == "n_head":
			continue
		if q.role != "":
			_add(w, out, "p_" + q.id, q.pos, d, 4.0, "meet", "chat" if q.role.begins_with("stu_") and not w.is_set("met_stu" if q.role == "stu_a" else "met_" + q.role) else "meet_" + q.role, "", "", q.id)
		elif w.phase == "day":
			_add(w, out, "p_" + q.id, q.pos, d, 12.0, "chat", "chat", "", "", q.id)


static func _can_board(w: World, m: Mate) -> bool:
	var ct := w.cart()
	return m.id == "man" and m.lame and ct.rider == "" and ct.cargo == "" and ct.pos.distance_to(m.pos) < 48.0 and not w.campus.in_zone(m.pos, "base")


static func _cart_load(w: World) -> Thing:
	for k: String in ["crate", "battery"]:
		var th := w.held(k)
		if th != null:
			return th
	return null


static func _mates(w: World, out: Array[Dictionary]) -> void:
	var p := w.player
	var ct := w.cart()
	for m: Mate in w.mates.values():
		var d := m.pos.distance_to(p.pos)
		if d > (36.0 if m.mode == "hide" else 30.0) or m.mode in ["ride", "flee", "tend", "dead"]:
			continue
		if m.mode == "down":
			_add(w, out, m.id, m.pos, d, -14.0, "revive", "revive", "", "", m.title)
			continue
		if aside(w, m):
			continue
		if m.mode == "push":       # he is at the handle already; only the way changes
			var next := "you_push" if m.along else "you_along"
			_add(w, out, m.id, m.pos, d, 2.0, next, next)
			continue
		if w.phase == "day":
			if m.id == "cen" and Story.can_early(w):
				_add(w, out, m.id, m.pos, d, -4.0, "early", "early")
			elif m.mode != "scene":
				_add(w, out, m.id, m.pos, d, 6.0, "talk", "talk_" + m.id)
			continue
		if w.phase == "dawn":
			if m.id == "you" and p.hp < Tune.HP_MAX and w.campus.in_zone(m.pos, "base"):
				_add(w, out, m.id, m.pos, d, 0.0, "bandage", "bandage")
				continue
		if m.mode == "hide":
			_add(w, out, m.id, m.pos, d, -8.0, "fetch", "fetch_" + m.id)
		elif m.id == "man" and m.lame and not w.campus.in_zone(m.pos, "base"):
			if _can_board(w, m):
				_add(w, out, m.id, m.pos, d, -10.0, "board", "board")
			elif m.mode in ["lean", "follow"]:
				_add(w, out, m.id, m.pos, d, 2.0, "wait", "wait_man")
			else:
				_add(w, out, m.id, m.pos, d, -6.0, "support", "support")
		elif m.id == "you" and ct.rider != "" and ct.pos.distance_to(m.pos) < 70.0:
			_add(w, out, m.id, m.pos, d, -5.0, "you_along", "you_along", "you_push", "you_push")
		elif w.campus.in_zone(m.pos, "base") and m.mode == "seat":
			_add(w, out, m.id, m.pos, d, 8.0, "talk", "talk_" + m.id)
		elif m.mode in ["follow", "lean"]:
			_add(w, out, m.id, m.pos, d, 6.0, "wait", "wait_" + m.id)
		else:
			_add(w, out, m.id, m.pos, d, -3.0, "follow", "follow_" + m.id)


static func barred(w: World, d: Door) -> bool:
	## Nobody gets through until the table is pulled away or the boards are off.
	return d.plank > 0.0 or wedge_on(w, d.id)


static func wedge_on(w: World, door_id: String) -> bool:
	for th: Thing in w.things.values():
		if th.kind == "table" and th.wedge == door_id:
			return true
	return false


static func _heading(p: Player, d: Door, far: float) -> bool:
	## On the way through this door, also at a slant or sliding along the wall beside it.
	if p.vel.length_squared() < 900.0:
		return false
	for dir: Vector2 in [p.vel.normalized(), p.face]:
		if dir.dot((d._mid - p.pos).normalized()) > 0.6:
			return true
		var at := p.pos + dir * (far + 5.0)
		if Campus.circle_rect(at, p.r + 2.0, d._rect) != Vector2.ZERO:
			return true
	return false


static func _doors(w: World, out: Array[Dictionary]) -> void:
	var p := w.player
	for d: Door in w.doors.values():
		if d.broken or d._kind == "gate":
			continue
		var q := d._rect
		var c := Vector2(clampf(p.pos.x, q.position.x, q.end.x), clampf(p.pos.y, q.position.y, q.end.y))
		var far := c.distance_to(p.pos)
		var came := d.open and p._came == d.id and p._came_t > 0.0
		var towards := d.open and _heading(p, d, far)
		if far > (Tune.DOOR_BACK_FAR if came else (Tune.DOOR_AHEAD if towards and p.running else 26.0)):
			continue
		var hurry := p.running or (w.phase != "day" and w.danger_near(d._mid, 130.0))
		if came and not hurry and far > 26.0:
			continue
		if d.open and ((came and hurry) or towards):
			# on the run: whichever way they look, this is the door they mean
			var early := not came or towards or Act.in_doorway(p, d)
			if came and not early and not w.sees(p.pos, c, false):
				continue
			out.append({"id": d.id, "pos": c, "score": -30.0 + far * 0.1, "tap": "shut_after" if early else "shut", "text": "shut_soon" if p._behind == d.id else ("shut_after" if early else "shut"), "hold": "", "text2": "", "arg": ""})
			continue
		if d.open and far < 5.5:
			continue           # standing in the doorway
		var bias := 0.0
		if w.danger_near(d._mid, 60.0) and w.phase != "day":
			bias = -8.0        # with something outside, the door is what matters
		if d.open:
			_add(w, out, d.id, c, far, bias, "shut", "shut")
			out.back().score = minf(out.back().score, far + bias)          # it can be behind one's back
		elif d.latched:
			var own := Finds.door(w, d)
			if not own.is_empty():
				_add(w, out, d.id, c, far, bias, own[0], own[1])
				continue
			match d._latch:
				"clinic":
					if w.campus.in_zone(p.pos, "clinic") or p.pos.y < d._mid.y:
						_add(w, out, d.id, c, far, bias, "unlatch", "unlatch")
					else:
						_add(w, out, d.id, c, far, bias, "knock", "knock")
				"lock" when d.id == InfoClub.ROOM and w.is_set("net_key"):
					_add(w, out, d.id, c, far, bias, "unlock", "unlock")
				"lock" when d.id == InfoClub.ROOM and InfoClub.knock(w):
					_add(w, out, d.id, c, far, bias, "knock", "knock")
				"lock":
					_add(w, out, d.id, c, far, bias, "pick_lock", "pick_door" if Items.at_hand(w, "pick") > 0 else "locked", "", "", Locks.pins(w, "door:" + d.id))
				"zhe":
					_add(w, out, d.id, c, far, bias, "knock", "knock")
				"":                     # the front doors of the dormitory after midnight
					_add(w, out, d.id, c, far, bias, "eve_shut", "locked")
				"chain":
					_add(w, out, d.id, c, far, bias, "locked", "locked")
				"key":
					_add(w, out, d.id, c, far, bias, "unlock" if w.is_set("has_key") else "locked", "unlock" if w.is_set("has_key") else "locked")
		elif d.plank > 0.0:
			if w.campus.in_zone(p.pos, "base"):
				_add(w, out, d.id, c, far, bias + 3.0, "pry", "pry", "brace", "brace")
			else:
				_add(w, out, d.id, c, far, bias, "boarded", "boarded")
		elif wedge_on(w, d.id):
			_add(w, out, d.id, c, far, bias + 6.0, "", "", "brace", "brace")
		else:
			_add(w, out, d.id, c, far, bias, "open", "open", "brace", "brace")


static func _spot(w: World, out: Array[Dictionary], id: String, anchor: String, tap: String, text: String, arg: Variant = "", bias := 0.0, dist := 27.0) -> void:
	var at := w.anchor(anchor)
	var d := at.distance_to(w.player.pos)
	if d < dist:
		_add(w, out, id, at, d, bias, tap, text, "", "", arg)


static func _spots(w: World, out: Array[Dictionary]) -> void:
	if not w._off and w.player.grab == "":           # just came out of these: they only take somebody back who asks
		var st := w.campus.stairs_at(w.player.pos, 40.0)
		if not st.is_empty():
			_add(w, out, "stairs", st.at, (st.at as Vector2).distance_to(w.player.pos), -4.0, "stairs", "stairs_up" if st.up else "stairs_down")
	var bat := w.held("battery")
	if w.player.hp < Tune.HP_MAX and (w.held("kit") != null or w.held("bandage") != null):
		out.append({"id": "self", "pos": w.player.pos, "score": 24.0, "tap": "heal", "text": "heal", "hold": "", "text2": "", "arg": ""})
	if Items.open(w):
		for id: String in Items.spots(w):
			if w.is_set("searched_" + id):
				continue
			var at := Items.spot_at(id)
			var d := at.distance_to(w.player.pos)
			if d < 31.0 and Items.in_front(w, id):
				var pins := Items.lock_of(w, id)
				if pins == 0:
					_add(w, out, "s_" + id, at, d, 4.0, "search", "tear" if id in ["bed_a", "bed_b"] else "search")
				else:
					_add(w, out, "s_" + id, at, d, 4.0, "pick_lock", "pick_lock" if Items.at_hand(w, "pick") > 0 else "need_pick", "", "", pins)
	if w.phase != "day":
		for q: Dictionary in w.campus.data.get("ext", []):
			var off := Vector2(q.x, float(q.y) + 14.0).distance_to(w.player.pos)
			if off < 24.0 and not w.flags.get("ext_open", {}).has(q.id):
				_add(w, out, "ext_" + String(q.id), Vector2(q.x, q.y), off, 2.0, "ext", "ext", "", "", q.id)
		if Baby.can_take(w):
			_spot(w, out, "pram", "pram", "baby_take", "baby_take", "", -4.0, 24.0)
		match Baby.state(w):
			"held":
				_spot(w, out, "baby_bed", "baby_bed", "baby_lay", "baby_lay", "", -14.0, 30.0)
			"home":
				if w.phase == "night" and float(w.flags.baby.hush) < 0.6:
					_spot(w, out, "baby_bed", "baby_bed", "baby_soothe", "baby_soothe", "", -6.0, 26.0)
	for q: Dictionary in w.campus.looks:
		var far: float = (q.pos as Vector2).distance_to(w.player.pos)
		if far < 24.0:
			_add(w, out, "look_" + String(q.id), q.pos, far, 6.0, "look_out", "look_out", "", "", q.id)
	if w.campus.anchors.has("stash") and Items.open(w):
		_spot(w, out, "stash", "stash", "stash", "stash", _loose(w), 6.0, 24.0)
	if w.phase == "dawn" and w.is_set("rolled"):
		_spot(w, out, "bed", "bedroll", "", "", "", 0.0, 24.0)
		if not out.is_empty() and out.back().id == "bed":
			var why := Days.can_wait(w)
			out.back().merge({"tap": "sleep" if why != "" else "", "text": "sleep_no" if why != "" else "", "hold": "" if why != "" else "sleep", "text2": "" if why != "" else "wait_dark", "arg": why}, true)
	match w.phase:
		"day":
			if w.is_set("tested"):
				_spot(w, out, "duty", "duty_board", "duty", "duty", "", 2.0, 30.0)
			if bat != null:
				_spot(w, out, "clinic_plug", "socket_clinic", "clinic_plug", "clinic_plug", "", -6.0)
			elif w.battery_at("clinic") != null:
				_spot(w, out, "clinic_plug", "socket_clinic", "clinic_pull", "clinic_pull", int(ceil(w.battery_at("clinic").charge)), 4.0)
		"night", "siren":
			if bat != null and w.battery_at("clinic") == null:
				_spot(w, out, "clinic_plug", "socket_clinic", "clinic_plug", "clinic_plug", "", -4.0)
			elif w.battery_at("clinic") != null:
				_spot(w, out, "clinic_plug", "socket_clinic", "clinic_pull", "clinic_pull", int(ceil(w.battery_at("clinic").charge)))
			_base_power(w, out, bat)
			if InfoClub.can_call(w):
				_spot(w, out, "intercom", "intercom", "intercom", "intercom")
			var bed := w.anchor("bedroll")
			if bed.distance_to(w.player.pos) < 24.0:
				var why := Story.can_sleep(w)
				var away := Story.missing(w)
				if why != "":
					_add(w, out, "bed", bed, bed.distance_to(w.player.pos), 0.0, "sleep", "sleep_no", "", "", why)
				else:      # a long press, because it ends the night for whoever is still outside
					_add(w, out, "bed", bed, bed.distance_to(w.player.pos), 0.0, "", "", "sleep", "sleep_away" if away > 0 else "sleep", away)
		"dawn":
			if w.is_set("rolling"):
				return          # everyone is looking at the roll book
			_base_power(w, out, bat)
			if not w.is_set("rolled"):
				_spot(w, out, "roll", "blackboard", "roll", "roll", "", -8.0, 34.0)
				return
			for m: Mate in w.mates.values():
				if not w.home(m.id):
					_spot(w, out, "seat_" + m.id, "seat_" + m.id, "clue", "clue_" + m.id, m.id)
			if not w.is_set("ate"):
				_spot(w, out, "breakfast", "seat_player", "breakfast", "breakfast", "", -5.0)
			_spot(w, out, "board", "blackboard", "plan", "plan", "", 0.0, 34.0)
			if w.home("cen") or InfoClub.done(w):
				_spot(w, out, "intercom", "intercom", "intercom", "intercom")
			if not w.is_set("took_supplies"):
				_spot(w, out, "supplies", "coop_supplies", "supplies", "supplies")


static func _loose(w: World) -> int:
	var n := 0
	for tid: String in w.player.bag:
		var th: Thing = w.things[tid]
		n += th.n if th.kind in Items.MATS and th.kind != "pick" else 0
	return n


static func _base_power(w: World, out: Array[Dictionary], bat: Thing) -> void:
	var strip := w.battery_at("strip")
	if strip == null:
		if bat != null:
			_spot(w, out, "strip", "socket_base", "strip_plug", "strip_plug", int(ceil(bat.charge)), -5.0)
	else:
		_spot(w, out, "strip", "socket_base", "strip_pull", "strip_pull", int(ceil(strip.charge)), 3.0)
	if w.is_set("meal_ready"):
		_spot(w, out, "cooker", "cooker", "eat", "eat", "", -6.0)
	elif not w.is_set("cooking") and not w.is_set("meal_done"):
		if strip != null and strip.charge >= Tune.MEAL_COST:
			_spot(w, out, "cooker", "cooker", "cook", "cook", int(Tune.MEAL_COST))
		elif not w.is_set("cold_done"):
			_spot(w, out, "cooker", "cooker", "cold", "cold", "", 4.0)
	if w.is_set("base_lamp"):
		_spot(w, out, "lamp", "base_lamp", "lamp_off", "lamp_off")
	elif strip != null and strip.charge > 0.0:
		_spot(w, out, "lamp", "base_lamp", "lamp_on", "lamp_on")


static func aside(w: World, m: Mate) -> bool:
	## Whoever walks along all the time is only meant when the player turns to them.
	return m.id == "yang" and m.mode == "follow" and w.player.face.dot((m.pos - w.player.pos).normalized()) < 0.6
