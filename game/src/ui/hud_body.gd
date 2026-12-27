extends Node2D
## Bottom left: how the player is holding up, and what is within reach without opening the
## bag, each with the key that uses it. In the afternoon it stays out of sight until there
## is something to say; after the siren it is always there.

var _hands := Hands.new()
var _state := State.new()
var _need := Need.new()
var _cradle := Cradle.new()
var _beat := 0.0
var _hp := 3
var _hp_t := 99.0
var _top := 100.0
var _air_t := 99.0
var _xp := 0
var _xp_t := 99.0


class Hands extends UiBit:
	var items: Array = []        ## {icon, key, n, bar, tone}

	func _draw() -> void:
		var pen := UiPen.new(self)
		var x := 0
		for q: Dictionary in items:
			pen.box(x + 1, 0, 30, 30, UiLook.INK)
			pen.box(x, 1, 32, 28, UiLook.INK)
			pen.box(x + 1, 1, 30, 28, UiLook.PAPER2)
			pen.box(x + 1, 1, 30, 26, UiLook.PAPER1)
			pen.icon_mid(q.icon, x + 16, 14 if q.bar >= 0.0 else 15)
			if q.n != "":
				pen.rimmed(q.n, x + 29 - UiLook.width(q.n), 17, UiLook.PAPER if q.tone == "" else UiLook.YELLOW, UiLook.INK)
			if q.bar >= 0.0:
				if q.get("gauge", false):
					pen.gauge(x + 3, 24, 26, q.bar)
				else:
					pen.box(x + 3, 24, 26, 4, UiLook.INK1)
					pen.box(x + 4, 25, int(ceil(24.0 * q.bar)), 2, UiLook.MINT if q.bar > 0.5 else (UiLook.YELLOW if q.bar > 0.22 else UiLook.RED))
			if q.key != "":
				var label := UiLook.key(q.key)
				pen.cap(label, x + (32 - UiLook.cap_width(label)) / 2, -13)
			x += 36


class Cradle extends UiBit:
	## The baby in the player's arms: a line that lies flat while it sleeps, and does not when it cries.
	const W := 116
	var mood := "calm"
	var wild := 0.0            ## 0 flat .. 1 as far as the line goes
	var beat := 0

	func _draw() -> void:
		var pen := UiPen.new(self)
		var tone: Color = {"calm": UiLook.MINT, "restless": UiLook.YELLOW, "cry": UiLook.RED}[mood]
		pen.box(1, 0, W - 2, 30, UiLook.INK)
		pen.box(0, 1, W, 28, UiLook.INK)
		pen.box(1, 1, W - 2, 28, Color(UiLook.INK2, 1.0))
		pen.box(1, 1, 30, 28, UiLook.PAPER1)
		pen.icon_mid("item_baby", 16, 15 + (beat % 2 if mood == "cry" else 0))
		pen.text(Words.CRADLE[mood], 37, 4, tone if mood != "cry" else Color("f08a78"))
		var pts := PackedVector2Array()
		for i in 25:
			var high := sin(i * (0.9 if mood == "calm" else 1.7) + beat * 0.8) * (0.8 if i % 2 == 0 else 1.0)
			pts.append(Vector2(37 + i * 3, 22 + high * lerpf(0.6, 5.0, wild)) * pen.u)
		draw_polyline(pts, tone, 1.5 * pen.u)


class State extends UiBit:
	var hp := 3
	var guard := 0
	var air := 1.0
	var top := 1.0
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
			z = UiLook.icon_size("ui_shield")
			for i in guard:
				pen.icon("ui_shield", x + 2, 5 - z.y / 2)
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


class Need extends UiBit:
	## Food and learning. Only there once the classroom has been safe.
	var food := 1.0
	var low := false
	var level := 1
	var k := 0.0
	var points := 0
	var plus := 0

	func _draw() -> void:
		var pen := UiPen.new(self)
		var z := UiLook.icon_size("ui_food")
		pen.icon("ui_food", 0, 5 - z.y / 2)
		var x := z.x + 3
		pen.box(x, 1, 42, 7, UiLook.INK)
		pen.box(x + 1, 2, int(round(40.0 * food)), 5, UiLook.RED if low else UiLook.MINT)
		x += 50
		z = UiLook.icon_size("ui_star")
		pen.icon("ui_star", x, 5 - z.y / 2)
		x += z.x + 2
		x += pen.rimmed(str(level), x, -1, UiLook.YELLOW if points > 0 else UiLook.PAPER, UiLook.INK) + 4
		pen.box(x, 2, 32, 5, UiLook.INK)
		pen.box(x + 1, 3, int(round(30.0 * k)), 3, UiLook.YELLOW)
		x += 36
		if points > 0:
			var label := UiLook.key("bag")
			x += pen.cap(label, x, -3) + 3
			pen.rimmed(Words.BAG.can_learn, x, -1, UiLook.YELLOW, UiLook.INK)
		elif plus > 0:
			pen.rimmed("+%d" % plus, x, -1, UiLook.YELLOW, UiLook.INK)


func _ready() -> void:
	add_child(_hands)
	add_child(_state)
	add_child(_need)
	add_child(_cradle)


func clear() -> void:
	_hands.snap(0.0)
	_state.snap(0.0)
	_need.snap(0.0)
	_cradle.snap(0.0)
	_need.plus = 0
	_hp = 3
	_hp_t = 99.0
	_air_t = 99.0
	_xp_t = 99.0
	_top = 100.0


func gained(n: int) -> void:
	_xp = _xp + n if _xp_t < 1.4 else n
	_xp_t = 0.0


func box_of(list: Array[Rect2]) -> void:
	if _hands.shown > 0.3:
		list.append(Rect2(_hands.position - Vector2(0, 14) * UiLook.u, Vector2(maxi(1, _hands.items.size()) * 36, 46) * UiLook.u))
	if _state.shown > 0.3:
		list.append(Rect2(_state.position, Vector2(150, 10) * UiLook.u))
	if _need.shown > 0.3:
		list.append(Rect2(_need.position, Vector2(160, 10) * UiLook.u))
	if _cradle.shown > 0.3:
		list.append(Rect2(_cradle.position, Vector2(Cradle.W, 30) * UiLook.u))


func corner() -> Vector2i:
	## How far right and how high the two bars reach (design px); subtitles keep clear of them.
	var out := Vector2i(0, UiLook.size.y)
	for bit: UiBit in [_state, _need, _cradle]:
		if bit.want > 0.0 or bit.shown > 0.3:
			var wide := 122 + _state.guard * 11
			if bit == _need:
				wide = 124 + (UiLook.width(Words.BAG.can_learn) + 26 if _need.points > 0 else (24 if _need.plus > 0 else 0))
			out = Vector2i(maxi(out.x, 12 + wide), mini(out.y, int(bit.position.y / UiLook.u) - 5))
	return out


func frame(w: World, dt: float) -> void:
	var p := w.player
	var foot := UiLook.size.y - 12
	_carried(w)
	_hands.fade(dt)
	_hands.put(12, foot - 30)
	var y := foot - 9 - (52 if _hands.shown > 0.02 else 0)
	# hunger and learning
	_xp_t += dt
	_need.want = 1.0 if Items.open(w) and p.hp > 0 else 0.0
	var plus := _xp if _xp_t < 1.6 else 0
	var next := float(Items.next_level(p.level))
	if _need.want > 0.0 and _need.says("%d %d %d %d %d" % [int(p.food * 0.4), p.level, int(30.0 * p.xp / next), p.points, plus]):
		_need.food = p.food / Tune.FOOD
		_need.low = p.food <= Tune.FOOD_LOW
		_need.level = p.level
		_need.k = p.xp / next
		_need.points = p.points
		_need.plus = plus
	_need.fade(dt)
	_need.put(12, y)
	if _need.shown > 0.02:
		y -= 17
	# condition
	_hp_t += dt
	_air_t += dt
	var guard := Items.worn(w, "body")
	var shields := int(ceil(guard.hp)) if guard != null else 0
	if p.hp != _hp:
		_hp = p.hp
		_hp_t = 0.0
	if absf(p.stamina_max - _top) > 6.0:
		_top = p.stamina_max
		_air_t = 0.0
	if p.stamina < p.stamina_max - 1.0:
		_air_t = 0.0
	var danger := w.phase != "day" and p.hp > 0
	var hp_on := danger or p.hp < 3 or _hp_t < 2.5
	var air_on := danger or _air_t < 1.6
	_state.want = 0.0
	if hp_on or air_on:
		_state.want = 1.0 if _air_t < 1.6 or _hp_t < 5.0 or p.hp < 3 else 0.7      # all is well: still there, only quieter
	if _state.want > 0.0 and _state.says("%d %d %d %d %s %s" % [p.hp, shields, int(round(p.stamina * 0.72)), int(round(p.stamina_max * 0.72)), hp_on, air_on]):
		_state.hp = p.hp
		_state.guard = shields
		_state.air = p.stamina / p.air_max()
		_state.top = p.stamina_max / p.air_max()
		_state.show_hp = hp_on
		_state.show_air = air_on
	_state.fade(dt)
	_state.put(12, y)
	if _state.shown > 0.02 or _state.want > 0.0:
		y -= 8
	_lull(w, dt)
	_cradle.put(12, y - 30)


func _lull(w: World, dt: float) -> void:
	var b: Dictionary = w.flags.get("baby", {})
	_cradle.want = 1.0 if w.player.cradle and w.player.hp > 0 and not b.is_empty() else 0.0
	if _cradle.want > 0.0:
		var hush := clampf(float(b.get("hush", 1.0)), 0.0, 1.0)
		_cradle.mood = "cry" if hush < 0.3 else ("restless" if hush < 0.55 else "calm")
		_cradle.wild = snappedf(clampf(1.05 - hush, 0.0, 1.0), 0.1)
		_beat += dt * lerpf(2.0, 11.0, _cradle.wild)
		_cradle.beat = int(_beat)
		_cradle.says("%s %.1f %d" % [_cradle.mood, _cradle.wild, _cradle.beat])
	_cradle.fade(dt)


func _carried(w: World) -> void:
	## Weapon, next throw, dressing, and how full the bag is; the crate and the battery too,
	## because somebody is waiting for them.
	var p := w.player
	var list: Array = []
	var arm := Items.worn(w, "weapon")
	if arm != null and not p.cradle:
		var full: bool = arm.kind == "ext" and arm.charge > 0.0
		list.append({"icon": "item_" + arm.kind, "key": "strike", "n": "", "bar": arm.charge if full else arm.hp / Items.full(arm.kind), "tone": "", "gauge": full})
	var fly := Act.to_throw(w)
	if fly != null and not p.cradle:
		list.append({"icon": "item_" + fly.kind, "key": "throw", "n": str(Clubs.TOSS.reduce(func(a: int, k: String) -> int: return a + Items.have(w, k), 0)), "bar": -1.0, "tone": ""})
	var heal := w.held("bandage")
	if heal == null:
		heal = w.held("kit")
	if heal != null:
		list.append({"icon": "item_" + heal.kind, "key": "heal", "n": str(Items.have(w, "bandage") + Items.have(w, "kit")), "bar": -1.0, "tone": ""})
	var bat := w.held("battery")
	if bat != null:
		list.append({"icon": "item_battery", "key": "", "n": str(int(ceil(bat.charge))), "bar": -1.0, "tone": "charge"})
	if w.held("crate") != null:
		list.append({"icon": "item_crate", "key": "drop", "n": "", "bar": -1.0, "tone": ""})
	if not p.bag.is_empty() or arm != null or w.phase != "day":
		list.append({"icon": "item_pack", "key": "bag", "n": "%d/%d" % [Items.used(w), Items.slots(w)], "bar": -1.0, "tone": "charge" if Items.used(w) >= Items.slots(w) else ""})
	_hands.want = 0.0 if list.is_empty() or p.hp <= 0 else 1.0
	if not list.is_empty() and _hands.says(str(list)):
		_hands.items = list
