class_name Scenes
extends RefCounted
## Sets up a world at a chosen moment by writing state directly. For looking at pictures
## and for unit tests only: nothing that uses this counts as proof the game can be played.


static var four := false       ## the tests of the interface: with everybody there can be


static func run(w: World, seconds: float, o: Orders = null) -> void:
	if o == null:
		o = Orders.new()
	for i in int(seconds * 60.0):
		w.tick(o)
		o.clear_edges()


static func day(seed_number := 1, place := "a", seconds := 3.0) -> World:
	var w := World.fresh(seed_number)
	var sp := w.speaker()
	sp.pos = w.anchor("socket_" + place)
	sp.socket = "socket_" + place
	w.player.pos = sp.pos + Vector2(-30, 16)
	w.mates.cen.pos = w.anchor("cen_" + place)
	w._after_load()
	run(w, seconds)
	return w


static func night(seed_number := 1, place := "a", early := false, seconds := 25.0) -> World:
	var w := day(seed_number, place, 1.0)
	if four:
		w.mates.yang.pos = w.anchor("seat_yang")
		w.mates.yang.mode = "seat"
	else:
		w.mates.erase("yang")        # the scenes were measured with three companions; sim_yang.gd has the fourth
	w.flags.tested = true
	w.flags.place = place
	w.crowd.assign(w.crowd.filter(func(q: Passer) -> bool: return q.role != ""))
	w.mates.you.pos = w.anchor("you_clinic")
	w.mates.man.pos = w.anchor("man_bed")
	if early:
		w.flags.did_cen = true
		w.mates.cen.pos = w.anchor("seat_cen")
	w._after_load()
	outbreak(w)
	run(w, seconds)
	return w


static func outbreak(w: World) -> void:
	## Everything the scene at the gate leaves behind, up to the moment the lights go out.
	Cuts.start(w, "gate")
	Cuts.stop(w)
	for i in 60 * 30:
		if w.phase == "night":
			return
		w.tick(Orders.new())


static func dawn(seed_number := 1, home := ["cen", "you", "man"], place := "a") -> World:
	var w := night(seed_number, place, "cen" in home, 30.0)
	w.doors.base_e.open = false
	w.doors.base_e.slide = 0.0
	w.player.pos = w.anchor("bedroll")
	for id: String in home:
		w.mates[id].pos = w.anchor("seat_" + id)
		w.mates[id].mode = "seat"
	w._after_load()
	Story.sleep(w)
	run(w, 0.5)
	return w
