class_name Door
extends RefCounted

var id := ""
var open := false
var slide := 0.0         ## 0 shut .. 1 fully open
var latched := false
var broken := false
var hp := 100.0
var plank := 0.0         ## what boards nailed across it can still take

var _name := ""
var _axis := "h"
var _rect := Rect2()
var _latch := ""
var _kind := "slide"
var _hp_max := 100.0
var _cells: Array[Vector2i] = []
var _mid := Vector2.ZERO
var _slow := false
var _shake := 0.0
var _attackers := 0
var _solid := true


func setup(d: Dictionary) -> void:
	id = d.id
	open = d.open
	slide = 1.0 if open else 0.0
	latched = d.latch != ""
	hp = d.hp
	bind(d)


func bind(d: Dictionary) -> void:
	_name = d.name
	_axis = d.axis
	_latch = d.latch
	_kind = d.kind
	_hp_max = d.hp
	_rect = Rect2(d.rect[0], d.rect[1], d.rect[2], d.rect[3])
	_mid = _rect.get_center()
	_cells.clear()
	for i in int(d.size):
		_cells.append(Vector2i(int(d.x) + i, int(d.y) + 2) if _axis == "h" else Vector2i(int(d.x), int(d.y) + i))
	_solid = not open and not broken


func blocks() -> bool:
	return not broken and slide < 0.6
