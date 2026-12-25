extends Node2D
## A companion who is down can still be saved, if somebody gets there in time. This is the
## one mark that never hides: over them when they are in the picture, at its edge when not.

var _marks := {}


class Mark extends UiBit:
	var name_of := ""
	var left := 0
	var side := 0            ## 0 in the picture, otherwise at the edge
	var turn := 0
	var held := false        ## somebody is with them, the clock stands still
	var span := 60

	func _draw() -> void:
		var pen := UiPen.new(self)
		var x := -span / 2
		var hot := left <= 25
		pen.box(x + 1, -11, span - 2, 22, UiLook.INK)
		pen.box(x, -10, span, 20, UiLook.INK)
		pen.box(x + 1, -10, span - 2, 20, UiLook.RED if hot else UiLook.RED0)
		var z := UiLook.icon_size("ui_down")
		pen.icon("ui_down", x + 5, -z.y / 2)
		pen.text(name_of, x + 10 + z.x, -6, UiLook.PAPER)
		pen.right("+" if held else str(left), x + span - 5, -6, UiLook.YELLOW)
		if side > 0:
			var d := Vector2.from_angle(turn * TAU / 16.0)
			var c: Vector2 = [Vector2.ZERO, Vector2(x - 9, 0), Vector2(x + span + 9, 0), Vector2(0, -20), Vector2(0, 21)][side]
			pen.dart(c.x, c.y, d, UiLook.YELLOW, UiLook.INK, 6.0)


func clear() -> void:
	for m: Mark in _marks.values():
		m.queue_free()
	_marks.clear()


func box_of(list: Array[Rect2]) -> void:
	for m: Mark in _marks.values():
		if m.shown > 0.3:
			list.append(Rect2(m.position - Vector2(m.span / 2.0, 11) * UiLook.u, Vector2(m.span, 22) * UiLook.u))


func frame(w: World, view: Node, dt: float) -> void:
	for q: Mate in w.mates.values():
		var m: Mark = _marks.get(q.id)
		if q.mode != "down" and m == null:
			continue
		if m == null:
			m = Mark.new()
			m.name_of = Words.name_of(q.id)
			m.span = 16 + UiLook.icon_size("ui_down").x + UiLook.width(m.name_of) + UiLook.width("00") + 8
			m.snap(0.0)
			add_child(m)
			_marks[q.id] = m
		m.want = 1.0 if q.mode == "down" else 0.0
		m.fade(dt)
		if q.mode == "down":
			_place(w, view, q, m)


func _place(w: World, view: Node, q: Mate, m: Mark) -> void:
	var u := float(UiLook.u)
	var win := Vector2(UiLook.size)
	var room := Rect2(14, 44, win.x - 28, win.y - 44 - 92)       # clear of the clock, the bag and the subtitles
	var to: Vector2 = view.to_screen(q.pos) / u
	var me: Vector2 = view.to_screen(w.player.pos) / u
	var p := to - Vector2(0, 26)
	var side := 0
	if not Rect2(Vector2.ZERO, win).grow(-8.0).has_point(to):
		var c := me.clamp(room.position, room.end)
		var d := to - c
		var tx := INF if absf(d.x) < 0.01 else ((room.end.x if d.x > 0.0 else room.position.x) - c.x) / d.x
		var ty := INF if absf(d.y) < 0.01 else ((room.end.y if d.y > 0.0 else room.position.y) - c.y) / d.y
		p = c + d * clampf(minf(tx, ty), 0.0, 1.0)
		side = (2 if d.x > 0.0 else 1) if tx < ty else (4 if d.y > 0.0 else 3)
	var half := m.span / 2.0 + (20.0 if side in [1, 2] else 0.0)
	p.x = clampf(p.x, room.position.x + half, room.end.x - half)
	p.y = clampf(p.y, room.position.y + (30.0 if side == 3 else 12.0), room.end.y - (30.0 if side == 4 else 12.0))
	var held := w.player.busy == "revive" and w.player.busy_on == q.id
	var turn := posmod(int(round((to - me).angle() / TAU * 16.0)), 16)
	if m.says("%d %d %d %s" % [int(ceil(q.bleed)), side, turn if side > 0 else 0, held]):
		m.left = int(ceil(q.bleed))
		m.side = side
		m.turn = turn
		m.held = held
	m.put(p.x, p.y)
