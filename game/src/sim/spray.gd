class_name Spray
extends RefCounted
## The fire extinguisher: about eight seconds of white powder that takes a fire down and leaves an
## infected standing there without eyes. Empty, it is still a heavy piece of metal.


static func ready(w: World) -> Thing:
	var th := Act.armed(w)
	return th if th != null and th.kind == "ext" and th.charge > 0.0 else null


static func step(w: World, p: Player, o: Orders) -> void:
	var th := ready(w)
	var on := o.spray and th != null and p.hp > 0 and p.hurt_t <= 0.0 and p.shove_t <= 0.0 and p.grab == "" and p.busy == ""
	if on != p.spraying:
		p.spraying = on
		w.cue("spray_on" if on else "spray_off", p.pos)
	if not on:
		return
	var dt := Tune.DT
	var d := (o.aim - p.pos) if o.has_aim else p.face
	if d.length() > 1.0:
		p.turn_to(d.normalized(), 0.25)
	p.brace = ""
	th.charge = maxf(0.0, th.charge - dt / Tune.SPRAY_LAST)
	p._spray_t += dt
	if p._spray_t > 0.5:
		p._spray_t = 0.0
		w.noise(p.pos, Tune.L_SPRAY, "spray", "player")
	for f: Fire in w.fires.duplicate():
		var to := f.pos - Vector2(0, f.deep / 2.0) - p.pos
		if f.gap(p.pos) < Tune.SPRAY_REACH and to.normalized().dot(p.face) > 0.5:
			f.size = maxf(0.0, f.size - dt * Tune.SPRAY_FIRE)
			f.fuel -= dt * 14.0
			if f.size <= 0.04:
				Fires.out(w, f, "ext")
	for s in w.sick:
		var to := s.pos - p.pos
		if s.delay > 0.0 or s.hp <= 0.0 or to.length() > Tune.SPRAY_REACH or (to.length() > 8.0 and to.normalized().dot(p.face) < Tune.SPRAY_ARC) or not w.sees(p.pos, s.pos, false):
			continue
		if s.burn > 0.0:
			s.burn = 0.0
			s.enter("stagger")
			s.wait = 1.0
		if s.blind <= 0.0:
			w.cue("sick_blind", s.pos, {"n": s.n})
		s.blind = Tune.BLIND
		s.tgt = ""
		s.notice = 0.0
		if s.mode in ["chase", "windup", "lunge", "recover", "wail", "pant"]:
			s.enter("dazed")
		s.vel = s.vel.lerp(to.normalized() * 30.0, 0.1)
	if th.charge <= 0.0:
		p.spraying = false
		w.cue("spray_empty", p.pos)


static func open(w: World, id: String) -> void:
	## Out of the red box on the wall.
	var boxes: Dictionary = w.flags.get("ext_open", {})
	for q: Dictionary in w.campus.data.get("ext", []):
		if q.id == id and not boxes.has(id):
			var th := Items.spawn(w, "ext", w.player.pos)
			th.charge = 1.0
			if not Act.take(w, th):
				w.things.erase(th.id)
				return
			if th.id in w.player.bag:        # whoever takes one off the wall wants it in the hand, not in the bag
				Items.wear(w, th)
			boxes[id] = true
			w.flags.ext_open = boxes
			w.cue("ext_take", Vector2(q.x, q.y), {"id": id})
