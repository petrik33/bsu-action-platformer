class_name OptionsPanel extends PanelContainer

signal closed

var crt: PostProcessEffect

@export var fullscreen_toggle: CheckButton
@export var crt_toggle: CheckButton
@export var back_button: Button


func _ready() -> void:
	hide()


func open() -> void:
	_sync_switches()
	show()
	Sfx.play(&"ui_confirm", {"volume_db": -3.0})
	fullscreen_toggle.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	Sfx.play(&"ui_back", {"volume_db": -3.0})
	closed.emit()


func _sync_switches() -> void:
	var fullscreen := Settings.is_fullscreen()
	fullscreen_toggle.set_pressed_no_signal(fullscreen)

	var crt_enabled := crt.visible if crt != null else bool(Settings.load_value("video", "crt", true))
	crt_toggle.set_pressed_no_signal(crt_enabled)


func _on_fullscreen_toggled(pressed: bool) -> void:
	Settings.set_fullscreen(pressed)
	Settings.save_value("video", "fullscreen", pressed)


func _on_crt_toggled(pressed: bool) -> void:
	if crt != null:
		crt.visible = pressed
	Settings.save_value("video", "crt", pressed)
