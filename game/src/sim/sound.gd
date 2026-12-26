class_name Sound
extends RefCounted
## The one system every noise goes through. Walls, shut doors and rain make a sound
## travel "further" than it looks, so it arrives weaker or not at all.

const SPEED := 5          ## quarter tiles per tick, about 75 tiles a second
const MAX_WAVES := 20
const NEVER := 1 << 16
const STAIRS := 12        ## quarter tiles up or down a flight

static var _kept := {}


static func emit(w: World, at: Vector2, loud: float, kind: String, src: String) -> void:
	if loud <= 0.0:
		return
	var v := Wave.new()
	v.at = at
	v.loud = loud
	v.kind = kind
	v.src = src
	v.limit = int(loud * 4.0)
	v.dist.resize(w.campus.w * w.campus.h)
	v.dist.fill(Wave.FAR)
	v.rings.resize(v.limit + 1)
	var i := w.campus.cell_index(at)
	v.dist[i] = 0
	v.rings[0].append(i)
	w._waves.append(v)
	if w._waves.size() > MAX_WAVES:
		w._waves.pop_front()


static func resume(w: World, d: Dictionary) -> void:
	## Picks a saved wave up where it was, without telling anyone twice.
	emit(w, Vector2(d.at[0], d.at[1]), d.loud, d.kind, d.src)
	var v := w._waves[w._waves.size() - 1]
	_grow(w, v, int(d.cur) - 1)
	for n: Variant in d.told:
		v.told[int(n)] = true


static func rebuild_cost(w: World) -> void:
	## Cost of entering each cell. Only redone when a door changes or the rain steps up.
	var c := w.campus
	w._cost = _bare(c, w._rain_step).duplicate()
	for d: Door in w.doors.values():
		if d.blocks():
			for cell in d._cells:
				w._cost[cell.y * c.w + cell.x] += int(Tune.DOOR_COST * 4.0)
	w._cost_dirty = false


static func _bare(c: Campus, rain: int) -> PackedInt32Array:
	## Without the doors. Kept for every strength of rain, because the campus is large.
	if _kept.has(rain):
		return _kept[rain]
	var n := c.w * c.h
	var cost := PackedInt32Array()
	cost.resize(n)
	var out := 4 + rain
	var add := {Campus.FREE: 0, Campus.LOW: 0, Campus.WALL: int(Tune.WALL_COST * 4.0), Campus.FACE: 6, Campus.GLASS: int(Tune.GLASS_COST * 2.0), Campus.TALL: 6, Campus.VOID: 6}
	var below: int = int(c.regions[0].h) * c.w        # upper storeys lie from here on, and nothing leaks from one to the next
	for i in n:
		cost[i] = (4 if c.roof[i] else out) + int(add[c.cells[i]]) if i < below or c.region[i] > 0 else NEVER
	_kept[rain] = cost
	return cost


static func step(w: World) -> void:
	var rs := int(round(w.rain * 5.6))
	if rs != w._rain_step:
		w._rain_step = rs
		w._cost_dirty = true
	if w._cost_dirty or w._cost.is_empty():
		rebuild_cost(w)
	var i := 0
	while i < w._waves.size():
		var v := w._waves[i]
		_grow(w, v, v.cur + SPEED)
		_deliver(w, v)
		if v.done:
			w._waves.remove_at(i)
		else:
			i += 1


static func _grow(w: World, v: Wave, upto: int) -> void:
	var c := w.campus
	var gw := c.w
	var last := gw * c.h
	var cost := w._cost
	var dist := v.dist
	v.dist = PackedInt32Array()          # one owner, or every write would copy the whole campus
	var link := c.link
	var limit := v.limit
	while v.cur <= upto:
		if v.cur > limit:
			v.done = true
			break
		var ring := v.rings[v.cur]
		var here := v.cur
		for i in ring:
			if dist[i] != here:
				continue
			var x := i % gw
			if link[i] >= 0 and here + STAIRS < dist[link[i]]:
				dist[link[i]] = here + STAIRS
				if here + STAIRS <= limit:
					v.rings[here + STAIRS].append(link[i])
			for k in 4:
				var j := i
				match k:
					0:
						if x == 0: continue
						j = i - 1
					1:
						if x == gw - 1: continue
						j = i + 1
					2:
						j = i - gw
						if j < 0: continue
					3:
						j = i + gw
						if j >= last: continue
				var nd := here + cost[j]
				if nd < dist[j]:
					dist[j] = nd
					if nd <= limit:
						v.rings[nd].append(j)
			if x > 0 and x < gw - 1:
				for k in 4:
					var j := i
					match k:
						0: j = i - gw - 1
						1: j = i - gw + 1
						2: j = i + gw - 1
						3: j = i + gw + 1
					if j < 0 or j >= last:
						continue
					var nd := here + (cost[j] * 3 >> 1)
					if nd < dist[j]:
						dist[j] = nd
						if nd <= limit:
							v.rings[nd].append(j)
		v.cur += 1
	v.dist = dist


static func too_far(w: World) -> void:
	## The chorus is over and not one of those around the player has heard any of it. Say so, once a day.
	var key := "song_far_%d" % w.day
	var sp := w.speaker()
	if w.is_set(key) or w.is_set("song_got") or w.phase != "night" or w.flags.has("cut") or sp.pos.distance_to(w.player.pos) < 200.0:
		return
	var near := 0
	for s in w.sick:
		if s.delay <= 0.0 and s.group != "street" and s.pos.distance_squared_to(w.player.pos) < 200.0 * 200.0:
			near += 1
	if near >= 2:
		w.flags[key] = true
		w.mutter(w.player, "song_far")


static func _deliver(w: World, v: Wave) -> void:
	var c := w.campus
	for s in w.sick:
		if s.delay > 0.0 or v.told.has(s.n):
			continue
		var i := c.cell_index(s.pos)
		var q := v.dist[i]
		if q < v.cur or v.done:
			v.told[s.n] = true
			if q <= v.limit:
				var hush := w.rain * (Tune.RAIN_FLOOR if c.roof[i] == 0 else 0.7)
				var level := v.loud - q / 4.0 - hush
				if level > 0.25:
					Infected.hear(w, s, v, level)
					if v.kind == "song" and s.pos.distance_squared_to(w.player.pos) < 200.0 * 200.0:
						w.flags.song_got = true
	if not v.told.has(-1):
		var q := v.dist[c.cell_index(w.player.pos)]
		if q < v.cur or v.done:
			v.told[-1] = true
			var level := maxf(0.0, v.loud - q / 4.0) if q <= v.limit else 0.0
			w.events.append({"e": "heard", "kind": v.kind, "pos": v.at, "level": level, "loud": v.loud, "src": v.src})
