class_name AudioEar
extends RefCounted
## What reaches the player. The simulation decides how far a noise carries; this turns its
## tiles into decibels, dullness, and left or right.

const SILENT := -80.0
const DEPTH := 28.0            ## dB between "at your ear" and "just about gone"
const STEP := 8.0              ## px between two looks at the cost map


static func line(w: World, at: Vector2) -> Vector2:
	## Loudness lost on the straight way to the player, in tiles: x all of it, y only what
	## walls, doors and glass took. The simulation's own waves find the way round corners, so
	## this is the pessimist; use it for things that have no wave of their own.
	var to := w.player.pos
	var d := at.distance_to(to)
	var n := int(d / STEP)
	if n < 1 or w._cost.is_empty():
		return Vector2(d / 16.0, 0.0)
	var c := w.campus
	var open := 4 + w._rain_step
	var all := 0
	var solid := 0
	for i in n:
		var j := c.cell_index(at.lerp(to, (i + 0.5) / n))
		var q := w._cost[j]
		all += q
		solid += q - (4 if c.roof[j] else open)
	var k := d / n / 64.0
	return Vector2(all * k, maxf(0.0, solid * k))


static func share(lost: float, loud: float) -> float:
	## 1 = all of it arrives, 0 = nothing. Same scale as `heard.level / heard.loud`.
	return clampf(1.0 - lost / maxf(loud, 0.1), 0.0, 1.0)


static func db(part: float, depth := DEPTH) -> float:
	if part <= 0.0:
		return SILENT
	return -depth * pow(1.0 - part, 1.2) - 26.0 * pow(maxf(0.0, 1.0 - part / 0.1), 2.0)     # the last tenth slips away


static func side(w: World, at: Vector2) -> float:
	## -1 left .. 1 right, never quite either: a sound beside you still reaches both ears.
	var d := at - w.player.pos
	return 0.8 * d.x / sqrt(d.length_squared() + 48.0 * 48.0)


static func dull(walls: float, part: float) -> int:
	## 0 clear, 1 through a wall, 2 through several. Distance alone also takes the edge off.
	if walls > 5.0:
		return 2
	return 1 if walls > 1.2 or part < 0.3 else 0


static func cutoff(walls: float) -> float:
	## The same as a filter setting, for the few sounds that have a filter to themselves.
	return 20000.0 * pow(2.0, -4.6 * (1.0 - exp(-maxf(0.0, walls) / 4.5)))


static func openness(w: World, at: Vector2) -> float:
	## How much sky a place hears: 0 in a shut room, about half in a corridor or under an
	## awning, 1 outside. Walls, glass and shut doors all close it.
	var c := w.campus
	if not c.indoor(at):
		return 1.0
	if w._cost.is_empty():
		return 0.2
	var sky := 0.0
	for k in 12:
		var dir := Vector2.from_angle(k * TAU / 12.0)
		for i in range(1, 8):
			var j := c.cell_index(at + dir * 12.0 * i)
			if w._cost[j] - (4 if c.roof[j] else 4 + w._rain_step) >= 5:
				break
			if c.roof[j] == 0:
				sky += 1.0 - i / 10.0
				break
	return clampf(sky / 5.0, 0.0, 0.7)
