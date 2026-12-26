class_name Mate
extends Body
## A companion. They walk everywhere; nothing in the game moves them through a door.

var title := ""
var post := Vector2.ZERO     ## where they stand while staying put
var goal := Vector2.ZERO
var job := ""                ## what keeps them here: "coil", "care", "tickets"
var ankle := 0.0             ## 大西瓜 only: 0 untreated .. 1 wrapped
var lame := false
var pack := 0.0              ## 李晨恩 only: how much of the cable is coiled
var hits := 0                ## bites since they last had a moment's rest
var hp := Tune.MATE_HP
var bleed := 0.0             ## seconds left while down
var known_dead := false      ## the player has seen it; until then they are only missing
var along := false           ## pushing the cart after the player instead of straight home
var via := ""                ## door they mean to leave by, when the short way is full
var crouch := false
var last_place := ""         ## zone id where the player last saw them
var last_clock := 0.0
var last_note := ""
var home_night := false      ## answered at the base during the night
var said: Array = []
var hide_at := Vector2.ZERO
var brace := ""              ## door of the classroom they are leaning on (mode "hold")

var _stair := Vector2(-999, -999)     ## the landing they are making for, or the one the player left by
var _wait_t := 0.0
var _lost_t := 0.0
var _threat := Vector2.ZERO
var _threat_d := 9999.0
var _shut := ""            ## door they opened and mean to close behind them
var _on_cart := false
var _arm_t := 0.0          ## seconds until they can shove again
var _safe_t := 0.0
var _stuck_cart := 0.0
var _scene_speed := 68.0


func once(key: String) -> bool:
	if key in said:
		return false
	said.append(key)
	return true


func up() -> bool:
	return mode != "down" and mode != "dead"
