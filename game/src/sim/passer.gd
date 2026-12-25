class_name Passer
extends Body
## Everybody who is neither the player, nor a companion, nor infected: visitors, volunteers and
## the few people with a name whom the scenes are about.
## mode: idle, stand, leave (the festival), gape, flee, hit, down (the outbreak), act (a scene or a job).

var look := 0
var role := ""        ## guard, girl, zhe, stu_a, stu_b, stu_c; "" for people without a name
var anim := "idle"    ## what to show in mode act
var lane := -1        ## index of the walking loop, -1 = stands still
var at := 0           ## next point on that loop
var post := Vector2.ZERO
var speed := 48.0
var helper := false   ## volunteers follow the speaker to its new spot
var wait := 0.0
var gone := false
var going := false    ## mode act: on the way to post
var heed := 0.0       ## seconds of gaping before running along with everybody else
