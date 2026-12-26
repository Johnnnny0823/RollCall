class_name AudioClock
extends RefCounted
## How far behind the program the loudspeakers are. Drivers report a latency, but some mix a
## large block at once and report nothing, so the longest gap between two mixes counts too.
##
## Asking the engine when it last mixed waits for the mixer to finish, which can take longer
## than a frame. A thread of its own does the asking; the game only reads what it noted.

const EVERY := 4               ## ms between two questions

static var _block := 0.0
static var _lock := Mutex.new()
static var _asker: Thread
static var _users := 0
static var _going := false
static var _mixed := 0         ## ticks (us) of the last mix, 0 = nobody has asked yet
static var _driver := 0.0


static func open() -> void:
	## One director more. The first one starts the thread.
	_users += 1
	if _users > 1:
		return
	_going = true
	_mixed = 0
	_asker = Thread.new()
	_asker.start(_ask, Thread.PRIORITY_LOW)


static func close() -> void:
	_users -= 1
	if _users > 0 or _asker == null:
		return
	_lock.lock()
	_going = false
	_lock.unlock()
	_asker.wait_to_finish()
	_asker = null


static func _ask() -> void:
	var slow := 0
	var late := 0.0
	while true:
		var gap := AudioServer.get_time_since_last_mix()
		var at := Time.get_ticks_usec() - int(gap * 1e6)
		if Time.get_ticks_msec() >= slow:
			slow = Time.get_ticks_msec() + 2000
			late = AudioServer.get_output_latency()
		_lock.lock()
		_mixed = at
		_driver = late
		var on := _going
		_lock.unlock()
		if not on:
			return
		OS.delay_msec(EVERY)


static func since() -> float:
	## Seconds since the last mix.
	_lock.lock()
	var at := _mixed
	_lock.unlock()
	if at == 0:
		return AudioServer.get_time_since_last_mix()
	return maxf(0.0, (Time.get_ticks_usec() - at) / 1e6)


static func watch() -> void:
	## Once per frame.
	_block = maxf(minf(since(), 0.12), _block * 0.9995)


static func lag() -> float:
	return maxf(_driver, _block)


static func ahead() -> float:
	## Where to start a stream so that it is in the right place when it comes out: it waits for
	## the next mix first, then for the driver.
	return clampf(lag() - since(), 0.0, 0.2)
