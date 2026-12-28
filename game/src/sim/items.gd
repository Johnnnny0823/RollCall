class_name Items
extends RefCounted
## What can be carried, worn, searched for and made, and what doing things teaches you.
## Names and descriptions are in Lines.ITEM, Lines.MAKE and Lines.SKILL.

const STACK := 5             ## materials pile up to this many in one slot
const BAG := 6               ## slots of the shoulder bag everybody has
const PACK := 6              ## and what a hiking pack adds
const MATS := ["cloth", "tape", "wood", "scrap", "plate", "pick", "alcohol"]
const PINS := 3             ## most pins a lock can have
const WEAR := {"mop": "weapon", "bat": "weapon", "spike": "weapon", "spear": "weapon", "pole": "weapon", "ext": "weapon", "sleeve": "body", "pad": "body", "pack": "back"}
## dmg out of Tune.SICK_HP, reach and arc of the swing, seconds, breath, push, noise, hits it lasts
const WEAPON := {
	"mop": {"dmg": 2.0, "reach": 31.0, "arc": 0.15, "time": 0.50, "land": 0.18, "cost": 13.0, "knock": 0.62, "loud": 5.0, "hp": 18.0},
	"bat": {"dmg": 3.4, "reach": 27.0, "arc": 0.25, "time": 0.52, "land": 0.18, "cost": 16.0, "knock": 0.80, "loud": 7.0, "hp": 30.0},
	"spike": {"dmg": 5.0, "reach": 27.0, "arc": 0.25, "time": 0.56, "land": 0.20, "cost": 17.0, "knock": 0.55, "loud": 6.0, "hp": 24.0},
	"spear": {"dmg": 4.0, "reach": 38.0, "arc": 0.70, "time": 0.46, "land": 0.14, "cost": 13.0, "knock": 0.45, "loud": 3.5, "hp": 22.0},
	"pole": {"dmg": 1.6, "reach": 46.0, "arc": 0.72, "time": 0.60, "land": 0.20, "cost": 14.0, "knock": 1.30, "loud": 3.5, "hp": 26.0},      ## keeps them away rather than hurting them
	"ext": {"dmg": 3.0, "reach": 25.0, "arc": 0.25, "time": 0.66, "land": 0.26, "cost": 21.0, "knock": 1.05, "loud": 10.0, "hp": 12.0},      ## once it is empty
}
const ARMOUR := {"sleeve": 1.0, "pad": 2.0}      ## bites it takes instead of you
const FOOD := {"bread": Tune.BREAD, "yam": Tune.BREAD * 0.75}
const RECIPES := [
	{"id": "bandage", "need": {"cloth": 2}, "time": 2.4},
	{"id": "kit", "need": {"alcohol": 1, "cloth": 2}, "time": 3.4},
	{"id": "ring", "need": {"can": 1, "scrap": 1}, "time": 2.8},
	{"id": "pick", "need": {"scrap": 1}, "time": 2.2},
	{"id": "sleeve", "need": {"cloth": 2, "tape": 2}, "time": 4.2},
	{"id": "pad", "need": {"plate": 2, "cloth": 2, "tape": 2}, "time": 6.5},
	{"id": "spear", "need": {"mop": 1, "scrap": 1, "tape": 1}, "time": 4.0},
	{"id": "spike", "need": {"wood": 2, "scrap": 2}, "time": 4.6},
	{"id": "mend", "need": {"tape": 1}, "time": 2.0},
	{"id": "board", "need": {"wood": 2, "scrap": 1}, "time": 3.6},
]
const BOARD := 70.0          ## damage a boarded door takes before the door itself does
const SKILLS := ["body", "arm", "hand", "calm"]
const SKILL_MAX := 3

## Cupboards and boxes worth a look after dark: tile position, first item is certain.
const SPOTS := {
	"base_shelf": [3.5, 4.0, ["cloth", "bread", "tape", "scrap"]],
	"base_cab": [19.25, 4.0, ["tape", "cloth", "scrap", "wood"]],
	"med": [74.0, 4.0, ["bandage", "cloth", "cloth", "tape"]],
	"bed_a": [65.0, 5.4, ["cloth", "cloth", "bandage", "cloth"]],       ## the sheets
	"bed_b": [68.0, 5.4, ["cloth", "cloth", "bread", "cloth"]],
	"desk": [78.0, 6.0, ["cloth", "tape", "bandage", "scrap"]],
	"rack": [35.0, 4.0, ["scrap", "tape", "scrap", "tape"]],
	"tools": [76.0, 29.0, ["scrap", "tape", "wood", "scrap"]],
	"crates": [79.0, 35.0, ["wood", "wood", "scrap", "cloth"]],
	"coop_shelf": [6.5, 27.5, ["bread", "can", "cloth", "tape"]],
	"snack": [13.0, 25.0, ["bread", "bread", "can", "tape"]],
	"bins": [45.75, 9.375, ["can", "cloth", "scrap", "can"]],
	"case": [51.0, 28.0, ["tape", "scrap", "cloth", "tape"]],
	"bins_big": [4.0, 34.25, ["wood", "can", "scrap", "cloth"]],
	"stack": [11.0, 38.5, ["wood", "wood", "scrap", "tape"]],
	"stall0": [33.0, 23.875, ["bread", "cloth", "can", "tape"]],
	"stall3": [49.0, 23.875, ["cloth", "can", "wood", "tape"]],
	"bikes": [21.5, 30.0, ["scrap", "scrap", "tape", "cloth"]],
	"tent": [70.0, 41.0, ["cloth", "wood", "tape", "wood"]],
}


# --------------------------------------------------------------------------
# Things
# --------------------------------------------------------------------------
static func spawn(w: World, kind: String, at: Vector2, n := 1, id := "") -> Thing:
	var th := Thing.new()
	w.born += 1
	th.id = id if id != "" else "%s_n%d" % [kind, w.born]
	th.kind = kind
	th.pos = at
	th._prev = at
	th.n = n
	th.hp = full(kind)
	w.things[th.id] = th
	return th


static func full(kind: String) -> float:
	if WEAPON.has(kind):
		return WEAPON[kind].hp
	return ARMOUR.get(kind, 0.0)


static func worn(w: World, slot: String) -> Thing:
	return w.things.get(w.player.gear.get(slot, ""))


static func have(w: World, kind: String) -> int:
	## How many of a kind are at hand, the weapon in use included.
	var n := 0
	for tid: String in w.player.bag:
		var th: Thing = w.things[tid]
		if th.kind == kind:
			n += th.n
	var armed := worn(w, "weapon")
	return n + (1 if armed != null and armed.kind == kind else 0)


static func at_hand(w: World, kind: String) -> int:
	## The same, and at home also what lies in the box.
	var n := have(w, kind)
	if w.campus.in_zone(w.player.pos, "base"):
		n += int(stashed(w).get(kind, 0))
	return n


static func stow(w: World) -> int:
	## One press puts away everything that is only material. Food, dressings and weapons stay in the bag.
	var p := w.player
	var n := 0
	for tid: String in p.bag.duplicate():
		var th: Thing = w.things[tid]
		if not th.kind in MATS or th.kind == "pick":
			continue
		n += th.n
		p.bag.erase(tid)
		var pile: Thing = null
		for q: Thing in w.things.values():
			if q.at == "stash" and q.kind == th.kind:
				pile = q
		if pile != null:
			pile.n += th.n
			w.things.erase(tid)
		else:
			th.at = "stash"
			th.pos = w.anchor("stash")
	if n > 0:
		w.cue("stash", w.anchor("stash"), {"n": n})
	return n


static func unstow(w: World, kind: String) -> void:
	for th: Thing in w.things.values():
		if th.at != "stash" or th.kind != kind:
			continue
		var cut := mini(STACK, th.n)
		var part := spawn(w, kind, w.player.pos, cut)
		if not Act.take(w, part):       # what found no room never left the box
			cut -= part.n
			w.things.erase(part.id)
		th.n -= cut
		if th.n <= 0:
			w.things.erase(th.id)
		return


static func spend(w: World, kind: String, n: int) -> void:
	var p := w.player
	for tid: String in p.bag.duplicate():
		var th: Thing = w.things[tid]
		if th.kind != kind or n <= 0:
			continue
		var cut := mini(n, th.n)
		th.n -= cut
		n -= cut
		if th.n <= 0:
			p.bag.erase(tid)
			w.things.erase(tid)
	var armed := worn(w, "weapon")
	if n > 0 and armed != null and armed.kind == kind:
		p.gear.weapon = ""
		w.things.erase(armed.id)
		n -= 1
	if n > 0 and w.campus.in_zone(p.pos, "base"):
		for th: Thing in w.things.values():
			if th.at == "stash" and th.kind == kind and n > 0:
				var cut := mini(n, th.n)
				th.n -= cut
				n -= cut
				if th.n <= 0:
					w.things.erase(th.id)


static func used(w: World) -> int:
	## Slots taken. The supply crate is carried in both arms, not in the bag.
	var n := 0
	for tid: String in w.player.bag:
		n += 0 if (w.things[tid] as Thing).kind == "crate" else 1
	return n


static func slots(w: World) -> int:
	return BAG + (PACK if worn(w, "back") != null else 0)


static func give(w: World, kind: String, n: int) -> void:
	## Into the bag, or onto the floor when it is full.
	var th := spawn(w, kind, w.player.pos, n)
	if not Act.take(w, th):
		Act.lay(w, th)


# --------------------------------------------------------------------------
# Wearing
# --------------------------------------------------------------------------
static func wear(w: World, th: Thing) -> void:
	if th == null or not WEAR.has(th.kind) or not th.id in w.player.bag:
		return
	var p := w.player
	var slot: String = WEAR[th.kind]
	var old := worn(w, slot)
	p.bag.erase(th.id)
	p.gear[slot] = th.id
	th.at = "worn"
	if old != null:
		old.at = "hand"
		p.bag.append(old.id)
	w.cue("wear", p.pos, {"kind": th.kind, "slot": slot})


static func unwear(w: World, slot: String) -> void:
	var th := worn(w, slot)
	if th == null:
		return
	var p := w.player
	p.gear[slot] = ""
	if used(w) >= slots(w):       # taking the pack off may leave too much in the bag, so it goes on the floor
		th.at = ""
		Act.lay(w, th)
	else:
		th.at = "hand"
		p.bag.append(th.id)
	while used(w) > slots(w):
		Act.put_down(w, p.bag.back())
	w.cue("unwear", p.pos, {"kind": th.kind, "slot": slot})


static func wear_down(w: World, slot: String, by: float) -> void:
	var th := worn(w, slot)
	if th == null:
		return
	th.hp -= by
	if th.hp > 0.0:
		return
	w.player.gear[slot] = ""
	w.things.erase(th.id)
	w.cue("gear_broken", w.player.pos, {"kind": th.kind, "slot": slot})


# --------------------------------------------------------------------------
# Making
# --------------------------------------------------------------------------
static func recipe(id: String) -> Dictionary:
	for r: Dictionary in RECIPES:
		if r.id == id:
			return r
	return {}


static func why_not(w: World, id: String) -> String:
	## Empty when it can be made here and now, otherwise a key into Lines.WHY.
	var r := recipe(id)
	if r.is_empty() or not open(w):
		return "mats"
	if id == "mend":
		var th := worn(w, "weapon")
		if th == null:
			return "no_weapon"
		if th.hp > full(th.kind) * 0.9:
			return "whole"
	if id == "board" and board_door(w) == null:
		return "no_door"
	for k: String in r.need:
		if at_hand(w, k) < int(r.need[k]):
			return "mats"
	return ""


static func board_door(w: World) -> Door:
	var best: Door = null
	for id: String in ["base_e", "base_s"]:
		var d: Door = w.doors[id]
		if (d.open and not d.broken) or d.plank >= BOARD or not w.campus.in_zone(w.player.pos, "base"):
			continue
		if d._mid.distance_to(w.player.pos) < 46.0 and (best == null or d._mid.distance_to(w.player.pos) < best._mid.distance_to(w.player.pos)):
			best = d
	return best


static func made(w: World, id: String) -> void:
	if why_not(w, id) != "":
		w.cue("make_no", w.player.pos, {"why": why_not(w, id)})
		return
	var r := recipe(id)
	var door := board_door(w)
	for k: String in r.need:
		spend(w, k, r.need[k])
	match id:
		"mend":
			var th := worn(w, "weapon")
			th.hp = minf(full(th.kind), th.hp + full(th.kind) * 0.5)
		"board":
			if door.broken:         # a leaf of planks where the door was
				door.broken = false
				door.open = false
				door.slide = 0.0
				door.hp = door._hp_max * 0.5
			door.plank = BOARD
			w._dirty = true
			w.noise(door._mid, 8.0, "table", "player")
			w.note("boarded")
		_:
			give(w, id, 2 if id == "pick" else 1)
			if id == "pad":
				w.flags.made_pad = true
				w.note("made_pad")
			var th: Thing = w.things.get(w.player.gear.get(WEAR.get(id, ""), ""))
			if WEAPON.has(id) and th != null and th.kind == id:
				th.hp = full(id) * (1.0 + 0.25 * w.player.skill.hand)
	w.cue("made", w.player.pos, {"id": id})
	gain(w, 6, "make")


# --------------------------------------------------------------------------
# Searching
# --------------------------------------------------------------------------
static var _far := {}        ## places of the big campus: id -> {pos, kind, lock, pool}


static func know(campus: Campus) -> void:
	## Called once the map is loaded. The old quad's places are the table above.
	if not _far.is_empty():
		return
	for id: String in SPOTS:
		_far[id] = {"pos": Vector2(SPOTS[id][0], SPOTS[id][1]) * 16.0, "kind": "cupboard", "lock": 0, "pool": SPOTS[id][2]}
	var more: Dictionary = campus.data.get("spots", {})
	for id: String in more:
		_far[id] = {"pos": Vector2(more[id].x, more[id].y), "kind": more[id].kind, "lock": int(more[id].lock), "pool": more[id].pool}


static func spots(w: World) -> Dictionary:
	know(w.campus)
	return _far


static func spot_at(id: String) -> Vector2:
	return _far[id].pos if _far.has(id) else Vector2(SPOTS[id][0], SPOTS[id][1]) * 16.0


static func nearest(w: World, kind: String) -> String:
	## The closest place nobody has gone through yet that is certain to hold some of it. A lock counts as a detour.
	var from := w.campus.under(w.player.pos)
	var best := ""
	var least := INF
	for id: String in spots(w):
		var s: Dictionary = _far[id]
		if s.pool[0] != kind or w.is_set("searched_" + id):
			continue
		var far: float = w.campus.under(s.pos).distance_to(from) + 480.0 * lock_of(w, id)
		if w.campus.region_of(s.pos) != w.campus.region_of(w.player.pos):
			far += 240.0
		if far < least:
			least = far
			best = id
	return best


static func lock_of(w: World, id: String) -> int:
	## Pins that still have to be set before it opens. 0 = not locked.
	var s: Dictionary = spots(w).get(id, {})
	if s.is_empty() or w.is_set("picked_" + id):
		return 0
	return int(s.lock)


static func stashed(w: World) -> Dictionary:
	## What lies in the box at home: kind -> how many.
	var out := {}
	for th: Thing in w.things.values():
		if th.at == "stash":
			out[th.kind] = int(out.get(th.kind, 0)) + th.n
	return out


static func in_front(w: World, id: String) -> bool:
	## Close is not enough: somebody has to be able to stand there and see it, not lean on the
	## other side of the wall.
	var at := spot_at(id)
	for k in 8:
		var side := at + Vector2.from_angle(k * TAU / 8.0) * 26.0
		if w.campus._clear_static(side, Tune.BODY) and w.sees(w.player.pos, side, false):
			return true
	return false


static func search(w: World, id: String) -> void:
	## What is inside depends on the afternoon's number and the place, not on who came first.
	if w.is_set("searched_" + id):
		return
	w.flags["searched_" + id] = true
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("%d %s" % [w.seed_value, id])
	var pool: Array = spots(w)[id].pool
	var got := {pool[0]: 1 + (1 if pool[0] in MATS and dice.randf() < 0.5 else 0)}
	for i in dice.randi_range(0, 2):
		var k: String = pool[dice.randi_range(1, pool.size() - 1)]
		got[k] = int(got.get(k, 0)) + 1
	for k: String in got:
		if k in MATS:
			give(w, k, got[k])
		else:
			for i in int(got[k]):
				give(w, k, 1)
	w.cue("found", w.player.pos, {"id": id, "items": got})
	gain(w, 3, "search")


# --------------------------------------------------------------------------
# Learning
# --------------------------------------------------------------------------
static func next_level(level: int) -> int:
	return 30 + 20 * level


static func open(w: World) -> bool:
	## Hunger, experience, searching and making things begin once the classroom has been
	## safe for the first time. Until then the night is only about getting there.
	return w.is_set("settled")


static func settle(w: World) -> void:
	if open(w):
		return
	w.flags.settled = true
	w.player.food = Tune.FOOD_FIRST
	w.cue("settled", w.player.pos)
	w.note("settled")
	_grow(w)          # what the way here has taught counts from the start


static func gain(w: World, n: int, why: String) -> void:
	w.player.xp += n
	if open(w):
		w.cue("xp", w.player.pos, {"n": n, "why": why})
		_grow(w)


static func feed(w: World, n: float) -> void:
	w.player.food = minf(Tune.FOOD, w.player.food + n)


static func _grow(w: World) -> void:
	var p := w.player
	while p.xp >= next_level(p.level):
		p.xp -= next_level(p.level)
		p.level += 1
		p.points += 1
		w.cue("level", p.pos, {"level": p.level, "points": p.points})


static func learn(w: World, id: String) -> void:
	var p := w.player
	if not open(w) or p.points <= 0 or not p.skill.has(id) or int(p.skill[id]) >= SKILL_MAX:
		return
	p.points -= 1
	p.skill[id] = int(p.skill[id]) + 1
	if id == "body":
		p.stamina_max += 12.0
		p.stamina += 12.0
	w.cue("learned", p.pos, {"id": id, "n": p.skill[id]})


# --------------------------------------------------------------------------
# Choices made on the bag page
# --------------------------------------------------------------------------
static func choice(w: World, k: String, v: String) -> void:
	var p := w.player
	if p.hp <= 0 or k in ["duty", "plan", "horn", "zhe", "stu", "can"]:
		return
	if p.grab != "":           # both hands are needed
		Gear.release(w, p)
	Act._stop_work(w, p)
	p.brace = ""
	match k:
		"wear":
			wear(w, w.things.get(v))
		"unwear":
			unwear(w, v)
		"drop":
			if v in p.bag:
				Act.put_down(w, v)
		"learn":
			learn(w, v)
		"stash":
			if w.campus.in_zone(p.pos, "base"):
				stow(w)
		"unstash":
			if w.campus.in_zone(p.pos, "base"):
				unstow(w, v)
		"use":
			if not v in p.bag:
				return
			var kind: String = (w.things[v] as Thing).kind
			if FOOD.has(kind):
				Act.start_work(w, "bread", 1.4, v)
			elif not kind in ["kit", "bandage"]:
				return
			elif p.hp < Tune.HP_MAX:
				Act.start_work(w, "heal", 1.8, v)
			else:
				w.cue("heal_no", p.pos, {"why": "well"})
		"make":
			var why := why_not(w, v)
			if why != "":
				w.cue("make_no", p.pos, {"why": why})
			else:
				Act.start_work(w, "make", float(recipe(v).time) * (1.0 - 0.15 * p.skill.hand), v)
