extends SceneTree
## The fourth companion, who hears nothing: comes along by themself, taps a shoulder, answers the
## roll call by knocking, survives being caught once, and may be missing from an old save.

var bad := 0


func _init() -> void:
	_alongside()
	_tap()
	_caught()
	_sleep()
	_old_save()
	_friends()
	print("yang: %s" % ("all ok" if bad == 0 else "%d FAILED" % bad))
	quit(bad)


func _check(ok: bool, what: String, more := "") -> void:
	print("%s  %s  %s" % ["ok  " if ok else "FAIL", what, more])
	bad += 0 if ok else 1


func _night() -> World:
	var w := World.fresh(4)
	w.flags.tested = true
	w.flags.place = "a"
	w._after_load()
	Scenes.outbreak(w)
	Scenes.run(w, 1.0)
	return w


func _alongside() -> void:
	var w := World.fresh(1)
	var y: Mate = w.mates.yang
	_check(y.mode == "follow" and y.pos.distance_to(w.player.pos) < 60.0, "yang stands beside the player from the start", y.mode)
	w.player.pos = w.anchor("speaker_a") if w.campus.anchors.has("speaker_a") else w.player.pos + Vector2(200, 0)
	Scenes.run(w, 12.0)
	_check(y.pos.distance_to(w.player.pos) < 80.0, "and comes along without being asked", "%.0f px" % y.pos.distance_to(w.player.pos))
	w = _night()
	y = w.mates.yang
	_check(w.phase == "night" and y.mode == "follow" and y.hp > 0, "still there when the lights go out", "%s %s" % [w.phase, y.mode])


func _behind(w: World) -> Sick:
	var y: Mate = w.mates.yang
	w.player.pos = w.anchor("base_center") + Vector2(30, 0)
	w.player.face = Vector2.UP
	y.pos = w.player.pos + Vector2(20, 0)
	for s in w.sick:
		s.delay = 1e6
	var s := w.sick[0]
	s.delay = 0.0
	s.pos = w.player.pos + Vector2(-56, 0)
	s.tgt = "player"
	s.seen = w.player.pos
	s.notice = 1.0
	s.mem = 8.0
	s.unseen = 0.0
	s.enter("chase")
	return s


func _tap() -> void:
	var w := _night()
	var s := _behind(w)
	w.player.face = Vector2.RIGHT
	var got := ""
	for i in 30:
		w.events.clear()
		w.tick(Orders.new())
		w.player.face = Vector2.RIGHT
		for e: Dictionary in w.events:
			if e.e == "tap":
				got = str(e)
	_check(got != "", "somebody comes from behind: a tap on the shoulder", "%s %s" % [got, s.mode])
	w = _night()
	_behind(w)
	got = ""
	for i in 30:
		w.player.face = Vector2.LEFT
		w.events.clear()
		w.tick(Orders.new())
		w.player.face = Vector2.LEFT
		for e: Dictionary in w.events:
			if e.e == "tap":
				got = str(e)
	_check(got == "", "whoever is seen already needs no tap", got)


func _caught() -> void:
	var w := _night()
	var s := _behind(w)
	var y: Mate = w.mates.yang
	Mates.struck(w, y, s)
	_check(y.mode == "flee" and y.hp > 0, "caught the first night: gets away", "%s hp %d" % [y.mode, y.hp])


func _sleep() -> void:
	var w := _night()
	var y: Mate = w.mates.yang
	w.player.pos = w.anchor("bedroll")
	y.pos = w.anchor("seat_yang")
	_check(w.fits(y.pos, 5.0) or w.campus.in_zone(y.pos, "base"), "there is a seat", str(y.pos))
	w.doors.base_e.open = false
	w._after_load()
	Story.sleep(w)
	_check(w.home("yang") and y.mode == "seat", "in the morning yang sits at it", y.mode)
	Story.start_roll(w)
	var names := []
	for i in 60 * 40:
		w.events.clear()
		w.tick(Orders.new())
		for e: Dictionary in w.events:
			if e.e == "roll_name":
				names.append(e.who)
	_check(names.size() == 5 and "yang" in names and names[-1] == "player", "the roll call has five names", str(names))


func _old_save() -> void:
	var w := _night()
	w.mates.erase("yang")
	var q := World.from_dict(w.to_dict())
	Scenes.run(q, 5.0)
	_check(not q.mates.has("yang") and q.phase == "night", "a save from before plays on with three")
	_check(Story.friends(q).size() == 3, "and calls three of them")


func _friends() -> void:
	## The others from the dormitory and the three from other schools: there, talkative, and alive afterwards.
	var w := World.fresh(4)
	for d: Array in Friends.FAIR:
		var q := w.passer("f_" + d[0])
		_check(q != null and w.fits(q.pos, 4.0) and Visitors.in_quad(q.pos), "%s is at the festival" % d[0], str(q.pos / 16.0) if q != null else "")
		_check(EveLines.TALK.has("fair_" + d[0]), "%s has something to say" % d[0])
	w.player.pos = w.campus.open_near(w.passer("f_liao").pos + Vector2(0, 16))
	Scenes.run(w, 0.2)
	_check(Reach.list(w).any(func(k: Dictionary) -> bool: return k.tap == "friend"), "one can talk to them")
	Friends.meet(w, "f_liao")
	w.flags.tested = true
	w.flags.place = "a"
	w._after_load()
	Scenes.outbreak(w)
	Scenes.run(w, 40.0)
	var lost := w.lying.filter(func(q: Passer) -> bool: return q.id.begins_with("f_") and q.safe).size() + w.sick.filter(func(s: Sick) -> bool: return s.role in Friends.THREE + ["huang", "qian", "wei", "su", "zhan"]).size()
	_check(lost == 0, "none of the eight is caught", str(lost))
	w.player.pos = w.anchor("bedroll")
	w.player.hp = Tune.HP_MAX
	w.doors.base_e.open = false
	w._after_load()
	Story.sleep(w)
	var q := w.passer("f_ke")
	_check(w.day == 2 and q != null and w.fits(q.pos, 4.0), "the next morning the three stand at the door", str(q.pos / 16.0) if q != null else "")
	if q == null:
		return
	var had := w.things.size()
	Friends.meet(w, "f_ke")
	_check(w.things.size() == had + 3, "and leave something", str(w.things.size() - had))
	w.flags.rolled = true
	Scenes.run(w, 100.0)
	_check(w.passer("f_ke") == null or w.passer("f_ke").gone, "then they go on alone", "" if w.passer("f_ke") == null else w.passer("f_ke").mode)
