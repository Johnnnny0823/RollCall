class_name Menu
extends CanvasLayer
## Title, pause, load, settings, keys, credits, and the page after falling. Pages lie on top
## of each other: Esc takes one off.

signal new_game(seed_number: int)  ## 0 = random
signal new_eve(seed_number: int)   ## the same, from the evening before
signal load_game(slot: String)
signal resume
signal to_title
signal quit

const PAGES := {
	"title": preload("res://src/ui/menu_title.gd"),
	"pause": preload("res://src/ui/menu_pause.gd"),
	"down": preload("res://src/ui/menu_down.gd"),
	"load": preload("res://src/ui/menu_load.gd"),
	"set": preload("res://src/ui/menu_set.gd"),
	"keys": preload("res://src/ui/menu_keys.gd"),
	"about": preload("res://src/ui/menu_about.gd"),
	"licence": preload("res://src/ui/menu_licence.gd"),
}

var page: UiPage
var page_name := ""

var _under: Array = []        ## [name, focused id] of the pages below
var _world: World             ## the one that just ended, for the page after falling
var _shut := -1


func _init() -> void:
	layer = 20


func open_title() -> void:
	_under.clear()
	_show("title")


func open_pause() -> void:
	_under.clear()
	_show("pause")


func open_down(w: World) -> void:
	_under.clear()
	_world = w
	_show("down")


func close() -> void:
	if page == null:
		return
	_drop()
	_under.clear()
	_world = null
	_shut = Engine.get_process_frames()


func is_open() -> bool:
	## Still open for the rest of the frame it closed in: the Esc that did it counts as
	## "just pressed" until then and would otherwise pause the game again.
	return page != null or _shut == Engine.get_process_frames()


func _process(dt: float) -> void:
	if page == null:
		return
	UiLook.fit(get_viewport().get_visible_rect().size)
	page.step(dt)


func _input(event: InputEvent) -> void:
	# Pages are children, so they have already had their chance at this event.
	if page == null or not event is InputEventKey:
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE or k.physical_keycode == KEY_ESCAPE or (InputMap.has_action("pause") and k.is_action("pause")):
		get_viewport().set_input_as_handled()
		if not page.back():
			_step_back()


func _step_back() -> void:
	if not _under.is_empty():
		var q: Array = _under.pop_back()
		_show(q[0], q[1])
	elif page_name == "pause":
		_resume()


func _resume() -> void:
	close()
	resume.emit()


func _show(name: String, focus := "") -> void:
	_drop()
	UiLook.fit(get_viewport().get_visible_rect().size)
	page_name = name
	page = (PAGES[name] as GDScript).new()
	if name == "down":
		page.set("w", _world)
	if name == "load":
		page.set("over_title", _under.is_empty() or _under[0][0] == "title")
	add_child(page)
	page.chosen.connect(_chosen)
	page.open()
	if focus != "":
		page.focus(focus)


func _drop() -> void:
	if page != null:
		page.live = false
		page.visible = false
		page.queue_free()
	page = null
	page_name = ""


func _chosen(id: String) -> void:
	match id:
		"back":
			_step_back()
		"resume":
			_resume()
		"eve":
			new_eve.emit(0)
		"new":
			new_game.emit(0)
		"again":
			new_game.emit(_world.seed_value if _world != null else 0)
		"to_title":
			to_title.emit()
		"quit":
			quit.emit()
		_:
			if id.begins_with("load:"):
				_load(id.trim_prefix("load:"))
			elif PAGES.has(id):
				_under.append([page_name, page.focused()])
				_show(id)


func _load(slot: String) -> void:
	load_game.emit(slot)
	# Whoever loads it closes the menu. Still here means it could not be read.
	if page != null and page.has_method("failed"):
		page.call("failed", slot)
