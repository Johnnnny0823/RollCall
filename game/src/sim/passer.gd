class_name Passer
extends Body
## Everybody who is neither the player, nor a companion, nor infected: visitors, volunteers and
## the few people with a name whom the scenes are about.
## mode: idle, stand, leave (the festival), gape, flee, trip, hide, hit, down (the outbreak),
## act (a scene or a job).

var look := 0
var role := ""        ## guard, girl, zhe, stu_a, stu_b, stu_c, suit; "" for people without a name
var kind := ""        ## parent, child, elder, vendor, band, athlete, mascot, alumni, press; "" = student
var kin := ""         ## a child: whom it holds on to
var safe := false     ## somebody with a child, and the child: they always get away
var anim := "idle"    ## what to show in mode act
var lane := -1        ## index of the walking loop, -1 = stands still
var at := 0           ## next point on that loop
var post := Vector2.ZERO
var speed := 48.0
var helper := false   ## volunteers follow the speaker to its new spot
var wait := 0.0
var gone := false
var going := false    ## mode act: on the way to post
var heed := 0.0       ## seconds of gaping before running along with everybody else; running: when they fall
var fate := ""        ## east = believes the loudspeaker, hide = does not dare to move, lost = nobody sees what happens to them
var turns := false    ## lying there: gets up again
var seen := false     ## the player saw them run
var covered := false  ## somebody has laid a sheet over them

var job := ""         ## the evening before: what they are doing (map.json "lives")
var room := ""        ## and where they live
var who := ""         ## a name to talk to that is not a role in the scenes
var raised := 0.0     ## px above the floor: asleep in a bunk

var _aim := Vector2.ZERO
var _was := Vector2.ZERO
var _held := 0        ## looks in a row at which they had not got anywhere
var _n := 0           ## staggers what is only looked at now and then
