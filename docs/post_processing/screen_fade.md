# Screen fade

Blends the whole frame toward one flat colour. It is the level-transition effect:
fade to black, swap the scene tree, fade back in.

## Math

```glsl
out = mix(original, fade_color, strength)
```

There is nothing to mask: `strength` is simply how much of the colour replaces
the image. `strength = 0` leaves the frame untouched, `1` covers it completely.
The rest of the post-process stack is already baked into `original`, so the
fade also hides bloom and CRT lines instead of sitting between them.

## Uniforms

- `strength` — 0..1, driven by `GameFx`
- `fade_color` — the colour to blend toward, black by default

## Driving the transition

The effect is owned by the **`Transition` autoload**
(`scene/scene_transition.tscn`), not by any scene. That is the whole point:
a fade that lives inside a scene is freed at the same moment the scene it is
supposed to cover is freed. Level→level swaps inside the shell just call it:

```gdscript
if level != null:
    await _fade_screen(1.0)    # fade out

_unload_level()
await _load_level(level_path)

await _fade_screen(0.0)        # fade in
```

`GameShell.fade_duration` (0.25 s) sets both halves. `_changing_level` guards
the coroutine so a second exit trigger during the fade is ignored.

The scene ships with `strength = 1.0`, so every root that spawns — the menu, the
game shell, a level run directly with F5 — starts covered and only has to fade
in; the game never shows a frame of the unprocessed world. `Transition` re-covers
the screen (and waits for it to reach 1.0) before any `change_scene_to_packed`,
so the viewport clear colour never appears between roots either. The fade runs on
layer `1000`, above every post-process pass and every UI layer.
