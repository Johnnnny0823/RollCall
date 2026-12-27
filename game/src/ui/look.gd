class_name UiLook
extends RefCounted
## The shared look of the interface: colours, fonts, sprites, key names and the grid.
## One design pixel is `u` output pixels (2 at 1280x720, 3 at 1920x1080), so objects keep
## the chunky grid of the world while every glyph is rendered at its real size.

const INK := Color("17131f")
const INK1 := Color("241d2d")
const INK2 := Color("372f40")
const INK3 := Color("51475a")
const INK4 := Color("716676")
const PAPER := Color("f8f1de")
const PAPER1 := Color("ebe1c8")
const PAPER2 := Color("d2c6ac")
const PAPER3 := Color("b4a893")
const RED := Color("c43c40")
const RED0 := Color("8c2536")
const BLUE := Color("30446a")
const BLUE1 := Color("4a6791")
const YELLOW := Color("fad676")
const ORANGE := Color("ef7a30")
const ORANGE1 := Color("fba44c")
const MINT := Color("a6d3ae")
const MINT1 := Color("d6efcb")
const GREEN := Color("2f6a5f")
const GREEN0 := Color("1f4746")
const CHALK := Color("ebe7d6")
const CHALK1 := Color("a3c0b0")

## base, light edge, dark edge, writing
const TAPES := {
	"cream": [Color("f0dfb0"), Color("fff3d0"), Color("c9ad78"), INK1],
	"black": [Color("241d2d"), Color("3f3649"), Color("17131f"), PAPER],
	"yellow": [Color("fad676"), Color("fff0b4"), Color("c98236"), INK1],
	"red": [Color("c43c40"), Color("e56a58"), Color("8c2536"), PAPER],
	"cen": [Color("86a9cc"), Color("b4d0e2"), Color("4a6791"), INK1],
	"you": [Color("7fc3a2"), Color("b4dfbb"), Color("3f7f6b"), INK1],
	"yang": [Color("c3b1e6"), Color("e6dcf7"), Color("7a66a8"), INK1],
	"man": [Color("f2c88e"), Color("ffe6bd"), Color("b37f55"), INK1],
	"player": [Color("fba44c"), Color("ffd08a"), Color("c94c28"), INK1],
	"pa": [Color("b9c5c8"), Color("e2e8e2"), Color("6d7d8d"), INK1],
	"guard": [Color("9cc3d8"), Color("cfe6ee"), Color("5b8099"), INK1],
	"girl": [Color("f3d25c"), Color("fff0a8"), Color("bd8f2c"), INK1],
	"zhe": [Color("c96f5a"), Color("ea9c80"), Color("8a3f3c"), PAPER],
	"stu_a": [Color("a44a5c"), Color("cf7480"), Color("6d2b41"), PAPER],
	"suit": [Color("6c7186"), Color("979db0"), Color("3f4358"), PAPER],
	"stu_b": [Color("e4e6df"), Color("fbfbf3"), Color("a3aaae"), INK1],
	"stu_c": [Color("a79fb8"), Color("cdc6d8"), Color("6d6580"), INK1],
	"voice": [Color("3b3346"), Color("574c64"), Color("17131f"), PAPER],
}

const KEYS := {
	"move_up": "W", "move_down": "S", "move_left": "A", "move_right": "D", "run": "Shift", "sneak": "Ctrl", "use": "E",
	"strike": "左鍵", "shove": "V", "bag": "B", "heal": "H", "throw": "右鍵", "call": "Q", "remote": "空白鍵", "volume_up": "滾輪上", "volume_down": "滾輪下",
	"rotate": "R", "next_target": "F", "drop": "G", "book": "Tab", "map": "M", "tasks": "J", "pause": "Esc", "dev_overlay": "F3", "quick_save": "F5",
}

static var u := 2
static var size := Vector2i(640, 360)   ## the window in design pixels
static var stamp := 1                   ## goes up when things already on screen must be redrawn

static var _pix: FontFile
static var _pen: FontFile
static var _spr := {}
static var _names := {}
static var _made := {}
static var _wraps := {}
static var _wired := false


static func fit(window: Vector2) -> bool:
	## Choose the grid for this window. The small allowance keeps a 1280x700 client area
	## (title bar, taskbar) from dropping to half size.
	if not _wired:
		_wired = true
		Settings.changed.connect(_relabel)
	var n := maxi(1, int(minf(window.x / 640.0, window.y / 360.0) + 0.07))
	var d := Vector2i(int(window.x) / n, int(window.y) / n)
	if n == u and d == size:
		return false
	u = n
	size = d
	stamp += 1
	_wraps.clear()
	return true


static func _relabel() -> void:
	_names.clear()
	stamp += 1


# --------------------------------------------------------------------------
# Type
# --------------------------------------------------------------------------
static func pix() -> FontFile:
	## Cubic 11: a pixel font, crisp only at multiples of 12 with every kind of smoothing off.
	if _pix == null:
		_pix = (load("res://assets/fonts/Cubic11.ttf") as FontFile).duplicate()
		_pix.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_pix.hinting = TextServer.HINTING_NONE
		_pix.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return _pix


static func pen() -> FontFile:
	## Iansui, for anything a person wrote by hand.
	if _pen == null:
		_pen = (load("res://assets/fonts/Iansui-Regular.ttf") as FontFile).duplicate()
		_pen.hinting = TextServer.HINTING_NONE
		_pen.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return _pen


static func width(s: String, k := 1) -> int:
	## Width of pixel type in design pixels.
	return int(ceil(pix().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12 * k * u).x / u))


static func hand_width(s: String, px := 14) -> int:
	return int(ceil(pen().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px * u).x / u))


const NO_START := "，。、；：？！）」』】…—・％%,.!?:;)"
const NO_END := "（「『【("
const PAUSE := "，。、；：！？」）　"    ## a line may well end after these


static func wrap(s: String, room: int, px := 0, k := 1) -> PackedStringArray:
	## Break Chinese text at any character, but never leave punctuation at the start of a
	## line or an opening bracket at the end. px > 0 measures handwriting. Remembered,
	## because panels ask for the same lines every frame.
	var tag := "%d %d %d|%s" % [room, px, k, s]
	if not _wraps.has(tag):
		_wraps[tag] = _break(s, room, px, k)
	return _wraps[tag]


static func block(s: String, room: int, px := 0, k := 1) -> PackedStringArray:
	## For short pieces of text: as few lines as wrap would need, about equally long, broken
	## where a reader would pause. "|" in the text marks a good place inside a sentence.
	var tag := "b%d %d %d|%s" % [room, px, k, s]
	if not _wraps.has(tag):
		var out := PackedStringArray()
		for part in s.split("\n"):
			out.append_array(_even(part, room, px, k))
		_wraps[tag] = out
	return _wraps[tag]


static func roll(names: Array, room: int, px := 0) -> PackedStringArray:
	## "a、b、c" on as many lines as it takes, never broken inside a name.
	var tag := "r%d %d|%s" % [room, px, "、".join(names)]
	if not _wraps.has(tag):
		var out := PackedStringArray()
		var now := ""
		for i in names.size():
			var more: String = names[i] + ("、" if i < names.size() - 1 else "")
			var wide := width(now + more) if px == 0 else hand_width(now + more, px)
			if now != "" and wide > room:
				out.append(now)
				now = more
			else:
				now += more
		if now != "":
			out.append(now)
		_wraps[tag] = out
	return _wraps[tag]


static func _even(marked: String, room: int, px: int, k: int) -> PackedStringArray:
	var good := {}
	var s := ""
	for ch in marked:
		if ch == "|":
			good[s.length()] = true
		else:
			s += ch
	var least := _break(s, room, px, k).size()
	if least < 2:
		return PackedStringArray([s])
	var n := s.length()
	var x := PackedFloat32Array([0.0])
	for ch in s:
		x.append(x[-1] + (hand_width(ch, px) if px > 0 else width(ch, k)))
	for rows in range(least, least + 3):
		# best[r][j]: cheapest way to put the first j characters on r lines, and where the last began
		var best: Array[Dictionary] = [{0: [0.0, 0]}]
		for r in rows:
			var next := {}
			for i: int in best[r]:
				for j in range(i + 1, n + 1):
					if x[j] - x[i] > room:
						break
					var off := (x[j] - x[i] - x[n] / rows) / room
					var cost: float = best[r][i][0] + off * off * 4.5
					if j < n:
						if s[j] in NO_START or s[j - 1] in NO_END or (_latin(s[j]) and _latin(s[j - 1])):
							continue
						if not good.has(j):
							cost += _seam(s, j)
					if not next.has(j) or cost < next[j][0]:
						next[j] = [cost, i]
			best.append(next)
		if best[rows].has(n):
			var out := PackedStringArray()
			var j := n
			for r in range(rows, 0, -1):
				var i: int = best[r][j][1]
				out.insert(0, s.substr(i, j - i).strip_edges())
				j = i
			return out
	return _break(s, room, px, k)


static func _seam(s: String, j: int) -> float:
	## How much it hurts to break before character j.
	if s[j - 1] in PAUSE:
		return 0.0
	if s[j - 1] != " " and s[j] != " ":
		return 1.0
	var a := s[j - 2] if s[j - 1] == " " and j > 1 else s[j - 1]
	var b := s[j + 1] if s[j] == " " and j + 1 < s.length() else s[j]
	return 0.4 if _latin(a) and _latin(b) else 2.5       # "12 秒" belongs together


static func _latin(ch: String) -> bool:
	return ch.unicode_at(0) < 0x250 and ch != " "


static func _break(s: String, room: int, px: int, k: int) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for part in s.split("\n"):
		line = ""
		for i in part.length():
			var ch := part[i]
			var next := line + ch
			var wide := hand_width(next, px) if px > 0 else width(next, k)
			if wide <= room or line == "":
				line = next
				continue
			var carry := ""
			if ch in NO_START and line.length() > 1:
				carry = line.right(1)
				line = line.left(-1)
			elif _latin(ch) and _latin(line.right(1)):      # words and numbers stay whole
				var cut := line.length()
				while cut > 0 and _latin(line[cut - 1]):
					cut -= 1
				if cut > 0:
					carry = line.substr(cut)
					line = line.left(cut)
			while line.length() > 1 and line.right(1) in NO_END:
				carry = line.right(1) + carry
				line = line.left(-1)
			out.append(line.strip_edges(false, true))
			line = (carry + ch).strip_edges(true, false)
		out.append(line)
	return out


# --------------------------------------------------------------------------
# Keys
# --------------------------------------------------------------------------
static func key(action: String) -> String:
	if not _names.has(action):
		var s := ""
		if Settings.has_method("label"):
			s = String(Settings.call("label", action))
		else:
			s = KEYS.get(action, "")
		_names[action] = s if s != "" else "未設定"
	return _names[action]


static func parts(s: String, arg: Variant = "") -> Array:
	## Splits "按 {remote} 試音" into words and keys. {0} is replaced by arg, {move} is the
	## four walking keys and {volume} the pair that changes the volume.
	var out := []
	var rest := s.replace("{0}", str(arg))
	while true:
		var a := rest.find("{")
		var b := rest.find("}", a + 1)
		if a < 0 or b < 0:
			break
		var before := rest.left(a).strip_edges(false, true)
		if before != "":
			out.append(["t", before])
		var name := rest.substr(a + 1, b - a - 1)
		match name:
			"move":
				for k: String in ["move_up", "move_left", "move_down", "move_right"]:
					out.append(["k", k])
			"volume":
				if key("volume_up").contains("滾輪") and key("volume_down").contains("滾輪"):
					out.append(["i", "ui_wheel"])
				else:
					out.append(["k", "volume_up"])
					out.append(["k", "volume_down"])
			_:
				out.append(["k", name])
		rest = rest.substr(b + 1).strip_edges(true, false)
	if rest != "":
		out.append(["t", rest])
	return out


static func parts_width(list: Array) -> int:
	var x := 0
	for i in list.size():
		var p: Array = list[i]
		x += width(p[1]) if p[0] == "t" else (icon_size(p[1]).x if p[0] == "i" else cap_width(key(p[1])))
		if i < list.size() - 1:
			x += gap(list, i)
	return x


static func gap(list: Array, i: int) -> int:
	return 1 if list[i][0] == "k" and list[i + 1][0] == "k" else 4


static func mouse_icon(label: String) -> String:
	if label == "滾輪上":
		return "ui_wheel_up"
	if label == "滾輪下":
		return "ui_wheel_down"
	if label.contains("滾輪"):
		return "ui_wheel"
	if label.contains("左鍵"):
		return "ui_mouse_l"
	if label.contains("右鍵"):
		return "ui_mouse_r"
	return ""


static func cap_width(label: String) -> int:
	var m := mouse_icon(label)
	return icon_size(m).x if m != "" else maxi(15, width(label) + 8)


# --------------------------------------------------------------------------
# Sprites
# --------------------------------------------------------------------------
static func sprite(name: String) -> Array:
	## [texture, region] from the art sheets, or drawn by UiIcons while a sheet lacks it.
	if not _spr.has(name):
		var got := []
		for q: Array in [[Art.extras, "extra"], [Art.portraits, "portraits"], [Art.props, "props"], [Art.place, "place"]]:
			var d: Dictionary = q[0]
			var path := "res://assets/art/%s.png" % q[1]
			if d.has(name) and d[name] is Array and ResourceLoader.exists(path):
				var r: Array = d[name]
				got = [load(path), Rect2(r[0], r[1], r[2], r[3])]
				if q[1] == "place" and name.begins_with("item_"):      # packed with room to spare on two sides
					got[1] = Rect2(r[0], r[1], 24, 24)
				break
		if got.is_empty():
			var t := UiIcons.make(name)
			if t != null:
				got = [t, Rect2(Vector2.ZERO, t.get_size())]
		_spr[name] = got
	return _spr[name]


## People who speak once: whose portrait, or whose walking sprite, they are shown with.
const SAME_FACE := {"guard_day": "guard"}
const SAME_LOOK := {"runner_head": "c14", "go_head": "c27", "chess_head": "c24", "dance_head": "c25", "cheer": "cheer", "caller": "c17", "seven": "seven", "viewer": "c4", "sick206": "c21", "washer": "c24"}


static func portrait(who: String, mood: String) -> Array:
	## The face for a line of talk. A mood nobody has drawn falls back on the calm face, and a
	## person nobody has drawn on their walking sprite or a plain shape. Empty only for no name at all.
	who = SAME_FACE.get(who, who)
	for name: String in [who + "_" + mood, who + "_calm"]:
		if Art.portraits.has(name):
			return sprite(name)
	return sprite(who + "_calm") if who != "" else []


static func tone_of(who: String) -> String:
	return who if TAPES.has(who) else "cream"


static func has_sprite(name: String) -> bool:
	## True only for real art, not for the stand-ins.
	return Art.extras.has(name) or Art.portraits.has(name)


static func icon_size(name: String) -> Vector2i:
	var s := sprite(name)
	return Vector2i.ZERO if s.is_empty() else Vector2i((s[1] as Rect2).size)


static func made(tag: String, build: Callable) -> Texture2D:
	## Objects drawn in code are built once and kept.
	if not _made.has(tag):
		_made[tag] = build.call()
	return _made[tag]


# --------------------------------------------------------------------------
# Numbers that never change between frames
# --------------------------------------------------------------------------
static func rough(i: int, salt: int) -> int:
	## Cheap repeatable raggedness: 0, 1 or 2.
	return absi((i * 7349 + salt * 1933) ^ (i * i * 311 + salt * 71)) % 3
