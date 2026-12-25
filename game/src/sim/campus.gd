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
var doors: Array = []
var rects: Array[Rect2] = []
var bucket: Array[PackedInt32Array] = []
var sight_wall := PackedByteArray()  ## 1 blocks sight, 2 blocks sight only when crouched
var open_person := PackedByteArray()
var open_cart := PackedByteArray()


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
	for k: String in data.anchors:
		anchors[k] = Vector2(data.anchors[k][0], data.anchors[k][1])
	zones = data.zones
	doors = data.doors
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


func ground(p: Vector2) -> String:
	var c := cell_of(p)
	return floor_ch[c.y][c.x]


func zone_id(p: Vector2) -> String:
	for z: Dictionary in zones:
		if p.x >= z.x * T and p.x < (z.x + z.w) * T and p.y >= z.y * T and p.y < (z.y + z.h) * T:
			return z.id
	return "field"


func zone_name(id: String) -> String:
	for z: Dictionary in zones:
		if z.id == id:
			return z.name
	return "校園"


func in_zone(p: Vector2, id: String) -> bool:
	for z: Dictionary in zones:
		if z.id == id and p.x >= z.x * T and p.x < (z.x + z.w) * T and p.y >= z.y * T and p.y < (z.y + z.h) * T:
			return true
	return false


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
