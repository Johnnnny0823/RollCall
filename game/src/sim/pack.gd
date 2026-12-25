class_name Pack
extends RefCounted
## Turns plain state objects into JSON-safe dictionaries and back, field by field.
## Everything is written by default, working memory such as the current path included, so a
## loaded night goes on exactly as the saved one would have. SKIP lists what is rebuilt.

const SKIP := ["_prev", "_prev_head", "_name", "_axis", "_rect", "_latch", "_kind", "_hp_max", "_cells", "_mid", "_solid"]

static var _fields := {}


static func fields(o: Object) -> Array:
	var key: String = (o.get_script() as Script).resource_path
	if not _fields.has(key):
		var out := []
		for p: Dictionary in o.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not p.name in SKIP:
				out.append(p.name)
		_fields[key] = out
	return _fields[key]


static func save(o: Object) -> Dictionary:
	var d := {}
	for f: String in fields(o):
		d[f] = enc(o.get(f))
	return d


static func enc(v: Variant) -> Variant:
	match typeof(v):
		TYPE_VECTOR2:
			return [v.x, v.y]
		TYPE_PACKED_VECTOR2_ARRAY, TYPE_ARRAY:
			var a := []
			for e: Variant in v:
				a.append(enc(e))
			return a
		TYPE_DICTIONARY:
			var d := {}
			for k: Variant in v:
				d[str(k)] = enc(v[k])
			return d
		TYPE_STRING_NAME:
			return String(v)
	return v


static func points(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for e: Array in a:
		out.append(Vector2(e[0], e[1]))
	return out


static func load_into(o: Object, d: Dictionary) -> void:
	## Unknown keys are ignored and missing keys keep their default, so small additions
	## to a class do not break older saves.
	for f: String in fields(o):
		if not d.has(f):
			continue
		var now: Variant = o.get(f)
		var v: Variant = d[f]
		match typeof(now):
			TYPE_VECTOR2:
				o.set(f, Vector2(v[0], v[1]))
			TYPE_INT:
				o.set(f, int(v))
			TYPE_FLOAT:
				o.set(f, float(v))
			TYPE_BOOL:
				o.set(f, bool(v))
			TYPE_ARRAY:
				(now as Array).assign(v)
			TYPE_DICTIONARY:       # known entries only, each in the type it has now
				for k: Variant in now:
					if (v as Dictionary).has(k):
						now[k] = type_convert(v[k], typeof(now[k]))
			TYPE_PACKED_VECTOR2_ARRAY:
				o.set(f, points(v))
			_:
				o.set(f, v)
