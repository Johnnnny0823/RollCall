extends UiPage
## The whole campus on one folded sheet: where one is, where home is, what the present goal is
## about, who was last seen where, what has been searched and which doors would not open.
## It only knows what the player knows. Enter or the wheel looks closer, and 1 to 3 turn to a storey.

const SHOW := Rect2i(12, 34, 424, 254)      ## the window onto the plan, relative to base
const SIDE := 448
const WIDE := 160
const PAN := 300.0            ## design px a second
const ROADS := ["north_road", "south_road", "avenue", "east_road_n", "east_road_s"]
const FRONT := ["city_w", "city_e", "yard", "lane_w", "lane_e", "stadium", "lib_square", "pool_front"]      ## grounds whose middle lies in something else
const HAND := {"stadium": 15, "avenue": 15, "old": 13, "pond": 12, "main_gate": 11}

var w: World
var who := ""

var _level := 1
var _page := 0                ## 0 the campus, 1 the dormitories, 2 the new campus behind them
var _near := false
var _eye := Vector2.ZERO      ## middle of the window when close, in tiles
var _to := Vector2.ZERO
var _kept := "place:old"      ## the place the notes on the right are about
var _grip := Vector2.INF      ## where the mouse took hold of the sheet
var _moved := 0.0
var _me := Vector2.ZERO
var _my_level := 1
var _my_place := ""
var _tag := Rect2()          ## where the words beside the ring stand
var _goal := {}               ## {r, level}
var _goal_parts: Array = []
var _marks: Array = []        ## [icon, tile position, level]
var _notes := {}              ## place id -> what is written about it
var _people: Array = []       ## [id, text, sure, tile position, level]
var _names: Array = []        ## room names for looking closely: [text lines, middle, level, room in tiles]


func _init() -> void:
	extent = Vector2i(616, 322)
	ring = false


func open() -> void:
	_read()
	_level = _my_level
	var start := _my_place
	_page = UiMapArt.page_of(_me.x)          # where one stands; an arrow at the edge says where the goal is
	if not _goal.is_empty() and UiMapArt.page_of((_goal.r as Rect2).get_center().x) == _page:
		start = UiFacts.place_of(w, (_goal.r as Rect2).get_center() * 16.0)
	super()
	focus("place:" + start)
	_kept = focused()


# --------------------------------------------------------------------------
# What there is to know
# --------------------------------------------------------------------------
func _read() -> void:
	## Everything on the sheet stands still while it is open, so it is looked up once.
	var c := w.campus
	_me = c.under(w.player.pos) / 16.0
	_my_level = UiFacts.level_of(w, w.player.pos)
	_my_place = UiFacts.place_of(w, w.player.pos)
	_goal = UiFacts.on_plan(w, UiFacts.goal_zone(w))
	var g := Story.goal(w)
	_goal_parts = UiLook.parts(Lines.GOAL.get(g, ""), Story.slots_left(w) if g == "tasks" else 0) if g != "" else []
	_marks.clear()
	_notes.clear()
	for q: Dictionary in c.data.places:
		_notes[q.id] = {"rooms": {}, "all": 0, "done": 0, "shut": []}
	var spots_ := Items.spots(w)
	for id: String in spots_:
		var p: Vector2 = spots_[id].pos
		var n: Dictionary = _notes[UiFacts.place_of(w, p)]
		n.all += 1
		if w.is_set("searched_" + id):
			n.done += 1
			_marks.append(["map_tick", c.under(p) / 16.0, UiFacts.level_of(w, p)])
	for id: String in UiFacts.shut_doors(w):
		var d: Door = w.doors[id]
		_marks.append(["map_lock", c.under(d._mid) / 16.0, UiFacts.level_of(w, d._mid)])
		_notes[UiFacts.place_of(w, d._mid)].shut.append(d._name)
	_people.clear()
	for id: String in Story.friends(w):
		var m: Mate = w.mates[id]
		var info := UiFacts.where(w, id)
		var p := m.pos if info.sure and m.pos.distance_to(w.player.pos) < 330.0 else Vector2.INF
		var at := {"r": Rect2(c.under(p) / 16.0, Vector2.ZERO), "level": UiFacts.level_of(w, p)} if p.is_finite() else UiFacts.on_plan(w, m.last_place)
		if at.is_empty():
			at = UiFacts.on_plan(w, "base")
		var near := p.is_finite() and p.distance_to(w.player.pos) < 90.0
		var where: String = Words.MAP["with"] if near else "%s %s" % [Lines.clock(m.last_clock), c.zone_name(m.last_place)]
		if not near and w.home(id):
			where = Words.BOOK.home
		_people.append([id, where, info.sure, (at.r as Rect2).get_center(), at.level])
	_rooms()


func _rooms() -> void:
	_names.clear()
	var done := {}
	for z: Dictionary in w.campus.zones:
		var id: String = z.id
		if done.has(id) or id.ends_with("_yard") or id in FRONT:
			continue
		done[id] = true
		var at := UiFacts.on_plan(w, id)
		var r: Rect2 = at.r if not id in ROADS else _road(r_of(z))
		var place := UiFacts.place_of(w, r.get_center() * 16.0)
		var name := String(z.name)
		for q: Dictionary in w.campus.data.places:
			if q.id == place:
				name = name.trim_prefix(q.name)
		name = name.trim_prefix(Words.MAP_SHORT.get(place, "")).trim_prefix("圖書館").strip_edges()
		if not id in ROADS and id != "pond":
			var rooms: Dictionary = _notes[place].rooms
			if not rooms.has(at.level):
				rooms[at.level] = []
			if name != "":
				rooms[at.level].append(name.trim_prefix("地下室") if at.level == 0 else name)
		if name == "":               # a place that is all one room
			name = z.name
			for q: Dictionary in w.campus.data.places:
				if q.id == place:
					r = Rect2(q.x, q.y, q.w, q.h) if place != "bell_way" else Rect2(z.x, 104, z.w, 14)       # a bridge crosses its upper half
		var room := r.size.x * UiMapArt.NEAR - 6.0
		var lines := PackedStringArray([name])
		if UiLook.hand_width(name, 12) > room and r.size.y * UiMapArt.NEAR > 32.0:
			lines = UiLook.block(name, int(maxf(room, 26.0)), 12)
		_names.append([lines, r.get_center(), at.level, r])


static func gathered(rooms: Array) -> Array:
	## 301 寢室, 302 寢室 ... in one word, so that a storey of a dormitory fits on the slip; what is not a bedroom follows.
	var beds := PackedStringArray()
	var out := []
	for s: String in rooms:
		if s.ends_with(" 寢室") and s.left(3).is_valid_int():
			beds.append(s.left(3))
		elif s != "":
			out.append(s)
	if beds.is_empty():
		return rooms
	beds.sort()
	out.push_front("%s–%s 寢室" % [beds[0], beds[-1]] if beds.size() > 1 else beds[0] + " 寢室")
	return out


static func r_of(z: Dictionary) -> Rect2i:
	return Rect2i(z.x, z.y, z.w, z.h)


func _road(zone: Rect2i) -> Rect2:
	## A road's zone takes in the lawns beside it; its name belongs on the asphalt, so this looks
	## for the longest stretch of it.
	var c := w.campus
	var best := Rect2()
	var y := zone.position.y
	while y < zone.end.y:
		var row: String = c.floor_ch[y]
		var x := zone.position.x
		while x < zone.end.x:
			var n := 0
			while x + n < zone.end.x and row[x + n] == "a":
				n += 1
			if n > best.size.x:
				var h := 1
				while y + h < zone.end.y and (c.floor_ch[y + h] as String).substr(x, n) == row.substr(x, n):
					h += 1
				best = Rect2(x, y, n, h)
			x += n + 1
		y += 1
	return best if best.has_area() else Rect2(zone)


# --------------------------------------------------------------------------
# Moving over the sheet
# --------------------------------------------------------------------------
func layout() -> void:
	if not _near:
		var list: Array = (w.campus.data.places as Array).duplicate()
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.w * a.h > b.w * b.h)
		for q: Dictionary in list:
			var r := Rect2i(int(q.x) * 2 - _from(), int(q.y) * 2, int(q.w) * 2, int(q.h) * 2).intersection(Rect2i(Vector2i.ZERO, SHOW.size))
			if r.size.x >= int(q.w) and r.size.x > 14:         # more than half of it is on this page
				spot("place:" + q.id, SHOW.position.x + r.position.x, SHOW.position.y + r.position.y, r.size.x, r.size.y, "place")
		if _page > 0:
			spot("page:w", SHOW.position.x + 4, SHOW.end.y - 21, _tab(Words.MAP.west[_page - 1]), 17, "page", {"to": _page - 1})
		if _page < 2:
			var wide := _tab(Words.MAP.east[_page + 1])
			spot("page:e", SHOW.end.x - 4 - wide, SHOW.end.y - 21, wide, 17, "page", {"to": _page + 1})
	for i in 4:
		spot("floor:%d" % i, SIDE + i * 40, 12, 37, 19, "floor", {"level": i})


static func _tab(s: String) -> int:
	return UiLook.width(s) + 14


func press(s: Dictionary) -> void:
	if s.kind == "floor":
		turn(s.level)
	elif s.kind == "place":
		_kept = s.id
		var r: Rect2i = s.r
		closer(Vector2(r.get_center() - base - SHOW.position + Vector2i(_from(), 0)) / 2.0)
	elif s.kind == "page":
		_page = s.to
		_kept = ["place:old", "place:dorm", "place:sci"][_page]
		if not _goal.is_empty() and UiMapArt.page_of((_goal.r as Rect2).get_center().x) == _page:          # what one turned the page for
			_kept = "place:" + UiFacts.place_of(w, (_goal.r as Rect2).get_center() * 16.0)
		_refit()
		focus(s.id if not find(s.id).is_empty() else ("page:w" if _page == 2 else "page:e"))


func turn(level: int) -> void:
	_level = clampi(level, 0, UiMapArt.LEVELS)


func _from() -> int:
	## Design pixels by which the whole plan is shifted on this page.
	return UiMapArt.page_from(w.campus, _page) * UiMapArt.FAR


func closer(at: Vector2) -> void:
	_near = true
	_to = _hold(at)
	_eye = _to
	_refit()


func away() -> void:
	if _near:
		_kept = "place:" + UiFacts.place_of(w, _eye * 16.0)
		_page = UiMapArt.page_of(_eye.x)
	_near = false
	_refit()
	focus(_kept)


func _hold(at: Vector2) -> Vector2:
	var half := Vector2(SHOW.size) / UiMapArt.NEAR * 0.5
	return at.clamp(half, Vector2(UiMapArt.size(w.campus)) - half)


func moved() -> void:
	super()
	if focused().begins_with("place:"):
		_kept = focused()


func tick(dt: float) -> void:
	if not _near or not live:
		return
	var way := Vector2.ZERO
	for q: Array in [["move_left", KEY_LEFT, Vector2.LEFT], ["move_right", KEY_RIGHT, Vector2.RIGHT], ["move_up", KEY_UP, Vector2.UP], ["move_down", KEY_DOWN, Vector2.DOWN]]:
		if Input.is_physical_key_pressed(q[1]) or (InputMap.has_action(q[0]) and Input.is_action_pressed(q[0])):
			way += q[2]
	if way != Vector2.ZERO and t > 0.1:
		_to = _hold(_to + way.normalized() * PAN * dt / UiMapArt.NEAR)
	_eye = _eye.lerp(_to, 1.0 - exp(-22.0 * dt)) if _grip == Vector2.INF else _to
	if _eye.distance_squared_to(_to) < 0.002:
		_eye = _to


func _tile(p: Vector2) -> Vector2:
	## From the window's design pixels to a place on the plan.
	var q := p - Vector2(base + SHOW.position)
	return _eye + (q - Vector2(SHOW.size) * 0.5) / UiMapArt.NEAR if _near else (q + Vector2(_from(), 0)) / UiMapArt.FAR


func handle(event: InputEvent) -> bool:
	var over := Rect2(Vector2(base + SHOW.position), Vector2(SHOW.size))
	if event is InputEventMouseMotion:
		var p := (event as InputEventMouseMotion).position / UiLook.u
		if _grip != Vector2.INF:
			_moved += p.distance_to(_grip)
			_to = _hold(_to - (p - _grip) / UiMapArt.NEAR)
			_grip = p
			return true
		return super(event)
	if event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		var p := b.position / UiLook.u
		if b.button_index == MOUSE_BUTTON_LEFT and _near:
			if b.pressed and over.has_point(p):
				_grip = p
				_moved = 0.0
				return true
			if not b.pressed and _grip != Vector2.INF:
				_grip = Vector2.INF
				if _moved < 3.0:       # a click, not a drag
					away()
				return true
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			if not _near:
				closer(_tile(p) if over.has_point(p) else _me)
			return true
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			away()
			return true
		return super(event)
	if event is InputEventKey and event.is_pressed():
		var k := event as InputEventKey
		var c := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		if not k.echo and c >= KEY_0 and c <= KEY_0 + UiMapArt.LEVELS:
			turn(c - KEY_0)
			return true
		if _near and _way(k) != Vector2i.ZERO:
			return true                # tick() moves the sheet for as long as the key is down
		if _near and _accepts(k):
			if not k.echo:
				away()
			return true
	return super(event)


func back() -> bool:
	if _near:
		away()
		return true
	return false


# --------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------
static func _sheet_art(wide: int, high: int) -> UiCanvas:
	## A printed sheet that has been folded into somebody's pocket many times.
	var c := UiArt.page(wide, high, 71, false)
	var m := SHOW
	c.rect(m.position.x - 2, m.position.y - 2, m.size.x + 4, m.size.y + 4, UiLook.INK3)
	c.rect(m.position.x - 1, m.position.y - 1, m.size.x + 2, m.size.y + 2, Color("efe6d0"))
	c.flecks(m.position.x, m.position.y, m.size.x, m.size.y, [Color("e9dfc6"), Color("f4ecd9")], 420, 3)
	for x: int in [wide / 4, wide / 2, wide * 3 / 4]:
		for y in range(3, high - 4):
			c.dot(x, y, c.at(x, y).darkened(0.05))
			c.dot(x + 1, y, c.at(x + 1, y).lightened(0.35))
	for x in range(3, wide - 4):
		c.dot(x, high / 2, c.at(x, high / 2).darkened(0.05))
		c.dot(x, high / 2 + 1, c.at(x, high / 2 + 1).lightened(0.35))
	return c


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen)
	var x := base.x
	var y := base.y
	pen.box(x + 5, y + 8, extent.x, extent.y, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("mapsheet", func() -> Texture2D: return _sheet_art(616, 322).tex()), x, y)
	pen.tape(x + 270, y - 6, 70, 14, "cream", 5)
	pen.hand(Words.MAP.title, x + 14, y + 7, UiLook.INK1, 20)
	pen.hand(Words.fill(Words.MAP.you, _whereabouts()), x + 108, y + 13, UiLook.ORANGE, 14)
	pen.right(Lines.clock(w.clock), x + SHOW.end.x, y + 16, UiLook.INK3)
	_plan(pen, x + SHOW.position.x, y + SHOW.position.y)
	_aim(pen, x + 12, y + 296)
	_side(pen, x + SIDE, y + 12)
	var keys: Array = [["=← ↑ ↓ →", Words.MAP.move if _near else Words.MAP.pick], ["use", Words.MAP.far if _near else Words.MAP.near], ["=0-3", Words.MAP.level], ["map", Words.MAP.close]]
	foot(pen, keys)


func _whereabouts() -> String:
	## In words. The threshold of a house belongs to the ground before it, and some ground has no name of its own.
	var id := w.campus.zone_id(w.player.pos)
	var place := ""
	for q: Dictionary in w.campus.data.places:
		if q.id == _my_place:
			place = q.name
	if id == "campus":
		return Words.fill(Words.MAP.beside, place)
	return place if id.ends_with("_yard") and w.campus.indoor(w.player.pos) else w.campus.zone_name(id)


func _plan(pen: UiPen, x: int, y: int) -> void:
	var k := UiMapArt.NEAR if _near else UiMapArt.FAR
	var from := Vector2(_from(), 0)
	if _near:
		from = (_eye * k - Vector2(SHOW.size) * 0.5).round()
	var o := Vector2(x, y) - from
	var u := float(pen.u)
	draw_texture_rect_region(UiMapArt.sheet(_level, k), Rect2(Vector2(x, y) * u, Vector2(SHOW.size) * u), Rect2(from, SHOW.size))
	if _near:
		_close_names(pen, o, k)
	else:
		_far_names(pen, o)
		for s in spots:
			if s.kind == "page":
				var r: Rect2i = s.r
				pen.tape(r.position.x, r.position.y, r.size.x, r.size.y, "yellow" if is_on(s.id) else "cream", 6)
				pen.middle((Words.MAP.west if s.id == "page:w" else Words.MAP.east)[s.to], r.get_center().x, r.position.y + 3, UiLook.INK1)
	for m: Array in _marks:
		var p: Vector2 = o + m[1] * k
		if m[2] == _level and _inside(p, 6.0):
			pen.icon_mid(m[0], p.x, p.y)
	if _level == 1 and w.flags.get("way", []) is Array:
		_quiet(o, k, float(pen.u))
	_tag = Rect2()
	if not _goal.is_empty():
		_ring(pen, o, k)
	var home: Vector2 = o + (UiFacts.on_plan(w, "base").r as Rect2).get_center() * k
	if _near:
		home.y -= 24
	if _inside(home, 9.0):
		pen.icon_mid("map_home", home.x, home.y - (0 if _near else 5))
	_faces(pen, o, k)
	_bed(pen, o, k)
	_pin(pen, o + _me * k)
	if not _near:
		for s in spots:
			if s.id == _kept:
				frame_focus(pen, s, UiLook.BLUE1)


func _bed(pen: UiPen, o: Vector2, k: int) -> void:
	## Where to put down what is in both arms.
	if not w.player.cradle or not w.campus.anchors.has("baby_bed"):
		return
	var at := w.anchor("baby_bed")
	var p := (o + w.campus.under(at) / 16.0 * k).round()
	if UiFacts.level_of(w, at) != _level or not _inside(p, 8.0):
		return
	var wide := UiLook.width(Words.MAP.bed) + 26
	var win := Rect2(Vector2(base + SHOW.position), Vector2(SHOW.size))
	var x := clampf(p.x - 12, win.position.x + 3, win.end.x - wide - 3)
	var up := 14
	for y: int in ([14, 30, -34] if _near else [-34, 14, 30, 46, 62, 78]):       # the first place that covers nobody's sticker
		var r := Rect2(x - 1, p.y + y - 1, wide + 2, 18)
		if not win.encloses(r) or _people.any(func(q: Array) -> bool: return r.intersects(Rect2(o + q[3] * k + Vector2(-9, 0 if not _near else 5), Vector2(28, 18)))):
			continue
		up = y
		break
	pen.box(p.x - 1, minf(p.y, p.y + up + 15), 2, absf(up) - (15 if up < 0 else 0), UiLook.INK)
	pen.box(x - 1, p.y + up - 1, wide + 2, 18, UiLook.INK)
	pen.box(x, p.y + up, wide, 16, UiLook.YELLOW)
	pen.icon("map_bed", x + 4, p.y + up + 4)
	pen.text(Words.MAP.bed, x + 19, p.y + up + 2, UiLook.INK1)


func _inside(p: Vector2, room: float) -> bool:
	return Rect2(Vector2(base + SHOW.position), Vector2(SHOW.size)).grow(-room).has_point(p)


func _far_names(pen: UiPen, o: Vector2) -> void:
	for q: Dictionary in w.campus.data.places:
		var name: String = Words.MAP_SHORT.get(q.id, q.name)
		var mid := o + Vector2(q.x + q.w * 0.5, q.y + q.h * 0.5) * 2.0
		if q.id == "old":                # its rooms are small and well known, so it is named at the edge
			mid = o + Vector2(q.x + q.w * 0.5, 40.5) * 2.0
		elif q.id == "bell_way":         # its middle lies between two rows of houses
			mid = o + Vector2(q.x + q.w * 0.5, 111.0) * 2.0
		if not _inside(mid, 16.0 if q.id != "main_gate" else 4.0) and not (q.id == "main_gate" and _page == 0):
			continue
		if q.id in ["avenue", "stadium", "pond", "main_gate", "old"]:
			var px: int = HAND[q.id]
			if q.id == "main_gate":
				mid.x = o.x + 13
			elif q.id == "pond":
				mid.y -= 1
			_name(pen, name, mid, px, UiLook.INK1)
			continue
		var wide := UiLook.width(name) + 10
		var dim := _level != 1 and not _tall(q.id)
		pen.box(mid.x - wide / 2 + 1, mid.y - 7, wide, 16, Color(UiLook.INK, 0.25))
		pen.box(mid.x - wide / 2, mid.y - 8, wide, 16, UiLook.PAPER if not dim else UiLook.PAPER1)
		pen.edge(mid.x - wide / 2, mid.y - 8, wide, 16, UiLook.INK2 if not dim else UiLook.INK4)
		pen.middle(name, mid.x, mid.y - 6, UiLook.INK1 if not dim else UiLook.INK4)


func _tall(id: String) -> bool:
	return id == "sci" and _level == 2 or w.campus.regions.any(func(q: Dictionary) -> bool: return q.building == id and int(q.level) == _level)      # its second storey is one with the house across the bridge


func _close_names(pen: UiPen, o: Vector2, k: int) -> void:
	var win := Rect2(Vector2(base + SHOW.position), Vector2(SHOW.size))
	for q: Array in _names:
		var r: Rect2 = q[3]
		if q[2] != _level and not (q[2] == 1 and not _covered(r)):
			continue
		var seen := Rect2(o + r.position * k, r.size * k).intersection(win.grow(-4.0))
		if not seen.has_area():
			continue
		var lines: PackedStringArray = q[0]
		var wide := 0
		for s in lines:
			wide = maxi(wide, UiLook.hand_width(s, 12))
		if seen.size.x < wide + 4 or seen.size.y < lines.size() * 14 - 2:
			continue                      # half a name is worse than none
		var mid := seen.get_center().round()
		var top := mid.y - lines.size() * 7
		for s in lines:
			var half := UiLook.hand_width(s, 12) / 2.0
			pen.box(mid.x - half - 2, top, half * 2 + 4, 14, Color(UiLook.PAPER, 0.72))
			pen.hand_middle(s, mid.x, top + 1, UiLook.INK1, 12)
			top += 14


func _covered(r: Rect2) -> bool:
	## Whether an upper storey lies over this part of the ground on the present sheet.
	if _level == 1:
		return false
	for q: Dictionary in w.campus.regions:
		if int(q.level) == _level and Rect2(q.over[0], q.over[1], q.w, q.h).has_point(r.get_center()):
			return true
	return false


func _name(pen: UiPen, s: String, mid: Vector2, px: int, ink: Color) -> void:
	var half := UiLook.hand_width(s, px) / 2.0
	pen.box(mid.x - half - 3, mid.y - px * 0.5 - 1, half * 2 + 6, px + 2, Color(UiLook.PAPER, 0.6))
	pen.hand_middle(s, mid.x, mid.y - px * 0.5, ink, px)


func _quiet(o: Vector2, k: int, u: float) -> void:
	## What the go player has pencilled in: short strokes along the way that keeps furthest from them.
	var win := Rect2(Vector2(base + SHOW.position), Vector2(SHOW.size)).grow(-2.0)
	var pts: Array = w.flags.get("way", [])
	for i in mini(pts.size() - 1, int(t * 60.0)):
		var a := o + Vector2(pts[i][0], pts[i][1]) * k
		var b := o + Vector2(pts[i + 1][0], pts[i + 1][1]) * k
		b = a.lerp(b, 0.62)
		if win.has_point(a) and win.has_point(b):
			draw_line(a * u, b * u, Color(UiLook.PAPER, 0.85), 3.4 * u)
			draw_line(a * u, b * u, UiLook.BLUE, 1.7 * u)


func _ring(pen: UiPen, o: Vector2, k: int) -> void:
	## Drawn twice round with a red pencil, never quite the same way.
	var r: Rect2 = _goal.r
	var u := float(pen.u)
	var mid := o + r.get_center() * k
	var half := Vector2(clampf(r.size.x * k * 0.5 + 5.0, 13.0, 90.0), clampf(r.size.y * k * 0.5 + 4.0, 10.0, 60.0))
	var win := Rect2(Vector2(base + SHOW.position), Vector2(SHOW.size))
	if not win.grow(-4.0).intersects(Rect2(mid - half, half * 2.0)):
		var q := mid.clamp(win.position + Vector2(11, 30), win.end - Vector2(11, 30))
		pen.dart(q.x, q.y, mid - win.get_center(), UiLook.RED, UiLook.PAPER, 8.0 + absf(sin(t * 3.4)) * 1.5)
		return
	var pts := PackedVector2Array()
	var far := TAU * 1.7 * clampf(t * 2.6 - 0.2, 0.0, 1.0)
	var a := 0.0
	while a < far:
		var p := mid + Vector2(cos(a - 2.2), sin(a - 2.2)) * half * (1.0 + 0.05 * sin(a * 2.3) + a * 0.012)
		pts.append(p.clamp(win.position + Vector2(2, 2), win.end - Vector2(2, 2)) * u)
		a += 0.2
	if pts.size() > 1:
		draw_polyline(pts, Color(UiLook.PAPER, 0.8), 3.4 * u)
		draw_polyline(pts, UiLook.RED, 1.6 * u)
	if int(_goal.level) != _level and t > 0.4:
		var s: String = Words.MAP.down if int(_goal.level) == 0 else Words.fill(Words.MAP.up, _goal.level)
		var wide := UiLook.width(s) + 8
		var at := Vector2(clampf(mid.x - wide / 2.0, win.position.x + 2, win.end.x - wide - 2), minf(mid.y + half.y + 3.0, win.end.y - 16))
		pen.box(at.x, at.y, wide, 14, UiLook.RED)
		pen.text(s, at.x + 4, at.y + 1, UiLook.PAPER)
		_tag = Rect2(at, Vector2(wide, 14))


func _faces(pen: UiPen, o: Vector2, k: int) -> void:
	var used: Array[Vector3] = []        # z: how far the next one has to keep away
	for q: Array in _people:
		if q[1] == Words.MAP["with"]:
			continue
		var p: Vector2 = (o + q[3] * k).round() + Vector2(0, 9 if not _near else 14)
		for z in used:
			if absf(p.x - z.x) < z.z and absf(p.y - z.y) < 14.0:
				p.x = z.x + z.z
		if _tag.intersects(Rect2(p - Vector2(7, 7), Vector2(16, 14))):       # not on the words beside the ring
			p.y = _tag.end.y + 8.0 if _inside(Vector2(p.x, _tag.end.y + 8.0), 7.0) else _tag.position.y - 8.0
		used.append(Vector3(p.x, p.y, 16.0 if q[2] else 26.0))
		if not _inside(p, 7.0):
			continue
		_chip(pen, q[0], p, q[2])


func _chip(pen: UiPen, id: String, p: Vector2, sure: bool) -> void:
	## Somebody's sticker: first letter of the name in their colour.
	var tone: Array = UiLook.TAPES[UiLook.tone_of(id)]
	pen.box(p.x - 6, p.y - 7, 14, 14, UiLook.INK)
	pen.box(p.x - 7, p.y - 6, 16, 12, UiLook.INK)
	pen.box(p.x - 6, p.y - 6, 14, 12, tone[0])
	pen.box(p.x - 6, p.y - 6, 14, 1, tone[1])
	pen.text(Words.name_of(id).right(1), p.x - 5, p.y - 5, tone[3])
	if not sure:
		pen.rimmed("？", p.x + 7, p.y - 9, UiLook.RED, UiLook.PAPER)


func _pin(pen: UiPen, p: Vector2) -> void:
	var win := Rect2(Vector2(base + SHOW.position), Vector2(SHOW.size))
	var here := win.grow(-5.0).has_point(p)
	if not here:                          # past the edge of what is shown: an arrow says which way
		var c := win.get_center()
		var q := p.clamp(win.position + Vector2(11, 11), win.end - Vector2(11, 11))
		pen.dart(q.x, q.y, p - c, UiLook.ORANGE, UiLook.INK, 7.0)
		return
	var up := absf(sin(t * 3.4)) * 3.0
	var same := _level == _my_level
	pen.box(p.x - 2, p.y - 1, 5, 2, Color(UiLook.INK, 0.45))
	pen.arrow(p.x + 0.5, p.y - 6 - up, Vector2.DOWN, UiLook.ORANGE if same else UiLook.PAPER2, UiLook.INK, 6.0)
	pen.box(p.x - 1, p.y - 16 - up, 3, 6, UiLook.INK)


func _aim(pen: UiPen, x: int, y: int) -> void:
	if _goal_parts.is_empty():
		return
	var wide := UiLook.width(Words.MAP.goal) + UiLook.parts_width(_goal_parts) + 30
	pen.tape(x, y, mini(wide, SHOW.size.x), 19, "yellow", 5)
	pen.c.draw_arc(Vector2(x + 13, y + 9.5) * pen.u, 5.0 * pen.u, 0.0, TAU, 18, UiLook.RED, 1.6 * pen.u)
	pen.text(Words.MAP.goal, x + 23, y + 4, UiLook.RED0)
	pen.rich(_goal_parts, x + 23 + UiLook.width(Words.MAP.goal), y + 4, UiLook.INK1)


func _side(pen: UiPen, x: int, y: int) -> void:
	for s in spots:
		if s.kind == "floor":
			var r: Rect2i = s.r
			var on: bool = s.level == _level
			pen.tape(r.position.x, r.position.y - (1 if on else 0), r.size.x, r.size.y, "yellow" if on else "cream", 3 + s.level, 1.0 if on else 0.75)
			pen.middle(Words.MAP.cellar if s.level == 0 else Words.fill(Words.MAP.floor, s.level), r.get_center().x, r.position.y + (3 if on else 4), UiLook.INK1 if on else UiLook.INK3)
			if s.level == _my_level:
				pen.box(r.end.x - 8, r.position.y + 4, 3, 3, UiLook.ORANGE)
			if is_on(s.id):
				frame_focus(pen, s, UiLook.RED)
	# the place under the cursor
	var id := _kept.trim_prefix("place:") if not _near else UiFacts.place_of(w, _eye * 16.0)
	var top := y + 27
	var title: String = Words.MAP_SHORT.get(id, "")
	for q: Dictionary in w.campus.data.places:
		if q.id == id and (title == "" or UiLook.hand_width(q.name, 18) < 110):
			title = q.name
	pen.hand(title, x, top, UiLook.INK1, 18)
	top += 22
	pen.box(x, top, WIDE - 4, 1, UiLook.INK4)
	top += 5
	var n: Dictionary = _notes.get(id, {})
	if not n.is_empty():
		var rooms: Array = n.rooms.get(_level, [])
		if _level != 1 and rooms.is_empty():
			pen.hand(Words.MAP.no_cellar if _level == 0 else Words.fill(Words.MAP.single, _level), x, top, UiLook.INK4, 13)
			top += 16
		elif not rooms.is_empty():
			for s in UiLook.roll(gathered(rooms), WIDE - 4, 12).slice(0, 7 if int(n.all) == 0 and n.shut.is_empty() else 5):
				pen.hand(s, x, top, UiLook.INK2, 12)
				top += 15
		elif Words.MAP_WHAT.get(id, "") != "":
			for s in UiLook.wrap(Words.MAP_WHAT[id], WIDE - 4, 12):
				pen.hand(s, x, top, UiLook.INK2, 12)
				top += 15
		if int(n.all) > 0:
			pen.icon("map_tick", x, top + 4)
			pen.hand(Words.fill(Words.MAP.searched, n.done, n.all), x + 14, top + 1, UiLook.BLUE, 13)
			top += 17
		if not n.shut.is_empty():
			pen.icon("map_lock", x + 1, top + 3)
			for s in UiLook.wrap(Words.fill(Words.MAP.shut, "、".join(n.shut)), WIDE - 20, 12).slice(0, 2):
				pen.hand(s, x + 14, top + 1, UiLook.RED0, 12)
				top += 15
	# everybody else
	top = y + (196 if _people.size() < 4 else 179)
	pen.hand(Words.MAP.people, x, top, UiLook.INK3, 13)
	pen.box(x + UiLook.hand_width(Words.MAP.people, 13) + 5, top + 8, WIDE - 9 - UiLook.hand_width(Words.MAP.people, 13), 1, UiLook.PAPER3)
	top += 18
	for q: Array in _people:
		_chip(pen, q[0], Vector2(x + 7, top + 7), true)
		pen.hand(_short(q[1], WIDE - 24, 13), x + 21, top + 1, UiLook.BLUE if q[2] else UiLook.RED0, 13)
		top += 17
	# what the signs mean
	top += 4
	var col := 0
	for q: Array in [["ring", ""], ["tick", "map_tick"], ["lock", "map_lock"], ["stairs", "map_stairs"]]:
		var lx := x + (col % 2) * 82
		if q[1] == "":
			pen.c.draw_arc(Vector2(lx + 6, top + 6.5) * pen.u, 4.0 * pen.u, 0.0, TAU, 16, UiLook.RED, 1.3 * pen.u)
		else:
			pen.icon_mid(q[1], lx + 6, top + 6)
		pen.hand(Words.MAP[q[0]], lx + 14, top + 1, UiLook.INK3, 11)
		col += 1
		if col % 2 == 0:
			top += 14


static func _short(s: String, room: int, px: int) -> String:
	if UiLook.hand_width(s, px) <= room:
		return s
	while s.length() > 1 and UiLook.hand_width(s + "…", px) > room:
		s = s.left(-1)
	return s + "…"
