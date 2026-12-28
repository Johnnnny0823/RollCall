class_name Campus
extends RefCounted
## Fixed school geometry: what blocks bodies, sight and sound, and what places are called.
## Loaded once from data/map.json, which the art pipeline exports from the same layout
## that paints the ground, so picture and collision cannot drift apart.

enum { FREE, WALL, GLASS, LOW, TALL, VOID, FACE }

const T := 16

static var _shared: Campus

var w := 0
var h := 0
var cells := PackedByteArray()
var roof := PackedByteArray()
var floor_ch: Array = []
var data: Dictionary = {}
var anchors: Dictionary = {}
var zones: Array = []
var zone_at := PackedInt32Array()    ## per cell, the first zone that covers it, or -1
var regions: Array = []              ## 0 is the open ground with all ground floors, the rest are upper storeys
var region := PackedByteArray()      ## per cell, index into regions
var stairs: Array = []               ## {id, a, b, a_out, b_out} in px
var _panes := {}                     ## per zone, see panes()
var link := PackedInt32Array()       ## per cell, the cell at the other end of the stairs that begin here, or -1
var lanes: Array = []                ## the loops visitors walk, old quad first
var looks: Array = []                ## windows to watch the open ground from: {id, pos, at, name}
var doors: Array = []
var rects: Array[Rect2] = []
var bucket: Array[PackedInt32Array] = []
var sight_wall := PackedByteArray()  ## 1 blocks sight, 2 blocks sight only when crouched, 3 is corn: two rows of it do
var shallow := PackedByteArray()     ## water one can wade through
var open_person := PackedByteArray()
var open_cart := PackedByteArray()

var _zone_rects := {}
var _zone_names := {}
var _ways := {}
var _legs := {}


static func shared() -> Campus:
	if _shared == null:
		_shared = Campus.new()
		_shared._load()
	return _shared


func _load() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/map.json"))
	w = int(data.w)
	h = int(data.h)
	cells.resize(w * h)
	roof.resize(w * h)
	sight_wall.resize(w * h)
	shallow.resize(w * h)
	open_person.resize(w * h)
	open_cart.resize(w * h)
	floor_ch = data.floor
	var code := {".": FREE, "#": WALL, "=": FACE, "w": GLASS, "l": LOW, "t": TALL, "x": VOID}
	for y in h:
		var row: String = data.cells[y]
		var rr: String = data.roof[y]
		for x in w:
			var c: int = code[row[x]]
			cells[y * w + x] = c
			roof[y * w + x] = 1 if rr[x] == "1" else 0
			sight_wall[y * w + x] = 1 if c == WALL or c == FACE or c == TALL or c == VOID else (2 if c == LOW else 0)
			if c == FREE and floor_ch[y][x] == "Y":
				sight_wall[y * w + x] = 3
			shallow[y * w + x] = 1 if c == FREE and floor_ch[y][x] == "z" else 0
	for k: String in data.anchors:
		anchors[k] = Vector2(data.anchors[k][0], data.anchors[k][1])
	if not anchors.has("seat_yang"):
		anchors["seat_yang"] = Vector2(232, 185)
	lanes = (data.crowd_paths as Array).duplicate()
	lanes.append_array(data.get("far_paths", []))
	lanes.append_array(data.get("fair_paths", []))
	lanes.append_array(data.get("east_paths", []))
	zones = data.zones
	doors = data.doors
	_name_cells()
	_merge_rects()
	for p: Dictionary in data.props:
		if p.bw > 0 and p.bh > 0:
			var r := Rect2(p.x - p.bw / 2.0, p.y - p.bh, p.bw, p.bh)
			rects.append(r)
			if p.tall:
				_mark_tall(r)
	_fill_buckets()
	for y in h:
		for x in w:
			var c := Vector2(x * T + 8, y * T + 8)
			var i := y * w + x
			open_person[i] = 1 if cells[i] == FREE and _clear_static(c, 5.5) else 0
			open_cart[i] = 1 if cells[i] == FREE and _clear_static(c, 9.5) else 0


func _name_cells() -> void:
	zone_at.resize(w * h)
	zone_at.fill(-1)
	for i in range(zones.size() - 1, -1, -1):       # the first one listed wins
		var z: Dictionary = zones[i]
		for y in range(maxi(0, int(z.y)), mini(h, int(z.y + z.h))):
			for x in range(maxi(0, int(z.x)), mini(w, int(z.x + z.w))):
				zone_at[y * w + x] = i
		if not _zone_rects.has(z.id):
			_zone_rects[z.id] = []
			_zone_names[z.id] = z.name
		_zone_rects[z.id].append(Rect2(z.x * T, z.y * T, z.w * T, z.h * T))
	_fill_gaps()
	regions = data.get("regions", [{"id": "ground", "name": "", "building": "", "level": 1, "x": 0, "y": 0, "w": w, "h": h, "over": [0, 0]}])
	region.resize(w * h)
	for i in range(1, regions.size()):
		var q: Dictionary = regions[i]
		for y in range(int(q.y), int(q.y + q.h)):
			for x in range(int(q.x), int(q.x + q.w)):
				region[y * w + x] = i
	link.resize(w * h)
	link.fill(-1)
	for e: Dictionary in data.get("stairs", []):
		var s := {"id": e.id, "up": e.up, "down": e.down}
		for k: String in ["a", "b", "a_out", "b_out"]:
			s[k] = Vector2(e[k][0], e[k][1])
		stairs.append(s)
		link[cell_index(s.a)] = cell_index(s.b_out)
		link[cell_index(s.b)] = cell_index(s.a_out)
	for e: Dictionary in data.get("looks", []):
		looks.append({"id": e.id, "pos": Vector2(e.x, e.y), "at": Vector2(e.at[0], e.at[1]), "name": e.name})


func _fill_gaps() -> void:
	## The strip between a hall and its corridor, or the tile under a door, belongs to the room beside it.
	var inner := PackedByteArray()
	for z: Dictionary in zones:
		var n := 0
		for y in range(maxi(0, int(z.y)), mini(h, int(z.y + z.h))):
			for x in range(maxi(0, int(z.x)), mini(w, int(z.x + z.w))):
				n += 1 if roof[y * w + x] else -1
		inner.append(1 if n > 0 else 0)
	var gaps: Array[int] = []
	for i in range(w + 1, w * h - w - 1):
		if cells[i] == FREE and roof[i] and (zone_at[i] < 0 or not inner[zone_at[i]]):
			gaps.append(i)
	for _pass in 5:
		var found := {}
		for i in gaps:
			for d: int in [-w, w, -1, 1]:
				if cells[i + d] == FREE and zone_at[i + d] >= 0 and inner[zone_at[i + d]]:
					found[i] = zone_at[i + d]
					break
		for i: int in found:
			zone_at[i] = found[i]
			gaps.erase(i)


func _merge_rects() -> void:
	var used := PackedByteArray()
	used.resize(w * h)
	for y in h:
		var x := 0
		while x < w:
			var i := y * w + x
			if cells[i] == FREE or used[i]:
				x += 1
				continue
			var x1 := x
			while x1 < w and cells[y * w + x1] != FREE and not used[y * w + x1]:
				x1 += 1
			var y1 := y + 1
			while y1 < h:
				var ok := true
				for k in range(x, x1):
					if cells[y1 * w + k] == FREE or used[y1 * w + k]:
						ok = false
						break
				if not ok:
					break
				y1 += 1
			for yy in range(y, y1):
				for k in range(x, x1):
					used[yy * w + k] = 1
			rects.append(Rect2(x * T, y * T, (x1 - x) * T, (y1 - y) * T))
			x = x1


func _mark_tall(r: Rect2) -> void:
	for y in range(maxi(0, int(r.position.y) / T), mini(h, int(r.end.y - 1) / T + 1)):
		for x in range(maxi(0, int(r.position.x) / T), mini(w, int(r.end.x - 1) / T + 1)):
			var o := r.intersection(Rect2(x * T, y * T, T, T))
			if o.size.x >= 9.0 and o.size.y >= 4.0:
				sight_wall[y * w + x] = 1


func _fill_buckets() -> void:
	bucket.resize(w * h)
	for i in rects.size():
		var g := rects[i].grow(14.0)
		for y in range(maxi(0, int(g.position.y) / T), mini(h, int(g.end.y) / T + 1)):
			for x in range(maxi(0, int(g.position.x) / T), mini(w, int(g.end.x) / T + 1)):
				bucket[y * w + x].append(i)


func _clear_static(p: Vector2, r: float) -> bool:
	for id in bucket[cell_index(p)]:
		var q := rects[id]
		var c := Vector2(clampf(p.x, q.position.x, q.end.x), clampf(p.y, q.position.y, q.end.y))
		if c.distance_squared_to(p) < r * r:
			return false
	return true


func open_near(p: Vector2, r := 6.0) -> Vector2:
	## The closest free spot to p, for things that lie about.
	for ring in 9:
		for k in maxi(1, ring * 8):
			var q := p + Vector2.from_angle(TAU * k / maxi(1, ring * 8)) * ring * 6.0
			if open_person[cell_index(q)] and _clear_static(q, r):
				return q
	return p


# --- lookups ---------------------------------------------------------------
func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x) / T, 0, w - 1), clampi(int(p.y) / T, 0, h - 1))


func cell_index(p: Vector2) -> int:
	return clampi(int(p.y) / T, 0, h - 1) * w + clampi(int(p.x) / T, 0, w - 1)


func indoor(p: Vector2) -> bool:
	return roof[cell_index(p)] == 1


func wet(p: Vector2) -> bool:
	## Water, whether one can stand in it or not.
	return ground(p) in ["z", "q"]


func ground(p: Vector2) -> String:
	var c := cell_of(p)
	return floor_ch[c.y][c.x]


func zone_id(p: Vector2) -> String:
	var i := zone_at[cell_index(p)]
	return zones[i].id if i >= 0 else "campus"


func zone_name(id: String) -> String:
	return _zone_names.get(id, "校園")


func in_zone(p: Vector2, id: String) -> bool:
	for r: Rect2 in _zone_rects.get(id, []):
		if r.has_point(p):
			return true
	return false


func region_of(p: Vector2) -> int:
	return region[cell_index(p)]


func region_rect(i: int) -> Rect2:
	var q: Dictionary = regions[i]
	return Rect2(q.x * T, q.y * T, q.w * T, q.h * T)


func under(p: Vector2) -> Vector2:
	## The spot on the open ground that lies below a place on an upper floor; the place itself on the ground.
	var i := region_of(p)
	if i == 0:
		return p
	var q: Dictionary = regions[i]
	return p + Vector2(q.over[0] - q.x, q.over[1] - q.y) * T


func stairs_at(p: Vector2, near := 10.0) -> Dictionary:
	## {id, at, to, up} when p stands on a landing: `to` is where one comes out.
	## Two flights may be side by side: the nearer one counts.
	var best := near * near
	var out := {}
	for s: Dictionary in stairs:
		var a: float = s.a.distance_squared_to(p)
		var b: float = s.b.distance_squared_to(p)
		if minf(a, b) < best:
			best = minf(a, b)
			out = {"id": s.id, "at": s.a, "to": s.b_out, "up": true} if a <= b else {"id": s.id, "at": s.b, "to": s.a_out, "up": false}
	return out


func by_stairs(p: Vector2, near: float) -> bool:
	for s: Dictionary in stairs:
		if s.a.distance_squared_to(p) < near * near or s.b.distance_squared_to(p) < near * near:
			return true
	return false


func panes(id: String) -> PackedVector2Array:
	## Spots on the far side of the windows and sliding doors of a room, about one step out.
	if _panes.has(id):
		return _panes[id]
	var out := PackedVector2Array()
	for r: Rect2 in _zone_rects.get(id, []):
		for y in range(maxi(0, int(r.position.y / T) - 3), mini(h, int(r.end.y / T) + 3)):
			for x in range(maxi(0, int(r.position.x / T) - 3), mini(w, int(r.end.x / T) + 3)):
				if cells[y * w + x] == GLASS:
					for d: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
						_pane(id, Vector2(x + 0.5, y + 0.5) * T, Vector2(d) * T, out)
	for e: Dictionary in doors:
		if e.kind == "slide":
			var d := Vector2(T, 0) if e.axis == "v" else Vector2(0, T)
			var at := Rect2(e.rect[0], e.rect[1], e.rect[2], e.rect[3]).get_center()
			_pane(id, at, d, out)
			_pane(id, at, -d, out)
	_panes[id] = out
	return out


func _pane(id: String, at: Vector2, d: Vector2, out: PackedVector2Array) -> void:
	## Glass at `at` belongs to the room when the room is on one side, at most three tiles in; then the open floor on the other side counts.
	var inside := false
	for i in range(1, 4):
		var c := cell_index(at - d * i)
		inside = inside or (cells[c] == FREE and zone_id(at - d * i) == id)
	if not inside:
		return
	for i in range(1, 4):
		var p := at + d * i
		if cells[cell_index(p)] == FREE and zone_id(p) != id:
			for q in out:
				if q.distance_squared_to(p) < 24.0 * 24.0:
					return
			out.append(p)
			return


func way(from: int, to: int) -> Vector2:
	## The landing to walk to first, for somebody who has to get from one storey to another. INF when there is none.
	if from == to:
		return Vector2.INF
	var key := from * 64 + to
	if not _ways.has(key):
		_ways[key] = _find_way(from, to)
	return _ways[key]


func way_near(from: int, to: int, at: Vector2, keep: Vector2) -> Vector2:
	## Like way(), for somebody who follows: of the flights that are equally short, `keep` (the one the player took,
	## or the one already chosen) comes first, then the nearest.
	if from == to:
		return Vector2.INF
	var key := from * 64 + to
	if not _legs.has(key):
		_legs[key] = _find_legs(from, to)
	var best := Vector2.INF
	for q: Vector2 in _legs[key]:
		if q.distance_squared_to(keep) < 1.0:
			return q
		if not best.is_finite() or q.distance_squared_to(at) < best.distance_squared_to(at):
			best = q
	return best


func _find_legs(from: int, to: int) -> PackedVector2Array:
	var far := {to: 0}                 # storeys by the number of flights to the goal
	var ring: Array[int] = [to]
	while not ring.is_empty() and not far.has(from):
		var next: Array[int] = []
		for s: Dictionary in stairs:
			for k: Array in [[s.a, s.b], [s.b, s.a]]:
				var b := region_of(k[1])
				if region_of(k[0]) in ring and not far.has(b):
					far[b] = int(far[region_of(k[0])]) + 1
					next.append(b)
		ring = next
	var out := PackedVector2Array()
	if far.has(from):
		for s: Dictionary in stairs:
			for k: Array in [[s.a, s.b], [s.b, s.a]]:
				if region_of(k[0]) == from and int(far.get(region_of(k[1]), 99)) == int(far[from]) - 1:
					out.append(k[0])
	return out


func _find_way(from: int, to: int) -> Vector2:
	var first := {}
	var ring: Array[int] = [from]
	while not ring.is_empty():
		var next: Array[int] = []
		for r in ring:
			for s: Dictionary in stairs:
				for k: Array in [[s.a, s.b], [s.b, s.a]]:
					var b := region_of(k[1])
					if region_of(k[0]) != r or b == from or first.has(b):
						continue
					first[b] = first.get(r, k[0])
					if b == to:
						return first[b]
					next.append(b)
		ring = next
	return Vector2.INF


# --- bodies ----------------------------------------------------------------
func push_out(p: Vector2, r: float) -> Vector2:
	var ids := bucket[cell_index(p)]
	if ids.is_empty():
		return p
	for _i in 3:
		var hit := false
		for id in ids:
			var n := circle_rect(p, r, rects[id])
			if n != Vector2.ZERO:
				p += n
				hit = true
		if not hit:
			break
	return p


static func circle_rect(p: Vector2, r: float, q: Rect2) -> Vector2:
	## Smallest correction that takes a circle out of a rectangle.
	var e := q.end
	var cx := clampf(p.x, q.position.x, e.x)
	var cy := clampf(p.y, q.position.y, e.y)
	var d := Vector2(p.x - cx, p.y - cy)
	var l2 := d.length_squared()
	if l2 >= r * r:
		return Vector2.ZERO
	if l2 > 0.0001:
		var l := sqrt(l2)
		return d * ((r - l) / l)
	var left := p.x - q.position.x
	var right := e.x - p.x
	var top := p.y - q.position.y
	var bottom := e.y - p.y
	var m := minf(minf(left, right), minf(top, bottom))
	if m == left:
		return Vector2(-left - r, 0)
	if m == right:
		return Vector2(right + r, 0)
	if m == top:
		return Vector2(0, -top - r)
	return Vector2(0, bottom + r)


func rect_free(q: Rect2) -> bool:
	for y in range(maxi(0, int(q.position.y) / T), mini(h, int(q.end.y) / T + 1)):
		for x in range(maxi(0, int(q.position.x) / T), mini(w, int(q.end.x) / T + 1)):
			for id in bucket[y * w + x]:
				if rects[id].intersects(q):
					return false
	return true
