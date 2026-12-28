class_name GameShell extends Node

const MAIN_MENU := "res://scene/ui/main_menu.tscn"

@export_file("*.tscn") var start_level: String = ""
@export var starting_state: PlayerState
@export var level_container: Node2D
@export var fx: GameFx
@export var crt: PostProcessEffect
@export var fade_duration: float = 0.25

var ready_to_show := false

@onready var hud: Hud = $Hud
@onready var pause_menu: PauseMenu = $PauseMenu

var state: PlayerState
var level: Level
var player: Hero

var _changing_level := false


func _ready() -> void:
	Settings.apply_video(crt)

	pause_menu.restart_requested.connect(restart_level)
	pause_menu.main_menu_requested.connect(_on_main_menu_requested)

	state = starting_state
	if start_level.is_empty():
		push_error("GameShell: start_level is not set.")
		ready_to_show = true
		return
	_boot()


func _boot() -> void:
	await _load_level(start_level)
	ready_to_show = true
	await Transition.fade_in()


func change_level(level_path: String, carry_state := true) -> void:
	if level_path.is_empty():
		push_error("GameShell: tried to load an empty level path.")
		return
	if _changing_level:
		return
	_changing_level = true

	if carry_state and player != null and is_instance_valid(player) and not player.is_dead():
		state = PlayerState.capture(player)

	if level != null:
		await Transition.fade_out(fade_duration)

	_unload_level()
	await _load_level(level_path)

	await Transition.fade_in(fade_duration)
	_changing_level = false


func restart_level() -> void:
	if level == null or _changing_level:
		return
	# Drop the carried state so the level spawns a fresh hero at full health.
	state = null
	await change_level(level.scene_file_path, false)


func _on_main_menu_requested() -> void:
	if _changing_level:
		return
	_changing_level = true
	await Transition.change_scene(MAIN_MENU)
	_changing_level = false


func _load_level(level_path: String) -> void:
	var packed := await Transition.load_packed(level_path)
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
