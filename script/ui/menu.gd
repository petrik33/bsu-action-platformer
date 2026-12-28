class_name MainMenu extends Control

const GAME_SCENE := "res://scene/game.tscn"

@export var title_label: Label
@export var play_button: Button
@export var options_button: Button
@export var quit_button: Button
@export var options_panel: OptionsPanel
@export var crt: PostProcessEffect

var _leaving := false


func _ready() -> void:
	# Apply the saved switches before the menu is visible, so a CRT that was
	# turned off in the last session is already off here.
	Settings.apply_video(crt)

	options_panel.crt = crt
	options_panel.closed.connect(_on_options_closed)
	play_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if options_panel.visible:
		get_viewport().set_input_as_handled()
		options_panel.close()


func _on_play_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	_set_menu_disabled(true)

	if await Transition.change_scene(GAME_SCENE) != OK:
		_leaving = false
		_set_menu_disabled(false)


func _on_options_pressed() -> void:
	_set_menu_disabled(true)
	options_panel.open()


func _on_options_closed() -> void:
	_set_menu_disabled(false)
	options_button.grab_focus()


func _on_quit_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	_set_menu_disabled(true)

	await Transition.fade_to(1.0, 0.3)
	get_tree().quit()


func _set_menu_disabled(disabled: bool) -> void:
	play_button.disabled = disabled
	options_button.disabled = disabled
	quit_button.disabled = disabled
