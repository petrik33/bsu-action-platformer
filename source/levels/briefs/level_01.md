# Level brief — level_01 (sealed test room)

> Copy per level. Fill the intent yourself; the agent fills the beat sheet and the IntGrid.
> Hard rules stay untouched.

## Intent

- **Name:** Test Room
- **Difficulty (1–5):** 1
- **Target length:** 20–40 s
- **Teaches:** nothing new — a sandbox to prove the pipeline and the movement budget
- **Should feel:** closed, safe, readable; the player can never fall out of the level

## Hard rules (do not change)

- 16 px tiles. `Collision` value `1` = solid, `0` = empty. No other values.
- Outer ring must be solid: row 0, last row, column 0, last column. Description: no holes.
- Exactly one `PlayerSpawn` and one `Exit`.
- Single-jump height 3 tiles → gaps ≤ 6 tiles, climbs ≤ 3 tiles, 3 tiles of headroom.
- Platforms ≥ 3 tiles wide. Enemies never on a required landing tile.
- Difficulty 1 → at most 3 enemies.

## Beat sheet (agent fills first)

| # | Beat | Tiles | Purpose |
|---|---|---|---|
| 1 | Entry | 0–10 | spawn on flat ground, first dummy visible |
| 2 | Steps | 10–30 | two platform levels, mage with line of sight |
| 3 | Exit | 30–64 | descend to the exit area, ghost patrol |

## Layout sketch (`#` solid, `.` empty, flattened view)

```
############################################################
#..........................................................#
#..@...................................................X...#
############################################################
```

## Done criteria

- `python tools/validate_level.py --level level_01` exits 0, no errors.
- Imported scene: `Ground`, `PlayerSpawn`, `Exit` (Area2D), 3 enemies, nothing else.
- Playtest: reachable end to end, no place to fall out of the room.
