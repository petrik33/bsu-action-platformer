class_name GameShell extends Node

@export_file("*.tscn") var start_level: String = ""
@export var starting_state: PlayerState
@export var level_container: Node2D
@export var fx: GameFx
@export var fade_duration: float = 0.25

@onready var hud: Hud = $Hud

var state: PlayerState
var level: Level
var player: Hero

var _changing_level := false


func _ready() -> void:
	state = starting_state
	if start_level.is_empty():
		push_error("GameShell: start_level is not set.")
		return
	change_level(start_level)


## Fades the screen out, swaps the level and fades back in.
## The screen starts covered (ScreenFade strength = 1), so the first call only
## has to fade in.
func change_level(level_path: String) -> void:
	if level_path.is_empty():
		push_error("GameShell: tried to load an empty level path.")
		return
	if _changing_level:
		return
	_changing_level = true

	if player != null and is_instance_valid(player) and not player.is_dead():
		state = PlayerState.capture(player)

	if level != null:
		await _fade_screen(1.0)

	_unload_level()
	_load_level(level_path)

	await _fade_screen(0.0)
	_changing_level = false


func _fade_screen(value: float) -> void:
	if fx == null:
		return
	await fx.fade_screen(value, fade_duration)


func _load_level(level_path: String) -> void:
	var packed := load(level_path) as PackedScene
	if packed == null:
		push_error("GameShell: no scene at %s." % level_path)
		return

	level = packed.instantiate() as Level
	if level == null:
		push_error("GameShell: %s root is not a Level." % level_path)
		return

	level.exit_requested.connect(change_level)

	level_container.add_child(level)
	
	player = level.enter(state)

	if hud != null:
		hud.attach(player)
	
	if fx != null:
		fx.attach(player)

func _unload_level() -> void:
	player = null
	if hud != null:
		hud.attach(null)
	if level == null or not is_instance_valid(level):
		level = null
		return

	level_container.remove_child(level)
	level.queue_free()
	level = null
