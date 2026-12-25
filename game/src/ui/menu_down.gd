extends UiPage
## The player went down. Nothing here says anybody died: the roll book is still in their
## arms and there are two ways to go on.

var w: World
var _note := ""


func _init() -> void:
	full = true
	ring = false


func layout() -> void:
	var y := extent.y / 2 + 22
	var x := extent.x / 2 - 158
	var ready := UiFiles.readable("crisis")
	spot("load:crisis", x, y, 118, 21, "button", {"label": Words.DOWN.load, "note": Words.DOWN.load_note if ready else Words.DOWN.load_none, "on": ready})
	spot("again", x, y + 28, 118, 21, "button", {"label": Words.DOWN.again, "note": Words.DOWN.again_note})
	spot("to_title", x, y + 56, 118, 21, "button", {"label": Words.DOWN.title_screen, "note": ""})


func press(s: Dictionary) -> void:
	chosen.emit(s.id)


func failed(_slot: String) -> void:
	_note = Words.LOAD.failed
	_refit()


func _draw() -> void:
	var pen := UiPen.new(self)
	pen.box(-4, -20, extent.x + 8, extent.y + 40, Color(UiLook.INK, 0.8))
	var y := extent.y / 2 - 98
	var place: Variant = w.flags.get("down_place", "") if w != null else ""
	var name := w.campus.zone_name(String(place)) if w != null and String(place) != "" else ""
	pen.hand_middle(Words.fill(Words.DOWN.title, name), extent.x / 2.0, y, UiLook.PAPER, 30)
	var clock: float = w.flags.get("down_clock", w.clock) if w != null else 0.0
	if clock > 0.0:
		pen.middle(Lines.clock(clock), extent.x / 2.0, y + 42, UiLook.INK4)
	pen.hand_middle(Words.DOWN.text, extent.x / 2.0, y + 62, UiLook.PAPER1, 17)
	pen.hand_middle(Words.DOWN.text2, extent.x / 2.0, y + 84, UiLook.PAPER1, 17)
	for i in spots.size():
		strip(pen, spots[i], i)
	if _note != "":
		pen.rimmed(_note, spots[0].r.position.x, spots[2].r.end.y + 10, UiLook.ORANGE1, UiLook.INK)
	foot(pen, [["=↑ ↓", Words.PICK], ["use", Words.MENU.yes]])
