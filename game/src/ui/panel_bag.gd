extends UiPage
## The bag, tipped out on a desk: who is carrying it, what is inside, and a card about
## whatever is under the cursor. Making things and learning them join in once the classroom
## has been safe for the first time; until then the sheet is short and only about the bag.

const CELL := 36
const ACROSS := 6
const SLOTS := ["weapon", "body", "back"]
const BOX := ["cloth", "tape", "wood", "scrap", "plate"]     ## what the box at home takes
const EMPTY := {"weapon": "ui_fist", "body": "ui_shield", "back": "item_pack"}

var w: World
var who := ""
var _said := ""              ## what the sheet showed last, to notice changes
var _no := ""                ## why the last press did nothing
var _no_t := 0.0
var _home := false           ## the box is within reach


func open() -> void:
	extent = Vector2i(592, 318 if Items.open(w) else 214)
	super()
	for s in spots:
		if String(s.id).begins_with("item:"):
			focus(s.id)
			break


func layout() -> void:
	var tall := Items.open(w)
	_home = tall and w.campus.in_zone(w.player.pos, "base")
	var top := 160 if tall else 82
	var step := 43 if tall else 39
	for i in SLOTS.size():
		var th := Items.worn(w, SLOTS[i])
		spot("unwear:" + SLOTS[i], 22, top + i * step, 34, 34, "gear", {"on": th != null or (tall and SLOTS[i] == "body"), "bare": th == null, "kind_of": th.kind if th != null else "", "slot": SLOTS[i]})
	var n := 0
	for tid: String in w.player.bag:
		var th: Thing = w.things[tid]
		var more := {"kind_of": th.kind, "thing": tid}
		if th.kind == "crate":       # in both arms, not in the bag
			spot("item:" + tid, 374, 17, 30, 24, "item", more)
			continue
		spot("item:" + tid, 184 + (n % ACROSS) * CELL, 42 + (n / ACROSS) * CELL, 34, 34, "item", more)
		n += 1
	if not tall:
		return
	var y := 158
	if _home:
		var box := Items.stashed(w)
		for i in BOX.size():
			if int(box.get(BOX[i], 0)) > 0:
				spot("unstash:" + BOX[i], 218 + i * 27, 123, 26, 28, "box", {"kind_of": BOX[i], "n": int(box[BOX[i]])})
		spot("stash:all", 356, 128, 48, 18, "stow", {"some": _loose() > 0})
		y = 175
	var row := mini(18, (extent.y - 14 - y) / Items.RECIPES.size())
	for i in Items.RECIPES.size():
		var id: String = Items.RECIPES[i].id
		spot("make:" + id, 180, y + i * row, 224, row - 1, "make", {"make": id})
	for i in Items.SKILLS.size():
		var id: String = Items.SKILLS[i]
		spot("learn:" + id, 426, 212 + i * 23, 146, 21, "learn", {"learn": id})


func _loose() -> int:
	## Pieces of material in the bag that the box would take.
	var n := 0
	for tid: String in w.player.bag:
		var th: Thing = w.things[tid]
		n += th.n if th.kind in BOX else 0
	return n


func tick(dt: float) -> void:
	_no_t -= dt
	var p := w.player
	var now := "%s %s %d %d %s" % [p.bag, p.gear, p.points, p.level, p.skill]
	for tid: String in p.bag:
		now += " %d" % (w.things[tid] as Thing).n
	now += str(Items.stashed(w)) if _home else ""
	if now != _said:
		if _said != "":
			_refit()
		_said = now


func moved() -> void:
	super()
	_no_t = 0.0


# --------------------------------------------------------------------------
# Choosing
# --------------------------------------------------------------------------
func press(s: Dictionary) -> void:
	var p := w.player
	match s.kind:
		"gear":
			if s.bare:                 # nothing to take off, but one can be made
				focus("make:" + ("pad" if Items.why_not(w, "sleeve") != "" else "sleeve"))
				moved()
			else:
				chosen.emit(s.id)
		"box":
			chosen.emit(s.id)
		"stow":
			if s.some:
				chosen.emit(s.id)
			else:
				_no = Words.STASH.nothing
				_no_t = 1.8
		"item":
			var kind: String = s.kind_of
			if Items.WEAR.has(kind):
				chosen.emit("wear:" + s.thing)
			elif kind in ["kit", "bandage"] and p.hp >= Tune.HP_MAX:
				_refuse("well")
			elif Items.FOOD.has(kind) or kind in ["kit", "bandage"]:
				chosen.emit("use:" + s.thing)
		"make":
			var why := Items.why_not(w, s.make)
			if why != "":
				_refuse(why)
			else:
				chosen.emit(s.id)
		"learn":
			if int(p.skill[s.learn]) >= Items.SKILL_MAX:
				_refuse("mastered")
			elif p.points <= 0:
				_refuse("no_points")
			else:
				chosen.emit(s.id)


func _refuse(why: String) -> void:
	_no = Lines.WHY.get(why, "")
	_no_t = 1.8


func handle(event: InputEvent) -> bool:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() and event.is_action("drop"):
		if at < spots.size() and spots[at].kind == "item":
			chosen.emit("drop:" + String(spots[at].thing))
		return true
	return super(event)


# --------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------
func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen)
	var x := base.x
	var y := base.y
	var tall := Items.open(w)
	pen.box(x + 5, y + 8, extent.x, extent.y, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("bag_desk%d" % extent.y, func() -> Texture2D: return UiArt.desk(extent.x, extent.y, 9).tex()), x, y)
	_me(pen, x + 12, y + 12, tall)
	_bag(pen, x + 174, y + 12)
	if tall:
		if _home:
			_box(pen, x + 174, y + 120)
		_making(pen, x + 174, y + (156 if _home else 135))
		_learning(pen, x + 420, y + 188)
	else:
		pen.tex(UiLook.made("bag_note", func() -> Texture2D: return UiArt.slip(236, 58, UiLook.PAPER, 23).tex()), x + 174, y + 136)
		pen.hand_lines(UiLook.block((Words.BAG.eve_day if int(Eve.state(w).step) == Eve.MORNING else Words.BAG.eve) if w.phase == "eve" else (Words.BAG.day if w.phase == "day" else Words.BAG.first), 210, 15), x + 188, y + 147, UiLook.BLUE, 15, 20)
	_card(pen, x + 420, y + 12, 170 if tall else 182)
	if at < spots.size() and spots[at].on:
		frame_focus(pen, spots[at])
	foot(pen, ([["use", _verb()]] if _verb() != "" else []) + ([["drop", Words.BAG.drop]] if at < spots.size() and spots[at].kind == "item" else []) + [["bag", Words.BAG.close]])


func _verb() -> String:
	if at >= spots.size() or not spots[at].on:
		return ""
	var s := spots[at]
	match s.kind:
		"gear": return Words.BAG.unwear if not s.bare else Words.STASH.make_body
		"box": return Words.STASH.out
		"stow": return Words.STASH.all_verb
		"make": return Words.BAG.make
		"learn": return Words.BAG.learn
	var kind: String = s.kind_of
	if Items.WEAR.has(kind):
		return Words.BAG.wear if kind != "pack" else Words.BAG.shoulder
	return Words.BAG.eat if Items.FOOD.has(kind) else (Words.BAG.dress if kind in ["kit", "bandage"] else "")


func _me(pen: UiPen, x: int, y: int, tall: bool) -> void:
	var p := w.player
	var high := 294 if tall else 190
	pen.tex(UiLook.made("bag_me%d" % high, func() -> Texture2D: return UiArt.slip(152, high, UiLook.PAPER, 31).tex()), x, y)
	(preload("res://src/ui/panel_book.gd") as GDScript).call("photo", pen, "player", "calm" if p.hp > 1 else "tense", x + 10, y + 12)
	pen.hand(Words.name_of("player"), x + 72, y + 8, UiLook.INK1, 18)
	for i in Tune.HP_MAX:
		pen.icon("ui_bandage", x + 72 + i * (UiLook.icon_size("ui_bandage").x + 1), y + 31, Color.WHITE if i < p.hp else Color(0.16, 0.13, 0.2, 0.28))
	var guard := Items.worn(w, "body")
	var shields := int(ceil(guard.hp)) if guard != null else 0
	if shields > 0:
		for i in shields:
			pen.icon("ui_shield", x + 72 + i * 17, y + 47)
	else:
		pen.text(Words.BAG.no_guard, x + 72, y + 50, UiLook.INK4)
	if tall:
		var need := Items.next_level(p.level)
		_bar(pen, x + 12, y + 74, Words.BAG.air, p.stamina_max / p.air_max(), UiLook.ORANGE, Words.BAG.tired if p.stamina_max < p.air_max() * 0.85 else "")
		_bar(pen, x + 12, y + 94, Words.BAG.food, p.food / Tune.FOOD, UiLook.GREEN if p.food > Tune.FOOD_LOW else UiLook.RED, Words.BAG.hungry if p.food <= Tune.FOOD_LOW else "")
		_bar(pen, x + 12, y + 114, Words.fill(Words.BAG.level, p.level), p.xp / float(need), UiLook.BLUE1, "%d/%d" % [p.xp, need])
	for i in SLOTS.size():
		var s := spots[i]
		var r: Rect2i = s.r
		_cell(pen, r, s.kind_of, s.on and not s.bare)
		var tx := r.end.x + 8
		pen.text(Words.BAG[s.slot], tx, r.position.y + 2, UiLook.INK4)
		if s.bare:
			pen.icon_mid(EMPTY[s.slot], r.position.x + 17, r.position.y + 17, Color(1, 1, 1, 0.22))
			pen.text(Words.BAG["no_" + String(s.slot)], tx, r.position.y + 17, UiLook.INK4)
			if s.on:
				pen.tape(tx + 31, r.position.y - 1, UiLook.width(Words.STASH.make_body) + 12, 15, "yellow", 4)
				pen.text(Words.STASH.make_body, tx + 37, r.position.y + 1, UiLook.INK1)
			continue
		var th := Items.worn(w, s.slot)
		pen.text(Words.item(th.kind)[0], tx, r.position.y + 17, UiLook.INK1)
		if s.slot == "weapon":
			_wear(pen, tx, r.position.y + 31, 84, th)


func _bar(pen: UiPen, x: int, y: int, label: String, k: float, col: Color, note: String) -> void:
	pen.text(label, x, y, UiLook.INK1)
	pen.right(note, x + 128, y, UiLook.INK4 if not note in [Words.BAG.hungry] else UiLook.RED)
	pen.box(x, y + 13, 128, 4, UiLook.INK1)
	pen.box(x + 1, y + 14, int(126 * clampf(k, 0.0, 1.0)), 2, col)


static func _wear(pen: UiPen, x: int, y: int, wide: int, th: Thing) -> void:
	## How much a weapon still has in it: powder for as long as there is some, then what the metal will take.
	var k := clampf(th.charge if th.kind == "ext" and th.charge > 0.0 else th.hp / Items.full(th.kind), 0.0, 1.0)
	if th.kind == "ext" and th.charge > 0.0:
		pen.gauge(x, y, wide, k)
		return
	pen.box(x, y, wide, 4, UiLook.INK1)
	pen.box(x + 1, y + 1, int((wide - 2) * clampf(k, 0.0, 1.0)), 2, UiLook.MINT if k > 0.5 else (UiLook.YELLOW if k > 0.22 else UiLook.RED))


func _cell(pen: UiPen, r: Rect2i, kind: String, on: bool) -> void:
	pen.box(r.position.x + 1, r.position.y, r.size.x - 2, r.size.y, UiLook.INK)
	pen.box(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2, UiLook.INK)
	pen.box(r.position.x + 1, r.position.y + 1, r.size.x - 2, r.size.y - 2, UiLook.PAPER2 if on else UiLook.PAPER1)
	if on:
		pen.box(r.position.x + 1, r.position.y + 1, r.size.x - 2, r.size.y - 4, UiLook.PAPER)
	if kind != "":
		pen.icon_mid("item_" + kind, r.position.x + r.size.x / 2, r.position.y + r.size.y / 2)


func _bag(pen: UiPen, x: int, y: int) -> void:
	var high := 105 if _home else 114          # the box needs some of the room below
	pen.tex(UiLook.made("bag_cloth%d" % high, _cloth.bind(high)), x, y)
	var most := Items.slots(w)
	pen.text(Words.BAG.title, x + 12, y + 9, UiLook.PAPER)
	pen.text("%d/%d" % [Items.used(w), most], x + 18 + UiLook.width(Words.BAG.title), y + 9, UiLook.YELLOW if Items.used(w) >= most else UiLook.CHALK1)
	for i in Items.BAG + Items.PACK:
		var cx := x + 10 + (i % ACROSS) * CELL
		var cy := y + 30 + (i / ACROSS) * CELL
		if i < most:
			pen.box(cx, cy, 34, 34, Color(UiLook.INK, 0.5))
			pen.edge(cx, cy, 34, 34, Color(UiLook.INK, 0.85))
		else:          # room a hiking pack would give
			for k in range(0, 34, 6):
				for q: Array in [[k, 0, 3, 1], [k, 33, 3, 1], [0, k, 1, 3], [33, k, 1, 3]]:
					pen.box(cx + q[0], cy + q[1], q[2], q[3], Color(UiLook.CHALK1, 0.28))
	for s in spots:
		if s.kind != "item":
			continue
		var th: Thing = w.things.get(s.thing)
		if th == null:
			continue
		var r: Rect2i = s.r
		if th.kind == "crate":
			pen.icon_mid("item_crate", r.position.x + 15, r.position.y + 12)
			continue
		_cell(pen, r, th.kind, true)
		if th.n > 1:
			pen.rimmed(str(th.n), r.end.x - 4 - UiLook.width(str(th.n)), r.end.y - 14, UiLook.PAPER, UiLook.INK)
		elif th.kind == "battery":
			pen.rimmed(str(int(ceil(th.charge))), r.end.x - 4 - UiLook.width(str(int(ceil(th.charge)))), r.end.y - 14, UiLook.YELLOW, UiLook.INK)
		elif Items.WEAPON.has(th.kind):
			_wear(pen, r.position.x + 3, r.end.y - 6, 28, th)


static func _cloth(high: int) -> Texture2D:
	## Navy canvas with a line of stitching, the flap folded back.
	var c := UiCanvas.new(236, high, 17)
	c.round_rect(0, 0, 236, high, UiLook.INK, 3)
	c.round_rect(1, 1, 234, high - 2, UiLook.BLUE, 3)
	c.flecks(3, 3, 230, high - 6, [Color("354b74"), Color("2b3d60")], 520, 2)
	c.rect(3, 1, 230, 1, UiLook.BLUE1)
	c.rect(3, 25, 230, 1, Color("22314f"))
	c.rect(3, 26, 230, 1, UiLook.BLUE1)
	for i in range(6, 228, 6):
		c.rect(i, 4, 3, 1, Color("8aa2c2"))
		c.rect(i, high - 5, 3, 1, Color("8aa2c2"))
	for i in range(8, high - 8, 6):
		c.rect(4, i, 1, 3, Color("8aa2c2"))
		c.rect(231, i, 1, 3, Color("8aa2c2"))
	return c.tex()


func _box(pen: UiPen, x: int, y: int) -> void:
	## The tool box by the wall, lid open: what is in it counts for making things.
	pen.tex(UiLook.made("bag_box", _tray), x, y)
	pen.text(Words.STASH.title, x + 9, y + 12, UiLook.PAPER)
	var any := false
	for s in spots:
		if s.kind == "stow":
			var r: Rect2i = s.r
			var hot := is_on(s.id)
			pen.tape(r.position.x, r.position.y - (1 if hot else 0), r.size.x, r.size.y, "yellow" if s.some else "cream", 5, 1.0 if s.some else 0.55)
			pen.middle(Words.STASH.all, r.get_center().x, r.position.y + (3 if hot else 4), UiLook.INK1 if s.some else UiLook.INK3)
		elif s.kind == "box":
			any = true
			var r: Rect2i = s.r
			pen.box(r.position.x, r.position.y, r.size.x, r.size.y, UiLook.INK)
			pen.box(r.position.x + 1, r.position.y + 1, r.size.x - 2, r.size.y - 2, UiLook.PAPER1)
			pen.icon_mid("item_" + String(s.kind_of), r.position.x + 13, r.position.y + 13)
			pen.rimmed(str(s.n), r.end.x - 3 - UiLook.width(str(s.n)), r.end.y - 13, UiLook.PAPER, UiLook.INK)
	if not any:
		pen.text(Words.STASH.none, x + 46, y + 12, Color(UiLook.PAPER2, 0.8))


static func _tray() -> Texture2D:
	var c := UiCanvas.new(236, 34, 19)
	c.round_rect(0, 0, 236, 34, UiLook.INK, 2)
	c.round_rect(1, 1, 234, 32, Color("b54e2a"), 2)
	c.rect(3, 1, 230, 2, Color("ef7a30"))
	c.rect(4, 5, 228, 25, UiLook.INK)
	c.rect(5, 6, 226, 23, Color("2f3f63"))
	c.rect(5, 6, 226, 3, Color("22304d"))
	c.flecks(6, 9, 224, 19, [Color("364872"), Color("2a3959")], 90, 3)
	c.rect(41, 6, 1, 23, UiLook.INK)
	return c.tex()


func _making(pen: UiPen, x: int, y: int) -> void:
	var high := extent.y - 6 - (y - base.y)
	pen.tex(UiLook.made("bag_make%d" % high, func() -> Texture2D: return UiArt.slip(236, high, UiLook.PAPER1, 43).tex()), x, y)
	pen.hand(Words.BAG.making, x + 10, y + (0 if _home else 4), UiLook.INK1, 14 if _home else 16)
	for s in spots:
		if s.kind != "make":
			continue
		var r: Rect2i = s.r
		var can := Items.why_not(w, s.make) == ""
		if at < spots.size() and spots[at] == s:
			pen.box(r.position.x, r.position.y, r.size.x, r.size.y, Color(UiLook.YELLOW, 0.5))
		var ty := r.position.y + (r.size.y - 11) / 2
		pen.text(Words.make(s.make)[0], r.position.x + 6, ty, UiLook.INK1 if can else UiLook.INK4)
		var right := r.end.x - 6
		var need: Dictionary = Items.recipe(s.make).need
		var kinds := need.keys()
		kinds.reverse()
		for k: String in kinds:
			var enough: bool = Items.at_hand(w, k) >= int(need[k])
			var say := "%s%d" % [Words.item(k)[0], need[k]]
			right -= pen.right(say, right, ty, UiLook.GREEN if enough else UiLook.INK4) + 7
		pen.box(r.position.x + 4, r.end.y, r.size.x - 8, 1, Color(UiLook.PAPER3, 0.6))


func _learning(pen: UiPen, x: int, y: int) -> void:
	var p := w.player
	pen.tex(UiLook.made("bag_learn", func() -> Texture2D: return UiArt.slip(158, 118, UiLook.PAPER, 53).tex()), x, y)
	pen.hand(Words.BAG.learning, x + 10, y + 4, UiLook.INK1, 16)
	if p.points > 0:
		var s := Words.fill(Words.BAG.points, p.points)
		pen.tape(x + 146 - UiLook.width(s) - 10, y + 5, UiLook.width(s) + 12, 15, "yellow", 3)
		pen.right(s, x + 142, y + 7, UiLook.INK1)
	for s in spots:
		if s.kind != "learn":
			continue
		var r: Rect2i = s.r
		if at < spots.size() and spots[at] == s:
			pen.box(r.position.x, r.position.y, r.size.x, r.size.y, Color(UiLook.YELLOW, 0.5))
		pen.text(Lines.SKILL[s.learn][0], r.position.x + 6, r.position.y + 5, UiLook.INK1)
		for i in Items.SKILL_MAX:
			pen.icon_mid("ui_star", r.end.x - 48 + i * 18, r.position.y + 10, Color.WHITE if i < int(p.skill[s.learn]) else Color(0.16, 0.13, 0.2, 0.2))


func _card(pen: UiPen, x: int, y: int, high: int) -> void:
	## About whatever is under the cursor.
	pen.tex(UiLook.made("bag_card%d" % high, func() -> Texture2D: return UiArt.slip(158, high, UiLook.PAPER, 71).tex()), x, y)
	pen.tape(x + 56, y - 5, 46, 11, "cream", 5)
	if at >= spots.size() or not spots[at].on or spots[at].get("bare", false) or spots[at].kind == "stow":
		var say: String = Words.BAG.empty
		if at < spots.size():
			match spots[at].kind:
				"gear":
					say = Words.STASH.armour if spots[at].on else Words.BAG.bare
				"stow":
					say = Words.STASH.empty
		pen.hand_lines(UiLook.block(say, 134, 15), x + 12, y + 22, UiLook.INK3, 15, 20)
		_sorry(pen, x, y, high)
		return
	var s := spots[at]
	var icon := ""
	var said: Array = []
	match s.kind:
		"make":
			icon = "item_" + String(s.make)
			said = Words.make(s.make)
		"learn":
			icon = "ui_star"
			said = Lines.SKILL[s.learn]
		_:
			icon = "item_" + String(s.kind_of)
			said = Words.item(s.kind_of)
	pen.box(x + 10, y + 12, 52, 52, UiLook.PAPER2)
	pen.edge(x + 10, y + 12, 52, 52, UiLook.INK3)
	pen.icon_mid(icon, x + 36, y + 38, Color.WHITE, 2.0)
	pen.hand_lines(UiLook.block(said[0], 84, 18), x + 70, y + 15, UiLook.INK1, 18, 20)
	var top := pen.hand_lines(UiLook.block(said[1], 136, 14), x + 11, y + 71, UiLook.INK2, 14, 17) + 3
	if s.kind == "make":
		var why := Items.why_not(w, s.make)
		var say: String = Words.BAG.ready if why == "" else Lines.WHY.get(why, "")
		if why != "mats":
			pen.lines(UiLook.block(say, 138), x + 11, top + 1, UiLook.RED0 if why != "" else UiLook.GREEN, 14)
			return
		for q: Array in _lack(s.make):       # what is missing, and the nearest place that is certain to have it
			if top + 14 > y + high - 5:
				break
			var word := Words.fill(Words.STASH.lack, q[0], q[1])
			var beside := UiLook.width(word) + 6
			pen.text(word, x + 11, top + 1, UiLook.RED0)
			if q[2] != "" and beside + UiLook.width(q[2]) > 138 and top + 28 <= y + high - 5:
				top += 13
				beside = 10
			pen.text(UiLook.block(q[2], 138 - beside)[0] if q[2] != "" else "", x + 11 + beside, top + 1, UiLook.BLUE)
			top += 14
		return
	if s.kind == "learn":
		var now := int(w.player.skill[s.learn])
		pen.text(Words.fill(Words.BAG.rank, now, Items.SKILL_MAX), x + 11, top, UiLook.INK4)
		top += 15
	elif s.kind == "box":
		pen.text(Words.fill(Words.STASH.count, s.n), x + 11, top + 1, UiLook.BLUE)
	elif s.kind_of in Clubs.TOSS:
		pen.rich(UiLook.parts(Words.BAG.toss), x + 11, int(top) + 4, UiLook.INK1)
	elif Items.WEAPON.has(s.kind_of):
		var m: Dictionary = Items.WEAPON[s.kind_of]
		_dots(pen, x + 11, top, Words.BAG.dmg, m.dmg / 5.0)
		_dots(pen, x + 11, top + 14, Words.BAG.reach, (m.reach - 20.0) / 18.0)
		_dots(pen, x + 11, top + 28, Words.BAG.loud, m.loud / 7.0)
		top += 44
	_sorry(pen, x, y, high)


func _sorry(pen: UiPen, x: int, y: int, high: int) -> void:
	if _no_t > 0.0:
		pen.box(x + 8, y + high - 24, 142, 17, UiLook.RED)
		pen.middle(_no, x + 79, y + high - 21, UiLook.PAPER)


func _lack(id: String) -> Array:
	## [name, how many, where] for all that is still missing for a recipe, with the box at home counted in.
	var out: Array = []
	var need: Dictionary = Items.recipe(id).need
	for k: String in need:
		var n := int(need[k]) - Items.at_hand(w, k)
		if n <= 0:
			continue
		var spot := Items.nearest(w, k) if k in Items.MATS + ["plate"] else ""
		out.append([Words.item(k)[0], n, _spot_name(spot) if spot != "" else (Words.STASH.nowhere if k in Items.MATS + ["plate"] else "")])
	return out


func _spot_name(id: String) -> String:
	if Words.SPOT.has(id):
		return Words.SPOT[id]
	var s: Dictionary = Items.spots(w)[id]
	var said := w.campus.zone_name(w.campus.zone_id(s.pos)) + ("的置物櫃" if s.kind == "locker" else "的櫃子")
	return said + "（上鎖）" if Items.lock_of(w, id) > 0 else said


func _dots(pen: UiPen, x: int, y: int, label: String, k: float) -> void:
	pen.text(label, x, y, UiLook.INK4)
	for i in 5:
		pen.box(x + 34 + i * 11, y + 3, 9, 6, UiLook.INK1)
		if i < int(round(k * 5.0)):
			pen.box(x + 35 + i * 11, y + 4, 7, 4, UiLook.ORANGE)
