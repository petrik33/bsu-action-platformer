## The in-game pause menu. It lives in `game.tscn` as a sibling of the HUD, so
## it survives level changes and belongs to the shell rather than to a level.
##
## Pausing is two lines: `get_tree().paused` freezes every `PAUSABLE` node, and
## `process_mode = PROCESS_MODE_ALWAYS` on this layer keeps the menu itself
## alive — without it the tree would freeze the only node able to unpause it,
## because a paused node stops receiving `_process` *and* input.
##
## The menu owns what is local to it (resume, options, quit). Flow that belongs
## to `GameShell` — restart, back to the title screen — is a signal upward.
class_name PauseMenu extends CanvasLayer

signal restart_requested
signal main_menu_requested

@export var root: Control
@export var resume_button: Button
@export var options_button: Button
@export var restart_button: Button
@export var main_menu_button: Button
@export var quit_button: Button
@export var options_panel: OptionsPanel
@export var crt: PostProcessEffect

var _open := false


func _ready() -> void:
	# Children inherit ALWAYS from here, so the buttons keep reacting too.
	process_mode = Node.PROCESS_MODE_ALWAYS
	options_panel.crt = crt
	options_panel.closed.connect(_on_options_closed)
	root.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	if Transition.is_busy():
		return
	# Take the event out of the queue: `close()` unpauses in the same frame and
	# the game must not also see this keypress.
	get_viewport().set_input_as_handled()

	if options_panel.visible:
		options_panel.close()
	elif _open:
		close()
	else:
		open()


func open() -> void:
	if _open:
		return
	_open = true
	get_tree().paused = true
	Sfx.play(&"pause_open", {"volume_db": -4.0})
	root.show()
	resume_button.grab_focus()


func close() -> void:
	if not _open:
		return
	_open = false
	# Hide the dialog directly instead of `options_panel.close()`: its `closed`
	# signal would try to give focus back to a button that is about to vanish.
	options_panel.hide()
	root.hide()
	get_tree().paused = false
	Sfx.play(&"ui_back")


func _on_resume_pressed() -> void:
	close()


func _on_options_pressed() -> void:
	_set_buttons_disabled(true)
	options_panel.open()


func _on_options_closed() -> void:
	_set_buttons_disabled(false)
	options_button.grab_focus()


func _on_restart_pressed() -> void:
	close()
	restart_requested.emit()


func _on_main_menu_pressed() -> void:
	close()
	main_menu_requested.emit()


func _on_quit_pressed() -> void:
	# `close()` unpauses and plays its own blip, so the quit confirm is played
	# after it, not on top of it.
	close()
	Sfx.play(&"ui_confirm", {"volume_db": -2.0})
	await get_tree().create_timer(0.18).timeout
	await Transition.fade_to(1.0, 0.3)
	get_tree().quit()


func _set_buttons_disabled(disabled: bool) -> void:
	resume_button.disabled = disabled
	options_button.disabled = disabled
	restart_button.disabled = disabled
	main_menu_button.disabled = disabled
	quit_button.disabled = disabled
