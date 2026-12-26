extends SceneTree
## Rules that came out of the play-test of 0.3.0, on set-up scenes: who is caught when they drag something, how far the
## song carries, where they come from, what a quiet night does, where cloth is. State is written directly
## here, so nothing in this file shows that the game can be played.
##   ... -s res://tests/sim_night.gd ++ [caught|song|street|dread|cloth|table|door ...]

var bad := 0


func _init() -> void:
	var parts := OS.get_cmdline_user_args()
	for part: String in ["caught", "song", "street", "dread", "cloth", "table", "door"]:
		if parts.is_empty() or part in parts:
			call("_" + part)
	print("night: %s" % ("all ok" if bad == 0 else "%d FAILED" % bad))
	quit(1 if bad > 0 else 0)


func _check(ok: bool, what: String, more := "") -> void:
	if not ok:
		bad += 1
	print("%s  %s  %s" % ["ok  " if ok else "FAIL", what, more])


# --------------------------------------------------------------------------
func _chased(phase: String, grab: bool, run: bool, gap: float) -> float:
	## Seconds until the first bite when they leave in a straight line; -1 when it does not come in six.
	var w := Scenes.night(3, "a", false, 3.0)
	w.phase = phase
	for q: Sick in w.sick:
		q.delay = 1e6
	w.crowd.clear()          # nobody else to run into, or after
	var p := w.player
	p.pos = Vector2(24.0, 11.0) * 16.0
	var t: Thing = w.things.values().filter(func(q: Thing) -> bool: return q.kind == "table")[0]
	t.wedge = ""
	t.v = 1
	t.pos = p.pos + Vector2(-15, 0) if grab else Vector2(20, 20)
	if grab:
		p.grab = t.id
		p.grab_off = t.pos - p.pos
	w.settle()
	var s := w.sick[0]
	s.delay = 0.0
	s.pos = p.pos - Vector2(gap, 0)
	s.home = s.pos
	s.tgt = "player"
	s.seen = p.pos
	s.notice = 1.0
	s.unseen = 0.0           # it was looking for somebody else until now
	s.enter("chase")
	var o := Orders.new()
	o.use = grab
	o.run = run
	o.move = Vector2(1, 0)
	for i in 60 * 6:
		w.tick(o)
		if p.hp < Tune.HP_MAX:
			return i / 60.0
	return -1.0


func _caught() -> void:
	for phase: String in ["night", "dawn"]:
		for gap: float in [48.0, 80.0]:
			var t := _chased(phase, true, false, gap)
			_check(t > 0.0 and t < 5.0, "%s: whoever drags a table away is bitten, %d px ahead" % [phase, gap], "after %.1f s" % t)
			t = _chased(phase, false, true, gap)
			_check(t < 0.0, "%s: whoever runs is not, %d px ahead" % [phase, gap], "%.1f" % t)


# --------------------------------------------------------------------------
func _song() -> void:
	for song: bool in [true, false]:
		var w := Scenes.night(4, "a", false, 25.0)
		w.player._prev = w.player.pos
		var d: Door = w.doors.clinic_s
		d.latched = false
		d.open = false
		d.slide = 0.0
		w._dirty = true
		w.player.pos = d._mid + Vector2(0, -24)
		var some: Array = w.sick.filter(func(s: Sick) -> bool: return s.group in ["corridor", "courtyard", "lane", "field", "service"]).slice(0, 10)
		for i in some.size():
			var s: Sick = some[i]
			s.delay = 0.0
			s.pos = Vector2(63.0 + 1.8 * i, 17.5 + 1.7 * (i % 4)) * 16.0
			s.home = s.pos
			s.tgt = ""
			s.heat = 0.0
			s.calm_post = ""
			s.enter("idle")
			s.drop_path()
		Scenes.run(w, 8.0)
		var sp := w.speaker()
		if song:
			sp.song = 0.0
			(w.battery_at("speaker") as Thing).charge = 30.0
			sp.playing = true
		Scenes.run(w, 40.0)
		var left := some.filter(func(s: Sick) -> bool: return s.pos.distance_to(d._mid) < 130.0).size()
		if song:
			_check(left <= 2, "the song on the stage pulls them off the clinic's side door", "%d of %d are left" % [left, some.size()])
			_check(not w.is_set("song_far_1"), "and nobody claims that it could not be heard")
			sp.vol = 0
			sp.song = 0.0
			(w.battery_at("speaker") as Thing).charge = 30.0
			sp.playing = true
			for k in 64:
				for i in some.size():        # they stay where they are for as long as they hear nothing
					var s: Sick = some[i]
					if not w.is_set("song_got"):
						s.tgt = ""
						s.heat = 0.0
						s.mem = 0.0
						s.drop_path()
						s.pos = Vector2(63.0 + 1.8 * i, 17.5 + 1.7 * (i % 4)) * 16.0
						s.enter("idle")
				Scenes.run(w, 0.5)
			var by := w.sick.filter(func(s: Sick) -> bool: return s.delay <= 0.0 and s.group != "street" and s.pos.distance_to(w.player.pos) < 200.0).size()
			_check(w.is_set("song_far_1"), "turned down low it does not get there, and that is said", "got %s, at %.1f s, %s, %d near, hp %d" % [w.is_set("song_got"), sp.song, sp.playing, by, w.player.hp])
		else:
			_check(left >= 5, "and without it they stay there", "%d of %d" % [left, some.size()])


# --------------------------------------------------------------------------
func _street() -> void:
	var w := Scenes.night(2, "a", false, 0.0)
	var from := Vector2(83.0, 1.6) * 16.0
	_check(w.nav.reaches(w.nav.walk, (w.doors.gate as Door)._mid + Vector2(24, 0), from), "the street outside the gate can be walked to its end")
	var noon := Scenes.day(1)
	_check(not noon.nav.reaches(noon.nav.walk, noon.player.pos, Vector2(86, 15) * 16.0), "in the afternoon nobody gets out there, where the bus is not standing yet")
	var first := {}
	for i in 8:
		var at := Setup.town(w, i)
		first[Vector2i(at / 16.0)] = true
		_check(at.y < 40.0 and w.campus.in_zone(at, "city_e") and w.fits(at, 5.0), "number %d comes from the far end of it" % i, str(at.round()))


# --------------------------------------------------------------------------
func _listen(w: World, seconds: float) -> Dictionary:
	var out := {}
	for i in int(seconds * 60.0):
		w.events.clear()
		w.tick(Orders.new())
		for e: Dictionary in w.events:
			if e.e in ["knocking", "slap", "phone_ring", "far_scream", "pa_breath", "lamp_stutter", "turned_one"]:
				out[e.e] = int(out.get(e.e, 0)) + 1
			elif e.e == "mutter" and e.get("tone", "") == "left":
				out.left = int(out.get("left", 0)) + 1
	return out


func _alone(seed_n: int, day: int) -> World:
	var w := Scenes.night(seed_n, "a", false, 2.0)
	for s in w.sick:
		s.delay = 1e6
	w.day = day
	w.player.pos = w.anchor("base_center")
	w.flags.settled = true
	w.flags.base_lamp = true
	return w


func _dread() -> void:
	var kinds := {}
	for n in [1, 2, 3]:
		var got := _listen(_alone(n, 1), 100.0)
		for k: String in got:
			kinds[k] = int(kinds.get(k, 0)) + got[k]
		_check(not got.is_empty(), "night %d is not silent" % n, str(got))
	_check(kinds.size() >= 5, "and it is not always the same thing", str(kinds.keys()))
	# the same night twice
	_check(_listen(_alone(5, 1), 60.0) == _listen(_alone(5, 1), 60.0), "the same night has the same frights")
	# not while somebody is after the player
	var w := _alone(1, 1)
	var s := w.sick[0]
	s.delay = 0.0
	s.pos = w.player.pos + Vector2(60, 0)
	s.tgt = "player"
	_check(not Dread.calm(w) and Dread.fear(w) > 0.5, "nothing of the kind while one is after the player", "%.2f" % Dread.fear(w))
	s.tgt = ""
	s.pos = w.player.pos + Vector2(1000, 0)
	_check(Dread.calm(w) and Dread.fear(w) == 0.0, "and the heart is quiet again when it is far away")
	# one of the dead gets up
	w = _alone(2, 2)
	s = w.sick[1]
	s.delay = 0.0
	s.hp = 0.0
	s.pos = w.campus.open_near(w.player.pos + Vector2(230, 60))
	w.sick.erase(s)
	w.fallen.append(s)
	_check(Dread._stir(w) and s in w.sick and not s in w.fallen and s.hp > 0.0 and s.hp < Tune.SICK_HP, "one that was put down gets up again, weaker")
	_check(not Dread._stir(w), "but only one a night")
	# saved in the middle of a knock
	w = _alone(3, 1)
	Dread._later(w, 3.0, ["voice", "base_e", 1])
	var d: Dictionary = JSON.parse_string(JSON.stringify(w.to_dict()))
	_check((w.flags.dread_q as Array).size() == 1 and d.flags != null, "what is promised for later is saved with the night")


# --------------------------------------------------------------------------
func _cloth() -> void:
	var w := Scenes.dawn(1, ["cen", "you", "man"])
	Items.settle(w)
	w.player.pos = w.anchor("base_center")
	var first := Items.nearest(w, "cloth")
	_check(first == "base_shelf", "the closest cloth from the classroom is on its own shelf", first)
	for id: String in ["base_shelf", "stall0", "stall3"]:
		w.flags["searched_" + id] = true
	var next := Items.nearest(w, "cloth")
	_check(next in ["bed_a", "bed_b", "desk"], "then it is the clinic", next)
	for id: String in ["bed_a", "bed_b"]:
		var bed := Items.spot_at(id)
		var found := false
		for k in 16:
			w.player.pos = bed + Vector2.from_angle(k * TAU / 16.0) * 26.0
			if w.fits(w.player.pos, 5.0) and Reach.list(w).any(func(q: Dictionary) -> bool: return q.id == "s_" + id and q.text == "tear"):
				found = true
				break
		_check(found, "the sheets of %s can be torn" % id)
		var had := Items.at_hand(w, "cloth")
		Items.search(w, id)
		_check(Items.at_hand(w, "cloth") > had, "and give cloth", "%d" % (Items.at_hand(w, "cloth") - had))
	_check(Items.nearest(w, "plate") in ["gym1", "gym2"], "plates are in the gym without a lock", Items.nearest(w, "plate"))


# --------------------------------------------------------------------------
func _table() -> void:
	## A table across the back door stands in the room where it can be seen, and still holds the door.
	var w := Scenes.dawn(1, ["cen", "you", "man"])
	w.phase = "night"
	for s in w.sick:
		s.delay = 1e6
	var d: Door = w.doors.base_s
	var t: Thing = w.things.table_4
	for y: float in [212.0, 238.0]:
		t.wedge = ""
		t.v = 0
		t.pos = Vector2(d._mid.x + 4.0, y)
		w.player.pos = t.pos + Vector2(0, -14)
		w.player.grab = t.id
		w.player.grab_off = t.pos - w.player.pos
		w.settle()
		Gear.release(w, w.player)
		_check(t.wedge == "base_s" and t.pos.y < 224.0 and w.campus.in_zone(t.pos, "base"), "a table let go at %d px stands across the back door, in the room" % y, "%s '%s'" % [t.pos, t.wedge])
	_check(w.doors.values().all(func(q: Door) -> bool: return q.id != "base_s" or Reach.barred(w, q)), "and bars it")
	d.broken = true
	d.slide = 1.0
	w.settle()
	var s := w.sick[0]
	s.delay = 0.0
	s.pos = d._mid + Vector2(0, 30)
	s.home = s.pos
	s.tgt = "player"
	s.seen = Vector2(168, 150)
	s.notice = 1.0
	s.enter("chase")
	w.player.pos = Vector2(168, 150)
	var held := 0.0
	var beaten := false
	for i in 60 * 5:
		w.tick(Orders.new())
		s.tgt = "player"
		held += 0.0 if w.campus.in_zone(s.pos, "base") and s.pos.y < 208.0 else Tune.DT
		beaten = beaten or t.hp < Tune.TABLE_HP
	_check(held > 4.5 and beaten, "with the door gone they beat on the table instead of walking past it", "%.1f s, table %d, %s" % [held, t.hp, s.pos.round()])
	# a save from before, with the table inside the doorway
	w = Scenes.dawn(1, ["cen", "you", "man"])
	t = w.things.table_4
	t.pos = Vector2(168.0, 248.4)
	t.v = 0
	t.wedge = "base_s"
	w = World.from_dict(w.to_dict())
	t = w.things.table_4
	_check(t.pos.y < 224.0 and t.wedge == "base_s", "an older save gets its table back into sight", str(t.pos))


# --------------------------------------------------------------------------
func _through(id: String, from: Vector2, way: Vector2, press: Callable, chaser := false, again := false, friend := 0.0, slant := 0.0, walk := false) -> Array:
	## Runs through an open door and presses the key once, when `press` says so. [shut at last, how far they got, bitten]
	var w := Scenes.night(3, "a", false, 3.0)
	for s in w.sick:
		s.delay = 1e6
	var d: Door = w.doors[id]
	d.latched = false
	d.open = true
	d.slide = 1.0
	for t: Thing in w.things.values():
		if t.kind == "table":
			t.wedge = ""
			t.pos = Vector2(80, 120)
	w.settle()
	var p := w.player
	p.pos = d._mid + (from.rotated(slant) if slant != 0.0 else from)
	p._prev = p.pos
	p.face = way
	if friend > 0.0:
		var m: Mate = w.mates.cen
		m.pos = p.pos - way * friend
		m._prev = m.pos
		m.enter("follow")
	if again:                  # they have only just come out of it
		p._came = id
		p._came_t = Tune.DOOR_BACK
	if chaser:
		var s := w.sick[0]
		s.delay = 0.0
		s.pos = p.pos - way * (62.0 if friend <= 40.0 else friend + 40.0)
		s.tgt = "player"
		s.seen = p.pos
		s.notice = 1.0
		s.enter("chase")
	var o := Orders.new()
	o.run = not walk
	o.move = way.rotated(slant)
	var pressed := false
	for i in 60 * 3:
		o.use_hit = false
		o.use = false
		if not pressed and press.call(d, p):
			pressed = true
			o.use_hit = true
			o.use = true
		w.tick(o)
	var inside := 0
	for s in w.sick:
		if s.delay <= 0.0 and Act.side(d, s.pos) == Act.side(d, d._mid + way * 30.0) and s.pos.distance_to(d._mid) < 260.0:
			inside += 1
	if inside > 0:
		print("  inside: ", inside)
	return [not d.open and d.slide < 0.05 and inside == 0, p.pos.distance_to(d._mid), p.hp < Tune.HP_MAX, pressed, (w.mates.cen as Mate).pos.x < d._mid.x, (w.mates.cen as Mate).hp]


func _door() -> void:
	## Shutting a door on the run. It used to work for about a seventh of a second.
	var ways := {"base_e": [Vector2(60, 0), Vector2.LEFT], "base_s": [Vector2(0, 60), Vector2.UP], "clinic_w": [Vector2(-60, 0), Vector2.RIGHT], "clinic_s": [Vector2(0, 60), Vector2.UP]}
	for id: String in ways:
		var from: Vector2 = ways[id][0]
		var way: Vector2 = ways[id][1]
		for when: Array in [["20 px before it", func(d: Door, p: Player) -> bool: return (d._mid - p.pos).dot(way) < 20.0],
				["in the doorway", func(d: Door, p: Player) -> bool: return Act.in_doorway(p, d)],
				["40 px past it", func(d: Door, p: Player) -> bool: return (p.pos - d._mid).dot(way) > 40.0],
				["70 px past it", func(d: Door, p: Player) -> bool: return (p.pos - d._mid).dot(way) > 70.0]]:
			var got := _through(id, from, way, when[1])
			_check(got[0] and got[3], "%s: the key %s shuts it" % [id, when[0]], "%d px on" % got[1])
	var r := _through("base_e", Vector2(60, 0), Vector2.LEFT, func(d: Door, p: Player) -> bool: return Act.in_doorway(p, d), true)
	_check(r[0] and not r[2], "and one that is four steps behind stays outside")
	r = _through("base_e", Vector2(60, 0), Vector2.LEFT, func(_d: Door, _p: Player) -> bool: return false)
	_check(not r[0], "nothing shuts by itself")
	for q: Array in [["in the doorway", func(d: Door, p: Player) -> bool: return Act.in_doorway(p, d)], ["40 px past it", func(d: Door, p: Player) -> bool: return d._mid.x - p.pos.x > 40.0]]:
		r = _through("base_e", Vector2(60, 0), Vector2.LEFT, q[1], false, false, 38.0)
		_check(r[0] and r[4], "pressed %s with Cen right behind: she gets in and it is shut" % q[0])
	r = _through("base_e", Vector2(60, 0), Vector2.LEFT, func(d: Door, p: Player) -> bool: return Act.in_doorway(p, d), true, false, 30.0)
	_check(r[0] and r[4] and int(r[5]) == Tune.MATE_HP, "also with one of them a step behind her", str(r))
	for far: float in [30.0, 60.0, 90.0, 120.0]:
		for q: Array in [["12 px before it", func(d: Door, p: Player) -> bool: return p.pos.x - d._mid.x < 12.0], ["30 px past it", func(d: Door, p: Player) -> bool: return d._mid.x - p.pos.x > 30.0]]:
			r = _through("base_e", Vector2(60, 0), Vector2.LEFT, q[1], true, false, far)
			_check(r[0] and r[4], "Cen %d px behind and one of them on her heels, pressed %s" % [far, q[0]], str(r))
	for id: String in ways:
		for turn: float in [-PI / 4.0, PI / 4.0]:
			r = _through(id, ways[id][0], ways[id][1], func(d: Door, p: Player) -> bool: return p.pos.distance_to(d._mid) < 26.0, false, false, 0.0, turn)
			_check(r[0] and r[1] > 14.0, "%s at a slant of %d degrees" % [id, rad_to_deg(turn)], str(r))
		r = _through(id, ways[id][0], ways[id][1], func(d: Door, p: Player) -> bool: return p.pos.distance_to(d._mid) < 24.0, false, false, 0.0, 0.0, true)
		_check(r[0] and r[1] > 40.0, "%s walking" % id, str(r))
	for at: float in [20.0, 45.0]:
		r = _through("base_e", Vector2(60, 0), Vector2.LEFT, func(d: Door, p: Player) -> bool: return p.pos.x - d._mid.x < at, false, true)
		_check(r[0] and r[1] > 60.0, "out and straight in again, pressed %d px before it: it waits until they are inside" % at, "%d px on" % r[1])
