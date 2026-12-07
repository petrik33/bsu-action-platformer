class_name DamageNumberSpawner extends Node2D
## Spawns a floating damage number whenever the exported HealthComponent takes
## damage. Drop it into an enemy scene and point `health` at that enemy's
## Health node.

@export var health: HealthComponent
@export var number_scene: PackedScene
@export var spawn_offset: Vector2 = Vector2(0.0, -24.0)


func _ready() -> void:
	if health == null:
		return
	health.damaged.connect(_on_damaged)

func _on_damaged(amount: float, _current: float, _maximum: float) -> void:
	if number_scene == null or get_parent() == null:
		return
	var number := number_scene.instantiate() as DamageNumber
	if number == null:
		return

	# The popup lives in the level, not under the enemy, so it keeps its world
	# position (and survives) while the enemy moves or dies.
	var host := get_tree().current_scene
	if host == null:
		host = get_parent()
	host.add_child(number)
	number.global_position = global_position + spawn_offset
	number.show_damage(amount)
