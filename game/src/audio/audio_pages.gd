class_name AudioPages
extends Node
## Sounds of menus and panels. It watches the pages themselves, so no page has to know about
## sound: anything in the tree with a `chosen` signal and a focus index `at` counts as one.

const OPEN := {"panel_book": "page", "panel_recap": "page", "panel_duty": "magnet", "panel_plan": "chalk", "panel_tasks": "page", "panel_clue": "phone",
	"panel_breakfast": "put_down", "panel_intercom": "switch"}
const NO := ["back", "close", "no", "resume", "cancel"]
## The conversation box: how high each speaker's letters are written, and how many go by per dab.
const SPEAK := {"player": 1.0, "cen": 1.12, "you": 0.96, "man": 1.24, "guard": 0.74, "girl": 1.30, "zhe": 0.87, "stu_a": 1.18, "stu_b": 0.82, "stu_c": 1.27, "voice": 0.78, "suit": 0.80,
	"huang": 0.92, "qian": 1.22, "wei": 0.86, "su": 1.14, "zhan": 0.76, "liao": 0.88, "ke": 1.06, "niao": 1.20, "jiahao": 0.79, "manga": 1.17, "believer": 0.83,
	"warden": 0.72, "teacher": 0.90, "yandere": 1.32, "magician": 0.94, "net_head": 0.75, "washer": 1.15, "viewer": 1.04, "sick206": 0.84, "guard_day": 0.70,
	"dance_head": 1.25, "go_head": 0.89, "chess_head": 0.77, "cheer": 1.34, "runner_head": 0.98, "seven": 1.08, "caller": 0.81}
const DAB := 4
const SILENT := "，、。？！…：「」 "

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
	_pages.append({"n": n, "at": -1, "leaving": false, "asking": false, "talk": kind == "panel_talk", "page": 0, "n_was": 0, "answers": false})
	if OPEN.has(kind):
		ui(OPEN[kind])


func open() -> bool:
	return not _pages.is_empty()


func _picked(id: String) -> void:
	_chose = Time.get_ticks_msec()
	if id == "end":            # the last line of a conversation: the page is put away
		ui("talk_next")
		return
	ui("ui_back" if id in NO else "ui_ok")


func _setting() -> void:
	if open():
		ui("pick")


func ui(sound: String, pitch := 1.0, gain := 0.0) -> void:
	_any = Time.get_ticks_msec()
	_voices.play(sound, gain, pitch, "Sfx")


func speak(who: String, letter := "") -> void:
	## One dab of the pen while somebody's words appear. Any page that types may call it.
	if who != "yang" and (letter == "" or not letter in SILENT):          # 揚塵家 signs, or writes
		ui("talk_blip", SPEAK.get(who, 1.0))


func _talk(q: Dictionary) -> void:
	## The conversation box types its lines itself; this listens to how far it has come.
	var n: Node = q.n
	var pages: Array = n.get("pages")
	var page: int = n.get("page")
	if page >= pages.size():
		return
	if page != q.page:
		q.page = page
		q.n_was = 0
		ui("talk_next")
	var now := int(n.get("_n"))
	var was: int = q.n_was
	if now < was:
		was = 0
	if now / DAB > was / DAB and now - was < DAB * 5:          # finished at a key press: no rattle
		var text := "".join(PackedStringArray(pages[page].rows))
		speak(pages[page].who, text.substr(clampi(now - 1, 0, maxi(0, text.length() - 1)), 1))
	q.n_was = now
	var asks: bool = n.call("asking_now")
	if asks != q.answers:
		q.answers = asks
		if asks:
			ui("talk_choice")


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
		if q.talk and not leaving:
			_talk(q)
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
