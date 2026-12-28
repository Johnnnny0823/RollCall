class_name AudioPlaces
extends Node
## Where the ear is and what time it is: weather, rooms, the crowd, the fire bell, the night, the
## long days. Everything is worked out from the state of the world, so a loaded game sounds like
## the one that was saved. Events only trigger what happens once.

const QUIET := 1.7             ## seconds of nothing after the power goes
const BAR := 3.0               ## seconds, dawn guitar and metronome
const CALM_DRONE := 0.55
const HASTE := 1.4             ## seconds during which everything follows quickly, after the picture has jumped
const BELL_REACH := 130.0      ## tiles; and it is never quite out of hearing
const BELL_LEAST := 0.36
const LAB_REACH := 15.0
const BAND_REACH := 75.0       ## tiles: they practise at the far end, and one hears it everywhere, a little
const BAND_LEAST := 0.16
const HORDE_REACH := 110.0     ## tiles; from the classroom one hears them as soon as they are through the gate
const HORDE_LEAST := 0.14

## Long loops: [name, bus, seconds up, seconds down].
const BEDS := [["day", "Outdoor", 1.2, 1.2], ["crowd", "Mob", 1.2, 1.2], ["uneasy", "Mob", 1.6, 1.8], ["panic", "Mob", 0.5, 1.2],
	["fair", "Mob", 1.4, 1.4], ["stampede", "Mob", 0.9, 1.2],
	["wind", "Outdoor", 1.2, 1.2], ["rain_light", "Outdoor", 1.2, 1.2], ["rain_heavy", "Outdoor", 1.2, 1.2],
	["birds", "Outdoor", 1.2, 2.5], ["afternoon", "Outdoor", 2.5, 2.5], ["evening", "Outdoor", 2.5, 2.5],
	["traffic", "Outdoor", 1.6, 2.2], ["palms", "Outdoor", 1.6, 1.6], ["terrace", "Outdoor", 1.0, 1.0], ["pond", "Outdoor", 1.6, 1.6],
	["rain_roof", "Indoor", 1.2, 1.2], ["room", "Indoor", 1.2, 1.2], ["hall", "Indoor", 0.9, 0.9], ["showers", "Indoor", 0.8, 0.8],
	["library", "Indoor", 1.0, 1.0], ["canteen", "Indoor", 0.9, 0.6],
	["drone", "Score", 1.2, 1.2], ["tension", "Score", 0.9, 2.6], ["title", "Music", 0.5, 0.5]]
const PLACES := ["palms", "terrace", "pond", "hall", "showers", "library", "canteen"]
const ELECTRIC := ["day", "crowd", "uneasy", "fair", "wind", "room", "canteen", "traffic"]     ## gone within a breath of the blackout

## Zone -> [kind of room (AudioBuses.ROOMS), its own beds {name: how much}, how much plain room tone].
const ZONES := {
	"base": ["class", {}, 1.0], "clinic": ["small", {}, 1.0], "coop": ["small", {}, 1.0], "booth": ["small", {}, 1.0], "corridor": ["corridor", {}, 1.0],
	"service": ["small", {}, 1.0], "store": ["small", {}, 1.0], "courtyard": ["street", {"palms": 0.15}, 0.0], "yard": ["street", {}, 0.0], "canopy": ["street", {}, 0.0], "stage": ["none", {}, 0.0],
	"lane_w": ["street", {}, 0.0], "lane_e": ["street", {}, 0.0], "field": ["none", {}, 0.0],
	"t101": ["class", {}, 1.0], "t102": ["class", {}, 1.0], "t103": ["class", {}, 1.0], "t201": ["class", {}, 1.0], "t202": ["class", {}, 1.0], "t203": ["class", {}, 1.0],
	"t301": ["class", {}, 1.0], "t302": ["class", {}, 1.0], "t_office": ["small", {}, 1.0], "t1wc": ["tiled", {"showers": 0.4}, 0.4],
	"teach_hall": ["corridor", {}, 1.0], "teach2_hall": ["corridor", {}, 1.0], "teach3_hall": ["corridor", {}, 1.0],
	"teach_1f": ["corridor", {}, 1.0], "teach_2f": ["corridor", {}, 1.0], "teach_3f": ["corridor", {}, 1.0], "terrace": ["none", {"terrace": 1.0}, 0.0],
	"canteen": ["dining", {"canteen": 1.0}, 0.4], "kitchen": ["dining", {"canteen": 1.0}, 0.4], "club": ["class", {}, 1.0],
	"b101": ["class", {}, 1.0], "b201": ["class", {}, 1.0], "b202": ["class", {}, 1.0], "b_lounge": ["class", {}, 1.0],
	"biz_hall": ["corridor", {}, 1.0], "biz2_hall": ["corridor", {}, 1.0], "biz_1f": ["corridor", {}, 1.0], "biz_2f": ["corridor", {}, 1.0],
	"e101": ["lab", {}, 1.0], "e102": ["lab", {}, 1.0], "e201": ["lab", {}, 0.6], "e202": ["lab", {}, 1.0],
	"ee_hall": ["corridor", {}, 1.0], "ee2_hall": ["corridor", {}, 1.0], "ee_1f": ["corridor", {}, 1.0], "ee_2f": ["corridor", {}, 1.0],
	"lib_stacks": ["books", {"library": 1.0}, 0.0], "lib_hall": ["dining", {"library": 1.0}, 0.0], "lib_desk": ["books", {"library": 1.0}, 0.0],
	"lib_study": ["books", {"library": 1.0}, 0.0], "lib2_read": ["books", {"library": 1.0}, 0.0],
	"court": ["hall", {"hall": 1.0}, 0.0], "sport_hall": ["hall", {"hall": 0.8}, 0.2], "fitness": ["class", {"hall": 0.4}, 0.6],
	"lockers": ["tiled", {"showers": 0.5}, 0.4], "showers": ["tiled", {"showers": 1.0}, 0.0],
	"stadium": ["none", {}, 0.0], "pond": ["none", {"pond": 1.0}, 0.0], "teach_yard": ["street", {"pond": 0.2}, 0.0], "union_yard": ["street", {"palms": 0.2}, 0.0],
	"avenue": ["none", {"palms": 1.0}, 0.0], "lib_square": ["none", {"palms": 0.45, "pond": 0.15}, 0.0], "north_road": ["none", {"palms": 0.3}, 0.0],
	"south_road": ["none", {"palms": 0.35}, 0.0], "city_w": ["street", {}, 0.0], "city_e": ["street", {}, 0.0], "sport_yard": ["none", {"palms": 0.2}, 0.0],
	"dorm_court": ["none", {"palms": 0.2}, 0.0], "dorm_yard": ["street", {"palms": 0.3}, 0.0], "dorm_back": ["street", {}, 0.0],
	"dorm_lobby": ["corridor", {}, 1.0], "dorm1_hall": ["corridor", {}, 1.0], "dorm1_cor": ["corridor", {}, 1.0], "dorm2_hall": ["corridor", {}, 1.0], "dorm2_cor": ["corridor", {}, 1.0], "dorm3_hall": ["corridor", {}, 1.0], "dorm3_cor": ["corridor", {}, 1.0], "dorm_b_hall": ["corridor", {}, 1.0], "dorm_b_cor": ["corridor", {}, 1.0], "d2esc": ["corridor", {}, 1.0], "d3esc": ["corridor", {}, 1.0], "db_esc": ["corridor", {}, 1.0],
	"d2bath_m": ["tiled", {"showers": 1.0}, 0.0], "d2bath_f": ["tiled", {"showers": 1.0}, 0.0], "d3bath_m": ["tiled", {"showers": 1.0}, 0.0], "d3bath_f": ["tiled", {"showers": 1.0}, 0.0], "d1wc": ["tiled", {"showers": 0.4}, 0.4],
	"d101": ["class", {}, 1.0], "d102": ["class", {}, 1.0], "d103": ["class", {}, 1.0], "d104": ["class", {}, 1.0], "d201": ["class", {}, 1.0], "d202": ["class", {}, 1.0], "d203": ["class", {}, 1.0], "d204": ["class", {}, 1.0], "d205": ["class", {}, 1.0], "d206": ["class", {}, 1.0], "d207": ["class", {}, 1.0], "d208": ["class", {}, 1.0],
	"d301": ["class", {}, 1.0], "d302": ["class", {}, 1.0], "d303": ["class", {}, 1.0], "d304": ["class", {}, 1.0], "d305": ["class", {}, 1.0], "d306": ["class", {}, 1.0], "d307": ["class", {}, 1.0], "d308": ["class", {}, 1.0],
	"d_guest": ["class", {}, 1.0], "d_lounge": ["class", {}, 1.0], "d_study": ["class", {}, 1.0], "db_games": ["class", {}, 1.0], "db_gym": ["class", {}, 1.0], "db_net": ["class", {}, 1.0], "db_tables": ["class", {}, 1.0], "db_laundry": ["class", {}, 1.0], "db_bikes": ["hall", {}, 1.0],
	"d_shop": ["small", {}, 1.0], "d_mail": ["small", {}, 1.0], "d_porter": ["small", {}, 1.0], "d2tea": ["small", {}, 1.0], "d3tea": ["small", {}, 1.0], "db_plant": ["small", {}, 1.0], "db_copy": ["small", {}, 1.0], "db_store": ["small", {}, 1.0], "db_clubs": ["small", {}, 1.0],
	"d2dry": ["none", {"terrace": 0.6}, 0.0], "d3dry": ["none", {"terrace": 0.6}, 0.0],
	# the new campus
	"lake": ["none", {"pond": 1.0, "palms": 0.2}, 0.0], "ducks": ["none", {"pond": 1.0}, 0.0], "pool_hall": ["hall", {"hall": 0.7, "showers": 0.35}, 0.0],
	"pool_men": ["tiled", {"showers": 0.7}, 0.3], "pool_women": ["tiled", {"showers": 0.7}, 0.3], "pool_lobby": ["hall", {"hall": 0.5}, 0.5], "pool_guard": ["small", {}, 1.0], "pool_pump": ["small", {}, 1.0],
	"n_big": ["hall", {"hall": 0.4}, 0.6], "n101": ["class", {}, 1.0], "n_proj": ["class", {}, 1.0], "n201": ["class", {}, 1.0], "n202": ["class", {}, 1.0], "n301": ["class", {}, 1.0], "n302": ["class", {}, 1.0], "n303": ["class", {}, 1.0], "c101": ["class", {}, 1.0], "h_wait": ["class", {}, 1.0], "h_ward": ["class", {}, 1.0], "l_sem": ["class", {}, 1.0],
	"n_hall": ["corridor", {}, 1.0], "n2_hall": ["corridor", {}, 1.0], "n3_hall": ["corridor", {}, 1.0], "n_1f": ["corridor", {}, 1.0], "n_2f": ["corridor", {}, 1.0], "n_3f": ["corridor", {}, 1.0], "s_hall": ["corridor", {}, 1.0], "s2_hall": ["corridor", {}, 1.0], "s_1f": ["corridor", {}, 1.0], "s_2f": ["corridor", {}, 1.0], "h_1f": ["corridor", {}, 1.0], "c_hall": ["corridor", {}, 1.0], "skyway": ["street", {"terrace": 0.5}, 0.3],
	"s101": ["lab", {}, 1.0], "s201": ["lab", {}, 1.0], "s_cold": ["lab", {}, 1.0], "s_spec": ["books", {"library": 0.8}, 0.2], "l_read": ["books", {"library": 0.8}, 0.2], "s_office": ["small", {}, 1.0], "h_exam": ["small", {}, 1.0], "h_pharm": ["small", {}, 1.0], "k_noodle": ["small", {}, 1.0], "k_drink": ["small", {}, 1.0], "k_lunch": ["small", {}, 1.0], "l_porch": ["small", {}, 1.0], "l_prof": ["small", {}, 1.0], "l_tea": ["small", {}, 1.0], "glass1": ["small", {}, 1.0], "glass2": ["small", {}, 1.0],
	"pool_front": ["none", {"palms": 0.35}, 0.0], "bell_way": ["none", {"palms": 0.35}, 0.0], "east_road_n": ["none", {"palms": 0.35}, 0.0], "east_road_s": ["none", {"palms": 0.35}, 0.0], "n_yard": ["street", {"palms": 0.25}, 0.0], "sci_yard": ["street", {"palms": 0.25}, 0.0], "health_yard": ["street", {"palms": 0.25}, 0.0], "common_yard": ["street", {"palms": 0.25}, 0.0], "farm": ["none", {"palms": 0.5}, 0.0],
	"biz_yard": ["street", {"palms": 0.25}, 0.0], "ee_yard": ["street", {"palms": 0.25}, 0.0],
}
## The city behind the wall, by day, before anything has happened. Elsewhere outside: 0.25.
const CITY := {"city_w": 1.3, "city_e": 1.3, "avenue": 0.8, "south_road": 1.0, "north_road": 0.9, "lane_w": 0.6, "stadium": 0.5, "terrace": 0.7, "courtyard": 0.0, "stage": 0.0, "canopy": 0.0}

var beds := {}
var guitar: AudioSpot          ## or the metronome, when nobody is there to play
var horn: AudioSpot
var bell: AudioSpot            ## the fire bell, struck by hand
var lab: AudioSpot             ## the one room that still has current
var jam: AudioSpot             ## too many people at one door
var horde: AudioSpot           ## the group that is on its way to the classroom, wherever it is
var parade: AudioSpot          ## the marching band, practising
var tune := 0.0                ## seconds for which other music is close by; two tunes at two speeds are only a mess
var still := 0.0               ## 1 = everything out there holds its breath, for a few seconds
var sky := 1.0                 ## how much of the outside reaches the ear
var danger := 0.0
var title := false
var push := 0.0                ## 0..1, a menu or a fall pushes the world back
var zone := ""
var room := "none"             ## kind of room, see AudioBuses.ROOMS
var runners: Array[Passer] = []        ## people in panic near the ear, for the director
var strollers: Array[Passer] = []      ## people near the ear who have noticed nothing yet, for AudioFair
var close: Array[Sick] = []            ## infected near the ear, on its storey or audible from another

var _voices: AudioVoices
var _bank: AudioBank
var _once: Array[AudioStreamPlayer] = []
var _cue: AudioStreamPlayer
var _going: AudioStreamPlayer  ## the cue before, on its way out
var _siren: AudioStreamPlayer
var _look := 0.0
var _haste := 0.0
var _open := 1.0
var _threat := 0.0
var _crowd := 0.0
var _flight := 0.0
var _thick := 0.0              ## how dense the fair is round the ear
var _rush := 0.0               ## and how many run, within a few hundred steps
var _band := Vector2.INF       ## where the band stands
var _worry := 0.0              ## the crowd has begun to look round
var _tone := 1.0
var _own := {}
var _city := 0.0
var _jam := 0
var _jam_at := Vector2.ZERO
var _coming := 0               ## how many are on their way, and the middle of them
var _coming_at := Vector2.ZERO
var _thunder := 0.0
var _flick := 0.0
var _flick_on := 1.0
var _hum := 0.0
var _last := ""                ## what the guitar does next: "" plays on, "end" resolves, "stop" just ends
var _bar_at := -1.0
var _late := -1.0
var _phase := ""


func _init(box: AudioVoices) -> void:
	_voices = box
	_bank = AudioBank.shared()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for row: Array in BEDS:
		var b := AudioBed.new(row[0], row[1], 0.0, row[2], row[3])
		beds[row[0]] = b
		add_child(b.p)
	beds.title.anywhere = false
	beds.stampede.trim = -2.0          # never above the loudest scream; nobody has judged it by ear yet
	beds.panic.trim = 1.5
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_once.append(p)
	_siren = AudioStreamPlayer.new()
	_siren.stream = _bank.piece("siren")
	_siren.bus = "Outdoor"
	add_child(_siren)
	guitar = AudioSpot.new(_voices)
	guitar.bus = "Dawn"
	horn = AudioSpot.new(_voices)
	bell = AudioSpot.new(_voices)
	bell.bus = "Outdoor"               # walls take from it what they take from the weather
	bell.least = BELL_LEAST
	lab = AudioSpot.new(_voices)
	jam = AudioSpot.new(_voices)
	horde = AudioSpot.new(_voices)
	horde.least = HORDE_LEAST
	parade = AudioSpot.new(_voices)
	parade.bus = "Outdoor"
	parade.least = BAND_LEAST


# --------------------------------------------------------------------------
# Taking over a world
# --------------------------------------------------------------------------
func reset(w: World) -> void:
	for p in _once:
		p.stop()
	_cue = null
	_going = null
	_siren.stop()
	for s: AudioSpot in [guitar, horn, bell, lab, jam, horde, parade]:
		s.cut()
	still = 0.0
	_band = _where_they_play(w)
	_last = ""
	_bar_at = -1.0
	_late = -1.0
	_phase = w.phase
	_look = 0.0
	_haste = 0.0
	_worry = 0.0
	_jam = 0
	_measure(w)
	sky = _open
	_threat = 0.0
	danger = 0.0
	_thunder = 9.0
	for id: String in beds:
		if id != "title":
			beds[id].cut()
	if w.phase == "day" and w.phase_t < 1.0:
		once("bell", "Outdoor", -20.0)
	var left: float = w.flags.get("horn_t", 0.0)
	if w.phase == "dawn" and left > 0.5:
		horn.start("horn", w.anchor("horn_" + String(w.flags.horn)), Tune.L_HORN, -2.0, 6.4 - left, 0.1)


func once(id: String, bus: String, gain := 0.0, from := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	for p in _once:
		if not p.playing:
			p.stream = _bank.piece(id)
			p.bus = bus
			p.volume_db = gain
			p.pitch_scale = pitch
			p.play(from)
			return p
	return null


func cue(id: String, gain := 0.0) -> void:
	## A few notes of music. The one before gives way.
	if _cue != null and _cue.playing:
		if _going != null:
			_going.stop()
		_going = _cue
	_cue = once(id, "Score", gain)


# --------------------------------------------------------------------------
# Things that happen once
# --------------------------------------------------------------------------
func siren(from := 0.0) -> void:
	_siren.volume_db = -3.0
	_siren.play(from)


func ring(at: Vector2) -> void:
	if bell.id == "":
		bell.start("fire_bell", at, BELL_REACH, 2.0)


func blackout() -> void:
	bell.stop(0.7)             # the last stroke rings out
	once("blackout", "Indoor", -1.0)


func thunder(i: int, gain := 0.0) -> void:
	once("thunder_%d" % i, "Outdoor", gain - 1.0, 0.0, _bank.rng.randf_range(0.92, 1.04))
	_thunder = _bank.rng.randf_range(14.0, 32.0)


func start_horn(at: Vector2) -> void:
	horn.start("horn", at, Tune.L_HORN, -2.0)


func worry(n: int) -> void:
	## Each time that sound comes from the gate, more of them have heard it.
	_worry = maxf(_worry, [0.25, 0.55, 1.0][clampi(n - 1, 0, 2)])


func moved() -> void:
	## The picture is suddenly elsewhere, and the ear with it. Everything that lasts slides over
	## in about a third of a second; nothing jumps, so nothing clicks.
	_look = 0.0
	_haste = HASTE
	for s: AudioSpot in [guitar, horn, bell, lab, jam, horde, parade]:
		s.moved()


func worried() -> float:
	return _worry


static func _where_they_play(w: World) -> Vector2:
	## The largest group of people in band uniform.
	var best := Vector2.INF
	var most := 1
	var all: Array = w.campus.data.get("fair_stand", []).filter(func(e: Array) -> bool: return e[3] == "band")
	for a: Array in all:
		var mid := Vector2.ZERO
		var n := 0
		for b: Array in all:
			if absf(a[0] - b[0]) + absf(a[1] - b[1]) < 8.0:
				mid += Vector2(b[0], b[1]) * 16.0
				n += 1
		if n > most:
			most = n
			best = mid / n
	return best


func roll_end(w: World) -> void:
	## She waits for the bar line and plays the note she has kept back. Without her the
	## clockwork ticks one bar more and is stopped.
	if guitar.p.playing:
		var at := fposmod(guitar.position(), BAR)
		_bar_at = BAR - at + (BAR if BAR - at < 0.25 else 0.0)
		_last = "end" if _cen_home(w) else "stop"


func came_late() -> void:
	## She walks in after the roll: the bar is still owed.
	_late = 3.4


func _cen_home(w: World) -> bool:
	return w.campus.in_zone((w.mates.cen as Mate).pos, "base")


func turn(w: World) -> void:
	## Called before the events of a frame: they belong to the new phase already.
	if w.phase == _phase:
		return
	var before := _phase
	_phase = w.phase
	if _phase == "night" and before != "dawn":      # everything electric stops within a breath
		for id: String in ELECTRIC:
			beds[id].cut()
	elif _phase == "dawn":
		_siren.stop()
		bell.stop(0.3)
		for p in _once:
			p.stop()


# --------------------------------------------------------------------------
# Every frame
# --------------------------------------------------------------------------
func step(w: World, dt: float) -> void:
	AudioBed.turn = true
	turn(w)
	_look -= dt
	if _look <= 0.0:
		_look = 0.15
		_measure(w)
	_haste = maxf(0.0, _haste - dt)
	var quick := _haste > 0.0
	still = maxf(0.0, still - dt / (5.0 if still > 0.3 else 2.5))
	sky = lerpf(sky, _open, 1.0 - exp(-dt / (0.12 if quick else 0.3)))
	danger = lerpf(danger, _threat, 1.0 - exp(-dt / (0.5 if _threat > danger else (0.4 if quick else 2.5))))
	_beds(w, dt, quick)
	_outside()
	AudioBuses.echo(room, dt)
	_mains(w, dt)
	_morning(w, dt)
	_alarm(w, dt)
	horn.step(w, dt)
	if _going != null:                 # the older cue bows out
		_going.volume_db -= 70.0 * dt
		if _going.volume_db < -60.0:
			_going.stop()
			_going = null
	var rest := w.is_set("resting")
	if w.phase == "night" and w.rain > 0.66 and not rest:
		_thunder -= dt
		if _thunder <= 0.0:
			thunder(_bank.rng.randi_range(1, 2), _bank.rng.randf_range(-9.0, -2.0))
	elif rest:
		_thunder = maxf(_thunder, 6.0)


func _beds(w: World, dt: float, quick: bool) -> void:
	var inside := 1.0 - sky
	var t := w.phase_t
	var night := w.phase == "night"
	var rest := w.is_set("resting")
	for id: String in ["rain_light", "rain_heavy", "rain_roof", "wind"]:
		# while the night runs fast the storm swells in its own time
		beds[id].up = 3.0 if rest else 1.2
		beds[id].down = 0.32 if w.phase == "dawn" and t < 5.0 else (3.0 if rest else 1.2)
	var r := w.rain if night else 0.0
	beds.rain_light.want = smoothstep(0.03, 0.40, r) * (1.0 - 0.5 * smoothstep(0.55, 0.95, r))
	beds.rain_heavy.want = pow(smoothstep(0.25, 1.0, r), 1.15)
	beds.rain_roof.want = smoothstep(0.06, 0.9, r) * smoothstep(0.02, 0.45, inside)
	# only the first night begins with the power going; the others come with the clock
	var quiet := smoothstep(QUIET, 7.0, t) if night and w.day <= 1 else 1.0
	match w.phase:
		"day":
			beds.wind.want = 0.0
		"eve":
			beds.wind.want = 0.10
		"siren":
			beds.wind.want = 0.10 + 0.04 * minf(t, 11.0)
		"night":
			var bare := smoothstep(5.0, 17.0, t) if w.day <= 1 else 1.0      # after all that not even the wind, for a while
			beds.wind.want = bare * (0.75 + 0.35 * smoothstep(0.1, 0.35, r) - 0.65 * smoothstep(0.45, 0.95, r)) * (1.0 if w.day <= 1 else 0.35 + 0.65 * smoothstep(0.0, 25.0, t))
		_:
			beds.wind.want = 0.12 + 0.20 * smoothstep(960.0, 1070.0, w.clock)
	# the festival, and how it turns
	var hot := 1.0 if w.phase == "day" else (maxf(0.0, 1.0 - t / 3.5) if w.phase == "siren" else 0.0)
	var fear := 0.0
	if w.phase == "day":
		_worry = maxf(1.0 if w.is_set("strange") else 0.0, _worry - dt * 0.012)
		fear = _worry
	elif w.phase == "siren":
		fear = 1.0
	beds.day.want = hot
	beds.fair.want = _thick * hot * (1.0 - 0.8 * fear)
	beds.crowd.want = _crowd * hot * (1.0 - 0.75 * fear) * (1.0 - 0.4 * _thick)
	beds.uneasy.want = _crowd * fear * (1.0 if w.phase == "day" else maxf(0.0, 1.0 - t / 6.0) if w.phase == "siren" else 0.0)
	match w.phase:
		"siren":
			# close by single throats, further off one great noise; it thins as they get away or fall
			beds.stampede.want = _rush * smoothstep(0.0, 5.0, t)
			beds.panic.want = maxf(_flight, 0.30) * smoothstep(-0.6, 1.2, t) * (1.0 - 0.45 * beds.stampede.want)
		"night":           # in the dark nobody shouts who does not have to
			var last := maxf(0.0, 1.0 - t / 5.5) if w.day <= 1 else 0.0
			beds.stampede.want = 0.55 * _rush * last * last
			beds.panic.want = 0.4 * _flight * last
		_:
			beds.stampede.want = 0.0
			beds.panic.want = 0.0
	if w.phase == "eve":             # voices through walls; a street that does not get quiet tonight
		beds.crowd.want = _crowd * (0.55 if w.mains else 0.0)
	beds.traffic.want = _city * (0.6 if w.phase == "eve" else (hot if w.phase == "siren" else (1.0 if w.phase == "day" else 0.0)))
	# the days after it: an empty campus belongs to the birds, then to the insects
	var light := w.phase == "dawn"
	var h := w.clock
	beds.birds.want = smoothstep(1.0, 4.0, t) * (1.0 - 0.88 * smoothstep(560.0, 690.0, h)) if light else (0.8 * smoothstep(300.0, 380.0, h) * (1.0 - smoothstep(600.0, 700.0, h)) if w.phase == "eve" else 0.0)
	beds.afternoon.want = smoothstep(590.0, 720.0, h) * (1.0 - smoothstep(985.0, 1050.0, h)) if light else 0.0
	beds.evening.want = 0.5 * (1.0 - inside) if w.phase == "eve" else smoothstep(985.0, 1050.0, h) if light else ((0.12 + 0.88 * (1.0 - smoothstep(0.0, 40.0, t))) * (0.0 if zone == "avenue" else 1.0) * (1.0 - smoothstep(0.05, 0.3, r)) if night and w.day > 1 else 0.0)
	beds.room.want = inside * quiet * _tone
	for id: String in PLACES:
		beds[id].want = _own.get(id, 0.0) * quiet
	beds.canteen.want *= 1.0 if w.mains else 0.0
	beds.palms.want *= 0.45 if w.phase == "day" else (0.35 + 0.65 * beds.wind.want)
	beds.pond.want *= 1.0 - 0.7 * smoothstep(0.1, 0.5, r)
	var deep := (smoothstep(20.0, 45.0, t) if w.day <= 1 else smoothstep(12.0, 40.0, t)) if night else 0.0
	beds.drone.want = deep * (CALM_DRONE + 0.35 * danger - 0.25 * inside)
	beds.tension.want = pow(danger, 1.3) * (1.0 if night else 0.75) * (quiet if night else 1.0)
	beds.title.want = 1.0 if title else 0.0
	for id: String in beds:
		beds[id].step(dt, 0.22 if quick and id != "title" else INF)


func _measure(w: World) -> void:
	## The slower questions, a few times a second.
	var c := w.campus
	var p := AudioEar.at
	var o := AudioEar.openness(w, p)
	if o < 1.0:                # an open door lets the weather in
		for d: Door in w.doors.values():
			var far := d._mid.distance_to(p)
			if far < 170.0 and not d.blocks():
				o = minf(0.75, o + 0.35 * (1.0 - far / 170.0))
	_open = o
	zone = c.zone_id(p)
	var known: Array = ZONES.get(zone, ["class" if c.indoor(p) else "none", {}, 1.0 if c.indoor(p) else 0.0])
	room = known[0]
	_own = known[1]
	_tone = known[2] if c.indoor(p) else 1.0
	_city = CITY.get(zone, 0.0 if c.indoor(p) else 0.25)
	_people(w, p)
	var worst := 0.0
	close.clear()
	_coming = 0
	_coming_at = Vector2.ZERO
	for s in w.sick:
		if s.delay > 0.0:
			continue
		if s.group == "wave" and s.vel.length_squared() > 16.0:
			_coming += 1
			_coming_at += s.pos
		var far := s.pos.distance_to(p)
		if far > 260.0:
			if c.region_of(s.pos) == AudioEar.region or AudioEar.seems(w, s.pos).distance_to(p) > 210.0:
				continue
			close.append(s)            # somebody walks about overhead; that is no threat yet
			continue
		if far < 225.0:
			close.append(s)
		if s.group == "street" or s.tag != "":
			continue
		var v := 0.0
		if s.mode in ["chase", "windup", "lunge", "recover", "stagger"]:
			v = 1.0 if s.tgt == "player" else 0.55
		elif s.mode in ["alert", "seek", "search", "bang"]:
			v = 0.38
		elif s.notice > 0.2:
			v = 0.5 * s.notice
		worst = maxf(worst, v * smoothstep(260.0, 60.0, far))
	_threat = worst if w.player.hp > 0 else 0.0
	if _coming > 0:
		_coming_at /= _coming


func _people(w: World, p: Vector2) -> void:
	var n := 0.0
	var m := 0.0
	var thick := 0.0
	var rush := 0.0
	runners.clear()
	strollers.clear()
	var all: Array[Passer] = []
	for q in w.crowd:
		if q.gone:
			continue
		var far := q.pos.distance_to(p)
		if far > 900.0 or q.mode in ["hide", "hit", "down"]:
			continue
		if q.mode == "flee" or q.mode == "trip":
			rush += 1.0 - far / 900.0
		elif q.mode != "gape" and q.role == "":
			thick += maxf(0.0, 1.0 - far / 520.0)
			if far < 230.0 and strollers.size() < 60:
				strollers.append(q)
		if q.mode == "flee" or q.mode == "gape":
			m += maxf(0.0, 1.0 - far / 480.0)
			if q.mode == "flee":
				if far < 480.0:
					all.append(q)
				if far < 190.0 and runners.size() < 12:
					runners.append(q)
		if q.role == "":
			n += maxf(0.0, 1.0 - far / 330.0)
	_crowd = minf(1.0, sqrt(n / 5.0)) if n > 0.0 else 0.0
	_flight = minf(1.0, sqrt(m / 6.0)) if m > 0.0 else 0.0
	_thick = minf(1.0, sqrt(thick / 42.0))
	_rush = minf(1.0, sqrt(rush / 28.0))
	_jam = 0
	if all.size() < 4:
		return
	for d: Door in w.doors.values():
		if d._mid.distance_to(p) > 420.0:
			continue
		var k := 0
		for q in all:
			k += 1 if q.pos.distance_squared_to(d._mid) < 52.0 * 52.0 else 0
		if k > _jam:
			_jam = k
			_jam_at = d._mid


func _alarm(w: World, dt: float) -> void:
	## What rings, hums and pushes at a place for as long as the world says so.
	if w.is_set("bell"):
		ring(w.anchor("bell"))
	elif bell.id != "":
		bell.stop(0.7)
	bell.step(w, dt)
	if w.phase == "day" and _worry < 0.5 and not w.is_set("closing") and _band.is_finite():
		if parade.id == "" and not parade.p.playing and AudioBed.turn:
			AudioBed.turn = false
			parade.start("parade", _band, BAND_REACH, 0.0, _bank.rng.randf() * 30.0, 2.5)
	elif parade.id != "":      # they put their instruments down one after the other
		parade.stop(2.5 if w.phase == "day" else 0.5)
	tune = 1.0 if w.speaker().playing else maxf(0.0, tune - dt)
	parade.level = 0.0 if tune > 0.0 else 1.0
	parade.step(w, dt)
	if w.is_set("lit_ee2"):
		if lab.id == "":
			lab.start("lab", w.anchor("zhe"), LAB_REACH, 0.0, _bank.rng.randf() * 15.0, 0.6)
	elif lab.id != "":
		lab.stop(0.10)
	lab.step(w, dt)
	if _jam >= 4:
		jam.level = clampf(_jam / 8.0, 0.4, 1.0)
		if jam.id == "" and not jam.p.playing:
			jam.start("door_crowd", _jam_at, 24.0, 0.0, _bank.rng.randf() * 12.0, 0.5)
		elif jam.id != "" and jam.at.distance_to(_jam_at) > 60.0:
			jam.stop(0.5)
	elif jam.id != "":
		jam.stop(1.2)
	jam.step(w, dt)
	if _coming > 0:
		# many feet as long as they are many and far; close by each of them has feet of its own
		horde.level = clampf(0.25 + 0.75 * _coming / 7.0, 0.0, 1.0) * (0.45 + 0.55 * smoothstep(90.0, 300.0, _coming_at.distance_to(AudioEar.at)))
		if horde.id == "" and not horde.p.playing:
			horde.start("horde", _coming_at, HORDE_REACH, 1.0, _bank.rng.randf() * 16.0, 3.0)
		elif horde.id != "":
			horde.at = _coming_at
	elif horde.id != "":
		horde.stop(2.5)
	horde.step(w, dt)


func _outside() -> void:
	## The same weather, heard through whatever is between it and the ear.
	var hz := 700.0 * pow(30.0, pow(sky, 0.8))
	AudioBuses.outdoor.cutoff_hz = minf(minf(hz, AudioBuses.OPEN), lerpf(AudioBuses.OPEN, 1100.0, sqrt(push)))


func _mains(w: World, dt: float) -> void:
	## Fluorescent tubes. Before the end they stutter, then they are gone.
	var on := 0.0
	var pitch := 1.0
	if w.mains:
		on = smoothstep(0.35, 0.95, 1.0 - sky)
	elif w.is_set("base_lamp") and zone == "base":
		on = 0.4
	if w.phase == "siren" and w.phase_t > Outbreak.FLICKER:
		_flick -= dt
		if _flick <= 0.0:
			_flick = _bank.rng.randf_range(0.04, 0.22)
			_flick_on = 0.0 if _flick_on > 0.0 else _bank.rng.randf_range(0.8, 1.6)
			if _flick_on > 0.0:
				_voices.play("lamp_off", -9.0, _bank.rng.randf_range(1.1, 1.5))
		on = maxf(on, 0.35) * _flick_on
		pitch = 1.0 - 0.05 * (w.phase_t - Outbreak.FLICKER)
	_hum = on
	_voices.hold("tubes", "lights", on, 0.0, 1.0, 0, pitch)


func _morning(w: World, dt: float) -> void:
	if w.phase == "dawn" and not w.is_set("rolled") and _last == "":
		var want := "dawn" if _cen_home(w) else "metronome"
		var notes := _cue != null and _cue.playing and _cue.get_playback_position() < 7.5       # let those of the new day fade
		if guitar.id != want and w.phase_t > 3.4 and not notes:
			if guitar.p.playing:
				guitar.cut()
			guitar.start(want, w.anchor("seat_cen") + Vector2(0, -8), 17.0, 0.0 if want == "dawn" else 3.0)
	elif w.phase != "dawn" and _last != "":
		_last = ""             # the next morning she plays again
	if _late > 0.0:
		_late -= dt
		if _late <= 0.0 and w.phase == "dawn":
			guitar.start("last_bar", w.anchor("seat_cen") + Vector2(0, -8), 17.0)
	if _bar_at > 0.0:
		_bar_at -= dt
		if _bar_at <= 0.0:
			if _last == "end":
				guitar.start("last_bar", guitar.at, 17.0)
			else:
				guitar.stop(0.05)
	guitar.step(w, dt)
