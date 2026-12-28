# Pause menu

`scene/ui/pause_menu.tscn` (script `script/ui/pause_menu.gd`) is instanced by
`game.tscn` as a sibling of the HUD, not by a level: it has to survive level
transitions and belongs to the shell that owns them.

```
Game
├── PostProcessing/Crt         (the CRT pass the menu can switch)
├── Hud                        (scene/ui/hud.tscn, layer 200)
└── PauseMenu                  (scene/ui/pause_menu.tscn, layer 300)
    └── Root                   (Control, full rect, theme here, hidden)
        ├── Dim                (ColorRect, #08080F @ 75 %, mouse_filter = Ignore)
        ├── Margin             (MarginContainer 44/34/44/54)
        │   └── Column         (VBoxContainer, centred)
        │       ├── Title      (PAUSED)
        │       ├── Rule       (HSeparator)
        │       └── Menu       (Resume, Options, Restart, MainMenu, Quit)
        └── OptionsPanel       (scene/ui/options_panel.tscn, hidden)
```

## Pausing is two lines

```gdscript
get_tree().paused = true            # freeze every PAUSABLE node
process_mode = Node.PROCESS_MODE_ALWAYS   # ...except this menu
```

`Node.process_mode` defaults to `INHERIT`, which resolves to `PAUSABLE`, and a
paused node stops calling `_process`, `_physics_process`, `AnimationPlayer`,
tweens **and its input callbacks**. So the pause menu sets `ALWAYS` once on the
`CanvasLayer`; every child inherits it and keeps reacting to clicks, focus and
arrow keys while the world is frozen. Without that line the menu would open and
never close — the only node able to unpause it would be paused too.

The state is mirrored in `_open`, which is what decides between `open()` and
`close()`. The global flag stays the source of truth for the engine; `_open` only
remembers whether *this* menu paused the tree.

## Toggling

`_unhandled_input` listens for the `pause` action (`Esc`, gamepad `Start` — see
`project.godot` → Input Map), not for `ui_cancel`. `ui_cancel` is the dialogs'
back key, and in the game it means something different:

| State | `pause` pressed |
| --- | --- |
| menu closed, options closed | `open()` |
| options open | `options_panel.close()`, the menu stays up and paused |
| menu open | `close()` |

Two details matter:

- `Transition.is_busy()` is checked first, so the key is ignored during a fade
  or a level change; two fades must never interleave.
- `get_viewport().set_input_as_handled()` runs before anything else. `close()`
  unpauses in the same frame, so without it the same keypress would also reach
  the gameplay nodes and, for example, fire a state that listens for `ui_cancel`.

## What the buttons do

| Button | Behaviour |
| --- | --- |
| `Resume` | `close()` — unpause |
| `Options` | disables the menu entries, opens the shared options dialog |
| `Restart` | `close()`, then `restart_requested` → `GameShell.restart_level()` |
| `Main Menu` | `close()`, then `main_menu_requested` → `Transition.change_scene(main_menu)` |
| `Quit` | `close()`, `await Transition.fade_to(1.0, 0.3)`, `get_tree().quit()` |

Restart and main menu leave the menu itself: what happens next is a level or a
scene swap, which is `GameShell`'s business, so the menu only emits a signal
(signals up, calls down). Both emit *after* `close()`, because the shell cannot
run a transition while the tree is paused — see below.

`restart_level()` drops the carried `PlayerState` and calls
`change_level(path, false)`, so the level respawns a fresh hero at full health
instead of restoring the one the player paused with.

## Traps this design avoids

| Trap | What would happen | Where it is handled |
| --- | --- | --- |
| Pausing, then changing scene | the new scene loads into a still-paused tree and shows the fade's black screen forever | every exit path calls `close()` first |
| Pause during a transition | two fades fight over the overlay | `Transition.is_busy()` guard |
| Keypress leaking after unpause | the game also acts on the Esc that closed the menu | `set_input_as_handled()` |
| `Engine.time_scale = 0` instead of `paused` | slows timers and UI too, and never fully stops | `get_tree().paused` |
| `SceneTreeTimer` keeps ticking | `create_timer(t)` is `process_always = true` by default, so a timer started before the pause still fires while paused | pass `false` for gameplay timers that must freeze |
| Theme on the `CanvasLayer` | a `CanvasLayer` is not a `CanvasItem`, so theme inheritance stops there and the buttons fall back to the default theme | theme lives on `Root/Control` |

Audio follows the same rule: an `AudioStreamPlayer` is `PAUSABLE` by default and
stops with the tree. Music that must survive a pause gets
`process_mode = ALWAYS` on its own player — a per-player decision, not a global one.

## Layer order

| Layer | Node | Why |
| --- | --- | --- |
| 200 | `Hud` | stays visible (and frozen) behind the dim |
| 300 | `PauseMenu` | above the HUD, below the fade |
| 1000 | `Transition` autoload | already `ALWAYS`, so its tween runs while paused |

## Tuning

| Knob | Effect |
| --- | --- |
| `Root/Dim.color` | how much of the frozen game shows through |
| `Root/Margin` | `margin_*` — distance of the block from the screen edge |
| `Column/Menu` | `separation` — spacing between the entries |
| `Column/Menu/*` | `custom_minimum_size` — entry width |
| `PauseMenu.layer` | stacking against the HUD and the fade |
| `OptionsPanel` offsets in `pause_menu.tscn` | where the dialog sits inside the menu |
