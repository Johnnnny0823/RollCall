extends Node2D
## Bottom left: what is in the player's hands, and how they are holding up. Both stay out
## of sight until there is something to say.

var _hands := Hands.new()
var _state := State.new()
var _hp := 3
var _hp_t := 99.0
var _top := 100.0
var _air_t := 99.0


class Hands extends UiBit:
	var items: Array = []        ## {kind, left}

	func _draw() -> void:
		var pen := UiPen.new(self)
		var x := 0
		for q: Dictionary in items:
			var w := 30 if q.kind != "crate" else 44
			pen.tape(x + 5, -4, 13, 6, "cream", x)
			pen.box(x + 1, 0, w - 2, 28, UiLook.INK)
			pen.box(x, 1, w, 26, UiLook.INK)
			pen.box(x + 1, 1, w - 2, 26, UiLook.PAPER2)
			pen.box(x + 1, 1, w - 2, 25, UiLook.PAPER1)
			var art: String = {"battery": "battery", "can": "can", "kit": "kit", "crate": "crate_small"}.get(q.kind, "can")
			if q.kind == "battery":
				pen.icon_mid(art, x + 15, 9)
				pen.middle(str(q.left), x + 15, 16, UiLook.RED if q.left <= 8 else UiLook.INK1)
			else:
				pen.icon_mid(art, x + w / 2, 14)
			pen.tape(x + 6, -3, 12, 5, "cream", x + 3)
			x += w + 4


class State extends UiBit:
	var hp := 3
	var air := 1.0
	var top := 1.0
	var peel := 0.0
	var show_hp := false
	var show_air := false

	func _draw() -> void:
		var pen := UiPen.new(self)
		var x := 0
		if show_hp:
			var z := UiLook.icon_size("ui_bandage")
			for i in 3:      # a lost one leaves only its shape
				pen.icon("ui_bandage", x, 5 - z.y / 2, Color.WHITE if i < hp else Color(0.16, 0.13, 0.2, 0.8))
				x += z.x + 1
			x += 5
		if show_air:
			var w := 72
			pen.box(x, 0, w + 2, 9, UiLook.INK)
			pen.box(x + 1, 1, w, 7, UiLook.INK2)
			var cut := int(round(w * top))
			for i in range(cut, w):         # what tiredness has taken away until a hot meal
				if (i % 4) < 2:
					pen.box(x + 1 + i, 1, 1, 7, UiLook.INK3)
			var n := int(round(w * air))
			pen.box(x + 1, 1, n, 7, UiLook.ORANGE if air > 0.24 else UiLook.RED)
			pen.box(x + 1, 1, n, 2, UiLook.ORANGE1 if air > 0.24 else Color("e56a58"))
			if cut < w:
				pen.box(x + 1 + cut, 0, 1, 9, UiLook.PAPER1)
			for i in range(18, w, 18):
				pen.box(x + 1 + i, 6, 1, 2, UiLook.INK)


func _ready() -> void:
	add_child(_hands)
	add_child(_state)


func clear() -> void:
	_hands.snap(0.0)
	_state.snap(0.0)
	_hp = 3
	_hp_t = 99.0
	_air_t = 99.0
	_top = 100.0


func box_of(list: Array[Rect2]) -> void:
	if _hands.shown > 0.3:
		list.append(Rect2(_hands.position, Vector2(66, 32) * UiLook.u))
	if _state.shown > 0.3:
		list.append(Rect2(_state.position, Vector2(132, 10) * UiLook.u))


func frame(w: World, dt: float) -> void:
	var p := w.player
	var foot := UiLook.size.y - 12
	# hands
	var tag := ""
	for tid: String in p.hands:
		var th: Thing = w.things[tid]
		tag += "%s %d|" % [th.kind, int(ceil(th.charge))]
	_hands.want = 0.0 if tag == "" else 1.0
	if tag != "" and _hands.says(tag):
		_hands.items.clear()
		for tid: String in p.hands:
			var th: Thing = w.things[tid]
			_hands.items.append({"kind": th.kind, "left": int(ceil(th.charge))})
	_hands.fade(dt)
	_hands.put(12, foot - 28)
	# condition
	_hp_t += dt
	_air_t += dt
	if p.hp != _hp:
		_hp = p.hp
		_hp_t = 0.0
	if absf(p.stamina_max - _top) > 6.0:
		_top = p.stamina_max
		_air_t = 0.0
	if p.stamina < p.stamina_max - 1.0:
		_air_t = 0.0
	var hp_on := p.hp < 3 or _hp_t < 2.5
	var air_on := _air_t < 1.6
	_state.want = 0.0
	if hp_on or air_on:
		_state.want = 1.0 if air_on or _hp_t < 5.0 else 0.62      # hurt for a while: still there, only quieter
	if _state.want > 0.0 and _state.says("%d %d %d %s %s" % [p.hp, int(round(p.stamina * 0.72)), int(round(p.stamina_max * 0.72)), hp_on, air_on]):
		_state.hp = p.hp
		_state.air = p.stamina / Tune.STAMINA
		_state.top = p.stamina_max / Tune.STAMINA
		_state.show_hp = hp_on
		_state.show_air = air_on
	_state.fade(dt)
	_state.put(12, foot - 9 - (37 if _hands.shown > 0.02 else 0))
