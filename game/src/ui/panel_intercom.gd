extends UiPage
## The zone switchboard. Three horns, one call.

const HORNS := ["yard", "stage", "canopy"]

var w: World
var who := ""


func _init() -> void:
	extent = Vector2i(440, 232)


func _net() -> bool:
	## With the info club on the line every building has a button; without her at the zone board there is nothing else by day.
	return InfoClub.done(w) and (w.phase == "night" or not UiFacts.home(w, w.mates.cen))


func _can() -> bool:
	if _net():
		return InfoClub.can_call(w)
	return not w.is_set("horn_used") and UiFacts.home(w, w.mates.cen)


func layout() -> void:
	if _net():
		var all := InfoClub.HORNS.keys()
		for i in all.size():
			spot("call:" + String(all[i]), 34 + (i % 3) * 128, 82 + 40 * int(i / 3), 116, 34, "button", {"on": _can()})
		spot("close", 170, 184, 100, 21)
		return
	for i in 3:
		spot("horn:" + HORNS[i], 34 + i * 128, 88, 116, 62, "button", {"on": _can()})
	spot("close", 170, 184, 100, 21)


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen)
	var x := base.x
	var y := base.y
	var c := Words.INTERCOM
	pen.box(x + 5, y + 8, extent.x, extent.y, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("console", func() -> Texture2D: return UiArt.console(440, 232).tex()), x, y)
	# engraved plate
	pen.box(x + 34, y + 18, 118, 24, UiLook.INK)
	pen.box(x + 35, y + 19, 116, 22, Color("22335a"))
	pen.middle(c.title, x + 93, y + 25, UiLook.PAPER)
	# grille
	for i in 14:
		for k in 5:
			pen.box(x + 352 + i * 4, y + 20 + k * 5, 2, 3, UiLook.INK1)
	var note: String = c.once if _can() else (c.used if w.is_set("horn_used") else c.none)
	if _net():
		note = c.net if _can() else (c.net_used if String(w.flags.get("net_call", "")) != "" else c.net_day)
	pen.tape(x + 34, y + 54, UiLook.width(note) + 16, 19, "cream", 3)
	pen.text(note, x + 42, y + 58, UiLook.INK1)
	if _net():
		for id: String in InfoClub.HORNS:
			_button(pen, find("call:" + id), Words.MAP_SHORT.get(id, id), w.flags.get("net_call", "") == id)
		pen.text(c.net_what, x + 36, y + 163, Color("c9d3d3"))
		tab(pen, find("close"), c.close, "cream", 7)
		foot(pen, [["use", Words.MENU.yes], ["pause", c.close]])
		return
	for i in 3:
		var s := find("horn:" + HORNS[i])
		var r: Rect2i = s.r
		var hot := is_on(s.id)
		var used: bool = w.flags.get("horn", "") == HORNS[i]
		var down := 2 if used else 0
		pen.box(r.position.x - 2, r.position.y - 2, r.size.x + 4, r.size.y + 6, UiLook.INK)
		pen.box(r.position.x, r.position.y + 3, r.size.x, r.size.y, Color("8a2f28") if s.on else UiLook.INK3)
		pen.box(r.position.x, r.position.y + down, r.size.x, r.size.y - 5, Color("c94c28") if s.on else Color("6d646d"))
		pen.box(r.position.x, r.position.y + down, r.size.x, 2, UiLook.ORANGE1 if s.on else Color("91877f"))
		if hot and s.on:
			pen.box(r.position.x, r.position.y + down, r.size.x, r.size.y - 5, UiLook.ORANGE)
			pen.box(r.position.x, r.position.y + down, r.size.x, 2, Color("ffd08a"))
		pen.icon_mid("ui_snd_horn", r.position.x + 24, r.position.y + 28 + down)
		pen.text(c[HORNS[i]], r.position.x + 44, r.position.y + 17 + down, UiLook.PAPER if s.on else UiLook.PAPER2, 2)
		pen.box(r.position.x + r.size.x - 12, r.position.y + 6 + down, 6, 6, UiLook.INK)
		pen.box(r.position.x + r.size.x - 11, r.position.y + 7 + down, 4, 4, UiLook.YELLOW if used or (hot and s.on) else Color("54182c"))
		if hot and s.on:
			frame_focus(pen, s)
	pen.text(c.what, x + 36, y + 161, Color("c9d3d3"))
	tab(pen, find("close"), c.close, "cream", 7)
	foot(pen, [["use", Words.MENU.yes], ["pause", c.close]])


func _button(pen: UiPen, s: Dictionary, name: String, used: bool) -> void:
	var r: Rect2i = s.r
	var hot: bool = is_on(s.id) and s.on
	var down := 2 if used else 0
	pen.box(r.position.x - 2, r.position.y - 2, r.size.x + 4, r.size.y + 4, UiLook.INK)
	pen.box(r.position.x, r.position.y + 3, r.size.x, r.size.y - 3, Color("8a2f28") if s.on else UiLook.INK3)
	pen.box(r.position.x, r.position.y + down, r.size.x, r.size.y - 5, UiLook.ORANGE if hot else (Color("c94c28") if s.on else Color("6d646d")))
	pen.box(r.position.x, r.position.y + down, r.size.x, 2, Color("ffd08a") if hot else (UiLook.ORANGE1 if s.on else Color("91877f")))
	pen.icon_mid("ui_snd_horn", r.position.x + 18, r.position.y + 14 + down)
	pen.text(name, r.position.x + 36, r.position.y + 9 + down, UiLook.PAPER if s.on else UiLook.PAPER2)
	pen.box(r.position.x + r.size.x - 11, r.position.y + 7 + down, 4, 4, UiLook.YELLOW if used or hot else Color("54182c"))
	if hot:
		frame_focus(pen, s)
