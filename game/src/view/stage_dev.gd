class_name StageDev
extends Node2D
## F3: what the infected know and want, drawn over the picture.

const COLORS := {"idle": "#9aa9b1", "drift": "#9aa9b1", "enter": "#9aa9b1", "shelter": "#86b7ce", "alert": "#fad676", "seek": "#ecb44a", "gather": "#ecb44a",
	"search": "#fba44c", "chase": "#e56a58", "windup": "#ff5040", "lunge": "#ff5040", "recover": "#c43c40", "stagger": "#cdc1b1", "bang": "#ef7a30"}

var _w: World
var _font: Font
var _seen := Rect2()
var _heard := {}
var _fps := 0.0


func _init() -> void:
	_font = StageSet.chalk_font()


func heard(e: Dictionary) -> void:
	_heard = e


func show_world(w: World, seen: Rect2, dt: float) -> void:
	_w = w
	_seen = seen
	if dt > 0.0:
		_fps = lerpf(_fps, 1.0 / dt, 0.05) if _fps > 0.0 else 1.0 / dt
	queue_redraw()


func _draw() -> void:
	if _w == null:
		return
	for s in _w.sick:
		if s.delay > 0.0 or not _seen.has_point(s.pos):
			continue
		var c := Color(COLORS.get(s.mode, "#ffffff"))
		if s.mode in ["seek", "search", "chase", "gather", "alert"]:
			draw_line(s.pos, s.seen if s.mode == "chase" else s.goal, Color(c, 0.55), 1.0)
			draw_rect(Rect2((s.seen if s.mode == "chase" else s.goal) - Vector2(2, 2), Vector2(4, 4)), c, false, 1.0)
		for i in range(s._pi, s._path.size() - 1):
			draw_line(s._path[i], s._path[i + 1], Color(c, 0.35), 1.0)
		var reach := Tune.SIGHT_DAY if _w.phase == "dawn" else Tune.SIGHT_NIGHT
		var half := acos(Tune.SIGHT_COS)
		var last := s.pos
		for k in 9:
			var q := s.pos + s.face.rotated(lerpf(-half, half, k / 8.0)) * reach
			draw_line(last, q, Color(c, 0.22), 1.0)
			last = q
		draw_line(last, s.pos, Color(c, 0.22), 1.0)
		_text(s.pos + Vector2(-14, -40), "%s %d" % [s.mode, int(s.heat)], c)
		if s.notice > 0.02:
			draw_rect(Rect2(s.pos + Vector2(-8, -38), Vector2(16.0 * minf(1.0, s.notice), 2)), Color("#ff5040"))
	for m: Mate in _w.mates.values():
		_text(m.pos + Vector2(-10, -40), "%s %s" % [m.id, m.mode], Color("#c9efcb"))
		for i in range(m._pi, m._path.size() - 1):
			draw_line(m._path[i], m._path[i + 1], Color(0.7, 1.0, 0.7, 0.4), 1.0)
	for d: Door in _w.doors.values():
		_text(d._mid + Vector2(-8, 6), "%d" % int(d.hp), Color("#fad676"))
	if not _heard.is_empty():
		var at: Vector2 = _heard.pos
		draw_arc(at, float(_heard.loud) * 16.0, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 1.0)
		_text(at + Vector2(4, -4), "%s %.1f > %.1f" % [_heard.kind, _heard.loud, _heard.level], Color.WHITE)
	_text(_seen.position + Vector2(54, 64), "fps %d  tick %d  rain %.2f  %s %.1f" % [int(_fps), _w.tick_n, _w.rain, _w.phase, _w.phase_t], Color.WHITE)


func _text(at: Vector2, s: String, c: Color) -> void:
	draw_string(_font, at.round() + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0, 0, 0, 0.8))
	draw_string(_font, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c)
