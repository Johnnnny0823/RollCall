class_name Pack
extends RefCounted
## Turns plain state objects into JSON-safe dictionaries and back, field by field.
## Fields whose name starts with "_" are scratch values and are never written.

static var _fields := {}


static func fields(o: Object) -> Array:
	var key: String = (o.get_script() as Script).resource_path
	if not _fields.has(key):
		var out := []
		for p: Dictionary in o.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not String(p.name).begins_with("_"):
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
		TYPE_ARRAY:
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
			_:
				o.set(f, v)
