extends RefCounted
## Third part of audio_check: the day of the fair. What lasts must start and stop with the world, the
## pram must be followed about, and two hundred people, three alarms and four fires at once must
## leave room for the one sound that matters. `t` is the node of audio_check_body.gd.

const POOL := AudioVoices.NEAR + AudioVoices.FAR

var t: Node


func _init(body: Node) -> void:
	t = body


func _quiet_day() -> World:
	var w := Scenes.day(3, "a", 0.5)
	w.sick.clear()
	w.crowd.clear()
	return w


func _loops(audio: AudioDirector, head: String) -> Array:
	## Keys of the loops that can be heard.
	return audio.voices._loops.keys().filter(func(k: String) -> bool: return k.begins_with(head) and audio.voices._loops[k].p.playing)


# --------------------------------------------------------------------------
# 9. What goes on, and stops
# --------------------------------------------------------------------------
func fair() -> void:
	print("--- fair")
	var audio: AudioDirector = t.audio
	var w := _quiet_day()
	audio.bind(w)
	# cars
	var cars: Array = w.campus.data.cars
	w.player.pos = Cars.middle(cars[0]) + Vector2(60, 60)
	for q: Dictionary in cars.slice(0, 2):
		Cars.set_off(w, q)
	audio.consume(w.events.duplicate(), w)
	t._ahead(w, 30)
	var two := _loops(audio, "alarm")
	t.say(two.size() == 2 and String(two[0]).get_slice(":", 1) != String(two[1]).get_slice(":", 1), "two cars, two different alarms: %s" % [two])
	for q: Dictionary in cars.slice(2, 12):
		Cars.set_off(w, q)
	t._ahead(w, 30)
	var many := _loops(audio, "alarm").size()
	w.events.clear()
	for i in int(Tune.ALARM_TIME / Tune.DT) + 2:
		Cars.step(w)
	audio.consume(w.events.duplicate(), w)
	w.events.clear()
	t._ahead(w, 60)
	t.say(many <= AudioFair.ALARMS and _loops(audio, "alarm").is_empty() and not audio.voices._loops.keys().any(func(k: String) -> bool: return k.begins_with("alarm")),
		"twelve cars: %d heard, and after %d s none is left on" % [many, int(Tune.ALARM_TIME)])
	# fire: the level goes with the size
	var f := Fire.new()
	f.id = "x"
	f.pos = w.player.pos + Vector2(90, 0)
	w.fires.append(f)
	var levels := []
	for size: float in [0.15, 0.5, 1.0]:
		f.size = size
		t._ahead(w, 60)
		var sum := 0.0
		for k: String in _loops(audio, "fire"):
			sum += pow(audio.voices._loops[k].now, 2.0)
		levels.append(snappedf(linear_to_db(sqrt(sum) + 1e-6), 0.1))
	for i in 6:
		var g := Fire.new()
		g.id = "y%d" % i
		g.size = 1.0
		g.pos = f.pos + Vector2(80 * i, 60)
		w.fires.append(g)
	t._ahead(w, 60)
	var burning := {}
	for k: String in _loops(audio, "fire"):
		burning[k.get_slice(":", 0)] = true
	w.fires.clear()
	t._ahead(w, 60)
	t.say(levels[0] < levels[1] and levels[1] < levels[2] + 0.1 and burning.size() <= AudioFair.FIRES and _loops(audio, "fire").is_empty(),
		"a fire grows from %s dB; of seven the nearest %d are heard; out is out" % [levels, burning.size()])
	# the extinguisher runs dry
	var th := Items.spawn(w, "ext", w.player.pos)
	w.player.gear.weapon = th.id
	w.player.spraying = true
	var row := []
	for left: float in [1.0, 0.5, 0.2, 0.02]:
		th.charge = left
		t._ahead(w, 40)
		var full: AudioVoices.Loop = audio.voices._loops.get("spray:spray")
		var thin: AudioVoices.Loop = audio.voices._loops.get("spray:spray_thin")
		row.append([left, snappedf(full.now if full else 0.0, 0.01), snappedf(thin.now if thin else 0.0, 0.01), snappedf((thin if thin else full).p.pitch_scale, 0.01)])
	w.player.spraying = false
	t._ahead(w, 40)
	t.say(row[0][1] > 0.9 and row[3][1] < 0.05 and row[3][2] < row[2][2] and row[3][3] < 0.9 and _loops(audio, "spray").is_empty(), "the hiss loses its pressure [charge, full, thin, pitch]: %s, and stops" % [row])
	w.player.gear.weapon = ""
	# the pram: one breath at a time, from where the child is
	for i in 20:                               # players that were stopped in the rush above need a real frame
		await t.get_tree().process_frame
	w.player.pos = Vector2(620, 930)           # open ground, the south road
	audio.bind(w)
	audio.voices.seen.clear()
	var at := w.player.pos + Vector2(100, 0)
	audio.consume([{"e": "baby_cry", "pos": at}] as Array[Dictionary], w)
	audio.voices._next.clear()
	audio.consume([{"e": "baby_cry", "pos": at}] as Array[Dictionary], w)
	var cry: AudioVoices.Voice = audio.fair._cry
	var near := cry.level if cry else 0.0
	w.player.pos.x -= 200.0
	for i in 8:
		await t.get_tree().process_frame
		t._ahead(w, 1)
	var far := cry.level if cry else 0.0
	audio.consume([{"e": "baby_gone", "pos": at}] as Array[Dictionary], w)
	t._ahead(w, 12)
	t.say(audio.voices.seen.get("baby_cry", 0) == 1 and far < near - 2.0 and not cry.p.playing and audio.places.still > 0.5, "one breath at a time, %.1f dB, %.1f dB from further off, and it breaks off in the middle" % [near, far])
	var sky := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Outdoor"))
	audio.voices._next.clear()
	t._ahead(w, 60)
	t.say(sky < -8.0 and audio.voices.seen.has("pram_rock"), "nothing stirs for a moment (%.0f dB), then the pram rocks" % sky)
	t._ahead(w, 260)
	t.say(audio.places.still == 0.0 and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Outdoor")) > -0.5, "and the world breathes again")
	# the afternoon
	var day := Scenes.day(3, "a", 0.5)
	for q in day.crowd:
		if q.kind == "vendor":
			day.player.pos = q.pos + Vector2(0, 50)      # between the stalls
			break
	audio.bind(day)
	audio.voices.seen.clear()
	for i in 90:
		audio.voices._next.clear()
		t._ahead(day, 30)
	var merry := {}
	for k: String in audio.voices.seen:
		if k.get_slice("_", 0) in ["laugh", "kids", "hawker", "calling"]:
			merry[k] = audio.voices.seen[k]
	var band: AudioSpot = audio.places.parade
	t.say(merry.size() >= 3 and merry.has("hawker") and band.p.playing and audio.places.beds.fair.now > 0.3, "ninety seconds of afternoon: %s; crowd at %.2f, the band at %.0f dB" % [merry, audio.places.beds.fair.now, band.p.volume_db])
	var apart := band.p.volume_db
	audio.places.tune = 1.5
	t._ahead(day, 40)
	var under := band.p.volume_db
	t._ahead(day, 200)
	t.say(under < apart - 25.0 and band.p.volume_db > under + 20.0, "while other music is close the band goes from %.0f to %.0f dB, and comes back to %.0f" % [apart, under, band.p.volume_db])
	day.flags.strange = true
	audio.places.worry(3)
	t._ahead(day, 200)
	t.say(not band.p.playing and audio.places.beds.fair.now < 0.3, "when something is wrong the band has stopped and the crowd is down to %.2f" % audio.places.beds.fair.now)


# --------------------------------------------------------------------------
# 10. Everything at once
# --------------------------------------------------------------------------
func crowd() -> void:
	print("--- crowd")
	var audio: AudioDirector = t.audio
	var w := Scenes.day(4, "a", 1.0)
	w.flags.tested = true
	Cuts.start(w, "gate")
	Cuts.stop(w)
	Scenes.run(w, 13.0)
	w.events.clear()
	w.player.hp = w.player._hp_max if "_hp_max" in w.player else w.player.hp
	var people := 0
	for q in w.crowd:                          # all of them round the player, all of them running
		if q.gone or q.mode in ["act", "down", "hit"]:
			continue
		people += 1
		q.pos = w.player.pos + Vector2.from_angle(people * 2.4) * (30.0 + 3.2 * people)
		q.mode = "flee"
		q.fate = ""
		q.t = 0.0
		q.drop_path()
	while people < 200:
		var q := Fair.person(w, "x%d" % people, "any")
		q.pos = w.player.pos + Vector2.from_angle(people * 2.4) * (30.0 + 3.2 * people)
		q.mode = "flee"
		q.speed = 95.0
		w.crowd.append(q)
		people += 1
	Fair.number(w)
	w.flags.erase("alarms")
	w.flags.erase("alarm_used")
	var cars: Array = (w.campus.data.cars as Array).duplicate()
	cars.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Cars.middle(a).distance_to(w.player.pos) < Cars.middle(b).distance_to(w.player.pos))
	for i in 3:
		Cars.set_off(w, cars[i])
	w.fires.clear()
	for i in 4:
		var f := Fire.new()
		f.id = "z%d" % i
		f.pos = w.player.pos + Vector2.from_angle(i * 1.6 + 0.4) * 130.0
		f.size = 0.9
		w.fires.append(f)
	var before := AudioEffectCapture.new()             # ahead of the limiter
	before.buffer_length = 1.0
	AudioServer.add_bus_effect(0, before, 0)
	t.bind(w)
	audio.voices.seen.clear()
	audio.voices.refused = 0
	var n0 := audio.voices.started
	t.roll_tape()
	var raw := PackedVector2Array()
	var cost: Array[int] = []
	var busy := 0
	var singles := 0
	var loops := 0
	var time := 0.0
	var then := Time.get_ticks_usec()
	var last := {}
	var asked := {"growl": 0, "crack": 0, "gasp_cen": 0}
	var came := asked.duplicate()
	var next := 2.0
	var deepest := 0.0
	while time < 14.0:
		await t.get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := minf((now - then) / 1e6, 0.1)
		then = now
		time += dt
		for i in clampi(roundi(dt / Tune.DT), 1, 6):
			w.tick(Orders.new())
		w.player.hp = maxi(w.player.hp, 2)             # this is about the sound
		var ev := w.events.duplicate()
		w.events.clear()
		if time > next and next < 9.0:                 # in the thick of it: forty people, and three warnings last of all
			next += 2.0
			for i in 40:
				ev.append({"e": "scream", "pos": w.player.pos + Vector2(20 + 4 * i, 10), "who": "x%d" % i, "how": "short"})
			ev.append({"e": "heard", "kind": "growl", "src": "sick", "loud": 8.5, "level": 5.0, "pos": w.player.pos + Vector2(-60, 0)})
			ev.append({"e": "door_crack", "pos": w.player.pos + Vector2(70, 0), "id": "base_e", "left": 0.2})
			ev.append({"e": "mate_hurt", "pos": w.player.pos + Vector2(0, 60), "who": "cen"})
			var had := {}
			for k: String in asked:
				had[k] = audio.voices.seen.get(k, 0)
				asked[k] += 1
			audio.consume(ev, w)
			for k: String in asked:
				# one of the same kind less than its own pause ago counts: the player is hearing it right now
				came[k] += 1 if audio.voices.seen.get(k, 0) > had[k] or time - float(last.get(k, -9.0)) < 0.5 else 0
			ev.clear()
		var t0 := Time.get_ticks_usec()
		var was: Dictionary = audio.voices.seen.duplicate()
		audio.consume(ev, w)
		audio.frame(w, null, dt)
		for k: String in asked:
			if audio.voices.seen.get(k, 0) > was.get(k, 0):
				last[k] = time
		cost.append(Time.get_ticks_usec() - t0)
		busy = maxi(busy, audio.voices.busy())
		loops = maxi(loops, audio.voices.loops_on())
		var k := 0
		for v in audio.voices._far:
			k += 1 if v.crowd > 0.0 and v.p.playing else 0
		singles = maxi(singles, k)
		deepest = minf(deepest, AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Mob")))
		var got := before.get_frames_available()
		if got > 0:
			raw.append_array(before.get_buffer(got))
		t._listen()
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) == before:
			AudioServer.remove_bus_effect(0, i)
			break
	cost.sort()
	var sum := 0
	for v in cost:
		sum += v
	t.say(people >= 200 and busy <= POOL and singles <= AudioVoices.CROWD, "%d people, 3 alarms, 4 fires: at most %d of %d voices, %d of them for the many; %d loops" % [people, busy, POOL, singles, loops])
	t.say(came == asked, "every warning in the middle of forty screams is heard: %s of %s; the many step back by %.0f dB" % [came, asked, -deepest])
	t.say(deepest < -7.0, "the crowd ducks for them")
	t.say(cost[cost.size() / 2] < 1500, "one frame of the sound: middle %d us, mean %d, one in twenty over %d, worst %d (stand-in driver); %.1f sounds a second begun, %d refused" % [cost[cost.size() / 2], sum / cost.size(), cost[cost.size() * 95 / 100], cost[-1], (audio.voices.started - n0) / time, audio.voices.refused])
	var over := 0
	for v in raw:
		over += 1 if maxf(absf(v.x), absf(v.y)) > 0.891 else 0
	t.say(t.peak(t._tape) <= -0.9 and over < raw.size() / 200, "loudest %.1f dBFS ahead of the limiter, %.1f after it, rms %.1f; the limiter had to act on %.2f %% of the samples" % [t.peak(raw), t.peak(t._tape), t.rms(t._tape), 100.0 * over / maxi(1, raw.size())])
	t.keep("crowd")
