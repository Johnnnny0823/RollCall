class_name UiBit
extends Node2D
## A small piece of the HUD. It draws again only when what it says has changed; moving and
## fading are done on the node, which costs next to nothing.

var want := 0.0          ## opacity it is heading for
var shown := 0.0         ## opacity now
var speed := 7.0

var _said := ""
var _stamp := -1


func says(what: String) -> bool:
	## Call every frame with a short description of the content. True when it changed.
	if what == _said and _stamp == UiLook.stamp:
		return false
	_said = what
	_stamp = UiLook.stamp
	queue_redraw()
	return true


func fade(dt: float) -> void:
	if shown != want:
		shown = move_toward(shown, want, dt * speed)
		modulate.a = shown
	if visible != (shown > 0.004):
		visible = not visible


func snap(a: float) -> void:
	want = a
	shown = a
	modulate.a = a
	visible = a > 0.004


func put(x: float, y: float) -> void:
	## Place in design pixels, on whole output pixels.
	var q := (Vector2(x, y) * UiLook.u).round()
	if position != q:
		position = q
