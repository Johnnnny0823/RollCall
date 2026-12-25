extends UiBit
## Picking a lock: a small dial beside the locker. The needle goes round by itself and the key
## has to come down while it is inside the bright notch. The rules are in the simulation
## (Locks); this only shows where things stand, and what the last try did.

const R := 27                 ## outer radius
const WIDE := 94
const HIGH := 100

var rect := Rect2()           ## where it is now, output px; empty while hidden

var _k := {}                  ## the last known state of the lock
var _at := Vector2.ZERO
var _side := 1
var _new := true
var _word := ""
var _tone := "cream"
var _word_t := 99.0
var _good := 99.0             ## seconds since a pin gave way
var _bad := 99.0
var _snap := 99.0             ## seconds since the pick broke
var _done := 99.0
var _over := false            ## finished, only fading out


func clear() -> void:
	_k = {}
	_over = false
	_new = true
	_word_t = 99.0
	_good = 99.0
	_bad = 99.0
	_snap = 99.0
	_done = 99.0
	rect = Rect2()
	snap(0.0)


func hear(e: Dictionary) -> void:
	match String(e.e):
		"lock_start":
			_new = true
			_over = false
			_word_t = 99.0
			_good = 99.0
			_bad = 99.0
			_snap = 99.0
			_done = 99.0
		"lock_set":
			_good = 0.0
			_say(Words.LOCK.set, "yellow")
		"lock_miss":
			_bad = 0.0
			if e.get("broke", false):
				_snap = 0.0
				_k["left"] = int(e.get("left", 0))
				_say(Words.LOCK.broke if int(e.get("left", 0)) > 0 else Words.LOCK.none, "red")
			else:
				_say(Words.LOCK.miss, "red")
		"lock_open":
			_done = 0.0
			_good = 0.0
			_over = true
			_k["set"] = int(_k.get("pins", 0))
			_say(Words.LOCK.open, "yellow")
		"lock_stop":
			_over = true


func _say(s: String, tone: String) -> void:
	_word = s
	_tone = tone
	_word_t = 0.0


func box_of(list: Array[Rect2]) -> void:
	if shown > 0.3:
		list.append(rect)


func frame(w: World, view: Node, dt: float) -> void:
	var now: Variant = w.flags.get("lock")
	if now is Dictionary:
		_k = (now as Dictionary).duplicate()
		_over = false
	for q: String in ["_word_t", "_good", "_bad", "_snap", "_done"]:
		set(q, float(get(q)) + dt)
	var stay := _over and (_done < 0.75 or (_snap < 1.0 and _word_t < 1.0))
	want = 1.0 if now is Dictionary or stay else 0.0
	speed = 9.0 if want > 0.0 else 6.0
	fade(dt)
	if shown <= 0.0 or _k.is_empty():
		rect = Rect2()
		return
	_place(w, view)
	queue_redraw()                # the needle never rests


func _place(w: World, view: Node) -> void:
	var u := float(UiLook.u)
	var z := float(view.zoom()) / u
	var at: Vector2 = view.to_screen(Vector2(float(_k.get("x", 0.0)), float(_k.get("y", 0.0)))) / u
	var me: Vector2 = view.to_screen(w.player.pos) / u
	if _new:                      # on the far side of the locker from the player, once and for all
		_side = 1 if at.x >= me.x - 1.0 else -1
		_new = false
	var q := Vector2(at.x + _side * (15.0 * z + WIDE / 2.0 + 6.0), at.y - 20.0 * z - R)
	if q.x + WIDE / 2.0 > UiLook.size.x - 8 or q.x - WIDE / 2.0 < 8:
		_side = -_side
		q.x = at.x + _side * (15.0 * z + WIDE / 2.0 + 6.0)
	_at = q.clamp(Vector2(WIDE / 2.0 + 8, R + 14), Vector2(UiLook.size.x - WIDE / 2.0 - 8, UiLook.size.y - 82))
	var jolt := Vector2.ZERO
	if _bad < 0.28:
		jolt.x = sin(_bad * 75.0) * 3.5 * (1.0 - _bad / 0.28) * Settings.num("shake")
	put(_at.x + jolt.x, _at.y + jolt.y)
	rect = Rect2((_at - Vector2(WIDE / 2.0, R + 6)) * u, Vector2(WIDE, HIGH) * u)


static func _dial() -> UiCanvas:
	## The face of a padlock: brass rim, dark plate, a tick for every twelfth.
	var c := UiCanvas.new(R * 2 + 4, R * 2 + 6, 17)
	var m := R + 2.0
	c.disc(m, m + 2, R + 1, R + 1, Color(UiLook.INK, 0.45))
	c.disc(m, m, R + 1, R + 1, UiLook.INK)
	c.disc(m, m, R, R, Color("b37f55"))
	c.disc(m - 1, m - 1, R - 2, R - 2, Color("f0d09c"))
	c.disc(m, m, R - 2, R - 2, Color("d6a870"))
	c.disc(m, m, R - 4, R - 4, UiLook.INK)
	c.disc(m, m, R - 5, R - 5, UiLook.INK2)
	for i in 24:
		var d := Vector2.from_angle(i * TAU / 24.0)
		var p := Vector2(m, m) + d * (R - 7.5)
		c.rect(int(p.x), int(p.y), 1, 1, UiLook.INK4 if i % 2 == 0 else UiLook.INK3)
	c.disc(m, m, 10, 10, UiLook.INK)
	c.disc(m, m, 9, 9, UiLook.INK1)
	return c


func _draw() -> void:
	if _k.is_empty():
		return
	var pen := UiPen.new(self)
	var u := float(UiLook.u)
	pen.tex(UiLook.made("lockdial", func() -> Texture2D: return _dial().tex()), -R - 2, -R - 2)
	var gap := (float(_k.get("gap", 0.0)) - 0.25) * TAU
	var half := float(_k.get("width", 0.1)) * 0.5 * TAU
	var at := (float(_k.get("at", 0.0)) - 0.25) * TAU
	var in_it := absf(angle_difference(at, gap)) <= half
	var open := _done < 90.0
	if not open:
		var tone := UiLook.YELLOW if not in_it else Color("fff3c4")
		_arc(gap, half + 0.035, R - 4.5, 12.0, UiLook.INK, u)
		_arc(gap, half, R - 5.5, 13.0, tone, u)
	if _good < 0.35:
		_arc(0.0, PI, R - 5.5, 11.0, Color(UiLook.MINT1, 0.75 * (1.0 - _good / 0.35)), u)
	if _bad < 0.3:
		_arc(0.0, PI, R - 5.5, 11.0, Color(UiLook.RED, 0.6 * (1.0 - _bad / 0.3)), u)
	# the pick
	if _snap > 0.45 and not open:
		var d := Vector2.from_angle(at)
		var n := Vector2(-d.y, d.x)
		for q: Array in [[1.9, UiLook.INK], [0.75, UiLook.PAPER]]:
			var g: float = q[0]
			draw_colored_polygon(PackedVector2Array([(d * (R - 4.5 + g * 0.4)) * u, (d * 5.0 + n * (g + 0.4)) * u, (d * 5.0 - n * (g + 0.4)) * u]), q[1])
	elif not open:                # two halves of what was a pick
		var k := _snap / 0.45
		for s: float in [-1.0, 1.0]:
			var o := Vector2(s * (4.0 + 9.0 * k), -4.0 + 16.0 * k * k)
			var d := Vector2.from_angle(at + s * k * 2.2) * 6.0
			draw_line((o - d) * u, (o + d) * u, UiLook.INK, 3.0 * u)
			draw_line((o - d) * u, (o + d) * u, UiLook.PAPER, 1.4 * u)
	if open:
		pen.icon_mid("ui_tick", 0, 0, Color.WHITE, 1.0)
	else:
		var label := UiLook.key("use")
		pen.cap(label, -UiLook.cap_width(label) / 2, -8 + (1 if _good < 0.1 or _bad < 0.1 else 0))
	# what is done and what is left, on a strip of tape below
	var pins := int(_k.get("pins", 0))
	var y := R + 5
	var wide := maxi(56, pins * 9 + 48)
	var x0 := -wide / 2
	pen.tape(x0, y, wide, 17, "cream", 5)
	for i in pins:
		var x := x0 + 8 + i * 9
		var done := i < int(_k.get("set", 0))
		var up := 2 if done and i == int(_k.get("set", 0)) - 1 and _good < 0.12 else 0
		pen.box(x, y + 4 - up, 7, 9, UiLook.INK1)
		pen.box(x + 1, y + 5 - up, 5, 7, UiLook.GREEN if done else UiLook.PAPER2)
		pen.box(x + 1, y + 5 - up, 5, 2, UiLook.MINT1 if done else UiLook.PAPER)
	var z := UiLook.icon_size("ui_pick")
	var left := str(int(_k.get("left", 0)))
	pen.right(left, x0 + wide - 7, y + 3, UiLook.RED if _snap < 1.0 or int(_k.get("left", 0)) <= 1 else UiLook.INK1)
	pen.icon("ui_pick", x0 + wide - 9 - UiLook.width(left) - z.x, y + 8 - z.y / 2)
	if _word_t < 0.9:
		var w := UiLook.width(_word) + 14
		var a := clampf((0.9 - _word_t) * 5.0, 0.0, 1.0)
		pen.tape(-w / 2, y + 20, w, 17, _tone, 3, a)
		pen.middle(_word, 0, y + 23, Color((UiLook.TAPES[_tone] as Array)[3], a))


func _arc(mid: float, half: float, outer: float, inner: float, tone: Color, u: float) -> void:
	var n := maxi(3, int(half * 9.0))
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(Vector2.from_angle(mid - half + 2.0 * half * i / n) * outer * u)
	for i in range(n, -1, -1):
		pts.append(Vector2.from_angle(mid - half + 2.0 * half * i / n) * inner * u)
	if half >= PI - 0.01:         # a whole ring cannot be one polygon
		draw_arc(Vector2.ZERO, (outer + inner) * 0.5 * u, 0.0, TAU, 40, tone, (outer - inner) * u)
		return
	draw_colored_polygon(pts, tone)
