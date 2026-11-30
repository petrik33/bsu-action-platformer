# AI-agent level pipeline (LDtk → Godot)

An agent authors levels in LDtk through MCP; a small GDScript importer converts them into Godot
scenes that reuse this project's existing `TileSet` (terrain + physics intact). No third-party
LDtk importer plugin, no duplicate tileset.

## Division of work

| Layer | Owner | Why |
|---|---|---|
| Layer/entity/tileset definitions | human, in the LDtk GUI | schema changes are design decisions; an agent editing defs can silently break the importer |
| Level content (IntGrid, entity instances) | agent via ldtk-mcp | a grid of small ints is what LLMs are actually good at |
| Art resolution, collision | Godot (`resource/tileset.tres`) | keeps hand-painted and generated levels identical |

## Pipeline

```
brief (source/levels/briefs/<level>.md)
   │
   ▼
agent ── ldtk-mcp ──► source/levels/project.ldtk      (IntGrid + PlayerSpawn/Exit/Enemy only)
   ▲                        │
   │  render_level          │  open in LDtk (visual review)
   │  validate_level.py     ▼
   └────────────────► script/tool/import_levels.gd ──► scene/level/<level>.tscn
                                                          ├ Ground   TileMapLayer
                                                          ├ PlayerSpawn Marker2D
                                                          ├ Exit     Area2D
                                                          └ Enemy_*  real scenes
```

## Schema

Layers: `Entities`, `Collision` (IntGrid: `1` solid). Entities: `PlayerSpawn`, `Exit`,
`Enemy{kind: Dummy|Mage|Ghost}`. Level fields: `display_name`, `difficulty`, `notes`.

That is the whole contract. Anything else in the file is ignored — by design, so generated levels
stay small and the importer stays auditable.

## Commands

```bash
# mechanical checks: sealed shell, spawn/exit, reachability with real jump metrics
python tools/validate_level.py --level level_01 --ascii

# LDtk -> scene
"/c/Users/tpetrikevich/Software/Godot/Godot_v4.7.2-stable_win64_console.exe" \
  --headless --path . --quit-after 240 --script res://script/tool/import_levels.gd

# reload in the editor and look at it (Godot MCP, already configured as `godot-ai`)
scene_open {"path":"res://scene/level/level_01.tscn","force_reload":true}
editor_screenshot {"source":"viewport_2d"}
```

`--quit-after 240` matters: a GDScript compile error leaves the headless process in the main loop
forever otherwise.

## Movement budget (from `script/hero.gd`)

16 px tiles · jump 350 · gravity 900 · run 400 · double jump · viewport 40 × 22.5 tiles.

| Quantity | Value |
|---|---|
| single-jump height | 4.25 tiles (design for 3) |
| flat gap at full speed | ~19.4 tiles |
| double-jump horizontal reach | ~33 tiles |

Because the double jump is strong, difficulty must come from enemy placement and geometry
precision, not gap width.

## Validator logic

- Outer ring must be solid → nothing can fall into the void (this is the `sealed shell` rule).
- Exactly one spawn and one exit; no entity inside solid tiles; enemy count vs difficulty.
- BFS over standing cells with the measured jump arc (up 3, across ~19, drop ≤ 14) and a clearance
  check along the flight line → exit must be reachable from the spawn.
- Any IntGrid value other than 0/1 is an error, so a stale schema fails loudly instead of silently
  producing a flat level.

## Agent prompt skeleton

```
Open source/levels/project.ldtk with ldtk-mcp. Read source/levels/briefs/level_01.md.
1. describe_defs, then write the beat sheet into the brief and stop for review.
2. create_level, paint only the Collision IntGrid (1 = solid). Seal the outer ring.
3. Place exactly one PlayerSpawn, one Exit, and enemies within the difficulty budget.
4. Run `python tools/validate_level.py --level <name> --json` until it exits 0.
5. render_level, preview_changes, save_project. Report the validator output verbatim.
Never edit layer/entity definitions, tilesets or enums.
```

## Pitfalls

- **LDtk is strict about field defs.** `type` must be `F_String` / `F_Int` / `F_Text` /
  `F_Enum(<uid>)` while `__type` is the human-readable form; and `defaultOverride` must be `null`
  or a `{id, params}` wrapper. A plain string in either place crashes the project loader with
  `Couldn't create ... from String`.
- **Godot terrain expands by one tile** around a painted region (corner tiles live in the adjacent
  empty cell). Those tiles have no physics — only the 2×2 interior tiles do.
- **`PackedScene.pack()` drops nodes with a null `owner`.** Set `owner` on every node you build, not
  just the entities, or the saved scene contains no tilemap.
- **Headless importers must `extends SceneTree`** and call `quit()`; an `EditorScript` only runs
  from the editor.
- **The editor does not reload a rewritten `.tscn`.** `scene_open` with `force_reload: true`, or
  you will inspect and screenshot a stale scene.
- **Don't let the agent touch definitions.** It should only instance content.
