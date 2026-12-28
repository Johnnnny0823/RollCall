class_name StageSet
extends RefCounted
## Everything on the stage that is not a person: furniture, doors, awnings, trees, the
## speaker, cart, tables and loose items, plus the outline around the current target.

const BULB := Color(1.0, 0.86, 0.52)
## Dressing the map file leaves to the picture. None of it stands where anyone can walk.
const EXTRAS := [["fan0", 484, 380], ["poster0", 462, 380], ["poster0", 830, 380], ["fan0", 848, 380]]
## [sprite, x, bottom of the sign, foot of the wall it hangs on]
const SIGNS := [["sign_base", 168, 246, 272], ["sign_clinic", 1144, 246, 272], ["sign_booth", 704, 118, 144], ["sign_coop", 104, 502, 528], ["sign_exit", 736, 131, 143]]
## Where the chair stands that nobody came back to.
const LEFT_BEHIND := Vector2(718, 513)
## The lantern on the classroom floor, between the chairs.
const LANTERN := Vector2(208, 168)
const WIDTHS := {"speaker": 26, "cart": 34, "table": 38, "battery": 17, "kit": 16, "crate": 30, "can": 9, "pram": 24, "ext": 11}
const HEIGHTS := {"speaker": 38.0, "cart": 18.0, "table": 24.0, "crate": 20.0, "pram": 26.0}
## Rows where one board ends and the next begins, so that they can go one at a time.
const BOARDS := {"plank_h": [0, 13, 22, 32], "plank_v": [0, 12, 24, 35, 48]}
const SEARCH_NEAR := 70.0         ## px at which a cupboard starts to look worth opening
const CHUNK := 256.0              ## furniture is switched on and off in squares of this size
const REACH := 130.0              ## how far a drawing may stick out of its square
const FLAT := ["lotus_a", "lotus_b", "blood_a", "blood_b", "blood_c", "drag_mark", "papers_a", "papers_b", "glass_bits", "cushion_a", "cushion_b", "cushion_c", "cushion_d", "yoga_mat"]        ## lies under everybody's feet
const QUAD := Rect2(0, 0, 1408, 800)       ## what stands here has its own small life, see _show_room()


class Piece:
	## A movable thing with its contact patch, reflection and thrown shadows.
	var node: Sprite2D
	var mirror: Sprite2D
	var spot: Sprite2D
	var casts: Array[Sprite2D] = []
	var skin := ""
	var look := ""           ## sprite of a thing that only has one
	var nudge := Vector2.ZERO        ## keeps things dropped on one spot apart, in the picture only
	var load: Sprite2D       ## what lies on the cart
	var hop := 0.0           ## landing bounce, seconds left
	var drawn := []          ## everything the picture was last built from
	var tall := 10.0


class Leaf:
	var door: Door
	var plain := false      ## a shutter without the name of the co-op
	var at := Vector2.ZERO
	var tick := -9           ## when it was last drawn
	var parts: Array[Sprite2D] = []
	var marks: Array[Sprite2D] = []
	var boards: Sprite2D     ## nailed across it, on doors that can be boarded up
	var nailed := ""         ## and which sprite that is
	var wreck: Sprite2D
	var rock := 0.0          ## what is left of it is still swinging, seconds
	var lintel: Sprite2D
	var sign: Sprite2D       ## the room's name plate hangs on the lintel
	var full := ""
	var size := Vector2.ZERO
	var drawn := []
	var cloth := false       ## a curtain: drawn or not, never cracked
	var drop := 0.0          ## the leaf reaches the foot of the wall, a little below where it sorts

	func face() -> String:
		## The leaf itself; what breaks it looks alike on every shutter.
		return "door_roller_h" if plain else full


class Roof:
	var node: Sprite2D
	var area: Rect2
	var base := Vector2.ZERO
	var sway := 0.0
	var clear := 1.0


class State:
	## Furniture that looks different when it stands open or has power.
	var node: Sprite2D
	var mirror: Sprite2D
	var base := ""
	var spot := ""           ## what can be searched there
	var group := ""          ## the lamps it is on the same wire with
	var at := Vector2.ZERO
	var shown := ""


class Hint:
	## A place nobody has looked through yet.
	var node: Sprite2D
	var at := Vector2.ZERO
	var top := 0.0
	var sides: Array[Vector2] = []   ## where somebody could stand to look through it
	var open := false        ## one of those is in plain sight of the player
	var clear := 0.0


class Car:
	var id := ""
	var node: Sprite2D
	var mirror: Sprite2D
	var plain := ""
	var lit := ""            ## the same with its lamps on
	var on := false
	var at := Vector2.ZERO


class Stand:
	## A stall or tent that can burn down.
	var id := ""
	var node: Sprite2D
	var mirror: Sprite2D
	var plain := ""
	var at := Vector2.ZERO
	var burnt := false
	var scorch: Sprite2D
	var near: Array[Sprite2D] = []   ## what hangs on it or leans against it and goes with it
	var roofs: Array[Roof] = []


class Balloon:
	var node: Sprite2D
	var mirror: Sprite2D
	var skin := ""
	var at := Vector2.ZERO
	var gone := false


var art: StageArt
var light: StageLight
var campus: Campus
var speaker_at := Vector2.ZERO
var pieces := {}
var leaves := {}
var mat_prop: ShaderMaterial
var mat_cap: ShaderMaterial
var mat_thing: ShaderMaterial
var mat_mover: ShaderMaterial
var mat_mirror: ShaderMaterial
var mat_shade: ShaderMaterial
var mat_spot: ShaderMaterial
var mat_spot_mover: ShaderMaterial
var mat_led: ShaderMaterial
var mat_led_mover: ShaderMaterial

var _flat: Node2D
var _wet: Node2D
var _stage: Node2D
var _over: Node2D
var _chunks := {}                 ## square -> {layer -> Node2D}
var _in_view: Array[Vector2i] = []
var _states: Array[State] = []
var _roofs: Array[Roof] = []
var _awnings: Array[Roof] = []
var cars := {}                    ## id -> Car
var stands := {}                  ## id -> Stand
var balloons: Array[Balloon] = []
var let_go: Array[Balloon] = []   ## came loose since StageBlaze last looked
var _boxes := {}                  ## extinguisher box -> [sprite, mirror]
var _wreck: Array[Sprite2D] = []  ## the car in the wall, its reflection, its shadow and the marks of its tyres
var _gone := []                   ## hidden for good: went up in flames with a stall
var _late: Array = []             ## what only stands there after it has happened
var _props := {}                  ## id or name -> Sprite2D, for outlines and animation
var _tall := {}                   ## square -> [[sprite, foot]] of props that throw a readable shadow
var _covers := {}                 ## square -> furniture big enough to hide somebody
var _bulbs: Array[Sprite2D] = []
var _fans: Array[Sprite2D] = []
var _posters: Array[Sprite2D] = []
var _seats := {}
var _phones := {}
var _names := {}
var _ticks := {}
var _led: Array[Sprite2D] = []
var _carved: Array[Label] = []
var _hints := {}                  ## search spot -> Hint
var _near_at := Vector2.INF       ## where the picture was when these lists of what is near it were made
var _near_leaves: Array[Leaf] = []
var _near_roofs: Array[Roof] = []
var _near_hints: Array[String] = []
var _hints_at := Vector2.INF
var _prop_casts: Array[Sprite2D] = []
var _cast_key := ""
var lamps := 0                    ## changes whenever thrown shadows have to move
var _edge: Sprite2D
var _board: Sprite2D
var _facing := "d"
var _t := 0.0
var _tick := 0


func _init(a: StageArt, l: StageLight, c: Campus, layers: Dictionary) -> void:
	art = a
	light = l
	campus = c
	_flat = layers.flat
	_wet = layers.wet
	_stage = layers.stage
	_over = layers.over
	var lit := ["light_face", "light_floor", "sun", "sun_color", "sun_dir"]
	mat_prop = light.feed(material("body", {"sun_mode": 0}), lit)
	mat_cap = light.feed(material("cap", {}), ["light_floor", "sun", "sun_color"])
	mat_thing = light.feed(material("body", {"sun_mode": 1}), lit)
	mat_mover = light.feed(material("body_mover", {"sun_mode": 1}), lit)
	mat_mirror = light.feed(material("mirror", {}), ["light_face", "wet", "clock", "film", "pool", "water"])
	mat_shade = material("shade", {})
	mat_spot = material("contact", {})
	mat_spot_mover = material("contact", {"mark": 0.5})
	mat_led = material("led", {})
	mat_led_mover = material("led", {"mark": 0.5})
	_furnish()
	_furnish_quad()
	_doors()
	_base_room()
	_search_spots(layers.glow)
	_fair()
	_stand_alone_names()
	for i in 16:
		_led.append(_dot(_stage, Color.BLACK, mat_led))
	_edge = Sprite2D.new()
	_edge.centered = false
	_edge.region_enabled = true
	_edge.material = material("edge", {})
	_edge.visible = false
	_stage.add_child(_edge)
	_board = Sprite2D.new()
	_board.centered = false
	_board.texture = _frame_texture(178, 28)
	_board.position = Vector2(95, 17)
	_board.visible = false
	_flat.add_child(_board)


static func material(n: String, values: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	for k: String in values:
		m.set_shader_parameter(k, values[k])
	return m


static func _frame_texture(w: int, h: int) -> ImageTexture:
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(Color(1.0, 0.95, 0.72))
	im.fill_rect(Rect2i(1, 1, w - 2, h - 2), Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(im)


var _showers: Array = []      ## [sprite, somebody in it, empty]
var _washing := true


func _put(n: String, at: Vector2, parent: Node, m: Material) -> Sprite2D:
	var s := Sprite2D.new()
	art.dress(s, n)
	s.position = at
	s.material = m
	parent.add_child(s)
	return s


func _reflect(n: String, at: Vector2) -> Sprite2D:
	var s := _put(n, at, _wet, mat_mirror)
	s.scale.y = -1.0
	return s


func _dot(parent: Node, c: Color, m: Material) -> Sprite2D:
	## Two by two texels of plain light.
	var s := Sprite2D.new()
	s.texture = art.white
	s.centered = false
	s.scale = Vector2(2, 2)
	s.modulate = c
	s.material = m
	parent.add_child(s)
	return s


func spot(at: Vector2, w: int, h: int, strength := 0.34) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = art.oval(w, h, strength)
	s.centered = false
	s.offset = Vector2(-w / 2, -h / 2)
	s.position = at
	s.material = mat_spot
	_flat.add_child(s)
	return s


# --------------------------------------------------------------------------
# Fixed parts
# --------------------------------------------------------------------------
func _square(at: Vector2) -> Vector2i:
	return Vector2i((at / CHUNK).floor())


func _part(layer: Node2D, at: Vector2) -> Node2D:
	## The piece of a layer that is switched off while nobody can see this place.
	var key := _square(at)
	if not _chunks.has(key):
		_chunks[key] = {}
	if not _chunks[key].has(layer):
		var n := Node2D.new()
		n.y_sort_enabled = layer.y_sort_enabled
		n.visible = false
		layer.add_child(n)
		_chunks[key][layer] = n
	return _chunks[key][layer]


func _show_chunks(seen: Rect2) -> void:
	var now: Array[Vector2i] = []
	var a := _square(seen.position - Vector2(REACH, REACH))
	var b := _square(seen.end + Vector2(REACH, REACH))
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if _chunks.has(Vector2i(x, y)):
				now.append(Vector2i(x, y))
	if now == _in_view:
		return
	for k in _in_view:
		if not k in now:
			for n: Node2D in _chunks[k].values():
				n.visible = false
	for k in now:
		for n: Node2D in _chunks[k].values():
			n.visible = true
	_in_view = now
	_cast_key = ""


func _furnish() -> void:
	Items.know(campus)
	var spots := {}
	for id: String in Items._far:
		spots[Items.spot_at(id).round()] = id
	for p: Dictionary in campus.data.props:
		var n: String = p.s
		if not art.has(n):
			n += str(int(p.get("v", 0)))
		var at := Vector2(p.x, p.y)
		var key := _square(at)
		var s := _put(n, at, _part(_flat if n in FLAT else _stage, at), mat_prop)
		var size: Vector2 = (art.bit(n).rect as Rect2).size
		var under: Sprite2D
		if p.bw > 0 and p.bw < 90 and n != "clinic_bed":
			under = spot(at + Vector2(0, -2), int(p.bw) + 8, 7, 0.30)
			under.reparent(_part(_flat, at), false)
		var mirror: Sprite2D
		if campus.roof[campus.cell_index(at + Vector2(0, 6))] == 0:
			mirror = _reflect(n, at)
			mirror.reparent(_part(_wet, at), false)
		if n.begins_with("shower_busy"):
			_showers.append([s, n, n.replace("busy", "cub")])
		if p.get("late", false):         # it was not there in the afternoon
			_late.append_array([s, mirror, under].filter(func(q: Sprite2D) -> bool: return q != null))
		var id: String = p.get("id", n)
		if not _props.has(id):
			_props[id] = s
		var found: String = spots.get(at, "")
		if found != "":
			_props["s_" + found] = s      # furniture answers to the name of what can be searched there
		if id.begins_with("car_"):
			var q := Car.new()
			q.id = id
			q.node = s
			q.mirror = mirror
			q.plain = n
			q.lit = n + "_on" if art.has(n + "_on") else (n + "_open" if art.has(n + "_open") else n)
			q.at = at
			cars[id] = q
		elif n == "ext_box":
			_boxes[id] = [s, mirror]
		elif n.begins_with("balloon_"):
			var q := Balloon.new()
			q.node = s
			q.mirror = mirror
			q.skin = n
			q.at = at
			balloons.append(q)
		elif art.has(n + "_open") or art.has(n + "_on"):
			var q := State.new()
			q.node = s
			q.mirror = mirror
			q.base = n
			q.shown = n
			q.at = at
			q.spot = found
			q.group = wire(at)
			_states.append(q)
		if p.bw > 0 and size.x <= 54.0 and (p.tall or n in ["mic_stand", "drum_kit", "amp", "lectern", "bins"]):
			_tall.get_or_add(key, []).append([s, at])
		if size.x >= 14.0 and size.y >= 20.0:
			_covers.get_or_add(key, []).append(s)
		if art.has(p.s + "_top"):
			_roofs.append(_roof(p.s + "_top", at, 1.2 if QUAD.has_point(at) else 0.8))


func _fair() -> void:
	## Everything that will not look the same after the evening of the fair.
	for e: Dictionary in campus.data.get("burn", []):
		var q := Stand.new()
		q.id = e.id
		q.at = Vector2(e.x, e.y)
		q.node = _props.get(e.id)
		if q.node == null:
			continue
		q.plain = e.get("s", "")
		for m: Sprite2D in _part(_wet, q.at).get_children():
			if m.position == q.node.position:
				q.mirror = m
		q.scorch = _put("scorch_a" if int(q.at.x) / 16 % 2 == 0 else "scorch_b", q.at + Vector2(0, -3), _part(_flat, q.at), mat_prop)
		q.scorch.visible = false
		for r in _roofs:
			if absf(r.base.x - q.at.x) < 34.0 and absf(r.base.y - q.at.y) < 30.0:
				q.roofs.append(r)
		for b in balloons:
			if absf(b.at.x - q.at.x) < 38.0 and absf(b.at.y - q.at.y) < 52.0:
				q.near.append(b.node)
				if b.mirror != null:
					q.near.append(b.mirror)
		stands[q.id] = q
	if campus.anchors.has("crash") and art.has("car_crash"):
		var at: Vector2 = campus.anchors.crash
		_wreck = [_put("car_crash", at, _stage, mat_prop), _reflect("car_crash", at), spot(at + Vector2(2, -2), 60, 10, 0.34), _put("skid", at + Vector2(66, -3), _flat, mat_prop)]
		for s in _wreck:
			s.visible = false
	if campus.anchors.has("baby_bed"):
		_props["baby"] = _put("baby_held", campus.anchors.baby_bed, _stage, mat_prop)
		_props["baby_spot"] = spot(campus.anchors.baby_bed + Vector2(0, -1), 18, 6, 0.30)
		_props.baby.visible = false
		_props.baby_spot.visible = false


func _show_fair(w: World, seen: Rect2, first := false) -> void:
	## Cars, burnt stalls, red boxes and the car in the wall. What it was like before only matters for balloons.
	var near := seen.grow(REACH)
	for id: String in cars:
		var q: Car = cars[id]
		if not first and not near.has_point(q.at):
			continue
		var on := StageLight.blinks(w, id)
		if on != q.on or first:
			q.on = on
			art.dress(q.node, q.lit if on else q.plain)
			_shine(q.node, 0.10 if on else 0.0)
			if q.mirror != null:
				art.dress(q.mirror, q.lit if on else q.plain)
	if not _wreck.is_empty():
		var there := w.flags.has("crash")
		if there != _wreck[0].visible:
			for s in _wreck:
				s.visible = there
		if there:
			_wreck[0].position = Vector2(w.flags.crash[0], w.flags.crash[1])
			var on := w.day <= 1 and w.phase in ["siren", "night"]       # the battery lasts for that one night
			var skin := "car_crash_on" if on and fposmod(_t * StageLight.HORN, 1.0) < 0.5 else "car_crash"
			art.dress(_wreck[0], skin)
			art.dress(_wreck[1], skin)
	if _tick % 4 != 0 and not first:
		return
	for id: String in stands:
		var q: Stand = stands[id]
		if (first or near.has_point(q.at)) and (first or w.is_set("burnt_" + id) != q.burnt):
			_burn_down(q, w.is_set("burnt_" + id))
	var open: Dictionary = w.flags.get("ext_open", {})
	for id: String in _boxes:
		if first or near.has_point(_boxes[id][0].position):
			for s: Sprite2D in _boxes[id]:
				if s != null:
					art.dress(s, "ext_box_open" if open.has(id) and art.has("ext_box_open") else "ext_box")
	var after := w.phase == "night" or w.day > 1 or w.phase == "dawn"
	if first:
		let_go.clear()
	var rush: Array[Vector2] = []        # who is running past, in or near the picture
	if w.phase == "siren" and not first:
		for q in w.crowd:
			if q.mode in ["flee", "trip"] and not q.gone and near.has_point(q.pos):
				rush.append(q.pos)
	for q in balloons:
		if first:
			q.gone = after and hash(Vector2i(q.at)) % 6 != 0
		elif not q.gone and near.has_point(q.at):
			if after and hash(Vector2i(q.at)) % 6 != 0:
				q.gone = true
				let_go.append(q)
			elif w.phase == "siren" and _rushed(rush, q.at):
				q.gone = true
				let_go.append(q)
		var show := not q.gone and not q.node in _gone
		if q.node.visible != show:
			q.node.visible = show
			if q.mirror != null:
				q.mirror.visible = show


static func _rushed(who: Array[Vector2], at: Vector2) -> bool:
	## Did somebody running just tear at the string?
	for q in who:
		if absf(q.x - at.x) < 26.0 and absf(q.y - at.y) < 20.0:
			return true
	return false


func _burn_down(q: Stand, on: bool) -> void:
	q.burnt = on
	var n := ("stall_burnt" if q.id.begins_with("stall") else "tent_burnt") if on else q.plain
	if art.has(n):
		art.dress(q.node, n)
		if q.mirror != null:
			art.dress(q.mirror, n)
	q.scorch.visible = on
	for s in q.near:
		if on and not s in _gone:
			_gone.append(s)
		elif not on:
			_gone.erase(s)
		if on:
			s.visible = false
	for r in q.roofs:
		r.node.visible = not on


func wire(at: Vector2) -> String:
	## Which group of lamps shares the wire with this place.
	var i := campus.region_of(at)
	if i > 0:
		return campus.regions[i].id
	if QUAD.has_point(at):
		return "mains"
	for b: Dictionary in campus.data.get("buildings", []):
		if Rect2(b.x * 16, b.y * 16, b.w * 16, b.h * 16).has_point(at):
			return b.id
	return "street"


func _stand_alone_names() -> void:
	## Lettering on walls is part of the painted ground. What is cut into a stone that stands there
	## by itself has to go on top of its sprite.
	for q: Dictionary in campus.data.get("signs", []):
		if q.get("painted", true):
			continue
		var l := Label.new()
		l.text = q.text
		l.add_theme_font_override("font", chalk_font())
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", Color(0.20, 0.17, 0.19))
		var size := l.get_theme_font("font").get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var foot := Vector2(q.x, q.y)
		for p: Dictionary in campus.data.props:          # it sorts with the stone it is on
			if absf(p.x - q.x) < 34.0 and p.y >= q.y - 2.0 and p.y - q.y < 40.0:
				foot.y = maxf(foot.y, p.y)
		var hold := Node2D.new()
		hold.position = foot + Vector2(0, 0.2)
		_part(_stage, foot).add_child(hold)
		l.position = (Vector2(q.x, q.y) - foot - Vector2(size.x * 0.5, size.y * 0.5)).round()
		hold.add_child(l)
		_carved.append(l)


func _furnish_quad() -> void:
	for q: Array in campus.data.awnings:
		var at := Vector2(q[0], q[1])
		var r := _roof("awning_bake" if int(q[2]) else "awning", at, 0.0)
		_roofs.append(r)
		_awnings.append(r)
		for i in 6:
			_bulbs.append(_dot(_over, BULB, mat_led))
			_bulbs.back().position = at + Vector2(-29 + i * 11, -25 + (i % 2))
	for e: Array in EXTRAS:
		var at := Vector2(e[1], e[2])
		var s := _put(e[0], at, _stage, mat_prop)
		spot(at + Vector2(0, -1), 16, 5, 0.30)
		(_fans if (e[0] as String).begins_with("fan") else _posters).append(s)
	for q: Array in SIGNS:
		var s := _put(q[0], Vector2(q[1], q[3] + 0.2), _stage, mat_prop)
		s.offset.y += q[2] - q[3]
		_props[q[0]] = s
	_put("sign_exit", Vector2(360, 750), _over, mat_prop)            # above the side gate
	_props["sign_queue"] = _put("sign_queue", Vector2(656, 383), _over, mat_prop)
	_props["sign_queue"].offset.y -= 14.0


func _roof(n: String, at: Vector2, sway: float) -> Roof:
	var r := Roof.new()
	r.node = _put(n, at, _part(_over, at), mat_prop)
	r.base = at
	r.sway = sway
	r.area = Rect2(at + r.node.offset, r.node.region_rect.size).grow(-5.0)
	return r


func _doors() -> void:
	for def: Dictionary in campus.doors:
		var l := Leaf.new()
		var r := Rect2(def.rect[0], def.rect[1], def.rect[2], def.rect[3])
		var h: bool = def.axis == "h"
		l.full = "door_%s_%s" % [def.kind, "h" if h else "v"]
		if h and int(def.size) == 2:
			l.full += "2"
		l.plain = def.kind == "shutter" and String(def.id).begins_with("k_")
		if def.kind == "curtain":
			_curtain(l, r)
			leaves[def.id] = l
			continue
		l.size = (art.bit(l.full).rect as Rect2).size
		var foot := Vector2(r.get_center().x, r.end.y)
		if h:
			l.drop = (int(def.y) + 3) * 16.0 - r.end.y
		l.at = foot
		var on := _part(_stage, foot)
		for i in 2 if h and def.kind != "shutter" else 1:
			l.parts.append(_put(l.face(), foot, on, mat_prop))
			l.marks.append(_put(l.full + "_crack1", foot, on, mat_prop))
		if l.full in ["door_slide_h", "door_slide_v"]:
			l.nailed = "plank_h" if h else "plank_v"
			l.boards = _put(l.nailed, foot + Vector2(0, 0.15), on, mat_prop)
			l.boards.visible = false
		l.wreck = _put(l.full + "_broken", foot, on, mat_prop)
		l.wreck.visible = false
		l.wreck.offset.y += l.drop
		if h:
			# the wall top carries on above the opening; it sorts with the wall's own foot
			var y := (int(def.y) + 3) * 16.0
			l.lintel = _put("lintel_h%d" % int(def.size), Vector2(foot.x, y), on, mat_cap)
			l.lintel.offset.y -= 32.0
			l.lintel.set_instance_shader_parameter("beside", int(def.size) * 8.0 + 5.0)
			l.sign = _props.get({"base_s": "sign_base", "clinic_s": "sign_clinic", "booth": "sign_booth", "coop_s": "sign_coop", "gate_s": "sign_exit"}.get(def.id, ""))
		leaves[def.id] = l


func _curtain(l: Leaf, r: Rect2) -> void:
	## On a rail between two partitions of the ward. Torn down it is a heap on the floor.
	l.cloth = true
	l.full = "bay_drape"
	l.size = (art.bit(l.full).rect as Rect2).size
	l.at = Vector2(r.get_center().x, r.end.y)
	var on := _part(_stage, l.at)
	l.parts.append(_put(l.full, l.at, on, mat_prop))
	l.wreck = _put("cloth_pile", l.at, on, mat_prop)
	l.wreck.visible = false


func _search_spots(over: Node2D) -> void:
	## The mark floats at the top of the furniture.
	for id: String in Items._far:
		var q := Hint.new()
		q.at = Items.spot_at(id)
		var on: Sprite2D = _props.get("s_" + id)
		q.top = minf(-on.offset.y, 46.0) if on != null else 24.0
		for k in 8:
			var side := q.at + Vector2.from_angle(k * TAU / 8.0) * 26.0
			if campus._clear_static(side, Tune.BODY):
				q.sides.append(side)
		q.node = _put("mark_search", q.at, over, null)
		q.node.visible = false
		_hints[id] = q


func _base_room() -> void:
	var where := {"cooker": "cooker0", "base_lamp": "lamp0", "socket_base": "strip", "bedroll": "bedroll", "clinic_lamp": "lamp0", "socket_clinic": "strip"}
	if campus.anchors.has("stash"):
		_props["stash"] = _put("stash_box", campus.anchors.stash, _stage, mat_prop)
		spot(campus.anchors.stash + Vector2(0, -1), 26, 6, 0.30)
	for k: String in where:
		var at := campus.anchors[k] as Vector2
		var n: String = where[k]
		_props[k] = _put(n, at, _stage, mat_prop)
		spot(at + Vector2(0, -1), 40 if n == "bedroll" else 20, 6, 0.30)
	_props["intercom"] = _put("intercom", Vector2(80, 47), _stage, mat_prop)
	_props["intercom"].offset.y -= 7.0
	var food := (campus.anchors.breakfast as Vector2) + Vector2(0, 2)
	_props["tray"] = _put("bread_tray", food + Vector2(-13, 0), _stage, mat_prop)
	_props["breakfast"] = _put("bread_bag", food + Vector2(11, 1), _stage, mat_prop)
	_props["supplies"] = _put("bread_crate", campus.anchors.coop_supplies, _stage, mat_prop)
	for id: String in ["player", "cen", "you", "man", "yang"]:
		var at := campus.anchors["seat_" + id] as Vector2
		_seats[id] = _put("chair_u", at, _stage, mat_prop)
		spot(at + Vector2(0, -1), 22, 7, 0.30)
		if id != "player":
			_phones[id] = _put("phone0", at, _stage, mat_prop)
	_props["lantern"] = _put("lantern0", LANTERN, _stage, mat_prop)
	spot(LANTERN + Vector2(0, -1), 14, 5, 0.34)
	_props["left_chair"] = _put("chair_u", LEFT_BEHIND, _stage, mat_prop)
	_props["left_phone"] = _put("phone0", LEFT_BEHIND, _stage, mat_prop)
	_props["left_bag"] = _put("bread_bag", LEFT_BEHIND + Vector2(19, 1), _stage, mat_prop)
	_props["left_spot"] = spot(LEFT_BEHIND + Vector2(6, -1), 40, 7, 0.30)
	for k: String in ["socket_clinic", "socket_base"]:
		_props["power_" + k] = _put("battery", campus.anchors[k] + Vector2(-17, 1), _stage, mat_prop)
	var font := chalk_font()
	var i := 0
	for id: String in Story.FRIENDS:
		var l := Label.new()
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", Color(0.80, 0.86, 0.76))
		l.position = Vector2(97 + i * 48, 23)
		_flat.add_child(l)
		_names[id] = l
		var t := Sprite2D.new()
		t.texture = _chalk_tick()
		t.centered = false
		t.position = Vector2(133 + i * 48, 25)
		_flat.add_child(t)
		_ticks[id] = t
		i += 1


static func chalk_font() -> Font:
	var f := (load("res://assets/fonts/Cubic11.ttf") as FontFile).duplicate() as FontFile
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return f


static func _chalk_tick() -> ImageTexture:
	var im := Image.create(11, 10, false, Image.FORMAT_RGBA8)
	for p: Vector2i in [Vector2i(0, 5), Vector2i(1, 6), Vector2i(2, 7), Vector2i(3, 8), Vector2i(4, 7), Vector2i(5, 6), Vector2i(6, 4), Vector2i(7, 3), Vector2i(8, 2), Vector2i(9, 0)]:
		im.set_pixelv(p, Color(0.98, 0.72, 0.62))
		im.set_pixelv(p + Vector2i(0, 1), Color(0.98, 0.72, 0.62, 0.7))
	return ImageTexture.create_from_image(im)


# --------------------------------------------------------------------------
# Every frame
# --------------------------------------------------------------------------
func reset(w: World) -> void:
	for id: String in pieces.keys():
		_drop(id)
	_near_at = Vector2.INF
	_hints_at = Vector2.INF
	for k: String in leaves:
		(leaves[k] as Leaf).door = w.doors[k]
	for id: String in _names:
		_names[id].text = (w.mates[id] as Mate).title if w.mates.has(id) else ""
	for r in _roofs:
		r.clear = 1.0
	for l: Leaf in leaves.values():
		l.drawn = []
		l.rock = 0.0
		l.tick = -9
	for q: Hint in _hints.values():
		q.clear = 0.0
		q.node.visible = false
	_facing = "d"
	_cast_key = ""
	_show_fair(w, Rect2(), true)


func frame(w: World, alpha: float, dt: float, seen: Rect2, here: int) -> void:
	var wash := w.phase == "eve" and Eve.evening(w)
	if wash != _washing:                # nobody stands under the shower for a week
		_washing = wash
		for q: Array in _showers:
			art.dress(q[0], q[1] if wash else q[2])
	_t += dt
	_tick += 1
	_show_chunks(seen)
	_whats_near(seen)
	_prop_shadows(w)
	_show_doors(dt)
	_show_things(w, alpha, dt, seen)
	_show_hints(w, dt)
	_show_roofs(w, dt)
	_show_fair(w, seen)
	if _tick % 4 == 0 or dt <= 0.0:
		_show_states(w, seen)
		if seen.intersects(QUAD):
			_show_room(w)
	_show_led(w)
	if here != 0 or not seen.intersects(QUAD):
		return
	var bright := clampf(light.dusk * light.mains, 0.0, 1.0)
	for i in _bulbs.size():
		_bulbs[i].modulate = Color(0.45, 0.38, 0.34).lerp(BULB, bright * (0.85 + 0.15 * sin(i * 2.4 + _t * 3.0)))
	var blowing := w.mains and light.mains > 0.3
	for i in _fans.size():
		art.dress(_fans[i], "fan%d" % (int(_t * 14.0 + i) % 3 if blowing else 0))
	for i in _posters.size():
		var gust := sin(_t * 1.3 + i * 2.0) + sin(_t * 3.7 + i)
		art.dress(_posters[i], "poster%d" % clampi(int(gust + 1.0), 0, 2))


func _whats_near(seen: Rect2) -> void:
	## The campus has far more doors and tree tops than a picture; only these are looked at every frame.
	if seen.get_center().distance_to(_near_at) < 48.0:
		return
	_near_at = seen.get_center()
	var near := seen.grow(REACH + 48.0)
	_near_leaves.assign(leaves.values().filter(func(l: Leaf) -> bool: return near.has_point(l.at)))
	_near_roofs = _roofs.filter(func(r: Roof) -> bool: return near.has_point(r.base))


func _show_states(w: World, seen: Rect2) -> void:
	## Lockers that were opened stay open; machines and lamp posts show whether they have power.
	var near := seen.grow(REACH)
	for q in _states:
		if not near.has_point(q.at):
			continue
		var n := q.base
		var glow := 0.0
		if q.spot != "" and (w.is_set("searched_" + q.spot) or w.is_set("picked_" + q.spot)) and art.has(n + "_open"):
			n += "_open"
		elif art.has(n + "_on") and light.powered(q.group, w, q.at):
			n += "_on"
			glow = 0.55 if q.group != "street" else 0.8
		if n == q.shown:
			continue
		q.shown = n
		art.dress(q.node, n)
		_shine(q.node, glow)
		if q.mirror != null:
			art.dress(q.mirror, n)
	for l in _carved:
		var c: Color = (light.env.open_air as Color) + (light.env.sun_color as Color)
		l.modulate = Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0))


func _show_doors(dt: float) -> void:
	for l in _near_leaves:
		var away := l.tick < _tick - 1       # nobody has looked at it for a while
		l.tick = _tick
		var d := l.door
		var jolt := Vector2.ZERO
		if l.rock > 0.0:                  # it rocks until it lies
			l.rock = maxf(0.0, l.rock - dt)
			jolt = Vector2(sin(_t * 47.0) * 2.4 * l.rock, -5.0 * l.rock * absf(sin(l.rock * PI * 3.0)))
		elif d._shake > 0.02:
			jolt = Vector2(sin(_t * 71.0), sin(_t * 53.0 + 1.0)) * d._shake * 1.7
		var nailed := ceili(d.plank / Items.BOARD * 8.0) if l.boards != null else 0
		var now := [d.slide, d.hp, d.broken, jolt, nailed]
		if now == l.drawn:
			continue
		if d.broken and not away and not l.drawn.is_empty() and not l.drawn[2]:
			l.rock = 1.0 if d._kind == "gate" else 0.4
		l.drawn = now
		var foot := Vector2(d._rect.get_center().x, d._rect.end.y)
		l.wreck.visible = d.broken
		l.wreck.position = foot + jolt.round()
		if l.cloth:
			l.parts[0].visible = not d.broken
			art.dress(l.parts[0], "bay_drape" if d.slide < 0.5 else "bay_drape_open")
			l.parts[0].position = foot + jolt.round()
			continue
		_show_boards(l, jolt)
		var hurt := d.hp / d._hp_max
		var crack := "" if hurt > 0.5 else ("_crack1" if hurt > 0.2 else "_crack2")
		for i in l.parts.size():
			var s := l.parts[i]
			var m := l.marks[i]
			s.visible = not d.broken
			m.visible = not d.broken and crack != ""
			if d.broken:
				continue
			var part: Rect2
			var at: Vector2
			if l.parts.size() == 2:       # two panels slide apart into the wall
				var half := l.size.x * 0.5
				var show := maxf(3.0, roundf(half * (1.0 - d.slide)))
				part = Rect2(half - show if i == 0 else half, 0, show, l.size.y)
				at = Vector2(-half if i == 0 else half - show, -l.size.y)
			else:                         # one panel rolls up, or slides away north
				var show := maxf(4.0, roundf(l.size.y * (1.0 - d.slide)))
				part = Rect2(0, l.size.y - show, l.size.x, show)
				at = Vector2(-l.size.x * 0.5, -l.size.y)
			at.y += l.drop
			art.crop(s, l.face(), part, (at + jolt).round())
			if m.visible:
				art.crop(m, l.full + crack, part, (at + jolt).round())
			m.position = foot + Vector2(0, 0.1)


func _show_boards(l: Leaf, jolt: Vector2) -> void:
	## The upper ones go first. They hang on the frame, so a door slid aside has none across it.
	if l.boards == null:
		return
	var d := l.door
	l.boards.visible = d.plank > 0.0 and not d.broken and d.slide < 0.4
	if not l.boards.visible:
		return
	var rows: Array = BOARDS[l.nailed]
	var n := rows.size() - 1
	var from: int = rows[n - clampi(ceili(d.plank / Items.BOARD * n), 1, n)]
	var part := Rect2(0, from, l.size.x, l.size.y - from)
	art.crop(l.boards, l.nailed, part, (Vector2(-l.size.x * 0.5, from - l.size.y + l.drop) + jolt).round())


func _show_hints(w: World, dt: float) -> void:
	## Only near by, only what the player could walk up to, and gone once it has been searched.
	var on := Items.open(w)
	var p := w.player
	if p.pos.distance_to(_hints_at) > 16.0:
		_hints_at = p.pos
		_near_hints.assign(_hints.keys().filter(func(id: String) -> bool:
			var q: Hint = _hints[id]
			return q.clear > 0.0 or q.node.visible or p.pos.distance_to(q.at) < SEARCH_NEAR + 20.0))
	var i := 0
	for id in _near_hints:
		var q: Hint = _hints[id]
		i += 1
		var far := p.pos.distance_to(q.at)
		if far > SEARCH_NEAR and q.clear <= 0.0:
			if q.node.visible:
				q.node.visible = false
			continue
		var show := on and far < SEARCH_NEAR and p.hp > 0 and not w.is_set("searched_" + id)
		if show and (_tick + i) % 6 == 0:
			q.open = q.sides.any(func(side: Vector2) -> bool: return w.sees(p.pos, side, false))
		var here: bool = p._focus == "s_" + id
		var goal := 0.0
		if show and q.open:
			goal = 0.95 if here else 0.62 * smoothstep(SEARCH_NEAR, SEARCH_NEAR - 26.0, far)
		q.clear = move_toward(q.clear, goal, dt * 2.6)
		q.node.visible = q.clear > 0.02
		if q.node.visible:
			q.node.position = q.at - Vector2(0, q.top + 1.0 + roundf(0.5 + 0.5 * sin(_t * (5.0 if here else 2.2) + q.at.x)))
			q.node.modulate.a = q.clear


func _show_things(w: World, alpha: float, dt: float, seen: Rect2) -> void:
	for id: String in pieces.keys():
		if not w.things.has(id):
			_drop(id)
	var p := w.player
	var me := p._prev.lerp(p.pos, alpha)
	for id: String in w.things:
		var th: Thing = w.things[id]
		var q: Piece = pieces.get(id)
		if th.at != "" or th._fly_t < 0.0 and not seen.has_point(th.pos):       # in a bag, on a body, or nowhere near
			if q != null:
				_hide(q)
			continue
		if q == null:                    # things in a bag or on a body get no picture here
			q = _piece(th)
			pieces[id] = q
		var held := p.grab == id
		var at := th._prev.lerp(th.pos, alpha)
		at = me.round() + (at - me).round() if held else at.round()
		var lift := 0.0
		if th._fly_t >= 0.0:
			var k := clampf((th._fly_t + alpha * Tune.DT) / th._fly_len, 0.0, 1.0)
			at = th._fly_from.lerp(th._fly_to, k).round()
			lift = 10.0 * (1.0 - k) + sin(k * PI) * (12.0 + 26.0 * th._fly_len)
			q.hop = 0.42
		elif q.hop > 0.0:
			q.hop = maxf(0.0, q.hop - dt)
			lift = absf(sin((0.42 - q.hop) / 0.42 * PI * 2.5)) * 7.0 * (q.hop / 0.42)
		elif th._ring > 0.0:             # the clock shakes the whole can about
			at.x += roundf(sin(_t * 83.0))
			lift = 1.0 if fposmod(_t, 0.14) < 0.07 else 0.0
		else:
			at += q.nudge
		var skin := q.look if q.look != "" else _skin(w, th, held)
		var now := [at, lift, held, skin, _facing, seen.has_point(at), lamps, th.cargo, light.env.film > 0.0]
		if now == q.drawn:
			continue
		q.drawn = now
		q.node.visible = seen.has_point(at)
		_wear(q, skin)
		var foot := at + _rest(th)
		var m := mat_mover if held else mat_thing
		if q.node.material != m:
			q.node.material = m
			q.spot.material = mat_spot_mover if held else mat_spot
		var pivot: Vector2 = art.bit(q.skin).pivot
		q.node.flip_h = th.kind == "speaker" and _facing == "l"
		if q.node.flip_h:
			pivot.x = q.node.region_rect.size.x - pivot.x
		q.node.position = foot
		q.node.offset = -pivot - Vector2(0, roundf(lift))
		# the cart turns about the middle of its deck; its wheels touch down lower in the picture
		var under := 6.0 + 6.0 * absf(sin(th.head)) if th.kind == "cart" else 0.0
		q.spot.visible = q.node.visible
		q.spot.position = foot + Vector2(0, under - 2.0)
		q.mirror.visible = q.node.visible and light.env.film > 0.0
		q.mirror.position = foot + Vector2(0, roundf(under) * 2.0)
		q.mirror.offset = q.node.offset
		q.mirror.flip_h = q.node.flip_h
		if q.load != null:
			var box: Thing = w.things.get(th.cargo)
			q.load.visible = box != null
			if box != null:
				art.dress(q.load, "bread_crate" if box.kind == "crate" else box.kind)
				q.load.offset.y -= 3.0
				q.load.material = m
		throw_shadows(q.casts, q.node, foot, q.tall, th.kind == "speaker")


static func _rest(th: Thing) -> Vector2:
	match th.kind:
		"speaker":
			return Vector2(0, 4)
		"table":
			return Vector2(0, 7 if th.v == 0 else 15)
	return Vector2.ZERO


func _skin(w: World, th: Thing, held: bool) -> String:
	match th.kind:
		"table":
			return "table_h" if th.v == 0 else "table_v"
		"cart":
			return "cart%d" % posmod(roundi(th.head / (TAU / 16.0)), 16)
		"speaker":
			if held:
				var o := w.player.grab_off
				if absf(o.x) > absf(o.y) * 1.2:
					_facing = "r" if o.x > 0.0 else "l"
				elif absf(o.y) > absf(o.x) * 1.2:
					_facing = "u" if o.y < 0.0 else "d"
			elif th.socket != "" or th.playing:
				_facing = "d"
			return "speaker_" + ("r" if _facing == "l" else _facing)
		"crate":
			return "bread_crate"
		"pram":
			return "pram_empty" if th.used else "pram"
	return th.kind


func _piece(th: Thing) -> Piece:
	var q := Piece.new()
	q.node = _put("can", th.pos, _stage, mat_thing)
	q.mirror = _reflect("can", th.pos)
	if art.has("thing_" + th.kind):
		q.look = "thing_" + th.kind
		var k := th.id.hash()
		if th.kind != "ring" and th.id.contains("_n"):       # what a cupboard held is all put down on one spot
			q.nudge = Vector2(k % 7 - 3, (k / 7) % 5 - 2)
	var wide: int = WIDTHS.get(th.kind, int((art.bit(q.look).rect as Rect2).size.x) - 3 if q.look != "" else 9)
	q.spot = spot(th.pos, wide, 9 if HEIGHTS.has(th.kind) else 5, 0.36)
	q.tall = HEIGHTS.get(th.kind, 10.0)
	if th.kind == "cart":
		q.load = _put("battery", Vector2.ZERO, q.node, mat_thing)
	for i in 2:
		q.casts.append(shadow_sprite())
	return q


func _wear(q: Piece, skin: String) -> void:
	if q.skin == skin:
		return
	q.skin = skin
	art.dress(q.node, skin)
	art.dress(q.mirror, skin)


func _hide(q: Piece) -> void:
	if q.drawn.is_empty() and not q.node.visible:
		return
	q.drawn = []
	q.node.visible = false
	q.mirror.visible = false
	q.spot.visible = false
	for c in q.casts:
		c.visible = false


func _drop(id: String) -> void:
	var q: Piece = pieces[id]
	q.node.queue_free()
	q.mirror.queue_free()
	q.spot.queue_free()
	for c in q.casts:
		c.queue_free()
	pieces.erase(id)


# --------------------------------------------------------------------------
# Shadows
# --------------------------------------------------------------------------
func shadow_sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.material = mat_shade
	s.visible = false
	light.shade.add_child(s)
	return s


func throw_shadows(casts: Array[Sprite2D], from: Sprite2D, foot: Vector2, tall: float, skip_speaker := false, strength := 1.0) -> void:
	## Lays flattened copies of a sprite on the floor: away from the sun, or at night away
	## from the speaker and from the lamp in the room.
	casts[0].visible = false
	casts[1].visible = false
	if not from.visible or strength <= 0.02:
		return
	if light.night < 0.5:
		_lay(casts[0], from, Transform2D(Vector2(1, 0), -(light.env.sun_dir as Vector2), foot), Color(1, 0, 0, strength), tall)
	elif light.speaker_power > 0.02 and not skip_speaker:
		_from_lamp(casts[0], from, foot, speaker_at, 236.0, Color(1, 0, 0, strength), tall)
	if light.fire_power > 0.10 and foot.distance_to(light.fire_at) < 210.0:
		_from_lamp(casts[1], from, foot, light.fire_at, 210.0, Color(0, 0, 1, strength), tall)
	elif light.room_power > 0.02:
		_from_lamp(casts[1], from, foot, light.room_at, 230.0, Color(0, 1, 0, strength), tall)


func _from_lamp(s: Sprite2D, from: Sprite2D, foot: Vector2, lamp: Vector2, radius: float, c: Color, tall: float) -> void:
	var d := foot - lamp
	var l := d.length()
	if l > radius or l < 5.0:
		return
	var n := d / l
	var far := clampf(1.05 + l / 54.0, 1.05, 2.9)
	_lay(s, from, Transform2D(Vector2(n.y, -n.x), -n * far, foot), c, tall)


func _lay(s: Sprite2D, from: Sprite2D, form: Transform2D, c: Color, tall: float) -> void:
	s.visible = true
	s.texture = from.texture
	s.region_enabled = from.region_enabled
	if from.region_enabled:
		s.region_rect = from.region_rect
	else:
		s.hframes = from.hframes
		s.vframes = from.vframes
		s.frame = from.frame
	s.flip_h = from.flip_h
	s.offset = from.offset
	s.transform = form
	s.set_instance_shader_parameter("cast", c)
	s.set_instance_shader_parameter("tall", tall)


func _prop_shadows(w: World) -> void:
	## Furniture only moves its lamp shadow when a lamp moves or changes, so this runs rarely.
	speaker_at = w.speaker().pos + Vector2(0, 5)
	var by_speaker := light.night > 0.5 and light.speaker_power > 0.02
	var by_room := light.night > 0.5 and light.room_power > 0.02
	var by_fire := light.fire_power > 0.10
	var key := "%s %s %s %s" % [light.fire_at if by_fire else Vector2.INF, speaker_at.round() if by_speaker else Vector2.INF, light.room_at if by_room else Vector2.INF, light.env.sun_dir if light.night < 0.5 else Vector2.INF]
	if key == _cast_key:
		return
	_cast_key = key
	lamps += 1
	for s in _prop_casts:
		s.visible = false
	var i := 0
	var standing := []
	for c in _in_view:
		standing.append_array(_tall.get(c, []))
	for p: Array in standing:
		for k in 3:
			var at: Vector2 = [speaker_at, light.room_at, light.fire_at][k]
			if not [by_speaker, by_room, by_fire][k] or (p[1] as Vector2).distance_to(at) > 190.0:
				continue
			if i >= _prop_casts.size():
				_prop_casts.append(shadow_sprite())
			_from_lamp(_prop_casts[i], p[0], p[1], at, 230.0, [Color(1, 0, 0, 1), Color(0, 1, 0, 1), Color(0, 0, 1, 1)][k], 40.0)
			i += 1


# --------------------------------------------------------------------------
# Awnings, tree tops, base room, speaker lights
# --------------------------------------------------------------------------
func _show_roofs(w: World, dt: float) -> void:
	var p := w.player.pos
	var me := Rect2(p.x - 9, p.y - 34, 18, 34)
	var party: Array[Rect2] = [me]       # nobody the player is looking after may vanish under a roof
	for m: Mate in w.mates.values():
		if m.mode in ["follow", "lean", "push", "ride", "down"]:
			party.append(Rect2(m.pos.x - 9, m.pos.y - 34, 18, 34))
	for r in _near_roofs:
		var over := false
		for q in party:
			over = over or r.area.intersects(q)
		r.clear = move_toward(r.clear, 0.30 if over else 1.0, dt * 3.4)
		r.node.modulate.a = r.clear
		if r.sway > 0.0:
			r.node.position.x = r.base.x + roundf(sin(_t * 0.8 + r.base.x) * r.sway * (0.5 + w.rain))
	_props.sign_queue.modulate.a = _awnings[2].clear
	for q: Sprite2D in _late:
		q.visible = w.phase != "day"
	for i in _bulbs.size():
		_bulbs[i].visible = _awnings[i / 6].clear > 0.8 and _awnings[i / 6].node.visible
	for k: String in leaves:
		var l: Leaf = leaves[k]
		var top := l.lintel
		if top != null and l.tick == _tick:
			var c := Rect2(top.position + top.offset, top.region_rect.size).grow_individual(4, 0, 4, 0)
			var under := c.intersects(me) and p.y < top.position.y + 2.0 and p.y > top.position.y - 52.0
			top.modulate.a = move_toward(top.modulate.a, 0.35 if under else 1.0, dt * 5.0)
			if l.sign != null:
				l.sign.modulate.a = top.modulate.a


func _show_room(w: World) -> void:
	var dawn := w.phase == "dawn"
	if _props.has("baby"):
		var b: Dictionary = w.flags.get("baby", {})
		_props.baby.visible = b.get("state", "") == "home"
		_props.baby_spot.visible = _props.baby.visible
		if _props.baby.visible:       # breathes while it sleeps, kicks when it does not
			var upset := float(b.get("hush", 1.0)) < 0.3
			_props.baby.position = (campus.anchors.baby_bed as Vector2) + (Vector2(roundf(sin(_t * 13.0)), 0) if upset else Vector2(0, -1 if fposmod(_t, 3.4) < 1.5 else 0))
	if _props.has("stash"):
		art.dress(_props.stash, "stash_box_open" if w.player._focus == "stash" or w.is_set("stash_open") else "stash_box")
	art.dress(_props.base_lamp, "lamp1" if w.is_set("base_lamp") else "lamp0")
	art.dress(_props.clinic_lamp, "lamp1" if w.is_set("clinic_lamp") else "lamp0")
	art.dress(_props.cooker, "cooker1" if w.is_set("cooking") or w.is_set("meal_ready") else "cooker0")
	art.dress(_props.post_b, "power_post_on" if w.mains and light.mains > 0.3 else "power_post")
	for k: String in ["base_lamp", "clinic_lamp"]:
		_shine(_props[k], 0.5 if w.is_set(k) else 0.0)
	var here := StageLight.waiting(w)
	for k: String in ["left_chair", "left_bag", "left_spot"]:
		_props[k].visible = here
	_buzz(_props.left_phone, LEFT_BEHIND, here)
	_props.power_socket_clinic.visible = w.battery_at("clinic") != null
	_props.power_socket_base.visible = w.battery_at("strip") != null
	art.dress(_props.lantern, "lantern1" if light.home > 0.3 else "lantern0")
	_shine(_props.lantern, 0.9 * light.home)
	_shine(_props.vending, 0.32 * light.mains)
	_shine(_props.sign_exit, 0.75 * light.night if dawn else 0.75 * maxf(light.night, 1.0 - light.mains))
	_props.tray.visible = dawn
	_props.breakfast.visible = dawn and not w.is_set("ate")
	_props.supplies.visible = not w.is_set("took_supplies")
	var rolled := w.is_set("rolled")
	for id: String in _seats:
		# before the roll everyone faces the blackboard, so the chair backs are toward us
		var away := dawn and not rolled
		var s: Sprite2D = _seats[id]
		art.dress(s, "chair_d" if away else "chair_u")
		s.position.y = (campus.anchors["seat_" + id] as Vector2).y + (1.0 if away else -1.0)
	for id: String in _phones:
		_buzz(_phones[id], campus.anchors["seat_" + id], dawn and w.mates.has(id) and not campus.in_zone((w.mates[id] as Mate).pos, "base"))
	var i := int(w.flags.get("roll_i", -1))
	var home: Array = w.flags.get("home_ids", [])
	for k in Story.FRIENDS.size():
		var id: String = Story.FRIENDS[k]
		var called := rolled or (w.is_set("rolling") and i >= k)
		_names[id].visible = dawn and w.mates.has(id)
		_names[id].modulate.a = 1.0 if called else 0.7
		_ticks[id].visible = dawn and called and w.mates.has(id) and id in home


func _buzz(s: Sprite2D, chair: Vector2, on: bool) -> void:
	## A phone left on a seat, still ringing.
	s.visible = on
	if on:
		var ringing := fposmod(_t, 2.6) < 1.1
		art.dress(s, "phone1" if ringing else "phone0")
		s.offset.y -= 12.0
		s.position = Vector2(chair.x + (roundf(sin(_t * 90.0)) if ringing else 0.0), chair.y + 1.5)
		_shine(s, 0.55 if ringing else 0.0)


static func _shine(s: Sprite2D, k: float) -> void:
	s.set_instance_shader_parameter("fx", Color(0, 0, 0, k))


func _show_led(w: World) -> void:
	## Two columns on the speaker's front climb with the music.
	var sp := w.speaker()
	var q: Piece = pieces.get(sp.id)
	var on := q != null and q.node.visible and _facing != "u"
	var lit := int(ceil(light.level * 8.0 - 0.02))
	var mine := mat_led_mover if w.player.grab == sp.id else mat_led
	for i in 16:
		var s := _led[i]
		var k := i % 8
		s.visible = on and (lit > 0 or w.mains) and (_facing == "d" or i < 8)
		if not s.visible:
			continue
		s.material = mine
		var c := Color("#8fe28a") if k < 4 else (Color("#fad676") if k < 6 else (Color("#ff8a4a") if k < 7 else Color("#f0504a")))
		s.modulate = c if k < lit else c.darkened(0.80)
		var left := -10 if i < 8 else 8
		if _facing != "d":
			left = 7 if _facing == "r" else -9
		s.position = q.node.position + Vector2(0, 0.2)
		s.offset = Vector2(left, -5 - k * 3) / 2.0


func hides(foot: Vector2) -> bool:
	## Does furniture stand in front of most of somebody whose feet are here?
	var body := Rect2(foot.x - 8, foot.y - 30, 16, 30)
	for c in _in_view:
		for s: Sprite2D in _covers.get(c, []):
			if s.position.y > foot.y and s.position.y < foot.y + 160.0 and _cover(s, body):
				return true
	for q: Piece in pieces.values():
		if q.tall >= 20.0 and q.node.visible and q.node.position.y > foot.y and _cover(q.node, body):
			return true
	return false


static func _cover(s: Sprite2D, body: Rect2) -> bool:
	return Rect2(s.position + s.offset, s.region_rect.size).intersection(body).get_area() > 190.0


# --------------------------------------------------------------------------
# Outline around the current target
# --------------------------------------------------------------------------
func outline(id: String, person: Sprite2D) -> void:
	_edge.visible = false
	_board.visible = false
	if id == "" or id == "self":
		return
	if id == "roll" or id == "board":
		_board.visible = true
		_board.modulate.a = 0.75 + 0.25 * sin(_t * 5.0)
		return
	var from: Sprite2D = person
	if from == null and pieces.has(id):
		from = (pieces[id] as Piece).node
	if from == null and leaves.has(id):
		var l: Leaf = leaves[id]
		if not l.door.broken:
			_trace(art.bit(l.full).tex, art.bit(l.full).rect, Vector2(-l.size.x * 0.5, l.drop - l.size.y), l.parts[0].position, false)
		return
	if from == null and id.begins_with("ext_"):
		from = _props.get(id.substr(4))
	if from == null:
		var other := {"duty": "duty_board", "clinic_plug": "socket_clinic", "strip": "socket_base", "lamp": "base_lamp", "bed": "bedroll", "baby_bed": "baby"}
		from = _seats[id.substr(5)] if id.begins_with("seat_") else _props.get(other.get(id, id))
	if from == null or not from.visible:
		return
	var r := from.region_rect
	if not from.region_enabled:
		var size := Vector2(from.texture.get_width() / float(from.hframes), from.texture.get_height() / float(from.vframes))
		r = Rect2(Vector2(from.frame_coords) * size, size)
	_trace(from.texture, r, from.offset, from.position, from.flip_h)


func _trace(tex: Texture2D, r: Rect2, offset: Vector2, at: Vector2, flip: bool) -> void:
	_edge.visible = true
	_edge.texture = tex
	_edge.region_rect = r.grow(1.0)
	_edge.offset = offset - Vector2.ONE
	_edge.flip_h = flip
	_edge.position = at + Vector2(0, 0.3)
	_edge.modulate.a = 0.78 + 0.22 * sin(_t * 5.0)
	_edge.set_instance_shader_parameter("region", Color(r.position.x, r.position.y, r.size.x, r.size.y))
