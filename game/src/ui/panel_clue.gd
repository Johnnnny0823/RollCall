extends UiPage
## An empty seat: what is known about whoever should be sitting there, a sketch of where
## that was, and the phone they left behind.

var w: World
var who := "cen"


func _init() -> void:
	extent = Vector2i(512, 276)


func layout() -> void:
	var ready: bool = w.is_set("rolled") and w.flags.get("plan", "") != who and not (w.mates[who] as Mate).known_dead
	if ready:
		spot("plan:" + who, 26, 244, 148, 21)
	spot("close", 188, 244, 90, 21)


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen)
	var x := base.x
	var y := base.y
	var c := Words.CLUE
	var m: Mate = w.mates[who]
	var name := Words.name_of(who)
	pen.box(x + 5, y + 8, extent.x, extent.y, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("desk_a", func() -> Texture2D: return UiArt.desk(512, 276, 5).tex()), x, y)
	# the note
	pen.tex(UiLook.made("clue", func() -> Texture2D: return UiArt.page(270, 222, 9, true).tex()), x + 16, y + 12)
	(preload("res://src/ui/panel_book.gd") as GDScript).call("photo", pen, who, "calm", x + 30, y + 38)
	pen.hand(Words.fill(c.title, name), x + 96, y + 32, UiLook.INK1, 20)
	pen.hand(c.radio if m.last_note == "radio" else c.last, x + 96, y + 58, UiLook.INK4, 13)
	pen.hand("%s　%s" % [UiFacts.zone(w, m.last_place), Lines.clock(m.last_clock)], x + 96, y + 73, UiLook.BLUE, 18)
	var top := float(y + 110)
	for s in UiFacts.known(w, who):
		top = pen.hand_lines(UiLook.block(s, 236, 16), x + 32, top, UiLook.INK2, 16, 21) + 5
	if top < y + 204:          # when there is a lot to say, the drawer can wait
		pen.hand(Words.TRAIT[who], x + 32, y + 208, UiLook.INK4, 13)
	# where that is
	pen.tex(UiLook.made("map", func() -> Texture2D: return UiArt.slip(200, 116, UiLook.PAPER, 61).tex()), x + 298, y + 18)
	pen.tape(x + 374, y + 12, 48, 13, "cream", 4)
	UiMap.draw(pen, w, x + 309, y + 34, UiLook.INK3, UiLook.PAPER3, m.last_place)
	# the phone, still trying
	var on := fmod(t, 1.6) < 0.9
	var px := x + 298
	if on and Settings.num("shake") > 0.05:
		px += 1 if int(t * 22.0) % 2 == 0 else 0
	pen.box(px + 9, y + 205, 38, 3, Color(UiLook.INK, 0.28))
	pen.icon("ui_phone%d" % (1 if on else 0), px, y + 150)
	pen.hand(Words.fill(c.alarm, Lines.clock(w.clock)), x + 358, y + 152, UiLook.RED0 if on else UiLook.INK3, 16)
	pen.hand(c.label, x + 354, y + 172, UiLook.INK1, 16)
	pen.hand(c.phone, x + 358, y + 194, UiLook.INK3, 13)
	if not find("plan:" + who).is_empty():
		tab(pen, find("plan:" + who), Words.fill(c.go, name), "yellow", 4)
	elif w.flags.get("plan", "") == who:
		pen.tape(x + 26, y + 245, 152, 19, "cream", 2)
		pen.middle(Words.fill(c.set, name), x + 102, y + 249, UiLook.INK1)
	tab(pen, find("close"), c.close, "cream", 7)
	foot(pen, [["use", Words.MENU.yes], ["pause", c.close]])
