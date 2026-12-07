class_name Hud extends CanvasLayer
## Player HUD: gun clip pips above the health bar, anchored top-left.
## The HUD reads the attached hero directly; gameplay never calls into it.
## `attach()` is called by GameShell after every level load.

@export var health_bar: HealthBar
@export var pips: BulletPips
@export var ammo_row: Control

var _hero: Hero


func attach(player: Hero) -> void:
	_detach()
	_hero = player
	if _hero == null:
		return

	if _hero.health != null:
		_hero.health.health_changed.connect(_on_health_changed)
		_on_health_changed(_hero.health.current_hp, _hero.health.max_hp)

	if ammo_row != null:
		ammo_row.visible = _hero.gun != null
	_update_clip()

func _process(_delta: float) -> void:
	_update_clip()

func _detach() -> void:
	if _hero != null and is_instance_valid(_hero) and _hero.health != null:
		if _hero.health.health_changed.is_connected(_on_health_changed):
			_hero.health.health_changed.disconnect(_on_health_changed)
	_hero = null

func _update_clip() -> void:
	if _hero == null or _hero.gun == null or pips == null:
		return
	pips.set_clip(_hero.gun.bullets_in_clip, _hero.gun.clip_size)

func _on_health_changed(current: float, maximum: float) -> void:
	if health_bar != null:
		health_bar.set_health(current, maximum)
