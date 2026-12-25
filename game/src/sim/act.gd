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
	if w.is_set("resting") and (o.move.length() > 0.4 or o.use_hit or o.shove or o.throw or p.hurt_t > 0.0):
		Story.stop_rest(w, "self")
	_focus(w, p, o)
	_use(w, p, o)
	_shove(w, p, o)
	_throw(w, p, o)
	if o.remote:
		Gear.toggle_song(w)
	if o.volume != 0:
		Gear.set_volume(w, w.speaker().vol + o.volume)
	if o.call_tap:
		call_mates(w, false)
	if o.call_hold:
		call_mates(w, true)
	if o.drop and not p.hands.is_empty() and p.busy == "":
		put_down(w, p.hands.back())
	if o.rotate and p.grab != "" and w.things[p.grab].kind == "table":
		Gear.turn_table(w, p, w.things[p.grab])
	_work(w, p, o)
	_move(w, p, o)
	for tid: String in p.hands:
		w.things[tid].pos = p.pos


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
		if p.hurt_t > 0.0:
			p.vel = p.vel.move_toward(want * top * 0.5, 420.0 * dt)
		else:
			p.vel = p.vel.move_toward(want * top, (Tune.ACCEL if pushing else Tune.DECEL) * dt)
		var from := p.pos
		w.shift(p, p.vel * dt, p.sneak)
		var moved := p.pos - from
		if moved.length() < p.vel.length() * dt * 0.6:
			p.vel = moved / dt
		p.walked += moved.length()
		if pushing and p.shove_t <= 0.0 and want != Vector2.ZERO:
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
		p.stamina = minf(p.stamina_max, p.stamina + Tune.STAMINA_REGEN * dt * (1.0 if want == Vector2.ZERO else 0.75))
	p.stamina = minf(p.stamina, p.stamina_max)


# --------------------------------------------------------------------------
# Shove and throw
# --------------------------------------------------------------------------
static func _shove(w: World, p: Player, o: Orders) -> void:
	if p.shove_t > 0.0:
		p.shove_t -= Tune.DT
		if not p._shove_done and p.shove_t <= Tune.SHOVE_TIME - Tune.SHOVE_LAND:
			p._shove_done = true
			_land_shove(w, p)
		return
	if not o.shove or p.hurt_t > 0.0:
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
		if s.delay <= 0.0 and s.pos.distance_to(p.pos) < Tune.SHOVE_REACH:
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
		w.cue("shove_miss", p.pos + p._shove_dir * 14.0, {"dir": p._shove_dir})


static func _throw(w: World, p: Player, o: Orders) -> void:
	if not o.throw or p.throw_t > 0.0 or p.hurt_t > 0.0 or p.grab != "":
		return
	var can := w.held("can")
	if can == null:
		w.cue("empty_hand", p.pos)
		return
	var d := (o.aim - p.pos) if o.has_aim else p.face * 120.0
	var land := landing(w, p.pos, p.pos + d.limit_length(Tune.THROW_MAX))
	p.hands.erase(can.id)
	p.throw_t = 0.36
	p.face = d.normalized()
	can.at = ""
	can.pos = land
	can._fly_from = p.pos
	can._fly_to = land
	can._fly_t = 0.0
	can._fly_len = maxf(0.22, p.pos.distance_to(land) / Tune.THROW_SPEED)
	w.cue("throw", p.pos, {"to": land})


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
	return ok


static func hurt(w: World, from: Vector2) -> void:
	var p := w.player
	if p.iframe > 0.0 or p.hp <= 0:
		return
	if p.grab != "":
		Gear.release(w, p)
	_stop_work(w, p)
	p.brace = ""
	p.hp -= 1
	p.iframe = Tune.IFRAMES
	p.hurt_t = 0.26
	p.shove_t = 0.0
	var d := (p.pos - from).normalized()
	p.vel = d * 150.0
	w.cue("hurt", p.pos, {"hp": p.hp, "dir": d})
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
			Gear.grab(w, p, w.things[f.id])
			p.grab_latched = o.toggle_grab
		"brace":
			p.brace = f.id
			var d: Door = w.doors[f.id]
			p.face = (d._mid - p.pos).normalized()
			w.cue("brace", p.pos)
		_:
			Verbs.run(w, f.hold, f)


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
# Hands
# --------------------------------------------------------------------------
static func take(w: World, th: Thing) -> bool:
	var p := w.player
	if not p.free_hand() or w.held("crate") != null or (th.kind == "crate" and not p.hands.is_empty()):
		w.cue("full", p.pos)
		return false
	th.at = "hand"
	p.hands.append(th.id)
	th.pos = p.pos
	w.cue("take", p.pos, {"kind": th.kind})
	return true


static func put_down(w: World, tid: String) -> void:
	var p := w.player
	var th: Thing = w.things[tid]
	p.hands.erase(tid)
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
		if d < 128.0 and (d < 44.0 or w.sees(p.pos, m.pos, false)):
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
