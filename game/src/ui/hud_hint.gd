extends UiBit
## One lesson at a time, on a yellow note, only when it is useful and only until the player
## has done it. What was learned is remembered for the whole session, so a second run
## starts clean.

static var learned := {}

const ONCE := {"tasks": 8.0, "map": 8.0, "ext": 9.0, "baby": 9.0, "fire": 6.0, "alarm": 5.0, "blind": 5.0}      ## said once: seconds after which it counts as read

const URGENT := ["strike", "shove", "revive", "blind", "baby", "fire", "fire_hold", "alarm", "ext", "lock"]
const READ := 5.0          ## so long a note stays once it is there, unless something urgent comes up or it has been done

var _now := ""
var _t := 0.0
var _w := 0
var _parts: Array = []
var _quiet := 0.0
var _look := 0
var _from := 0.0
var _wait := {}
var _near_sick := 1e9
var _closing := 0.0        ## how long the stalls have been packing up
var _night := false
var _alarm := Vector2.INF
var mute := false          ## nothing to teach just now
var _mute := 0.0           ## seconds of the night the speaker stood ready and silent


func clear() -> void:
	_now = ""
	_said = ""
	_t = 0.0
	_quiet = 0.6
	_from = -1.0
	_closing = 0.0
	_wait.clear()
	snap(0.0)


func done(id: String) -> void:
	learned[id] = true
	if _now.trim_suffix("_hold") == id:
		_now = ""
		_quiet = 0.7


func box_of(list: Array[Rect2]) -> void:
	if shown > 0.3:
		list.append(Rect2(position, Vector2(_w, 19) * UiLook.u))


func event(e: Dictionary) -> void:
	match String(e.e):
		"song_start":        # trying it out in the afternoon does not teach what it is for
			done("test")
			_mute = -40.0
			if _night:
				done("song")
		"on_cart":
			done("cart")
		"put":
			done("drop")
		"grab":
			if e.get("kind", "") == "speaker":
				done("push")
		"full":
			if not learned.has("drop") and e.get("why", "") != "baby":      # nothing one could put down
				_wait["drop"] = 6.0
		"swing":
			done("strike")
			done("shove")
		"spray_empty":
			done("ext")
		"baby_home":
			done("baby")
		"fire_out":
			if e.get("by", "") == "ext":
				done("fire")
		"sick_blind":
			if not learned.has("blind"):
				_wait["blind"] = 7.0
		"car_alarm":
			if e.get("on", false) and not learned.has("alarm"):
				_alarm = e.pos
				_wait["alarm"] = 9.0
		"ate", "munch":
			done("meal")
		"mate_up":
			done("revive")
		"volume", "shove", "throw", "call", "turn", "plug":
			done(e.e)


func frame(w: World, dt: float) -> void:
	var p := w.player
	if _from < 0.0:
		_from = p.walked
	if p.walked - _from > 40.0:
		done("move")
	if p.running:
		done("run")
	if p.sneak and p.vel.length() > 5.0:
		done("sneak")
	_night = w.phase == "night"
	_mute = _mute + dt if _night and not w.speaker().playing and Gear.can_play(w) == "" and not w.campus.in_zone(p.pos, "base") else minf(_mute, 0.0)
	_closing = _closing + dt if w.phase == "day" and w.is_set("closing") else 0.0
	for k: String in _wait.keys():
		_wait[k] -= dt
		if _wait[k] <= 0.0:
			_wait.erase(k)
	_look -= 1
	if _look <= 0:          # conditions change slowly; five looks a second are enough
		_look = 12
		var next := _wants(w)
		if next != _now and (_now == "" or _t > (1.2 if next in URGENT or _now in URGENT else READ)):
			_now = next if _quiet <= 0.0 else ""
			_t = 0.0
	_quiet = maxf(0.0, _quiet - dt)
	_t += dt
	var lesson := _now.trim_suffix("_hold")
	if ONCE.has(lesson) and _t > ONCE[lesson]:
		done(lesson)
	if _now != "" and _t > 14.0:      # said long enough; bring it up again later if it still matters
		_quiet = 20.0
		_now = ""
	want = 1.0 if _now != "" else 0.0
	if _now != "" and says(_now):
		_parts = UiLook.parts(Words.HINT[_now])
		_w = UiLook.parts_width(_parts) + 18
	fade(dt)
	if shown > 0.0:
		put((UiLook.size.x - _w) / 2, UiLook.size.y - 29 + (1.0 - shown) * 5.0)


func _wants(w: World) -> String:
	if Settings.data.get("hints", true) == false:      # core/settings.gd has no such switch yet; it works as soon as there is one
		return ""
	var s := _pick(w)
	if s == "fire" and Spray.ready(w) != null:
		return "fire_hold"
	return s + "_hold" if s in ["push", "plug"] and not Settings.on("toggle_grab") else s


func _pick(w: World) -> String:
	var p := w.player
	if p.hp <= 0 or w.is_set("resting") or mute:
		return ""
	if w.flags.has("lock"):
		return _new("lock")
	var sp := w.speaker()
	if _wait.has("drop"):
		return _new("drop")
	if p.cradle and not learned.has("baby"):
		return "baby"
	if _wait.has("blind") and not learned.has("blind"):
		return "blind"
	if not learned.has("ext") and Spray.ready(w) != null and p.grab == "":
		return "ext"
	if not learned.has("fire") and w.fires.any(func(f: Fire) -> bool: return f.gap(p.pos) < 150.0 and _lit(w, f)):
		return "fire"
	if _wait.has("alarm") and _alarm.distance_to(p.pos) < Tune.L_ALARM * 16.0 and not learned.has("alarm"):
		return "alarm"
	match w.phase:
		"eve":                   # a new game begins here, so this is where the keys are learned
			if not learned.has("move"):
				return "move"
			if Eve.goal(w) in ["eve_book", "eve_out"]:
				if not learned.has("map"):
					return "map"
				if not learned.has("tasks"):
					return "tasks"
		"day":
			if not learned.has("move"):
				return "move"
			if p.grab == "speaker":
				return _new("plug")
			if p.grab.begins_with("table"):
				return _new("turn")
			if _closing > 6.0 and Story.calm(w):      # not at once: 大西瓜 twisting her ankle should be seen
				return _new("hurry")
			if not w.is_set("tested"):
				if sp.socket != "":
					return _new("test")
				if sp.pos.distance_to(p.pos) < 60.0:
					return _new("push")
		"night":
			_near_sick = 1e9
			var hunted := false
			for s in w.sick:
				if s.delay <= 0.0 and s.group != "street":
					var d := s.pos.distance_to(p.pos)
					if d < 180.0 and w.sees(p.pos, s.pos, false):
						_near_sick = minf(_near_sick, d)
						hunted = hunted or (s.tgt == "player" and s.mode in ["chase", "windup", "lunge"])
			if _near_sick < 44.0 or (hunted and _near_sick < 80.0):
				var fight := "strike" if Act.armed(w) != null else "shove"
				if p.grab == "" and not p.cradle and Spray.ready(w) == null and not learned.has(fight):
					return fight
			for m: Mate in w.mates.values():
				if m.mode == "down" and not learned.has("revive"):
					return "revive"
			if p.hp < Tune.HP_MAX and not hunted and (w.held("bandage") != null or w.held("kit") != null):
				return "heal"         # not a lesson but a reminder, so it comes back every time
			if Items.open(w) and not hunted:
				if not learned.has("settled"):
					return "settled"
				if p.food <= Tune.FOOD_LOW and w.campus.in_zone(p.pos, "base") and not learned.has("meal"):
					return "meal"
			if _near_sick < 175.0 and not hunted:
				if not learned.has("sneak") and p.grab == "":
					return "sneak"
				if w.held("can") != null and not learned.has("throw"):
					return "throw"
			if sp.playing and sp.song > 1.5 and not learned.has("volume"):
				return "volume"
			var man: Mate = w.mates.man
			if man.mode != "ride" and not w.campus.in_zone(man.pos, "base") and w.cart().pos.distance_to(p.pos) < 70.0 and not learned.has("cart"):
				return "cart"
			for m: Mate in w.mates.values():
				if m.mode in ["work", "wait", "stay", "hide"] and m.id != "man" and m.pos.distance_to(p.pos) < 90.0 and not learned.has("call"):
					return "call"
			if w.phase_t > 14.0 and Gear.can_play(w) == "" and not sp.playing and (not learned.has("song") or (_mute > 45.0 and Story.missing(w) > 0)):
				return "song"
			if w.phase_t > 20.0 and p.bag.size() > 1 and not learned.has("bag"):
				return "bag"
			if w.phase_t > 34.0 and not learned.has("book"):
				return "book"
			if w.phase_t > 8.0 and p.vel.length() > 40.0 and not learned.has("run"):
				return "run"
			if not Items.open(w):
				return ""
			if w.campus.in_zone(p.pos, "base") and not learned.has("stash") and _loose(w) >= 6:
				return "stash"
			if p.grab == "" and not learned.has("map") and not w.campus.in_zone(p.pos, "base"):
				return "map"
		"dawn":
			if w.campus.in_zone(p.pos, "base"):
				return _new("stash") if Items.open(w) and _loose(w) >= 6 else ""
			if w.is_set("planned") and not learned.has("tasks"):
				return "tasks"
			if not learned.has("map"):
				return "map"
			if p.hp < Tune.HP_MAX and (w.held("bandage") != null or w.held("kit") != null):
				return "heal"
	return ""


static func _lit(w: World, f: Fire) -> bool:
	## Whether the player sees the flames; what burns stands in the way of its own middle.
	var r := f.rect().grow(6.0)
	return w.sees(w.player.pos, w.player.pos.clamp(r.position, r.end), false)


static func _loose(w: World) -> int:
	var n := 0
	for tid: String in w.player.bag:
		var th: Thing = w.things[tid]
		n += th.n if th.kind in Items.MATS else 0
	return n


static func _new(id: String) -> String:
	return "" if learned.has(id) else id


func _draw() -> void:
	var pen := UiPen.new(self)
	pen.box(2, 2, _w, 19, Color(UiLook.INK, 0.35))
	pen.box(0, 0, _w, 19, UiLook.INK)
	pen.box(1, 1, _w - 2, 17, UiLook.YELLOW)
	pen.box(1, 1, _w - 2, 4, Color("ecb44a"))
	pen.box(1, 17, _w - 2, 1, Color("c98236"))
	pen.rich(_parts, 9, 4, UiLook.INK1)
