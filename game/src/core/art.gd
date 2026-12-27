extends Node
## Autoload "Art". Loads sprite indexes once, and the pictures ahead of time.

const PICTURES := "res://assets/art/"
const AT_ONCE := 3        ## pictures handed to the graphics card in one frame

var props := {}
var anims := {}
var extras := {}
var portraits := {}
var place := {}          ## sprites of the big campus: assets/art/place.png

var _kept := {}          ## path -> picture. Held for good, so whoever asks for one later has it at once
var _coming: Array[String] = []
var _drawn: Array[Texture2D] = []      ## what the small canvas shows this frame
var _canvas: SubViewport
var _hand: Node2D


func _enter_tree() -> void:
	props = _read("props")
	anims = _read("anims")
	extras = _read("extras")
	portraits = _read("portraits")
	place = _read("place")


func _ready() -> void:
	set_process(false)         # not earlier: the engine switches it on by itself just before this


func warm() -> void:
	## Begins to read every picture on other threads. Left to the moment somebody first walks into
	## view, a slow disk would hold that frame for a third of a second. Asking for a picture that
	## is still on its way simply waits for it.
	if not _coming.is_empty() or not _kept.is_empty():
		return
	for f in ResourceLoader.list_directory(PICTURES):
		if f.ends_with(".png") and ResourceLoader.load_threaded_request(PICTURES + f, "Texture2D") == OK:
			_coming.append(PICTURES + f)
	# The driver keeps a picture in main memory until it is first drawn, and where memory is short
	# that first time costs a tenth of a second. So each is drawn once where nobody sees it.
	_canvas = SubViewport.new()
	_canvas.size = Vector2i(8, 8)
	_canvas.disable_3d = true
	_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_hand = Node2D.new()
	_hand.draw.connect(func() -> void:
		for t in _drawn:
			_hand.draw_texture_rect(t, Rect2(0, 0, 8, 8), false))
	_canvas.add_child(_hand)
	add_child(_canvas)
	set_process(true)


func ready_now() -> bool:
	return _canvas == null and not _kept.is_empty()


func _process(_dt: float) -> void:
	var done := _coming.is_empty()        # the last ones have been on the canvas for a frame by now
	_drawn.clear()
	for path: String in _coming.duplicate():
		if _drawn.size() < AT_ONCE and ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_take(path)
			if _kept[path] is Texture2D:
				_drawn.append(_kept[path])
	_hand.queue_redraw()
	if done:
		_canvas.queue_free()
		_canvas = null
		set_process(false)


func _exit_tree() -> void:
	for path: String in _coming.duplicate():
		_take(path)


func _take(path: String) -> void:
	_coming.erase(path)
	_kept[path] = ResourceLoader.load_threaded_get(path)


func _read(n: String) -> Dictionary:
	var path := "res://data/%s.json" % n
	if not FileAccess.file_exists(path):
		return {}
	return JSON.parse_string(FileAccess.get_file_as_string(path))
