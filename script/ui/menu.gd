class_name MainMenu extends Control

const GAME_SCENE := "res://scene/game.tscn"
const SETTINGS_PATH := "user://settings.cfg"

@export var title_label: Label
@export var play_button: Button
@export var options_button: Button
@export var quit_button: Button
@export var options_panel: PanelContainer
@export var options_back_button: Button
@export var fullscreen_toggle: CheckButton
@export var crt_toggle: CheckButton
@export var crt: PostProcessEffect
@export var screen_fade: PostProcessEffect

var _leaving := false


func _ready() -> void:
	options_panel.hide()

	play_button.pressed.connect(_on_play_pressed)
	options_button.pressed.connect(_open_options)
	quit_button.pressed.connect(_on_quit_pressed)
	options_back_button.pressed.connect(_close_options)
	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	crt_toggle.toggled.connect(_on_crt_toggled)

	_load_settings()
	play_button.grab_focus()
	_fade_in()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if options_panel.visible:
		get_viewport().set_input_as_handled()
		_close_options()


func _fade_in() -> void:
	if screen_fade == null:
		return
	var tween := create_tween()
	tween.tween_method(screen_fade.set_strength, screen_fade.get_strength(), 0.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_play_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	_set_menu_disabled(true)

	if screen_fade != null:
		var tween := create_tween()
		tween.tween_method(screen_fade.set_strength, screen_fade.get_strength(), 1.0, 0.4).set_trans(Tween.TRANS_SINE)
		await tween.finished

	var error := get_tree().change_scene_to_file(GAME_SCENE)
	if error != OK:
		push_error("MainMenu: could not open %s (error %d)." % [GAME_SCENE, error])
		_leaving = false
		_set_menu_disabled(false)


func _on_quit_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	_set_menu_disabled(true)

	if screen_fade != null:
		var tween := create_tween()
		tween.tween_method(screen_fade.set_strength, screen_fade.get_strength(), 1.0, 0.3)
		await tween.finished

	get_tree().quit()


func _open_options() -> void:
	_set_menu_disabled(true)
	options_panel.show()
	fullscreen_toggle.grab_focus()


func _close_options() -> void:
	options_panel.hide()
	_set_menu_disabled(false)
	options_button.grab_focus()


func _set_menu_disabled(disabled: bool) -> void:
	play_button.disabled = disabled
	options_button.disabled = disabled
	quit_button.disabled = disabled


# --- settings -------------------------------------------------------------

func _load_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)

	_set_fullscreen(bool(config.get_value("video", "fullscreen", false)))
	_enable_crt(bool(config.get_value("video", "crt", true)))
	fullscreen_toggle.set_pressed_no_signal(is_fullscreen())
	crt_toggle.set_pressed_no_signal(crt.visible)


func _on_fullscreen_toggled(pressed: bool) -> void:
	_set_fullscreen(pressed)
	_save_value("video", "fullscreen", pressed)

func _on_crt_toggled(pressed: bool) -> void:
	_enable_crt(pressed)
	_save_value("video", "crt", pressed)


func _save_value(section: String, key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(section, key, value)
	config.save(SETTINGS_PATH)


func _set_fullscreen(enabled: bool) -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_MAXIMIZED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)

func _enable_crt(enabled: bool) -> void:
	crt.visible = enabled


func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
