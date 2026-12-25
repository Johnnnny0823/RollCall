extends UiPage
## The duty board: three jobs, two time slots, and the choice to stop here. The jobs are
## done out in the school by hand; the board only says what each one is worth.

const NOTE_W := 172
const NOTE_H := 158

var w: World
var who := ""


func _init() -> void:
	extent = Vector2i(584, 306)


func layout() -> void:
	var can: bool = w.is_set("tested") and not w.is_set("closing")
	spot("finish", 336, 252, 110, 21, "button", {"on": can})
	spot("close", 456, 252, 100, 21)


func press(s: Dictionary) -> void:
	if s.id == "finish":
		var left := Story.slots_left(w)
		question(Words.fill(Words.DUTY.ask, left) if left > 0 else Words.DUTY.ask0, "duty:finish", Words.DUTY.yes, Words.DUTY.no)
	else:
		chosen.emit(s.id)


func _draw() -> void:
	var pen := UiPen.new(self)
	veil(pen)
	var x := base.x
	var y := base.y
	pen.box(x + 5, y + 8, extent.x, extent.y, Color(UiLook.INK, 0.45))
	pen.tex(UiLook.made("duty", func() -> Texture2D: return UiArt.board(584, 306, 3).tex()), x, y)
	pen.hand(Words.DUTY.title, x + 24, y + 17, UiLook.CHALK, 24)
	var left := Story.slots_left(w)
	var note: String = Words.DUTY.closing if w.is_set("closing") else (Words.fill(Words.DUTY.left, left) if left > 0 else Words.DUTY.none)
	pen.hand(note, x + 118, y + 26, UiLook.CHALK1, 14)
	for i in left:      # time not spent yet is still sitting on the board
		pen.icon("ui_magnet%d" % i, x + 540 - i * 15, y + 26)
	for i in Words.JOBS.size():
		_job(pen, Words.JOBS[i], x + 20 + i * (NOTE_W + 14), y + 52, i)
	pen.hand(Words.DUTY.cost, x + 24, y + 256, UiLook.CHALK1, 14)
	if asking.is_empty():
		tab(pen, find("finish"), Words.DUTY.finish, "yellow", 4)
		tab(pen, find("close"), Words.DUTY.close, "cream", 7)
		foot(pen, [["use", Words.MENU.yes], ["pause", Words.DUTY.close]])
	draw_question(pen)


func _job(pen: UiPen, job: Array, x: int, y: int, i: int) -> void:
	var done := w.is_set("did_" + String(job[0]))
	var tone: Color = [Color("f6edd2"), Color("fbe6a8"), Color("dcead8")][i]
	pen.tex(UiLook.made("job%d" % i, func() -> Texture2D: return UiArt.slip(NOTE_W, NOTE_H, tone, 40 + i).tex()), x, y)
	pen.hand(job[1], x + 12, y + 13, UiLook.INK1, 18)
	pen.box(x + 12, y + 34, NOTE_W - 26, 1, Color(UiLook.INK3, 0.4))
	var top := pen.hand_lines(UiLook.block(job[2], NOTE_W - 24, 14), x + 12, y + 41, UiLook.INK3, 14, 17) + 5
	for k in 2:
		var ink := Color("2f6a5f") if k == 0 else UiLook.RED0
		pen.box(x + 12, top + 3, 7, 7, ink)
		pen.box(x + 13, top + 6, 5, 1, tone)
		if k == 0:
			pen.box(x + 15, top + 4, 1, 5, tone)
		top = pen.hand_lines(UiLook.block(job[3 + k], NOTE_W - 38, 14), x + 24, top, ink, 14, 17) + 4
	if done:
		pen.icon_mid("ui_magnet%d" % (i % 2), x + NOTE_W / 2, y + 1)
		pen.tape(x + NOTE_W - 62, y + NOTE_H - 28, 54, 18, "red", 4)
		pen.text(Words.DUTY.done, x + NOTE_W - 48, y + NOTE_H - 25, UiLook.PAPER)
	else:
		pen.icon_mid("ui_magnet2", x + NOTE_W / 2, y + 1)
