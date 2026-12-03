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

`GameShell.change_level()` runs the sequence:

```gdscript
if level != null:
    await _fade_screen(1.0)   # fade out

_unload_level()
_load_level(level_path)

await _fade_screen(0.0)       # fade in
```

`GameShell.fade_duration` (0.25 s) sets both halves. `_changing_level` guards
the coroutine so a second exit trigger during the fade is ignored.

The scene ships with `strength = 1.0` and the effect is the **last** child of
`PostProcessing`, so it gets the highest layer. That means:

- the very first `change_level()` has nothing to fade out, it only fades in from
  a covered screen, so the game never shows a frame of the unprocessed world;
- nothing drawn earlier in the stack can appear over the black.
