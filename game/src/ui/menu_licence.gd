extends UiPage
## The engine's own licence and those of the libraries inside it, as its terms ask.

const ROOM := 508
const ROWS := 16

var _lines := PackedStringArray()
var _top := 0


func _init() -> void:
	extent = Vector2i(560, 312)


func layout() -> void:
	if _lines.is_empty():
		_fill()
	spot("back", 230, 280, 100, 20)


func _fill() -> void:
	_add(Engine.get_license_text())
	for q: Dictionary in Engine.get_copyright_info():
		_add("\n" + String(q.name))
		for part: Dictionary in q.parts:
			for c: String in part.copyright:
				_add("(c) " + c)
			_add("License: " + String(part.license))
	var all := Engine.get_license_info()
	for k: String in all:
		_add("\n--- %s ---\n%s" % [k, all[k]])


func _add(text: String) -> void:
	for raw in text.split("\n"):
		var s := raw.strip_edges(false, true).replace("\t", "  ")
		while s.length() > 60 and UiLook.width(s) > ROOM:
			var cut := s.length()
			while cut > 20 and (cut >= s.length() or s[cut] != " " or UiLook.width(s.left(cut)) > ROOM):
				cut -= 1
			_lines.append(s.left(cut))
			s = s.substr(cut).strip_edges(true, false)
		_lines.append(s)


func _go(d: Vector2i) -> void:
	wheel(d.y + d.x * ROWS)


func wheel(way_y: int) -> void:
	_top = clampi(_top + way_y * (1 if absi(way_y) > 1 else 3), 0, maxi(0, _lines.size() - ROWS))


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen, 0.66)
	var x := base.x
	var y := base.y
	pen.box(x + 5, y + 8, extent.x, extent.y, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("licence", func() -> Texture2D: return UiArt.page(560, 312, 57, false).tex()), x, y)
	for i in mini(ROWS, _lines.size() - _top):
		pen.text(_lines[_top + i], x + 22, y + 16 + i * 16, UiLook.INK1)
	var tall := ROWS * 16 - 6
	var knob := maxi(12, tall * ROWS / maxi(1, _lines.size()))
	pen.box(x + 541, y + 14, 4, tall, UiLook.PAPER2)
	pen.box(x + 541, y + 14 + (tall - knob) * _top / maxi(1, _lines.size() - ROWS), 4, knob, UiLook.INK4)
	tab(pen, find("back"), Words.MENU.back, "cream", 7)
	foot(pen, [["=↑ ↓", Words.BOOK.turn], ["pause", Words.MENU.back]])
