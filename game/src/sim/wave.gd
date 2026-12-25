class_name Wave
extends RefCounted
## One sound spreading over the tile grid. It grows a little every tick, so listeners
## react in the order the sound reaches them. Distances are quarter tiles.

const FAR := 1 << 20

var at := Vector2.ZERO
var loud := 0.0
var kind := ""
var src := ""
var limit := 0
var cur := 0
var dist := PackedInt32Array()
var rings: Array[PackedInt32Array] = []
var told := {}
var done := false


func save() -> Dictionary:
	## The spread itself is worked out again on loading.
	return {"at": [at.x, at.y], "loud": loud, "kind": kind, "src": src, "cur": cur, "told": told.keys()}
