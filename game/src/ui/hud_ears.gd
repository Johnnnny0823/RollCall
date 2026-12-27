extends Node2D
## What a muted player would miss: where a sound came from, what it was and how strong it
## still is here. Repeats feed one mark, and at most a handful are up at once.

const MOST := 4
## icon, weight (higher pushes others out), seconds on screen, also shown when the source is in view
const KIND := {
	"crash": ["ui_snd_bang", 9, 2.6, true], "bang": ["ui_snd_bang", 7, 1.9, true], "scratch": ["ui_snd_door", 5, 1.9, true],
	"horn": ["ui_snd_horn", 6, 2.0, true], "can": ["ui_snd_can", 6, 1.7, true], "knock": ["ui_snd_door", 4, 1.4, true], "slap": ["ui_snd_door", 5, 1.6, true],
	"door": ["ui_snd_door", 3, 1.3, false], "voice": ["ui_snd_voice", 3, 1.4, false], "bump": ["ui_snd_cart", 2, 1.2, false],
	"cart": ["ui_snd_cart", 2, 1.4, false], "table": ["ui_snd_cart", 2, 1.4, false], "run": ["ui_snd_step", 2, 1.3, false],
	"step": ["ui_snd_step", 1, 1.3, false], "song": ["ui_snd_song", 4, 1.6, false], "siren": ["ui_snd_horn", 8, 3.2, true],
	"phone": ["phone1", 3, 2.4, true], "growl": ["snd_growl", 6, 1.8, true], "cook": ["snd_cook", 3, 1.6, true],
	"hit": ["ui_snd_bang", 4, 1.3, false], "fall": ["ui_snd_bang", 4, 1.4, true], "ring": ["ui_snd_can", 7, 1.7, true],
	"boom": ["ui_snd_song", 7, 1.9, true], "mega": ["ui_snd_voice", 8, 2.0, true], "fan": ["ui_snd_cart", 5, 1.9, true],
	"scream": ["ui_snd_scream", 8, 1.8, false], "bell": ["ui_snd_bell", 7, 3.0, true], "toll": ["ui_snd_bell", 8, 3.0, true], "beep": ["phone1", 6, 1.8, true], "odd": ["ui_ear", 7, 2.6, true],
	"alarm": ["ui_snd_car", 8, 1.9, true], "wail": ["ui_snd_scream", 8, 2.2, true], "baby": ["ui_snd_baby", 8, 2.6, true], "spray": ["ui_snd_step", 1, 1.0, false],
}

var marks: Array[Mark] = []
var keep: Array[Rect2] = []      ## design px: taken by something that came first
var _pool: Array[Mark] = []


class Mark extends UiBit:
	var kind := ""
	var word := ""
	var at := Vector2.ZERO      ## source, world px
	var far := 0.0              ## 1..3 how strong it still is
	var t := 0.0
	var life := 1.5
	var age := 0.0              ## how long this same sound has been going on
	var weight := 1
	var side := 0               ## 0 in the picture, 1 left, 2 right, 3 top, 4 bottom
	var turn := 0
	var span := 40
	var jolt := 0.0

	func _draw() -> void:
		var pen := UiPen.new(self)
		var icons := Settings.on("sound_icons")
		var words := Settings.on("captions")
		var hot := weight >= 6 or far >= 3.0
		var back := UiLook.INK1
		back.a = 0.86
		var rim := UiLook.ORANGE if hot else UiLook.INK4
		var x0 := -span / 2
		pen.box(x0 + 1, -9, span - 2, 18, back)
		pen.box(x0, -8, span, 16, back)
		pen.box(x0 + 1, 8, span - 2, 1, rim)
		var x := x0 + 4
		if icons:
			pen.icon_mid(KIND[kind][0], x + 6, 0)
			x += 15
		if words:
			pen.text(word, x, -6, UiLook.PAPER)
			x += UiLook.width(word) + 3
		for i in 3:      # strength
			pen.box(x + i * 3, 4 - i * 3 - 2, 2, 3 + i * 3, rim if i < int(far) else UiLook.INK3)
		if side > 0:
			var d := Vector2.from_angle(turn * TAU / 16.0)
			var c := Vector2(0, 0)
			match side:
				1: c = Vector2(x0 - 9, 0)
				2: c = Vector2(x0 + span + 9, 0)
				3: c = Vector2(0, -18)
				4: c = Vector2(0, 19)
			pen.dart(c.x, c.y, d, UiLook.YELLOW if hot else UiLook.PAPER1, UiLook.INK, 6.0)

	func measure() -> void:
		span = 8 + 10 + (15 if Settings.on("sound_icons") else 0) + (UiLook.width(word) + 3 if Settings.on("captions") else 0)


func clear() -> void:
	for m in marks:
		m.snap(0.0)
		_pool.append(m)
	marks.clear()


func box_of(list: Array[Rect2]) -> void:
	for m in marks:
		if m.shown > 0.3:
			list.append(Rect2(m.position - Vector2(m.span / 2.0, 11.0) * UiLook.u, Vector2(m.span, 22) * UiLook.u))


func hear(w: World, view: Node, kind: String, at: Vector2, level: float, src: String) -> void:
	if level < 0.7 or not KIND.has(kind):
		return
	if src == "player" and not kind in ["can", "ring", "boom", "mega"]:
		return          # their own hands and feet are no news
	if kind == "baby" and w.player.cradle:
		return          # in their own arms; the face in the corner says it
	if not Settings.on("captions") and not Settings.on("sound_icons"):
		return
	if w.campus.region_of(at) != w.campus.region_of(w.player.pos):
		at = w.campus.under(at)          # another storey is somewhere else on the sheet, but over or under here
	var seen := _in_view(view, at)
	var spec: Array = KIND[kind]
	if seen and not spec[3]:
		return
	if kind == "can" and src == "player" and seen and w.sees(w.player.pos, at, false):
		return
	var word: String = Words.HEARD.get(kind, "")
	if kind == "song":
		word = Words.SECTION[Tune.section(w.speaker().song)]
	var far := 3.0 if level > 11.0 else (2.0 if level > 4.0 else 1.0)
	var group := _family(kind)
	for m in marks:
		if _family(m.kind) == group and (m.at.distance_to(at) < (640.0 if kind == "alarm" else 110.0) or group == "song"):
			m.at = m.at.lerp(at, 0.5)
			if spec[1] >= m.weight:
				m.kind = kind
				m.weight = spec[1]
				m.word = word
			m.far = maxf(far, m.far) if m.t < 0.7 else far
			m.t = 0.0
			m.jolt = 1.0 if m.age < 4.0 or m.weight >= 6 else 0.0
			return
	if marks.size() >= MOST:
		var low: Mark = marks[0]
		for m in marks:
			if m.weight < low.weight or (m.weight == low.weight and m.t > low.t):
				low = m
		if low.weight > spec[1]:
			return
		marks.erase(low)
		low.snap(0.0)
		_pool.append(low)
	var n: Mark
	if _pool.is_empty():
		n = Mark.new()
		add_child(n)
	else:
		n = _pool.pop_back()
	n.kind = kind
	n.word = word
	n.at = at
	n.far = far
	n.t = 0.0
	n.age = 0.0
	n.life = spec[2]
	n.weight = spec[1]
	n.side = -1
	n.jolt = 1.0
	n.shown = 0.0
	marks.append(n)


static func _family(kind: String) -> String:
	match kind:
		"scratch", "bang", "crash":
			return "bang"
		"step", "run":
			return "step"
		"cart", "bump", "table":
			return "cart"
	return kind


static func _in_view(view: Node, at: Vector2) -> bool:
	var q: Vector2 = view.to_screen(at)
	return Rect2(Vector2.ZERO, Vector2(UiLook.size) * UiLook.u).grow(-10.0 * UiLook.u).has_point(q)


func frame(w: World, view: Node, dt: float) -> void:
	var i := 0
	while i < marks.size():
		var m := marks[i]
		m.t += dt
		m.age += dt
		m.want = 0.0 if m.t > m.life else (1.0 if m.age < 5.0 or m.weight >= 6 else 0.55)
		m.speed = 9.0 if m.want > 0.0 else 3.0
		m.fade(dt)
		if m.want == 0.0 and m.shown <= 0.0:
			_pool.append(m)
			marks.remove_at(i)
			continue
		i += 1
	_lay_out(w, view, dt)


func _lay_out(w: World, view: Node, dt: float) -> void:
	if marks.is_empty():
		return
	var u := float(UiLook.u)
	var win := Vector2(UiLook.size)
	var room := Rect2(12, 40, win.x - 24, win.y - 40 - 84)      # clear of clock, hands, remote and subtitles
	var me: Vector2 = view.to_screen(w.player.pos) / u
	var used: Array[Rect2] = keep.duplicate()
	var people := _people(w, view, u)
	for m in marks:
		var q: Vector2 = view.to_screen(m.at) / u
		var side := 0
		var p := q - Vector2(0, 30)
		if not Rect2(Vector2.ZERO, win).grow(-10.0).has_point(q):
			var c := me.clamp(room.position, room.end)
			var d := q - c
			var tx := INF if absf(d.x) < 0.01 else ((room.end.x if d.x > 0.0 else room.position.x) - c.x) / d.x
			var ty := INF if absf(d.y) < 0.01 else ((room.end.y if d.y > 0.0 else room.position.y) - c.y) / d.y
			p = c + d * clampf(minf(tx, ty), 0.0, 1.0)
			side = (2 if d.x > 0.0 else 1) if tx < ty else (4 if d.y > 0.0 else 3)
		m.jolt = maxf(0.0, m.jolt - dt * 5.0)
		var turn := posmod(int(round((q - me).angle() / TAU * 16.0)), 16)
		if m.says("%s %s %d %d %d" % [m.kind, m.word, int(m.far), side, turn if side > 0 else 0]):
			m.measure()
			m.side = side
			m.turn = turn
		var half := m.span / 2.0 + (18.0 if side in [1, 2] else 0.0)
		p.x = clampf(p.x, room.position.x + half, room.end.x - half)
		p.y = clampf(p.y, room.position.y + (26.0 if side == 3 else 10.0), room.end.y - (28.0 if side == 4 else 10.0))
		var r := Rect2(p - Vector2(half, 11.0), Vector2(half * 2.0, 22.0))
		if side == 0:    # above whoever is standing there, never across a fight
			for k in people.size():
				var top := INF
				for o in people:
					if o.intersects(r):
						top = minf(top, o.position.y)
				if top == INF:
					break
				r.position.y = top - 23.0
			r.position.y = maxf(r.position.y, room.position.y)
		for k in 4:      # two marks on one edge sit under each other
			var hit := false
			for o in used:
				if o.intersects(r):
					r.position.y = o.end.y + 1.0 if side > 0 and o.end.y + 23.0 < room.end.y else o.position.y - 23.0
					hit = true
			if not hit:
				break
		used.append(r)
		p.y = r.position.y + 11.0
		if m.jolt > 0.0 and side in [1, 2]:
			p.x += m.jolt * 3.0 * (1.0 if side == 1 else -1.0)
		m.put(p.x, p.y)


static func _people(w: World, view: Node, u: float) -> Array[Rect2]:
	## Where the player and everyone within reach of them stands on the screen.
	var out: Array[Rect2] = []
	var who: Array = [w.player]
	who.append_array(w.mates.values())
	who.append_array(w.sick)
	var k: float = (view.to_screen(Vector2(16, 0)).x - view.to_screen(Vector2.ZERO).x) / 16.0 / u
	for b: Body in who:
		if b.pos.distance_to(w.player.pos) > 64.0 or b is Sick and (b as Sick).delay > 0.0:
			continue
		var q: Vector2 = view.to_screen(b.pos) / u
		out.append(Rect2(q.x - 10.0 * k, q.y - 38.0 * k, 20.0 * k, 41.0 * k))
	return out
