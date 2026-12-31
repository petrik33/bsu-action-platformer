# Sound effects

Everything audible in the game goes through one service: the `Sfx` autoload
(`script/common/audio/sfx.gd`). Call sites never touch an `AudioStreamPlayer`.

```gdscript
Sfx.play(&"ui_click")
Sfx.play(&"footstep_run", {"volume_db": -7.0, "pitch_jitter": 0.08})
Sfx.play_at(&"sword_hit", global_position)          # positional, 2D
```

Options: `volume_db`, `pitch`, `pitch_jitter`, `volume_jitter`, `cooldown`,
`bus`, `max_distance` (positional only). Unknown cues warn once and play
nothing, so a typo is visible in the log instead of silent.

## How a sound is found

A **cue** is a folder of variants:

```
asset/audio/sfx/<cue>/<cue>_01.wav …
```

One variant is picked at random per play, which is why footsteps and sword hits
do not turn mechanical after the third repetition. The table of cue → variants is
baked into `resource/audio/sfx_bank.tres` because an exported build cannot list
`res://` (imported audio is renamed under `.godot/imported/`). **Adding a file by
hand means rebuilding the bank:**

```bash
python3 tools/build_sfx_bank.py
godot --headless --path . --script res://tools/verify_sfx.gd   # every cue loads & plays
```

The verifier prints the cue/variant table and fails if a cue has no streams, so
run it after any import.

## Buses

`default_bus_layout.tres`: **Master → SFX (-2 dB) and UI (-5 dB)**. Cues named
`ui_*`, `menu_*` or `pause_*` are routed to UI automatically; everything else to
SFX. `Sfx` runs with `PROCESS_MODE_ALWAYS`, so UI clicks still sound while the
tree is paused.

## Cue list

| cue | variants | size | triggered by |
| --- | --- | --- | --- |
| `bullet_impact` | 2 | 42 kB | Projectile hits a body (wall hits are quieter and higher) |
| `dash` | 3 | 129 kB | Roll state, enemy dash attack |
| `death` | 1 | 207 kB | Hero health reaches 0 |
| `double_jump` | 3 | 142 kB | Second jump in the air |
| `enemy_alert` | 1 | 95 kB | Enemy Alert state (first sighting) |
| `enemy_attack` | 2 | 139 kB | Enemy attack frame, ghost dash attack |
| `enemy_death` | 1 | 224 kB | Enemy health reaches 0 |
| `enemy_hit` | 1 | 39 kB | Enemy hitbox connects with the hero |
| `footstep_run` | 6 | 239 kB | Move state, speed above the run threshold |
| `footstep_walk` | 6 | 253 kB | Move state, walking speed |
| `gun_empty` | 1 | 9 kB | Firing with an empty clip |
| `gun_reload_end` | 1 | 11 kB | `Gun.finish_reload()` |
| `gun_reload_start` | 1 | 15 kB | `Gun.reload()` |
| `gun_shot` | 1 | 87 kB | `Gun.fire()` (the gunshot picked from the auditions) |
| `hurt` | 3 | 55 kB | Hero takes non-lethal damage |
| `jump` | 3 | 142 kB | First jump from the ground |
| `land` | 3 | 129 kB | Landing; volume and pitch scale with fall speed |
| `level_complete` | 1 | 264 kB | reserved for a level-complete screen, not wired yet |
| `menu_open` | 1 | 138 kB | Main menu `_ready` |
| `pause_open` | 1 | 86 kB | Pause menu opens |
| `portal` | 2 | 522 kB | Level exit gate |
| `sword_hit` | 1 | 26 kB | Hero sword hitbox connects |
| `sword_swing` | 1 | 39 kB | Attack / AirAttack state enter |
| `transition_in` | 1 | 247 kB | Scene transition fade-in |
| `transition_out` | 1 | 375 kB | Scene transition fade-out |
| `ui_back` | 2 | 57 kB | Back button, options panel close, pause close |
| `ui_click` | 3 | 18 kB | Any non-toggle button press |
| `ui_confirm` | 2 | 57 kB | Options panel open, quitting the game |
| `ui_hover` | 3 | 14 kB | Button hover or focus |
| `ui_toggle` | 1 | 22 kB | CheckButton turned on |
| `ui_toggle_off` | 1 | 21 kB | CheckButton turned off |

31 cues, 60 files, ~4 MB.

UI sounds are attached globally: `Sfx` listens to `node_added` and hooks every
`BaseButton` (`hover` on mouse/focus, click on press, on/off for toggles). New
menus are therefore not silent by omission — no per-scene wiring.

## Swapping a sound (the audition loop)

The picks above are the top-ranked hit of each audition list, not a final
artistic decision. To change one:

1. Open the asset catalog as a vault: `C:/Game Projects/Godot/assets_db/catalog`,
   go to `Sound test/<event>/` (or the `Sound test.base` table) and listen.
   Those notes are playable audio plus the source pack, duration and score.
2. Note the file name you want, then either import it with the catalog tool or
   copy it into `asset/audio/sfx/<cue>/` (convert to mono — positional audio
   needs mono to pan).
3. `python3 tools/build_sfx_bank.py` and re-run the verifier.

Audition lists present: footstep walk, footstep run, footsteps loop, jump,
double jump, land, dash, sword swing, sword hit, enemy hit, enemy death, enemy
attack, enemy alert, hurt, grunt, death, ui click, ui hover, ui confirm,
ui back, ui toggle, menu, pause, portal, transition, level complete, gun shot
(the original 50-way list), gun reload, gun empty.

## Known gaps / next steps

- No music and no ambience. The Little Hero pack ships 12 ambience loops and 6
  music loops that are already indexed and could be auditioned the same way.
- No audio settings (master/SFX/UI volume sliders) — the buses exist, the UI
  does not.
- `enemy_attack` never fired in the smoke run because the test enemy never
  reached the hero; the hook is on the attack frame of `EnemyAttackState`.
- Credits: see `docs/audio-credits.md`. The Little Hero pack asks for credit
  ("no resale, credit required"), most others are credit-free.
