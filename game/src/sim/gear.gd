class_name Gear
extends RefCounted
## Movable objects and machines: speaker, cart, tables, batteries, lamps, doors.


# --------------------------------------------------------------------------
# Grabbing and pushing
# --------------------------------------------------------------------------
static func grab(w: World, p: Player, th: Thing) -> void:
	p.grab = th.id
	p.vel = Vector2.ZERO
	p._push_v = 0.0
	p._blocked = 0.0
	if th.kind == "cart":
		var h := Vector2.from_angle(th.head)
		if (p.pos - th.pos).dot(h) > 2.0:      # standing at the nose: take the other end
			th.head = wrapf(th.head + PI, -PI, PI)
			th._prev_head = th.head
		h = Vector2.from_angle(th.head)
		p.face = h
	else:
		if th.kind == "speaker":
			th.socket = ""
			var d := (th.pos - p.pos)
			p.grab_off = d.normalized() * 14.5 if d.length() > 1.0 else Vector2(14.5, 0)
		else:
			th.wedge = ""
			p.grab_off = th.pos - p.pos
		p.face = p.grab_off.normalized()
		w.settle()
	w.cue("grab", th.pos, {"kind": th.kind})


static func release(w: World, p: Player) -> void:
	var th: Thing = w.things[p.grab]
	p.grab = ""
	p.grab_latched = false
	p.vel = Vector2.ZERO
	if th.kind == "speaker":
		for k: String in ["socket_a", "socket_b"]:
			var a := w.anchor(k)
			if th.pos.distance_to(a) < 20.0:
				th.pos = a
				th.socket = k
				w.cue("plug", a, {"socket": k})
				break
		for m: Vector2 in [Vector2.ZERO]:
			w.shift(p, m)
	elif th.kind == "table":
		_snap_table(w, p, th)
		w.settle()
		w.shift(p, Vector2.ZERO, false)
	w.cue("release", th.pos, {"kind": th.kind, "wedge": th.wedge})


static func push(w: World, p: Player, want: Vector2, fast: bool) -> void:
	var th: Thing = w.things[p.grab]
	var from := th.pos
	var pfrom := p.pos
	match th.kind:
		"cart":
			var loaded := th.rider != "" or th.cargo != ""
			var top := Tune.CART_LOADED if loaded else Tune.CART_EMPTY
			if fast:
				top *= Tune.CART_RUN
				p.running = true
			drive(w, p, th, want, top)
			_wheels(w, p, th, from, p.running)
		"speaker":
			drag(w, p, th, want, Tune.PUSH_SPEAKER)
			if from.distance_to(th.pos) > 0.05:
				th._roll += from.distance_to(th.pos)
				if th._roll > 24.0:
					th._roll = 0.0
					w.cue("wheel", th.pos, {"kind": "speaker", "g": w.campus.ground(th.pos)})
					w.noise(th.pos, Tune.L_SPEAKER_ROLL, "roll", "player")
		"table":
			drag(w, p, th, want, Tune.PUSH_TABLE)
			if from.distance_to(th.pos) > 0.05:
				th._roll += from.distance_to(th.pos)
				if th._roll > 20.0:
					th._roll = 0.0
					w.cue("scrape", th.pos)
					w.noise(th.pos, Tune.L_TABLE, "table", "player")
	p.walked += pfrom.distance_to(p.pos)
	if want.length() > 0.3 and pfrom.distance_to(p.pos) < 0.12:
		p._blocked += Tune.DT
		if p._blocked > 0.3 and th.kind != "table":
			_nudge_door(w, p, th, want)
	else:
		p._blocked = 0.0


static func _nudge_door(w: World, p: Player, th: Thing, want: Vector2) -> void:
	## Both hands are busy, so an unlocked door gets hooked open with a foot. Not quiet.
	for d: Door in w.doors.values():
		if d.open or d.latched or d.broken or Reach.barred(w, d):
			continue
		if Campus.circle_rect(th.pos + want * 14.0, 13.0, d._rect) != Vector2.ZERO:
			swing(w, d, true, false, "player")
			p._blocked = 0.0
			return


static func _wheels(w: World, b: Body, th: Thing, from: Vector2, fast: bool) -> void:
	var d := from.distance_to(th.pos)
	if d < 0.05:
		return
	th._roll += d
	if th._roll > 26.0:
		th._roll = 0.0
		var g := w.campus.ground(th.pos)
		var loud := Tune.L_CART_RUN if fast else Tune.L_CART
		if g in ["g", "r"]:
			loud *= 0.7
		w.cue("wheel", th.pos, {"kind": "cart", "g": g, "run": fast})
		w.noise(th.pos, loud, "cart", b.id)


static func drive(w: World, b: Body, th: Thing, want: Vector2, top: float) -> void:
	## Wheelbarrow steering: the nose swings toward the wanted direction, and backing up
	## pulls the cart along behind.
	var dt := Tune.DT
	var loaded := th.rider != "" or th.cargo != ""
	var rate := (Tune.CART_TURN_LOADED if loaded else Tune.CART_TURN) * dt
	var speed := 0.0
	if want.length() > 0.1:
		var dir := want.normalized()
		var dot := Vector2.from_angle(th.head).dot(dir)
		if dot > -0.4:
			th.head = rotate_toward(th.head, dir.angle(), rate)
			speed = top * want.length() * clampf(0.35 + 0.65 * dot, 0.22, 1.0)
		else:
			th.head = rotate_toward(th.head, (-dir).angle(), rate)
			speed = -top * 0.74 * want.length() * clampf(-dot, 0.45, 1.0)
	b._push_v = move_toward(b._push_v, speed, (300.0 if absf(speed) > absf(b._push_v) else 620.0) * dt)
	var h := Vector2.from_angle(th.head)
	var at := b.pos + h * (b._push_v * dt + Tune.CART_HANDLE)
	var ask := at
	for _i in 3:
		at = _cart_out(w, at, h)
		var hand := at - h * Tune.CART_HANDLE
		var ok := _body_out(w, hand, b.r)
		if ok.distance_squared_to(hand) < 0.0004:
			break
		at += ok - hand
	at = _cart_out(w, at, h)
	th.pos = at
	b.pos = _body_out(w, at - h * Tune.CART_HANDLE, b.r)
	b.vel = (b.pos - b._prev) / dt
	b.face = h
	var lost := ask.distance_to(at)
	if lost > 0.5 and absf(b._push_v) > 34.0:
		w.cue("bump", th.pos + h * 12.0)
		w.noise(th.pos, 5.0, "bump", b.id)
		Cars.bump(w, th.pos + h * 14.0, 9.0)
		b._push_v *= 0.2
	elif lost > 0.12:
		b._push_v *= 0.9


static func _cart_out(w: World, at: Vector2, h: Vector2) -> Vector2:
	for _i in 2:
		for off: float in [6.0, -5.0]:
			var c := at + h * off
			at += _solid_out(w, c, Tune.CART_R) - c
	return at


static func _solid_out(w: World, c: Vector2, r: float) -> Vector2:
	var q := w.campus.push_out(c, r)
	if w._solid[w.campus.cell_index(q)]:
		for s in w._dyn:
			q += Campus.circle_rect(q, r, s)
		for s in w._dyn_low:
			q += Campus.circle_rect(q, r, s)
	var sp := w.speaker()
	if sp.at == "" and w.player.grab != sp.id:
		var d := q - sp.pos
		var need := r + 8.0
		if d.length_squared() < need * need and d.length() > 0.1:
			q += d.normalized() * (need - d.length())
	return q


static func _body_out(w: World, c: Vector2, r: float) -> Vector2:
	return _solid_out(w, c, r)


static func drag(w: World, p: Player, th: Thing, want: Vector2, top: float) -> void:
	## Speaker and tables move as one with whoever is holding them.
	var dt := Tune.DT
	p.vel = p.vel.move_toward(want * top, (260.0 if want != Vector2.ZERO else 700.0) * dt)
	var d := p.vel * dt
	if th.kind == "speaker":
		var at := _drag_out(w, th.pos + d)
		var me := w.campus.push_out(at - p.grab_off, p.r)
		me = _rects_out(w, me, p.r)
		at = _drag_out(w, me + p.grab_off)
		th.pos = at
		p.pos = _rects_out(w, w.campus.push_out(at - p.grab_off, p.r), p.r)
	else:
		for axis: Vector2 in [Vector2(d.x, 0), Vector2(0, d.y)]:
			if axis == Vector2.ZERO:
				continue
			var q := th.rect()
			q.position += axis
			var fits := table_fits(w, th, q)
			var me := p.pos + axis
			if fits and not _stands(w, p, me):
				# the table goes through but the shoulder catches: shuffle toward its middle
				var side := Vector2(0, signf(p.grab_off.y)) if axis.x != 0.0 else Vector2(signf(p.grab_off.x), 0)
				var gap := absf(p.grab_off.y) if axis.x != 0.0 else absf(p.grab_off.x)
				var step := side * minf(gap, 1.1)
				if gap > 0.4 and _stands(w, p, p.pos + step):
					p.pos += step
					p.grab_off -= step
					me = p.pos + axis
			if fits and _stands(w, p, me):
				th.pos += axis
				p.pos += axis
			elif axis.x != 0.0:
				p.vel.x = 0.0
			else:
				p.vel.y = 0.0
	if p.pos.distance_to(th.pos - p.grab_off) > 7.0:
		release(w, p)


static func _stands(w: World, p: Player, at: Vector2) -> bool:
	return _rects_out(w, w.campus.push_out(at, p.r), p.r).distance_squared_to(at) < 0.02


static func _drag_out(w: World, at: Vector2) -> Vector2:
	at = w.campus.push_out(at, 8.0)
	at = _rects_out(w, at, 8.0)
	var ct := w.cart()
	for off: float in [6.0, -5.0]:
		var c := ct.pos + Vector2.from_angle(ct.head) * off
		var d := at - c
		if d.length() < 15.5 and d.length() > 0.1:
			at += d.normalized() * (15.5 - d.length())
	return at


static func _rects_out(w: World, at: Vector2, r: float) -> Vector2:
	if w._solid[w.campus.cell_index(at)]:
		for q in w._dyn:
			at += Campus.circle_rect(at, r, q)
		for q in w._dyn_low:
			at += Campus.circle_rect(at, r, q)
	return at


static func table_fits(w: World, th: Thing, q: Rect2) -> bool:
	if not w.campus.rect_free(q):
		return false
	for s in w._dyn:
		if s.intersects(q):
			return false
	for t: Thing in w.things.values():
		if t == th or t.at != "":
			continue
		if t.kind == "table" and t.rect().intersects(q):
			return false
		if (t.kind == "speaker" or t.kind == "cart") and Campus.circle_rect(t.pos, 7.5, q) != Vector2.ZERO:
			return false
	return true


static func turn_table(w: World, p: Player, th: Thing) -> void:
	var half := Vector2(15, 7) if th.v == 0 else Vector2(7, 15)
	var next := Vector2(half.y, half.x)
	var off := p.grab_off
	var fresh := off
	if absf(off.x) / half.x > absf(off.y) / half.y:
		fresh = Vector2(signf(off.x) * (next.x + 6.5), clampf(off.y, -next.y + 4.0, next.y - 4.0))
	else:
		fresh = Vector2(clampf(off.x, -next.x + 4.0, next.x - 4.0), signf(off.y) * (next.y + 6.5))
	for nudge: Vector2 in [Vector2.ZERO, Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
		var at := p.pos + fresh + nudge
		if table_fits(w, th, Rect2(at - next, next * 2.0)):
			th.v = 1 - th.v
			th.pos = at
			p.grab_off = fresh + nudge
			w.cue("turn", at)
			return
	w.cue("no_room", th.pos)


static func wedge_spot(w: World, d: Door, side: float) -> Vector2:
	## Where a table across this door stands. Seen from above, the front of a wall hides whatever is in a deep
	## doorway behind it, so there the table stands in the room, right before the opening.
	if d._axis != "h":
		return d._mid + Vector2(side * 11.6, 0)
	var y := d._mid.y + side * 11.6
	if side < 0.0:
		var c := w.campus
		var row := int(y / 16.0)
		while row > 1 and int(d._mid.y / 16.0) - row < 4 and c.cells[c.cell_index(Vector2(d._rect.position.x - 8.0, row * 16.0 + 8.0))] in [Campus.WALL, Campus.FACE]:
			row -= 1
		if row < int(y / 16.0):
			y = row * 16.0 + 8.0
	return Vector2(d._mid.x, y)


static func show_tables(w: World) -> void:
	## Saves from before 0.3.1 have them inside the doorway, where nobody can see them.
	for th: Thing in w.things.values():
		var d: Door = w.doors.get(th.wedge) if th.kind == "table" and th.wedge != "" else null
		if d == null or d._axis != "h" or th.pos.y > d._mid.y:
			continue
		var at := wedge_spot(w, d, -1.0)
		if absf(at.y - th.pos.y) > 4.0 and table_fits(w, th, Rect2(at - Vector2(15, 7), Vector2(30, 14))):
			th.pos = at
			th._prev = at


static func _snap_table(w: World, p: Player, th: Thing) -> void:
	## Let go of a table beside a doorway and it drops squarely across it.
	th.wedge = ""
	for d: Door in w.doors.values():
		var side := signf(p.pos.y - d._mid.y) if d._axis == "h" else signf(p.pos.x - d._mid.x)
		if side == 0.0:
			side = 1.0
		var at := wedge_spot(w, d, side)
		var deep := d._mid + (Vector2(0, side * 11.6) if d._axis == "h" else Vector2(side * 11.6, 0))
		if minf(th.pos.distance_to(at), th.pos.distance_to(deep)) > 25.0:
			continue
		if at != deep and (p.pos.y - th.pos.y) * side < 0.0:
			continue          # they stand between the table and the door, and would shut themselves in
		var v := 0 if d._axis == "h" else 1
		var half := Vector2(15, 7) if v == 0 else Vector2(7, 15)
		if not table_fits(w, th, Rect2(at - half, half * 2.0)):
			continue
		if Campus.circle_rect(p.pos, p.r + 1.0, Rect2(at - half, half * 2.0)) != Vector2.ZERO:
			var away := at + (Vector2(0, side * 13.5) if v == 0 else Vector2(side * 13.5, 0))
			if not w.campus._clear_static(Vector2(p.pos.x, away.y) if v == 0 else Vector2(away.x, p.pos.y), p.r):
				continue
			if v == 0:
				p.pos.y = away.y
			else:
				p.pos.x = away.x
		th.pos = at
		th.v = v
		th.wedge = d.id
		w.cue("wedge", at, {"door": d.id})
		return


# --------------------------------------------------------------------------
# Song
# --------------------------------------------------------------------------
static func can_play(w: World) -> String:
	## Empty when the speaker can sound, otherwise the reason it cannot.
	var sp := w.speaker()
	if w.mains:
		return "" if sp.socket != "" else "no_socket"
	var b := w.battery_at("speaker")
	if b == null:
		return "no_battery"
	return "" if b.charge > 0.05 else "dead"


static func toggle_song(w: World) -> void:
	var sp := w.speaker()
	if sp.playing:
		sp.playing = false
		w.cue("song_stop", sp.pos, {"at": sp.song, "why": "remote"})
		return
	var why := can_play(w)
	if why != "":
		w.cue("song_no", w.player.pos, {"why": why})
		return
	sp.playing = true
	sp._roll = 0.0
	w.cue("song_start", sp.pos, {"at": sp.song})
	_pulse(w, sp)


static func set_volume(w: World, v: int) -> void:
	var sp := w.speaker()
	v = clampi(v, 0, Tune.VOLUMES.size() - 1)
	if v != sp.vol:
		sp.vol = v
		w.cue("volume", sp.pos, {"vol": v})


static func _pulse(w: World, sp: Thing) -> void:
	var sec := Tune.section(sp.song)
	w.noise(sp.pos, Tune.SONG[sec][3] * Tune.VOLUMES[sp.vol], "song", "speaker")


static func step(w: World) -> void:
	var dt := Tune.DT
	var sp := w.speaker()
	if sp.playing:
		var bat := w.battery_at("speaker")
		if not w.mains:
			if bat != null:
				bat.charge = maxf(0.0, bat.charge - Tune.VOLUME_DRAIN[sp.vol] * dt)
			if (bat == null or bat.charge <= 0.0) and sp.song < Tune.SONG_LEN - 0.1:
				sp.playing = false
				w.cue("song_stop", sp.pos, {"at": sp.song, "why": "dead"})
		elif sp.socket == "":
			sp.playing = false
			w.cue("song_stop", sp.pos, {"at": sp.song, "why": "no_socket"})
	if sp.playing:
		var was := Tune.section(sp.song)
		sp.song += dt
		if sp.song >= Tune.SONG_LEN:
			sp.song = 0.0
			sp.playing = false
			w.cue("song_end", sp.pos)
		else:
			var sec := Tune.section(sp.song)
			if sec != was:
				w.cue("section", sp.pos, {"sec": sec})
				if sec == 1:
					w.flags.erase("song_got")
				elif sec == 3:
					Sound.too_far(w)
			sp._roll += dt
			if sp._roll >= 0.8 or sec != was:
				sp._roll = 0.0
				_pulse(w, sp)
	_lamps(w, dt)
	for th: Thing in w.things.values():      # values() is a copy, so one may go while we look
		if th._fly_t >= 0.0:
			th._fly_t += dt
			if th._fly_t >= th._fly_len:
				th._fly_t = -1.0
				w.cue("can_land", th.pos, {"g": w.campus.ground(th.pos)})
				w.noise(th.pos, Tune.L_CAN, "can", "player")
				if Cars.bump(w, th.pos, 14.0):
					th.pos = w.campus.open_near(th.pos + Vector2(0, 14))
				th._ring = 8.0 if th.kind == "ring" else 0.0
				if Clubs.landed(w, th):
					w.things.erase(th.id)
		elif th._ring > 0.0:       # the alarm clock on the can goes on and on
			var was := th._ring
			th._ring -= dt
			if th._ring <= 0.0:
				w.things.erase(th.id)
				w.cue("ring_out", th.pos)
			elif th.kind == "boom":
				if int(was / 1.875) != int(th._ring / 1.875):
					w.cue("boom", th.pos)
					w.noise(th.pos, Clubs.L_BOOM, "boom", "player")
			elif int(was / 0.9) != int(th._ring / 0.9):
				w.cue("ring", th.pos)
				w.noise(th.pos, Tune.L_RING, "ring", "player")
	Clubs.tools(w)
	for d: Door in w.doors.values():
		_door(w, d, dt)


static func _lamps(w: World, dt: float) -> void:
	var c := w.battery_at("clinic")
	if w.mains:
		if c != null:
			c.charge = minf(Tune.BATTERY, c.charge + Tune.CHARGE_RATE * dt)
		return
	if w.is_set("clinic_lamp"):
		if c == null or c.charge <= 0.0:
			w.flags.clinic_lamp = false
			w.cue("lamp_out", w.anchor("clinic_lamp"))
		else:
			c.charge = maxf(0.0, c.charge - Tune.LAMP_DRAIN * dt)
	var b := w.battery_at("strip")
	if w.is_set("base_lamp"):
		if b == null or b.charge <= 0.0:
			w.flags.base_lamp = false
			w.cue("lamp_out", w.anchor("socket_base"))
		else:
			b.charge = maxf(0.0, b.charge - Tune.NIGHT_LAMP_DRAIN * dt)
	if w.is_set("cooking"):
		var was: float = w.flags.get("cook_t", 0.0)
		w.flags.cook_t = was + dt
		if int(was / 1.3) != int(float(w.flags.cook_t) / 1.3):
			w.noise(w.anchor("cooker"), Tune.L_COOK, "cook", "base")
		if w.flags.cook_t >= 10.0:
			w.flags.cooking = false
			w.flags.meal_ready = true
			w.cue("meal_ready", w.anchor("cooker"))


# --------------------------------------------------------------------------
# Doors
# --------------------------------------------------------------------------
static func swing(w: World, d: Door, open: bool, quiet: bool, who: String) -> void:
	if d.broken or d.open == open:
		return
	if open and (d.latched or d.plank > 0.0):
		return
	d.open = open
	d._slow = quiet
	w.cue("door", d._mid, {"id": d.id, "open": open, "quiet": quiet, "kind": d._kind})
	w.noise(d._mid, East.door_loud(d, Tune.L_DOOR_SNEAK if quiet else Tune.L_DOOR, quiet), "door", who)


static func _door(w: World, d: Door, dt: float) -> void:
	d._shake = maxf(0.0, d._shake - dt * 5.0)
	d._attackers = 0
	if d.broken:
		d.slide = 1.0
		return
	var goal := 1.0 if d.open else 0.0
	if d.slide == goal:
		return
	if not d.open and d.slide > 0.35:
		var q := d._rect.grow(1.0)
		for b in w.bodies():
			if b is Sick and (b as Sick).delay > 0.0:
				continue
			if Campus.circle_rect(b.pos, b.r, q) != Vector2.ZERO:
				if d.slide <= 0.62:
					d.open = true
					w.cue("door_blocked", d._mid, {"id": d.id, "by": b.id})
					var p := w.player
					if p._shut_t > 0.0 and p._came == d.id and b is Mate:       # it is pulled to again once they are out of the way
						p._behind = d.id
						p._behind_t = Tune.DOOR_WAIT
						p._behind_in = true
					return
				d.slide = maxf(0.62, d.slide - dt / 0.4)
				return
		for th: Thing in w.things.values():
			if th.at != "":
				continue
			var hit := false
			if th.kind == "table":
				hit = th.rect().intersects(d._rect)
			elif th.kind == "speaker" or th.kind == "cart":
				hit = Campus.circle_rect(th.pos, 8.0, d._rect) != Vector2.ZERO
			if hit:
				d.open = true
				w.cue("door_blocked", d._mid, {"id": d.id, "by": th.id})
				return
	var was := d.blocks()
	d.slide = move_toward(d.slide, goal, dt / East.door_time(d, 0.75 if d._slow else 0.3))
	if d.blocks() != was:
		w._dirty = true
	if d.slide == goal and not d.open:
		w.cue("door_shut", d._mid, {"id": d.id, "quiet": d._slow})


static func door_hit(w: World, d: Door, power: float, angry: bool) -> void:
	var soft := 1.0
	for th: Thing in w.things.values():
		if th.kind == "table" and th.wedge == d.id:
			soft = Tune.BRACE
	if w.player.brace == d.id:
		soft *= Tune.BRACE
	for m: Mate in w.mates.values():
		if m.brace == d.id and m.mode == "hold" and m.pos.distance_to(d._mid) < 30.0:
			soft *= Tune.BRACE_MATE
	if Clubs.holding(w, d.id) or Pals.holding(w, d.id):
		soft *= Tune.BRACE_MATE
	var before := d.hp
	power *= soft
	if d.plank > 0.0 and power > 0.0:       # the boards go first
		var cut := minf(d.plank, power)
		d.plank -= cut
		power -= cut
		if d.plank <= 0.0:
			w._dirty = true
			w.cue("plank_broken", d._mid, {"id": d.id})
	if power >= d.hp and Pals.last_stand(w, d):
		return
	d.hp -= power
	d._shake = 1.0 if angry else 0.45
	w.cue("bang", d._mid, {"id": d.id, "angry": angry, "hp": d.hp / d._hp_max, "kind": d._kind})
	for mark: float in [0.5, 0.2]:
		if before > d._hp_max * mark and d.hp <= d._hp_max * mark:
			w.cue("door_crack", d._mid, {"id": d.id, "left": mark})
	if d.hp <= 0.0:
		break_door(w, d)


static func break_door(w: World, d: Door) -> void:
	d.hp = 0.0
	d.broken = true
	d.latched = false
	d.slide = 1.0
	w._dirty = true
	w.cue("door_broken", d._mid, {"id": d.id, "kind": d._kind})
	if d._kind == "curtain":          # torn off its rail
		w.noise(d._mid, 2.0, "put", d.id)
		return
	w.mark("glass" if d._kind == "slide" else "papers", d._mid + Vector2(0, 14))
	w.noise(d._mid, Tune.L_CRASH, "crash", d.id)


static func table_hit(w: World, th: Thing, power: float) -> void:
	th.hp -= power
	w.cue("bang", th.pos, {"id": th.id, "angry": true, "hp": th.hp / Tune.TABLE_HP, "kind": "table"})
	if th.hp <= 0.0:      # it is shoved aside rather than destroyed
		th.hp = Tune.TABLE_HP * 0.5
		var d: Door = w.doors.get(th.wedge)
		th.wedge = ""
		if d != null:
			var side := (th.pos - d._mid).normalized()
			for k: float in [22.0, 30.0, 38.0]:
				var q := th.rect()
				q.position += side * k
				if table_fits(w, th, q):
					th.pos += side * k
					break
		w._dirty = true
		w.cue("table_moved", th.pos, {"id": th.id})
