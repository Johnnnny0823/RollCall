class_name Player
extends Body

var hp := Tune.HP_MAX
var stamina := Tune.STAMINA
var stamina_max := Tune.STAMINA
var stamina_wait := 0.0
var limber := 0.0            ## breath more, from the race in the afternoon until the first night is over
var sneak := false
var running := false
var iframe := 0.0
var shove_t := 0.0
var throw_t := 0.0
var hurt_t := 0.0
var bag: Array = []          ## ids of carried things, newest last
var gear := {"weapon": "", "body": "", "back": ""}      ## ids of what is worn or in the fist
var grab := ""               ## id of the thing being pushed
var grab_off := Vector2.ZERO ## thing position relative to the player while pushing
var grab_latched := false    ## toggle mode: keep holding after the key is released
var brace := ""              ## door being held shut with the shoulder
var busy := ""               ## timed action
var busy_t := 0.0
var busy_need := 0.0
var busy_on := ""
var bandaged := false
var swing_t := 0.0           ## time left in the swing of a weapon
var xp := 0
var level := 1
var points := 0              ## earned and not yet spent
var skill := {"body": 0, "arm": 0, "hand": 0, "calm": 0}
var food := Tune.FOOD
var spraying := false        ## white powder is coming out of the extinguisher
var cradle := false          ## the baby is in the arms: no running into things, no fighting
var latch := true            ## a tap takes hold of things, another tap lets go

var _focus := ""
var _came := ""          ## the open door they have just come through
var _came_t := 0.0       ## for how much longer a hand still reaches back to it
var _behind := ""        ## the door to pull shut as soon as they are through
var _behind_t := 0.0
var _behind_still := 0.0 ## seconds they have not been moving towards it
var _behind_in := false  ## and they have stood in it since
var _shut_t := 0.0       ## since when they have pulled a door shut on the run: hammering the key must not open it again
var _press_t := -1.0
var _press_on := ""
var _shove_dir := Vector2.DOWN
var _shove_done := false
var _swing_done := false
var _step := 0.0
var _winded := false
var _spray_t := 0.0
var _blocked := 0.0


func air_max() -> float:
	return Tune.STAMINA + 12.0 * int(skill.body) + limber
