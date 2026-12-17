# Hookah Hunter (early prototype)

A Doom-style first person shooter for Godot 4.3+. You carry a bong. Hold the LIGHT button to light it
and fill the chamber with smoke, release to puff smoke at the guards. **Smoke kills a guard once and the
body stays where it fell. Every kill is a point.** New guards keep spawning (faster and more of them as
your kills grow). You lose when your health hits 0. Your best score is saved.

## Run it
**In Godot:** open Godot 4.3 or newer, click **Import**, pick `project.godot`, wait for the first
import, then press **F5**.

**In a browser (desktop or phone):** the project is set up for the web (Compatibility
renderer, single-threaded export, no special server headers needed).
1. Install export templates once: Editor > Manage Export Templates > Download.
2. Project > Export > **Web** > Export Project. It writes to `build/web/`.
3. Test locally: `python3 tools/serve_web.py`, then open the address it prints. Your phone
   can use the "your phone" address if it is on the same Wi-Fi.
4. Publish: upload the contents of `build/web/` (`index.html` must be at the root) to
   itch.io (HTML5 project, "play in browser"), Netlify, GitHub Pages, etc.
   A ready-to-host build is also included as `hookah_hunter_web.zip`.

Web notes:
- The game starts on a "Tap or click to play" screen. Browsers require that gesture before
  audio plays and before the mouse can be captured.
- Built **portrait-first** (720x1280 base, horizontal field of view fixed in portrait). It adapts to
  landscape and desktop windows too.
- Playing fullscreen (itch.io has a button) feels best on phones.
- Godot 4.3 single-threaded web audio can have a little more latency than desktop.

## Controls
| Action | Desktop | Touch |
|---|---|---|
| Move | WASD / arrows | Left stick (metal panel, lower left) |
| Look | Mouse | Right stick (metal panel, lower right). Dragging in the game view also looks |
| Light + fill chamber (hold), puff (release) | Left mouse button / Ctrl | LIGHT button (centre of the panel) |
| Jump | Space | JUMP button |
| Free the mouse | Esc (click to recapture) | n/a |
| Restart | R | Tap the end screen |
| Mute music | M | n/a |

Touch controls appear automatically the first time the screen is touched.
Input actions are registered in `scripts/autoload/game_manager.gd`; the touch controls
(`scripts/ui/touch_controls.gd`) press those same actions.

## Where to reposition the UI
Everything is an Inspector property, no code editing needed:
| What | Open | Select node | Properties |
|---|---|---|---|
| Bong position and size | `scenes/ui/hud.tscn` | `HUD` (root) | Bong placement: `bong_x_*` (0..1 across the screen), `bong_bottom_*` (gap under it), `bong_height_*` (size). Portrait and landscape each have their own |
| Both sticks, LIGHT, JUMP, metal panel | `scenes/ui/touch_controls.tscn` | `Pad` | `portrait_move_stick` (px from left, from bottom), `portrait_look_stick` (px from right, from bottom), `portrait_light` and `portrait_jump` (x = px right of screen centre, y = from bottom), the same four for landscape; `panel_height_*` and `show_panel` for the metal strip; `stick_radius`, `light_radius`, `jump_radius`; `look_stick_speed` / `look_stick_curve` for the camera stick feel |
| Bong on the touch panel, kill message height | `scenes/ui/hud.tscn` | `HUD` | `touch_bong_x_*`, `touch_bong_height` (bong placement when the panel shows), `message_y` (height of the flashing kill message) |
| Text, charge bar, crosshair | `scripts/ui/hud.gd` | function `_layout()` | positions are written out there |

Unsure what it looks like? Press **F2** while playing on desktop (or tick `Always Show` on `Pad`):
the touch controls appear and the mouse acts as a finger. Press F2 again to go back.
The window opens at 450x800 (a scaled-down portrait screen) so it fits a laptop display;
change it in Project Settings > Display > Window > Size > Window Width/Height Override.

## Adding a wall design
Walls are drawn from characters in the `MAP` in `scripts/main.gd`. Each character is a design.
1. Make a tileable PNG (64x64 or bigger, pixel art is fine) and put it in `assets/textures/`.
2. Add one line to `WALL_TYPES` at the top of `scripts/main.gd`, e.g. `"6": "res://assets/textures/wall_neon.png",`
3. Type that character into the `MAP` wherever you want that wall.

Included designs: `#` brick, `1` concrete, `2` rasta stripes, `3` wood, `4` tile, `5` leaf.
(`python3 tools/make_wall_textures.py` regenerates them.) Floor and ceiling textures are the
`FLOOR_TEX` and `CEIL_TEX` constants in the same file.

## Art you can swap (overwrite the PNG, keep the file name)
**Weapon** (`assets/sprites/weapon/`, all the same 623x774 canvas)
| File | Used for |
|---|---|
| `bong_unlit.png` | Idle frame |
| `bong_lit.png` | Active frame (lighter at the bowl) |
| `bong_light_1..3.png` | In-between frames of the lighting animation (cross-fades of the two frames) |
| `bong_lit_glow_a.png`, `bong_lit_glow_b.png` | Flame-flicker frames, loop while you hold the button |
| `bong_chamber_mask.png` | Where the smoke may appear (the inside of the glass) |

The animations live in `resources/bong_frames.tres` (a SpriteFrames resource: `idle`, `light`, `lit`,
`release`). Open it in Godot's SpriteFrames editor to retime or add frames.
The chamber smoke is a shader (`shaders/bong_smoke.gdshader`) driven by the charge level;
its cloud texture is `assets/sprites/vfx/smoke_cloud.png` (tileable).
Regenerate everything derived from your two PNGs with `python3 tools/make_bong_assets.py`
(needs pillow, numpy, scipy; the source frames are in `tools/reference/`).

**On-screen controls** (`assets/sprites/ui/`)
| File | Used for |
|---|---|
| `control_panel.png` | The metal strip behind the controls (9-slice, tiles horizontally) |
| `joystick_base.png`, `joystick_knob.png` | Move stick |
| `joystick_look_base.png` | Camera stick base (the knob is shared) |
| `light_button.png`, `light_button_pressed.png` | The LIGHT button |
| `jump_button.png`, `jump_button_pressed.png` | The JUMP button |

**Other sprites**
| File | Used for |
|---|---|
| `assets/sprites/vfx/smoke_puff.png` | The projectile, the exhale puffs, and the cloud over a subdued guard |
| `assets/sprites/enemies/guard/idle.png`, `walk_a.png`, `walk_b.png`, `attack.png` | Guard frames |
| `assets/sprites/enemies/guard/subdued.png` | The guard's dead pose (stays on the floor) |
| `assets/textures/wall*.png`, `floor.png`, `ceiling.png` | Level textures (tileable) |

Notes:
- Guard sprites are scaled so the **idle** image is 1.9 m tall (`sprite_height` in
  `scenes/enemies/guard.tscn`). Keep all guard frames the same size as idle.
- The guard sprites are a photo collage built from `tools/reference/guard_reference.png` by
  `python3 tools/make_guard_sprites.py` (needs pillow, numpy, opencv-python-headless).
- `python3 tools/make_placeholders.py` regenerates the placeholder textures and sounds (needs Pillow).

## Swapping in your own sounds
`AudioManager` plays sounds by name. Drop `<name>.wav`, `.ogg` or `.mp3`
into `assets/audio/sfx/`. Loops (`coal_loop`, `bubble_loop`) are looped
automatically.

| Name | Plays when |
|---|---|
| `lighter` | Press fire, coal lights |
| `coal_loop` | Looping while charging |
| `bubble_loop` | Looping while charging (pitch rises with charge) |
| `exhale` | Release: smoke puffs fire |
| `empty` | Released before the chamber had enough smoke |
| `player_cough` | Held a full chamber too long |
| `player_hurt` | Guard hits you |
| `enemy_alert` | Guard spots you |
| `enemy_attack` | Guard swings |
| `enemy_cough` | Smoke hits a guard |
| `kill` | A guard dies |
| `lose` | Game over |

## Kill messages (edit the text and attach sounds)

Open `scripts/ui/kill_messages.gd`. Everything is at the top of the file:

- `PERIODIC_EVERY` : flash a message every N kills (3 = every third kill).
- `PERIODIC` : the list of messages for those kills. Each entry is `{text, sound, color}`; one is picked at random. Change `text` to change the words.
- `MULTI` : the combo messages. `2` = **Double Stoned** (two guards subdued by one shot), `3` = **Triple Kill** (three by one shot).

To attach a sound, put a `.wav` / `.ogg` / `.mp3` in `assets/audio/sfx/` and set `sound` to its file name without the extension (for example `"msg_double"` plays `msg_double.wav`). Placeholder sounds ship for all of them (`msg_*.wav`); overwrite them with your own. Look and timing of the flash (size, hold time, fade) are in `_flash_message()` in `scripts/ui/hud.gd`.

A "shot" is one trigger release (all the puffs from it). The game tags each puff with a shot number (`GameManager.new_shot()`), and `GameManager.add_kill(shot_id)` counts kills per shot.

## Web audio

Web builds play audio in **Stream** mode (`project.godot` > `audio/general/default_playback_type.web`). Godot 4.3's default for web is Sample playback, which was silent in some browsers. The export page also unlocks audio on the first tap and asks iPhones to play audio even with the silent switch on (`export_presets.cfg` > `html/head_include`). If a phone is still silent, check the ringer switch and media volume.

## Music
Drop your track into `assets/audio/music/` and name it:
| File name | Plays |
|---|---|
| `gameplay.ogg` (or `.mp3` / `.wav`) | Loops during play. It starts on the first tap or click. A short placeholder loop ships with the project; replace it or delete it |
| `gameover.ogg` (optional) | Cross-fades in on the game-over screen. If the file doesn't exist, the gameplay music just keeps playing |

- **Format:** prefer `.ogg` (small, loops fine). `.mp3` works too. `.wav` is fine for short loops but makes the web build bigger.
  If two files share a name, `.ogg` beats `.mp3` beats `.wav`.
- **Looping** is automatic. For a seamless loop, trim the file to an exact number of bars.
- **Volume:** music runs on its own audio bus called "Music" (so it can be mixed apart from the sound effects).
  Change `music_volume_db` at the top of `scripts/autoload/audio_manager.gd` (default -8).
- **Mute:** press **M** (desktop). For a touch mute button, call `AudioManager.toggle_music_mute()` from any button.
- **More tracks** (menu, boss, ...): put `<name>.ogg` in the same folder and call `AudioManager.play_music("<name>")`
  from wherever you want it to start. It cross-fades from the current track.

## Tuning (all in the Inspector)
- Weapon feel: select the `Hookah` node in `scenes/player/player.tscn`
  (`light_time`, `charge_time`, `overcharge_limit`, `max_puffs`, ...).
- Guard: open `scenes/enemies/guard.tscn` (`move_speed`, `attack_damage`, `hits_to_kill`, ...).
  `hits_to_kill` is how many smoke puffs one guard takes (default 1).
- Spawning and difficulty: select the `Main` node in `scenes/main.tscn`
  (`spawn_interval`, `min_spawn_interval`, `max_alive_start`, `max_alive_cap`, `min_spawn_distance`,
  `max_corpses`). Bodies beyond `max_corpses` are removed oldest-first so phones stay fast.
- Puff speed, range and lifetime: constants at the top of `scripts/weapons/smoke_puff.gd`.

## Level layout
The level is built at runtime from the ASCII map in `scripts/main.gd`:
a wall character (see above), `.` floor, `P` player start, `E` a starting guard. More guards spawn
periodically on random floor cells, far from you and out of sight. Guards path-find over the same grid (A*).

## Folder structure
```
assets/   sprites/ (weapon, enemies/guard, vfx)  textures/  audio/ (sfx, music)
scenes/   main.tscn  player/  enemies/  projectiles/  ui/ (hud, touch_controls, start_screen)
shaders/  bong_smoke.gdshader
resources/ bong_frames.tres
scripts/  main.gd  autoload/  player/  enemies/  weapons/  ui/
tools/    make_placeholders.py  make_guard_sprites.py  make_bong_assets.py  make_music_placeholder.py  make_panel_assets.py  make_message_sounds.py  serve_web.py  reference/
```

## Ideas for next steps
- Real 8-direction guard sprites, more enemy types, pickups (fresh coal, flavored tobacco)
- Doors and keys, multiple levels, music
- Muzzle smoke particles at the mouthpiece, screen shake on release
