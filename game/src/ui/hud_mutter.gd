extends Node2D
## What people say to themselves, over their own heads. Nobody has to read it: it fades by
## itself, follows whoever said it and hides when the player could not see their face.
## Muttering is small and pale, wailing trembles, a scream is large, red and short.

const MOST := 6               ## with hundreds of people about; screams first, then whoever is nearest
const HEAD := 43.0            ## world px from the feet to just over the hair
const LOOK_EVERY := 0.12

var bits: Array[Say] = []
var _pool: Array[Say] = []


class Say extends UiBit:
	var who := ""
	var tone := "mutter"
	var text := ""
	var body: Body
	var t := 0.0
	var life := 2.0
	var wide := 0
	var high := 17
	var glance := 0.0          ## seconds until the line of sight is tried again
	var clear_view := true
	var through := false       ## it comes through a door, so nobody has to be seen
	var lift := 0.0
	var beat := 0

	func load_line(id: String, words: String, how: String) -> void:
		who = id
		text = words
		tone = how if how in ["wail", "scream", "left"] else "mutter"
		through = false
		t = 0.0
		glance = 0.0
		lift = 0.0
		life = 3.2 if tone == "left" else clampf(1.2 + text.length() * 0.12, 1.6, 2.6) if tone != "scream" else clampf(0.9 + text.length() * 0.06, 1.0, 1.4)
		wide = UiLook.width(text, 2 if tone == "scream" else 1) + (22 if tone == "scream" else 12)
		high = 30 if tone == "scream" else 17
		_said = ""

	func rect() -> Rect2:
		return Rect2(position - Vector2(wide / 2.0, high) * UiLook.u, Vector2(wide, high) * UiLook.u)

	func _draw() -> void:
		var pen := UiPen.new(self)
		var x := -wide / 2
		match tone:
			"scream":
				_burst(pen, x)
				pen.text(text, x + 11, -26, UiLook.PAPER, 2)
			"wail":
				pen.box(x + 2, -high + 1, wide - 4, high - 3, Color(UiLook.INK1, 0.72))
				pen.box(x + 1, -high + 3, wide - 2, high - 7, Color(UiLook.INK1, 0.72))
				var at := x + 6
				for i in text.length():          # every letter shivers for itself
					var ch := text[i]
					pen.text(ch, at, -high + 3 + [0, 1, 0, -1][(i * 3 + beat) % 4], Color("bcd6f2"))
					at += UiLook.width(ch)
			"left":                  # hardly there, and no two letters at the same height
				pen.box(x + 2, -high + 2, wide - 4, high - 5, Color(UiLook.INK1, 0.55))
				var at := x + 6
				for i in text.length():
					pen.text(text[i], at, -high + 3 + [0, 1, 1, 0, 2, 0][(i * 5 + beat / 3) % 6], Color("8fa39a") if (i * 7 + beat / 2) % 5 else Color("c9d8c4"))
					at += UiLook.width(text[i])
			_:
				pen.box(x + 1, -high + 2, wide - 2, high - 5, Color(UiLook.INK1, 0.7))
				pen.box(x + 2, -high + 1, wide - 4, high - 3, Color(UiLook.INK1, 0.4))
				pen.text(text, x + 6, -high + 3, UiLook.PAPER)
				for i in 2:          # two crumbs down to the mouth
					pen.box(-1, -2 + i * 3, 2 - i, 2 - i, Color(UiLook.PAPER, 0.8))

	func _burst(pen: UiPen, x: int) -> void:
		## Torn red paper with teeth, slightly different on each side.
		var u := float(UiLook.u)
		for q: Array in [[2.0, UiLook.INK], [0.0, UiLook.RED]]:
			var g: float = q[0]
			var pts := PackedVector2Array()
			var n := maxi(3, wide / 13)
			for i in n + 1:
				pts.append(Vector2(x + wide * i / float(n), -high + (3 if i % 2 == 0 else 0) - g) * u)
			pts.append(Vector2(x + wide + 5 + g, -high * 0.62) * u)
			pts.append(Vector2(x + wide - 1 + g, -high * 0.36) * u)
			for i in range(n, -1, -1):
				pts.append(Vector2(x + wide * i / float(n), -2 + (0 if i % 2 == 0 else 3) + g) * u)
			pts.append(Vector2(x - 5 - g, -high * 0.36) * u)
			pts.append(Vector2(x + 1 - g, -high * 0.64) * u)
			draw_colored_polygon(pts, q[1])


func clear() -> void:
	for b in bits:
		b.snap(0.0)
		b.body = null
		_pool.append(b)
	bits.clear()


func hear(w: World, who: String, key: String, tone: String, at := Vector2.INF, through := false) -> void:
	var body := w.person(who)
	if body == null and tone == "left":
		for s in w.sick:
			if s.id == who:
				body = s
		if body == null and at.is_finite():       # behind a door, and nobody there
			body = Body.new()
			body.pos = at + Vector2(0, HEAD + 6.0)      # the words belong on the door, not over a head
	var words := Lines.mutter(key)
	if words == key:                              # nobody wrote that one
		words = ""
	if body == null or words == "":
		return
	for b in bits:
		if b.who == who:          # one mouth, one line
			_drop(b)
			break
	if bits.size() >= MOST:
		var from := w.eye() if w.eye().is_finite() else w.player.pos
		var weak: Say = null
		for b in bits:
			if weak == null or _rank(b.tone, b.body, b.t, from) < _rank(weak.tone, weak.body, weak.t, from):
				weak = b
		if _rank(tone, body, 0.0, from) <= _rank(weak.tone, weak.body, weak.t, from):
			return
		_drop(weak)
	var n: Say
	if _pool.is_empty():
		n = Say.new()
		add_child(n)
	else:
		n = _pool.pop_back()
	n.body = body
	n.load_line(who, words, tone)
	n.through = through
	n.shown = 0.0
	bits.append(n)


static func _weight(tone: String) -> int:
	return {"scream": 2, "wail": 1}.get(tone, 0)


static func _rank(tone: String, body: Body, t: float, from: Vector2) -> float:
	## A line that has been up for a while counts as further away.
	return _weight(tone) * 1e5 - body.pos.distance_to(from) - t * 30.0


func _drop(b: Say) -> void:
	b.snap(0.0)
	b.body = null
	bits.erase(b)
	_pool.append(b)


func frame(w: World, view: Node, dt: float, busy: Array[Rect2]) -> void:
	var i := 0
	while i < bits.size():
		bits[i].t += dt
		if bits[i].t > bits[i].life + 0.3:
			_drop(bits[i])
			continue
		i += 1
	if bits.is_empty():
		return
	var u := float(UiLook.u)
	var win := Rect2(Vector2.ZERO, Vector2(UiLook.size) * u)
	var zoom := float(view.zoom())
	var eye := w.eye()
	var from := eye if eye.is_finite() else w.player.pos
	var home := w.campus.region_of(from)
	var used: Array[Rect2] = busy.duplicate()
	for b in bits:
		b.glance -= dt
		if b.glance <= 0.0:
			b.glance = LOOK_EVERY
			b.clear_view = w.campus.region_of(b.body.pos) == home and (b.through or eye.is_finite() or w.sees(w.player.pos, b.body.pos, false))
		var head: Vector2 = view.to_screen(b.body.pos)
		var seen := b.clear_view and win.has_point(head)
		b.want = 1.0 if seen and b.t < b.life else 0.0
		b.speed = 14.0 if b.tone == "scream" else 7.0
		b.fade(dt)
		if b.shown <= 0.0:
			continue
		if b.tone in ["wail", "left"]:
			b.beat = int(b.t * 9.0)
		b.says("%s %s %d" % [b.text, b.tone, b.beat if b.tone in ["wail", "left"] else 0])
		var at := head / u - Vector2(0, HEAD * zoom / u + 2.0 + minf(b.t * 5.0, 4.0))
		var half := b.wide / 2.0 + 6.0
		at.x = clampf(at.x, half + 4.0, UiLook.size.x - half - 4.0)
		at.y = clampf(at.y, b.high + 8.0, UiLook.size.y - 70.0)
		# Up and out of the way of whatever is already there, and then it stays up there.
		var r := Rect2(Vector2(at.x - half, at.y - b.high) * u, Vector2(half * 2.0, b.high + 2) * u)
		var y := r.position.y
		for k in 8:
			var hit := false
			for o in used:
				if o.intersects(r):
					r.position.y = o.position.y - r.size.y - u
					hit = true
			if not hit:
				break
		if r.position.y < 6.0 * u:      # no room over the head: under the others instead
			r.position.y = y
			for k in 8:
				var hit := false
				for o in used:
					if o.intersects(r):
						r.position.y = o.end.y + u
						hit = true
				if not hit:
					break
		var up := (r.position.y - y) / u
		b.lift = up if absf(up - b.lift) > 40.0 or b.t < 0.05 else lerpf(b.lift, up, 1.0 - exp(-18.0 * dt))
		r.position.y = y + b.lift * u
		used.append(r)
		var shake := Vector2.ZERO
		if b.tone == "scream":
			var k := 1.0 - clampf(b.t / b.life, 0.0, 1.0)
			shake = Vector2(sin(b.t * 71.0), cos(b.t * 93.0)) * (0.8 + 2.4 * k) * Settings.num("shake")
		b.put(at.x + shake.x, at.y + b.lift + shake.y)
