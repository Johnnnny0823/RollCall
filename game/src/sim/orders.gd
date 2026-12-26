class_name Orders
extends RefCounted
## One tick of player intent. The keyboard, the replay bot and the tests all fill in
## the same structure, so nothing can act on the world except through it.

var move := Vector2.ZERO
var run := false
var sneak := false
var use := false          ## E is down
var use_hit := false      ## E went down this tick
var spray := false        ## the attack key is down: an extinguisher goes on for as long
var strike := false       ## swing what is in the fist, or shove with bare hands
var shove := false        ## always shove
var throw := false
var aim := Vector2.ZERO   ## world position under the cursor
var has_aim := false
var call_tap := false
var call_hold := false
var remote := false
var volume := 0
var rotate := false
var next := false         ## cycle overlapping targets
var drop := false
var heal := false         ## dress a wound with whatever is in the bag
var toggle_grab := false  ## E takes hold with a tap and lets go with a tap, instead of being held down
var choose := ""          ## pick made on an open panel


func clear_edges() -> void:
	use_hit = false
	strike = false
	shove = false
	throw = false
	call_tap = false
	call_hold = false
	remote = false
	volume = 0
	rotate = false
	next = false
	drop = false
	heal = false
	choose = ""
