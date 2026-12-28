# Options and saved settings

The options dialog is one scene, `scene/ui/options_panel.tscn`
(script `script/ui/options_panel.gd`), instanced by both the start menu and the
pause menu. What it changes is owned by two other places: `script/common/settings.gd`
reads and writes the file, and every scene applies the saved video settings when
it boots.

```
OptionsPanel                (PanelContainer, hidden)
└── Body                    (VBoxContainer)
    ├── Heading             (OPTIONS)
    ├── Rule
    ├── FullscreenRow       (Label + CheckButton)
    ├── CrtRow              (Label + CheckButton)
    └── Back                (Button)
```

## `Settings` — the only file the game remembers

`user://settings.cfg` is a plain `ConfigFile` with one section:

```ini
[video]
crt=true
fullscreen=false
```

`Settings` is a static class, not an autoload — it holds no state, it just
reaches the file:

| Call | Use |
| --- | --- |
| `Settings.load_value(section, key, default)` | read one value |
| `Settings.save_value(section, key, value)` | write one value, keeping the rest |
| `Settings.is_fullscreen()` / `set_fullscreen(enabled)` | query/apply the window mode |
| `Settings.apply_video(crt)` | restore the saved window mode and CRT switch into a scene |

`save_value` loads the file first and writes it back, so saving one key never
erases the others.

## Why the CRT switch used to be forgotten

The main menu wrote `video/crt` and toggled its own `Crt` node, but nothing in
the game scene ever read the file: the switch only affected the menu it was
flipped in. Two changes fix it:

1. `OptionsPanel` writes the value on every toggle **and** drives the
   `PostProcessEffect` the owner handed it, so the change is visible immediately.
2. `MainMenu._ready()`, `GameShell._ready()` and the pause menu all call
   `Settings.apply_video(crt)` on boot, so the value is in effect before the
   first frame of the next scene.

`apply_video()` is deliberately called only at boot, never from a toggle
handler: it re-applies the window mode, and doing that on every switch would
undo the player's own resize of the window.

## The panel does not know its scene

`OptionsPanel` has no exported effect node: the owner assigns `crt` before the
dialog is ever opened.

```gdscript
# in MainMenu._ready() / PauseMenu._ready()
options_panel.crt = crt          # this scene's own PostProcessEffect
options_panel.closed.connect(_on_options_closed)
```

Only the owner knows where the CRT pass sits (`Crt` in the menu,
`PostProcessing/Crt` in the game), so the dialog stays reusable and the node
path lives in the scene that owns it.

## Flow

- `open()` copies the live values into the switches with
  `set_pressed_no_signal()`, so restoring a value does not re-trigger its
  handler (and does not rewrite the file on every open).
- `close()` hides the dialog and emits `closed`; the owner re-enables its
  buttons and gives focus back to the entry that opened it.
- In the pause menu, `pause` (`Esc`) closes the dialog first and only the second
  press closes the menu itself. The pause menu hides the dialog directly in
  `close()` instead of calling `options_panel.close()`, because that signal
  would move focus to a button that is about to disappear.

## Adding a setting

1. Add the switch to `options_panel.tscn` and an `@export` node ref.
2. Read it with `Settings.load_value(...)`, apply it in `_sync_switches()` and in
   whatever scene owns the affected node.
3. Write it from the `toggled` handler with `Settings.save_value(...)`.

Anything that only exists in one scene (a music volume for a single level, a
debug overlay) belongs in that scene, not here.
