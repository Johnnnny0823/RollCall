class_name Saves
extends RefCounted
## Save slots on disk. A write goes to a temporary file that is read back before it replaces
## anything, and the previous save stays as .bak, so some readable copy always exists.
##
## Godot's JSON reader is not exact (many floats come back a few bits off) and turns every
## int into a float, so next to `body` the file lists the numbers that need restoring.

const GAME := "RollCall"
const FORMAT := 1
const SLOTS := ["crisis", "dawn", "quick", "last_crisis", "last_dawn", "last_quick"]
const RUN := ["crisis", "dawn", "quick"]     ## the game being played; last_* is the one before it

static var dir := "user://saves"
static var fail_at := ""     ## test hook: stop after "temp", "verify", "backup" or "rename"

static var _task := -1
static var _done: Array[Dictionary] = []
static var _known := {}     ## checksum of a file -> what `list` says about it, so that opening a menu does not take every save apart again


static func write(slot: String, w: World) -> String:
	settle()
	return _put(slot, w.to_dict())


static func write_later(slot: String, w: World) -> void:
	## The snapshot is taken now; writing and reading it back happen on another thread, so
	## the night does not stop for it. `finished` says how it went.
	settle()
	_task = WorkerThreadPool.add_task(_work.bind(slot, w.to_dict()), true, "save")


static func finished() -> Array[Dictionary]:
	## [{slot, why}] of the background writes that ended since the last call.
	if _task < 0 or not WorkerThreadPool.is_task_completed(_task):
		return []
	settle()
	var out := _done
	_done = []
	return out


static func settle() -> void:
	## Waits for a write that is still going on. Everything that touches the files does this first.
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func _work(slot: String, state: Dictionary) -> void:
	_done.append({"slot": slot, "why": _put(slot, state)})


static func _put(slot: String, state: Dictionary) -> String:
	if not slot in SLOTS:
		return "unwritable"
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		return "unwritable"
	var body := JSON.stringify(state, "", false, true)
	var fixes := []
	var back: Variant = _parse(body)
	if not back is Dictionary:
		return "damaged"      # something in the state has no JSON form; keep the old save
	_collect(state, back, [], fixes)
	var fix := JSON.stringify(fixes)
	var text := JSON.stringify({
		"game": GAME, "format": FORMAT, "saved_at": int(Time.get_unix_time_from_system()),
		"sum": body.sha256_text(), "body": body, "fix_sum": fix.sha256_text(), "fix": fix,
	}, "", false, true)
	var tmp := _file(slot, "tmp")
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "unwritable"
	f.store_string(text)
	f.flush()
	var err := f.get_error()
	f.close()
	if err != OK:
		return "unwritable"
	if fail_at == "temp":
		return "aborted"
	var written := _load(tmp)
	if FileAccess.get_file_as_string(tmp) != text or not written.ok:
		return "damaged"
	_known[text.md5_text()] = _told(written)
	if fail_at == "verify":
		return "aborted"
	if not _retire(slot):
		return "unwritable"
	if fail_at == "backup":
		return "aborted"
	if DirAccess.rename_absolute(tmp, _file(slot, "json")) != OK:
		return "unwritable"
	if fail_at == "rename":
		return "aborted"
	return ""


static func new_run() -> void:
	## Called when a new game starts. The saves of the previous one move aside, so trying
	## again never writes over them. A game that never saved leaves them where they are.
	settle()
	var any := false
	for slot: String in RUN:
		any = any or FileAccess.file_exists(_file(slot, "json")) or FileAccess.file_exists(_file(slot, "bak"))
	if not any:
		return
	for slot: String in RUN:
		for ext: String in ["json", "bak"]:
			var old := _file("last_" + slot, ext)
			if FileAccess.file_exists(old):
				DirAccess.remove_absolute(old)
			if FileAccess.file_exists(_file(slot, ext)):
				DirAccess.rename_absolute(_file(slot, ext), old)


static func read(slot: String) -> Dictionary:
	settle()
	var main := _open(_file(slot, "json"))
	if main.ok:
		return main
	var back := _open(_file(slot, "bak"))
	if back.ok:
		back.why = main.why
		back.from_backup = true
		return back
	return back if main.why == "missing" else main


static func _open(file: String) -> Dictionary:
	var r := _load(file)
	var w: World = null
	var info := {}
	if r.ok:
		info = _info(r)          # before from_dict, which adopts parts of the body
		w = World.from_dict(r.body)
	var why: String = r.why if w != null or not r.ok else "damaged"
	return {"ok": w != null, "world": w, "why": why, "from_backup": false, "info": info if w != null else {}}


static func list() -> Array[Dictionary]:
	settle()
	var out: Array[Dictionary] = []
	for slot: String in SLOTS:
		var r := _look(_file(slot, "json"))
		if not r.ok:
			var back := _look(_file(slot, "bak"))
			if back.ok:
				r = back
			elif r.why == "missing":
				r = back
		var row := {"slot": slot, "ok": r.ok, "why": r.why, "saved_at": 0, "phase": "", "clock": 0.0, "seed": 0, "home": []}
		row.merge(r.info.duplicate(true), true)
		out.append(row)
	return out


static func _look(file: String) -> Dictionary:
	## {ok, why, info} of one file. It is only taken apart when its content is new.
	if not FileAccess.file_exists(file):
		return {"ok": false, "why": "missing", "info": {}}
	var sum := FileAccess.get_md5(file)
	if sum == "":
		return _told(_load(file))
	if not _known.has(sum):
		if _known.size() > 40:
			_known.clear()
		_known[sum] = _told(_load(file))
	return _known[sum]


static func _told(r: Dictionary) -> Dictionary:
	return {"ok": r.ok, "why": r.why, "info": _info(r) if r.ok else {}}


static func discard(slot: String) -> void:
	## For tests only.
	settle()
	for ext: String in ["json", "bak", "tmp"]:
		DirAccess.remove_absolute(_file(slot, ext))


static func _file(slot: String, ext: String) -> String:
	return "%s/%s.%s" % [dir, slot, ext]


static func _retire(slot: String) -> bool:
	## Moves the current save out of the way. A broken one is dropped so that it can never
	## replace a good backup; one from another version is intact and is kept.
	var now := _file(slot, "json")
	if not FileAccess.file_exists(now):
		return true
	var why: String = _load(now).why
	if why == "damaged" or why == "unreadable":
		return DirAccess.remove_absolute(now) == OK
	var bak := _file(slot, "bak")
	if FileAccess.file_exists(bak) and DirAccess.remove_absolute(bak) != OK:
		return false
	return DirAccess.rename_absolute(now, bak) == OK


static func _load(file: String) -> Dictionary:
	## {ok, why, saved_at, body}; checks everything short of building the World.
	if not FileAccess.file_exists(file):
		return _bad("missing")
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		return _bad("unreadable")
	var outer: Variant = _parse(f.get_as_text())
	if not outer is Dictionary or str(outer.get("game")) != GAME or not outer.get("format") is float:
		return _bad("damaged")
	if int(outer.format) != FORMAT:
		return _bad("newer" if outer.format > FORMAT else "older")
	var text: Variant = outer.get("body")
	if not text is String or str(outer.get("sum")) != (text as String).sha256_text():
		return _bad("damaged")
	var body: Variant = _parse(text)
	if not body is Dictionary or not body.get("version") is float:
		return _bad("damaged")
	if not int(body.version) in World.READS:
		return _bad("newer" if body.version > World.VERSION else "older")
	var fix: Variant = outer.get("fix")
	if not _shaped(body) or not fix is String or str(outer.get("fix_sum")) != (fix as String).sha256_text():
		return _bad("damaged")
	_restore(body, _parse(fix))
	var at: Variant = outer.get("saved_at")
	return {"ok": true, "why": "", "saved_at": int(at) if at is float else 0, "body": body}


static func _parse(text: String) -> Variant:
	var json := JSON.new()
	return json.data if json.parse(text) == OK else null


static func _collect(want: Variant, got: Variant, at: Array, out: Array) -> void:
	## Lists [path, is_int, exact value] for every number the reader did not bring back.
	if want is Dictionary:
		for k: Variant in want:
			_collect(want[k], got[k], at + [k], out)
	elif want is Array:
		for i in (want as Array).size():
			_collect(want[i], got[i], at + [i], out)
	elif want is int:
		out.append([at, true, str(want)])
	elif want is float and want != got:
		out.append([at, false, PackedFloat64Array([want]).to_byte_array().hex_encode()])


static func _restore(body: Dictionary, fixes: Variant) -> void:
	if not fixes is Array:
		return
	for fix: Array in fixes:
		var at: Array = fix[0]
		var node: Variant = body
		for i in at.size() - 1:
			node = _child(node, at[i])
		var v: Variant = (fix[2] as String).to_int() if fix[1] else (fix[2] as String).hex_decode().decode_double(0)
		if node is Dictionary:
			node[at.back()] = v
		elif node is Array and int(at.back()) < node.size():
			node[int(at.back())] = v


static func _child(node: Variant, key: Variant) -> Variant:
	## Null when a hand-edited body no longer has the place a fix points at.
	if node is Dictionary:
		return node.get(key)
	if node is Array and int(key) < node.size():
		return node[int(key)]
	return null


static func _bad(why: String) -> Dictionary:
	return {"ok": false, "why": why}


static func _shaped(d: Dictionary) -> bool:
	## World.from_dict trusts the types of what it is given, so they are checked first.
	for k: String in ["seed", "tick", "time", "phase_t", "clock", "rain"]:
		if not d.get(k) is float:
			return false
	if not d.get("rng") is String or not d.get("phase") is String or not d.get("mains") is bool:
		return false
	for k: String in ["flags", "player", "mates", "things", "doors"]:
		if not d.get(k) is Dictionary:
			return false
	for k: String in ["log", "pending", "sick", "crowd"]:
		if not d.get(k) is Array:
			return false
	var records: Array = [d.player] + d.mates.values() + d.things.values() + d.doors.values() + d.sick + d.crowd
	return records.all(func(r: Variant) -> bool: return r is Dictionary)


static func _info(r: Dictionary) -> Dictionary:
	var b: Dictionary = r.body
	return {"saved_at": r.saved_at, "phase": b.phase, "clock": b.clock, "seed": int(b.seed), "day": int(b.get("day", 1)), "home": _home(b)}


static func _home(b: Dictionary) -> Array:
	## Ids of the companions at the base: the dawn's own record, else where they stand.
	var known: Variant = b.flags.get("home_ids")
	if known is Array:
		return known.duplicate()
	var out := []
	for id: String in b.mates:
		var p: Variant = b.mates[id].get("pos")
		if p is Array and p.size() == 2 and Campus.shared().in_zone(Vector2(p[0], p[1]), "base"):
			out.append(id)
	return out
