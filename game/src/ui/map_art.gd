class_name UiMapArt
extends RefCounted
## The campus plan as somebody with coloured pencils would draw it, made from the tiles the game
## itself walks on, so it cannot be wrong. Painting takes a moment and is done once, on another
## thread, while the first scene is loading; opening the map only shows the result.
##
## A picture per storey: on the upper ones the ground is pale and the storeys lie over their
## buildings, so a place never moves on the sheet when one leafs through them.

const FAR := 2                ## design pixels per tile on the whole plan
const NEAR := 4               ## and when looking closely
const LEVELS := 3
const PAGE := 212            ## tiles on one page

const FLOOR := {
	"g": "cbdcab", "a": "ddd6c6", "i": "eadfc6", "b": "eadfc6", "y": "e6dcc0", "c": "e9e2d0", "s": "d2ccc4", "r": "e8ad92", "q": "a5cbd9",
	"t": "fbf5e6", "k": "f7ecd3", "o": "f4ead2", "l": "ecdcc4", "n": "e3eef0", "p": "f8e9cb", "u": "dde9ea", "e": "e6e2ee", "f": "e8ecd9",
	"h": "f2d6a0", "j": "dfe3ea", "w": "e9c48f", "W": "e9c48f", "z": "c0dde2", "m": "d9c0a0", "Y": "c9d38c", "d": "fbf5e6",
}
const TREES := {"palm": 0, "royal_palm": 0, "banyan": 2, "camphor": 2, "flame_tree": 1, "pine": 1}
const WALL := Color("5a5068")
const RIM := Color("2c2636")
const FACE := Color("cbbfae")
const HEDGE := Color("8fb078")
const DOOR := Color("c98236")

static var _task := -1
static var _img := {}         ## "level|scale" -> Image
static var _tex := {}


static func warm() -> void:
	if _task < 0 and _img.is_empty():
		_task = WorkerThreadPool.add_task(_bake.bind(Campus.shared()), false, "campus map")


static func sheet(level: int, scale: int) -> Texture2D:
	var key := "%d|%d" % [level, scale]
	if not _tex.has(key):
		if _img.is_empty():
			warm()
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
		_tex[key] = ImageTexture.create_from_image(_img[key])
	return _tex[key]


static func drop() -> void:
	## For tests: as if the program had just started.
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_img = {}
	_tex.clear()


static func size(campus: Campus) -> Vector2i:
	## The ground in tiles; everything below it on the sheet of tiles is an upper storey.
	return Vector2i(campus.regions[0].w, campus.regions[0].h)


static func page_of(x: float) -> int:
	## The sheet is folded into three: the campus, the dormitories, what lies behind them.
	return 0 if x <= 204.0 else (1 if x <= 325.0 else 2)


static func page_from(campus: Campus, page: int) -> int:
	## The first column of tiles on a page.
	return [0, 116, size(campus).x - PAGE][page]


static func _bake(campus: Campus) -> void:
	var out := {}
	for k: int in [FAR, NEAR]:
		var z := size(campus) * k
		var c := UiCanvas.new(z.x, z.y, 5)
		_tiles(c, campus, campus.regions[0], k)
		out["1|%d" % k] = c.img
		for level: int in [0] + range(2, LEVELS + 1):
			var d := UiCanvas.new(z.x, z.y, 6)
			d.img.copy_from(c.img)
			d.wash(0, 0, z.x, z.y, Color(UiLook.PAPER, 0.62))
			for q: Dictionary in campus.regions:
				if int(q.level) == level:
					_tiles(d, campus, q, k)
			out["%d|%d" % [level, k]] = d.img
	_img = out


static func _tiles(c: UiCanvas, campus: Campus, q: Dictionary, k: int) -> void:
	## One region of tiles, put where it lies over the ground.
	var from := Vector2i(q.x, q.y)
	var many := Vector2i(q.w, q.h)
	var to := Vector2i(int(q.over[0]), int(q.over[1]))
	var w := campus.w
	var tone := {}
	for ch: String in FLOOR:
		tone[ch] = Color(FLOOR[ch])
	for y in many.y:
		var row: String = campus.floor_ch[from.y + y]
		var x := 0
		while x < many.x:              # equal tiles in a row are one stroke
			var i := (from.y + y) * w + from.x + x
			var col := _tone(campus.cells[i], row[from.x + x], campus.roof[i], tone)
			if q != campus.regions[0] and _lump(campus, q, i, x, y):
				x += 1
				continue
			var n := 1
			while x + n < many.x and _tone(campus.cells[i + n], row[from.x + x + n], campus.roof[i + n], tone) == col and not (col == WALL and q != campus.regions[0]):
				n += 1
			if col.a > 0.0:
				c.rect((to.x + x) * k, (to.y + y) * k, n * k, k, col)
			x += n
	# pencil strokes on lawns and water, a line where one ground meets another
	var line := Color("b5a98f")
	for y in many.y:
		var row: String = campus.floor_ch[from.y + y]
		var next: String = campus.floor_ch[from.y + y + 1] if y + 1 < many.y else row
		for x in many.x:
			var ch := row[from.x + x]
			var at := Vector2i(to.x + x, to.y + y) * k
			var i := (from.y + y) * w + from.x + x
			if ch == "g" and c.rng.randf() < 0.16:
				c.rect(at.x, at.y + 1, 1, k / 2, Color("a9c388"))
				if k > 2:
					c.rect(at.x + 2, at.y, 1, 2, Color("a9c388"))
			elif ch == "q" and c.rng.randf() < 0.3:
				c.rect(at.x, at.y + 1, k, 1, Color("d5e8ec"))
			elif ch == "r" and k > 2 and c.rng.randf() < 0.2:
				c.rect(at.x, at.y + 2, 3, 1, Color("d99a80"))
			if campus.cells[i] != Campus.FREE or campus.roof[i] == 1:
				continue
			if x + 1 < many.x and _ground(row[from.x + x + 1]) != _ground(ch) and campus.cells[i + 1] == Campus.FREE:
				c.rect(at.x + k - 1, at.y, 1, k, line)
			if y + 1 < many.y and _ground(next[from.x + x]) != _ground(ch) and campus.cells[i + w] == Campus.FREE:
				c.rect(at.x, at.y + k - 1, k, 1, line)
	# walls get an outline, so they stand up from the floor
	for y in many.y:
		for x in many.x:
			var i := (from.y + y) * w + from.x + x
			if not _solid(campus.cells[i]) or q != campus.regions[0] and _lump(campus, q, i, x, y):
				continue
			var at := Vector2i(to.x + x, to.y + y) * k
			if y + 1 >= many.y or not _solid(campus.cells[i + w]):
				c.rect(at.x, at.y + k - 1, k, 1, RIM)
			if k > 2:
				if y == 0 or not _solid(campus.cells[i - w]):
					c.rect(at.x, at.y, k, 1, RIM)
				if x == 0 or not _solid(campus.cells[i - 1]):
					c.rect(at.x, at.y, 1, k, RIM)
				if x + 1 >= many.x or not _solid(campus.cells[i + 1]):
					c.rect(at.x + k - 1, at.y, 1, k, RIM)
	var px := Rect2(from * 16, many * 16)
	var move := Vector2(to - from) * k
	var s := k / 16.0
	if k > 2:                          # desks, shelves and beds, only when looking closely
		for p: Dictionary in campus.data.props:
			if p.bw > 6 and p.bh > 3 and px.has_point(Vector2(p.x, p.y)) and not TREES.has(p.s):
				var r := Rect2i(Vector2i((Vector2(p.x - p.bw / 2.0, p.y - p.bh) * s + move).round()), Vector2i(maxi(2, int(p.bw * s)), maxi(2, int(p.bh * s))))
				c.rect(r.position.x, r.position.y, r.size.x, r.size.y, Color("b9a98c"))
				if r.size.x > 3 and r.size.y > 3:
					c.rect(r.position.x + 1, r.position.y + 1, r.size.x - 2, r.size.y - 2, Color("dccdae"))
	for d: Dictionary in campus.doors:
		var r := Rect2(d.rect[0], d.rect[1], d.rect[2], d.rect[3])
		if px.has_point(r.get_center()):
			var a := Vector2i((r.position * s + move).round())
			var b := Vector2i((r.size * s).round())
			c.rect(a.x, a.y, maxi(b.x, k / 2), maxi(b.y, k / 2), DOOR)
	for e: Dictionary in campus.stairs:
		for p: Vector2 in [e.a, e.b]:
			if px.has_point(p):
				var a := Vector2i((p * s + move).round())
				var n := k * 2
				c.rect(a.x - n / 2, a.y - n / 2, n, n, UiLook.PAPER)
				for j in range(0, n, 2):
					c.rect(a.x - n / 2, a.y - n / 2 + j, n, 1, UiLook.BLUE)
	for p: Dictionary in campus.data.props:
		if TREES.has(p.s) and px.has_point(Vector2(p.x, p.y)):
			_tree(c, Vector2(p.x, p.y - 8) * s + move, TREES[p.s], k)


static func _lump(campus: Campus, q: Dictionary, i: int, x: int, y: int) -> bool:
	## A tile of wall with nothing but wall around it: between two houses there is no storey at all.
	if campus.cells[i] != Campus.WALL:
		return false
	for dy: int in range(-1, 3):
		for dx: int in [-1, 0, 1]:
			if x + dx < 0 or x + dx >= int(q.w) or y + dy < 0 or y + dy >= int(q.h):
				continue
			if campus.cells[i + dy * campus.w + dx] != Campus.WALL:
				return false
	return true


static func _tree(c: UiCanvas, at: Vector2, kind: int, k: int) -> void:
	var r: float = [1.0, 1.4, 1.9][kind] * k
	c.disc(at.x + 1.0, at.y + 1.0, r, r * 0.9, Color("7f9a66"))
	c.disc(at.x, at.y, r, r * 0.9, Color("5f8a5a"))
	c.disc(at.x - r * 0.25, at.y - r * 0.25, r * 0.6, r * 0.5, Color("8db574"))


static func _tone(cell: int, ch: String, roof: int, tone: Dictionary) -> Color:
	match cell:
		Campus.WALL:
			return WALL
		Campus.FACE:
			return FACE
		Campus.GLASS:
			return Color("9fc0d6")
		Campus.VOID:
			return tone.get(ch, Color(0, 0, 0, 0))
	if tone.has(ch):
		return tone[ch]
	return Color("a99a86") if roof == 1 else HEDGE


static func _solid(cell: int) -> bool:
	return cell == Campus.WALL or cell == Campus.FACE or cell == Campus.GLASS


static func _ground(ch: String) -> int:
	return "gaiqrzmY".find(ch)
