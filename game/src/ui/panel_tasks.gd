extends "res://src/ui/panel_plan.gd"
## What was on the board, copied down: it can be read anywhere and at any time. In the afternoon that is the three jobs,
## after the roll call the plans for the day, at night who is still out there. Nothing is decided here; for that there is the blackboard.

var _goal: Array = []


func _init() -> void:
	super()
	carried = true
	top = 78


func layout() -> void:
	var g := Story.goal(w)
	_goal = UiLook.parts(Lines.GOAL.get(g, ""), Story.slots_left(w) if g == "tasks" else 0) if g != "" else []
	super()


func _first() -> int:
	## The line that belongs to what presses right now is the one under the cursor, and so the ring is where one has to go.
	var zone := UiFacts.goal_zone(w)
	if w.phase == "day" and Story.goal(w) in ["race_wait", "race_run"]:
		zone = "stadium"
	for i in spots.size():
		if spots[i].kind == "note" and spots[i].on and spots[i].place == zone:
			return i
	return super()


func press(s: Dictionary) -> void:
	if s.id == "close":
		chosen.emit("close")


func _rows() -> Array:
	var out := []
	if w.phase == "eve":
		var step := int(Eve.state(w).step)
		var b := Words.TASKS
		out.append(["eve:book", b.fetch, b.fetch_done if step != Eve.FETCH else b.fetch_note, step == Eve.FETCH, "db_copy"])
		out.append(["eve:bed", b.bed, b.bed_done if step >= Eve.MORNING else b.bed_note, step < Eve.MORNING, "d306"])
		if step >= Eve.MORNING:
			out.append(["eve:go", b.go, b.go_note, true, "avenue"])
		return out
	if w.phase == "day":
		for j: Array in Words.JOBS:
			var done := w.is_set("did_" + String(j[0]))
			out.append(["job:" + String(j[0]), j[1], Words.DUTY.done if done else String(j[2]).replace("|", ""), not done, {"clear": "courtyard", "cen": "stage", "power": "store"}[j[0]]])
		if not w.is_set("closing"):
			var ran: bool = w.flags.has("ran")
			out.append(["race", Words.TASKS.race, Words.TASKS.race_done if ran else Words.TASKS.race_note, not ran, "stadium"])
		return out
	if w.phase == "dawn" and w.is_set("rolled"):
		for r: Array in super():
			if not r[0] in ["plan:end", "recap"]:
				out.append(r)
		return out
	for id: String in Story.friends(w):
		var m: Mate = w.mates[id]
		if w.home(id):
			out.append(["mate:" + id, Lines.NAMES[id], Words.BOOK.home, false, "base"])
		elif not m.known_dead:
			out.append(["mate:" + id, Words.PLAN.find.replace("{0}", Lines.NAMES[id]), Words.fill(Words.TASKS.last, Lines.clock(m.last_clock), w.campus.zone_name(m.last_place)), true, m.last_place])
	return out


func _head(pen: UiPen, x: int, y: int) -> void:
	pen.hand(Words.TASKS.title, x + 26, y + 15, UiLook.CHALK, 24)
	if _goal.is_empty():
		return
	pen.text(Words.TASKS.now, x + 27, y + 52, UiLook.YELLOW)
	pen.rich(_goal, x + 35 + UiLook.width(Words.TASKS.now), y + 52, UiLook.CHALK)


func _side(pen: UiPen, x: int, y: int) -> void:
	if w.phase == "eve":
		pen.hand_lines(UiLook.block(Words.TASKS.eve_day if int(Eve.state(w).step) >= Eve.MORNING else Words.TASKS.eve, 172, 14), x, y, UiLook.CHALK1, 14, 18)
		return
	pen.hand_lines(UiLook.block(Words.TASKS.dawn if w.phase == "dawn" and w.is_set("rolled") else (Words.TASKS.day if w.phase == "day" else Words.TASKS.night), 172, 14), x, y, UiLook.CHALK1, 14, 18)
