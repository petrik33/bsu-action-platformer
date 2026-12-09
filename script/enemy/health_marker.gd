class_name EnemyHealthMarker extends Node2D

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
