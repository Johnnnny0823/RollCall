class_name StageSport
extends RefCounted
## What the sports day needs besides people: chalk lines on the track, the rope, the batons, and the
## place where the player is expected. Reads w.flags.sport, see Sports.

const T := 16.0
const TEAM := [Color("f0b428"), Color("3f78c9"), Color("cf3650")]
const ROPE := 216
const REACH := 620.0

var _nodes: Array[CanvasItem] = []
var _rope: Sprite2D
var _knot: Sprite2D
var _batons: Array[Sprite2D] = []
var _spot: Sprite2D
var _t := 0.0


func _init(l: StageLight, layers: Dictionary) -> void:
	var chalk := l.feed(StageSet.material("decal", {}), ["light_floor", "shade", "sun", "sun_late", "sun_mix", "sun_color", "sun_shadows"])
	for q: Array in [[160.0, 34.2, 5.6], [193.0, 34.2, 5.6], [176.5, 9.2, 6.2]]:
		var s := _sprite(_line(int(float(q[2]) * T)), layers.flat, chalk)
		s.position = Vector2(q[0], q[1]) * T
		_nodes.append(s)
	_spot = _sprite(_frame(76, 76), layers.rings, null)
	_spot.centered = true
	_rope = _sprite(_twist(), layers.stage, null)
	_rope.offset = Vector2(-ROPE / 2.0, -3)
	_knot = _sprite(_solid(3, 7, Color("e0433f")), layers.stage, null)
	_knot.offset = Vector2(-1, -4)
	for k in 3:
		var b := _sprite(_solid(2, 5, TEAM[k].lightened(0.35)), layers.stage, null)
		b.offset = Vector2(-1, -16)
		_batons.append(b)


static func _sprite(tex: Texture2D, under: Node2D, m: Material) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.material = m
	s.visible = false
	under.add_child(s)
	return s


static func _solid(w: int, h: int, c: Color) -> ImageTexture:
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(c)
	return ImageTexture.create_from_image(im)


static func _line(h: int) -> ImageTexture:
	## Chalk: feet have been over it all day.
	var im := Image.create(4, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in 4:
			var worn := (x * 7 + y * 13 + y * y * 3) % 11
			im.set_pixel(x, y, Color(0.97, 0.95, 0.90, 0.0 if worn == 0 else (0.5 if worn < 3 or x in [0, 3] else 0.9)))
	return ImageTexture.create_from_image(im)


static func _twist() -> ImageTexture:
	var im := Image.create(ROPE, 3, false, Image.FORMAT_RGBA8)
	for x in ROPE:
		for y in 3:
			im.set_pixel(x, y, Color("5c4130") if y == 2 else (Color("e6cf9c") if (x + y) % 4 < 2 else Color("b98f5c")))
	return ImageTexture.create_from_image(im)


static func _frame(w: int, h: int) -> ImageTexture:
	## A dashed box, corners first.
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var edge := mini(mini(x, y), mini(w - 1 - x, h - 1 - y))
			if edge < 3 and ((x + y) / 6 % 2 == 0 or (mini(x, w - 1 - x) < 10 and mini(y, h - 1 - y) < 10)):
				im.set_pixel(x, y, Color("fad676"))
	return ImageTexture.create_from_image(im)


func frame(w: World, alpha: float, dt: float, at: Vector2) -> void:
	_t += dt
	var near := w.phase == "day" and at.distance_squared_to(Sports.MID * T) < REACH * REACH * 2.0
	for n in _nodes:
		n.visible = near
	var e: Dictionary = w.flags.get("sport", {})
	var there := near and not e.is_empty()
	var rope: bool = there and e.ev == "tug"
	_rope.visible = rope
	_knot.visible = rope
	if rope:
		var held: bool = float(e.t) > Sports.READY and not e.has("end")
		var x := float(e.get("pull", 0.0))
		_rope.position = ((Sports.TUG + Vector2(x, 0.0)) * T).round() + Vector2(0, 1)
		_rope.offset.y = -13.0 if held else -3.0
		_knot.position = _rope.position + Vector2(0, 0.5)
		_knot.offset.y = _rope.offset.y - 2.0
	for k in 3:
		_batons[k].visible = false
		if not there or e.ev != "relay" or not e.has("teams") or e.teams[k].has("done"):
			continue
		var team: Dictionary = e.teams[k]
		var mine: bool = k == 0 and int(team.leg) == 2 and e.get("join", false) and team.has("run")
		var b: Body = w.player if mine else Sports.who(w, Sports.TEAMS[k][1 if k == 0 and int(team.leg) == 2 and e.get("join", false) else int(team.leg)])
		if b == null:
			continue
		_batons[k].visible = true
		_batons[k].position = b._prev.lerp(b.pos, alpha).round() + Vector2(4.0 * signf(b.face.x) if absf(b.face.x) > 0.3 else 5.0, 1.0)
	var mark := Sports.mark(w) if there else Vector2.INF
	_spot.visible = mark.is_finite()
	if _spot.visible:
		_spot.position = mark.round()
		_spot.modulate.a = 0.8 + 0.2 * sin(_t * 5.0)
