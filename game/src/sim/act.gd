class_name Act
extends RefCounted
## Everything the player's body can do, driven only by Orders.

const HOLD_AFTER := 0.2       ## tap versus hold on the same key


static func step(w: World, o: Orders) -> void:
	var p := w.player
	var dt := Tune.DT
	p.t += dt
	p.iframe = maxf(0.0, p.iframe - dt)
	p.hurt_t = maxf(0.0, p.hurt_t - dt)
	p.throw_t = maxf(0.0, p.throw_t - dt)
	if p.hp <= 0:
		p.vel = p.vel.move_toward(Vector2.ZERO, 10.0)
		w.shift(p, p.vel * dt)
		return
	if w.phase == "eve":         # nobody fights, throws or plays music tonight
		if w.is_set("resting"):
			p.vel = Vector2.ZERO
			return
		p.latch = o.toggle_grab
		p.stamina_max = p.air_max()
		p.stamina = p.stamina_max
		if o.call_tap or o.call_hold:
			Eve.beckon(w)
		_focus(w, p, o)
		_use(w, p, o)
		_work(w, p, o)
		_move(w, p, o)
		return
	if w.is_set("resting") and (o.move.length() > 0.4 or o.use_hit or o.shove or o.throw or p.hurt_t > 0.0):
		Story.stop_rest(w, "self")
	p.latch = o.toggle_grab
	if w.flags.has("look"):
		if o.move.length() > 0.4 or o.use_hit or o.shove or p.hurt_t > 0.0:
			w.cue("look_off", w.eye(), {"id": w.flags.look})
			w.flags.erase("look")
		return
	if w.flags.has("lock"):
		Locks.step(w, o)
		p.vel = Vector2.ZERO
		return
	if p.cradle:             # both arms are full
		if o.strike or o.shove or o.throw:
			w.cue("full", p.pos, {"why": "baby"})
		o.strike = false
		o.shove = false
		o.throw = false
	_doorways(w, p)
	_focus(w, p, o)
	_use(w, p, o)
	_strike(w, p, o)
	_shove(w, p, o)
	_throw(w, p, o)
	if o.heal:
		_patch(w, p)
	if o.remote:
		Gear.toggle_song(w)
	if o.volume != 0:
		Gear.set_volume(w, w.speaker().vol + o.volume)
	if o.call_tap:
		call_mates(w, false)
	if o.call_hold:
		call_mates(w, true)
	if o.drop and not p.bag.is_empty() and p.busy == "":
		put_down(w, p.bag.back())
	if o.rotate and p.grab != "" and w.things[p.grab].kind == "table":
		Gear.turn_table(w, p, w.things[p.grab])
	_work(w, p, o)
	_move(w, p, o)
	for tid: String in p.bag:
		w.things[tid].pos = p.pos
	for slot: String in p.gear:
		if p.gear[slot] != "":
			w.things[p.gear[slot]].pos = p.pos


# --------------------------------------------------------------------------
# Walking
# --------------------------------------------------------------------------
static func _move(w: World, p: Player, o: Orders) -> void:
	var dt := Tune.DT
	var want := o.move.limit_length(1.0)
	var pushing := want.length_squared() > 0.02
	p.running = false
	if p.brace != "" or p.busy != "":
		want = Vector2.ZERO
	if p.stamina <= 0.0:
		p._winded = true
	elif p.stamina > 24.0:
		p._winded = false
	var can_run := o.run and pushing and not p._winded and p.hurt_t <= 0.0 and w.held("crate") == null
	if p.grab != "":
		p.sneak = false
		Gear.push(w, p, want, can_run)
	else:
		var under := _under_table(w, p)
		p.sneak = (o.sneak or under) and p.brace == ""
		var top := Tune.WALK
		if p.sneak:
			top = Tune.SNEAK
		elif can_run:
			top = Tune.RUN
			p.running = pushing
		if w.held("crate") != null:
			top *= 0.7
		for m: Mate in w.mates.values():
			if m.mode == "lean":
				top = minf(top, Tune.SUPPORT)
				p.running = false
		if p.shove_t > 0.0:
			top *= 0.3
		elif p.swing_t > 0.0:
			top *= 0.55
		elif p.spraying:
			top *= 0.6
			p.running = false
		if p.hurt_t > 0.0:
			p.vel = p.vel.move_toward(want * top * 0.5, 420.0 * dt)
		else:
			p.vel = p.vel.move_toward(want * top, (Tune.ACCEL if pushing else Tune.DECEL) * dt)
		var from := p.pos
		w.shift(p, p.vel * dt, p.sneak)
		var moved := p.pos - from
		if moved.length() < p.vel.length() * dt * 0.6 * (East.WADE if w.campus.shallow[w.campus.cell_index(from)] else 1.0):
			p.vel = moved / dt
		p.walked += moved.length()
		if pushing and p.shove_t <= 0.0 and p.swing_t <= 0.0 and not p.spraying and want != Vector2.ZERO:
			p.turn_to(want, 0.36)
		p._step += moved.length()
		_footstep(w, p)
	_breathe(p, want)


static func _under_table(w: World, p: Player) -> bool:
	for q in w._dyn_low:
		if Campus.circle_rect(p.pos, p.r - 0.5, q) != Vector2.ZERO:
			return true
	return false


static func _footstep(w: World, p: Player) -> void:
	var stride := 24.0 if p.running else (14.0 if p.sneak else 18.0)
	if p._step < stride:
		return
	p._step = 0.0
	var g := w.campus.ground(p.pos)
	var loud := Tune.L_RUN if p.running else (Tune.L_SNEAK if p.sneak else Tune.L_WALK)
	if g == "g":
		loud *= 0.8
	elif g == "w":
		loud *= 1.15
	loud = East.tread(w, p, g, loud)
	w.cue("step", p.pos, {"who": "player", "g": g, "run": p.running, "sneak": p.sneak})
	w.noise(p.pos, loud, "run" if p.running else "step", "player")


static func _breathe(p: Player, want: Vector2) -> void:
	var dt := Tune.DT
	if p.running and want != Vector2.ZERO:
		p.stamina = maxf(0.0, p.stamina - Tune.STAMINA_RUN * dt)
		p.stamina_max = maxf(58.0, p.stamina_max - 0.42 * dt)
		p.stamina_wait = Tune.STAMINA_DELAY
	elif p.stamina_wait > 0.0:
		p.stamina_wait -= dt
	else:
		var rate := Tune.STAMINA_REGEN * (1.0 if want == Vector2.ZERO else 0.75) * (0.6 if p.food < Tune.FOOD_LOW else 1.0)
		p.stamina = minf(p.stamina_max, p.stamina + rate * dt)
	p.stamina = minf(p.stamina, p.stamina_max if p.food > 0.0 else minf(p.stamina_max, Tune.FOOD_EMPTY_AIR))


# --------------------------------------------------------------------------
# Strike, shove and throw
# --------------------------------------------------------------------------
static func armed(w: World) -> Thing:
	## The weapon in the fist, if there is one and an arm free to use it.
	return Items.worn(w, "weapon") if w.held("crate") == null else null


static func _strike(w: World, p: Player, o: Orders) -> void:
	var th := armed(w)
	if p.swing_t > 0.0:
		var m: Dictionary = Items.WEAPON.get(th.kind if th != null else "mop")
		p.swing_t -= Tune.DT
		if not p._swing_done and p.swing_t <= m.time - m.land:
			p._swing_done = true
			if th != null:
				_land_swing(w, p, th, m)
		return
	if not o.strike or p.hurt_t > 0.0 or p.shove_t > 0.0 or Spray.ready(w) != null:
		return
	if th == null:
		o.shove = true
		return
	if p.grab != "":
		Gear.release(w, p)
	_stop_work(w, p)
	p.brace = ""
	var d := (o.aim - p.pos) if o.has_aim else p.face
	p._shove_dir = d.normalized() if d.length() > 1.0 else p.face
	p.face = p._shove_dir
	p.swing_t = Items.WEAPON[th.kind].time
	p._swing_done = false
	w.cue("swing", p.pos, {"dir": p._shove_dir, "kind": th.kind})


static func _land_swing(w: World, p: Player, th: Thing, m: Dictionary) -> void:
	## Hits the nearest one hard and a second one beside it half as hard.
	var weak: bool = p.stamina < m.cost * 0.6
	var order: Array[Sick] = []
	for s in w.sick:
		var d := s.pos - p.pos
		if s.delay > 0.0 or s.hp <= 0.0 or d.length() > m.reach:
			continue
		if (d.length() > 9.0 and d.normalized().dot(p._shove_dir) < m.arc) or not w.sees(p.pos, s.pos, false):
			continue
		order.append(s)
	order.sort_custom(func(a: Sick, b: Sick) -> bool: return a.pos.distance_squared_to(p.pos) < b.pos.distance_squared_to(p.pos))
	var arm := 1.0 + 0.2 * int(p.skill.arm)
	for i in mini(2, order.size()):
		var s := order[i]
		var dmg: float = m.dmg * arm * (0.5 if weak else 1.0) * (1.0 if i == 0 else 0.5)
		var sly := p.sneak and s.tgt == "" and s.notice < 0.5
		if sly:
			dmg *= Tune.AMBUSH
		var dir := ((s.pos - p.pos).normalized() + p._shove_dir).normalized()
		Infected.wound(w, s, dmg, dir, m.knock * (0.6 if weak else 1.0), p)
	p.stamina = maxf(0.0, p.stamina - m.cost * (1.0 - 0.1 * int(p.skill.arm)))
	p.stamina_wait = 0.8
	if order.is_empty() and Cars.bump(w, p.pos + p._shove_dir * 14.0, 16.0):
		w.cue("car_hit", p.pos + p._shove_dir * 16.0)
	if order.is_empty():
		w.cue("swing_miss", p.pos + p._shove_dir * 16.0, {"dir": p._shove_dir, "kind": th.kind})
		return
	w.cue("swing_hit", p.pos + p._shove_dir * 18.0, {"dir": p._shove_dir, "kind": th.kind, "n": mini(2, order.size()), "weak": weak})
	w.noise(p.pos, m.loud, "hit", "player")
	Items.wear_down(w, "weapon", 1.0)


static func _patch(w: World, p: Player) -> void:
	## The quick way to a dressing: whatever is in the bag, the small one first.
	if p.busy != "" or p.grab != "" or p.brace != "":
		return
	var th := w.held("bandage")
	if th == null:
		th = w.held("kit")
	if p.hp >= Tune.HP_MAX:
		w.cue("heal_no", p.pos, {"why": "well"})
	elif th == null:
		w.cue("heal_no", p.pos, {"why": "no_dressing"})
	else:
		start_work(w, "heal", 1.8, th.id)


static func _shove(w: World, p: Player, o: Orders) -> void:
	if p.shove_t > 0.0:
		p.shove_t -= Tune.DT
		if not p._shove_done and p.shove_t <= Tune.SHOVE_TIME - Tune.SHOVE_LAND:
			p._shove_done = true
			_land_shove(w, p)
		return
	if not o.shove or p.hurt_t > 0.0 or p.swing_t > 0.0:
		return
	if p.grab != "":
		Gear.release(w, p)
	_stop_work(w, p)
	p.brace = ""
	var d := (o.aim - p.pos) if o.has_aim else p.face
	p._shove_dir = d.normalized() if d.length() > 1.0 else p.face
	p.face = p._shove_dir
	p.shove_t = Tune.SHOVE_TIME
	p._shove_done = false
	p.vel += p._shove_dir * 46.0
	w.cue("shove", p.pos, {"dir": p._shove_dir})


static func _land_shove(w: World, p: Player) -> void:
	var weak := p.stamina < Tune.SHOVE_COST
	var hit := 0
	var order: Array[Sick] = []
	for s in w.sick:
		if s.delay <= 0.0 and s.hp > 0.0 and s.pos.distance_to(p.pos) < Tune.SHOVE_REACH:
			order.append(s)
	order.sort_custom(func(a: Sick, b: Sick) -> bool: return a.pos.distance_squared_to(p.pos) < b.pos.distance_squared_to(p.pos))
	for s in order:
		var d := s.pos - p.pos
		if d.length() > 9.0 and d.normalized().dot(p._shove_dir) < 0.35:
			continue
		if not w.sees(p.pos, s.pos, false):
			continue
		Infected.knock(w, s, (d.normalized() + p._shove_dir).normalized(), 0.55 if weak else 1.0, p)
		hit += 1
		if hit >= 3:
			break
	p.stamina = maxf(0.0, p.stamina - Tune.SHOVE_COST)
	p.stamina_wait = 0.8
	if hit > 0:
		w.flags["shoves"] = int(w.flags.get("shoves", 0)) + hit
		w.cue("shove_hit", p.pos + p._shove_dir * 14.0, {"n": hit, "dir": p._shove_dir})
		w.noise(p.pos, Tune.L_SHOVE, "shove", "player")
	else:
		if Cars.bump(w, p.pos + p._shove_dir * 12.0, 14.0):
			w.cue("car_hit", p.pos + p._shove_dir * 14.0)
		w.cue("shove_miss", p.pos + p._shove_dir * 14.0, {"dir": p._shove_dir})


static func _throw(w: World, p: Player, o: Orders) -> void:
	if not o.throw or p.throw_t > 0.0 or p.hurt_t > 0.0 or not p.grab in ["", "cart"] or w.held("crate") != null:
		return
	var can := to_throw(w)
	if can == null:
		w.cue("empty_hand", p.pos)
		return
	var d := (o.aim - p.pos) if o.has_aim else p.face * 120.0
	if can.kind == "mega":
		Clubs.shout(w, can, p.pos + d)
		return
	var land := landing(w, p.pos, p.pos + d.limit_length(Clubs.BOOM_FAR if can.kind == "boom" else Tune.THROW_MAX))
	p.bag.erase(can.id)
	p.throw_t = 0.36
	p.face = d.normalized()
	can.at = ""
	can.pos = land
	can._fly_from = p.pos
	can._fly_to = land
	can._fly_t = 0.0
	can._fly_len = maxf(0.22, p.pos.distance_to(land) / Tune.THROW_SPEED)
	w.cue("throw", p.pos, {"to": land})


static func to_throw(w: World) -> Thing:
	## What the next throw uses: the can or alarm that went into the bag last.
	for i in range(w.player.bag.size() - 1, -1, -1):
		var th: Thing = w.things[w.player.bag[i]]
		if th.kind in Clubs.TOSS:
			return th
	return null


static func landing(w: World, a: Vector2, b: Vector2) -> Vector2:
	## Where a lobbed can comes down: over counters and hedges, never through walls,
	## glass or shut doors.
	var n := int(a.distance_to(b) / 4.0) + 1
	var ok := a
	for i in range(1, n + 1):
		var q := a.lerp(b, float(i) / n)
		var code := w.campus.cells[w.campus.cell_index(q)]
		if code in [Campus.WALL, Campus.FACE, Campus.GLASS, Campus.TALL, Campus.VOID]:
			break
		var shut := false
		for r in w._dyn:
			if r.grow(2.0).has_point(q):
				shut = true
		if shut:
			break
		if code == Campus.FREE and w.campus._clear_static(q, 3.0):
			ok = q
		elif not Cars.at(w, q, 2.0).is_empty():        # comes down on somebody's roof
			ok = q
			break
	return ok


static func hurt(w: World, from: Vector2) -> void:
	var p := w.player
	if p.iframe > 0.0 or p.hp <= 0:
		return
	if p.grab != "":
		Gear.release(w, p)
	_stop_work(w, p)
	p.brace = ""
	var guard := Items.worn(w, "body")
	if guard != null:
		Items.wear_down(w, "body", 1.0)
	else:
		p.hp -= 1
	p.iframe = Tune.IFRAMES
	p.hurt_t = 0.26
	p.shove_t = 0.0
	p.swing_t = 0.0
	var d := (p.pos - from).normalized()
	p.vel = d * 150.0
	w.cue("hurt", p.pos, {"hp": p.hp, "dir": d, "soaked": guard != null})
	for s in w.sick:   # the crowd reels too, which opens a way out
		if s.delay <= 0.0 and s.pos.distance_to(p.pos) < 44.0:
			Infected.knock(w, s, (s.pos - p.pos).normalized(), 0.6, p)
	if p.hp <= 0:
		w.cue("down", p.pos)
		w.flags["down_clock"] = w.clock
		w.flags["down_place"] = w.campus.zone_id(p.pos)


# --------------------------------------------------------------------------
# Choosing a target and using it
# --------------------------------------------------------------------------
static func _doorways(w: World, p: Player) -> void:
	## Getting inside with something at one's heels is no moment for turning round and taking aim: the door one comes through
	## stays at hand for a while, and a hand that was early pulls it shut on the way.
	p._came_t = maxf(0.0, p._came_t - Tune.DT)
	p._behind_t = maxf(0.0, p._behind_t - Tune.DT)
	p._shut_t = maxf(0.0, p._shut_t - Tune.DT)
	for d: Door in w.doors.values():
		if d.open and not d.broken and d._kind != "gate" and absf(d._mid.x - p.pos.x) < 48.0 and absf(d._mid.y - p.pos.y) < 48.0 and in_doorway(p, d):
			p._came = d.id
			p._came_t = Tune.DOOR_BACK
			if p._behind == d.id:
				p._behind_in = true
	if p._behind == "":
		return
	var q: Door = w.doors.get(p._behind)
	if q == null or not q.open or q.broken:
		p._behind = ""
	elif p._behind_in and not in_doorway(p, q):
		if p._behind_t > 0.0 and coming(w, p, q):
			return
		p._behind = ""
		p._shut_t = Tune.DOOR_KEEP
		Gear.swing(w, q, false, p.sneak, "player")
	elif p._behind_t <= 0.0:
		p._behind = ""
	elif not p._behind_in:          # they stopped short of it or turned away: then it is to be shut from this side
		p._behind_still = 0.0 if p.vel.length_squared() > 400.0 and p.vel.dot(q._mid - p.pos) > 0.0 else p._behind_still + Tune.DT
		if p._behind_still > 0.2:
			p._behind = ""
			Gear.swing(w, q, false, p.sneak, "player")


static func coming(w: World, p: Player, d: Door) -> bool:
	## A companion right behind, on the way through this door, with none of them any nearer to it.
	for m: Mate in w.mates.values():
		var to := d._mid - m.pos
		var far := to.length()
		var here := Campus.circle_rect(m.pos, m.r + 2.0, d._rect) != Vector2.ZERO
		if far > 135.0 or m.mode in ["hide", "down", "dead"] or not (here or (m.vel.dot(to / maxf(far, 1.0)) > 20.0 and side(d, m.pos) != side(d, p.pos))):
			continue
		if here or not w.sick.any(func(s: Sick) -> bool: return s.delay <= 0.0 and s.pos.distance_to(d._mid) < far + 8.0 and side(d, s.pos) != side(d, p.pos)):
			return true
	return false


static func side(d: Door, at: Vector2) -> bool:
	return at.x > d._mid.x if d._axis == "v" else at.y > d._mid.y


static func in_doorway(p: Player, d: Door) -> bool:
	return Campus.circle_rect(p.pos, p.r + 2.0, d._rect) != Vector2.ZERO


static func _focus(w: World, p: Player, o: Orders) -> void:
	if p.grab != "" or p.busy != "" or p.brace != "":
		return
	var list := Reach.list(w)
	w.flags.erase("_n")
	if list.is_empty():
		p._focus = ""
		return
	var cur := -1
	for i in list.size():
		if list[i].id == p._focus:
			cur = i
	if o.next and list.size() > 1:
		cur = (maxi(cur, 0) + 1) % list.size()
		p._focus = list[cur].id
		p._mark = p.pos
		w.cue("pick_next", list[cur].pos)
		return
	if cur >= 0 and p._mark.distance_to(p.pos) < 12.0:
		return        # a deliberate choice sticks until the player walks off
	if cur < 0 or list[0].score < list[cur].score - 5.0:
		p._focus = list[0].id


static func focus_info(w: World) -> Dictionary:
	if w.player._focus == "" or w.player.hp <= 0:
		return {}
	for d in Reach.list(w):
		if d.id == w.player._focus:
			return d
	return {}


static func _use(w: World, p: Player, o: Orders) -> void:
	if p.grab != "":
		var let_go := o.use_hit if p.grab_latched else not o.use
		if let_go:
			Gear.release(w, p)
		return
	if p.brace != "":
		var d: Door = w.doors[p.brace]
		if not o.use or d.broken or d.open or d._rect.grow(14.0).get_center().distance_to(p.pos) > 40.0:
			p.brace = ""
		return
	if p.busy != "":
		return
	if o.use_hit:
		var f := focus_info(w)
		if f.is_empty():
			w.cue("nothing", p.pos)
			return
		if f.hold == "":
			Verbs.run(w, f.tap, f)
			return
		p._press_t = 0.0
		p._press_on = f.id
		if f.tap == "":
			_begin_hold(w, p, o, f)
		return
	if p._press_t >= 0.0:
		var f := focus_info(w)
		if f.is_empty() or f.id != p._press_on:
			p._press_t = -1.0
			return
		if o.use:
			p._press_t += Tune.DT
			if p._press_t >= HOLD_AFTER and f.hold != "":
				_begin_hold(w, p, o, f)
		else:
			p._press_t = -1.0
			Verbs.run(w, f.tap, f)


static func _begin_hold(w: World, p: Player, o: Orders, f: Dictionary) -> void:
	p._press_t = -1.0
	match f.hold:
		"push":
			take_hold(w, p, w.things[f.id], o.toggle_grab)
		"brace":
			p.brace = f.id
			var d: Door = w.doors[f.id]
			p.face = (d._mid - p.pos).normalized()
			w.cue("brace", p.pos)
		_:
			Verbs.run(w, f.hold, f)


static func take_hold(w: World, p: Player, th: Thing, latched: bool) -> void:
	if p.cradle:
		w.cue("full", p.pos, {"why": "baby"})
		return
	Gear.grab(w, p, th)
	p.grab_latched = latched


static func start_work(w: World, kind: String, need: float, on := "") -> void:
	var p := w.player
	p.busy = kind
	p.busy_t = 0.0
	p.busy_need = need
	p.busy_on = on
	w.cue("work", p.pos, {"kind": kind})


static func _work(w: World, p: Player, o: Orders) -> void:
	if p.busy == "":
		return
	p.busy_t += Tune.DT
	if o.move.length() > 0.4 and p.busy_t > 0.12:
		_stop_work(w, p)
		return
	if p.busy_t >= p.busy_need:
		var k := p.busy
		var on := p.busy_on
		p.busy = ""
		Verbs.finish(w, k, on)


static func _stop_work(w: World, p: Player) -> void:
	if p.busy != "":
		w.cue("work_stop", p.pos, {"kind": p.busy})
	p.busy = ""


# --------------------------------------------------------------------------
# The bag
# --------------------------------------------------------------------------
static func take(w: World, th: Thing) -> bool:
	var p := w.player
	if w.held("crate") != null:
		w.cue("full", p.pos, {"why": "crate"})
		return false
	if th.kind in Items.MATS:       # onto the pile that is already there
		for tid: String in p.bag:
			var pile: Thing = w.things[tid]
			if pile.kind == th.kind and pile.n < Items.STACK:
				var cut := mini(th.n, Items.STACK - pile.n)
				pile.n += cut
				th.n -= cut
				if th.n <= 0:
					w.things.erase(th.id)
					w.cue("take", p.pos, {"kind": th.kind, "n": cut})
					return true
	if th.kind != "crate" and Items.used(w) >= Items.slots(w) and not _to_wear(w, th):
		w.cue("full", p.pos, {"why": "bag"})
		return false
	th.at = "hand"
	p.bag.append(th.id)
	th.pos = p.pos
	w.cue("take", p.pos, {"kind": th.kind, "n": th.n})
	if _to_wear(w, th):
		Items.wear(w, th)
	return true


static func _to_wear(w: World, th: Thing) -> bool:
	return Items.WEAR.has(th.kind) and Items.worn(w, Items.WEAR[th.kind]) == null


static func put_down(w: World, tid: String) -> void:
	w.player.bag.erase(tid)
	lay(w, w.things[tid])


static func lay(w: World, th: Thing) -> void:
	## Onto the floor beside the player.
	var p := w.player
	th.at = ""
	var best := p.pos
	for k in 9:
		var q := p.pos + (p.face.rotated(k * 0.7) * 12.0 if k < 8 else Vector2.ZERO)
		if w.campus._clear_static(q, 4.0) and w.sees(p.pos, q, false):
			best = q
			break
	th.pos = best
	w.cue("put", best, {"kind": th.kind})
	w.noise(best, 1.5, "put", "player")


# --------------------------------------------------------------------------
# Calling companions
# --------------------------------------------------------------------------
static func call_mates(w: World, home: bool) -> void:
	var p := w.player
	var near: Array[Mate] = []
	for m: Mate in w.mates.values():
		var d := m.pos.distance_to(p.pos)
		if m.up() and d < 128.0 and (d < 44.0 or w.sees(p.pos, m.pos, false)):
			near.append(m)
	near.sort_custom(func(a: Mate, b: Mate) -> bool: return a.pos.distance_squared_to(p.pos) < b.pos.distance_squared_to(p.pos))
	w.cue("call", p.pos, {"home": home, "n": near.size()})
	w.noise(p.pos, Tune.L_WHISPER if p.sneak else Tune.L_SHOUT * 0.7, "voice", "player")
	if near.is_empty() or w.phase == "day":
		return
	if home:
		for m in near:
			Mates.order(w, m, "home")
		return
	# Anyone standing around joins in; only when everybody already follows does it mean "stay".
	var idle := near.filter(func(m: Mate) -> bool: return not m.mode in ["follow", "lean", "push", "ride"])
	for m: Mate in (near if idle.is_empty() else idle):
		Mates.order(w, m, "wait" if idle.is_empty() else "follow")
