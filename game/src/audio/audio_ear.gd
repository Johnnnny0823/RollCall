class_name AudioEar
extends RefCounted
## What reaches the ear. The simulation decides how far a noise carries; this turns its tiles
## into decibels, dullness, and left or right.
##
## The ear is the player's, except while the picture is somewhere else: then it goes along.
## Storeys lie side by side on one grid, so the way between two of them is not a straight line
## on the map: it leads up the stairs, or through the ceiling.

const SILENT := -80.0
const DEPTH := 28.0            ## dB between "at your ear" and "just about gone"
const STEP := 8.0              ## px between two looks at the cost map
const LOOKS := 64              ## most looks along one line; beyond half a street they lie further apart
const FARTHEST := 60.0         ## tiles; nothing without a wave of its own is asked for over more
const CEILING := 11.0          ## tiles that a floor of concrete takes
const FLIGHT := 3.0            ## tiles that the turn in a staircase takes

static var at := Vector2.ZERO  ## where the ear is
static var region := 0         ## and on which storey
static var elsewhere := false  ## it is not with the player: a scene, or a window

static var _below := Vector2.ZERO      ## the spot on the ground under it


static func stand(w: World) -> void:
	## Once before anything is judged.
	var e := w.eye()
	elsewhere = e.is_finite()
	at = e if elsewhere else w.player.pos
	region = w.campus.region_of(at)
	_below = w.campus.under(at)


static func line(w: World, from: Vector2, most := FARTHEST) -> Vector2:
	## Loudness lost on the straight way to the ear, in tiles: x all of it, y only what walls,
	## doors and glass took. The simulation's own waves find the way round corners, so this is
	## the pessimist; use it for things that have no wave of their own.
	var r := w.campus.region_of(from)
	if r != region:
		return _storeys(w, from, r, most)
	return _scan(w, from, at, most)


static func _scan(w: World, from: Vector2, to: Vector2, most: float) -> Vector2:
	var d := from.distance_to(to)
	var n := mini(int(d / STEP), LOOKS)
	if n < 1 or d > most * 16.0 or w._cost.is_empty():
		return Vector2(d / 16.0, 0.0)      # open ground alone takes one a tile, so this is out of reach anyway
	var c := w.campus
	var open := 4 + w._rain_step
	var all := 0
	var solid := 0
	for i in n:
		var j := c.cell_index(from.lerp(to, (i + 0.5) / n))
		var q := w._cost[j]
		all += q
		solid += q - (4 if c.roof[j] else open)
	var k := d / n / 64.0
	return Vector2(all * k, maxf(0.0, solid * k))


static func _storeys(w: World, from: Vector2, r: int, most: float) -> Vector2:
	var c := w.campus
	var d := _below.distance_to(c.under(from)) / 16.0
	var floors := absi(int(c.regions[r].level) - int(c.regions[region].level))
	var best := Vector2(d + CEILING * maxi(1, floors), CEILING)
	if (r == 0 or region == 0) and not c.indoor(at) and not c.indoor(from):
		best = Vector2(d + 3.0 * floors, 0.6)          # from a roof terrace one simply hears the yard
	if d > most:
		return best
	for s: Dictionary in c.stairs:
		var i := c.region_of(s.a)
		var j := c.region_of(s.b)
		var foot := Vector2.INF
		var head := Vector2.INF
		if i == r and j == region:
			foot = s.a
			head = s.b
		elif j == r and i == region:
			foot = s.b
			head = s.a
		else:
			continue
		if (from.distance_to(foot) + at.distance_to(head)) / 16.0 + FLIGHT >= best.x:
			continue
		var one := _scan(w, from, foot, most)
		var two := _scan(w, head, at, most)
		var way := Vector2(one.x + two.x + FLIGHT, one.y + two.y + 1.6)
		if way.x < best.x:
			best = way
	return best


static func seems(w: World, from: Vector2) -> Vector2:
	## Where on the ear's own storey a sound from another one appears to be.
	if w.campus.region_of(from) == region:
		return from
	return at + w.campus.under(from) - _below


static func share(lost: float, loud: float) -> float:
	## 1 = all of it arrives, 0 = nothing. Same scale as `heard.level / heard.loud`.
	return clampf(1.0 - lost / maxf(loud, 0.1), 0.0, 1.0)


static func db(part: float, depth := DEPTH) -> float:
	if part <= 0.0:
		return SILENT
	return -depth * pow(1.0 - part, 1.2) - 26.0 * pow(maxf(0.0, 1.0 - part / 0.1), 2.0)     # the last tenth slips away


static func side(w: World, from: Vector2) -> float:
	## -1 left .. 1 right, never quite either: a sound beside you still reaches both ears.
	var d := seems(w, from) - at
	return 0.8 * d.x / sqrt(d.length_squared() + 48.0 * 48.0)


static func dull(walls: float, part: float) -> int:
	## 0 clear, 1 through a wall, 2 through several. Distance alone also takes the edge off.
	if walls > 5.0:
		return 2
	return 1 if walls > 1.2 or part < 0.3 else 0


static func cutoff(walls: float) -> float:
	## The same as a filter setting, for the few sounds that have a filter to themselves.
	return 20000.0 * pow(2.0, -4.6 * (1.0 - exp(-maxf(0.0, walls) / 4.5)))


static func openness(w: World, p: Vector2) -> float:
	## How much sky a place hears: 0 in a shut room, about half in a corridor or under an
	## awning, 1 outside. Walls, glass and shut doors all close it.
	var c := w.campus
	if not c.indoor(p):
		return 1.0
	if w._cost.is_empty():
		return 0.2
	var sky := 0.0
	for k in 12:
		var dir := Vector2.from_angle(k * TAU / 12.0)
		for i in range(1, 8):
			var j := c.cell_index(p + dir * 12.0 * i)
			if w._cost[j] - (4 if c.roof[j] else 4 + w._rain_step) >= 5:
				break
			if c.roof[j] == 0:
				sky += 1.0 - i / 10.0
				break
	return clampf(sky / 5.0, 0.0, 0.7)
