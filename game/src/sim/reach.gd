class_name Reach
extends RefCounted
## What the player could use right now. One sorted list feeds the prompt on screen,
## the E key and the tests, so the prompt can never promise something else.
## Each entry: id, pos, score (lower wins), tap / hold (verbs), text / text2 (label keys), arg.


static func list(w: World) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_things(w, out)
	_mates(w, out)
	_doors(w, out)
	_spots(w, out)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score < b.score)
	return out


static func _add(w: World, out: Array[Dictionary], id: String, at: Vector2, dist: float, bias: float, tap: String, text: String, hold := "", text2 := "", arg: Variant = "") -> void:
	var p := w.player
	var to := at - p.pos
	var facing := 0.0 if to.length() < 6.0 else p.face.dot(to.normalized())
	out.append({"id": id, "pos": at, "score": dist - facing * 7.0 + bias, "tap": tap, "text": text, "hold": hold, "text2": text2, "arg": arg})


static func _things(w: World, out: Array[Dictionary]) -> void:
	var p := w.player
	for th: Thing in w.things.values():
		if th.at != "" or th._fly_t >= 0.0:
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
					_add(w, out, th.id, th.pos, d - 9.0, 0.0, tap, text, "push", "push_speaker", arg)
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
					_add(w, out, th.id, th.pos, near - 8.0, 0.0, tap, text, "push", "push_cart")
			"table":
				var q := th.rect()
				var c := Vector2(clampf(p.pos.x, q.position.x, q.end.x), clampf(p.pos.y, q.position.y, q.end.y))
				if c.distance_to(p.pos) < 13.0 and not p.sneak:
					_add(w, out, th.id, th.pos, c.distance_to(p.pos), 5.0, "", "", "push", "push_table")
			_:
				if d < 20.0:
					_add(w, out, th.id, th.pos, d, -2.0, "pick", "pick_" + th.kind, "", "", int(ceil(th.charge)))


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
		if d > (36.0 if m.mode == "hide" else 30.0) or m.mode in ["ride", "push", "flee"]:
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
			var by_cart := ct.rider == "" and ct.cargo == "" and ct.pos.distance_to(m.pos) < 48.0
			if by_cart:
				_add(w, out, m.id, m.pos, d, -10.0, "board", "board")
			elif m.mode in ["lean", "follow"]:
				_add(w, out, m.id, m.pos, d, 2.0, "wait", "wait_man")
			else:
				_add(w, out, m.id, m.pos, d, -6.0, "support", "support")
		elif m.id == "you" and ct.rider != "" and ct.pos.distance_to(m.pos) < 70.0:
			_add(w, out, m.id, m.pos, d, -5.0, "you_push", "you_push")
		elif w.campus.in_zone(m.pos, "base") and m.mode == "seat":
			_add(w, out, m.id, m.pos, d, 8.0, "talk", "talk_" + m.id)
		elif m.mode in ["follow", "lean"]:
			_add(w, out, m.id, m.pos, d, 6.0, "wait", "wait_" + m.id)
		else:
			_add(w, out, m.id, m.pos, d, -3.0, "follow", "follow_" + m.id)


static func wedge_on(w: World, door_id: String) -> bool:
	for th: Thing in w.things.values():
		if th.kind == "table" and th.wedge == door_id:
			return true
	return false


static func _doors(w: World, out: Array[Dictionary]) -> void:
	var p := w.player
	for d: Door in w.doors.values():
		if d.broken or d.id == "gate":
			continue
		var q := d._rect
		var c := Vector2(clampf(p.pos.x, q.position.x, q.end.x), clampf(p.pos.y, q.position.y, q.end.y))
		var far := c.distance_to(p.pos)
		if far > 21.0:
			continue
		if d.open and far < 5.5:
			continue           # standing in the doorway
		var bias := 0.0
		if w.danger_near(d._mid, 60.0) and w.phase != "day":
			bias = -8.0        # with something outside, the door is what matters
		if d.open:
			_add(w, out, d.id, c, far, bias, "shut", "shut")
		elif d.latched:
			match d._latch:
				"clinic":
					if w.campus.in_zone(p.pos, "clinic") or p.pos.y < d._mid.y:
						_add(w, out, d.id, c, far, bias, "unlatch", "unlatch")
					else:
						_add(w, out, d.id, c, far, bias, "knock", "knock")
				"key":
					_add(w, out, d.id, c, far, bias, "unlock" if w.is_set("has_key") else "locked", "unlock" if w.is_set("has_key") else "locked")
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
	var bat := w.held("battery")
	if w.player.hp < Tune.HP_MAX and w.held("kit") != null:
		out.append({"id": "self", "pos": w.player.pos, "score": 24.0, "tap": "heal", "text": "heal", "hold": "", "text2": "", "arg": ""})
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
			var bed := w.anchor("bedroll")
			if bed.distance_to(w.player.pos) < 24.0:
				var why := Story.can_sleep(w)
				var away := 3 - w.home_mates().size()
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
				if not w.campus.in_zone(m.pos, "base"):
					_spot(w, out, "seat_" + m.id, "seat_" + m.id, "clue", "clue_" + m.id, m.id)
			if not w.is_set("ate"):
				_spot(w, out, "breakfast", "seat_player", "breakfast", "breakfast", "", -5.0)
			_spot(w, out, "board", "blackboard", "plan", "plan", "", 0.0, 34.0)
			if w.campus.in_zone((w.mates.cen as Mate).pos, "base"):
				_spot(w, out, "intercom", "intercom", "intercom", "intercom")
			if not w.is_set("took_supplies"):
				_spot(w, out, "supplies", "coop_supplies", "supplies", "supplies")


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
