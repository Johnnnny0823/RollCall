class_name Passer
extends Body
## Festival visitors and volunteers. They only exist in the afternoon.

var look := 0
var lane := -1        ## index of the walking loop, -1 = stands still
var at := 0           ## next point on that loop
var post := Vector2.ZERO
var speed := 48.0
var helper := false   ## volunteers follow the speaker to its new spot
var wait := 0.0
var gone := false
