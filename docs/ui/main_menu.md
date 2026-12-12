# Start menu

`scene/ui/main_menu.tscn` is the project's main scene, so the game boots into
the title screen instead of straight into `game.tscn`.

```
MainMenu                       (Control, full rect, ui_theme applied)
├── Backdrop                   (CanvasLayer, layer 0)
│   ├── Parallax               (Node2D, scale 2, offset -300)
│   │   ├── Sky                (Parallax2D → Sprite2D, autoscroll -2)
│   │   ├── Background         (Parallax2D → Sprite2D, autoscroll -4)
│   │   ├── Midground          (Parallax2D → Sprite2D, autoscroll -7)
│   │   └── Foreground         (Parallax2D → Sprite2D, autoscroll -11)
│   ├── Tint                   (CanvasModulate, dusk tint)
│   ├── Hero                   (AnimatedSprite2D, idle, scale 3)
│   └── Snow                   (Node2D, 320/180, two GPUParticles2D: Far, Near)
├── Bloom                      (scene/post_processing/bloom.tscn, layer 100)
├── Crt                        (scene/post_processing/crt.tscn, layer 100)
├── Ui                         (CanvasLayer, layer 200)
│   └── Root                   (Control, full rect, theme here)
│       ├── Margin             (MarginContainer 40/28/40/48)
│       │   └── Overlay        (VBoxContainer)
│       │       ├── Column     (VBoxContainer, centered)
│       │       │   ├── Title / Rule / Subtitle / Spacer
│       │       │   └── Menu (Play, Options, Quit)
│       │       └── Hint       (bottom-left key legend)
│       └── OptionsPanel       (PanelContainer, right side, hidden)
```

The screen fade is **not** in this scene. It lives in the `Transition` autoload
(`scene/scene_transition.tscn`), which outlives every scene change and covers
the swap — see [scene_transition.md](scene_transition.md).

## Nothing is drawn by hand

The menu is built from stock Control nodes: `MarginContainer` for the screen
margins, `VBoxContainer` for the stack, `HSeparator` for the rule, `Button` for
the entries and `PanelContainer` for the options dialog. Every colour, border,
padding and font size lives in **`resource/ui/ui_theme.tres`**, which is assigned
to `Ui/Root`; the nodes only carry text and layout flags.

The few per-node `theme_override_*` entries that remain are propertied overrides,
not custom styles:

| Node | Overrides | Why |
| --- | --- | --- |
| `Title` | `font_size`, `font_color`, `font_outline_color`, `outline_size`, `line_spacing` | 34 px poster type with a dark outline so it reads over the parallax |
| `Subtitle`, `Hint` | `font_size`, `font_color` | small captions |
| `Rule` | `custom_minimum_size` | how wide the red line under the title is |
| Buttons | `custom_minimum_size`, `alignment` | a fixed 176 px column with left-aligned labels |

### The theme has to sit on a Control, not on `MainMenu`

Theme inheritance follows the **Control parent chain**. `Ui` is a `CanvasLayer`,
and a `CanvasLayer` is not a `CanvasItem`, so a theme assigned to the scene root
stops at that boundary: the buttons fall back to Godot's default theme (a light
grey box) and `PanelContainer` loses its panel. That is why `Ui` contains a plain
`Control` named `Root` with the theme on it — everything below it inherits.

The same rule is why the HUD never had a theme: it uses `_draw()` and per-node
overrides instead.

## Backdrop

`Parallax2D` nodes autoscroll at 2, 4, 7 and 11 px/s for the four existing
environment layers, so the distance haze drifts slower than the near graveyard.
`Parallax2D` overrides its own position every frame, so the vertical offset lives
on the child `Sprite2D`s (`position.y = 104` puts each 256 px layer's bottom edge
on the screen bottom).

The whole group is scaled 2× and shifted to `-300` so the framing matches the
in-game camera rig. `Tint` (`CanvasModulate`) pushes the daylight palette toward
dusk; it only affects the layer it sits in, so the UI above is untouched.

`Hero` is `resource/ui/player_idle.tres` — a `SpriteFrames` built from the 16
idle cells of `character_recolored_no_vfx.png` — played on an `AnimatedSprite2D`
with `offset (-15.5)` and `flip_h`. It is the same art the player uses, standing
in the graveyard.

## Snow

`Backdrop/Snow` holds the falling-snow weather. It sits in the `Backdrop`
`CanvasLayer` (layer 0) so it is tinted by `Tint`, gets caught by `Bloom`, and
stays behind the UI — the same treatment the world art gets.

Two `GPUParticles2D` emitters fake depth:

| Node | amount | lifetime | scale | velocity | colour |
| --- | --- | --- | --- | --- | --- |
| `Far` | 300 | 10 s | 0.7–1.1 | 12–20 px/s + gravity 14 | `#E8F0FF` @ 80 % |
| `Near` | 52 | 6 s | 1.4–2.2 | 26–38 px/s + gravity 20 | `#FFFFFF` @ 100 % |

Both use `emission_shape = box` with `emission_box_extents = (340, 210)` centred
on the node at `(320, 180)`, i.e. a box slightly larger than the 640×360
viewport, so flakes never spawn visibly inside the frame. `preprocess = lifetime`
fills the field on the first frame, `randomness = 0.65` breaks up the regular
emission grid and `lifetime_randomness = 0.7` keeps births/deaths desynchronised.

`direction` is tilted (`0.2, 1` for `Far`, `-0.12, 1` for `Near`) so the two
layers drift against each other, and turbulence
(`noise_scale` 45/60, `noise_strength` 10/14, low `influence`) adds the sideways
sway. `local_coords` is off, so flakes fall in screen space and do not travel
with the emitter.

### The flake is a 2×2 white pixel, not a texture file

`resource/fx/snow_flake.tres` is a `GradientTexture2D` — width 2, height 2, a
gradient with two identical white stops. That makes a single flat white texel
block, which is exactly the "one pixel of snow" the pixel-art look wants: with
particle `scale` 0.7–2.2 it renders as crisp 1–4 px squares that cost nothing to
author. Same trick as `scene/character/bullet.tscn`, which draws its bullet with
a 3×1 white `GradientTexture2D`.

Alpha fade is a `Gradient` in `process_material.color_ramp` (transparent → opaque
by 15 % of life → opaque until 75 % → transparent), so flakes appear and vanish
instead of popping in and out at the edges of the box.

### Tuning

| Knob | Effect |
| --- | --- |
| `Far/Near.amount` | snowfall density per layer |
| `Far/Near.scale_min/max` | flake size (2 px texture × scale) |
| `process_material.color.a` | brightness of the layer; the `Tint` modulate dims it further |
| `process_material.initial_velocity_*`, `gravity.y` | fall speed |
| `process_material.turbulence_*` | how much the flakes sway |
| `emission_box_extents` | area the snow covers (keep wider than the viewport) |

## Buttons and navigation

`scene/ui/main_menu.tscn` uses:
- `MainMenu._ready()` grabs focus on `Play`, so arrow keys and a gamepad work
  with no extra input code (`ui_up`/`ui_down`/`ui_accept` are built into Godot).
- Focus styles come from `Button/styles/focus` in the theme (gold outline), hover
  from `Button/styles/hover` (blood-red border), pressed from `pressed`.
- `Options` swaps in `OptionsPanel` and calls `grab_focus()` on the first toggle;
  `Esc` (`ui_cancel`) closes it from `_unhandled_input` and returns focus to the
  `Options` button.

## What the buttons do

| Button | Behaviour |
| --- | --- |
| `Play` | `await Transition.change_scene("res://scene/game.tscn")`: fade out, threaded load, swap, fade in |
| `Options` | Shows the dialog, disables the menu entries |
| `Quit` | `await Transition.fade_to(1.0, 0.3)`, then `get_tree().quit()` |

Both transitions go through the same `screen_fade.tscn` that the `Transition`
autoload owns. `change_scene_to_packed` only runs while the screen is fully
covered, and the cover is not lifted until the incoming scene has drawn its
first frame, so the viewport clear colour never shows between roots.

## Options

The dialog holds a single `CheckButton` for fullscreen. It writes
`user://settings.cfg` through `ConfigFile` and applies the change immediately with
`DisplayServer.window_set_mode()` (`FULLSCREEN` when on, `MAXIMIZED` when off —
the project's window mode). `_load_settings()` reads the same file on startup and
uses `set_pressed_no_signal()` so restoring the value does not re-trigger the
handler.

The CRT/Bloom toggles that were prototyped here were dropped: `game_shell.gd`
would have to read the same file for the setting to survive the scene change, and
a filter that only affects the menu is worse than no switch at all.

## Layer order

The menu keeps the game's stack so the CRT and the fade behave identically:

| Layer | Node |
| --- | --- |
| 0 | `Backdrop` (world art, tint, hero) |
| 100 | `Bloom`, `Crt` |
| 200 | `Ui` |

The UI is above the post-process passes for the same reason the HUD is: the
screen-space shaders must not distort crisp text. The fade sits above everything
at **layer 1000**, in the `Transition` autoload rather than in this scene.

## Tuning

| Node | Property | Effect |
| --- | --- | --- |
| `Backdrop/Parallax` | `scale`, `position` | framing / how much of the horizon is visible |
| `*` (`Parallax2D`) | `autoscroll`, `scroll_scale` | drift speed per layer |
| `Backdrop/Tint` | `color` | overall world brightness for the menu |
| `Hero` | `position`, `scale` | where the player stands and how large |
| `Ui/Root/Margin` | `theme_override_constants/margin_*` | distance of the menu block from the screen edge |
| `Column/Menu` | `theme_override_constants/separation` | spacing between entries |
| `Column/Menu/*` | `custom_minimum_size` | entry width |
| `resource/ui/ui_theme.tres` | `Button/*`, `PanelContainer/panel`, `HSeparator/separator` | colours, borders, padding for every menu state |
