extends RefCounted
## Second half of audio_check: the files themselves, the scenes, the places of the big campus and
## the box with the portraits. `t` is the node of audio_check_body.gd, which owns the clock.

const SCENES := {          ## what has to be heard in each, whatever else is
	"gate": ["knock_bars", "gate_open", "bitten", "scream_cut_m", "gate_down", "feed"],
	"t102": ["knock_wood", "knock_sick_wood", "let_in", "bitten", "scream_cut_m", "scream_short_f", "wail_f"],
	"showers": ["drip", "held_f", "phone_tile", "plead_f", "odd_far"],
	"canteen": ["ask_f", "can_land", "cupboard", "held_f", "odd_far"],
	"lab_dark": ["plead_m", "knock_sick_wood", "held_m"],
	"lab_lit": ["knock_sick_wood", "ask_m", "lab_off", "genny_off", "break_down", "scream_cut_m", "scene_dark"],
}

var t: Node


func _init(body: Node) -> void:
	t = body


# --------------------------------------------------------------------------
# 5. The files, as the engine decodes them
# --------------------------------------------------------------------------
func assets() -> void:
	print("--- assets")
	var bank := AudioBank.shared()
	var loud := []             # over -1 dBFS at the level it is mixed at
	var empty := []
	var twins := []
	var open := []             # loops with a step at the seam
	var takes := 0
	var top := -99.0
	for id: String in bank.sounds:
		var prints := {}
		var s: Dictionary = bank.sounds[id]
		for i in (s.takes as Array).size():
			takes += 1
			var wav := bank.cut(id, i) as AudioStreamWAV
			if wav == null:
				empty.append(id)
				continue
			var pb := wav.instantiate_playback()
			pb.start(0.0)
			var n := int(s.takes[i][1] * AudioServer.get_mix_rate() / wav.mix_rate)
			var a := pb.mix_audio(1.0, n)
			var m := 0.0
			for k in range(0, a.size(), 2):
				m = maxf(m, absf(a[k].x))
			var db := linear_to_db(m + 1e-9) + float(s.gain)
			top = maxf(top, db)
			if db > -1.0:
				loud.append("%s %d: %.1f" % [id, i, db])
			if m < 0.004:
				empty.append("%s %d" % [id, i])
			var mark := hash(a.slice(0, mini(a.size(), 6000)))
			if prints.has(mark):
				twins.append("%s %d" % [id, i])
			prints[mark] = true
			if s.get("loop", false):       # once round, and a little into the second time
				pb.start(maxf(0.0, wav.get_length() - 0.1))
				_seam(id, pb.mix_audio(1.0, int(0.2 * AudioServer.get_mix_rate())), open, int(0.1 * AudioServer.get_mix_rate()))
		if takes % 40 == 0:
			await t.get_tree().process_frame
	t.say(empty.is_empty(), "%d takes of %d sounds decode to something %s" % [takes, bank.sounds.size(), empty if empty else ""])
	t.say(loud.is_empty(), "loudest peak of any take as mixed: %.1f dBFS %s" % [top, loud if loud else ""])
	t.say(twins.is_empty(), "no two takes of a sound are the same %s" % [twins if twins else ""])
	var gone := []
	for id: String in bank.pieces:
		var s := bank.piece(id)
		if s == null or absf(s.get_length() - bank.seconds(id)) > 0.05:
			gone.append(id)
			continue
		if not bank.pieces[id].loop:
			continue
		var pb := s.instantiate_playback()
		var lead := 0.10
		pb.start(s.get_length() - lead)
		_seam(id, pb.mix_audio(1.0, int(2.0 * lead * AudioServer.get_mix_rate())), open, int(lead * AudioServer.get_mix_rate()))
	t.say(gone.is_empty(), "%d long pieces, as long as the table says %s" % [bank.pieces.size(), gone if gone else ""])
	t.say(open.is_empty(), "every loop closes without a step %s" % [open if open else ""])


func _seam(id: String, a: PackedVector2Array, open: Array, at: int) -> void:
	## The largest step within half a millisecond of the seam against the largest around it.
	var steps: Array[float] = []
	var seam := 0.0
	for k in range(1, a.size()):
		var d := absf(a[k].x - a[k - 1].x)
		if absi(k - at) <= 24:
			seam = maxf(seam, d)
		else:
			steps.append(d)
	var usual: float = steps.max()
	if seam > maxf(usual * 1.5, 0.002):
		open.append("%s: %.4f, usual %.4f" % [id, seam, usual])


# --------------------------------------------------------------------------
# 6. Scenes: the ear goes along
# --------------------------------------------------------------------------
func story() -> void:
	print("--- story")
	var audio: AudioDirector = t.audio
	for id: String in SCENES:
		var w := Scenes.day(4, "a", 1.0) if id == "gate" else Scenes.night(5, "a", true, 25.0)
		w.flags.tested = true
		w.player.pos = w.anchor("bedroll") if id != "gate" else w.player.pos
		for s in w.sick:                          # nothing at home may cut the scene short
			if s.pos.distance_to(w.player.pos) < 700.0:
				s.delay = 9999.0
		if id == "lab_lit":
			w.flags.lit_ee2 = true
		w._after_load()
		w.events.clear()
		audio.bind(w)
		var seen := {}
		var off := 0.0                        # how far the ear strayed from the picture
		var frames := 0
		var home := 0
		Cuts.start(w, id)
		while w.flags.has("cut") and frames < 60 * 40:
			var ev := w.events.duplicate()
			w.events.clear()
			audio.voices.seen.clear()
			audio.voices._next.clear()        # the pace of the clock on the wall means nothing here
			audio.consume(ev, w)
			audio.frame(w, null, Tune.DT)
			off = maxf(off, AudioEar.at.distance_to(w.eye()))
			home += 0 if AudioEar.elsewhere else 1
			for s: String in audio.voices.seen:
				seen[s] = true
			if audio.voices.loop_level("feed0") > 0.02:
				seen.feed = true
			frames += 1
			w.tick(Orders.new())
			if frames % 6 == 0:
				await t.get_tree().process_frame
		var tail := w.events.duplicate()
		w.events.clear()
		audio.consume(tail, w)
		for i in 60:
			audio.voices._next.clear()
			audio.frame(w, null, Tune.DT)
		seen.merge(audio.voices.seen)
		var missing := (SCENES[id] as Array).filter(func(s: String) -> bool: return not seen.has(s))
		t.say(missing.is_empty(), "%-8s %4.1f s, heard as written %s" % [id, frames / 60.0, "but not %s; heard %s" % [missing, seen.keys()] if missing else ""])
		t.say(off < 1.0 and home == 0 and AudioEar.at == w.player.pos and not AudioEar.elsewhere, "%-8s the ear stays with the picture (%.1f px off) and goes home with it" % [id, off])
	# the jump itself, in real time and on tape
	var w := Scenes.night(5, "a", true, 25.0)
	w.player.pos = w.anchor("bedroll")
	for s in w.sick:
		if s.pos.distance_to(w.player.pos) < 700.0:
			s.delay = 9999.0
	w._after_load()
	t.bind(w)
	await t.run(1.5)
	t.roll_tape()
	await t.run(1.2)
	var jumps: Array[int] = [t._tape.size()]
	Cuts.start(w, "showers")
	await t.run(2.6)
	jumps.append(t._tape.size())
	Cuts.stop(w)
	await t.run(1.6)
	var tape: PackedVector2Array = t._tape
	var far := 0.0
	var near := 0.0
	for k in range(2, tape.size()):
		var d := absf(tape[k].x - 2.0 * tape[k - 1].x + tape[k - 2].x)
		var close := false
		for j in jumps:
			close = close or absi(k - j) < int(0.11 * t.SR)         # the stand-in driver mixes 93 ms at a time
		if close:
			near = maxf(near, d)
		else:
			far = maxf(far, d)
	t.say(near < maxf(far * 1.2, 0.02), "no click where the picture jumps: sharpest corner %.4f there, %.4f elsewhere" % [near, far])
	t.keep("jump")
	# a game saved while the bell is ringing
	var s := Scenes.day(4, "a", 1.0)
	s.flags.tested = true
	Cuts.start(s, "gate")
	Cuts.stop(s)
	Scenes.run(s, Outbreak.BELL + 1.0)
	var twin := World.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	audio.bind(twin)
	audio.frame(twin, null, Tune.DT)
	t.say(audio.places.bell.p.playing, "a game loaded while the bell rings goes on ringing")
	var o := Scenes.day(4, "a", 0.5)
	audio.bind(o)
	audio.frame(o, null, Tune.DT)
	t.say(not audio.places.bell.p.playing and not audio.places._siren.playing, "and an ordinary afternoon has neither bell nor siren")


# --------------------------------------------------------------------------
# 7. Places, storeys, hours
# --------------------------------------------------------------------------
func _spot(w: World, id: String) -> Vector2:
	## Somewhere in the middle of a zone.
	var c := w.campus
	var best := Vector2.INF
	var n := 0
	var sum := Vector2.ZERO
	var all: Array[Vector2] = []
	for i in c.zone_at.size():
		if c.zone_at[i] >= 0 and c.zones[c.zone_at[i]].id == id:
			var p := Vector2(i % c.w + 0.5, i / c.w + 0.5) * 16.0
			all.append(p)
			sum += p
			n += 1
	for p in all:
		if best == Vector2.INF or p.distance_squared_to(sum / n) < best.distance_squared_to(sum / n):
			best = p
	return best


func _beds_at(w: World, id: String) -> Dictionary:
	var audio: AudioDirector = t.audio
	w.player.pos = _spot(w, id)
	audio.bind(w)
	t._ahead(w, 240)
	var on := {}
	for b: String in audio.places.beds:
		if audio.places.beds[b].now > 0.05:
			on[b] = snappedf(audio.places.beds[b].now, 0.01)
	return on


func places() -> void:
	print("--- places")
	var audio: AudioDirector = t.audio
	var w := Scenes.day(3, "a", 0.5)
	var strange := {}
	for z: Dictionary in w.campus.zones:
		if not AudioPlaces.ZONES.has(z.id):
			strange[z.id] = true
	t.say(strange.is_empty(), "every zone of the map has a sound of its own or a reason %s" % [strange.keys() if strange else ""])
	w.sick.clear()
	var no := Scenes.night(3, "a", true, 30.0)
	no.sick.clear()
	var later := Scenes.dawn(8, ["cen", "you", "man"], "a")
	later.day = 2
	later.flags.rolled = true
	later.flags.erase("wave_on")
	later.sick.clear()
	var wrong := []
	for q: Array in [      # world, minutes, zone, has to be there, must not be
			[w, 0, "avenue", ["palms", "traffic", "day"], ["wind", "birds", "evening"]], [w, 0, "canteen", ["canteen"], ["library", "hall"]], [w, 0, "library:lib_study", ["library"], ["crowd:0.25", "room"]],
			[no, 0, "avenue", ["wind"], ["traffic", "evening", "birds", "day", "crowd"]], [no, 0, "canteen", ["room"], ["canteen"]], [no, 0, "library:lib_stacks", ["library"], ["traffic"]],
			[no, 0, "court", ["hall"], ["showers", "library"]], [no, 0, "showers", ["showers"], ["hall", "library"]], [no, 0, "pond", ["pond"], ["traffic"]], [no, 0, "terrace", ["terrace"], ["hall"]],
			[later, 430, "avenue", ["birds", "palms"], ["traffic", "day", "crowd", "afternoon"]], [later, 830, "avenue", ["afternoon"], ["birds:0.2", "evening", "traffic"]], [later, 1068, "field", ["evening"], ["afternoon", "birds:0.2"]]]:
		var world: World = q[0]
		if world == later:
			world.clock = q[1]
			world.phase_t = 20.0
		elif world == no:
			world.phase_t = 30.0
			world.rain = 0.0
		var on := _beds_at(world, String(q[2]).get_slice(":", 1) if ":" in q[2] else q[2])
		var hour: String = "day 1" if world == w else ("night 1" if world == no else "day 2 %02d:%02d" % [q[1] / 60, q[1] % 60])
		print("      %-12s %-10s %-9s %s" % [hour, String(q[2]).get_slice(":", 1) if ":" in q[2] else q[2], audio.places.room, on])
		for b: String in q[3]:
			if not on.has(b):
				wrong.append("%s %s lacks %s" % [hour, q[2], b])
		for b: String in q[4]:
			if on.get(b.get_slice(":", 0), 0.0) > (float(b.get_slice(":", 1)) if ":" in b else 0.05):
				wrong.append("%s %s has %s" % [hour, q[2], b])
	t.say(wrong.is_empty(), "each place and hour has its own beds %s" % [wrong if wrong else ""])
	# the second night comes without a blackout
	later.phase = "dawn"
	later.clock = 1078.0
	later.player.pos = _spot(later, "field")
	later.events.clear()
	audio.bind(later)
	t._ahead(later, 200)
	var dusk: float = audio.places.beds.evening.now
	Days.nightfall(later)
	audio.consume(later.events.duplicate(), later)
	later.events.clear()
	audio.frame(later, null, 0.034)
	var first: float = audio.places.beds.evening.now
	var cue: bool = audio.places._cue != null and audio.places._cue.playing
	later.phase_t = 60.0
	t._ahead(later, 200)
	t.say(cue and first > dusk * 0.9 and audio.places.beds.evening.now < 0.3 and audio.places.beds.wind.now > 0.6 and audio.places.beds.drone.now > 0.2,
		"nightfall slides over: insects %.2f, %.2f a frame later, %.2f after a minute, then wind %.2f and the low tone %.2f" % [dusk, first, audio.places.beds.evening.now, audio.places.beds.wind.now, audio.places.beds.drone.now])
	# and a group that comes for the classroom is heard on the way
	later.player.pos = later.anchor("bedroll")
	later.flags.wave_n = 0
	later.phase_t = 39.0
	audio.bind(later)
	var way := []
	var least := later.player.hp
	for i in 60 * 75:
		later.tick(Orders.new())
		if i % 6 == 0:
			audio.voices._next.clear()
			audio.consume(later.events.duplicate(), later)
			later.events.clear()
			audio.frame(later, null, 0.1)
		if i % 600 == 599:
			var h: AudioSpot = audio.places.horde
			way.append([(i + 1) / 60, audio.places._coming, snappedf(h.p.volume_db, 0.1) if h.p.playing else -80.0, snappedf(h._side, 0.01), h._dull])
			await t.get_tree().process_frame
	print("      the first group of night 2, heard from the classroom [s, how many walk, dB, side, dull]: %s" % [way])
	var loud: Array = way.map(func(q: Array) -> float: return q[2])
	t.say(way[0][1] > 0 and loud.max() > loud[0] + 6.0 and way[0][3] > 0.3, "it comes from the gate's side and grows by %.0f dB (hp %d of %d)" % [loud.max() - loud[0], later.player.hp, least])
	# one storey up
	var st: Dictionary = w.campus.stairs[0]
	var up: Vector2 = st.b_out
	AudioEar.region = 0
	var seen := []
	for from: Vector2 in [st.a_out, st.a_out + Vector2(-330, 0), _spot(w, "avenue")]:
		w.player.pos = from
		AudioEar.stand(w)
		seen.append(AudioEar.line(w, up))
	w.player.pos = up + Vector2(40, 0)
	AudioEar.stand(w)
	var here := AudioEar.line(w, up)
	print("      a noise at the top of the stairs costs %.1f tiles beside it, %.1f at the foot, %.1f down the hall, %.1f on the avenue; walls %s" % [here.x, seen[0].x, seen[1].x, seen[2].x, [here.y, seen[0].y, seen[1].y, seen[2].y]])
	t.say(here.x < seen[0].x and seen[0].x < 7.0 and seen[1].x > seen[0].x + 4.0 and AudioEar.dull(seen[1].y, 0.5) > 0, "another storey is muffled, least of all at the stairs")
	# what the rooms give back, on tape
	w.crowd.clear()
	var tails := {}
	for id: String in ["avenue", "t101", "teach_hall", "showers", "court", "lib_stacks"]:
		w.player.pos = _spot(w, id)
		w.mains = false                       # no tubes humming under it
		t.bind(w)
		for b: String in audio.places.beds:
			AudioServer.set_bus_mute(AudioServer.get_bus_index(audio.places.beds[b].p.bus), true)
		await t.run(0.7)
		t.roll_tape()
		await t.run(0.25)
		audio.voices._next.clear()
		audio.voices.play("club")
		await t.run(1.4)
		var tape: PackedVector2Array = t._tape
		var top := 0
		for k in tape.size():
			if absf(tape[k].x) > absf(tape[top].x):
				top = k
		tails[id] = [audio.places.room, snappedf(t.rms(tape, top + int(0.35 * t.SR), top + int(0.75 * t.SR)) - t.rms(tape, top, top + int(0.05 * t.SR)), 0.1)]
	for row: Array in AudioPlaces.BEDS:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(row[1]), false)
	AudioBuses.volumes()
	print("      a blow, 0.35 to 0.75 s later, dB under the blow: %s" % tails)
	t.say(tails.court[1] > tails.t101[1] + 6.0 and tails.showers[1] > tails.lib_stacks[1] + 3.0 and tails.avenue[1] < tails.t101[1] + 1.0, "the sports hall rings longest, books and open air give nothing back")


# --------------------------------------------------------------------------
# 8. The box with the portraits
# --------------------------------------------------------------------------
func box() -> void:
	print("--- box")
	var audio: AudioDirector = t.audio
	var w := Scenes.day(1, "a", 1.0)
	t.bind(w)
	t._open = true
	await t.run(0.2)
	var page: Node2D = (load("res://src/ui/panel_talk.gd") as GDScript).new()
	page.set("w", w)
	if not page.call("begin", "zhe_first", {}):
		t.say(false, "the conversation zhe_first exists")
		page.free()
		return
	var letters := 0
	var sheets: Array = page.get("pages")
	for q: Dictionary in sheets:
		letters += "".join(PackedStringArray(q.rows)).length()
	audio.voices.seen.clear()
	t.add_child(page)
	page.call("open")
	var guard := 0
	var then := [0.0]
	var draw := func(now: float) -> void:            # what the hud does every frame
		page.call("step", clampf(now - then[0], 0.0, 0.1))
		then[0] = now
	while not page.call("asking_now") and guard < 40:
		then[0] = 0.0
		await t.run(0.5, null, draw)
		if page.call("complete") and not page.call("asking_now"):
			page.call("forward")
		guard += 1
	await t.run(0.3)
	var dabs: int = audio.voices.seen.get("talk_blip", 0)
	t.say(dabs >= letters / 8 and dabs <= letters / 3 and audio.voices.seen.has("talk_choice") and audio.voices.seen.get("talk_next", 0) == sheets.size() - 1,
		"the box is heard as it types %d letters on %d pages: %s" % [letters, sheets.size(), audio.voices.seen])
	t.say(not audio.voices.seen.has("ui_move") and not audio.voices.seen.has("ui_ok"), "and makes none of the noises of a menu meanwhile")
	audio.voices.seen.clear()
	page.emit_signal("chosen", "end")
	page.queue_free()
	await t.run(0.4)
	t.say(audio.voices.seen.keys() == ["talk_next"], "it is put away with one sound: %s" % [audio.voices.seen.keys()])
	var pitches := {}
	for who: String in Lines.NAMES:
		if not who in ["pa", "yang"]:          # 揚塵家 signs: a letter of his makes no sound
			pitches[AudioPages.SPEAK.get(who, -1.0)] = who
	t.say(pitches.size() == Lines.NAMES.size() - 2 and not pitches.has(-1.0), "%d speakers, each at a pitch of their own" % pitches.size())
	t._open = false
