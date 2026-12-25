class_name Thing
extends RefCounted
## A movable object: speaker, cart, folding table, battery, and everything that goes in a bag.
## `at` is the only record of where a carried object is, so nothing can exist twice.

var id := ""
var kind := ""
var pos := Vector2.ZERO
var at := ""             ## "" ground, "hand" (in the bag), "worn", "cart", "speaker", "clinic", "strip"
var n := 1               ## materials pile up
var head := 0.0          ## cart heading in radians
var v := 0               ## table: 0 wide, 1 deep
var hp := 0.0            ## table, weapon, armour
var wedge := ""          ## table: door it blocks
var charge := 0.0        ## battery: seconds of full-volume song left
var socket := ""         ## speaker: floor socket it is plugged into
var playing := false
var song := 0.0          ## playhead, kept while paused
var vol := 2
var rider := ""          ## cart: companion on board
var cargo := ""          ## cart: thing on board
var used := false

var _prev := Vector2.ZERO
var _prev_head := 0.0
var _roll := 0.0
var _fly := Vector2.ZERO
var _fly_to := Vector2.ZERO
var _fly_from := Vector2.ZERO
var _fly_t := -1.0
var _fly_len := 1.0
var _ring := 0.0         ## alarm can: seconds it goes on ringing


func rect() -> Rect2:
	## Ground footprint for tables.
	return Rect2(pos - Vector2(15, 7), Vector2(30, 14)) if v == 0 else Rect2(pos - Vector2(7, 15), Vector2(14, 30))
