extends SceneTree
## Same seed, same tasks, same moment for the song: only the socket differs. The bot sets
## the afternoon up through Orders, waits in the storeroom and presses the remote.
##   ++ PLACE SEED [SONG_AT] [STOP_AT]    STOP_AT = seconds of song before pressing again

const ZONES := ["corridor", "courtyard", "stage", "field", "canopy", "service", "lane_w", "lane_e", "base", "clinic"]

var place := "a"
var song_at := 17.0
var stop_at := 99.0
var rows := []
var shots := []


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	place = a[0]
	if a.size() > 2:
		song_at = float(a[2])
	if a.size() > 3:
		stop_at = float(a[3])
	var w := World.fresh(int(a[1]))
	var b := Drive.run(w, _play)
	print("place %s seed %s song at +%.0f s stop after %.0f s   %s" % [place, a[1], song_at, stop_at, b.failed])
	print("  t+  song charge  door%  cen          " + " ".join(ZONES.map(func(z: String) -> String: return z.left(8).rpad(9))) + " corridor-route  court-route  track-route  at-speaker")
	for r: Dictionary in rows:
		print("%4d %5.1f %6.1f %6.0f  %-12s " % [r.t, r.song, r.charge, r.door, r.cen] + " ".join(ZONES.map(func(z: String) -> String: return str(r.zones.get(z, 0)).rpad(9))) + " %5d %13d %12d %11d" % [r.routes[0], r.routes[1], r.routes[2], r.listening])
	var f := FileAccess.open("D:/AI-Workspace/test-output/RollCall/sim/ab_%s_%s%s.json" % [place, a[1], "" if stop_at > 60.0 else "_stop%d" % int(stop_at)], FileAccess.WRITE)
	f.store_string(JSON.stringify({"rows": rows, "sick": shots}))
	quit()


func _play(b: Bot) -> void:
	var w := b.w
	if not await Plans.afternoon(b, place, ["clear", "power"]):
		return
	if not await Plans.until_night(b, Vector2(77.4, 33.4) * 16.0):
		return
	var routes := _routes(w)
	var t0 := w.time
	var next := 0.0
	var played := false
	var stopped := false
	while w.time - t0 < 240.0:
		var t := w.time - t0
		if not played and t >= song_at:
			played = true
			b.o.remote = true
		elif played and not stopped and t >= song_at + stop_at:
			stopped = true
			if w.speaker().playing:
				b.o.remote = true
		if t >= next:
			if int(next) in [50, 110, 220]:
				shots.append({"t": next, "at": w.sick.filter(func(s: Sick) -> bool: return s.delay <= 0.0).map(func(s: Sick) -> Array: return [int(s.pos.x), int(s.pos.y)])})
			next += 10.0
			var zones := {}
			for s in w.sick:
				if s.delay <= 0.0 and s.group != "street":
					var z := w.campus.zone_id(s.pos)
					zones[z] = int(zones.get(z, 0)) + 1
			rows.append({"t": int(t), "song": w.speaker().song if w.speaker().playing else -1.0, "charge": _charge(w), "listening": _listening(w), "door": 100.0 * w.doors.clinic_w.hp / w.doors.clinic_w._hp_max, "zones": zones,
				"cen": "%s@%s" % [w.mates.cen.mode, w.campus.zone_id(w.mates.cen.pos)], "routes": routes.map(func(r: PackedVector2Array) -> int: return _near(w, r))})
		await b.ticked


func _charge(w: World) -> float:
	var bat := w.battery_at("speaker")
	return bat.charge if bat != null else 0.0


func _listening(w: World) -> int:
	## Infected on their way to where the speaker stands, or already beside it.
	var sp := w.speaker().pos
	return w.sick.filter(func(s: Sick) -> bool: return s.delay <= 0.0 and s.group != "street" and (s.pos.distance_to(sp) < 120.0 or (s.mode in ["seek", "gather"] and s.goal.distance_to(sp) < 60.0))).size()


func _near(w: World, route: PackedVector2Array) -> int:
	## Infected close enough to a route to see someone pushing a cart along it.
	var n := 0
	for s in w.sick:
		if s.delay > 0.0 or s.group == "street":
			continue
		for p in route:
			if s.pos.distance_squared_to(p) < 96.0 * 96.0 and w.sees(s.pos, p, false):
				n += 1
				break
	return n


func _routes(w: World) -> Array:
	## The three ways home from the clinic, kept apart by blocking the other two.
	var out := []
	var cuts := [[Rect2i(24, 15, 36, 10)], [Rect2i(23, 9, 34, 5)], [Rect2i(24, 15, 36, 10), Rect2i(23, 9, 37, 5)]]
	for cut: Array in cuts:
		var g := AStarGrid2D.new()
		g.region = Rect2i(0, 0, 88, 50)
		g.cell_size = Vector2(16, 16)
		g.offset = Vector2(8, 8)
		g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.update()
		for y in 50:
			for x in 88:
				g.set_point_solid(Vector2i(x, y), w.campus.open_cart[y * 88 + x] == 0)
		for q: Rect2i in cut:
			g.fill_solid_region(q, true)
		out.append(g.get_point_path(Vector2i(68, 10), Vector2i(12, 9), true))
	return out
