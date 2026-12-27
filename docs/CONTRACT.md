# RollCall build contract

Working title 《明天還要點名》. Single-player, offline, top-down oblique pixel-art survival action with light base play,
set at a fictional Taiwanese university during a festival, a blackout with infected, and the next morning's roll call.
Engine: Godot 4.8 stable, GDScript, `gl_compatibility`. Full design brief: `CLAUDE-CODE.md` (read lines 7-72 and 106-123 before starting).

## 1. Rules for everyone

- Work only inside `D:\AI-Workspace\worktrees\RollCall`. Edit **only the files you own** (section 2). If you need a change elsewhere,
  say so in your report; do not make it. Never touch `CLAUDE-CODE.md`, `CODEX-REVIEW.md`, `START-HERE.md`.
- Scratch, previews and logs go to `D:\AI-Workspace\scratch\RollCall\<your name>\`. Screenshots worth keeping go to
  `D:\AI-Workspace\screenshots\RollCall\<your name>\`. Nothing goes on C:. Never scan `D:\` recursively.
- No network, no downloads, no installs, no git commands, no other AI models, no further agents. All art, music and text must be original,
  made by our own scripts. No existing songs, no assets from other games.
- Player-facing text is Traditional Chinese (Taiwan) and lives in `game/src/core/lines.gd` (lead owns it; propose additions in your report.
  UI-only words may live in `game/src/ui/words.gd`). Code, comments, file names are English. Comments explain why, sparingly.
- Report honestly: what ran, what you saw, what you could not check. Nobody here can hear audio: say "not checked by ear".
- The machine has little free memory. Use the runner below (it queues, four engines at most). Keep each run under about a minute; split long checks into parts that can run side by side.
- Sound is never played out loud: always `--headless` or `--audio-driver Dummy`. The user may have the shipped game open: never stop a process you did not start.

### Running the game

```
python tools/dev/sbx.py <your name>                              # copy + import, prints script errors
python tools/dev/sbx.py <your name> -- --headless -s res://tests/<your name>_x.gd
python tools/dev/sbx.py <your name> -- --resolution 1280x720 --audio-driver Dummy -s res://tests/<your name>_shot.gd ++ out.png
```

It mirrors `game/` into a private folder and runs there, off screen, so edit the originals and rerun. `-s` scripts extend `SceneTree`;
autoloads are available. To save a picture: wait a few frames, `root.get_texture().get_image().save_png(path)`, then look at it with Read.
Python art tools: `tools/art/px.py` (palette ramps, `Img` drawing helpers, Cubic 11 text), run with plain `python`.

## 2. Ownership

| Owner | Files |
|---|---|
| lead | `game/src/main.gd`, `game/src/sim/*`, `game/src/core/art.gd`, `game/src/core/lines.gd`, `game/project.godot`, `game/tests/sim_*`, `tools/dev/*`, existing `tools/art/*.py`, `docs/*`, `STATUS.md` |
| view | `game/src/view/*`, `game/shaders/*`, `game/tests/view_*` |
| ui | `game/src/ui/*`, `game/tests/ui_*` |
| audio | `tools/audio/*`, `game/assets/audio/*`, `game/data/audio.json`, `game/src/audio/*`, `game/tests/audio_*` |
| art | `tools/art/extras*.py`, `tools/art/portraits*.py`, `game/assets/art/extra*`, `game/assets/art/portraits*`, `game/assets/art/icon*`, `game/data/extras.json`, `game/data/portraits.json` |
| core | `game/src/core/settings.gd`, `game/src/core/saves.gd`, `game/src/core/pilot.gd`, `game/tests/core_*` |

## 3. How a frame works

`main.gd` (lead) owns the loop. The simulation is the only source of truth; view, HUD and audio read it and never write to it.

```gdscript
pilot.read(orders, view, dt)                    # keyboard/mouse -> Orders; presses are latched until a tick uses them
if playing and not hud.blocks_game():
	while acc >= Tune.DT: world.tick(orders); orders.clear_edges(); acc -= Tune.DT
var ev := world.events.duplicate(); world.events.clear()
view.consume(ev, world);      hud.consume(ev, world, view);  audio.consume(ev, world)
view.frame(world, acc / Tune.DT, dt);  hud.frame(world, view, dt);  audio.frame(world, view, dt)
```

`main.gd` runs up to 6 times faster while `hurry` is held and `Story.calm(world)` says nothing can happen; `hud.hurried` is set meanwhile. `main.recent` keeps the last frame's events for tests.

The simulation runs at 60 Hz, the display at up to 144 Hz: draw at `lerp(x._prev, x.pos, alpha)`.

### Interfaces to implement (exact names)

```gdscript
class_name StageView extends Node          # view: the world picture, camera, lights, particles
func bind(w: World) -> void                # new or loaded world: rebuild everything, snap the camera
func consume(events: Array[Dictionary], w: World) -> void
func frame(w: World, alpha: float, dt: float) -> void
func to_screen(p: Vector2) -> Vector2      # world px -> window px
func to_world(p: Vector2) -> Vector2
func zoom() -> int                         # integer pixel scale in use (2 at 720p, 3 at 1080p)
var camera_lock := Vector2.INF             # finite = hold the camera centred there (for matching screenshots)
var dev_overlay := false                   # F3: heard sounds, goals and paths of infected

class_name Hud extends CanvasLayer         # ui: everything drawn over the world during play
signal pick(choice: String)                # goes into Orders.choose, e.g. "duty:finish", "plan:supplies", "horn:yard"
signal ask(what: String)                   # "retry_crisis", "restart_same", "restart_new", "title", "stay"
func bind(w: World) -> void
func consume(events: Array[Dictionary], w: World, view: StageView) -> void
func frame(w: World, view: StageView, dt: float) -> void
func blocks_game() -> bool                 # a panel or the roll book is open, so time stands still
func toggle_book() -> void
func back() -> bool                        # Esc: close the top panel; false when nothing was open

class_name Menu extends CanvasLayer        # ui: title, pause, settings, load, "you went down"
signal new_game(seed_number: int)          # 0 = pick a random one
signal load_game(slot: String)
signal resume
signal to_title
signal quit
func open_title() -> void
func open_pause() -> void
func open_down(w: World) -> void
func close() -> void
func is_open() -> bool

class_name AudioDirector extends Node      # audio
func bind(w: World) -> void
func consume(events: Array[Dictionary], w: World) -> void
func frame(w: World, view: StageView, dt: float) -> void
func menu(open: bool) -> void              # title or pause: duck or change the mix

class_name Pilot extends RefCounted        # core
func read(o: Orders, view: StageView, dt: float) -> void
func reset() -> void                       # forget held keys (after focus loss, panels, loading)

class_name Saves extends RefCounted        # core, all static
static var dir := "user://saves"
static func write(slot: String, w: World) -> String            # "" or a reason
static func read(slot: String) -> Dictionary                   # {ok, world, why, from_backup, info}
static func list() -> Array[Dictionary]                        # {slot, ok, why, saved_at, phase, clock, seed, home}
static func write_later(slot: String, w: World) -> void        # state is taken now, the disk work runs on a thread
static func finished() -> Array[Dictionary]                    # {slot, why} of background saves that ended since the last call
static func settle() -> void                                   # wait for all of them (quitting, loading)
static func new_run() -> void                                  # crisis/dawn/quick move aside to last_*
```

Autoload `Settings` (core): `num(key) -> float`, `on(key) -> bool`, `put(key, value)`, `signal changed`, `label(action) -> String`
(short name of the current binding, e.g. `E`, `左鍵`, `空白鍵`), `rebind(action, event) -> String` (name of an action it took the key from, or ""),
`reset_keys()`. Keys: `toggle_grab toggle_run toggle_sneak shake flash captions sound_icons fullscreen vol_master vol_music vol_sfx vol_ambient vol_voice`.
Actions: `move_up move_down move_left move_right run sneak use strike shove throw heal bag call remote volume_up volume_down rotate next_target drop book hurry pause dev_overlay quick_save`.
Defaults: WASD, Shift, Ctrl, E, LMB (strike: swings the weapon, shoves with bare hands), V (always shove), RMB, H, B, Q, Space, wheel, R, F, G, Tab, T, Esc, F3, F5.
`toggle_grab` is on as shipped: a tap on E takes hold of the speaker, cart or a table and another tap lets go.

Autoload `Art` (lead): `Art.props` = `data/props.json`, `Art.anims` = `data/anims.json`, plus `Art.extras`, `Art.portraits` when those files exist.

## 4. The world as data

Units are pixels of the 1408x800 campus painting, 16 px = 1 tile, y grows downward, an object's position is where it touches the ground.
`Campus.shared()`: `cells`, `roof` (1 = sheltered), `anchors` (name -> Vector2), `ground(p)` -> floor letter
(t terrazzo, y courtyard tile, c/b concrete, r track, g grass, w stage wood, k classroom, n clinic, p co-op, e storeroom, s street, d doorway),
`indoor(p)`, `zone_id(p)`, `zone_name(id)`, `data` (raw `map.json`: props, awnings, zones, ...). Read `tools/art/mapdef.py` for the layout and
`tools/art/mappaint.py` (`mock()`) for how the pieces stack.

`World`: `phase` (`day` 16:06, `siren`, `night` = blackout from 18:00, `dawn` 06:40), `phase_t` seconds in it, `clock` minutes, `rain` 0..1, `mains` (power on),
`flags` (Dictionary), `log_book`, `player`, `mates {cen, you, man, yang}`, `sick[]`, `crowd[]`, `things{}`, `doors{}`, `speaker()`, `cart()`,
`battery_at(place)`, `held(kind)`, `sees(a, b, crouched)` (sight line; glass is clear), `is_set(flag)`, `home_mates()`.

Common body fields: `pos _prev vel face mode t walked`. `walked` = distance covered, use it to step walk cycles (about 5 px per frame walking, 7 running).
- `player` (Player): `hp`/3, `stamina`, `stamina_max` (falls when tired; hot food restores it), `sneak running iframe shove_t swing_t throw_t hurt_t`, `bag` (ids of what is carried, newest last; `Items.used(w)` of `Items.slots(w)` slots),
  `gear {weapon, body, back}` (ids or ""), `food`, `xp level points skill{body, arm, hand, calm}` (these mean something only once `Items.open(w)`),
  `grab` (thing id being pushed), `brace` (door held shut), `busy busy_t busy_need` (timed action), `_shove_dir`.
- `mates[id]` (Mate): modes `stay care work scene follow lean wait home seat flee hide ride push down dead`; `hp`/3, `bleed` (seconds left while `down`), `known_dead` (the player has seen it; before that they are only missing), `lame`, `ankle` 0..1, `pack` 0..1, `crouch`, `last_place` (zone id), `last_clock`, `last_note`.
  `door` = walks to a base door, opens it for whoever is coming, shuts it again. `ride` = sitting on the cart (draw on it). `hide` = crouched out of the infected's reach. `flags.roll_who` = id answering the roll right now (raise a hand).
- `sick[]` (Sick): `n`, `look` 0-5 (sheet `sick_c<look>.png`), `delay` > 0 = not in the scene yet, modes `enter idle drift shelter alert seek gather search chase windup lunge recover stagger bang` (`shelter` = walking under a roof out of the rain or, at dawn, the sun),
  `goal heat mem ear seen notice` (0..1 suspicion) for overlays. The view must hide infected the player cannot make out (fade, not pop): ask `w.shows(s)`, which also covers shadows on the glass while the base lamp is on.
  `hp` out of `Tune.SICK_HP`. A dead one moves from `sick[]` to `fallen[]` and stays where it fell. `group` `service field lane corridor courtyard street` = where it comes in after the gate breaks.
- `crowd[]` (Passer, afternoon only): `look` 0-5 (`crowd_c<look>.png`), `mode` `idle stand leave`, `gone`.
- `things{}` (Thing): `kind` `speaker cart table battery can kit crate`, weapons `mop bat spike spear`, worn `sleeve pad pack`, `bandage ring bread`, materials `cloth tape wood scrap` (`n` = how many in the pile), `hp` = wear left, `at` ("" on the ground, else carried or installed: not drawn on the ground),
  cart: `head` (radians, sprites `cart0..15`, 0 = right), `rider`, `cargo`; table: `v` 0 wide / 1 deep; can in flight: `_fly_t >= 0`, `_fly_from`, `_fly_to`, `_fly_len`;
  speaker: `socket` (`socket_a`, `socket_b`, ""), `playing`, `song` (playhead s), `vol` 0-2; battery: `charge` (30 = full).
- `doors{}` (Door): `slide` 0 shut..1 open, `open latched broken hp`, `_hp_max _rect _axis` (h = in a horizontal wall) `_kind` (slide metal shutter gate) `_shake` 0..1, `plank` > 0 = boarded up: `Reach.barred(w, d)` is true, `Gear.swing` refuses to open it and people do not plan a way through. Taken down from inside with `pry`.
- `Reach.list` is sorted: the first entry is what E does. The order that matters: somebody on the ground, then 小滿 beside the empty cart (`board`), then the cart itself. `game/tests/sim_rules.gd` holds these rules.
- `Items` holds weapons, armour, recipes, skills and search spots. Search spots appear in `Reach.list` as `s_<id>`, only from where somebody could stand and see them (`Items.in_front`). Hunger, experience and making open through `Items.settle(w)`, once both classroom doors are shut on the first night.
- Useful flags: `place` ("a" stage / "b" courtyard), `tested`, `slots_used`, `did_clear did_cen did_power`, `closing`, `clinic_lamp base_lamp cooking cook_t meal_ready meal_done`,
  `rolling rolled roll_who ate breakfast_from has_key plan home_ids horn horn_t goal_done ending down_place down_clock`,
  `resting` = the player has lain down on the mat and main.gd runs up to 12 ticks per frame until dawn, danger, or a key press. Draw them lying or sitting.
- `Reach.list(w)` = everything usable now, `Act.focus_info(w)` = the chosen one: `{id, pos, tap, text, hold, text2, arg}`; `text`/`text2` are keys for `Lines.act(key, arg)`.
- Reach ids worth knowing: `self` (hold a kit while hurt: `heal`), `bed` (a **long** press, `text2` `sleep` or `sleep_away` with the number of people still outside; when it is not possible, a tap with `sleep_no` and the reason as arg).
- `Saves.list()[i].home` is an **Array of companion ids**, not a count.
- `Story.goal(w)` = key into `Lines.GOAL`; `Story.slots_left(w)`; `Story.can_sleep(w)` = "" or key into `Lines.WHY`.
- `Tune` holds all numbers. `Tune.SONG` = the four song sections (0-4 intro, 4-13 verse, 13-26 chorus, 26-30 outro).

## 5. Events

`world.events` entries are dictionaries: `e` (kind), `pos` (world px), plus:

| e | extra | meaning |
|---|---|---|
| `noise` | loud (tiles), kind, src | a sound that infected can hear was made: step run cart roll table shove put voice can door bang scratch crash bump song horn knock cook growl (an infected spotted someone and the ones around it look up) |
| `heard` | kind, level, loud, src | the same sound reaching the player through walls and rain; `level/loud` = how much is left |
| `say` | who, key, radio | spoken line, `Lines.say(key)`; radio = over the headset |
| `announce` | key | campus PA line |
| `step` | who, g, run, sneak | one footfall on floor g |
| `shove` `shove_hit` `shove_miss` | dir, n | wind-up of the push / connected with n / nothing there |
| `thud` | | an infected was pushed into something solid |
| `throw` `can_land` `empty_hand` | to / g | |
| `hurt` `down` | hp, dir | player hit / out |
| `grab` `release` | kind, wedge | started / stopped moving speaker, cart, table (wedge = door now blocked by the table) |
| `plug` `wedge` `turn` `no_room` | socket / door | |
| `wheel` `scrape` `bump` | kind, g, run | rolling speaker or cart / table legs / cart hit something |
| `song_start` `song_stop` `song_end` `song_no` | at, why | why: remote dead battery blackout no_socket no_battery |
| `section` `volume` | sec / vol | |
| `battery_in` `lamp_on` `lamp_off` `lamp_out` `cook` `meal_ready` `ate` | where,left / hot | |
| `door` `door_shut` `door_blocked` `locked` `knock` `unlatch` `unlock` | id, open, quiet, kind | |
| `bang` `door_crack` `door_broken` `table_moved` | id, angry, hp 0..1, kind / left | infected hitting a door or table |
| `work` `work_stop` `take` `put` `load` `full` `nothing` `pick_next` `brace` | kind | |
| `call` `obey` | home, n / who, what | |
| `arrive` `turned` `spotted` `windup` `lunge` | n, to, who | infected walked in / heard something and turns / noticed someone / attack |
| `mate_hurt` `hidden` `arrived` `on_cart` `off_cart` `stumble` | who | |
| `mate_shove` | who, dir | a companion pushed one away (use their shove animation, sound at `pos`) |
| `tired` | n | dawn only: this one gives up the chase and turns back to the shade |
| `rest` `rest_stop` | why | lying down until dawn / got up: `self` `door` `danger` |
| `saved` | slot, why | sent by main after `save` or the quick save key; why "" = it worked, else a `Saves.write` reason |
| `slot_used` `gate_first` `siren` `flicker` `blackout` `rain_up` `storm` `dawn` | task, left | story beats; `flicker` comes 2.4 s before `blackout` |
| `roll_start` `roll_name` `roll_end` `plan_set` `horn` `bandaged` `supplies` `sleep_no` | who, here / n / what / place / why | |
| `panel` | name: duty clue breakfast plan intercom recap; who, delay | open this panel |
| `save` | slot | main writes a save now |
| `loaded` | slot, why | sent by main after loading; why "" = it worked |
| `swing` `swing_miss` | dir, kind | a weapon starts its swing / met nothing |
| `swing_hit` | dir, kind, n, weak | it connected; weak = out of breath |
| `sick_hit` `sick_down` | n, dir, left 0..1 / n | one was wounded / fell for good |
| `wear` `unwear` `gear_broken` | kind, slot | |
| `mate_down` `mate_up` `mate_silent` `mate_dead` | who | fell / was helped up / stopped answering out of sight / the player has seen the body |
| `found` `rummage` | id, items / | a cupboard was searched / hands going through it |
| `made` `make_no` `heal_no` | id / why | |
| `settled` | | hunger, searching and making begin |
| `hungry` `munch` | empty / | |
| `xp` `level` `learned` | n, why / level, points / id, n | |
| `ring` `ring_out` | | the alarm can goes off / runs down |
| `plank_broken` `pried` | id | boards on a door gave way / were taken down |
| `visitor_left` | | one of the afternoon crowd has gone home |

## 6. Look

- World picture: 640x360 world pixels, integer scaled (2x at 1280x720, 3x at 1920x1080), nearest filtering, no sub-pixel shimmer.
  On other window sizes show more world rather than black bars or fractional scaling. Text and UI are laid out separately at output resolution.
- Palette and style: see `tools/art/px.py` `RAMPS` and `D:\AI-Workspace\scratch\RollCall\review\*.png` (cast, sick, props, hero_day). Dark outlines, warm paper whites, no pure black or white.
- Fonts: `res://assets/fonts/Cubic11.ttf` is a pixel font, crisp only at multiples of 12 px (24 at 720p, 36 at 1080p, 12-px steps between).
  `res://assets/fonts/Iansui-Regular.ttf` is for handwriting (notes, roll book).
- Sprite sheets: `Art.anims`: frame 32x42, feet at y=38 of the frame, x centre 16, 8 columns; row = `anim.row + dir` with dir 0 down, 1 up, 2 right; left = right mirrored.
  Sheets: `char_player char_cen char_you char_man`, `sick_c0..5`, `crowd_c0..5`.
  Props: `Art.props[name] = [x, y, w, h, pivot_x, pivot_y]` in `props.png`; draw so the pivot lands on the object's `pos`.
- Three pictures define success, all from the same camera position: afternoon under pale yellow awnings; blackout with rain on the red track,
  only the speaker's level meter climbing and infected casting shadows against the evacuation arrows; dawn with steam from a breakfast bag beside an empty chair.

## 7. Version 0.3: the big campus

Scope and the order of play: `docs/M1.md`. The user's wishes behind it: a very large campus with many buildings and storeys; scenes that cut away to
what happens to other people; an outbreak without a siren that starts with somebody letting an infected in at the gate; talk in a box with
portraits that waits for Enter; lockers to be picked; armour that has to be made; seeing from indoors what goes on outside.
Complaints about comparable games that we must not repeat: stiff controls, a clumsy bag and storage, repetitive errands, getting stuck, vague directions.

### 7.1 Ownership for this version (one writer per file)

| Owner | Files |
|---|---|
| lead | `game/src/main.gd`, `game/src/sim/*`, `game/src/core/*`, `game/project.godot`, `game/tests/sim_*`, `game/tests/play_*`, `tools/dev/*`, `docs/*`, `STATUS.md`, `tools/art/campusdef.py` |
| campus | `tools/art/campuspaint.py`, `tools/art/campusdress.py` (new), `tools/art/mappaint.py` (only so that it can be imported), outputs `game/assets/art/ground.png sun_day.png sun_dawn.png wet.png`, `game/data/map.json` |
| props | `tools/art/place.py` (new), outputs `game/assets/art/place.png`, `game/data/place.json` |
| people | `tools/art/chars.py`, `tools/art/heads.py`, `tools/art/portraits*.py`, outputs `char_*.png sick_*.png crowd_*.png portraits.png`, `anims.json portraits.json` |
| ui | `game/src/ui/*`, `game/tests/ui_*` |
| view | `game/src/view/*`, `game/shaders/*`, `game/tests/view_*` |
| audio | `tools/audio/*`, `game/assets/audio/*`, `game/data/audio.json`, `game/src/audio/*`, `game/tests/audio_*` |

### 7.2 The map

The world is 212x176 tiles (3392x2816 px). `tools/art/campusdef.py` is the single source: the old quad of `mapdef.py` sits unchanged in the north-west corner
(all old coordinates stay valid), new buildings and open ground lie east and south of it, and rows from 131 down hold the **upper storeys**.
Nothing may assume 1408x800 any more: use `Vector2(campus.w, campus.h) * 16`.

`Campus` (see `game/src/sim/campus.gd`):
- `regions[i]` = `{id, name, building, level, x, y, w, h (tiles), over}`; region 0 is the open ground including every ground floor, the rest are upper storeys.
  `region_of(p) -> int`, `region_rect(i) -> Rect2` px, `under(p)` = the place on the open ground below a point on an upper floor.
  The picture must never show anything outside the region it is looking at: other storeys lie right next to it on the grid.
- `stairs[]` `{id, a, b, a_out, b_out}` px. `a` is the lower landing, `b` the upper one. Walking up into a landing takes a person to the `*_out` of the other end.
- `looks[]` `{id, pos, at, name}`: windows upstairs where one can stand and watch the ground at `at`.
- `data.buildings[]` `{id, name, x, y, w, h, style}` tiles; `data.places[]` the names on the campus map; `data.lights[]` `{kind, x, y, hw, hh, r, core, color[3], power}` px;
  `data.signs[]` `{text, x, y, big}` px, lettering for wall faces; `data.spots{}` `{x, y, kind: cupboard|locker, lock 0..3, pool}` px; `data.roam`, `data.far_paths`, `data.far_stand`.
- New floor letters: `a` asphalt, `i` brick paving, `q` water, `h` court wood, `j` rubber, `o` carpet, `u` wet-room tile, `l` library carpet, `f` lab floor (old ones as in 4).
- New doors keep the kinds that exist (`slide`, `metal`, `gate`), sizes 2 and 3 for axis h, 3 for axis v. Latch `lock` = pick it (or force it), `chain` = never opens.
- `zone_id(p)` answers `campus` where no zone covers the spot.

### 7.3 What the world says about time, scenes and looking away

- `w.day` 1..3+. Phases: `day` = the festival of day 1; `siren` = the outbreak (kept name, there is no siren at its start); `night`; `dawn` = from the roll call until dusk
  on day 2 and later. During `dawn` `w.clock` runs from 400 (06:40) to 1080 (18:00), so light and ambience must follow the clock, not the phase alone.
- `w.eye() -> Vector2`: finite when the picture belongs somewhere else than on the player. `w.flags.cut` exists during a scene: `{id, t, cam: [x, y], skip}`.
  `w.flags.look` = id of a window being looked out of. During a scene the player gets no orders and people elsewhere are really there: draw them as usual.
- Passer (crowd): `mode` `idle stand leave` as before, new `flee` (running for their life), `gape` (stopped, looking at the people who run), `hit` (caught, 0.5 s), `down` (on the ground),
  `act` (a scene moves them; `anim` names the animation: `idle walk run sit work knock cower peek`). `look` picks the sheet, `role` is set for people with a name (`guard`, `girl`, `zhe`, `stu_a`, `stu_b`, `stu_c`).
- Sick: new modes `rise` (1.6 s, a bitten person getting up), `feed` (crouched over somebody), `knock` (beating a door slowly, like a person would).
- `flags.lock` during lock picking: `{id, pins, set, at, speed, gap, width, left}`; angles are 0..1 turns of the dial, `gap` the middle and `width` the whole width of the notch, `left` = picks in the bag.
- `Items.SPOTS` stays for the old quad; `Items.spots(w)` lists all of them, `Items.spot_at(id)` works for both, `Items.lock_of(w, id)` = pins still to pick, 0 = open.
- `things` with `at == "stash"` lie in the box at anchor `stash` in the base classroom (`Items.stashed(w) -> {kind: n}`); making things at home uses them without carrying them.
- New item kinds: `pick` (lock pick), `plate` (hard plastic off sports gear, only for armour). Armour `sleeve` and `pad` can only be made, never found.

### 7.4 New events

| e | extra | meaning |
|---|---|---|
| `dialog` | id, args | a conversation starts: `Talks.lines(id)` / `Talks.choices(id)` (`core/talks.gd`). The interface opens the box, the world waits, a choice comes back through `pick` |
| `mutter` | who (body id), key, tone | words over somebody's head, `Lines.mutter(key)`; tone `mutter` `wail` `scream` |
| `cut_start` `cut_end` | id | a scene somewhere else begins / is over: bars at the top and bottom, no prompts, no HUD |
| `cut_move` | id, how | the camera of the scene goes elsewhere: how `cut` = at once through dark, `pan` = glide |
| `caption` | key | place and time at the start of a scene, `Lines.caption(key)` |
| `stairs` | who, from, up | somebody changed storeys (`who == "player"`: short dark, camera snaps) |
| `look_on` `look_off` | id | the player leans at a window and looks out |
| `odd` | n | the strange sound at the school gate, pos = where. Three times, closer together each time |
| `scream` | who, how | a person screams: how `short` `long` `cut` (stops in the middle) |
| `bitten` | who | somebody other than player and companions is caught |
| `turned_one` | n | that person gets up again as an infected (Sick n in mode `rise`) |
| `panic` | n | people start running, n = how many |
| `bell` | | somebody hits the fire bell; it rings until the blackout |
| `knocking` | id, kind | knocks on a door; kind `person` or `sick` (slower, wrong rhythm) |
| `phone` | | a phone rings where it should not |
| `drip` | | water in the showers |
| `lock_start` `lock_set` `lock_miss` `lock_open` `lock_stop` | id, n, left, broke | the picking of a lock |
| `stash` | n | things put into the box at home |
| `day_start` | day | the morning of a later day; follows `dawn` |
| `dusk` | | about 40 minutes of clock time before dark on day 2 and later |
| `nightfall` | day | the later nights begin; no blackout happens, the power is already gone |
| `wave` | n, of | a group is on its way to the classroom |
| `wave_over` | n | and has lost interest or is dead |

### 7.5 Look of the new places

Same light, palette and oblique projection as the old quad: two rows of wall face under one row of wall top, dark outlines, props drawn standing on their foot line.
Every building needs a character of its own at first glance (colour of tiles, floor, furniture). Buildings are seen from above without roofs, like the old quad;
rooms the player cannot see into are darkened by the view, not by the painter.

### 7.6 Names

`Items.spots(w) -> {id: {pos, kind, lock, pool}}`, `Items.spot_at(id)`, `Items.lock_of(w, id)`, `Items.stashed(w)`, `w.apart(a, b)` (walking distance hint that knows about stairs),
`w.passer(id)`, `w.person(id)` (player, companions and crowd). New input action `map` (M): `main.gd` calls `hud.toggle_map()`.
A scene can be hurried by holding `use` or Enter; `main.gd` does the hurrying, `hud.hurried` is true meanwhile.

**Sprites in `place.png` / `place.json`** (record `[x, y, w, h, pivot_x, pivot_y]` like props.json; sizes are the width x height one should roughly aim at, foot = the solid box used by the map):

| Group | Names (w x h) |
|---|---|
| lockers, storage | `locker` (48x44, a bank of three doors), `locker_open` (same, one door open), `stash_box` (30x20), `stash_box_open`, `shelf_metal` (36x44), `server_rack` (22x46), `server_rack_on` |
| teaching rooms | `school_desk` (20x22 desk with chair, seen from behind), `school_desk_fallen`, `teacher_desk` (40x26), `pc_desk` (44x34, two screens), `lecture_row` (64x24 long tiered bench), `podium` (24x30), `easel` (20x32), `bust` (16x26), `piano` (54x44), `music_stand` (12x26) |
| offices, lounge | `office_desk` (40x32), `sofa` (44x24), `armchair` (24x24), `coffee_table` (30x16), `plant_pot` (16x26), `plant_tall` (20x40), `reception` (64x30), `photocopier` (26x34), `trophy_case` (40x42) |
| canteen, kitchen | `canteen_table` (54x30 with stools), `canteen_table_fallen`, `canteen_counter` (64x32), `stove` (40x36), `kitchen_sink` (36x34), `tray_rack` (26x38) |
| library | `stack` (64x46 bookcase), `stack_end` (32x46), `stack_fallen` (64x34), `study_table` (56x30 with lamps), `book_cart` (24x28), `card_gate` (30x22) |
| laboratories | `lab_bench` (60x34 with instruments), `solder_bench` (48x34), `cable_reel` (22x20), `transformer` (34x40), `osc_cart` (24x34), `osc_cart_on` |
| sports centre | `treadmill` (24x36), `exercise_bike` (22x30), `bench_press` (36x26), `weight_rack` (44x34), `ball_rack` (40x30), `punch_bag` (16x46), `yoga_mats` (26x20), `hoop_l`, `hoop_r` (26x60 basketball stand), `net_post` (10x34), `gym_bench` (44x14), `scoreboard` (48x30, hangs on a wall), `shower_stall` (28x44 cubicle, curtain drawn), `shower_stall_open`, `basin_row` (44x30), `toilet_stall` (22x44), `toilet_stall_open` |
| outdoors | `royal_palm` (44x150 tall smooth trunk), `royal_palm_top` if the crown has to be drawn over people (see how `banyan` and `banyan_top` are split), `camphor` + `camphor_top` (80x90), `pine` + `pine_top` (40x80), `hedge_block` (32x24), `flower_bed` (40x16), `street_lamp` (14x64), `street_lamp_on`, `bike_row` (54x26), `bus` (110x64 campus shuttle, side view), `bus_stop` (54x50), `car_a`, `car_b` (58x36 side view), `car_v` (34x56 seen from behind), `bollard` (8x14), `info_map` (40x36), `stone_sign` (60x34, blank), `bell_pavilion` (60x74 old school bell under a roof), `rail_h` (32x18 pond railing), `lotus_a`, `lotus_b` (18x10), `picnic_table` (44x26), `booth_tent_a`, `booth_tent_b` (52x50 festival tents), `banner_a` (40x50), `goal_big` (54x34), `hurdle` (20x16), `floodlight` (22x110), `ticket_booth` (34x46) |
| roof terrace | `water_tank` (44x52), `ac_unit` (34x26), `vent` (16x20), `clothes_line` (52x34) |
| after the outbreak | `blood_a` `blood_b` `blood_c` (flat, 20-40 wide), `drag_mark` (flat, 60x14), `papers_a` `papers_b` (flat), `glass_bits` (flat), `bag_lost`, `shoe_lost`, `phone_lost` (8x6), `phone_lost_on`, `barricade_a` (54x34 desks and chairs piled), `barricade_b`, `trolley_fallen`, `cone`, `fire_box` (14x18 on a wall), `fire_box_on` |
| things | `item_pick`, `item_plate` (24x24 icons like `item_scrap`), `thing_pick`, `thing_plate` (small on the floor), `item_stash` |

**People** (sheets like the crowd ones): `crowd_guard.png`, `crowd_girl.png`, `crowd_zhe.png`, `crowd_stu_a.png`, `crowd_stu_b.png`, `crowd_stu_c.png`, and `sick_girl.png`
(the same girl afterwards). All crowd sheets gain `knock` (4 frames, 3 dirs), `cower` (2, 3 dirs), `peek` (2, 3 dirs), `fall` (4, 1 dir) and `down` (2, 1 dir);
all sick sheets gain `rise` (5, 1 dir, ends on its feet), `feed` (4, 1 dir) and `knock` (4, 3 dirs, slow and wrong).
Rows are appended after the existing ones so that old indexes stay.

**Portraits** (`<who>_calm|tense|glad`): `guard`, `girl`, `stu_a`, `stu_b`, `stu_c`, `zhe`, `voice` (nobody visible: a dark door with light under it).

**Who they are**: guard = 林伯, about 60, light blue guard shirt, dark trousers, cap. girl = festival visitor about 20, yellow cardigan, long hair, pale; after: torn sleeve.
zhe = 阿哲, graduate student, checked shirt, glasses, lab lanyard, tired. stu_a = girl with short hair and a club jacket (maroon), stu_b = tall boy in a white T-shirt and glasses, stu_c = girl with a
long braid and a grey hoodie. Names in `Lines.NAMES`.

### 7.7 Agreements added while 0.3 was put together

- **Time of the mixer.** Never call `AudioServer.get_time_since_last_mix()` or anything like it from a frame: it waits for the mixer. `AudioClock` asks on its own thread; use `AudioClock.since()`.
  At most one long Ogg stream may start (seek) in a frame, see `AudioBed.turn`.
- **Doors that were tried.** `w.flags["tried_<door>"]` is set when somebody finds a door locked; the map page reads it, so it is saved.
- **What the goal line says.** `Story.goal(w)` returns a key of `Lines.GOAL`. On later nights: `hold_later` before the last group, `wave` while one is here, `hold_done` when lying down ends the night.
- **Breakfast.** The event `panel` with `name: "breakfast"` carries `who`; `man_again`, `you_hurt` and `you_again` are the same person with other words, so take `who.get_slice("_", 0)` for the hand that wrote it.
- **Who somebody is.** Students of 102 are called by their look until `met_<id>` (or `met_stu` for `stu_a`) is set. New people need an entry in `Words.WHO` and a line in which they say their name.
- **Scenes elsewhere** only play when the doors are shut, nothing is after the player and the hands are empty; each leaves its result in the world even when it is cut short (`Cuts.stop`).

## 8. Version 0.3.1: what the play-test of 0.3.0 changed

- **Where they come from.** The infected of the evening start on the street outside the east gate (`Setup.town`), next to a bus that has crashed; props marked `late` in `campusdress.py` are hidden while `phase == "day"`. Nothing may start in a cell that is not joined to the campus: `sim_night:street` walks one from there to the classroom.
- **What the song reaches.** The chorus is 57 (was 44): from the stage it just gets to the canopy of the clinic. When it reaches none of the infected close by, the player says so once a day (`mutter`, key `song_far`). A group that is on its way to the classroom (`group == "wave"`) can be led away, but goes back to its door afterwards.
- **Nobody gets away by walking.** An infected that is near keeps up with whoever is slowly getting away, also while its arms go up, at most `Tune.SICK_CARRY`. Running still gets away.
- **Doors on the run.** `player._came` is the open door one has just come through; for `Tune.DOOR_BACK` seconds `Reach` offers it first whichever way one looks, as long as something is near or one is running. Pressed too early (running towards it, or standing in it) the verb is `shut_after`: `player._behind` pulls it shut once one is through. A door somebody else stands in still waits for them.
- **Dread** (`sim/dread.gd`) runs at night only, never during a scene, a rest or a chase, with dice of its own, so it cannot change the course of a game except through the noise of the phone. Its waiting parts are in `flags.dread_q` and are saved.
- **Tables** never stay inside a deep doorway: `Gear.wedge_spot` puts them in the room in front of it, and `Gear.show_tables` moves the ones of older saves there on loading.
- **Tasks page** (`ui/panel_tasks.gd`, action `tasks`, J) is `panel_plan.gd` with `carried = true`: read only, whatever the phase.
- **Resting** says `inside` when one of them is in the classroom, `danger` when one is at the door or after the player.

| e | extra | meaning |
|---|---|---|
| `far_scream` | sex | somebody, a long way off |
| `pa_breath` | | the loudspeakers of the school switch on by themselves; `mutter` `pa_ghost*` follows |
| `lamp_stutter` | id | a lamp of that room fails for a moment |
| `slap` | | a hand on a pane; `World.mark("hand", …)` leaves the print |
| `phone_ring` | | a phone lying about; it is heard by them too (`Tune.L_PHONE`) |
| `mutter` | tone `left`, through | what an infected still says; `through` = heard through a door |

## 9. Version 0.4: the day of the fair

What the player goes through: `docs/M2.md`, first half. The user's words behind it: the campus is empty, nobody lies there afterwards, one cannot tell who turned; it should be loud and
panicked; car alarms, fire, extinguishers one can use; infected that grow stronger from day to day; a crying baby that draws them all away; the ugly side of people.
Taste: frightening by what is left out. No open wounds, no children among the dead or the infected (`child` never gets caught, they are always carried off or hide), nothing is ever shown to happen to the baby.

### 9.1 Ownership for this version

As in 7.1, with these differences: **place** (one owner) writes `tools/art/place.py`, `tools/art/campuspaint.py`, `tools/art/campusdress.py` and their outputs (`place.png`, `place.json`, `ground.png`, `sun_day.png`,
`sun_dawn.png`, `wet.png`, `map.json`). `tools/art/campusdef.py` stays with the lead; the place owner may read it and ask for changes. Everybody else as before (people, ui, view, audio, lead).

### 9.2 New keys of map.json (place owner)

| Key | Entry | At least |
|---|---|---|
| `cars` | `{id, x, y, bw, bh, s}` every parked car as an object of its own (foot centre in px like a prop, `s` = sprite). They stay in `props` as well, so that they are solid and drawn; `id` = `car_0`… and the same `id` on the prop | 14: the two in the east street, a car park near the main gate or the south road, some along the avenue |
| `ext` | `{id, x, y}` px, where the red box hangs (`ext_box` on a wall face); the cell below it is open floor | 12, of these 3 in the old quad: corridor near the classroom, near the clinic, at the store |
| `burn` | `{id, x, y, w, h}` px, what can catch fire: stalls, tents, hedges next to them. `id` `stall_*`, `tent_*` | 10, of these all stalls of the courtyard |
| `fair_stand` | `[tx, ty, dir, kind]` where somebody stands: at a stall, in a queue, on the bleachers, round the stage, on benches; kind `any parent child elder vendor band alumni athlete press mascot` | 110, spread over courtyard, stage, avenue, field, main gate, fronts of the buildings; a `child` always within 2 tiles of a `parent` |
| `fair_paths` | `[[tx, ty], …]` closed loops to stroll along, reachable on foot | 8 |

None of it may block a way that is open now, narrow the corridor, or stand on one of the anchors; `python tools/art/campuscheck.py` stays without problems. The old quad may get more dressing for the afternoon only as things that lie flat or
are already solid (balloons, bunting, posters, signs), because the first night is balanced on its floor plan.

### 9.3 What the world says

- `Passer.look` 0..5 are the old sheets. New: 6 mother, 7 father, 8 grandmother, 9 grandfather, 10 boy, 11 girl (small), 12 stall keeper, 13 marching band, 14 track athlete, 15 mascot suit, 16 alumnus with sash, 17 photographer.
  Sheets `crowd_c6.png` … `crowd_c17.png`; `sick_c6.png` … `sick_c17.png` except 10 and 11. Role `suit` = the man with the pram (about 45, dark suit, name tag, sweating).
- `w.lying: Array[Passer]` people who will not get up: drawn with the last frame of `down`; `q.covered` = somebody has laid a sheet over them (`body_cover`). Some of them do get up later in the night: then a `Sick` in mode `rise` takes the place.
- `Passer.mode` new: `trip` (0.9 s, falls and gets up; anim `fall`), `hide` (crouches behind something, anim `cower`).
- `Sick.kind`: `""`, `runner`, `wailer`, `breaker`. Sheets `sick_runner.png`, `sick_wailer.png`, `sick_breaker.png`. New modes `wail` (2.2 s, stands with the head thrown back), `pant` (3 s, bent over, out of breath).
  `Sick.burn` seconds they are still on fire (0 = not), `Sick.blind` seconds they see nothing (white powder on them).
- `w.fires: Array` of `Fire` `{id, pos, size 0..1, t}`; `w.is_set("burnt_<id>")` = scorched for good. Rain makes them smaller.
- `w.flags.alarms: {car_id: seconds left}`, `w.flags.alarm_used: {car_id: n}`.
- Things: kind `ext` (extinguisher; `charge` 0..1; worn in the weapon slot), kind `pram` (id `pram`). `w.flags.ext_open: {box id: true}`.
- `player.spraying: bool`, `player.cradle: bool` (the baby is in the arms: animation `carry` with `baby_held` on top). `Orders.spray` = attack key held down.
- `w.flags.baby`: `{state, hush}`; state `wait` (nobody has heard it yet), `cry`, `held`, `home`, `gone`; `hush` 0..1 how calm it is.

### 9.4 New events

| e | extra | meaning |
|---|---|---|
| `crash` | | a car runs into the wall of the east street, pos = where |
| `car_alarm` | id, on | an alarm starts or stops; it lasts 20 s |
| `car_dead` | id | hit again, but its battery is flat |
| `trip` | who | somebody running falls over |
| `fire_start` `fire_spread` `fire_out` | id | also when put out by hand (`by: "ext"`) or by the rain (`by: "rain"`) |
| `sick_fire` | n | one of them has caught fire |
| `burn` | who | somebody was burnt (player or companion) |
| `ext_take` | id | an extinguisher comes out of its box |
| `spray_on` `spray_off` `spray_empty` | | the extinguisher; `sick_blind` n = one got it in the face |
| `wail` | n | the scream of a `wailer`, much louder than a person's |
| `sprint` | n | a `runner` sets off; `pant` n = is out of breath |
| `slam` | id, n | a `breaker` runs into a door |
| `baby_cry` | | every few seconds while it cries, pos = where |
| `baby_hush` | | it has calmed down |
| `baby_take` `baby_home` `baby_gone` | | picked up / laid down in the classroom / the crying has stopped and nobody knows why |
| `cover` | who | a sheet is laid over somebody |
| `fair_pa` | key | the loudspeakers of the afternoon and of the panic, text `Lines.PA[key]` |

### 9.5 Names of new sprites in `place.png`

`ext_box` `ext_box_open` (14x18, red box on a wall), `thing_ext`, `item_ext` (24x24 icon), `fire_a` … `fire_f` (24x32, one burning loop, foot at the bottom), `fire_low_a` … `fire_low_d` (24x16, small flames), `scorch_a` `scorch_b` (flat, 40x20),
`stall_burnt`, `tent_burnt` (what is left of them), `car_v_open` (alarm: lights on), `car_a_on` `car_b_on` (same), `car_crash` (58x40, bonnet in the wall), `pram` (24x26), `pram_empty` (same, blanket hanging out), `baby_held` (12x10, a bundle), `item_baby` (24x24),
`body_cover` (flat, 34x16, a white cloth over somebody), `balloon_a` `balloon_b` `balloon_c` (10x26), `balloon_pop`, `bunting_h` (64x14, hangs), `queue_rope` (32x18), `fair_sign_a` `fair_sign_b` (24x30), `game_stall` `food_stall` `drink_stall` (52x48), `gas_bottle` (12x20),
`stage_drum` (24x24), `flag_stand` (20x60), `lost_hat`, `lost_cane`, `lost_balloon`, `lost_sash` (flat, small).

**Portraits**: `suit` calm, tense, glad. **Name**: `Lines.NAMES.suit` = 許先生.

### 9.6 What was added while the rules were written

- `Passer`: `kind` (`any parent child elder …`), `kin` (id of the grown-up a child belongs to: both always run together), `safe` (nobody can catch them), `fate`, `turns`, `seen`; the man with the pram is a `Passer` with id and role `suit`, his animations `cower idle walk knock sit`.
- `w.flags.crash = [x, y]` foot of the car in the wall, from the event `crash` on (box `w.wreck()`); before that no car, no skid marks. `w.flags.fair = {all, out, seen_out, turned, down}` how many people there were and what became of them (`out` got away, `seen_out` of them in sight of the player, `turned` got up again as infected, `down` lie there).
- `w.lying` stays for all three days; on the third morning the bodies in the old quad are `covered`.
- More events: `car_hit` (somebody struck a car), `baby_wakes`, `scream` with `how` `short long cut`, `mutter` with style `scream` or `wail`, `turned_one` with `who` = id of the person that got up, `full` with `why` `baby`, `knocking` with `kind` `person`.
- Notes for the notebook and the recap: `baby_heard baby_taken baby_home baby_gone suit_seen suit_no suit_out suit_in suit_left` (`n` = things he took), `met_runner met_wailer met_breaker covered`.
- Prompts: `ext` (take the extinguisher), `pick_ext`, `baby_take`, `baby_lay`, `baby_soothe`, `stairs_up`, `stairs_down` (0.3.1: only right after coming out of the stairs).
- Timeline of the panic, seconds of phase `siren`: `fair_pa wrong_0` 3, bell 5, crash 8, first fire 12, `wrong_1` 16, flicker 21, blackout 24.
- Loudspeaker text `Lines.pa(key)`: `calm_0…6` in the afternoon, `wrong_0…1`.

## 10. Version 0.5: the evening before

What the player goes through: `docs/M3.md`. Work on it starts from the commit of 0.4. The user's words behind it: it should begin in an enormous dormitory with rooms large enough for several people,
everybody busy with something of their own (a shower, a guitar, basketball, exercise, a couple, video games); basements; signs before the disaster; clubs, a sports day; people one remembers.
Taste, on top of 9: everybody is an adult; showers show heads, shoulders and shins above and below the partitions, nobody is drawn undressed; no real school, singer, brand or religion is named or shown.

### 10.1 The map grows

- `campusdef.W, H` become 328 x 213. The open ground keeps rows 0..126, new columns 205..327 belong to the dormitory grounds; the north and the south road run on to column 324. Every old coordinate stays valid.
- Building `dorm` 洛克齋: 108 x 36 tiles, ground floor on the open ground, three more regions below row 176: `dorm_b` (basement, `level` 0), `dorm2`, `dorm3`. A region of level 0 is new: everything that assumed "upper" has to accept it (no windows, always dark outside its lamps).
- One floor: a row of bays, a wall, a corridor of 4 rows over the whole width, a wall, a second row of bays. A bay is 17 x 10 tiles inside (10 x 10 at both ends). In the middle a hall of 12 columns with the stairs, at the east end the fire escape: two ways from every storey, always, and a bolted door between the balconies of neighbours on the south side.
- Rooms: `d201`..`d208`, `d301`..`d308`; `d101`..`d104` on the ground floor. West wing men, east wing women, corridor and hall shared. Six beds along the walls of each room, at least 7 x 5 tiles free in the middle.

### 10.2 One bed, one person, one thing

`map.json` gets `lives`: `{id, room, x, y, dir, act, thing, talk}`, one for everybody who lives here. `act` is one of `sleep study phone guitar listen game cards eat cook wash_clothes hang_clothes brush shower towel lift pushup shoot dance chess magic couple tarot tv walk`.
`thing` is a sprite that belongs to this person and stays when they are gone.

- Far from the player (more than one screen and a half, or another storey) a person is only that record: no thinking, no path, no collision. `Lives.wake(w, id)` turns the record into a `Passer`, `Lives.rest` turns it back. Never more than 360 bodies at once.
- All of it is state: a save in the middle of a song goes on in the middle of the song.

**As built (2026-12-27):** the records did not become a class of their own. `Eve` turns every entry of `lives` into a `Passer` in mode `act` once, when the evening is filled (199 bodies; those far away cost nothing because mode `act` neither thinks nor looks for a path). `Passer.job, room, who, raised` hold what the record held, so a save needs nothing new. `Lives.wake/rest` do not exist.

### 10.3 The evening

- New phase `eve`, before `day`. `w.day` is 0. Clock from 1320 (22:00). No hunger, no stamina loss, no weapons, nobody can be hurt. `w.flags.eve = {signs: {id: seen|noted}, step}`.
- `World.fresh(seed)` still starts with the fair (all plans and cases rely on it); `World.eve(seed)` starts here. The title menu offers both.
- Signs are `s1`..`s10`; events `sign_seen` `{id}` when the player is close enough to notice and `sign_noted` `{id}` when they asked somebody about it.

### 10.5 The fourth companion and the friends (as built)

- `w.mates.yang` 揚塵家 is there from the start, mode `follow`. A save from before 0.5 has no `yang`: everything that lists companions asks `Story.friends(w)`. Hears nothing, misses nothing: `Mates._watch` sends `tap` `{who, dir}` and a mutter `tap_n|s|w|e` when somebody chases the player from outside their view (every 11 s at most). Caught once on the first night: gets away. Answers the roll call by knocking.
- `Friends` (`friends.gd`): passers `f_<who>` at the festival; the five from the dormitory and the three from other schools are `safe`. On the second morning `f_liao f_ke f_niao` stand at the classroom door until 25 s after the player has spoken to them (`flags.three_told`), leave wood, cloth and bread, and go.
- `flags.signs` with four or more entries: the spare battery is charged further and a cloth lies ready (`start_eve`).

### 10.6 Facts checked against the code

- `Eve` (`eve.gd`) steps in `w.flags.eve.step`: `FETCH BACK DOZE AWAKE SLEEP MORNING OVER` (0..6); `flags.eve` also holds `t`, seconds in the step. Other flags it sets: `resting` (DOZE, SLEEP), `lit_street` (from waking to rising).
- Clock: stops at 1438 in `FETCH`/`BACK`, is set to 160 on waking and 390 on rising. `AWAKE` notes sign `s8` by itself; `s9`, `s10` can only be found in `MORNING`.
- `eve_over` (leaving west in `MORNING`): `main.gd` enters `World.after(world)`, which copies the signs to `flags.signs` and the notebook.
- Events: `eve_night`, `eve_morning`, `eve_over` (no extra), `sign_seen`/`sign_noted` `{id}`, `tap` `{who, dir}`, `pick` `{kind: "book", id: "eve_book"}`. `sign_noted` also comes from looking at a sign closely.
- Four or more signs: at the start of `day` (`Story._day`) the spare battery gets `Tune.SPARE * 3`, a `cloth_eve` lies by the player and the talk is `start_eve`.
- `Campus.stairs_at(p, near)` takes the nearer flight when two are side by side.
- `yang` can be told to wait like the others; while following, is only a use target when the player faces them (`Reach.aside`).
- `Friends.step`: the three also leave at `Days.DUSK - 60` when nobody has spoken to them.
- Saves: `World.VERSION` is 5. Versions 2 to 4 are still read: doors they do not know are set up new, bodies that no longer fit are moved to open ground, and nobody joins a running game (no `yang`).

## 11. Version 0.6: clubs, a sports day, people with a name

What the player goes through and what was decided: `docs/NEXT.md`. Four new classes in `game/src/sim`, each with its state in `w.flags` so that a save needs nothing else.

| Class | State | What it owns |
|---|---|---|
| `Sports` | `flags.sport` `{ev, t, n, teams, ...}` | dash, tug of war and relay on the field, all afternoon. The result follows from the number of the event and the seed, never from the common dice. The player's leg gives `LIMBER` seconds more breath until the first night is over |
| `Clubs` | `flags.club_*`, things `boom flash mega` | the stalls, the seed of a trick at each, what they leave behind, the two board players on the second morning |
| `InfoClub` | `flags.net` `"" met run off done`, `flags.net_file` | the stall, the server room `e202`, 45 seconds of fans, the horns of six buildings afterwards. `shy(w)`: two or more people with him, he works at `SHY` of his pace |
| `Pals` | `flags.pal_<who>` `"" come wait way home lost`, `flags.fan`, `flags.jiahao`, `flags.rules` | the afternoon talk of each companion, the one with the ten rules, the three who can be brought home, the three who only give something |

- Passers `pal_<who>` following the player are in mode `"tag"`: unlike `"act"` the infected see and hunt them. `Visitors.caught` asks `Pals.slips` first: two bites are a torn sleeve, the third one makes them run (`lost`, back in hiding next morning). One bite is forgotten after `NERVE` seconds. Nobody with a name dies this way, except the one with the rules, whose end is written.
- Talks may end in a choice `[text, "kind:value"]`; new kinds `pal`, `jiahao`, `day`, `net`, `horn`. `Story._choice` hands them on.
- `w.mutter` keys live in `Lines.MUTTER` (falls back to `SAY`). `ui_flow` test `keys_known` checks every key used in the sources, numbered ones too.
- New events: `baton` `{team, mine?}`, `boom` `{soft?}`, `flash`, `mega` `{to}`, `net_on`, `net_off`, `net_done`, `drum`, `stand` `{id, told}`. Each has a sound; `audio_check` fails for one without.
- `flags.pal_jiahao == "home"` and `flags.jiahao == "told"`: once per game `Gear.door_hit` asks `Pals.last_stand` before a classroom door gives way.
- A headless run has a window of 64 x 64: a line of talk then has one character to a row. Count presses generously in keyboard cases.

