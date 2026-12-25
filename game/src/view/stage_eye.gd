class_name StageEye
extends RefCounted
## Whom the picture belongs to and how it gets there: the player, a scene somewhere else, the open
## ground seen from a window upstairs. Places that do not lie next to each other are joined by a
## short dark; the picture stands still while it closes, so nobody sees the jump behind it.
##
## What to look at comes from the world itself (World.eye(), the player's storey), never from events,
## so a loaded game or a missed event cannot leave the camera behind. Events only choose the manner.

const DIP := {"stairs": [0.07, 0.06, 0.15], "cut": [0.13, 0.08, 0.34], "look": [0.10, 0.06, 0.30]}     ## seconds to close, stay dark, open
const PAN := 2.3                  ## how briskly a scene's camera glides
const OUT := 0.28                 ## a scene that ends in the dark

var at := Vector2.ZERO            ## what the picture is centred on
var region := 0
var dark := 0.0
var frozen := false               ## the picture closes: draw nothing new
var far := 0.0                    ## 1 = looking down from a window
var home := true                  ## it follows the player

var _campus: Campus
var _who := ""                    ## "player", "cut", or "look" and the window
var _snap := true
var _leap := false                ## get there at once, without a dark: a new world, a held camera
var _step := 0                    ## 0 open, 1 closing, 2 dark, 3 opening
var _t := 0.0
var _dip: Array = DIP.cut
var _shot := 0.0                  ## seconds on this place
var _drift := Vector2.ZERO
var _ahead := Vector2.ZERO
var _put_out := false             ## the scene has gone dark by itself
var _clock := 0
var _cuts := 0


func _init(c: Campus) -> void:
	_campus = c


func reset() -> void:
	_who = ""
	_leap = true
	_step = 0
	_ahead = Vector2.ZERO
	_put_out = false
	dark = 0.0
	far = 0.0
	frozen = false


func event(e: Dictionary) -> void:
	match e.e:
		"stairs":
			if e.get("who", "") == "player":
				_close("stairs")
		"cut_move":
			if e.get("how", "cut") == "cut":
				_close("cut")
		"cut_end":
			_close("cut")
		"look_on", "look_off":
			_close("look")
		"scene_dark":
			_put_out = true


func _close(how: String) -> void:
	if _leap:
		return
	_dip = DIP[how]
	if _step == 1:
		return
	_step = 1
	_t = _dip[0] * dark          # already half dark: only the rest of the way
	_cuts += 1


func frame(w: World, alpha: float, dt: float, view: Vector2, lock: Vector2) -> void:
	var now := Time.get_ticks_usec()
	var tick := dt if dt > 0.0 else clampf((now - _clock) / 1e6, 0.0, 0.05)     # a conversation stops the world, not the shutter
	_clock = now
	var p := w.player
	var me := p._prev.lerp(p.pos, alpha)
	var eye := w.eye()
	var who := "player"
	var to := me
	if lock.is_finite():
		who = "lock"
		to = lock
	elif eye.is_finite():
		who = "cut" if w.flags.has("cut") else "look " + String(w.flags.look)
		to = eye
	var there := _campus.region_of(to)
	if lock.is_finite() or _who in ["lock", ""]:
		_leap = _leap or who != _who
	elif _step == 0 and (who != _who or there != region):      # nobody announced it
		_close("look" if who.begins_with("look") or _who.begins_with("look") else "cut")
	if _leap:
		_step = 0
	frozen = false
	if _step == 1:
		_t += tick
		dark = clampf(_t / float(_dip[0]), 0.0, 1.0)
		if dark < 1.0:
			frozen = true
			return
		_step = 2
		_t = 0.0
		_snap = true
		_put_out = false
	elif _step == 2:
		_t += tick
		dark = 1.0
		if _t >= float(_dip[1]):
			_step = 3
			_t = 0.0
	elif _step == 3:
		_t += tick
		dark = 1.0 - smoothstep(0.0, 1.0, _t / float(_dip[2]))
		if _t >= float(_dip[2]):
			_step = 0
			dark = 0.0
	elif _put_out:
		dark = move_toward(dark, 1.0, tick / OUT)
	if who != _who:
		_snap = true
		_who = who
	region = there
	home = who == "player"
	_shot = 0.0 if _snap else _shot + dt
	var goal := to
	var pull := 8.5
	if who == "player":
		var moving := p.vel.length() > 1.0
		_ahead = _ahead.lerp(p.vel * 0.30 if moving else Vector2.ZERO, 1.0 - exp(-dt * 2.4))
		if not moving and _ahead.length() < 0.6:
			_ahead = Vector2.ZERO
		goal = me + Vector2(0, -14) + _ahead
		if not moving and _ahead == Vector2.ZERO:
			goal = goal.round()          # come to rest on whole texels
		goal = inside(goal, view, region)
		if not _snap:
			at = at.lerp(goal, 1.0 - exp(-dt * pull))
			if at.distance_to(goal) < 0.4 and not moving:
				at = at.move_toward(goal, dt * 5.0)
	elif who == "lock":
		goal = inside(to.round(), view, region)
		at = goal
	else:
		pull = PAN if who == "cut" else 1.5
		if _snap:
			var side := -1.0 if _cuts % 2 else 1.0
			_drift = Vector2(11.0 * side, 4.0) if who == "cut" else Vector2.ZERO
		# a scene comes to rest slowly; from a window the eye wanders a little
		var sway := _drift * exp(-_shot / 3.2) if who == "cut" else Vector2(sin(_shot * 0.31) * 7.0, sin(_shot * 0.23) * 3.0)
		goal = inside(to + sway, view, region)
		if _snap and who != "cut":       # begin right below the window and let the eye go out from there
			at = inside(_campus.under(me) + Vector2(0, 40), view, region)
			_snap = false
		elif not _snap:
			at = at.lerp(goal, 1.0 - exp(-dt * pull * smoothstep(0.0, 0.5, _shot + 0.1)))
	if _snap:
		at = goal.round()
	_snap = false
	_leap = false
	far = move_toward(far, 1.0 if who.begins_with("look") else 0.0, tick * (1.4 if _step == 0 else 9.0))


func inside(p: Vector2, view: Vector2, i: int) -> Vector2:
	## Keeps a picture of this size within one region. A storey that is lower than the picture shows
	## what is left over below its front, where the campus lies.
	var r := _campus.region_rect(i)
	var half := (view * 0.5).floor()
	for k in 2:
		var spare := view[k] - r.size[k]
		if spare < 0.0:
			p[k] = clampf(p[k], r.position[k] + half[k], r.end[k] - (view[k] - half[k]))
		elif k == 0 or i == 0:
			p[k] = r.get_center()[k]
		else:
			p[k] = r.position[k] - maxf(0.0, (spare - 48.0) * 0.5) + half[k]
	return p
