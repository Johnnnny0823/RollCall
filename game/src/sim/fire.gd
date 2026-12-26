class_name Fire
extends RefCounted
## One thing that burns: a stall, a tent. id is the entry in the map's list, pos its foot in the middle.

var id := ""
var pos := Vector2.ZERO
var size := 0.05         ## 0 embers .. 1 the whole thing
var t := 0.0
var wide := 48.0
var deep := 14.0
var fuel := 150.0        ## seconds it still has to burn


func rect() -> Rect2:
	return Rect2(pos.x - wide / 2.0, pos.y - deep, wide, deep)


func gap(at: Vector2) -> float:
	## Distance from its edge.
	var q := rect()
	return at.distance_to(Vector2(clampf(at.x, q.position.x, q.end.x), clampf(at.y, q.position.y, q.end.y)))
