class_name Level extends Node2D

## One playable level: background, tiles, enemies and the spawn/camera setup.
##
## A level knows nothing about other levels. When the player reaches an exit it
## only says "I want this scene next" by emitting `exit_requested`; a GameShell
## listens and performs the swap. With no listener (a level run on its own) the
## request is just reported, so a half-wired exit is easy to spot.

## Path of the next level requested by a LevelExit.
signal exit_requested(target: String)

## Fires after the player node exists, whatever created it.
signal player_spawned(player: Hero)

## Cleared by GameShell before the level enters the tree: the shell hands the
## carried player state to `enter()` instead of the spawn point's default.
var auto_spawn := true

@export var display_name: String = ""
@export var spawn_point: PlayerSpawnPoint
## Authored per level so every level frames itself, and reparented onto the
## player at runtime so it travels with them.
@export var camera: Camera2D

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

	# keep_global_transform = false: the rig keeps its own local offset, which
	# is what a follow camera wants. Keeping the global one would freeze the
	# camera wherever the level author placed it.
	camera.reparent(to, false)
	camera.follow(to)
