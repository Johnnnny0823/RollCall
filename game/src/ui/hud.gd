class_name Hud
extends CanvasLayer
## Everything drawn over the world during play. It reads the world and the events, and
## never changes either: choices leave through `pick`, requests to the program through `ask`.

signal pick(choice: String)
signal ask(what: String)

const Prompt := preload("res://src/ui/hud_prompt.gd")
const Talk := preload("res://src/ui/hud_talk.gd")
const Ears := preload("res://src/ui/hud_ears.gd")
const BodyBit := preload("res://src/ui/hud_body.gd")
const Remote := preload("res://src/ui/hud_remote.gd")
const Top := preload("res://src/ui/hud_top.gd")
const Hint := preload("res://src/ui/hud_hint.gd")
const Roll := preload("res://src/ui/hud_roll.gd")
const Rest := preload("res://src/ui/hud_rest.gd")
const Down := preload("res://src/ui/hud_down.gd")
const Mutter := preload("res://src/ui/hud_mutter.gd")
const Scene := preload("res://src/ui/hud_scene.gd")
const Pa := preload("res://src/ui/hud_pa.gd")
const Lock := preload("res://src/ui/hud_lock.gd")
const TalkPage := preload("res://src/ui/panel_talk.gd")
const STAY := ["wear", "unwear", "drop", "learn", "stash", "unstash"]     ## bag choices that leave the sheet open
const SHEETS := ["book", "bag", "map", "tasks"]      ## opened by a key of their own, and by it changed for each other
const LET_GO := 0.45         ## the world waits this long at most for the key that closed a talk to come up
const PANELS := {
	"book": preload("res://src/ui/panel_book.gd"),
	"bag": preload("res://src/ui/panel_bag.gd"),
	"map": preload("res://src/ui/panel_map.gd"),
	"duty": preload("res://src/ui/panel_duty.gd"),
	"clue": preload("res://src/ui/panel_clue.gd"),
	"breakfast": preload("res://src/ui/panel_breakfast.gd"),
	"plan": preload("res://src/ui/panel_plan.gd"),
	"tasks": preload("res://src/ui/panel_tasks.gd"),
	"intercom": preload("res://src/ui/panel_intercom.gd"),
	"recap": preload("res://src/ui/panel_recap.gd"),
	"rules": preload("res://src/ui/panel_rules.gd"),
}

var hurried := false         ## set by main while the player lets a safe wait run faster
var world: World
var panel: UiPage            ## the open sheet, or null
var panel_name := ""
var ears := Ears.new()
var prompt := Prompt.new()
var body := BodyBit.new()
var remote := Remote.new()
var top := Top.new()
var hint := Hint.new()
var talk := Talk.new()
var roll := Roll.new()
var rest := Rest.new()
var fallen := Down.new()
var mutter := Mutter.new()
var scene := Scene.new()
var lock := Lock.new()
var pa := Pa.new()

var _play := Node2D.new()    ## everything that steps aside for a panel
var _calm := Node2D.new()    ## the part of it that a scene has no use for
var _talks: Array[Dictionary] = []     ## conversations waiting for their turn
var _wait_up := 0.0          ## seconds left to wait for the key to be let go
var _waves := 0              ## how many groups come tonight
var _later: Array = []       ## [seconds, event] panels that open after a pause
var _busy: Array[Rect2] = []
var _hear := {}


func _init() -> void:
	layer = 10
	add_child(_play)
	for n: Node2D in [ears, body, remote, rest, fallen, pa, top, hint, prompt, lock, roll]:
		_calm.add_child(n)
	for n: Node2D in [_calm, scene, mutter, talk]:
		_play.add_child(n)
	_hear = {
		"say": _say, "announce": _announce, "heard": _heard, "panel": _panel,
		"song_no": _song_no, "song_start": _song_on, "song_stop": _song_off, "song_end": _song_on, "volume": _song_on, "battery_in": _battery_in,
		"full": _full, "empty_hand": _empty, "no_room": _no_room, "sleep_no": _sleep_no, "door_blocked": _simple, "call": _call,
		"slot_used": _slot, "gate_first": _gate, "siren": _siren, "blackout": _blackout, "dawn": _dawn, "rain_up": _simple, "storm": _simple,
		"table_moved": _simple, "meal_ready": _simple, "lamp_out": _simple, "bandaged": _simple, "supplies": _simple, "unlatch": _unlatch,
		"unlock": _simple, "ate": _ate, "release": _release, "door_broken": _door_broken, "door_crack": _door_crack,
		"roll_start": _roll_start, "roll_name": _roll_name, "roll_end": _roll_end, "plan_set": _plan_set, "horn": _horn, "saved": _saved,
		"rest_stop": _rest_stop, "loaded": _loaded,
		"take": _take, "wear": _wear, "gear_broken": _broke, "make_no": _why, "heal_no": _why, "made": _made, "found": _found, "xp": _xp, "level": _level, "learned": _learned,
		"hurt": _hurt, "plank_broken": _simple, "pried": _simple, "hungry": _hungry, "settled": _settled,
		"mate_down": _mate, "mate_silent": _mate, "mate_up": _mate, "mate_dead": _mate,
		"dialog": _dialog, "mutter": _mutter, "caption": _caption, "scream": _scream, "far_scream": _far, "crash": _car, "car_alarm": _car, "slap": _far, "knocking": _far, "phone_ring": _far, "bell": _bell, "roll_bell": _toll, "odd": _odd, "panic": _panic,
		"lock_start": _lock, "lock_set": _lock, "lock_miss": _lock, "lock_open": _lock, "lock_stop": _lock, "locked": _locked,
		"stash": _stash, "stash_no": _simple, "stairs_no": _why,
		"day_start": _day, "eve_night": _eve, "eve_morning": _eve, "dusk": _dusk, "nightfall": _nightfall, "wave": _wave, "wave_over": _wave_over, "plan_done": _plan_done,
		"fair_pa": _fair_pa, "spray_empty": _near_word, "car_dead": _near_word, "baby_wakes": _baby_wakes,
	}


func _enter_tree() -> void:
	_fit()


func _fit() -> void:
	UiLook.fit(get_viewport().get_visible_rect().size)


# --------------------------------------------------------------------------
# The contract
# --------------------------------------------------------------------------
func bind(w: World) -> void:
	world = w
	_drop_panel()
	_later.clear()
	_talks.clear()
	_wait_up = 0.0
	_waves = 0
	_calm.modulate.a = 1.0
	body.modulate.a = 1.0
	remote.modulate.a = 1.0
	UiFacts.fresh()
	for n in [ears, prompt, body, remote, rest, fallen, top, hint, talk, roll, mutter, scene, lock, pa]:
		n.clear()
	if w.phase == "day" and w.phase_t < 1.0:
		top.title("day")
	elif w.phase == "eve" and w.phase_t < 1.0:
		top.title("eve")
	UiMapArt.warm()


func consume(events: Array[Dictionary], w: World, view: Node) -> void:
	for e in events:
		hint.event(e)
		var f: Variant = _hear.get(e.e)
		if f != null:
			(f as Callable).call(e, w, view)


func frame(w: World, view: Node, dt: float) -> void:
	_fit()
	if panel != null:
		panel.visible = dt > 0.0           # under a menu it is neither seen nor listening
		panel.step(dt)
		if panel.gone():
			_wait_up = LET_GO if panel_name == "talk" and not scene.running(w) else 0.0
			_drop_panel()
	elif _wait_up > 0.0:
		_wait_up = _wait_up - dt if _held() else 0.0
	if panel == null and not _talks.is_empty():
		_next_talk()
	for i in range(_later.size() - 1, -1, -1):
		_later[i][0] -= dt
		if _later[i][0] <= 0.0 and panel == null and _talks.is_empty():
			var e: Dictionary = _later[i][1]
			_later.remove_at(i)
			_open(e.name, e)
	var aside := 0.0 if panel != null and panel.leaving < 0.0 else 1.0
	if _play.modulate.a != aside:
		_play.modulate.a = move_toward(_play.modulate.a, aside, dt * 9.0)
	var show := dt > 0.0 and _play.modulate.a > 0.01      # no time passes under a menu, and it has the screen to itself
	if _play.visible != show:
		_play.visible = show
	if blocks_game() or dt <= 0.0:
		return             # the world is holding its breath, so nothing here may run on
	talk.frame(w, view, dt, body.corner())
	scene.frame(w, dt, hurried)
	var cut := scene.running(w)
	var calm := 0.0 if cut else 1.0
	if _calm.modulate.a != calm:
		_calm.modulate.a = move_toward(_calm.modulate.a, calm, dt * (9.0 if cut else 3.5))
	if _calm.visible != (_calm.modulate.a > 0.01):
		_calm.visible = not _calm.visible
	if cut:                # the rest stands where it was, so nothing jumps when it comes back
		_busy.clear()
		mutter.frame(w, view, dt, _busy)
		return
	var look := w.flags.has("look")
	var near := 0.0 if look else 1.0
	if body.modulate.a != near:          # hands and pockets are on this side of the window
		body.modulate.a = move_toward(body.modulate.a, near, dt * 6.0)
		remote.modulate.a = body.modulate.a
	pa.wait = top.titled()
	pa.frame(w, dt, top.low())
	ears.keep.clear()
	pa.box_of(ears.keep, 1)
	ears.frame(w, view, dt)
	body.frame(w, dt)
	fallen.frame(w, view, dt)
	remote.frame(w, dt)
	rest.frame(w, dt)
	top.quiet = w.is_set("resting")
	top.shy = look
	top.fast = hurried
	top.covered = roll.active()
	if hurried:
		hint.done("hurry")
	top.goal_hold = w.phase == "day" and w.player.grab == "speaker" and not w.is_set("tested")
	top.frame(w, view, dt)
	hint.mute = look
	hint.frame(w, dt)
	lock.frame(w, view, dt)
	roll.frame(dt)
	_busy.clear()
	talk.box_of(_busy)
	body.box_of(_busy)
	fallen.box_of(_busy)
	remote.box_of(_busy)
	top.box_of(_busy)
	pa.box_of(_busy)
	hint.box_of(_busy)
	roll.box_of(_busy)
	lock.box_of(_busy)
	prompt.mute = look or lock.shown > 0.05
	prompt.frame(w, view, dt, _busy)
	if prompt.shown > 0.3:
		_busy.append(prompt.rect)
	ears.box_of(_busy)
	mutter.frame(w, view, dt, _busy)


func blocks_game() -> bool:
	## Stays true until the sheet has left the screen, so the key that closed it is not
	## also taken as an order in the world. After a talk it waits for that key to come up.
	return panel != null or not _talks.is_empty() or _wait_up > 0.0


func toggle_book() -> void:
	_toggle("book")


func toggle_bag() -> void:
	_toggle("bag")


func toggle_map() -> void:
	_toggle("map")


func toggle_tasks() -> void:
	_toggle("tasks")


func _toggle(what: String) -> void:
	if world == null or (what == "bag" and world.player.hp <= 0) or world.flags.has("cut") or not _talks.is_empty():
		return
	if not PANELS.has(what):
		return
	if what == "book" and world.phase == "eve" and int(Eve.state(world).step) == Eve.FETCH:       # one cannot read what one has not found
		top.near(Words.NO_BOOK)
		return
	if panel == null or (panel_name != what and panel_name in SHEETS and panel.live):
		hint.done(what)
		if what == "bag" and Items.open(world):
			hint.done("settled")
		if what == "book":
			top.show_goal()
		_open(what, {})
	elif panel_name == what:
		panel.leave()


func back() -> bool:
	## False lets the caller open the pause menu: with nothing open, and also over a talk,
	## which must not be skipped by accident.
	if panel == null or panel_name == "talk":
		return false
	if panel.leaving < 0.0 and not panel.back():
		panel.leave()
	return true


func tell(text: String) -> void:
	## For the program itself, e.g. the result of a quick save.
	top.news(text)


# --------------------------------------------------------------------------
# Sheets
# --------------------------------------------------------------------------
func _open(name: String, e: Dictionary) -> void:
	if not PANELS.has(name) or world == null:
		return
	_drop_panel()
	panel_name = name
	panel = (PANELS[name] as GDScript).new()
	panel.set("w", world)
	panel.set("who", String(e.get("who", "")))
	add_child(panel)
	panel.chosen.connect(_chosen)
	panel.open()


func _next_talk() -> void:
	## Opens the first conversation that has anything to say.
	while panel == null and not _talks.is_empty():
		var e: Dictionary = _talks.pop_front()
		var page: UiPage = TalkPage.new()
		page.set("w", world)
		if not page.call("begin", String(e.get("id", "")), e.get("args", e)):
			page.free()
			continue
		panel = page
		panel_name = "talk"
		add_child(panel)
		panel.chosen.connect(_chosen)
		panel.open()


func _held() -> bool:
	return TalkPage._pressed() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _drop_panel() -> void:
	if panel != null:
		panel.queue_free()
		panel = null
		panel_name = ""


func _chosen(id: String) -> void:
	if panel == null or panel.leaving >= 0.0:
		return
	if id == "close" or id == "end":
		panel.leave()
	elif id.begins_with("say:"):
		panel.leave()
		if id.length() > 4:          # an answer that changes nothing has no pick
			pick.emit(id.substr(4))
	elif id in ["recap", "rules"]:
		_later.append([0.0, {"name": id}])
		panel.leave()
	elif id.contains(":"):
		if not id.get_slice(":", 0) in STAY:
			panel.leave()
		pick.emit(id)
	else:
		panel.leave()
		ask.emit(id)


func _panel(e: Dictionary, _w: World, _v: Node) -> void:
	_later.append([float(e.get("delay", 0.0)), e])


# --------------------------------------------------------------------------
# Events
# --------------------------------------------------------------------------
func _dialog(e: Dictionary, _w: World, _v: Node) -> void:
	_talks.append(e)
	if panel == null:
		_next_talk()


func _mutter(e: Dictionary, w: World, _v: Node) -> void:
	mutter.hear(w, String(e.get("who", "")), String(e.get("key", "")), String(e.get("tone", "mutter")), e.pos, e.get("through", false))


func _caption(e: Dictionary, w: World, _v: Node) -> void:
	scene.caption(w, String(e.get("key", "")))


func _scream(e: Dictionary, w: World, view: Node) -> void:
	if not scene.running(w):
		ears.hear(w, view, "scream", e.pos, 12.0, String(e.get("who", "")))


func _bell(e: Dictionary, w: World, view: Node) -> void:
	ears.hear(w, view, "bell", e.pos, 12.0, "bell")
	top.news(Words.NOTICE.bell, "red")


func _toll(e: Dictionary, w: World, view: Node) -> void:
	ears.hear(w, view, "toll", e.pos, 12.0, "toll")
	if int(e.get("n", 0)) == East.STROKES - 1:
		top.news(Words.NOTICE.toll, "red")


func _far(e: Dictionary, w: World, view: Node) -> void:
	if not scene.running(w):
		ears.hear(w, view, {"far_scream": "scream", "slap": "slap", "knocking": "knock", "phone_ring": "phone"}[e.e], e.pos, 5.0, "dread")


func _car(e: Dictionary, w: World, view: Node) -> void:
	## In the panic nobody could miss it: the whole campus hears that crash, however many walls are between.
	if w.phase == "siren" and e.get("on", true) and not scene.running(w):
		ears.hear(w, view, "alarm", e.pos, 12.0, "car")


func _odd(e: Dictionary, w: World, view: Node) -> void:
	ears.hear(w, view, "odd", e.pos, 6.0, "gate")


func _panic(_e: Dictionary, w: World, _v: Node) -> void:
	top.title("siren", Lines.clock(w.clock))


func _lock(e: Dictionary, _w: World, _v: Node) -> void:
	lock.hear(e)
	if e.e == "lock_set":
		hint.done("lock")


func _locked(e: Dictionary, w: World, _v: Node) -> void:
	UiFacts.tried(w, e)


func _stash(e: Dictionary, _w: World, _v: Node) -> void:
	hint.done("stash")
	if int(e.get("n", 0)) > 0 and panel == null:
		top.near(Words.fill(Words.STASHED, int(e.n)))


func _day(e: Dictionary, w: World, _v: Node) -> void:
	top.title("morning", Lines.clock(w.clock), Words.count(int(e.get("day", w.day))))


func _eve(e: Dictionary, _w: World, _v: Node) -> void:
	top.title(e.e)


func _dusk(_e: Dictionary, w: World, _v: Node) -> void:
	top.title("dusk", Lines.clock(w.clock))


func _nightfall(e: Dictionary, w: World, _v: Node) -> void:
	_waves = 0
	top.title("nightfall", Lines.clock(w.clock), Words.count(int(e.get("day", w.day))))
	top.goal_hold = false


func _wave(e: Dictionary, _w: World, _v: Node) -> void:
	_waves = int(e.get("of", 1))
	var left := _waves - int(e.get("n", 1))
	top.news(Words.WAVE.only if _waves <= 1 else (Words.WAVE.last if left <= 0 else Words.fill(Words.WAVE.more, left)), "red")


func _wave_over(e: Dictionary, _w: World, _v: Node) -> void:
	top.news(Words.WAVE.held if _waves > 0 and int(e.get("n", 0)) >= _waves else Words.WAVE.over, "yellow")


func _plan_done(e: Dictionary, _w: World, _v: Node) -> void:
	var s := Words.plan_name(String(e.get("what", "")))
	if s != "":
		top.news(Words.fill(Words.PLAN_DONE, s), "yellow")


func _fair_pa(e: Dictionary, _w: World, _v: Node) -> void:
	pa.hear(String(e.get("key", "")))


func _near_word(e: Dictionary, w: World, _v: Node) -> void:
	if w.player.pos.distance_to(e.pos) < 90.0:
		top.near(Words.NOTICE[e.e])


func _baby_wakes(e: Dictionary, w: World, _v: Node) -> void:
	if w.campus.in_zone(w.player.pos, "base"):
		top.news(Words.NOTICE[e.e], "red")


func _say(e: Dictionary, w: World, _v: Node) -> void:
	talk.hear(e.who, e.key, "radio" if e.get("radio", false) else "near", UiFacts.called(w, e.who))


func _announce(e: Dictionary, _w: World, _v: Node) -> void:
	talk.hear("pa", e.key, "pa")


func _heard(e: Dictionary, w: World, view: Node) -> void:
	if not scene.running(w):
		ears.hear(w, view, e.kind, e.pos, e.level, e.get("src", ""))


func _simple(e: Dictionary, _w: World, _v: Node) -> void:
	var s: String = Words.NOTICE.get(e.e, "")
	if e.e in ["door_blocked", "supplies"]:
		top.near(s)
	elif s != "":
		top.news(s, "black" if e.e in ["storm", "rain_up", "lamp_out", "table_moved"] else "cream")


func _full(e: Dictionary, _w: World, _v: Node) -> void:
	top.near(Lines.WHY.get(e.get("why", ""), Lines.WHY.full))


func _empty(_e: Dictionary, _w: World, _v: Node) -> void:
	top.near(Lines.WHY.empty)


func _no_room(_e: Dictionary, _w: World, _v: Node) -> void:
	top.near(Lines.WHY.no_room)


func _sleep_no(e: Dictionary, _w: World, _v: Node) -> void:
	top.near(Lines.WHY.get(e.get("why", ""), ""))


func _call(e: Dictionary, w: World, _v: Node) -> void:
	if int(e.get("n", 0)) == 0 and w.phase != "day":
		top.near(Words.NOTICE.no_mates)


func _song_no(e: Dictionary, _w: World, _v: Node) -> void:
	remote.complain(e.get("why", ""))
	top.near(Lines.WHY.get(e.get("why", ""), ""))


func _song_on(_e: Dictionary, _w: World, _v: Node) -> void:
	remote.poke()


func _song_off(e: Dictionary, _w: World, _v: Node) -> void:
	remote.poke()
	var s: String = Words.NOTICE.get("song_" + String(e.get("why", "")), "")
	if s != "":
		top.news(s, "black")


func _battery_in(e: Dictionary, _w: World, _v: Node) -> void:
	if e.get("where", "") == "speaker":
		remote.poke()
		top.near(Words.fill(Words.NOTICE.battery_in, int(ceil(float(e.get("left", 0.0))))))


func _slot(e: Dictionary, _w: World, _v: Node) -> void:
	top.news(Words.SLOT.get(e.get("task", ""), ""), "yellow")
	var left := int(e.get("left", 0))
	top.news(Words.fill(Words.SLOT_LEFT, left) if left > 0 else Words.SLOT_NONE)


func _gate(e: Dictionary, w: World, view: Node) -> void:
	ears.hear(w, view, "bang", e.pos, 14.0, "gate")


func _siren(e: Dictionary, w: World, view: Node) -> void:
	top.title("siren")
	ears.hear(w, view, "siren", w.anchor("gate_out") if w.campus.anchors.has("gate_out") else e.pos, 20.0, "gate")


func _blackout(_e: Dictionary, _w: World, _v: Node) -> void:
	top.title("night")


func _dawn(_e: Dictionary, w: World, _v: Node) -> void:
	talk.clear()
	ears.clear()
	top.clear()
	top.title("morning" if w.day > 1 else "dawn", Lines.clock(w.clock), Words.count(w.day))
	top.goal_hold = false
	hint.clear()
	hint._from = w.player.walked


func _ate(e: Dictionary, _w: World, _v: Node) -> void:
	top.near(Words.NOTICE.ate_hot if e.get("hot", false) else Words.NOTICE.ate_cold)


func _unlatch(e: Dictionary, w: World, _v: Node) -> void:
	if w.player.pos.distance_to(e.pos) < 60.0:
		top.near(Words.NOTICE.unlatch)


func _release(e: Dictionary, _w: World, _v: Node) -> void:
	if e.get("wedge", "") != "":
		top.near(Words.NOTICE.wedge)


func _door_name(w: World, id: String) -> String:
	return (w.doors[id] as Door)._name if w.doors.has(id) else ""


func _door_broken(e: Dictionary, w: World, _v: Node) -> void:
	if w.player.pos.distance_to(e.pos) < 420.0:
		top.news(Words.fill(Words.DOOR_BROKEN, _door_name(w, e.id)), "red")


func _door_crack(e: Dictionary, w: World, _v: Node) -> void:
	if e.id in ["base_e", "base_s"] and w.campus.in_zone(w.player.pos, "base"):
		top.news(Words.fill(Words.DOOR_CRACK, _door_name(w, e.id)), "red")


func _roll_start(_e: Dictionary, w: World, _v: Node) -> void:
	roll.start(Lines.clock(w.clock))


func _roll_name(e: Dictionary, w: World, view: Node) -> void:
	roll.call_name(e.who, e.here, e.get("gone", false))
	if not e.here and not e.get("gone", false):
		ears.hear(w, view, "phone", e.pos, 8.0, "phone")


func _roll_end(e: Dictionary, _w: World, _v: Node) -> void:
	roll.finish(int(e.n))


func _plan_set(e: Dictionary, _w: World, _v: Node) -> void:
	var s := Words.plan_name(String(e.get("what", "")))
	if s != "":
		top.news(Words.fill(Words.PLAN_SET, s), "yellow")


func _horn(e: Dictionary, _w: World, _v: Node) -> void:
	top.news(Words.fill(Words.HORN_ON, Words.INTERCOM.get(e.get("place", ""), Words.MAP_SHORT.get(e.get("place", ""), ""))))


func _saved(e: Dictionary, _w: World, _v: Node) -> void:
	top.saved(e.get("why", ""))


func _rest_stop(e: Dictionary, _w: World, _v: Node) -> void:
	var why: String = e.get("why", "")
	top.near(Words.REST.self if why == "self" else Words.fill(Words.REST.stop, Lines.WHY.get(why, "")))


func _why(e: Dictionary, _w: World, _v: Node) -> void:
	top.near(Lines.WHY.get(e.get("why", ""), ""))


func _take(e: Dictionary, _w: World, _v: Node) -> void:
	if panel == null and Items.WEAR.has(e.get("kind", "")):          # says so only when the hands are full: otherwise it is put on at once
		top.near(Words.fill(Words.STOWED, Words.item(e.kind)[0]))


func _wear(e: Dictionary, _w: World, _v: Node) -> void:
	if panel == null:          # picked up and put on at once
		top.near(Words.fill(Words.PUT_ON, Words.item(e.kind)[0]))


func _broke(e: Dictionary, _w: World, _v: Node) -> void:
	top.news(Words.fill(Words.BROKE, Words.item(e.kind)[0]), "red")


func _made(e: Dictionary, _w: World, _v: Node) -> void:
	top.near(Words.fill(Words.MADE, Words.make(e.id)[0]))


func _found(e: Dictionary, _w: World, _v: Node) -> void:
	var list := PackedStringArray()
	for k: String in e.items:
		list.append(Words.item(k)[0] + (" %d" % e.items[k] if e.items[k] > 1 else ""))
	top.near(Words.fill(Words.GOT, "、".join(list)))


func _xp(e: Dictionary, _w: World, _v: Node) -> void:
	body.gained(int(e.n))


func _level(e: Dictionary, _w: World, _v: Node) -> void:
	top.news(Words.fill(Words.LEVEL_UP, e.level), "yellow")


func _learned(e: Dictionary, _w: World, _v: Node) -> void:
	top.news(Words.fill(Words.LEARNED, Lines.SKILL[e.id][0]))


func _hurt(e: Dictionary, _w: World, _v: Node) -> void:
	if e.get("soaked", false):
		top.near(Words.NOTICE.soaked)


func _hungry(e: Dictionary, _w: World, _v: Node) -> void:
	top.news(Words.NOTICE.starving if e.get("empty", false) else Words.NOTICE.hungry, "black")


func _settled(_e: Dictionary, w: World, _v: Node) -> void:
	top.title("settled", Lines.clock(w.clock))


func _mate(e: Dictionary, _w: World, _v: Node) -> void:
	top.news(Words.fill(Words.NOTICE[e.e], Words.name_of(e.who)), {"mate_down": "red", "mate_up": "yellow"}.get(e.e, "black"))


func _loaded(_e: Dictionary, _w: World, _v: Node) -> void:
	## Only sent when the newest file was damaged and the copy before it was used.
	top.news(Words.LOADED_BACKUP, "yellow")
