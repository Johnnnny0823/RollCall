extends Node
## Autoload "Art". Loads sprite indexes once.

var props := {}
var anims := {}
var extras := {}
var portraits := {}
var place := {}          ## sprites of the big campus: assets/art/place.png


func _enter_tree() -> void:
	props = _read("props")
	anims = _read("anims")
	extras = _read("extras")
	portraits = _read("portraits")
	place = _read("place")


func _read(n: String) -> Dictionary:
	var path := "res://data/%s.json" % n
	if not FileAccess.file_exists(path):
		return {}
	return JSON.parse_string(FileAccess.get_file_as_string(path))
