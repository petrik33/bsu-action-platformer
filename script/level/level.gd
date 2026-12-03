class_name Level extends Node2D

signal exit_requested(target: String)

@export var display_name: String = ""
@export var spawn_point: PlayerSpawnPoint
@export var exit: LevelExit
@export var camera: CameraRig


func _ready() -> void:
	if exit != null:
		exit.triggered.connect(_on_level_exit_triggered)


func enter(state: PlayerState = null) -> Hero:
	if spawn_point == null:
		push_error("Level: spawn_point is not set.")
		return null
	var player = spawn_point.spawn(state)
	_attach_camera(player)
	return player

func request_exit(target: String) -> void:
	if target.is_empty():
		push_error("Level: exit without a target scene.")
		return
	
	exit_requested.emit(target)


func _on_level_exit_triggered():
	request_exit(exit.target)

func _attach_camera(to: Hero) -> void:
	if camera == null or not is_instance_valid(camera):
		return
	
	camera.follow(to)
