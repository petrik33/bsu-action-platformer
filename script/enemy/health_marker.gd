class_name EnemyHealthMarker extends Node2D
## Floating health bar above an enemy. The bar only shows once the enemy is
## hurt, and disappears when it dies, so a full-health room stays clean.

@export var health: HealthComponent
@export var bar: HealthBar


func _ready() -> void:
	if health == null or bar == null:
		return
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	_on_health_changed(health.current_hp, health.max_hp)

func _on_health_changed(current: float, maximum: float) -> void:
	bar.set_health(current, maximum)
	bar.visible = current < maximum

func _on_died() -> void:
	bar.visible = false
