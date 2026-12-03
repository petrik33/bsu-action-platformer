class_name PlayerSpawnPoint extends Marker2D

signal player_spawned(player: Hero)

@export var auto_spawn: bool = true
@export var character_scene: PackedScene
@export var initial_state: PlayerState
@export var bodies: Node2D


func _ready() -> void:
	if auto_spawn:
		spawn.call_deferred(initial_state)


func spawn(state: PlayerState = null) -> Hero:
	if character_scene == null:
		push_error("PlayerSpawnPoint: character_scene is not set.")
		return null

	var player := character_scene.instantiate() as Hero
	if player == null:
		push_error("PlayerSpawnPoint: character_scene root is not a Hero.")
		return null
	
	if bodies != null:
		bodies.add_child(player)
	else:
		get_parent().add_child(player)
	
	player.global_position = global_position

	if state != null:
		state.apply_to(player)

	player_spawned.emit(player)
	return player
