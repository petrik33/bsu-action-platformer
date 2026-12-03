class_name GameShell extends Node

@export_file("*.tscn") var start_level: String = ""
@export var starting_state: PlayerState
@export var level_container: Node2D
@export var fx: GameFx

var state: PlayerState
var level: Level
var player: Hero


func _ready() -> void:
	state = starting_state
	if start_level.is_empty():
		push_error("GameShell: start_level is not set.")
		return
	change_level(start_level)


func change_level(level_path: String) -> void:
	if level_path.is_empty():
		push_error("GameShell: tried to load an empty level path.")
		return

	if player != null and is_instance_valid(player) and not player.is_dead():
		state = PlayerState.capture(player)

	_unload_level()
	_load_level(level_path)


func _load_level(level_path: String) -> void:
	var packed := load(level_path) as PackedScene
	if packed == null:
		push_error("GameShell: no scene at %s." % level_path)
		return

	level = packed.instantiate() as Level
	if level == null:
		push_error("GameShell: %s root is not a Level." % level_path)
		return

	level.auto_spawn = false
	level.exit_requested.connect(change_level)
	level.player_spawned.connect(_on_player_spawned)

	level_container.add_child(level)
	level.enter(state)

func _unload_level() -> void:
	player = null
	if level == null or not is_instance_valid(level):
		level = null
		return

	level_container.remove_child(level)
	level.queue_free()
	level = null

func _on_player_spawned(new_player: Hero) -> void:
	player = new_player
	if fx != null:
		fx.attach(new_player)
