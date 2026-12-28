class_name World
extends RefCounted
## The whole game state and its 60 Hz clock. No nodes, no rendering: the view reads this,
## saves write this, and the headless tests run exactly this.

const VERSION := 6
const READS := [2, 3, 4, 5, 6]       ## versions from_dict still understands

var seed_value := 1
var tick_n := 0
var time := 0.0
var day := 1                ## which day of the story it is; the roll call begins a new one
var phase := "day"          ## day = the festival, siren = the outbreak, night, dawn = morning until dusk from the second day on
var phase_t := 0.0
var clock := 966.0          ## minutes since midnight
var rain := 0.0             ## 0 dry .. 1 storm
var mains := true
var flags := {}             ## named facts, all JSON-safe
var log_book: Array = []    ## dated causes and effects, read back in the recap
var pending: Array = []     ## lines waiting to be spoken: [at, who, key]

var player := Player.new()
var mates := {}
var sick: Array[Sick] = []
var fallen: Array[Sick] = []    ## infected that will not get up again
var born := 0                   ## numbers things that come into being along the way
var crowd: Array[Passer] = []
var lying: Array[Passer] = []   ## people who did not get up
var fires: Array[Fire] = []
var things := {}
var doors := {}
var rng := RandomNumberGenerator.new()

var campus: Campus
var nav: Nav
var events: Array[Dictionary] = []

var _waves: Array[Wave] = []
var _cost := PackedInt32Array()
var _cost_dirty := true
var _rain_step := 0
var _budget := 6
var _solid := PackedByteArray()
var _dyn: Array[Rect2] = []
var _dyn_low: Array[Rect2] = []
var _dirty := true
var _slow_t := 0.0
var _seen_spots: Array[Vector2] = []    ## infected the companions know about
var _still := Orders.new()
var _landed := 0.0                      ## seconds before the stairs work again
var _off := true                        ## and only after stepping away from them, or with the use key
var _fear_at := {}                      ## scratch of Visitors: where people are running, on a coarse grid
var _flows: Array[Flow] = [null, null]  ## the way out, and the way to the east gate
var _near := {}                         ## scratch of _separate(): cell -> bodies in it


static func fresh(seed_number: int) -> World:
	var w := World.new()
	w._bind()
	w.seed_value = seed_number
	w.rng.seed = seed_number * 7919 + 17
	Setup.fill(w)
	w._after_load()
	for b in w.bodies():
		b._mark = b.pos
	return w


static func eve(seed_number: int) -> World:
	## The evening before, in the dormitory.
	var w := fresh(seed_number)
	Eve.fill(w)
	w._after_load()
	for b in w.bodies():
		b._mark = b.pos
	return w


static func after(was: World) -> World:
	## The festival, for somebody who has seen the evening before.
	var w := fresh(was.seed_value)
	Eve.hand_over(was, w)
	return w


func _bind() -> void:
	campus = Campus.shared()
	nav = Nav.new(campus)


func _after_load() -> void:
	player.id = "player"
	_dirty = true
	settle()
	Gear.show_tables(self)
	settle()
	for b: Body in bodies() + lying + fallen:
		b._prev = b.pos
	for th: Thing in things.values():
		th._prev = th.pos
		th._prev_head = th.head


# --------------------------------------------------------------------------
# Tick
# --------------------------------------------------------------------------
func tick(o: Orders) -> void:
	tick_n += 1
	time += Tune.DT
	phase_t += Tune.DT
	_budget = 6
	player._prev = player.pos
	for m: Mate in mates.values():
		m._prev = m.pos
	for s in sick:
		s._prev = s.pos
	for q in crowd:
		q._prev = q.pos
	for th: Thing in things.values():
		th._prev = th.pos
		th._prev_head = th.head
	if _dirty:
		settle()
	for f in _flows:
		if f != null and not f.done:
			f.fill(900)
	if flags.has("cut"):          # everybody goes on living, but the player only watches
		Cuts.step(self)
		_still.toggle_grab = o.toggle_grab
		o = _still
	Story.step(self, o)
	Act.step(self, o)
	_climb(o)
	Spray.step(self, player, o)
	Gear.step(self)
	Cars.step(self)
	Fires.step(self)
	Baby.step(self)
	East.step(self)
	Mates.step(self)
	if not crowd.is_empty():
		Visitors.step(self)
	Sound.step(self)
	Infected.step(self)
	_separate()
	_slow_t -= Tune.DT
	if _slow_t <= 0.0:
		_slow_t = 0.5
		_look_around()
	_speak()


func settle() -> void:
	## Rebuild everything derived from doors and tables.
	_dirty = false
	_cost_dirty = true
	if _solid.size() != campus.w * campus.h:
		_solid.resize(campus.w * campus.h)
	_solid.fill(0)
	_dyn.clear()
	_dyn_low.clear()
	for d: Door in doors.values():
		if d.blocks():
			_dyn.append(d._rect)
	for th: Thing in things.values():
		if th.kind == "table" and th.at == "" and th.id != player.grab:
			_dyn_low.append(th.rect())
	if flags.has("crash"):          # the car in the wall of the east street
		_dyn_low.append(wreck())
	for q in _dyn + _dyn_low:
		var g := q.grow(16.0)
		for y in range(maxi(0, int(g.position.y) / 16), mini(campus.h, int(g.end.y) / 16 + 1)):
			for x in range(maxi(0, int(g.position.x) / 16), mini(campus.w, int(g.end.x) / 16 + 1)):
				_solid[y * campus.w + x] = 1
	nav.refresh(self)


func wreck() -> Rect2:
	var at := Vector2(flags.crash[0], flags.crash[1])
	return Rect2(at.x - 28.0, at.y - 14.0, 56.0, 14.0)


func way_out(east := false) -> Flow:
	## Shared by everybody who runs. east = to the gate the loudspeaker is talking about.
	var i := 1 if east else 0
	if _flows[i] == null:
		_plan_way(east)
	if not _flows[i].done and phase != "day":
		_flows[i].fill(1 << 20)
	return _flows[i]


func _plan_way(east := false) -> void:
	## Only begins it: `tick` fills in a little at a time, and `way_out` the rest if somebody runs before that.
	var goals: Array = [anchor("gate_man")] if east else Visitors.OUT.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]) * 16.0)
	_flows[1 if east else 0] = Flow.new(self, goals, [0] if east else Visitors.HEAD)


func _look_around() -> void:
	## Twice a second: what companions know about the infected, and where each companion
	## was last seen by the player.
	var spots: Array[Vector2] = []
	for s in sick:
		if s.delay > 0.0 or s.group == "street":
			continue
		for m: Mate in mates.values():
			if m.pos.distance_squared_to(s.pos) < 230.0 * 230.0 and sees(m.pos, s.pos, false):
				spots.append(s.pos)
				break
	_seen_spots = spots
	nav.avoid(spots)
	nav.clutter(self)
	for m: Mate in mates.values():
		if m.pos.distance_squared_to(player.pos) < 260.0 * 260.0 and (m.pos.distance_to(player.pos) < 40.0 or sees(player.pos, m.pos, false)):
			saw(m, "")
			if m.mode == "dead" and not m.known_dead and m.pos.distance_to(player.pos) < 130.0:
				m.known_dead = true
				cue("mate_dead", m.pos, {"who": m.id})
				note("dead_" + m.id, {"place": campus.zone_id(m.pos)})


func saw(m: Mate, note: String) -> void:
	# somebody who runs calls out where to: the book, the board and the map all name that place
	m.last_place = campus.zone_id(m.hide_at if m.mode == "flee" else m.pos)
	m.last_clock = clock
	if note != "":
		m.last_note = note


# --------------------------------------------------------------------------
# Bodies
# --------------------------------------------------------------------------
func bodies() -> Array[Body]:
	var out: Array[Body] = [player]
	for m: Mate in mates.values():
		out.append(m)
	for s in sick:
		out.append(s)
	for q in crowd:
		out.append(q)
	return out


func person(pid: String) -> Body:
	if pid == "player":
		return player
	if mates.has(pid):
		return mates[pid]
	return passer(pid) if pid != "" else null


func passer(pid: String) -> Passer:
	for q in crowd:
		if q.id == pid:
			return q
	return null


func _climb(o: Orders) -> void:
	## Walk into a flight of stairs and you are on the next floor. Things on wheels stay behind.
	_landed -= Tune.DT
	var still := o.move.length() < 0.3
	if not _off:                 # letting go of the key is not enough: straight on would lead back down again
		_off = not campus.by_stairs(player.pos, 40.0)
	if _landed > 0.0 or not _off or player.hp <= 0 or still:
		return
	var s := campus.stairs_at(player.pos)
	if s.is_empty():
		return
	_landed = 0.6
	if player.grab != "":
		cue("stairs_no", player.pos, {"why": "wheels"})
		return
	climb()


func climb() -> void:
	var from := player.pos
	var s := campus.stairs_at(from, 40.0)
	if s.is_empty():
		return
	player.pos = s.at
	for m: Mate in mates.values():       # whoever comes along goes the same way
		if m.mode == "follow" and campus.region_of(m.pos) == campus.region_of(s.at):
			m._stair = s.at
	hop(player)
	player.vel = Vector2.ZERO
	player.face = Vector2.DOWN       # out of the stairs, not back into them
	_landed = 0.6
	_off = false
	for q in sick:       # whoever was right behind saw where the player went
		if q.delay <= 0.0 and q.tgt == "player" and q.unseen < 1.5 and q.pos.distance_squared_to(from) < 220.0 * 220.0:
			q.seen = player.pos
			q.goal = player.pos
			q.unseen = 0.0


func hop(b: Body) -> bool:
	## Up or down the stairs whose landing b is standing on.
	var s := campus.stairs_at(b.pos)
	if s.is_empty():
		return false
	var from := b.pos
	b.pos = campus.open_near(s.to, b.r)
	b._prev = b.pos
	b._mark = b.pos
	b.drop_path()
	cue("stairs", b.pos, {"who": b.id, "from": from, "up": s.up})
	return true


func mark(kind: String, at: Vector2) -> void:
	## Something that stays on the floor for whoever comes by later.
	var list: Array = flags.get("marks", [])
	list.append([kind, int(at.x), int(at.y)])
	while list.size() > 60:
		list.pop_front()
	flags.marks = list


func apart(a: Vector2, b: Vector2, stair := Vector2(-999, -999)) -> float:
	## How far one has to go, roughly, stairs included.
	var ra := campus.region_of(a)
	var rb := campus.region_of(b)
	if ra == rb:
		return a.distance_to(b)
	var way := campus.way_near(ra, rb, a, stair)
	return 9999.0 if not way.is_finite() else a.distance_to(way) + 48.0


func shift(b: Body, d: Vector2, under := false) -> void:
	## Move one body and keep it out of everything solid. `under` lets a crouching person
	## crawl below tables.
	if campus.shallow[campus.cell_index(b.pos)]:
		d *= East.WADE
	b.pos = campus.push_out(b.pos + d, b.r)
	var i := campus.cell_index(b.pos)
	if _solid[i]:
		for q in _dyn:
			b.pos += Campus.circle_rect(b.pos, b.r, q)
		if not under:
			for q in _dyn_low:
				b.pos += Campus.circle_rect(b.pos, b.r, q)
		b.pos = campus.push_out(b.pos, b.r)


func fits(p: Vector2, r: float, skip := "") -> bool:
	## Could a circle stand here without touching anything solid?
	if not campus._clear_static(p, r):
		return false
	for q in _dyn:
		if Campus.circle_rect(p, r, q) != Vector2.ZERO:
			return false
	for th: Thing in things.values():
		if th.id == skip or th.at != "":
			continue
		if th.kind == "table" and Campus.circle_rect(p, r, th.rect()) != Vector2.ZERO:
			return false
		if (th.kind == "speaker" or th.kind == "cart") and th.pos.distance_to(p) < r + 8.0:
			return false
	return true


func _separate() -> void:
	var list: Array[Body] = [player]
	for m: Mate in mates.values():
		if m.mode != "ride" and m.mode != "hide" and m.up():
			list.append(m)
	for s in sick:
		if s.delay <= 0.0:
			list.append(s)
	var at_eye := Visitors.eye(self)
	for q in crowd:             # nobody can tell whether people far away stand on each other's feet
		if not q.gone and q.mode != "down" and absf(q.pos.x - at_eye.x) < 420.0 and absf(q.pos.y - at_eye.y) < 300.0:
			list.append(q)
	# Only bodies in the same or a neighbouring 16 px cell can touch.
	_near.clear()
	var wide := campus.w
	for i in list.size():
		var a := list[i]
		var at := campus.cell_index(a.pos)
		for c: int in [at, at - 1, at + 1, at - wide, at + wide, at - wide - 1, at - wide + 1, at + wide - 1, at + wide + 1]:
			var there: Variant = _near.get(c)
			if there == null:
				continue
			for j: int in there:
				var b := list[j]
				var dx := a.pos.x - b.pos.x
				var dy := a.pos.y - b.pos.y
				var l2 := dx * dx + dy * dy
				if l2 >= 100.0:
					continue
				var l := sqrt(maxf(l2, 0.01))
				var push := (10.0 - l) * 0.5
				var nx := dx / l
				var ny := dy / l
				if l2 < 0.02:
					nx = 1.0 if (i + j) % 2 == 0 else -1.0
					ny = 0.3
				var v := Vector2(nx, ny) * push
				if j == 0:  # the player yields less, so a crowd cannot shove them around
					if player.grab == "":
						shift(b, -v * 0.35, player.sneak)
					shift(a, v * 1.5)
				else:
					shift(b, -v)
					shift(a, v)
		if _near.has(at):
			(_near[at] as Array).append(i)
		else:
			_near[at] = [i]
	for th: Thing in things.values():
		if th.at != "":
			continue
		if th.kind == "speaker" or th.kind == "pram":
			_bump(th.pos, 8.5, th, list)
		elif th.kind == "cart":
			var h := Vector2.from_angle(th.head)
			_bump(th.pos + h * 6.0, Tune.CART_R, th, list)
			_bump(th.pos - h * 5.0, Tune.CART_R, th, list)


func _bump(at: Vector2, r: float, th: Thing, list: Array[Body]) -> void:
	for b in list:
		if b == player and player.grab == th.id:
			continue
		if b is Mate and (b as Mate).mode == "push" and th.kind == "cart":
			continue
		var d := b.pos - at
		var need := r + b.r
		if absf(d.x) < need and absf(d.y) < need:
			var l := d.length()
			if l < need:
				if l < 0.1:
					d = Vector2(1, 0)
					l = 1.0
				shift(b, d * ((need - l) / l), b == player and player.sneak)


# --------------------------------------------------------------------------
# Sight
# --------------------------------------------------------------------------
func sees(a: Vector2, b: Vector2, low: bool) -> bool:
	## Straight line over the tile grid. Glass is clear, shut doors are not, and low cover
	## or a table hides someone who is crouching.
	var c := campus
	if c.region_of(a) != c.region_of(b):
		return false
	var x := int(a.x) >> 4
	var y := int(a.y) >> 4
	var x1 := int(b.x) >> 4
	var y1 := int(b.y) >> 4
	var dx := b.x - a.x
	var dy := b.y - a.y
	var sx := 1 if dx > 0.0 else -1
	var sy := 1 if dy > 0.0 else -1
	var ix := 1e9 if absf(dx) < 0.001 else absf(16.0 / dx)
	var iy := 1e9 if absf(dy) < 0.001 else absf(16.0 / dy)
	var tx := 1e9 if ix > 1e8 else absf(((x + (1 if sx > 0 else 0)) * 16.0 - a.x) / dx)
	var ty := 1e9 if iy > 1e8 else absf(((y + (1 if sy > 0 else 0)) * 16.0 - a.y) / dy)
	var guard := 0
	var corn := 0
	while (x != x1 or y != y1) and guard < 120:
		guard += 1
		if tx < ty:
			tx += ix
			x += sx
		else:
			ty += iy
			y += sy
		if x < 0 or y < 0 or x >= c.w or y >= c.h:
			return false
		var i := y * c.w + x
		var s := c.sight_wall[i]
		if s == 1 and not (x == x1 and y == y1):
			return false
		if s == 2 and low:
			return false
		if s == 3:
			corn += 1
			if corn > 2 or (low and a.distance_squared_to(b) > 30.0 * 30.0):
				return false
		if _solid[i]:
			for q in _dyn:
				if q.grow(1.0).intersects(Rect2(x * 16, y * 16, 16, 16)) and _crosses(a, b, q):
					return false
			if low:
				for q in _dyn_low:
					if _crosses(a, b, q):
						return false
	return true


func shows(s: Sick) -> bool:
	## Can the player make this infected out? A clear line, or its shadow on the frosted
	## glass while the lamp in the base classroom is lit.
	if s.delay > 0.0:
		return false
	var at := eye()
	if at.is_finite():         # looking somewhere else: a scene, or out of an upstairs window
		return s.pos.distance_squared_to(at) < 460.0 * 460.0 and (flags.has("cut") or not campus.indoor(s.pos))
	if sees(player.pos, s.pos, false):
		return true
	if is_set("base_lamp") and campus.in_zone(player.pos, "base"):
		for id: String in ["base_e", "base_s"]:
			if s.pos.distance_squared_to((doors[id] as Door)._mid) < 150.0 * 150.0:
				return true
	return _past_glass(s.pos)


func _past_glass(at: Vector2) -> bool:
	## From inside a room one notices who stands close to its windows and sliding doors, without walking up to them.
	if player.pos.distance_squared_to(at) > 420.0 * 420.0 or not campus.indoor(player.pos) or campus.region_of(at) != campus.region_of(player.pos):
		return false
	var best := Vector2.INF
	var least := 130.0 * 130.0
	for q in campus.panes(campus.zone_id(player.pos)):
		var d := q.distance_squared_to(at)
		if d < least and q.distance_squared_to(player.pos) < 320.0 * 320.0:
			least = d
			best = q
	return best.is_finite() and sees(best, at, false)


static func _crosses(a: Vector2, b: Vector2, q: Rect2) -> bool:
	if q.has_point(a) or q.has_point(b):
		return true
	var e := q.end
	var p := q.position
	return Geometry2D.segment_intersects_segment(a, b, p, Vector2(e.x, p.y)) != null \
		or Geometry2D.segment_intersects_segment(a, b, Vector2(e.x, p.y), e) != null \
		or Geometry2D.segment_intersects_segment(a, b, e, Vector2(p.x, e.y)) != null \
		or Geometry2D.segment_intersects_segment(a, b, Vector2(p.x, e.y), p) != null


# --------------------------------------------------------------------------
# Talking to the rest of the game
# --------------------------------------------------------------------------
func noise(at: Vector2, loud: float, kind: String, src := "") -> void:
	if at.x > East.EDGE and campus.in_zone(at, "pool_hall"):
		loud *= East.HALL
	events.append({"e": "noise", "pos": at, "loud": loud, "kind": kind, "src": src})
	Sound.emit(self, at, loud, kind, src)


func cue(kind: String, at: Vector2, more := {}) -> void:
	## Something visible or audible that has no effect on the simulation.
	var d := {"e": kind, "pos": at}
	d.merge(more)
	events.append(d)


func eye() -> Vector2:
	## Where the picture belongs when it is not on the player: a scene somewhere else, or the view from a window.
	if flags.has("cut"):
		return Vector2(flags.cut.cam[0], flags.cut.cam[1])
	if flags.has("look"):
		for q: Dictionary in campus.looks:
			if q.id == flags.look:
				return q.at
	return Vector2.INF


func talk(id: String, more := {}) -> void:
	## A conversation in the box with the portraits (Talks.T). Everything stands still until the player has read it, so
	## it is only for moments when nothing is after anybody.
	var d := {"id": id}
	d.merge(more)
	cue("dialog", player.pos, d)


func mutter(b: Body, key: String, tone := "mutter") -> void:
	## A few words over somebody's head. Nobody has to press anything and nothing waits. tone: mutter, wail, scream.
	cue("mutter", b.pos, {"who": b.id, "key": key, "tone": tone})


func say(who: String, key: String, wait := 0.0) -> void:
	pending.append([time + wait, who, key])


func unsay(key: String) -> void:
	## Drop a line that events have overtaken.
	for i in range(pending.size() - 1, -1, -1):
		if pending[i][2] == key:
			pending.remove_at(i)


func _speak() -> void:
	var i := 0
	while i < pending.size():
		if pending[i][0] <= time:
			var who: String = pending[i][1]
			var b := person(who)
			var far := b != null and b != player and (b.pos.distance_to(player.pos) > 150.0 or not sees(player.pos, b.pos, false))
			events.append({"e": "say", "who": who, "key": pending[i][2], "pos": b.pos if b else player.pos, "radio": far})
			pending.remove_at(i)
		else:
			i += 1


func note(key: String, more := {}) -> void:
	## One dated line in the log book; each key is written once.
	for q: Dictionary in log_book:
		if q.key == key:
			return
	var d := {"key": key, "clock": clock, "day": 0 if phase == "eve" else day}
	d.merge(more)
	log_book.append(d)


func noted(key: String) -> bool:
	for q: Dictionary in log_book:
		if q.key == key:
			return true
	return false


func is_set(k: String) -> bool:
	return flags.get(k, false)


func speaker() -> Thing:
	return things["speaker"]


func cart() -> Thing:
	return things["cart"]


func battery_at(place: String) -> Thing:
	for th: Thing in things.values():
		if th.kind == "battery" and th.at == place:
			return th
	return null


func held(kind: String) -> Thing:
	## Something in the bag; what is worn or in the fist does not count.
	for i in range(player.bag.size() - 1, -1, -1):
		var th: Thing = things[player.bag[i]]
		if th.kind == kind:
			return th
	return null


func anchor(k: String) -> Vector2:
	return campus.anchors[k]


func home_mates() -> Array[Mate]:
	var out: Array[Mate] = []
	for m: Mate in mates.values():
		if campus.in_zone(m.pos, "base") and m.up():
			out.append(m)
	return out


func home(id: String) -> bool:
	## Is this companion back in the classroom and on their feet?
	var m: Mate = mates[id]
	return m.up() and campus.in_zone(m.pos, "base")


func danger_near(p: Vector2, dist: float) -> bool:
	for s in sick:
		if s.delay <= 0.0 and s.pos.distance_squared_to(p) < dist * dist:
			return true
	return false


# --------------------------------------------------------------------------
# Saving
# --------------------------------------------------------------------------
func to_dict() -> Dictionary:
	var d := {
		"version": VERSION, "day": day, "seed": seed_value, "rng": str(rng.state), "tick": tick_n, "time": time, "phase": phase, "phase_t": phase_t,
		"clock": clock, "rain": rain, "mains": mains, "flags": Pack.enc(flags), "log": Pack.enc(log_book), "pending": Pack.enc(pending),
		"player": Pack.save(player), "mates": {}, "sick": [], "fallen": [], "crowd": [], "lying": [], "fires": [], "things": {}, "doors": {}, "born": born,
		"slow_t": _slow_t, "spots": Pack.enc(_seen_spots), "fear": Pack.enc(_fear_at.values()), "waves": _waves.map(func(v: Wave) -> Dictionary: return v.save()),
	}
	for k: String in mates:
		d.mates[k] = Pack.save(mates[k])
	for s in sick:
		d.sick.append(Pack.save(s))
	for s in fallen:
		d.fallen.append(Pack.save(s))
	for q in crowd:
		d.crowd.append(Pack.save(q))
	for q in lying:
		d.lying.append(Pack.save(q))
	for f in fires:
		d.fires.append(Pack.save(f))
	for k: String in things:
		d.things[k] = Pack.save(things[k])
	for k: String in doors:
		d.doors[k] = Pack.save(doors[k])
	return d


static func from_dict(d: Dictionary) -> World:
	## Returns null when the data is not a world this build understands.
	for k: String in ["version", "seed", "rng", "phase", "player", "mates", "sick", "things", "doors", "flags"]:
		if not d.has(k):
			return null
	if not int(d.version) in READS:
		return null
	var w := World.new()
	w._bind()
	w.seed_value = int(d.seed)
	w.rng.seed = w.seed_value * 7919 + 17
	w.rng.state = String(d.rng).to_int()
	w.tick_n = int(d.tick)
	w.time = d.time
	w.phase = d.phase
	w.day = int(d.get("day", 2 if w.phase == "dawn" else 1))
	w.phase_t = d.phase_t
	w.clock = d.clock
	w.rain = d.rain
	w.mains = d.mains
	w.flags = d.flags
	w.log_book = d.log
	w.pending = d.pending
	w.born = int(d.get("born", 0))
	if int(d.version) == 2:       # before there was a bag, two hands held everything
		d.player["bag"] = d.player.get("hands", [])
	Pack.load_into(w.player, d.player)
	for k: String in d.mates:
		var m := Mate.new()
		Pack.load_into(m, d.mates[k])
		w.mates[k] = m
	for e: Dictionary in d.sick:
		var s := Sick.new()
		Pack.load_into(s, e)
		w.sick.append(s)
	for e: Dictionary in d.get("fallen", []):
		var s := Sick.new()
		Pack.load_into(s, e)
		w.fallen.append(s)
	for e: Dictionary in d.get("crowd", []):
		var q := Passer.new()
		Pack.load_into(q, e)
		w.crowd.append(q)
	for e: Dictionary in d.get("lying", []):
		var q := Passer.new()
		Pack.load_into(q, e)
		w.lying.append(q)
	for e: Dictionary in d.get("fires", []):
		var f := Fire.new()
		Pack.load_into(f, e)
		w.fires.append(f)
	for k: String in d.things:
		var th := Thing.new()
		Pack.load_into(th, d.things[k])
		w.things[k] = th
	for def: Dictionary in w.campus.doors:
		var door := Door.new()
		if d.doors.has(def.id):
			Pack.load_into(door, d.doors[def.id])
			door.bind(def)
		elif int(d.version) < VERSION:       # the campus has grown since then
			door.setup(def)
		else:
			return null
		w.doors[def.id] = door
	if int(d.version) < VERSION:
		Setup.extras(w)
	if int(d.version) < 4:
		Setup.grown(w)
	if not d.has("lying") and w.phase == "day" and not w.is_set("closing"):       # from before the fair had visitors
		Fair.fill(w)
	if int(d.version) < VERSION:         # and here and there a hedge stands where somebody stood
		for b: Body in w.bodies():
			if not w.fits(b.pos, b.r):
				b.pos = w.campus.open_near(b.pos, b.r)
	EastLife.late(w)
	w._after_load()
	w._slow_t = float(d.get("slow_t", 0.0))
	w._seen_spots.assign(Array(Pack.points(d.get("spots", []))))
	w.nav.avoid(w._seen_spots)
	for p in Pack.points(d.get("fear", [])):
		w._fear_at[Vector2i(p / Visitors.CELL)] = p
	w.nav.clutter(w)
	w._rain_step = int(round(w.rain * 5.6))
	Sound.rebuild_cost(w)
	for e: Dictionary in d.get("waves", []):
		Sound.resume(w, e)
	if w.phase == "dawn":          # a game that was not loaded still has it from the first day; made at nightfall it would cost a frame
		w._plan_way()
	return w
