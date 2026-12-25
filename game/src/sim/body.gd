class_name Body
extends RefCounted
## Anything that stands on two feet.

var id := ""
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var face := Vector2.DOWN
var mode := "idle"
var t := 0.0          ## seconds in the current mode
var walked := 0.0     ## distance covered, drives step-synced animation and footsteps
var r := 5.0

var _prev := Vector2.ZERO
var _path := PackedVector2Array()
var _pi := 0
var _repath := 0.0
var _path_goal := Vector2(-999, -999)
var _stuck := 0.0
var _mark := Vector2.ZERO
var _push_v := 0.0     ## speed along the cart handle


func enter(m: String) -> void:
	mode = m
	t = 0.0


func drop_path() -> void:
	_path = PackedVector2Array()
	_pi = 0
	_repath = 0.0
	_path_goal = Vector2(-999, -999)


func turn_to(d: Vector2, rate: float) -> void:
	## Rotate facing toward d by at most rate radians.
	if d.length_squared() < 0.0001:
		return
	var a := face.angle_to(d)
	face = face.rotated(clampf(a, -rate, rate)).normalized()
