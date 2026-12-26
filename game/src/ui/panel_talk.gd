extends UiPage
## People talking to each other: the faces, a torn notebook page with what is being said,
## and at the end, sometimes, what the player can answer. The world stands still meanwhile.
##
## Enter, E, the space bar or the left button first finish the line, then go on. Keeping one of
## them down runs through, but always stops at an answer. It ends with "end" or "say:<pick>".

const HIGH := 68
const ROWS := 2               ## lines of type on one page of the notebook
const STEP := 18
const SPEED := 46.0           ## characters a second
const BREATH := {"，": 0.10, "、": 0.08, "。": 0.20, "？": 0.20, "！": 0.16, "…": 0.14, "：": 0.10}
const GUARD := 0.35           ## an answer cannot be given by the key press that was meant for the line before
const CALM := 0.40            ## and never by somebody hammering on it
const HOLD := 0.38            ## how long a key has to be down before it runs through
const FAST := 0.075           ## then one page of text every so often
const K := 3                  ## a portrait pixel is this many design pixels
const FACE := 48 * K
const SUNK := 5 * K           ## how much of the shoulders is behind the page

var w: World
var who := ""
var pages: Array = []         ## {who, mood, rows}: one press of the key each
var page := 0
var answers: Array = []       ## [text, pick]

var _n := 0.0                 ## characters written so far
var _all := 0
var _rest := 0.0              ## pause after a comma or a full stop
var _full_t := 0.0            ## how long the line has been complete
var _since := 9.0             ## seconds since the key was last pressed
var _wide := 400
var _left := ""               ## who stands on either side
var _right := ""
var _hop := 1.0               ## 0..1 the speaker leaning in
var _down := false            ## the key has been let go since the page opened, so holding it means something
var _held := 0.0
var _tick := 0.0


func _init() -> void:
	ring = false
	linear = true


# --------------------------------------------------------------------------
# What is said
# --------------------------------------------------------------------------
func begin(id: String, args := {}) -> bool:
	## False when there is nothing to say, so nobody is left looking at an empty page.
	var list := Talks.lines(id)
	answers = Talks.choices(id)
	if list.is_empty() and answers.is_empty():
		return false
	if list.is_empty():
		list = [["player", "calm", "…"]]
	_measure()
	pages.clear()
	_left = ""
	_right = ""
	for q: Array in list:
		var rows := UiLook.wrap(fill(String(q[2]), args), _wide)
		for i in range(0, rows.size(), ROWS):
			pages.append({"who": String(q[0]), "mood": String(q[1]), "rows": rows.slice(i, i + ROWS), "text": q[2], "args": args})
	page = 0
	_down = false
	_start()
	return true


static func fill(s: String, args: Dictionary) -> String:
	## "{name}" is replaced by what the event brought along, "{use}" and the like by the key.
	for k: Variant in args:
		s = s.replace("{%s}" % k, str(args[k]))
	var a := s.find("{")
	while a >= 0:
		var b := s.find("}", a)
		if b < 0:
			break
		s = s.left(a) + UiLook.key(s.substr(a + 1, b - a - 1)) + s.substr(b + 1)
		a = s.find("{")
	return s


func _measure() -> void:
	var z := UiLook.size
	extent = Vector2i(mini(z.x - 20, 580), HIGH)
	_wide = extent.x - 24 - 84         # the key sits right of the last line


func _start() -> void:
	var q: Dictionary = pages[page]
	var other: bool = q.who == "player"
	if (_right if other else _left) != q.who or page == 0:
		_hop = 0.0
	if other:
		_right = q.who
	else:
		_left = q.who
	_n = 0.0
	_all = 0
	for s: String in q.rows:
		_all += s.length()
	_rest = 0.0
	_full_t = 0.0
	if t > 0.0:
		_refit()


func complete() -> bool:
	return _n >= _all


func asking_now() -> bool:
	return complete() and page == pages.size() - 1 and not answers.is_empty()


func forward() -> void:
	## One press of the key.
	if not complete():
		_n = _all
		_written()
	elif page < pages.size() - 1:
		page += 1
		_start()
	elif answers.is_empty() and live:
		chosen.emit("end")


func _written() -> void:
	_full_t = 0.0
	if asking_now():
		_refit()
		at = -1          # nothing is marked before the player has moved to it


# --------------------------------------------------------------------------
# Page
# --------------------------------------------------------------------------
func layout() -> void:
	var was := _wide
	_measure()
	if was != _wide and not pages.is_empty():
		_wrap_again()
	base = Vector2i((UiLook.size.x - extent.x) / 2, UiLook.size.y - HIGH - 10)
	if not asking_now():
		return
	var room := mini(300, extent.x - FACE - 40)
	var y := 0
	var list: Array = []
	for i in answers.size():
		var rows := UiLook.block(String(answers[i][0]), room - 40)
		var high := 9 + rows.size() * 15
		list.append([rows, high])
		y += high + 5
	y = -y - 10
	for i in answers.size():
		spot("say:" + String(answers[i][1]), extent.x - FACE - 12 - room, y, room, list[i][1], "answer", {"rows": list[i][0], "n": i + 1})
		y += int(list[i][1]) + 5


func _wrap_again() -> void:
	## The window changed: the same words on lines of another length, from the start of this one.
	var now: Dictionary = pages[page]
	var out: Array = []
	var seen := {}
	for q: Dictionary in pages:
		var tag := "%s|%s" % [q.who, q.text]
		if seen.get("last", "") == tag:
			continue
		seen.last = tag
		var rows := UiLook.wrap(fill(q.text, q.args), _wide)
		for i in range(0, rows.size(), ROWS):
			out.append({"who": q.who, "mood": q.mood, "rows": rows.slice(i, i + ROWS), "text": q.text, "args": q.args})
	pages = out
	page = 0
	for i in pages.size():
		if pages[i].text == now.text and pages[i].who == now.who:
			page = i
			break
	_all = 0
	for s: String in pages[page].rows:
		_all += s.length()
	_n = minf(_n, _all)


func tick(dt: float) -> void:
	_hop = minf(1.0, _hop + dt * 6.0)
	_since += dt
	if not live:
		return
	if w != null and w.flags.has("cut"):          # whoever is hurrying a scene hurries what is said in it
		_down = true
	if complete():
		_full_t += dt
	else:
		_type(dt)
	if not _pressed():
		_down = true
		_held = 0.0
		return
	if not _down or t < 0.05:
		return
	_held += dt
	_tick += dt
	if _held > HOLD and _tick > FAST and not asking_now():
		_tick = 0.0
		_n = _all
		_written()
		if not asking_now():
			forward()


func _type(dt: float) -> void:
	if _rest > 0.0:
		_rest -= dt
		return
	var was := int(_n)
	_n = minf(_all, _n + dt * SPEED)
	for i in range(was, int(_n)):
		var ch := _char(i)
		if BREATH.has(ch) and i < _all - 1:
			_n = i + 1.0
			_rest = BREATH[ch]
			break
	if complete():
		_written()


func _char(i: int) -> String:
	for s: String in pages[page].rows:
		if i < s.length():
			return s[i]
		i -= s.length()
	return ""


static func _pressed() -> bool:
	for k: Key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if Input.is_physical_key_pressed(k):
			return true
	return InputMap.has_action("use") and Input.is_action_pressed("use")


func handle(event: InputEvent) -> bool:
	var pick := asking_now()
	if event is InputEventMouseMotion:
		return super(event) if pick else true
	if event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT and b.pressed:
			if not pick:
				forward()
			elif _full_t > GUARD:
				return super(event)
		return true
	if not event is InputEventKey or not event.is_pressed():
		return false
	var k := event as InputEventKey
	if pick:
		var c := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		var n := c - KEY_1 if c >= KEY_1 and c <= KEY_9 else (c - KEY_KP_1 if c >= KEY_KP_1 and c <= KEY_KP_9 else -1)
		if n >= 0 and n < spots.size() and not k.echo and _full_t > GUARD:
			at = n
			press(spots[n])
			return true
		if _accepts(k):
			var hasty := _full_t <= GUARD or _since < CALM
			if k.echo:
				return true
			_since = 0.0
			if hasty:
				return true
			if at < 0:
				at = 0
				moved()
				return true
			return super(event)
		if at < 0 and _way(k).y != 0:
			at = spots.size() - 1 if _way(k).y < 0 else 0
			moved()
			return true
		if at < 0 and _way(k) != Vector2i.ZERO:
			return true
		return super(event)
	if _accepts(k):
		if not k.echo:
			_since = 0.0
			forward()
		return true
	return false


func back() -> bool:
	return false


# --------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------
func _draw() -> void:
	if pages.is_empty():
		return
	var pen := UiPen.new(self)
	var z := UiLook.size
	var q: Dictionary = pages[page]
	for i in 26:          # the picture sinks a little towards the page
		pen.box(-4, z.y - 208 + i * 8, z.x + 8, 8, Color(UiLook.INK, 0.62 * pow((i + 1) / 26.0, 1.4)))
	var x := base.x
	var y := base.y
	var mine: bool = q.who == "player"
	_face(pen, _left, q, x + 6, y, not mine)
	_face(pen, _right, q, x + extent.x - FACE - 6, y, mine)
	var dark: bool = q.who == "voice"
	pen.tex(UiLook.made("talk%d%s" % [extent.x, dark], func() -> Texture2D: return UiArt.torn(extent.x, HIGH, dark).tex()), x, y)
	# who
	var name := UiFacts.called(w, q.who)
	if q.who == "suit" and pages.slice(0, page + 1).any(func(a: Dictionary) -> bool: return a.who == "suit" and String(a.text).contains("姓" + Words.name_of("suit").left(1))):
		name = Words.name_of("suit")          # he has just said it
	var tone := UiLook.tone_of(q.who)
	var wide := UiLook.width(name) + 20
	var nx := x + extent.x - 16 - wide if mine else x + 16
	pen.tape(nx, y - 9, wide, 18, tone, 3 + name.length())
	pen.text(name, nx + 10, y - 6, (UiLook.TAPES[tone] as Array)[3])
	# what
	var left := int(_n)
	var top := y + 17
	var ink := UiLook.PAPER1 if dark else UiLook.INK1
	for s: String in q.rows:
		if left <= 0:
			break
		pen.text(s.left(left), x + 24, top, ink)
		left -= s.length()
		top += STEP
	if asking_now():
		for i in spots.size():
			_answer_strip(pen, spots[i], i)
		foot_at(pen)
	elif complete():
		_go_on(pen, x + extent.x - 14, y + HIGH - 20, dark)


func _face(pen: UiPen, id: String, q: Dictionary, x: int, y: int, talks: bool) -> void:
	if id == "":
		return
	var mood: String = q.mood if talks else _mood(id)
	var s := UiLook.portrait(id, mood)
	if s.is_empty():
		return
	var r: Rect2 = s[1]
	var up := 0.0
	if talks:
		up = sin(_hop * PI) * 4.0
	var tint := Color.WHITE if talks else Color(0.44, 0.42, 0.52)
	var o := Vector2(x, y - FACE + SUNK - up + (0 if talks else 6))
	var size := Vector2(minf(r.size.x, 48.0), minf(r.size.y, 48.0)) * K
	pen.c.draw_texture_rect_region(s[0], Rect2((o * pen.u).round(), size * pen.u), Rect2(r.position, size / K), tint)


func _mood(id: String) -> String:
	for i in range(page - 1, -1, -1):
		if pages[i].who == id:
			return pages[i].mood
	return "calm"


func _go_on(pen: UiPen, right: int, y: int, dark: bool) -> void:
	## The key that goes on, breathing.
	var a := 0.62 + 0.38 * sin(_full_t * 4.2 - 0.6)
	var wide := UiLook.cap_width(Words.TALK.go)
	var lift := 1 if a > 0.7 else 0
	pen.cap(Words.TALK.go, right - wide, y - lift)
	pen.arrow(right - wide - 11, y + 8, Vector2.DOWN if page == pages.size() - 1 else Vector2.RIGHT, Color(UiLook.RED if not dark else UiLook.YELLOW, 0.45 + 0.55 * a), Color(0, 0, 0, 0), 4.0)
	if page == 1 and pages.size() > 3:
		pen.right(Words.TALK.fast, right - wide - 20, y + 2, UiLook.INK4)


func _answer_strip(pen: UiPen, s: Dictionary, i: int) -> void:
	var k := clampf(_full_t * 7.0 - i * 0.6, 0.0, 1.0)
	if k <= 0.0:
		return
	var r: Rect2i = s.r
	var hot := i == at
	var x := r.position.x + int((1.0 - k) * 14.0) - (8 if hot else 0)
	var tone := "yellow" if hot else "cream"
	pen.box(x + 4, r.end.y, r.size.x - 6, 2, Color(UiLook.INK, 0.4))
	pen.tape(x, r.position.y, r.size.x, r.size.y, tone, 5 + i * 3, k)
	pen.cap(str(s.n), x + 9, r.position.y + (r.size.y - 15) / 2)
	pen.lines(s.rows, x + 32, r.position.y + 5, Color(UiLook.INK1, k), 15)
	if hot:
		pen.icon_mid("ui_magnet0", x - 6, r.position.y + r.size.y / 2)


func foot_at(pen: UiPen) -> void:
	## Key help inside the page: under it there is no room.
	var y := base.y + HIGH - 20
	var x := base.x + extent.x - 14
	for q: Array in [[Words.TALK.go, Words.MENU.yes]]:
		x -= UiLook.width(q[1])
		pen.text(q[1], x, y + 2, UiLook.INK3)
		x -= UiLook.cap_width(q[0]) + 4
		pen.cap(q[0], x, y)
		x -= 12
