class_name AudioBed
extends RefCounted
## One long loop whose level is steered. It starts when it is wanted and stops when silent.

## Starting in the middle of a file costs 3 to 7 ms of decoding, so only one bed does it per frame.
static var turn := true

var p := AudioStreamPlayer.new()
var now := 0.0                 ## amplitude, 1 = as mixed
var want := 0.0
var up := 1.2                  ## seconds to get about two thirds of the way
var down := 1.2
var trim := 0.0                ## dB
var anywhere := true           ## start at a random place in the loop
var seconds := 0.0


func _init(id: String, bus: String, trim_db := 0.0, up_s := 1.2, down_s := 1.2) -> void:
	p.stream = AudioBank.shared().piece(id)
	p.bus = bus
	p.name = id
	seconds = AudioBank.shared().seconds(id)
	trim = trim_db
	up = up_s
	down = down_s


func step(dt: float, most := INF) -> void:
	## most: no slower than this, when the picture has jumped somewhere else.
	var tc := minf(most, up if want > now else down)
	now = want if tc <= 0.0 else lerpf(now, want, 1.0 - exp(-dt / tc))
	if absf(now - want) < 0.002:
		now = want
	if now > 0.0:
		p.volume_db = linear_to_db(now) + trim
		if not p.playing and (turn or not anywhere):
			turn = turn and not anywhere
			p.play(AudioBank.shared().rng.randf() * seconds * 0.98 if anywhere else 0.0)
	elif p.playing:
		p.stop()


func snap(v: float) -> void:
	want = v
	now = v


func cut() -> void:
	## Gone within one mix step.
	snap(0.0)
	p.stop()
