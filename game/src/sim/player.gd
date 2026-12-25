class_name Player
extends Body

var hp := Tune.HP_MAX
var stamina := Tune.STAMINA
var stamina_max := Tune.STAMINA
var stamina_wait := 0.0
var sneak := false
var running := false
var iframe := 0.0
var shove_t := 0.0
var throw_t := 0.0
var hurt_t := 0.0
var hands: Array = []        ## ids of carried things, at most two
var grab := ""               ## id of the thing being pushed
var grab_off := Vector2.ZERO ## thing position relative to the player while pushing
var grab_latched := false    ## toggle mode: keep holding after the key is released
var brace := ""              ## door being held shut with the shoulder
var busy := ""               ## timed action
var busy_t := 0.0
var busy_need := 0.0
var busy_on := ""
var bandaged := false

var _focus := ""
var _press_t := -1.0
var _press_on := ""
var _shove_dir := Vector2.DOWN
var _shove_done := false
var _step := 0.0
var _winded := false
var _blocked := 0.0


func free_hand() -> bool:
	return hands.size() < 2
