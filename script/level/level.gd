class_name Level extends Node2D

signal exit_requested(target: String)
signal player_spawned(player: Hero)

@export var display_name: String = ""
@export var spawn_point: PlayerSpawnPoint
@export var camera: CameraRig

var auto_spawn := true
var player: Hero


func _enter_tree() -> void:
	# _enter_tree runs before children are ready, so this catches the spawn the
	# spawn point does in its own _ready (the standalone run).
	if spawn_point != null and not spawn_point.player_spawned.is_connected(_on_player_spawned):
		spawn_point.player_spawned.connect(_on_player_spawned)


## Spawn the player with `state` and give them this level's camera.
func enter(state: PlayerState = null) -> Hero:
	if spawn_point == null:
		push_error("Level: spawn_point is not set.")
		return null
	return spawn_point.spawn(state)


## Ask whoever owns this level to load `target`.
func request_exit(target: String) -> void:
	if target.is_empty():
		push_error("Level: exit without a target scene.")
		return

	if exit_requested.get_connections().is_empty():
		push_warning("Level: exit requested, but no GameShell is listening.")
		return

	exit_requested.emit(target)


func _on_player_spawned(new_player: Hero) -> void:
	player = new_player
	_attach_camera(new_player)
	player_spawned.emit(new_player)


func _attach_camera(to: Hero) -> void:
	if camera == null or not is_instance_valid(camera):
		return
	
	camera.follow(to)
