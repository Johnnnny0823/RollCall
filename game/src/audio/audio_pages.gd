class_name AudioPages
extends Node
## Sounds of menus and panels. It watches the pages themselves, so no page has to know about
## sound: anything in the tree with a `chosen` signal and a focus index `at` counts as one.

const OPEN := {"panel_book": "page", "panel_recap": "page", "panel_duty": "magnet", "panel_plan": "chalk", "panel_clue": "phone",
	"panel_breakfast": "put_down", "panel_intercom": "switch"}
const NO := ["back", "close", "no", "resume", "cancel"]

var _voices: AudioVoices
var _pages: Array[Dictionary] = []
var _chose := 0                ## msec of the last choice
var _any := 0


func _init(room: AudioVoices) -> void:
	_voices = room


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_look)
	Settings.changed.connect(_setting)


func _look(n: Node) -> void:
	if not n is Node2D or not n.has_signal("chosen") or not "at" in n or not "live" in n:
		return
	n.connect("chosen", _picked)
	var kind := ""
	if n.get_script() != null:
		kind = (n.get_script() as Script).resource_path.get_file().get_basename()
	_pages.append({"n": n, "at": -1, "leaving": false, "asking": false})
	if OPEN.has(kind):
		ui(OPEN[kind])


func open() -> bool:
	return not _pages.is_empty()


func _picked(id: String) -> void:
	_chose = Time.get_ticks_msec()
	ui("ui_back" if id in NO else "ui_ok")


func _setting() -> void:
	if open():
		ui("pick")


func ui(sound: String) -> void:
	_any = Time.get_ticks_msec()
	_voices.play(sound, 0.0, 1.0, "Sfx")


func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	var i := 0
	while i < _pages.size():
		var q := _pages[i]
		if not is_instance_valid(q.n) or (q.n as Node).is_queued_for_deletion() or not (q.n as Node2D).visible:
			_pages.remove_at(i)
			if not q.leaving and now - _chose > 160:
				ui("ui_back")          # closed with the escape key, so nothing was chosen
			continue
		var n: Node = q.n
		var leaving: bool = "leaving" in n and float(n.get("leaving")) >= 0.0
		if leaving and not q.leaving:
			q.leaving = true
			if now - _chose > 160:
				ui("ui_back")
		var asking: bool = "asking" in n and not (n.get("asking") as Dictionary).is_empty()
		if asking != q.asking:
			q.asking = asking
			if asking:
				ui("ui_no")
			elif now - _chose > 160:
				ui("ui_back")
			q.at = n.get("at")
		if q.at != n.get("at"):
			if q.at >= 0 and now - _any > 40 and not leaving:
				ui("ui_move")
			q.at = n.get("at")
		i += 1
