class_name AudioClock
extends RefCounted
## How far behind the program the loudspeakers are. Drivers report a latency, but some mix a
## large block at once and report nothing, so the longest gap between two mixes counts too.

static var _block := 0.0
static var _driver := 0.0
static var _ask := 0


static func watch() -> void:
	## Once per frame.
	_block = maxf(minf(AudioServer.get_time_since_last_mix(), 0.12), _block * 0.9995)
	var now := Time.get_ticks_msec()
	if now >= _ask:            # asking the driver is slow
		_ask = now + 2000
		_driver = AudioServer.get_output_latency()


static func lag() -> float:
	return maxf(_driver, _block)


static func ahead() -> float:
	## Where to start a stream so that it is in the right place when it comes out: it waits for
	## the next mix first, then for the driver.
	return clampf(lag() - AudioServer.get_time_since_last_mix(), 0.0, 0.2)
