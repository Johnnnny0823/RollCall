class_name Flow
extends RefCounted
## One map of "which way out" for everybody who runs, instead of a route of their own for each of
## two hundred people. Steps to the nearest goal for every cell one can walk on, filled a little
## per tick while the scene at the gate is on.

const FAR := 1 << 28
const NEXT := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]

var dist := PackedInt32Array()
var done := false

var _c: Campus
var _g: AStarGrid2D
var _todo := PackedInt32Array()
var _at := 0
var _doors: Array[Vector2] = []
var _late: Array[Vector2i] = []        ## goals that count from some steps on: [cell, steps]
var _shut := Rect2()
var _open := {}          ## cells of the two gates that somebody opens the moment people begin to run


func _init(w: World, goals: Array, head: Array) -> void:
	_c = w.campus
	_g = w.nav.walk
	dist.resize(_c.w * _c.h)
	dist.fill(FAR)
	if _c.anchors.has("crash"):          # nobody plans to run through the car that is going to stand there
		var at: Vector2 = _c.anchors.crash
		_shut = Rect2(at.x - 36.0, at.y - 22.0, 72.0, 30.0)
	for id: String in ["main_gate", "gate_s"]:
		for p: Vector2i in w.doors[id]._cells:
			_open[p.y * _c.w + p.x] = true
	for k in goals.size():
		var m := w.nav.near_open(_g, goals[k])
		var i := m.y * _c.w + m.x
		_doors.append(Vector2(m) * 16.0 + Vector2(8, 8))
		if head[k] > 0:
			_late.append(Vector2i(i, head[k]))
			continue
		dist[i] = 0
		_todo.append(i)


func fill(many: int) -> void:
	var gw := _c.w
	var top := gw * _c.h
	while many > 0 and _at < _todo.size():
		many -= 1
		var i := _todo[_at]
		if not _late.is_empty() and dist[i] >= _late[0].y:
			i = _late[0].x
			dist[i] = mini(dist[i], _late.pop_front().y)
			_at -= 1
		_at += 1
		var far := dist[i] + 1
		for k: int in [i + 1, i - 1, i + gw, i - gw]:
			if k < 0 or k >= top or dist[k] <= far or (_g.is_point_solid(Vector2i(k % gw, k / gw)) and not _open.has(k)) or _shut.has_point(Vector2(k % gw * 16 + 8, k / gw * 16 + 8)):
				continue
			dist[k] = far
			_todo.append(k)
	if _at >= _todo.size():
		done = true
		_todo = PackedInt32Array()


func there(at: Vector2) -> bool:
	return _doors.any(func(q: Vector2) -> bool: return q.distance_squared_to(at) < 40.0 * 40.0)


func left(at: Vector2) -> int:
	## Cells still to go, FAR where no way out is known.
	return dist[_c.cell_index(at)]


func ahead(at: Vector2, steps := 3) -> Vector2:
	## A point a few cells down the way out. Diagonals only where both sides are open, so nobody
	## is sent through the corner of a wall.
	var m := _c.cell_of(at)
	var gw := _c.w
	for _i in steps:
		var best := m
		var least := dist[m.y * gw + m.x]
		for d: Vector2i in NEXT:
			var q := m + d
			if q.x < 0 or q.y < 0 or q.x >= gw or q.y >= _c.h:
				continue
			var v := dist[q.y * gw + q.x]
			if v >= least:
				continue
			if d.x != 0 and d.y != 0 and (dist[m.y * gw + q.x] >= FAR or dist[q.y * gw + m.x] >= FAR):
				continue
			best = q
			least = v
		if best == m:
			break
		m = best
	return Vector2(m.x * 16 + 8, m.y * 16 + 8)
