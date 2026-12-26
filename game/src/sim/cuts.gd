class_name Cuts
extends RefCounted
## Scenes that happen to other people while the player is not there. They are short scripts for
## bodies that really exist in the world, so whoever goes there the next day finds what is left.
## The picture follows flags.cut.cam; the player's own body stands still meanwhile.
##
## Words of the script language, one per line:
##   cam PLACE cut|pan      caption KEY           wait S             talk ID (Talks)
##   mutter WHO KEY TONE    say WHO KEY           anim WHO NAME      face WHO PLACE|WHO
##   put WHO ROLE PLACE     go WHO PLACE SPEED    at WHO S (wait until there, S seconds at most)
##   sick TAG PLACE         sgo TAG PLACE SPEED   sat TAG S          sanim TAG NAME
##   knock DOOR person|sick swing DOOR 0|1        break DOOR         latch DOOR 0|1
##   bite TAG WHO           take WHO TAG (the person becomes that infected)    free TAG
##   pack S (the picture runs along with the front of the pack for S seconds)
##   scream WHO how         cue NAME              flag KEY 0|1       leave WHO

const SCENES := {
	"gate": """
		put guard guard gate_man
		put girl girl gate_girl
		cam cut_gate cut
		caption gate
		anim girl idle
		face girl gate_man
		wait 1.0
		knock gate person
		anim girl knock
		wait 1.5
		face guard gate_girl
		wait 0.6
		talk gate_talk
		anim girl idle
		wait 0.3
		latch gate 0
		swing gate 1
		wait 0.7
		go girl gate_in 26
		at girl 3.0
		face guard girl
		wait 0.8
		take girl girl
		sanim girl windup
		wait 0.45
		bite girl guard
		wait 1.5
		cue gate_down
		wait 0.9
	""",
	"pack": """
		cam cut_gate cut
		caption pack
		wait 3.4
		pack 2.6
	""",
	"t102": """
		put stu_a stu_a t102_a
		put stu_b stu_b t102_b
		put stu_c stu_c t102_c
		sick t102_1 t102_door_out
		sanim t102_1 knock
		swing t102 0
		cam cut_t102 cut
		caption t102
		anim stu_c cower
		anim stu_a idle
		anim stu_b idle
		wait 1.4
		knock t102 person
		wait 0.9
		face stu_a t102_door_in
		face stu_b t102_door_in
		wait 1.0
		knock t102 person
		wait 0.8
		talk t102_talk
		go stu_b t102_door_in 40
		at stu_b 4.0
		anim stu_b peek
		wait 0.9
		knock t102 sick
		wait 0.5
		anim stu_b idle
		swing t102 1
		wait 0.35
		sgo t102_1 t102_door_in 150
		sat t102_1 0.5
		bite t102_1 stu_b
		wait 0.7
		mutter stu_a scream1 scream
		go stu_a t102_door_out 104
		wait 1.0
		mutter stu_c wail1 wail
		wait 1.6
		leave stu_a
		leave stu_c
		free t102_1
	""",
	"showers": """
		put stu_a stu_a shower_in
		anim stu_a cower
		sick shower_1 shower_door_out
		sick shower_2 shower_door_out2
		swing showers 1
		cam cut_showers cut
		caption showers
		wait 1.2
		cue drip
		sgo shower_1 shower_mid 22
		wait 1.8
		sgo shower_2 shower_door_in 20
		mutter stu_a breath0 mutter
		wait 1.4
		cue phone
		wait 0.7
		face stu_a shower_mid
		mutter stu_a phone0 wail
		sgo shower_1 shower_near 26
		sat shower_1 2.5
		wait 1.6
		cue drip
		wait 1.5
		cue odd_far
		wait 0.8
		sgo shower_1 shower_door_out 24
		sgo shower_2 shower_door_out2 24
		sat shower_1 5.0
		mutter stu_a breath1 mutter
		wait 1.6
		free shower_1
		free shower_2
	""",
	"canteen": """
		put stu_c stu_c kit_hide
		anim stu_c cower
		sick kit_1 kit_far
		sick kit_2 kit_far2
		swing kitchen 1
		cam cut_canteen cut
		caption canteen
		wait 1.2
		mutter stu_c can0 mutter
		wait 1.1
		go stu_c kit_rack 46
		at stu_c 7.0
		face stu_c kit_far
		wait 0.6
		cue trays
		wait 0.5
		sgo kit_1 kit_out 66
		sgo kit_2 kit_out2 52
		go stu_c kit_hide 92
		at stu_c 4.0
		anim stu_c cower
		mutter stu_c breath0 mutter
		sat kit_1 5.0
		sgo kit_1 kit_door 44
		sat kit_1 5.0
		sgo kit_1 kit_near 34
		sat kit_1 6.0
		wait 1.8
		cue odd_far
		wait 0.9
		sgo kit_1 kit_door 44
		sgo kit_2 kit_far2 30
		sat kit_1 3.0
		sgo kit_1 kit_far 40
		wait 0.8
		mutter stu_c can1 mutter
		wait 2.0
		free kit_1
		free kit_2
	""",
	"lab_dark": """
		put zhe zhe zhe
		sick lab_1 e201_far
		sick lab_2 e201_far2
		sick lab_3 e201_far3
		cam cut_e201 cut
		caption e201
		anim zhe cower
		wait 1.0
		mutter zhe dark0 mutter
		sgo lab_1 e201_out 24
		sgo lab_2 e201_out2 22
		sat lab_1 6.0
		sanim lab_1 knock
		knock e201 sick
		wait 1.6
		mutter zhe breath0 mutter
		wait 1.4
		knock e201 sick
		wait 2.0
		sanim lab_1 idle
		sgo lab_1 e201_far 24
		sgo lab_2 e201_far2 24
		wait 2.6
		mutter zhe breath1 mutter
		wait 1.4
		free lab_1
		free lab_2
		free lab_3
	""",
	"lab_lit": """
		put zhe zhe zhe
		sick lab_1 e201_far
		sick lab_2 e201_far2
		sick lab_3 e201_far3
		cam cut_e201 cut
		caption e201
		anim zhe work
		wait 1.0
		sgo lab_1 e201_out 34
		sgo lab_2 e201_out2 32
		sgo lab_3 e201_out3 30
		wait 1.2
		knock e201 sick
		anim zhe idle
		face zhe e201_out
		sat lab_1 5.0
		sanim lab_1 bang
		sanim lab_2 bang
		knock e201 sick
		mutter zhe lit0 mutter
		wait 0.8
		go zhe zhe_switch 92
		at zhe 1.6
		flag lit_ee2 0
		cue lamp_off
		wait 0.9
		knock e201 sick
		wait 0.7
		break e201
		wait 0.3
		sgo lab_1 zhe_door 96
		sgo lab_2 zhe_mid 90
		scream zhe cut
		cue scene_dark
		wait 1.4
		leave zhe
		free lab_1
		free lab_2
		free lab_3
	""",
}

static var _read := {}


static func script(id: String) -> Array:
	if not _read.has(id):
		var out := []
		for line: String in String(SCENES[id]).split("\n"):
			var words := line.strip_edges().split(" ", false)
			if not words.is_empty():
				out.append(words)
		_read[id] = out
	return _read[id]


static func start(w: World, id: String) -> void:
	w.flags.cut = {"id": id, "t": 0.0, "i": 0, "wait": 0.0, "cam": [w.player.pos.x, w.player.pos.y]}
	w.flags["seen_" + id] = true
	Act._stop_work(w, w.player)
	w.player.brace = ""
	w.cue("cut_start", w.player.pos, {"id": id})
	step(w)


static func stop(w: World) -> void:
	## Called at the end, and at once when something at home cannot wait.
	var id: String = w.flags.cut.id
	var list := script(id)
	for i in range(int(w.flags.cut.i), list.size()):      # what the scene leaves behind stays true
		if list[i][0] in ["leave", "free", "take", "bite", "break", "flag", "swing"]:
			_do(w, w.flags.cut, list[i])
	w.flags.erase("cut")
	w.cue("cut_end", w.player.pos, {"id": id})
	match id:
		"gate":
			Outbreak.panic(w)
		"lab_lit":
			w.flags.zhe_gone = true
		"lab_dark":
			w.flags.zhe_safe = true


static func step(w: World) -> void:
	var c: Dictionary = w.flags.cut
	c.t = float(c.t) + Tune.DT
	if c.id != "gate" and w.tick_n % 10 == 0 and pressed(w):
		stop(w)
		return
	if float(c.wait) > 0.0:
		c.wait = float(c.wait) - Tune.DT
		return
	var list := script(c.id)
	while int(c.i) < list.size():
		if not _do(w, c, list[int(c.i)]):
			return           # still waiting for somebody
		c.i = int(c.i) + 1
		if float(c.wait) > 0.0:
			return
	stop(w)


static func pressed(w: World) -> bool:
	## Something is after the player or at their door: the scene has to give the picture back.
	if w.player.hurt_t > 0.0:
		return true
	for s in w.sick:
		if s.delay > 0.0 or s.tag != "" or s.group == "street":
			continue
		if w.campus.in_zone(s.pos, "base") or (s.mode == "bang" and s.door in ["base_e", "base_s"] and (s.tgt != "" or s.heat > 4.0)) or (s.mode == "chase" and s.tgt == "player" and s.pos.distance_to(w.player.pos) < 200.0):
			return true
	return false


static func infected(w: World, tag: String) -> Sick:
	for s in w.sick:
		if s.tag == tag:
			return s
	return null


static func cast(w: World, id: String, role: String, at: Vector2) -> Passer:
	var q := w.passer(id)
	if q == null:
		q = Passer.new()
		q.id = id
		q.role = role
		q.look = absi(id.hash()) % 6
		w.crowd.append(q)
	q.gone = false
	q.pos = at
	q.post = at
	q._prev = at
	q.going = false
	q.enter("act")
	q.anim = "idle"
	q.vel = Vector2.ZERO
	q.drop_path()
	return q


static func _place(w: World, k: String) -> Vector2:
	var b := w.passer(k)
	if b != null:
		return b.pos
	var s := infected(w, k)
	return s.pos if s != null else w.anchor(k)


static func _do(w: World, c: Dictionary, a: PackedStringArray) -> bool:
	## One word of the script. False = not finished, ask again next tick.
	match a[0]:
		"cam":
			var at := w.anchor(a[1])
			c.cam = [at.x, at.y]
			w.cue("cut_move", at, {"id": c.id, "how": a[2]})
		"caption":
			w.cue("caption", w.eye(), {"key": a[1]})
		"pack":
			if not c.has("run"):
				c.run = float(c.t)
			var front := Vector2.ZERO
			var n := 0
			for s in w.sick:
				if s.group == "wave" and s.delay <= 0.0 and s.mode == "enter":
					front += s.pos
					n += 1
			if n > 0:
				front /= n
				c.cam = [front.x, front.y]
				if not c.has("pan"):
					c.pan = true
					w.cue("cut_move", front, {"id": c.id, "how": "pan"})
			return n == 0 or float(c.t) - float(c.run) > a[1].to_float()
		"wait":
			c.wait = a[1].to_float()
		"talk":
			w.talk(a[1])
		"say":
			w.say(a[1], a[2])
		"mutter":
			var q := w.passer(a[1])
			if q != null:
				w.mutter(q, a[2], a[3])
		"put":
			cast(w, a[1], a[2], w.anchor(a[3]))
		"anim":
			var q := w.passer(a[1])
			if q != null:
				q.anim = a[2]
		"face":
			var q := w.passer(a[1])
			if q != null:
				q.face = (_place(w, a[2]) - q.pos).normalized()
		"go":
			var q := w.passer(a[1])
			if q != null:
				q.anim = "idle"
				q.post = w.anchor(a[2])
				q.speed = a[3].to_float()
				q.going = true
				q.t = 0.0
		"at":
			var q := w.passer(a[1])
			return q == null or not q.going or q.t > a[2].to_float()
		"sick":
			if infected(w, a[1]) == null:
				var s := Setup._sick(w, "far", w.anchor(a[2]))
				s.tag = a[1]
				s.enter("act")
		"sgo":
			var s := infected(w, a[1])
			if s != null:
				s.goal = w.anchor(a[2])
				s.pace = a[3].to_float()
				s.going = true
				s.anim = "idle"
				s.t = 0.0
		"sat":
			var s := infected(w, a[1])
			return s == null or not s.going or s.t > a[2].to_float()
		"sanim":
			var s := infected(w, a[1])
			if s != null:
				s.anim = a[2]
		"knock":
			var d: Door = w.doors[a[1]]
			d._shake = maxf(d._shake, 0.35 if a[2] == "person" else 0.7)
			w.cue("knocking", d._mid, {"id": d.id, "kind": a[2]})
		"latch":
			(w.doors[a[1]] as Door).latched = a[2] == "1"
			w._dirty = true
		"swing":
			var d: Door = w.doors[a[1]]
			if not d.broken and d.open != (a[2] == "1"):
				d.open = a[2] == "1"
				w._dirty = true
				w.cue("door", d._mid, {"id": d.id, "open": d.open, "quiet": true, "who": "scene"})
		"break":
			Gear.break_door(w, w.doors[a[1]])
		"take":
			var q := w.passer(a[1])
			if q != null and not q.gone:
				q.gone = true
				var s := Setup._sick(w, "lane", q.pos)
				s.tag = a[2]
				s.role = q.role
				s.look = q.look
				s.face = q.face
				s.home = q.pos
				s.enter("act")
		"bite":
			var s := infected(w, a[1])
			var q := w.passer(a[2])
			if s != null and q != null and not q.mode in ["hit", "down"] and not q.gone:
				if s.pos.distance_to(q.pos) > 13.0:
					s.pos = q.pos + (s.pos - q.pos).normalized() * 12.0
				s.going = false
				Visitors.caught(w, q, s)
		"free":
			var s := infected(w, a[1])
			if s != null:
				s.tag = ""
				s.going = false
				s.home = s.pos
				if s.mode == "act":
					s.enter("idle")
		"scream":
			var q := w.passer(a[1])
			if q != null:
				w.cue("scream", q.pos, {"who": q.id, "how": a[2]})
		"leave":
			var q := w.passer(a[1])
			if q != null and not q.mode in ["hit", "down"]:
				q.gone = true
		"flag":
			w.flags[a[1]] = a[2] == "1"
		"cue":
			w.cue(a[1], w.eye(), {})
	return true
