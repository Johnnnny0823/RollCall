class_name StageMarks
extends RefCounted
## What stays on the floor after somebody was caught or a door gave way: a dark stain, papers, glass,
## a shoe. Few, flat and small. The world keeps a list of them (flags.marks); what it leaves out
## is remembered here for as long as the game runs.

const MOST := 90                  ## the oldest go first
const NEAR := 11.0                ## the same kind closer than this is the same mark
const LOOKS := {"blood": ["blood_a", "blood_b", "blood_c"], "drag": ["drag_mark"], "papers": ["papers_a", "papers_b"], "glass": ["shards_a", "shards_b"], "bag": ["bag_lost", "lost_cane", "lost_sash"], "shoe": ["shoe_lost", "lost_hat"], "powder": ["powder_a", "powder_b"], "one_shoe": ["shoe_lost"], "puddle": ["puddle_a", "puddle_b"], "phone": ["phone_lost"], "hand": ["hand_print"], "window": ["window_open"]}
const STAINS := ["blood", "drag"]

var _art: StageArt
var _campus: Campus
var _layer: Node2D
var _mat: ShaderMaterial
var _own: Array = []              ## [kind, place] seen happening
var _all: Array = []              ## [kind, place, seconds]
var _nodes: Array[Sprite2D] = []
var _known := -1                  ## what the world's list looked like when it was last read
var _first := true                ## nothing has been read yet: these marks are old
var _t := 0.0


func _init(a: StageArt, l: StageLight, c: Campus, layer: Node2D) -> void:
	_art = a
	_campus = c
	_layer = layer
	_mat = l.feed(StageSet.material("decal", {}), ["light_floor", "shade", "sun", "sun_late", "sun_mix", "sun_color", "sun_shadows"])


func reset() -> void:
	_own.clear()
	_all.clear()
	_known = -1
	_first = true


func event(e: Dictionary, _w: World) -> void:
	match e.e:
		"bitten":
			_own.append(["blood", e.pos])
		"door_broken" when e.get("kind", "") != "curtain":
			_own.append(["papers" if e.get("kind", "") in ["metal", "gate", "shutter"] else "glass", (e.pos as Vector2) + Vector2(0, 14)])
		_:
			return
	if _own.size() > MOST:
		_own.pop_front()
	_known = -1


func leave(kind: String, at: Vector2) -> void:
	## Something only the picture cares about.
	_own.append([kind, at])
	if _own.size() > MOST / 2:
		_own.pop_front()
	_known = -1


func frame(w: World, dt: float, seen: Rect2) -> void:
	_t += dt
	var list: Array = w.flags.get("marks", [])
	var now := 0 if list.is_empty() else list.size() * 1000003 + hash(list.back())
	if now != _known:
		_read(list)
		_known = now
	var show := []
	for m: Array in _all:
		if seen.has_point(m[1]):
			show.append(m)
	for i in maxi(show.size(), _nodes.size()):
		if i >= _nodes.size():
			var s := Sprite2D.new()
			s.material = _mat
			_layer.add_child(s)
			_nodes.append(s)
		var n := _nodes[i]
		n.visible = i < show.size()
		if not n.visible:
			continue
		var m: Array = show[i]
		var at: Vector2 = m[1]
		var salt := absi(hash(Vector2i(at)))
		var looks: Array = LOOKS[m[0]]
		_art.dress(n, looks[salt % looks.size()])
		n.position = at.round()
		n.flip_h = salt / 7 % 2 == 1 and m[0] != "window"
		if n.flip_h:
			n.offset.x = -(n.region_rect.size.x + n.offset.x)
		var fresh := clampf((_t - float(m[2])) / 1.4, 0.0, 1.0)
		n.modulate = Color(0.78, 0.74, 0.80, 0.84 * fresh) if m[0] in STAINS else Color(1, 1, 1, fresh)


func _read(list: Array) -> void:
	## Keeps the moment each mark appeared, so that only new ones fade in.
	var since := {}
	for m: Array in _all:
		since["%s %s" % [m[0], m[1]]] = m[2]
	var first := _first
	_first = false
	_all.clear()
	for m: Array in list:
		_add(m[0], Vector2(m[1], m[2]), since, first)
	for m: Array in _own:
		_add(m[0], m[1], since, first)
	while _all.size() > MOST:
		_all.pop_front()


func _add(kind: String, at: Vector2, since: Dictionary, first: bool) -> void:
	if not LOOKS.has(kind):
		return
	at = at.floor()
	for m: Array in _all:
		if m[0] == kind and (m[1] as Vector2).distance_to(at) < NEAR:
			return
	var i := _campus.cell_index(at)
	if kind != "window" and _campus.cells[i] in [Campus.WALL, Campus.FACE, Campus.VOID]:
		return
	_all.append([kind, at, since.get("%s %s" % [kind, at], -9.0 if first else _t + 0.3)])
