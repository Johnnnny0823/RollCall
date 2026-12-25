extends UiBit
## Bottom right: the stage remote for the paired speaker. The whole song is on its display,
## so the chorus can be seen coming, and so can the moment the battery runs out.

const W := 170
const H := 46
const LCD_X := 6
const LCD_Y := 5
const BAR_X := 11             ## first pixel of the song
const PX := 4                 ## pixels per second of song

var _t := 99.0                ## since something about it changed
var _why := ""                ## complaint being shown
var _why_t := 0.0
var _press := 0.0
var _vol := -1
var _vol_t := 99.0

var _playing := false
var _song := 0.0
var _left := 0.0
var _has := false
var _mains := true
var _reach := 30.0


func clear() -> void:
	snap(0.0)
	_t = 99.0
	_why_t = 0.0
	_vol = -1


func complain(why: String) -> void:
	_why = why
	_why_t = 2.6
	_t = 0.0
	_press = 1.0


func poke() -> void:
	_t = 0.0
	_press = 1.0


func box_of(list: Array[Rect2]) -> void:
	if shown > 0.3:
		list.append(Rect2(position, Vector2(W, H) * UiLook.u))


func frame(w: World, dt: float) -> void:
	var sp := w.speaker()
	_t += dt
	_vol_t += dt
	_why_t = maxf(0.0, _why_t - dt)
	_press = maxf(0.0, _press - dt * 6.0)
	if sp.vol != _vol:
		_vol_t = 99.0 if _vol < 0 else 0.0
		_vol = sp.vol
	var night := w.phase == "night"
	var up := night or sp.playing or _why_t > 0.0 or (_t < 2.5 and w.phase == "day")
	want = 0.0
	if up:
		want = 1.0 if sp.playing or _why_t > 0.0 or _t < 8.0 or _vol_t < 3.0 else 0.72
	if shown <= 0.0 and want <= 0.0:
		fade(dt)
		return
	var b := w.battery_at("speaker")
	_mains = w.mains
	_has = b != null
	_left = b.charge if b != null else 0.0
	_playing = sp.playing
	_song = sp.song
	_reach = 30.0 if _mains else minf(30.0, sp.song + _left / float(Tune.VOLUME_DRAIN[sp.vol]))
	says("%s %d %d %s %d %d %s %d" % [_playing, int(_song * PX), int(ceil(_left)), _mains, sp.vol, int(_reach * PX), _why if _why_t > 0.0 else "", int(_song * 2.0) if _playing else 0])
	fade(dt)
	put(UiLook.size.x - 12 - W, UiLook.size.y - 10 - H + roundf(_press * 2.0))


func _draw() -> void:
	var pen := UiPen.new(self)
	# body
	pen.box(W - 15, -9, 5, 10, UiLook.INK)
	pen.box(W - 14, -8, 3, 10, UiLook.INK3)
	pen.box(1, 0, W - 2, H, UiLook.INK)
	pen.box(0, 1, W, H - 2, UiLook.INK)
	pen.box(1, 1, W - 2, H - 2, UiLook.INK2)
	pen.box(1, 1, W - 2, 1, UiLook.INK4)
	pen.box(1, H - 3, W - 2, 2, UiLook.INK1)
	# display
	var on := _playing or _why_t > 0.0
	var back := Color("24423c") if on else Color("1b302f")
	var lit := UiLook.MINT1 if on else UiLook.MINT
	pen.box(LCD_X, LCD_Y, W - 12, H - 11, UiLook.INK)
	pen.box(LCD_X + 1, LCD_Y + 1, W - 14, H - 13, back)
	# first line: state on the left, battery on the right
	var y := LCD_Y + 3
	var x := BAR_X
	if _why_t > 0.0:
		pen.text(Lines.WHY.get(_why, ""), x, y, UiLook.ORANGE1)
	else:
		if _playing:
			for i in 4:
				pen.box(x + i, y + 2 + i, 1, 8 - i * 2, lit)
		else:
			pen.box(x, y + 3, 5, 5, lit)
		pen.text(_state(), x + 9, y, UiLook.ORANGE1 if _playing and Tune.section(_song) == 2 else lit)
	var rx := W - 11
	if _mains:
		pen.right(Words.REMOTE.mains, rx, y, lit)
	elif _has:
		var ink := UiLook.ORANGE1 if _left <= 8.0 else lit
		rx -= pen.right(Words.fill(Words.REMOTE.sec, int(ceil(_left))), rx, y, ink) + 15
		pen.edge(rx, y + 2, 11, 7, ink)
		pen.box(rx + 11, y + 4, 1, 3, ink)
		pen.box(rx + 2, y + 4, clampi(int(ceil(_left / 30.0 * 7.0)), 1, 7), 3, ink)
	# the song: quiet parts low, the chorus tall and orange
	var by := LCD_Y + 31
	for i in 3:
		pen.box(W - 22 + i * 4, by - 3 - i * 3, 3, 3 + i * 3, lit if i <= _vol else Color(lit, 0.22))
	var now := int(_song * PX)
	var end := int(_reach * PX)
	for i in Tune.SONG.size():
		var q: Array = Tune.SONG[i]
		var x0 := int(q[1] * PX)
		var x1 := int(q[2] * PX)
		var tall: int = [4, 6, 12, 5][i]
		for k in range(x0, x1, 3):
			var h := tall - UiLook.rough(k, 3)
			var c := UiLook.ORANGE if i == 2 else lit
			if k >= end or (not _mains and not _has):
				c = Color(c, 0.24)
			elif k < now:
				c = Color(c, 0.5)
			pen.box(BAR_X + k, by - h, 2, h, c)
	if not _mains and _has and end < 120 and end > now:
		pen.box(BAR_X + end, by - 13, 1, 13, UiLook.RED)       # the battery dies here
	if _playing or _song > 0.05:
		pen.box(BAR_X + now - 1, by - 14, 3, 1, UiLook.PAPER)
		pen.box(BAR_X + now, by - 14, 1, 15, UiLook.PAPER)
	# chorus tag
	var cx := BAR_X + 13 * PX
	pen.box(cx, by + 1, 13 * PX - 1, 1, UiLook.ORANGE)


func _state() -> String:
	var r := Words.REMOTE
	if not _playing:
		if not _mains and not _has:
			return r.none
		return Words.fill(r.paused, Words.SECTION[Tune.section(_song)]) if _song > 0.4 else r.stopped
	var i := Tune.section(_song)
	if i < 2:
		return Words.fill(r.to_chorus, int(ceil(Tune.SONG[2][1] - _song)))
	if i == 2:
		return Words.fill(r.in_chorus, int(ceil(Tune.SONG[2][2] - _song)))
	return Words.SECTION[i]
