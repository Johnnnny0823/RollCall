extends Node2D
## Top edge: a small clock, the one-line objective on a strip of slate, news of the day,
## and the title of each new part of the day.

var _clock := Clock.new()
var _goal := Goal.new()
var _news := News.new()
var _card := Card.new()
var _near := Near.new()
var _mark := Mark.new()
var _queue: Array = []
var _last_goal := ""
const LASTING := ["hold", "hold_missing", "hold_done", "go_base", "go_sleep",       ## nothing else says how the night ends
	"eve_book", "eve_bed", "eve_out", "place", "test"]                              ## the first things one is ever asked to do: a friend walked a whole round before they saw that there was a task
var _was_in := false
var _goal_t := 99.0
var _news_t := 99.0
var _card_t := 99.0
var _near_t := 99.0
var _minutes := -1.0
var _leap_t := 99.0
var _mark_t := 99.0
var quiet := false              ## the player is lying down: no objectives
var fast := false               ## a safe wait runs faster while the key is held
var shy := false                ## the player is at a window: only the clock
var covered := false            ## the page of the roll call lies where the objective would be
var goal_hold := false          ## keep the objective up (tutorial steps, pushing the speaker)


class Clock extends UiBit:
	var time := ""
	var leap := 0
	var fast := false
	const W := 45

	func _draw() -> void:
		var pen := UiPen.new(self)
		pen.box(1, 0, W - 2, 18, UiLook.INK)
		pen.box(0, 1, W, 16, UiLook.INK)
		pen.box(1, 1, W - 2, 15, UiLook.INK2)
		pen.box(3, 3, W - 6, 12, Color("2b1a22"))
		pen.middle(time, W / 2.0 + 1, 3, UiLook.ORANGE1 if leap == 0 else UiLook.YELLOW)
		if fast:
			for i in 2:
				pen.arrow(-19 + i * 9, 9, Vector2.RIGHT, UiLook.YELLOW, UiLook.INK, 4.5)
		if leap > 0:
			var s := Words.fill(Words.LATER, leap)
			var w := UiLook.width(s) + 12
			pen.tape(W - w, 21, w, 16, "cream", 4)
			pen.text(s, W - w + 6, 23, UiLook.INK1)


class Mark extends UiBit:
	## "Saved", under the clock.
	var w := 0

	func _draw() -> void:
		var pen := UiPen.new(self)
		pen.tape(0, 0, w, 17, "cream", 5)
		pen.icon("ui_tick", 5, 8 - UiLook.icon_size("ui_tick").y / 2)
		pen.text(Words.SAVED, 9 + UiLook.icon_size("ui_tick").x, 3, UiLook.INK1)


class Goal extends UiBit:
	var parts: Array = []
	var w := 0

	func _draw() -> void:
		var pen := UiPen.new(self)
		pen.box(1, 0, w - 2, 22, UiLook.INK)
		pen.box(0, 1, w, 20, UiLook.INK)
		pen.box(1, 1, w - 2, 20, Color("885843"))
		pen.box(1, 1, w - 2, 1, Color("b37f55"))
		pen.box(3, 3, w - 6, 16, Color("1f4746"))
		pen.box(3, 3, w - 6, 1, Color("17383a"))
		for i in 7:
			pen.box(5 + (i * 37) % maxi(1, w - 14), 5 + (i * 5) % 11, 4, 1, Color(UiLook.CHALK, 0.10))
		pen.box(6, 7, 3, 8, UiLook.YELLOW)
		pen.box(6, 7, 3, 1, UiLook.PAPER)
		pen.rich(parts, 13, 6, UiLook.CHALK)


class News extends UiBit:
	var text := ""
	var tone := "cream"
	var w := 0

	func _draw() -> void:
		var pen := UiPen.new(self)
		pen.tape(0, 0, w, 19, tone, 6)
		pen.text(text, 8, 4, (UiLook.TAPES[tone] as Array)[3])


class Card extends UiBit:
	## Start of the afternoon, the siren, the blackout, the morning.
	var time := ""
	var text := ""
	var w := 0

	func _draw() -> void:
		var pen := UiPen.new(self)
		pen.tape(0, 0, w, 36, "black", 9, 0.92)
		pen.tape(-6, 8, UiLook.width(time) + 14, 20, "yellow", 3)
		pen.text(time, 1, 12, UiLook.INK1)
		pen.text(text, UiLook.width(time) + 17, 7, UiLook.PAPER, 2)


class Near extends UiBit:
	## Straight answers to what the player just tried, over their own head.
	var text := ""
	var w := 0

	func _draw() -> void:
		var pen := UiPen.new(self)
		pen.tape(-w / 2, 0, w, 17, "black", 4, 0.9)
		pen.middle(text, 0, 3, UiLook.YELLOW)


func _ready() -> void:
	for n: UiBit in [_near, _clock, _mark, _goal, _news, _card]:
		add_child(n)
	clear()


func clear() -> void:
	_queue.clear()
	for n: UiBit in [_near, _mark, _goal, _news, _card]:
		n.snap(0.0)
	_clock.snap(1.0)
	_last_goal = ""
	_goal_t = 99.0
	_news_t = 99.0
	_card_t = 99.0
	_near_t = 99.0
	_minutes = -1.0
	_leap_t = 99.0
	_mark_t = 99.0
	quiet = false


func title(phase: String, time := "", arg := "") -> void:
	var q: Array = Words.TITLE.get(phase, []).duplicate()
	if q.is_empty():
		return
	q[1] = Words.fill(q[1], arg)
	if time != "":
		q[0] = time
	_card.time = q[0]
	_card.text = q[1]
	_card.w = UiLook.width(q[0]) + UiLook.width(q[1], 2) + 28
	_card.says(phase + str(Time.get_ticks_msec()))
	_card_t = 0.0


func news(text: String, tone := "cream") -> void:
	for q: Array in _queue:
		if q[0] == text:
			return
	if _news.text == text and _news_t < 2.0:
		return
	_queue.append([text, tone])


func saved(why: String) -> void:
	## A small mark when it worked. When it did not, say so and that nothing old is lost.
	if why == "":
		_mark_t = 0.0
	else:
		_mark_t = 99.0
		news(Words.SAVED_BAD.get(why, Words.SAVED_BAD.damaged), "red")


func near(text: String) -> void:
	if text == "":
		return
	_near.text = text
	_near.w = UiLook.width(text) + 14
	_near.says(text)
	_near_t = 0.0


func show_goal() -> void:
	_goal_t = 0.0


func titled() -> bool:
	return _card.shown > 0.0 or _card.want > 0.0


func low() -> int:
	## Where the right-hand column under the clock is free, design px.
	return 82 if _goal.shown > 0.0 and _goal.position.x > UiLook.size.x * UiLook.u * 0.5 else 54


func box_of(list: Array[Rect2]) -> void:
	if _near.shown > 0.3:
		list.append(Rect2(_near.position - Vector2(_near.w / 2.0, 0) * UiLook.u, Vector2(_near.w, 17) * UiLook.u))
	if _goal.shown > 0.3:
		list.append(Rect2(_goal.position, Vector2(_goal.w, 22) * UiLook.u))


func frame(w: World, view: Node, dt: float) -> void:
	# clock, with a mark when a job has just taken most of an hour
	var now := floorf(w.clock)
	if _minutes >= 0.0 and now - _minutes >= 5.0 and w.phase == "day":
		_clock.leap = int(round(now - _minutes))
		_leap_t = 0.0
	_minutes = now
	_leap_t += dt
	if _leap_t > 3.0:
		_clock.leap = 0
	_clock.fast = fast
	if _clock.says("%s %d %s" % [Lines.clock(w.clock), _clock.leap, fast]):
		_clock.time = Lines.clock(w.clock)
	_clock.want = 0.0 if quiet else 1.0         # lying down shows a clock of its own
	_clock.fade(dt)
	_clock.put(UiLook.size.x - 12 - Clock.W, 10)
	_mark_t += dt
	_mark.want = 1.0 if _mark_t < 1.8 else 0.0
	if _mark.want > 0.0 and _mark.says("saved"):
		_mark.w = 17 + UiLook.icon_size("ui_tick").x + UiLook.width(Words.SAVED)
	_mark.fade(dt)
	var low := 50 if _clock.leap > 0 else 31
	var room := w.campus.in_zone(w.player.pos, "base")          # there the names on the blackboard are in the other corner
	_mark.put(UiLook.size.x - 12 - _mark.w, low + (26 if room and _goal.shown > 0.0 else 0))
	# objective: when it changes, again after a while with no progress in the first minutes
	var g := Story.goal(w)
	var arg := Story.slots_left(w) if g == "tasks" else 0
	var tag := "%s%d" % [g, arg]
	if _card_t > 2.6:                   # what the title card hides has not been read yet
		_goal_t += dt
	if tag != _last_goal:
		_last_goal = tag
		if g != "" and g != "closing":
			_goal_t = 0.0
	if _goal_t > 55.0 and w.phase == "dawn" and not room:
		_goal_t = 0.0                    # the way to another part of the campus is long
	if _was_in and not room and w.phase == "dawn":
		_goal_t = 0.0                    # and out of the door is where one asks oneself where to
	_was_in = room
	if covered:
		_goal_t = 0.0
	_goal.want = 1.0 if g != "" and not quiet and not shy and not covered and (_goal_t < 6.0 or goal_hold or g in LASTING) and _card_t > 2.6 else 0.0
	if _goal.want > 0.0 and _goal.says(tag):
		_goal.parts = UiLook.parts(Lines.GOAL.get(g, ""), arg)
		_goal.w = UiLook.parts_width(_goal.parts) + 21
	_goal.fade(dt)
	if room:
		_goal.put(UiLook.size.x - 12 - _goal.w, low)
	else:
		_goal.put(12, 10 - (1.0 - _goal.shown) * 8.0)
	# news, one at a time
	_news_t += dt
	if _news.want == 0.0 and _news.shown <= 0.0 and not _queue.is_empty() and _card_t > 3.0:
		var q: Array = _queue.pop_front()
		_news.text = q[0]
		_news.tone = q[1]
		_news.w = UiLook.width(q[0]) + 16
		_news.says(q[0])
		_news_t = 0.0
	_news.want = 1.0 if _news_t < clampf(1.0 + _news.text.length() * 0.15, 1.8, 6.0) else 0.0
	_news.fade(dt)
	_news.put((UiLook.size.x - _news.w) / 2, 14 - (1.0 - _news.shown) * 8.0)
	# title card
	_card_t += dt
	_card.want = 1.0 if _card_t < 2.9 else 0.0
	_card.speed = 5.0
	_card.fade(dt)
	_card.put((UiLook.size.x - _card.w) / 2 + (1.0 - minf(1.0, _card_t * 5.0)) * -10.0, 46)
	# answer over the player's head
	_near_t += dt
	_near.want = 1.0 if _near_t < 1.5 else 0.0
	_near.speed = 12.0
	_near.fade(dt)
	if _near.shown > 0.0:
		var q: Vector2 = (view.to_screen(w.player.pos) as Vector2) / UiLook.u
		var up: float = 41.0 * float(view.zoom()) / UiLook.u
		_near.put(clampf(q.x, _near.w / 2.0 + 8.0, UiLook.size.x - _near.w / 2.0 - 8.0), clampf(q.y - up - 19.0 - minf(_near_t * 20.0, 3.0), 8.0, UiLook.size.y - 30.0))
