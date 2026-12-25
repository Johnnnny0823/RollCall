extends UiPage
## Saves as time cards: this game on the left, the one before it on the right. A damaged
## file is a torn card that says so; the others stay usable.

const CARD := Vector2i(286, 64)

var over_title := false
var _cards: Array = []
var _note := ""
var _two := false             ## there is a game before this one


func _init() -> void:
	extent = Vector2i(596, 312)


func layout() -> void:
	_cards = UiFiles.list().filter(func(q: Dictionary) -> bool: return not UiFiles.old(q) or UiFiles.there(q))
	_two = _cards.any(UiFiles.old)
	var n := 0
	for q: Dictionary in _cards:
		var old := UiFiles.old(q)
		if old and n >= 3:
			n -= 3
		spot("load:" + String(q.slot), _left(old), 64 + n * (CARD.y + 8), CARD.x, CARD.y, "note", {"on": q.ok, "card": q, "old": old})
		n += 1
	spot("back", 248, 288, 100, 21)


func _left(old: bool) -> int:
	if not _two:
		return (extent.x - CARD.x) / 2
	return CARD.x + 24 if old else 0


func _first() -> int:
	var last := UiFiles.newest()
	for i in spots.size():
		if not last.is_empty() and spots[i].id == "load:" + String(last.slot):
			return i
	return super()


func failed(_slot: String) -> void:
	_note = Words.LOAD.failed
	_refit()


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen, 0.72)
	var x := base.x
	var y := base.y
	pen.text(Words.LOAD.title, x + _left(false), y + 6, UiLook.PAPER, 2)
	if _note != "":
		pen.right(_note, x + extent.x - _left(false), y + 14, UiLook.ORANGE1)
	pen.tape(x + _left(false), y + 41, 58, 17, "yellow", 3)
	pen.text(Words.LOAD.now, x + _left(false) + 10, y + 44, UiLook.INK1)
	if _two:
		pen.tape(x + _left(true), y + 41, 58, 17, "cream", 5)
		pen.text(Words.LOAD.last, x + _left(true) + 10, y + 44, UiLook.INK1)
	for s in spots:
		if s.kind == "note":
			_card(pen, s)
	tab(pen, find("back"), Words.MENU.back, "cream", 7)
	foot(pen, [["use", Words.LOAD.go], ["pause", Words.MENU.back]])


func _card(pen: UiPen, s: Dictionary) -> void:
	var q: Dictionary = s.card
	var r: Rect2i = s.r
	var x := r.position.x
	var y := r.position.y
	var slot := String(q.slot).trim_prefix("last_")
	if not q.ok and q.get("why", "") == "missing":
		# an empty slot in the rack
		pen.box(x, y, r.size.x, r.size.y, Color(UiLook.INK, 0.45))
		pen.edge(x, y, r.size.x, r.size.y, UiLook.INK3)
		pen.text(Words.SLOTS.get(slot, slot), x + 22, y + 14, UiLook.PAPER3)
		pen.rich(UiLook.parts(Words.LOAD["empty_" + slot]), x + 22, y + 35, UiLook.PAPER3)
		return
	var bad: bool = not q.ok
	pen.box(x + 3, y + 4, r.size.x, r.size.y, Color(UiLook.INK, 0.4))
	pen.tex(UiLook.made("card%s" % bad, func() -> Texture2D: return UiArt.timecard(CARD.x, CARD.y, bad).tex()), x, y)
	pen.text(Words.SLOTS.get(slot, slot), x + 22, y + 8, UiLook.INK1, 1)
	if bad:
		pen.text(Words.LOAD.bad, x + 84, y + 8, UiLook.RED0)
		pen.lines(UiLook.block(Words.LOAD_BAD.get(q.get("why", ""), Words.LOAD_BAD.damaged), 176), x + 22, y + 27, UiLook.INK2, 15)
	else:
		pen.right(UiFiles.when(q), x + r.size.x - 10, y + 8, UiLook.INK4)
		pen.text(UiFiles.told(q), x + 22, y + 26, UiLook.BLUE)
		pen.text(UiFiles.home(q), x + 22, y + 44, UiLook.INK2)
		pen.right(Words.fill(Words.LOAD.seed, q.get("seed", 0)), x + r.size.x - 10, y + 26, UiLook.INK4)
	if spots.find(s) == at:
		frame_focus(pen, s)
