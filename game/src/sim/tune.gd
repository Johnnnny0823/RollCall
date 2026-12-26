class_name Tune
extends RefCounted
## Every balance number in one place. Distances in px (16 px = 1 tile), time in seconds,
## loudness in tiles of open air.

const T := 16.0
const DT := 1.0 / 60.0

# --- player -----------------------------------------------------------------
const WALK := 66.0
const RUN := 108.0
const SNEAK := 35.0
const ACCEL := 980.0
const DECEL := 1250.0
const BODY := 5.0
const HP_MAX := 3
const STAMINA := 100.0
const STAMINA_RUN := 13.0
const STAMINA_REGEN := 20.0
const STAMINA_DELAY := 0.55
const SHOVE_COST := 20.0
const SHOVE_REACH := 27.0
const SHOVE_TIME := 0.34
const SHOVE_LAND := 0.09
const SHOVE_KNOCK := 175.0
const IFRAMES := 1.6
const THROW_MAX := 176.0
const THROW_SPEED := 230.0
const DOOR_BACK := 1.1        ## seconds a hand still finds the door one has just come through, without turning round
const DOOR_BACK_FAR := 124.0
const DOOR_AHEAD := 40.0       ## how far before a door the key already counts for somebody running at it
const DOOR_WAIT := 2.0        ## and how long the door is held for a companion who is right behind
const DOOR_KEEP := 0.7        ## seconds after that in which the key does not open it again
const REACH := 25.0

# --- things that move with you ------------------------------------------------
const PUSH_SPEAKER := 46.0
const PUSH_TABLE := 40.0
const CART_EMPTY := 82.0
const CART_LOADED := 64.0
const CART_RUN := 1.32
const CART_TURN := 4.7
const CART_TURN_LOADED := 4.0
const CART_AXLE := 9.0
const CART_R := 7.5
const CART_HANDLE := 19.0
const SUPPORT := 45.0

# --- companions ---------------------------------------------------------------
const MATE_WALK := 68.0
const MATE_RUN := 98.0
const MATE_CART := 60.0
const MATE_HP := 3
const MATE_SAFE := 2.6         ## seconds after a bite before the next one can land: time to turn round and shove
const BLEED := 70.0            ## seconds somebody who went down holds on
const REVIVE := 2.2            ## with something to dress the wound
const REVIVE_BARE := 5.0
const LIMP_RAW := 24.0
const LIMP_FIXED := 40.0
const FIX_DARK := 58.0
const FIX_LIT := 20.0
const PACK_TIME := 75.0

# --- infected -----------------------------------------------------------------
const SICK_DRIFT := 18.0
const SICK_SEEK := 45.0
const SICK_CHASE := 83.0
const SICK_LUNGE := 172.0
const SICK_CARRY := 52.0      ## as much of the target's own speed as a lunge takes along: enough for hands that drag something, not for running
const SIGHT_NIGHT := 104.0
const SIGHT_DAY := 92.0
const SIGHT_NEAR := 24.0
const SIGHT_SNEAK := 0.56
const SIGHT_COS := 0.34
const WINDUP := 0.46
const LUNGE := 0.24
const RECOVER := 0.85
const STAGGER := 0.95
const MEMORY := 9.0
const DAY_SLOW := 0.8         ## daylight makes them sluggish: a run always gets away
const DAY_MEMORY := 4.5
const DAY_CHASE := 6.5        ## seconds of chase in daylight before it gives up
const DAY_REST := 11.0        ## and seconds before it bothers again
const SEARCH := 7.0
const SICK_HP := 12.0
const WAVE_HIT := 0.5         ## of the usual power at a door: they strike all at once, not one after the other
const WAVE_RUN := 94.0        ## the packs of the later nights come running
const SICK_ENTER := 56.0      ## walking in from the road
const THUD := 1.0             ## shoved into a wall
const AMBUSH := 3.0           ## a blow from behind, crouched and unnoticed
const HERD := 74.0            ## the ones beside somebody who turns round turn as well

# --- loudness (tiles) ---------------------------------------------------------
const L_SNEAK := 1.0
const L_WALK := 3.2
const L_RUN := 8.0
const L_CART := 6.0
const L_CART_RUN := 10.0
const L_SPEAKER_ROLL := 5.0
const L_TABLE := 7.0
const L_SHOVE := 5.0
const L_CAN := 17.0
const L_RING := 20.0
const L_DOOR := 4.5
const L_DOOR_SNEAK := 1.5
const L_BANG := 10.0
const L_SHOUT := 7.0
const L_WHISPER := 2.5
const L_BEEP := 16.0
const L_CRASH := 15.0
const L_HORN := 30.0

const WALL_COST := 5.0
const GLASS_COST := 2.5
const DOOR_COST := 3.0
const RAIN_FACTOR := 0.42
const RAIN_FLOOR := 2.2

# --- the song: [name, start, end, loudness] -------------------------------------
const SONG := [
	["前奏", 0.0, 4.0, 13.0],
	["安靜段", 4.0, 13.0, 21.0],
	["副歌", 13.0, 26.0, 57.0],      ## from the stage it just reaches the canopy, 50 tiles away as sound goes
	["尾奏", 26.0, 30.0, 16.0],
]
const SONG_LEN := 30.0
const VOLUMES := [0.5, 0.75, 1.0]
const VOLUME_DRAIN := [0.45, 0.7, 1.0]

# --- power: one battery holds 30 seconds of full-volume song ----------------------
const BATTERY := 30.0
const SPARE := 8.0               ## what is left in the spare unless someone puts it on charge
const CHARGE_RATE := 1.6
const LAMP_DRAIN := 0.5
const MEAL_COST := 9.0
const NIGHT_LAMP_DRAIN := 0.16
const HORN_COST := 0.0

# --- doors --------------------------------------------------------------------
const CALM_HIT := 0.24
const ANGRY_HIT := 3.0
const HIT_EVERY := 1.25
const BRACE := 0.28
const BRACE_MATE := 0.55      ## the same for a companion
const TABLE_HP := 90.0

# --- night --------------------------------------------------------------------
const MINUTE := 4.0            ## real seconds per in-game minute during the rescue
const STORM_FULL := 340.0      ## seconds from blackout until rain covers most sound
const SHELTER_RAIN := 0.36     ## rain level at which infected start looking for a roof
const SHELTER_SPEED := 36.0
const L_COOK := 13.0
const L_PHONE := 12.0

# --- hunger: starts the first time the classroom is safe --------------------------
const FOOD := 100.0
const FOOD_FIRST := 28.0       ## nobody has eaten since noon
const FOOD_FALL := 0.085       ## per second
const FOOD_LOW := 30.0         ## below this breath comes back slowly
const FOOD_EMPTY_AIR := 62.0   ## the most breath an empty stomach allows
const BREAD := 40.0
const COLD_FOOD := 35.0
# --- the day of the fair ---------------------------------------------------------
const L_ALARM := 42.0          ## a car that somebody knocked against: nearly as far as the chorus
const L_CAR_CRASH := 48.0
const ALARM_TIME := 20.0
const ALARM_USES := 3          ## then the battery of that car is flat
const FIRE_GROW := 14.0        ## seconds from the first flame until all of it burns
const FIRE_LAST := 150.0
const FIRE_SPREAD := 72.0      ## px it can jump
const BURN_SICK := 4.2         ## seconds one of them runs about in flames
const SPRAY_LAST := 8.0        ## seconds of powder in one extinguisher
const SPRAY_REACH := 66.0
const SPRAY_ARC := 0.72
const SPRAY_FIRE := 0.55       ## of a full fire, per second
const BLIND := 3.0
const L_SPRAY := 9.0
const L_WAIL := 40.0
const BURST := 5.0             ## seconds a runner keeps it up
const L_BABY := 48.0
const L_GROWL := 8.5          ## one that spots somebody draws in the ones around it


static func section(at: float) -> int:
	for i in SONG.size():
		if at < SONG[i][2]:
			return i
	return SONG.size() - 1
