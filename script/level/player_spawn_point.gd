class_name PlayerSpawnPoint extends Marker2D

## Where the player appears when the level starts.
##
## Running a level on its own (F6) spawns the player right here with
## `initial_state`, or with a fresh default state when it is empty - that is the
## "play a single level" workflow. A GameShell disables `Level.auto_spawn` and
## calls `Level.enter()` instead, which spawns through this same method with the
## state carried over from the previous level.
##
## `character_scene` is exported so a level can be tried with another character
## (the water priestess, for example) without touching a line of code.

signal player_spawned(player: Hero)

@export var character_scene: PackedScene
@export var initial_state: PlayerState
@export var bodies: Node2D


func _ready() -> void:
	var level := _level()
	if level != null and level.auto_spawn:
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
		_level().add_child(player)
	player.global_position = global_position

	if state != null:
		state.apply_to(player)

	player_spawned.emit(player)
	return player


func _level() -> Level:
	var node := get_parent()
	while node != null:
		if node is Level:
			return node
		node = node.get_parent()
	return null
