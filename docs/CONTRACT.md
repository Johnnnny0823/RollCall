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
- The machine has little free memory. Use the runner below (it queues, two engines at most). Keep each run under about a minute.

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
`flags` (Dictionary), `log_book`, `player`, `mates {cen, you, man}`, `sick[]`, `crowd[]`, `things{}`, `doors{}`, `speaker()`, `cart()`,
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
