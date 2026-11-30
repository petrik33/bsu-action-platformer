# Levels (LDtk source of truth)

`project.ldtk` is the authoring file. It stores **semantics**, not tiles: a solid/empty grid plus
three kinds of markers. Godot resolves the art and collision through the project's own
`resource/tileset.tres`.

```
source/levels/project.ldtk   ← agent edits this, or you edit it in the LDtk GUI
        │
        │  godot --headless --path . --script res://script/tool/import_levels.gd
        ▼
scene/level/<level>.tscn     ← Ground TileMapLayer + PlayerSpawn + Exit area + enemies
```

## Schema (do not change without updating the importer)

Layer and entity definitions are human-owned. Agents may only edit level content: IntGrid cells
and entity instances. Anything outside this table is ignored by the importer.

| Layer | Type | Grid | Meaning |
|---|---|---|---|
| `Entities` | Entities | 16 | spawn, exit, enemies |
| `Collision` | IntGrid | 16 | `0` empty, `1` solid |

| Entity | Size | Fields | Imported as |
|---|---|---|---|
| `PlayerSpawn` | 16×24 | — | `Marker2D` "PlayerSpawn", group `player_spawn` (exactly one) |
| `Exit` | 32×48 | — | `Area2D` "Exit" + `CollisionShape2D`, group `level_exit` (exactly one) |
| `Enemy` | 24×32 | `kind`: `Dummy` / `Mage` / `Ghost` | `dummy.tscn` / `mage.tscn` / `mad_ghost.tscn`, group `level_enemy` |

Level fields `display_name`, `difficulty` (1–5), `notes` are copied onto the scene root as
`ldtk_*` metadata.

The imported scene contains **only** that: `Ground`, `PlayerSpawn`, `Exit`, enemies. No hazards,
pickups, checkpoints, triggers, camera or player — the main scene owns those.

## Level rules

- **Sealed shell.** The outer ring of the grid must be solid (`1`): row 0, the last row, column 0
  and the last column. The validator fails otherwise. This is what guarantees the player can never
  fall into the void, regardless of what the interior does.
- 16 px tiles, same grid as the TileSet. Entity pivots are bottom-center.
- Single-jump height is 3 tiles; design gaps ≤ 6 tiles (max 10 for expert sections).
- Platforms ≥ 3 tiles wide, 3 tiles of headroom on required paths.
- Enemy budget by `difficulty`: 1 → 3, 2 → 5, 3 → 7, 4 → 9, 5 → 12.

## Commands

Validate (no Godot needed, exits non-zero on failure):

```bash
python tools/validate_level.py
python tools/validate_level.py --level level_01 --ascii
python tools/validate_level.py --json
```

Import into Godot scenes:

```bash
"/c/Users/tpetrikevich/Software/Godot/Godot_v4.7.2-stable_win64_console.exe" \
  --headless --path . --quit-after 240 --script res://script/tool/import_levels.gd
```

The editor does not pick up a rewritten `.tscn` automatically. Reload and look at it through the
Godot MCP server:

```
scene_open   { "path": "res://scene/level/level_01.tscn", "force_reload": true }
scene_get_hierarchy
editor_screenshot { "source": "viewport_2d" }
```

## Agent workflow

1. `open_project` → `describe_defs`.
2. Beat sheet into `briefs/<level>.md` before painting.
3. `create_level`, then paint **IntGrid only** (`set_intgrid`, `flood_fill_intgrid`).
4. `place_entities`: one `PlayerSpawn`, one `Exit`, enemies per budget.
5. `python tools/validate_level.py --level <name> --json` until it exits 0.
6. `render_level` (LDtk preview), `preview_changes`, `save_project`.
7. Import headless, then reload + screenshot through Godot MCP to confirm the result.

## Manual steps

1. **LDtk** is installed (`C:/Users/tpetrikevich/AppData/Local/Programs/ldtk/LDtk.exe`, 1.5.3).
   Open `source/levels/project.ldtk` — it loads clean; the tileset resolves to
   `../../asset/texture/environment/Terrain Autotile (16).png`.
2. **Optional:** add an AutoLayer driven by `Collision` in the GUI so LDtk's preview shows tiles
   instead of flat color. The importer ignores it; it is only for your eyes.
3. **ldtk-mcp** (not installed yet; needs Rust):

   ```bash
   winget install Rustlang.Rustup      # then open a new shell
   cargo install --git https://github.com/gazure/ldtk-mcp
   hermes mcp add ldtk --command "$HOME/.cargo/bin/ldtk-mcp"
   hermes mcp test ldtk
   ```

   Restart Hermes afterwards; tools show up as `mcp_ldtk_*`.
4. **Godot MCP** is already configured (`godot-ai`, ports 8000/9500) and was used to verify the
   imported scene.

## Gotchas

- Godot's terrain matching expands painted terrain by one cell around solid regions (edge tiles in
  the neighbouring empty cell). Those tiles carry no physics; only the 2×2 interior tiles do.
- `Exit` is an `Area2D` with `collision_mask = 2` (player layer) and no script: hook
  `body_entered` to change scene.
- The level scene has no player and no camera. Instance it from `game.tscn` and move the character
  to the `PlayerSpawn` marker.
- Don't rename layers or entities casually — the importer matches on `__identifier`.
