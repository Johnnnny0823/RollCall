class_name Verbs
extends RefCounted
## What each prompt does. Short actions finish at once; anything that takes effort goes
## through Act.start_work and lands in finish().


static func run(w: World, verb: String, f: Dictionary) -> void:
	var p := w.player
	var id: String = f.get("id", "")
	match verb:
		"":
			pass
		# --- things ---
		"pick":
			Act.take(w, w.things[id])
		"push":
			Act.take_hold(w, p, w.things[id], true)
		"search":
			w.cue("rummage", Items.spot_at(id.trim_prefix("s_")))
			w.noise(p.pos, 3.0, "put", "player")
			Act.start_work(w, "search", 1.5 - 0.25 * int(p.skill.hand), id.trim_prefix("s_"))
		"pick_lock":
			if id.begins_with("s_") and not w.doors.has(id):         # a cupboard; doors of the science hall begin like that too
				Locks.begin(w, id.trim_prefix("s_"), Items.spot_at(id.trim_prefix("s_")))
			else:
				Locks.begin(w, "door:" + id, (w.doors[id] as Door)._mid)
		"stash":
			if Items.stow(w) == 0:
				w.cue("stash_no", w.anchor("stash"))
		"ext":
			Spray.open(w, String(f.arg))
		"baby_take":
			Act.start_work(w, "baby_take", 0.9)
		"baby_lay":
			Baby.lay_down(w)
		"baby_soothe":
			Act.start_work(w, "baby_soothe", 1.8)
		"stairs":
			w.climb()
		"look_out":
			w.flags.look = String(f.arg)
			p.vel = Vector2.ZERO
			w.cue("look_on", w.eye(), {"id": f.arg})
		"take_battery":
			var b := w.battery_at("speaker")
			if Items.used(w) >= Items.slots(w) or w.held("crate") != null:
				w.cue("full", p.pos, {"why": "bag"})
				return
			var sp := w.speaker()
			if sp.playing:
				sp.playing = false
				w.cue("song_stop", sp.pos, {"at": sp.song, "why": "battery"})
			Act.take(w, b)
			w.note("took_battery", {"left": b.charge})
		"load_battery":
			_plug(w, w.held("battery"), "speaker")
		"unload":
			Mates.step_off(w, w.mates[w.cart().rider])
		"take_cargo":
			var th: Thing = w.things[w.cart().cargo]
			if Act.take(w, th):
				w.cart().cargo = ""
		"load_cargo":
			var th := Reach._cart_load(w)
			if th != null:
				p.bag.erase(th.id)
				th.at = "cart"
				w.cart().cargo = th.id
				w.cue("load", w.cart().pos, {"kind": th.kind})
		# --- doors ---
		"open", "shut":
			if verb == "open" and id == p._came and p._shut_t > 0.0:
				return
			if verb == "shut" and id == p._came and p._came_t > 0.0:
				if p._behind != id and Act.coming(w, p, w.doors[id]):       # held for them; a second press shuts it all the same
					p._behind = id
					p._behind_t = Tune.DOOR_WAIT
					p._behind_in = true
					return
				p._shut_t = Tune.DOOR_KEEP
			Gear.swing(w, w.doors[id], verb == "open", p.sneak, "player")
		"shut_after":
			p._behind = id
			p._behind_t = Tune.DOOR_WAIT
			p._behind_in = false
			p._behind_still = 0.0
		"unlatch":
			Act.start_work(w, "unlatch", 0.45, id)
		"pry":
			Act.start_work(w, "pry", 1.6, id)
		"boarded":
			w.flags["tried_" + id] = true
			w.cue("locked", (w.doors[id] as Door)._mid)
			w.say("player", "boarded")
		"unlock":
			Act.start_work(w, "unlock", 0.7, id)
		"locked":
			w.flags["tried_" + id] = true
			w.cue("locked", (w.doors[id] as Door)._mid)
			w.say("player", "locked_key" if (w.doors[id] as Door)._latch == "key" else "locked_chain")
		"knock":
			w.cue("knock", (w.doors[id] as Door)._mid)
			w.noise((w.doors[id] as Door)._mid, 4.0, "knock", "player")
			if id == "e201":
				Days.at_lab(w)
			elif id == InfoClub.ROOM:
				InfoClub.at_door(w)
			else:
				Story.knocked(w, id)
		"friend":
			Friends.meet(w, f.arg)
		"sport":
			Sports.meet(w, f.arg)
		"club":
			Clubs.meet(w, f.arg)
		"pal":
			Pals.meet(w, f.arg)
		"notes":
			Pals.book(w, id)
		"bell":
			East.pull(w)
		"yam", "pharm_key", "card", "clue_east":
			Finds.use(w, verb, f.arg)
		"net":
			InfoClub.meet(w)
		"net_key":
			InfoClub.key(w)
		"eve_book", "eve_no", "eve_sleep", "eve_sign", "eve_mate", "eve_chat", "eve_shut":
			Eve.use(w, verb, f.arg)
		# --- people ---
		"meet":
			Days.meet(w, f.arg)
		"chat":
			var q := w.passer(f.arg)
			q.face = (p.pos - q.pos).normalized()
			q.wait = maxf(q.wait, 1.6)
			w.mutter(q, "chat%d" % ((absi(q.id.hash()) + int(w.time / 20.0)) % 12))
		"early":
			Story.early_shift(w)
		"talk":
			Story.talk(w, id)
		"follow", "wait", "support", "fetch":
			if verb == "fetch":
				w.say(id, id + "_fetched")
				w.note("fetched_" + id, {"place": w.campus.zone_id((w.mates[id] as Mate).pos)})
			Mates.order(w, w.mates[id], "wait" if verb == "wait" else "follow")
		"board":
			Act.start_work(w, "board", 0.75, id)
		"you_push":
			Mates.start_push(w, w.mates.you, false)
		"you_along":
			Mates.start_push(w, w.mates.you, true)
		"revive":
			var quick := w.held("bandage") != null or w.held("kit") != null
			Act.start_work(w, "revive", (Tune.REVIVE if quick else Tune.REVIVE_BARE) * (1.0 - 0.15 * int(p.skill.calm)), id)
		"bandage":
			Act.start_work(w, "bandage", 1.6, id)
		"heal":
			Act._patch(w, p)
		# --- places ---
		"duty":
			w.cue("panel", p.pos, {"name": "duty"})
		"clinic_plug":
			Act.start_work(w, "clinic_plug", 0.5)
		"clinic_pull":
			var b := w.battery_at("clinic")
			if Act.take(w, b):
				w.flags.clinic_lamp = false
				w.cue("lamp_off", w.anchor("clinic_lamp"))
				Story.recheck_tasks(w)
		"strip_plug":
			_plug(w, w.held("battery"), "strip")
			w.flags.base_lamp = true
			w.note("battery_home", {"left": w.battery_at("strip").charge})
		"strip_pull":
			if Act.take(w, w.battery_at("strip")):
				w.flags.base_lamp = false
				w.flags.cooking = false
		"lamp_on":
			w.flags.base_lamp = true
			w.cue("lamp_on", w.anchor("base_lamp"))
		"lamp_off":
			w.flags.base_lamp = false
			w.cue("lamp_off", w.anchor("base_lamp"))
		"cook":
			var b := w.battery_at("strip")
			b.charge = maxf(0.0, b.charge - Tune.MEAL_COST)
			w.flags.cooking = true
			w.flags.cook_t = 0.0
			w.cue("cook", w.anchor("cooker"))
			w.note("cooked")
		"eat":
			Act.start_work(w, "eat", 1.6)
		"cold":
			Act.start_work(w, "cold", 1.2)
		"sleep":
			var why := Days.can_wait(w) if w.phase == "dawn" else Story.can_sleep(w)
			if why != "":
				w.cue("sleep_no", p.pos, {"why": why})
			else:
				Act.start_work(w, "sleep", 1.6)
		"roll":
			Story.start_roll(w)
		"clue":
			w.cue("panel", p.pos, {"name": "clue", "who": f.arg})
			w.flags["read_" + String(f.arg)] = true
		"breakfast":
			Act.start_work(w, "breakfast", 1.4)
		"plan":
			w.cue("panel", p.pos, {"name": "plan"})
		"intercom":
			w.cue("panel", p.pos, {"name": "intercom"})
		"supplies":
			Act.start_work(w, "supplies", 1.0)


static func _plug(w: World, b: Thing, where: String) -> void:
	if b == null:
		return
	w.player.bag.erase(b.id)
	b.at = where
	w.cue("battery_in", w.player.pos, {"where": where, "left": b.charge})


static func finish(w: World, kind: String, on: String) -> void:
	var p := w.player
	match kind:
		"baby_take":
			Baby.take(w)
		"baby_soothe":
			Baby.soothe(w)
		"bell":
			East.ring(w)
		"yam", "card":
			Finds.finish(w, kind, on)
		"unlatch":
			var d: Door = w.doors[on]
			d.latched = false
			w._dirty = true
			w.cue("unlatch", d._mid, {"id": on})
			w.note("side_door")
			Gear.swing(w, d, true, p.sneak, "player")
		"pry":
			var d: Door = w.doors[on]
			d.plank = 0.0
			w._dirty = true
			w.cue("pried", d._mid, {"id": on})
			w.noise(d._mid, 5.0, "table", "player")
			Items.give(w, "wood", 1)
		"unlock":
			var d: Door = w.doors[on]
			d.latched = false
			w._dirty = true
			w.cue("unlock", d._mid, {"id": on})
			w.note({InfoClub.ROOM: "net_open", "h_pharm": "pharm_open", "s_office": "office_open"}.get(on, "used_key"))
			Gear.swing(w, d, true, p.sneak, "player")
		"board":
			var m: Mate = w.mates[on]
			var ct := w.cart()
			if ct.rider == "" and ct.cargo == "" and ct.pos.distance_to(m.pos) < 60.0 and m.mode != "flee":
				ct.rider = on
				m.enter("ride")
				m.hits = 0
				m.pos = ct.pos
				w.cue("on_cart", ct.pos, {"who": on})
				w.note("carried_man")
				w.say(on, on + "_ride")
				var you: Mate = w.mates.you
				if you.mode == "care":
					you.enter("follow")
					w.say("you", "you_comes", 1.8)
		"clinic_plug":
			_plug(w, w.held("battery"), "clinic")
			if not w.mains:
				w.flags.clinic_lamp = true
				w.cue("lamp_on", w.anchor("clinic_lamp"))
			Story.recheck_tasks(w)
		"eat":
			w.flags.meal_ready = false
			w.flags.meal_done = true
			p.stamina_max = p.air_max()
			p.stamina = p.air_max()
			Items.feed(w, Tune.FOOD)
			w.cue("ate", p.pos, {"hot": true})
			w.note("hot_meal", {"with": w.home_mates().size()})
			Story.share_meal(w)
		"cold":
			w.flags.cold_done = true
			p.stamina_max = minf(p.air_max(), p.stamina_max + 14.0)
			Items.feed(w, Tune.COLD_FOOD)
			w.cue("ate", p.pos, {"hot": false})
			w.note("cold_meal")
		"sleep":
			Story.rest(w)
		"breakfast":
			Story.eat_breakfast(w)
		"bandage":
			p.hp = Tune.HP_MAX
			p.bandaged = true
			w.cue("bandaged", p.pos)
			w.say("you", "you_bandaged")
			w.note("bandaged")
		"heal":
			var th: Thing = w.things.get(on)
			if th == null or not on in p.bag:
				return
			p.hp = Tune.HP_MAX if th.kind == "kit" else mini(Tune.HP_MAX, p.hp + 1)
			p.bandaged = true
			w.cue("bandaged", p.pos)
			w.note("used_" + th.kind)
			Items.spend(w, th.kind, 1)
		"bread":
			if on in p.bag:
				Items.feed(w, float(Items.FOOD.get((w.things[on] as Thing).kind, Tune.BREAD)))
				w.things.erase(on)
				p.bag.erase(on)
				w.cue("munch", p.pos)
		"make":
			Items.made(w, on)
		"search":
			Items.search(w, on)
		"revive":
			var m: Mate = w.mates[on]
			if m.mode != "down":
				return
			var hp := 1
			for k: String in ["bandage", "kit"]:
				if hp == 1 and w.held(k) != null:
					hp = 2 if k == "bandage" else 3
					Items.spend(w, k, 1)
			Mates.revive(w, m, hp)
			Items.gain(w, 12, "revive")
		"supplies":
			var th := Thing.new()
			th.id = "crate"
			th.kind = "crate"
			th.pos = w.anchor("coop_supplies")
			w.things[th.id] = th
			w.flags.took_supplies = true
			if not Act.take(w, th):
				th.pos = p.pos
			w.cue("supplies", p.pos)
			w.note("found_supplies")
