# HUD and combat feedback

The HUD is a `CanvasLayer` at layer 200, above every post-process pass, so the
CRT/bloom effects never touch it. It shows the player's health and the bullets
left in the gun clip. Enemy health and damage numbers live in the game world
instead, next to the enemies they describe.

```
Game
├── Hud                  (scene/ui/hud.tscn, layer 200)
│   └── Overlay
│       └── Layout       (VBoxContainer, pinned top-left)
│           ├── Ammo     (BulletPips)
│           └── HealthBar
└── LevelContainer
    └── Level01/Bodies/Enemies/Mage
        ├── HealthMarker (scene/enemies/common/health_marker.tscn)
        └── DamageNumbers (scene/ui/damage_number_spawner.tscn)
```

## Player HUD

`Hud` (`script/ui/hud.gd`) exposes `attach(player)` and reads the hero directly
every frame; gameplay never calls into the HUD.

`GameShell._load_level()` calls `hud.attach(player)` after spawning the hero and
`hud.attach(null)` before unloading the level, so the HUD always points at a live
actor. `attach` disconnects the previous hero's `health_changed` signal first.

```gdscript
func attach(player: Hero) -> void:
	_detach()
	_hero = player
	if _hero == null:
		return
	_hero.health.health_changed.connect(_on_health_changed)
	_on_health_changed(_hero.health.current_hp, _hero.health.max_hp)
	if ammo_row != null:
		ammo_row.visible = _hero.gun != null
	_update_clip()
```

- Health is pushed by the `health_changed` signal.
- The clip is polled in `_process`: `bullets_in_clip` is a plain int that the gun
  changes from several states (fire, reload, level state restore), so reading it
  once per frame is simpler than duplicating a signal for every write.
- If the hero has no gun, the whole ammo row is hidden and the health bar moves
  up into the corner.

### Drawing without theme resources

Both bars are `Control` nodes that draw themselves in `_draw()`; no `Theme` or
`StyleBox` resources are needed.

`HealthBar` (`script/ui/health_bar.gd`) draws three rectangles — background,
fill, border — where the fill width is `size.x * current / max`:

```gdscript
draw_rect(Rect2(Vector2.ZERO, size), background_color)
draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * get_ratio(), size.y)), fill_color)
draw_rect(Rect2(Vector2.ZERO, size), border_color, false, border_width)
```

Call `set_health(current, maximum)` when the value changes; it stores the numbers
and calls `queue_redraw()`. Drawing only happens when Godot redraws, so a bar
that never changes costs nothing.

`BulletPips` (`script/ui/bullet_pips.gd`) draws one rectangle per clip slot. Spent
bullets keep their slot but switch to `empty_color`, so the row reads both "how
many are left" and "how big the clip is". `set_clip()` returns early when the
numbers did not change, which keeps the polling `_process` from queueing a redraw
every frame.

## Enemy health markers

`EnemyHealthMarker` (`script/enemy/health_marker.gd`) is a small node placed
above an enemy. It holds a `HealthBar` instance and exports two references:

| Export | Wire to |
| --- | --- |
| `health` | the enemy's `Health` component |
| `bar` | the `HealthBar` child of the marker scene |

It listens to `health_changed` and hides the bar while the enemy is at full
health, so an untouched room shows no bars at all. `died` hides it for good.

The marker is a child of the enemy root (not of `Visuals`), so flipping the
sprite does not mirror it. The bar's vertical offset is set per enemy instance
(`HealthMarker.position`) because sprite heights differ.

To add markers to a new enemy, instance `health_marker.tscn` as a child of the
enemy root and point `health` at that enemy's `Health` node.

## Damage numbers

`DamageNumberSpawner` (`script/ui/damage_number_spawner.tscn`) connects to
`health.damaged(amount, current, maximum)` and instances `damage_number.tscn` at
the hit position:

```gdscript
var host := get_tree().current_scene
host.add_child(number)
number.global_position = global_position + spawn_offset
number.show_damage(amount)
```

The popup is added to the game root, not under the enemy, so it keeps its world
position while the enemy moves and survives the enemy's death.

`DamageNumber` (`script/ui/damage_number.gd`) sets the label text and runs one
tween that rises 16 px and fades the label out over 0.6 s; the tween's last step
frees the node. `LabelSettings` on the label gives it a 2 px black outline so it
stays readable over the busy parallax background.

## Layer order

The HUD sits at layer 200 because post-process effects start at layer 100 and
each one takes the next number. Keeping the HUD above all of them is what keeps
the screen-space shaders from distorting the bars.

## Tuning

| Node | Property | Effect |
| --- | --- | --- |
| `Hud/Overlay/Layout/Ammo` | `custom_minimum_size` | clip row width and height |
| `Hud/Overlay/Layout/HealthBar` | `custom_minimum_size`, `fill_color` | player bar size and colour |
| `HealthMarker/Bar` | `custom_minimum_size`, `position` | enemy bar size and height above the sprite |
| `DamageNumber/Label` | `label_settings` | damage text font, size and outline |
| `DamageNumber` | `rise_distance`, `duration` | popup travel and lifetime |
| `DamageNumbers` | `spawn_offset` | where the popup starts relative to the enemy |
