extends UiPage
## The bag, tipped out on a desk: who is carrying it, what is inside, and a card about
## whatever is under the cursor. Making things and learning them join in once the classroom
## has been safe for the first time; until then the sheet is short and only about the bag.

const CELL := 36
const ACROSS := 6
const SLOTS := ["weapon", "body", "back"]
const EMPTY := {"weapon": "ui_fist", "body": "ui_shield", "back": "item_pack"}

var w: World
var who := ""
var _said := ""              ## what the sheet showed last, to notice changes
var _no := ""                ## why the last press did nothing
var _no_t := 0.0


func open() -> void:
	extent = Vector2i(592, 300 if Items.open(w) else 214)
	super()
	for s in spots:
		if String(s.id).begins_with("item:"):
			focus(s.id)
			break


func layout() -> void:
	var tall := Items.open(w)
	var top := 154 if tall else 82
	var step := 41 if tall else 39
	for i in SLOTS.size():
		var th := Items.worn(w, SLOTS[i])
		spot("unwear:" + SLOTS[i], 22, top + i * step, 34, 34, "gear", {"on": th != null, "kind_of": th.kind if th != null else "", "slot": SLOTS[i]})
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
	for i in Items.RECIPES.size():
		var id: String = Items.RECIPES[i].id
		spot("make:" + id, 180, 158 + i * 18, 224, 17, "make", {"make": id})
	for i in Items.SKILLS.size():
		var id: String = Items.SKILLS[i]
		spot("learn:" + id, 426, 194 + i * 23, 146, 21, "learn", {"learn": id})


func tick(dt: float) -> void:
	_no_t -= dt
	var p := w.player
	var now := "%s %s %d %d %s" % [p.bag, p.gear, p.points, p.level, p.skill]
	for tid: String in p.bag:
		now += " %d" % (w.things[tid] as Thing).n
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
			chosen.emit(s.id)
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
		_making(pen, x + 174, y + 134)
		_learning(pen, x + 420, y + 170)
	else:
		pen.tex(UiLook.made("bag_note", func() -> Texture2D: return UiArt.slip(236, 58, UiLook.PAPER, 23).tex()), x + 174, y + 136)
		pen.hand_lines(UiLook.block(Words.BAG.first, 210, 15), x + 188, y + 147, UiLook.BLUE, 15, 20)
	_card(pen, x + 420, y + 12, 150 if tall else 182)
	if at < spots.size() and spots[at].on:
		frame_focus(pen, spots[at])
	foot(pen, ([["use", _verb()]] if _verb() != "" else []) + ([["drop", Words.BAG.drop]] if at < spots.size() and spots[at].kind == "item" else []) + [["bag", Words.BAG.close]])


func _verb() -> String:
	if at >= spots.size() or not spots[at].on:
		return ""
	var s := spots[at]
	match s.kind:
		"gear": return Words.BAG.unwear
		"make": return Words.BAG.make
		"learn": return Words.BAG.learn
	var kind: String = s.kind_of
	if Items.WEAR.has(kind):
		return Words.BAG.wear if kind != "pack" else Words.BAG.shoulder
	return Words.BAG.eat if Items.FOOD.has(kind) else (Words.BAG.dress if kind in ["kit", "bandage"] else "")


func _me(pen: UiPen, x: int, y: int, tall: bool) -> void:
	var p := w.player
	var high := 276 if tall else 190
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
		_cell(pen, r, s.kind_of, s.on)
		var tx := r.end.x + 8
		pen.text(Words.BAG[s.slot], tx, r.position.y + 2, UiLook.INK4)
		if not s.on:
			pen.icon_mid(EMPTY[s.slot], r.position.x + 17, r.position.y + 17, Color(1, 1, 1, 0.22))
			pen.text(Words.BAG["no_" + String(s.slot)], tx, r.position.y + 17, UiLook.INK4)
			continue
		var th := Items.worn(w, s.slot)
		pen.text(Lines.ITEM[th.kind][0], tx, r.position.y + 17, UiLook.INK1)
		if s.slot == "weapon":
			_wear(pen, tx, r.position.y + 31, 84, th.hp / Items.full(th.kind))


func _bar(pen: UiPen, x: int, y: int, label: String, k: float, col: Color, note: String) -> void:
	pen.text(label, x, y, UiLook.INK1)
	pen.right(note, x + 128, y, UiLook.INK4 if not note in [Words.BAG.hungry] else UiLook.RED)
	pen.box(x, y + 13, 128, 4, UiLook.INK1)
	pen.box(x + 1, y + 14, int(126 * clampf(k, 0.0, 1.0)), 2, col)


static func _wear(pen: UiPen, x: int, y: int, wide: int, k: float) -> void:
	## How much a weapon still has in it.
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
	pen.tex(UiLook.made("bag_cloth", _cloth), x, y)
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
			_wear(pen, r.position.x + 3, r.end.y - 6, 28, th.hp / Items.full(th.kind))


static func _cloth() -> Texture2D:
	## Navy canvas with a line of stitching, the flap folded back.
	var c := UiCanvas.new(236, 114, 17)
	c.round_rect(0, 0, 236, 114, UiLook.INK, 3)
	c.round_rect(1, 1, 234, 112, UiLook.BLUE, 3)
	c.flecks(3, 3, 230, 108, [Color("354b74"), Color("2b3d60")], 520, 2)
	c.rect(3, 1, 230, 1, UiLook.BLUE1)
	c.rect(3, 25, 230, 1, Color("22314f"))
	c.rect(3, 26, 230, 1, UiLook.BLUE1)
	for i in range(6, 228, 6):
		c.rect(i, 4, 3, 1, Color("8aa2c2"))
		c.rect(i, 109, 3, 1, Color("8aa2c2"))
	for i in range(8, 106, 6):
		c.rect(4, i, 1, 3, Color("8aa2c2"))
		c.rect(231, i, 1, 3, Color("8aa2c2"))
	return c.tex()


func _making(pen: UiPen, x: int, y: int) -> void:
	pen.tex(UiLook.made("bag_make", func() -> Texture2D: return UiArt.slip(236, 154, UiLook.PAPER1, 43).tex()), x, y)
	pen.hand(Words.BAG.making, x + 10, y + 5, UiLook.INK1, 16)
	for s in spots:
		if s.kind != "make":
			continue
		var r: Rect2i = s.r
		var can := Items.why_not(w, s.make) == ""
		if at < spots.size() and spots[at] == s:
			pen.box(r.position.x, r.position.y, r.size.x, r.size.y, Color(UiLook.YELLOW, 0.5))
		pen.text(Lines.MAKE[s.make][0], r.position.x + 6, r.position.y + 3, UiLook.INK1 if can else UiLook.INK4)
		var right := r.end.x - 6
		var need: Dictionary = Items.recipe(s.make).need
		var kinds := need.keys()
		kinds.reverse()
		for k: String in kinds:
			var enough: bool = Items.have(w, k) >= int(need[k])
			var say := "%s%d" % [Lines.ITEM[k][0], need[k]]
			right -= pen.right(say, right, r.position.y + 3, UiLook.GREEN if enough else UiLook.INK4) + 7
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
	if at >= spots.size() or not spots[at].on:
		var bare: bool = at < spots.size() and spots[at].kind == "gear"
		pen.hand_lines(UiLook.block(Words.BAG.bare if bare else Words.BAG.empty, 134, 15), x + 12, y + 22, UiLook.INK4, 15, 20)
		return
	var s := spots[at]
	var icon := ""
	var said: Array = []
	match s.kind:
		"make":
			icon = "item_" + String(s.make)
			said = Lines.MAKE[s.make]
		"learn":
			icon = "ui_star"
			said = Lines.SKILL[s.learn]
		_:
			icon = "item_" + String(s.kind_of)
			said = Lines.ITEM[s.kind_of]
	pen.box(x + 10, y + 12, 52, 52, UiLook.PAPER2)
	pen.edge(x + 10, y + 12, 52, 52, UiLook.INK3)
	pen.icon_mid(icon, x + 36, y + 38, Color.WHITE, 2.0)
	pen.hand_lines(UiLook.block(said[0], 84, 18), x + 70, y + 15, UiLook.INK1, 18, 20)
	var top := pen.hand_lines(UiLook.block(said[1], 136, 14), x + 11, y + 71, UiLook.INK2, 14, 17) + 3
	if s.kind == "make":
		var why := Items.why_not(w, s.make)
		pen.text(Lines.WHY.get(why, "") if why != "" else Words.BAG.ready, x + 11, top, UiLook.RED0 if why != "" else UiLook.GREEN)
		return
	if s.kind == "learn":
		var now := int(w.player.skill[s.learn])
		pen.text(Words.fill(Words.BAG.rank, now, Items.SKILL_MAX), x + 11, top, UiLook.INK4)
		top += 15
	elif s.kind_of in ["can", "ring"]:
		pen.rich(UiLook.parts(Words.BAG.toss), x + 11, int(top) + 4, UiLook.INK1)
	elif Items.WEAPON.has(s.kind_of):
		var m: Dictionary = Items.WEAPON[s.kind_of]
		_dots(pen, x + 11, top, Words.BAG.dmg, m.dmg / 5.0)
		_dots(pen, x + 11, top + 14, Words.BAG.reach, (m.reach - 20.0) / 18.0)
		_dots(pen, x + 11, top + 28, Words.BAG.loud, m.loud / 7.0)
		top += 44
	if _no_t > 0.0:
		pen.box(x + 8, y + high - 24, 142, 17, UiLook.RED)
		pen.middle(_no, x + 79, y + high - 21, UiLook.PAPER)


func _dots(pen: UiPen, x: int, y: int, label: String, k: float) -> void:
	pen.text(label, x, y, UiLook.INK4)
	for i in 5:
		pen.box(x + 34 + i * 11, y + 3, 9, 6, UiLook.INK1)
		if i < int(round(k * 5.0)):
			pen.box(x + 35 + i * 11, y + 4, 7, 4, UiLook.ORANGE)
