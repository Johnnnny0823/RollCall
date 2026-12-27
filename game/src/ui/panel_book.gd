extends UiPage
## The roll book, open on two pages: four names on the left, today on the right.

const LINES := 12
const ROOM := 190              ## px from the photo to the spiral

var w: World
var who := ""
var _pages: Array = []        ## each page: [[time, text], ...] with "" for a continued line
var _page := 0
var _days: Array[int] = []      ## the day each page is about; -1 in old saves, which did not write it down


func _init() -> void:
	extent = Vector2i(584, 306)


func layout() -> void:
	_pages = [[]]
	_days = [-1]
	for e: Dictionary in w.log_book:
		var s := UiFacts.line(w, e)
		if s == "":
			continue
		var part := UiLook.wrap(s, 211, 14)
		var d := int(e.get("day", -1))
		if _pages[-1].is_empty():
			_days[-1] = d
		elif _pages[-1].size() + part.size() > LINES or d != _days[-1]:
			_pages.append([])
			_days.append(d)
		for i in part.size():
			_pages[-1].append([Lines.clock(e.clock) if i == 0 else "", part[i]])
	_page = clampi(_page if t > 0.0 else _pages.size() - 1, 0, _pages.size() - 1)
	if _pages.size() > 1:
		spot("prev", 306, 276, 30, 20, "button", {"on": _page > 0})
		spot("next", 542, 276, 30, 20, "button", {"on": _page < _pages.size() - 1})
	if w.is_set("rules"):
		spot("rules", 452, 14, 112, 21)


func press(s: Dictionary) -> void:
	if s.id == "rules":
		chosen.emit("rules")
		return
	_flip(-1 if s.id == "prev" else 1)


func _go(d: Vector2i) -> void:
	if d.y != 0 and not find("rules").is_empty():      # up and down: to the slip of paper and back
		if focused() != "rules":
			focus("rules")
		elif _pages.size() > 1:
			focus("next" if _page == 0 else "prev")
		moved()
		return
	_flip(d.x + d.y)


func wheel(way_y: int) -> void:
	_flip(way_y)


func _flip(by: int) -> void:
	var to := clampi(_page + by, 0, _pages.size() - 1)
	if to != _page:
		_page = to
		_refit()


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen)
	var x := base.x
	var y := base.y
	pen.box(x + 5, y + 8, extent.x, extent.y, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("book", func() -> Texture2D: return UiArt.spread(584, 306).tex()), x, y)
	_names(pen, x + 22, y)
	_today(pen, x + 312, y)
	if not find("rules").is_empty():
		tab(pen, find("rules"), Words.RULES.tab, "yellow", 6)
	foot(pen, ([["=← →", Words.BOOK.turn]] if _pages.size() > 1 else []) + [["book", Words.BOOK.close]])


func _names(pen: UiPen, x: int, y: int) -> void:
	_label(pen, x + 2, y + 13)
	pen.right(Lines.clock(w.clock), x + 252, y + 27, UiLook.INK4)
	var i := 0
	for id: String in Story.friends(w) + ["player"]:
		var top := y + 46 + i * (45 if w.mates.size() > 3 else 55)
		var info := UiFacts.where(w, id)
		photo(pen, id, "calm" if info.sure else "tense", x, top, 42 if w.mates.size() > 3 else 50)
		pen.hand(Words.name_of(id), x + 62, top + 2, UiLook.INK1, 20)
		pen.hand(Words.ABOUT[id], x + 66 + UiLook.hand_width(Words.name_of(id), 20), top + 8, UiLook.INK4, 12)
		var px := 15 if UiLook.hand_width(info.text, 15) <= ROOM else 13       # a long one takes two lines
		var tight := px == 13 and w.mates.size() > 3
		if tight:
			px = 12
		var y0 := top + (28 if px == 15 else (22 if tight else 24))
		for part in UiLook.block(info.text, ROOM, px):
			pen.hand(part, x + 62, y0, UiLook.BLUE if info.sure else UiLook.RED0, px)
			if not info.sure and px == 15:
				for k in range(0, UiLook.hand_width(part, px), 6):
					pen.box(x + 62 + k, y0 + 18, 4, 1, Color(UiLook.RED0, 0.5))
			y0 += 12 if tight else 15
		i += 1
	var g := Story.goal(w)
	if Lines.GOAL.has(g):
		var arg := Story.slots_left(w) if g == "tasks" else 0
		var list := UiLook.parts(Lines.GOAL[g], arg)
		var wide := UiLook.parts_width(list) + 48
		pen.tape(x + 2, y + 273, wide, 19, "yellow", 5)
		pen.text(Words.BOOK.now, x + 9, y + 277, UiLook.RED0)
		pen.rich(list, x + 42, y + 277, UiLook.INK1)


func _date(d: int) -> String:
	if d < 0:
		return Words.BOOK.today if _days[-1] < 0 else Words.BOOK.before
	if d == (0 if w.phase == "eve" else w.day):
		return Words.BOOK.today
	if d == 0:
		return Words.BOOK.eve
	return Words.BOOK.day_no[d] if d < Words.BOOK.day_no.size() else Words.fill(Words.DAY, d)


func _label(pen: UiPen, x: int, y: int) -> void:
	## The printed sticker on the first page.
	var wide := UiLook.width(Words.BOOK.title, 2) + 22
	pen.box(x + 1, y + 1, wide, 31, Color(UiLook.INK, 0.2))
	pen.box(x, y, wide, 31, UiLook.RED)
	pen.box(x + 1, y + 1, wide - 2, 29, UiLook.PAPER)
	pen.edge(x + 2, y + 2, wide - 4, 27, UiArt.MARGIN)
	pen.text(Words.BOOK.title, x + 12, y + 5, UiLook.INK1, 2)


static func photo(pen: UiPen, id: String, mood: String, x: int, y: int, tall := 50) -> void:
	## A student card photo, taped in.
	pen.box(x + 1, y + 1, 53, tall + 1, Color(UiLook.INK, 0.28))
	pen.box(x, y, 52, tall, UiLook.PAPER)
	pen.edge(x, y, 52, tall, UiLook.INK3)
	var back: Color = (UiLook.TAPES[UiLook.tone_of(id)] as Array)[1]
	pen.box(x + 2, y + 2, 48, tall - 4, back)
	pen.box(x + 2, y + tall - 16, 48, 14, back.darkened(0.08))
	var s := UiLook.sprite("%s_%s" % [id, mood])
	if s.is_empty():
		s = UiLook.sprite(id + "_calm")
	if not s.is_empty():
		var r: Rect2 = s[1]
		var h := minf(r.size.y, tall - 4.0)
		pen.c.draw_texture_rect_region(s[0], Rect2(Vector2(x + 2 + (48 - r.size.x) / 2, y + tall - 2 - h) * pen.u, Vector2(r.size.x, h) * pen.u), Rect2(r.position, Vector2(r.size.x, h)))
	pen.tape(x + 16, y - 4, 20, 8, "cream", id.length() + 3, 0.9)


func _today(pen: UiPen, x: int, y: int) -> void:
	pen.hand(_date(_days[_page]), x + 2, y + 16, UiLook.INK1, 22)
	var list: Array = _pages[_page]
	if list.is_empty():
		pen.hand(Words.BOOK.nothing, x + 2, y + 54, UiLook.INK4, 14)
	for i in list.size():
		var q: Array = list[i]
		var top := y + 53 + i * 18
		if q[0] != "":
			pen.text(q[0], x, top, UiLook.INK4)
		pen.hand(q[1], x + 38, top - 1, UiLook.BLUE, 14)
	if _pages.size() > 1:
		pen.middle(Words.fill(Words.BOOK.page, _page + 1, _pages.size()), x + 129, y + 281, UiLook.INK4)
		for s in spots:
			var r: Rect2i = s.r
			var way := -1.0 if s.id == "prev" else 1.0
			pen.arrow(r.position.x + r.size.x / 2.0, r.position.y + r.size.y / 2.0, Vector2(way, 0), UiLook.INK1 if s.on else UiLook.PAPER2, UiLook.PAPER, 6.0)
