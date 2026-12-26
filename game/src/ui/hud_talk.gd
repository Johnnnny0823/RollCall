extends Node2D
## Subtitles. Two strips at most; the rest wait their turn, except a cry for help, which
## does not wait. Reading time follows the length of the line.

const URGENT := ["man_grabbed", "man_grabbed2", "man_hurt", "you_hurt", "cen_hurt", "cen_dont_chorus", "cen_hides", "you_evac",
	"you_crack", "you_knock_no", "cen_flee", "you_flee", "man_flee", "holding", "you_holds_cart"]
const FLOOR := 60          ## design px kept free under the lowest strip: hints and the remote live there
const MOST := 5            ## lines waiting; while the night runs fast they come quicker than anyone reads

var rows: Array[Strip] = []
var _queue: Array[Dictionary] = []
var _pool: Array[Strip] = []
var _mouth := Mouth.new()


class Strip extends UiBit:
	var who := ""
	var how := "near"          ## near, radio, pa
	var key := ""
	var lines := PackedStringArray()
	var box := Vector2i.ZERO
	var t := 0.0
	var life := 3.0
	var y := 0.0
	var out := 0               ## 0 on screen, otherwise 1 + compass step toward the speaker
	var tag_w := 0
	var called := ""           ## the name as the player knows it

	func load_line(d: Dictionary) -> void:
		who = d.who
		how = d.how
		key = d.key
		called = d.called
		t = 0.0
		out = 0
		measure()
		life = clampf(1.2 + 0.155 * Lines.say(key).length(), 2.0, 6.5)
		_said = ""

	func measure() -> void:
		tag_w = UiLook.width(called) + 12
		if how != "near":
			tag_w += UiLook.icon_size(_face()).x
		lines = UiLook.wrap(Lines.say(key), mini(UiLook.size.x - 60, 480) - tag_w - 34)
		var wide := 0
		for s in lines:
			wide = maxi(wide, UiLook.width(s))
		box = Vector2i(tag_w + wide + 20, 19 + (lines.size() - 1) * 14)

	func _face() -> String:
		return "ui_radio" if how == "radio" else "ui_snd_horn"

	func _draw() -> void:
		var pen := UiPen.new(self)
		var tone: Array = UiLook.TAPES[UiLook.tone_of(who)]
		var ink := UiLook.PAPER
		match how:
			"radio":
				ink = UiLook.MINT1
				_screen(pen, Color("16302e"), Color("6fa58c"))
			"pa":
				ink = Color("eef3ec")
				_screen(pen, Color("2c3444"), Color("9aa9b1"))
			_:
				pen.tape(0, 0, box.x, box.y, "black", key.length(), 0.93)
		pen.tape(-4, -3 if how == "near" else 1, tag_w, 17, UiLook.tone_of(who), 2)
		var x := 3
		if how != "near":
			var z := UiLook.icon_size(_face())
			pen.icon(_face(), 0, 9 - z.y / 2 - (1 if how == "radio" else 0))
			x = z.x + 3
		pen.text(called, x, 0 if how == "near" else 4, tone[3])
		pen.lines(lines, tag_w + 4, 4, ink, 14)
		if out > 0:
			var d := Vector2.from_angle((out - 1) * TAU / 16.0)
			pen.dart(-15 if d.x < 0.0 else box.x + 11, box.y * 0.5, d, tone[0], UiLook.INK, 6.5)

	func _screen(pen: UiPen, back: Color, line: Color) -> void:
		## Radio and loudspeaker: a small lit display instead of tape.
		back.a = 0.95
		pen.box(1, 0, box.x - 2, box.y, back)
		pen.box(0, 1, box.x, box.y - 2, back)
		pen.edge(0, 0, box.x, box.y, Color(line, 0.55))
		for i in range(3, box.y - 2, 3):
			pen.box(2, i, box.x - 4, 1, Color(line, 0.07))
		for i in 5:
			pen.box(box.x - 13 + i * 2, box.y - 4 - i, 1, 1 + i, Color(line, 0.8))


class Mouth extends UiBit:
	## A small mark over whoever is speaking, when they are in the picture.
	func _draw() -> void:
		var pen := UiPen.new(self)
		pen.icon_mid("ui_snd_voice", 0, 0)


func _ready() -> void:
	add_child(_mouth)
	_mouth.snap(0.0)


func clear() -> void:
	_queue.clear()
	for r in rows:
		_pool.append(r)
		r.snap(0.0)
	rows.clear()
	_mouth.snap(0.0)


func hear(who: String, key: String, how: String, called := "") -> void:
	if not Lines.SAY.has(key):          # a key is nothing to read
		return
	for r in rows:
		if r.key == key and r.who == who:
			r.t = minf(r.t, 0.6)
			return
	for q in _queue:
		if q.key == key and q.who == who:
			return
	var d := {"who": who, "key": key, "how": how, "wait": 0.0, "called": called if called != "" else Words.name_of(who)}
	if key in URGENT:
		_queue.push_front(d)
		if rows.size() >= 2:      # make room now
			rows[0].life = minf(rows[0].life, rows[0].t)
	else:
		_queue.append(d)
	if _queue.size() > MOST:
		for i in _queue.size():
			if not _queue[i].key in URGENT:
				_queue.remove_at(i)
				break


func waiting() -> int:
	return _queue.size()


func box_of(list: Array[Rect2]) -> void:
	for r in rows:
		if r.shown > 0.3:
			list.append(Rect2(r.position, Vector2(r.box) * UiLook.u))


func frame(w: World, view: Node, dt: float, corner := Vector2i(0, 9999)) -> void:
	## While the picture is somewhere else, what was being said at home waits.
	var here := 0.0 if w.flags.has("cut") else 1.0
	modulate.a = move_toward(modulate.a, here, dt * 6.0)
	if here == 0.0:
		return
	for q in _queue:
		q.wait += dt
	var i := 0
	while i < rows.size():
		var r := rows[i]
		r.t += dt
		var enough := r.life if _queue.is_empty() else r.life * 0.72
		r.want = 1.0 if r.t < enough else 0.0
		r.speed = 9.0 if r.want > 0.5 else 5.0
		r.fade(dt)
		if r.want == 0.0 and r.shown <= 0.0:
			_pool.append(r)
			rows.remove_at(i)
			continue
		i += 1
	if not _queue.is_empty() and rows.size() < 2:
		_open(_queue.pop_front())
	var foot := UiLook.size.y - FLOOR
	for k in range(rows.size() - 1, -1, -1):
		var r := rows[k]
		if r.says("%s %d" % [r.key, r.out]):
			r.measure()
		if (UiLook.size.x - r.box.x) / 2 - 24 < corner.x:      # a long one goes above the bars in the corner
			foot = mini(foot, corner.y)
		var goal := float(foot - r.box.y)
		r.y = goal if r.y <= 0.0 else move_toward(r.y, goal, dt * 160.0)
		r.put((UiLook.size.x - r.box.x) / 2, r.y)
		foot -= r.box.y + 4
	_point(w, view, dt)


func _open(d: Dictionary) -> void:
	var r: Strip
	if _pool.is_empty():
		r = Strip.new()
		add_child(r)
	else:
		r = _pool.pop_back()
	r.load_line(d)
	r.y = 0.0
	r.shown = 0.0
	rows.append(r)


func _point(w: World, view: Node, dt: float) -> void:
	## Arrows for voices from outside the picture, a mark over those inside it.
	var win := Vector2(UiLook.size) * UiLook.u
	_mouth.want = 0.0
	for r in rows:
		var b := w.person(r.who)
		if b == null or b == w.player:
			r.out = 0
			continue
		var at: Vector2 = view.to_screen(b.pos - Vector2(0, 20))
		if Rect2(Vector2.ZERO, win).grow(-6.0 * UiLook.u).has_point(at):
			r.out = 0
			if r.want > 0.5:
				_mouth.want = 1.0
				_mouth.says("on")
				_mouth.position = (view.to_screen(b.pos - Vector2(-8, 48)) as Vector2).round()
		else:
			var d := b.pos - w.player.pos
			r.out = 1 + posmod(int(round(d.angle() / TAU * 16.0)), 16)
	_mouth.fade(dt)
