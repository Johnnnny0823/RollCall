extends Node
## Autoload "Settings": options and key bindings, kept in `path`. Nothing here depends on the
## input section of project.godot; the actions are registered from this file.

signal changed

const SAVE_DELAY := 0.5
const FLAGS := ["toggle_grab", "toggle_run", "toggle_sneak", "captions", "sound_icons", "fullscreen"]
const DEFAULTS := {
	"toggle_grab": true, "toggle_run": false, "toggle_sneak": false, "shake": 1.0, "flash": 1.0,
	"captions": true, "sound_icons": true, "fullscreen": false,
	"vol_master": 0.8, "vol_music": 0.9, "vol_sfx": 0.9, "vol_ambient": 0.8, "vol_voice": 0.9,
}
## A binding is {"key": physical keycode}, {"mouse": button} or {} for unbound.
const BINDS := {
	"move_up": {"key": KEY_W}, "move_down": {"key": KEY_S}, "move_left": {"key": KEY_A}, "move_right": {"key": KEY_D},
	"run": {"key": KEY_SHIFT}, "sneak": {"key": KEY_CTRL}, "use": {"key": KEY_E},
	"strike": {"mouse": MOUSE_BUTTON_LEFT}, "throw": {"mouse": MOUSE_BUTTON_RIGHT}, "shove": {"key": KEY_V},
	"bag": {"key": KEY_B}, "heal": {"key": KEY_H},
	"call": {"key": KEY_Q}, "remote": {"key": KEY_SPACE},
	"volume_up": {"mouse": MOUSE_BUTTON_WHEEL_UP}, "volume_down": {"mouse": MOUSE_BUTTON_WHEEL_DOWN},
	"rotate": {"key": KEY_R}, "next_target": {"key": KEY_F}, "drop": {"key": KEY_G}, "book": {"key": KEY_TAB}, "map": {"key": KEY_M}, "tasks": {"key": KEY_J}, "hurry": {"key": KEY_T},
	"pause": {"key": KEY_ESCAPE}, "dev_overlay": {"key": KEY_F3}, "quick_save": {"key": KEY_F5},
}
const KEY_NAMES := {
	KEY_SPACE: "空白鍵", KEY_SHIFT: "左 Shift", KEY_CTRL: "Ctrl", KEY_TAB: "Tab", KEY_ESCAPE: "Esc",
	KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→",
}
const MOUSE_NAMES := {
	MOUSE_BUTTON_LEFT: "左鍵", MOUSE_BUTTON_RIGHT: "右鍵", MOUSE_BUTTON_MIDDLE: "中鍵",
	MOUSE_BUTTON_WHEEL_UP: "滾輪上", MOUSE_BUTTON_WHEEL_DOWN: "滾輪下",
	MOUSE_BUTTON_WHEEL_LEFT: "滾輪左", MOUSE_BUTTON_WHEEL_RIGHT: "滾輪右",
	MOUSE_BUTTON_XBUTTON1: "側鍵1", MOUSE_BUTTON_XBUTTON2: "側鍵2",
}

var path := "user://settings.json"
var data := DEFAULTS.duplicate()
var binds := BINDS.duplicate(true)

var _dirty := false
var _wait := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reload()


func _process(dt: float) -> void:
	if not _dirty:
		return
	_wait -= dt
	if _wait <= 0.0:
		flush()


func _exit_tree() -> void:
	flush()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush()


func num(k: String) -> float:
	return float(data.get(k, 0.0))


func on(k: String) -> bool:
	return bool(data.get(k, false))


func put(k: String, value: Variant) -> void:
	if not DEFAULTS.has(k):
		return
	var v: Variant = _clean(k, value)
	if v == null or v == data[k]:
		return
	data[k] = v
	if k == "fullscreen":
		_apply_window()
	_touch()


# --------------------------------------------------------------------------
# Bindings
# --------------------------------------------------------------------------
func label(action: String) -> String:
	var b: Dictionary = binds.get(action, {})
	if b.has("mouse"):
		return MOUSE_NAMES.get(b.mouse, "滑鼠%d" % b.mouse)
	if b.has("key"):
		return _key_name(b.key)
	return "未設定" if binds.has(action) else ""


func rebind(action: String, event: InputEvent) -> String:
	var b := _binding_of(event)
	if b.is_empty() or not binds.has(action) or binds[action] == b:
		return ""
	var other := _owner_of(b, action)
	if other == "pause" and binds[action].is_empty():
		return ""      # nothing to hand back, and pause must stay reachable
	if other != "":
		binds[other] = binds[action]
	binds[action] = b
	_register()
	_touch()
	return other


func reset_keys() -> void:
	binds = BINDS.duplicate(true)
	_register()
	_touch()


func _key_name(code: int) -> String:
	if KEY_NAMES.has(code):
		return KEY_NAMES[code]
	# Show what is printed on the player's own keyboard layout where the platform can tell.
	if DisplayServer.get_name() != "headless":
		var local := DisplayServer.keyboard_get_keycode_from_physical(code as Key)
		if local != KEY_NONE:
			code = local
	return OS.get_keycode_string(code as Key)


func _binding_of(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var k := event as InputEventKey
		var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		return {} if code == KEY_NONE else {"key": int(code)}
	if event is InputEventMouseButton:
		return {"mouse": int((event as InputEventMouseButton).button_index)}
	return {}


func _owner_of(b: Dictionary, skip: String) -> String:
	for a: String in binds:
		if a != skip and binds[a] == b:
			return a
	return ""


func _register() -> void:
	for a: String in BINDS:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		InputMap.action_erase_events(a)
		var e := _event_for(binds[a])
		if e != null:
			InputMap.action_add_event(a, e)


func _event_for(b: Dictionary) -> InputEvent:
	if b.has("key"):
		var k := InputEventKey.new()
		k.device = -1
		k.physical_keycode = b.key
		return k
	if b.has("mouse"):
		var m := InputEventMouseButton.new()
		m.device = -1
		m.button_index = b.mouse
		return m
	return null


# --------------------------------------------------------------------------
# Storage
# --------------------------------------------------------------------------
func reload() -> void:
	_dirty = false
	data = DEFAULTS.duplicate()
	var root := _read_file()
	if not root.is_empty() and int(root.get("version", 1)) < 2:
		_from_first(root)
	var values: Variant = root.get("values")
	if values is Dictionary:
		for k: String in DEFAULTS:
			var v: Variant = _clean(k, values.get(k))
			if v != null:
				data[k] = v
	_load_binds(root.get("keys"))
	_register()
	_apply_window()
	changed.emit()


static func _from_first(root: Dictionary) -> void:
	## The first test version pushed things with the key held down and had one button for
	## shoving. Whoever left those as they were gets the new way of doing it.
	if root.get("values") is Dictionary:
		root.values.erase("toggle_grab")
	if root.get("keys") is Dictionary and root.keys.get("shove") is Dictionary and int(root.keys.shove.get("mouse", 0)) == MOUSE_BUTTON_LEFT:
		root.keys.erase("shove")


func flush() -> void:
	if not _dirty:
		return
	_dirty = false
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("settings not saved: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({"version": 2, "values": data, "keys": binds}, "\t"))
	f.close()
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_warning("settings not saved: %s" % error_string(err))


func _touch() -> void:
	_dirty = true
	_wait = SAVE_DELAY
	changed.emit()


func _read_file() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		return json.data
	# Kept aside so the next save does not destroy what the player may want to repair.
	var bad := path.get_basename() + ".bad.json"
	DirAccess.remove_absolute(bad)
	DirAccess.rename_absolute(path, bad)
	return {}


func _clean(k: String, v: Variant) -> Variant:
	## The value in the right type and range, or null when it is unusable.
	if k in FLAGS:
		return v if v is bool else null
	if not (v is float or v is int) or not is_finite(v):
		return null
	return clampf(v, 0.0, 1.0)


func _load_binds(stored: Variant) -> void:
	## The player's own choices are placed first; defaults only fill what is still free.
	binds = {}
	if stored is Dictionary:
		for a: String in BINDS:
			var b: Variant = _clean_bind(stored.get(a))
			if b != null and (b.is_empty() or _owner_of(b, a) == ""):
				binds[a] = b
	for a: String in BINDS:
		if not binds.has(a):
			binds[a] = BINDS[a].duplicate() if _owner_of(BINDS[a], a) == "" else {}
	if binds.pause.is_empty():
		var taker := _owner_of(BINDS.pause, "pause")
		if taker != "":
			binds[taker] = {}
		binds.pause = BINDS.pause.duplicate()


func _clean_bind(v: Variant) -> Variant:
	if not v is Dictionary:
		return null
	if v.is_empty():
		return {}
	for kind: String in ["key", "mouse"]:
		var code: Variant = v.get(kind)
		if (code is float or code is int) and code > 0 and (kind == "key" or code <= MOUSE_BUTTON_XBUTTON2):
			return {kind: int(code)}
	return null


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	var full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if on("fullscreen") and not full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not on("fullscreen") and full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
