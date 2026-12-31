extends Node
## Temporary smoke-test driver: walks the hero through every sound-triggering
## action so the log shows any runtime error in the audio hooks.
##
##   godot --headless --path . res://scene/game.tscn --quit-after 4000
##   godot --headless --path . res://scene/ui/main_menu.tscn --quit-after 4000
##
## Added to the autoload list only while testing; remove it afterwards.

## Menu plan: focus movement (hover blips), the options panel, then Play.
var MENU_PLAN := [
	[0.6, "tap:ui_down"],
	[1.0, "tap:ui_down"],
	[1.4, "tap:ui_up"],
	[1.8, "tap:ui_accept"],
	[2.6, "tap:ui_cancel"],
	[3.4, "tap:ui_accept"],
]

var _time := 0.0
var _step := 0
var _plan := [
	[0.5, "wait"],
	[1.0, "press:right"],
	[1.6, "tap:jump"],
	[2.3, "tap:jump"],
	[3.0, "tap:click"],
	[3.4, "tap:click"],
	[3.8, "tap:roll"],
	[4.2, "press:aim"],
	[4.8, "tap:click"],
	[5.2, "tap:click"],
	[5.6, "tap:click"],
	[5.9, "tap:click"],
	[6.1, "tap:reload"],
	[7.2, "release:aim"],
	[7.0, "hurt:hero"],
	[7.3, "kill:hero"],
	[7.6, "kill:enemy"],
	[8.0, "exit:level"],
	[8.6, "tap:pause"],
	[9.0, "tap:ui_accept"],
	[9.6, "tap:pause"],
	[9.8, "release:right"],
]


func _ready() -> void:
	# Pausing the tree must not pause the driver, otherwise the run stops at the
	# first pause press.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# `current_scene` is not set yet in the autoload's own _ready.
	_pick_scenario.call_deferred()


func _pick_scenario() -> void:
	await get_tree().process_frame
	var scene := get_tree().current_scene
	if scene != null and scene.name.begins_with("MainMenu"):
		_plan = MENU_PLAN
		print("[smoke] menu scenario")


func _process(delta: float) -> void:
	_time += delta
	while _step < _plan.size() and _time >= float(_plan[_step][0]):
		var action: String = _plan[_step][1]
		_step += 1
		_dispatch(action)

	if _step >= _plan.size() and _time > float(_plan[-1][0]) + 0.6:
		var sfx := get_node_or_null("/root/Sfx")
		if sfx != null:
			print("[smoke] cues played: ", sfx.cue_counts)
			if sfx.cue_counts.is_empty():
				printerr("[smoke] FAIL: no cue was played")
		print("[smoke] done")
		set_process(false)


func _dispatch(action: String) -> void:
	if action.begins_with("tap:"):
		var name := action.substr(4)
		# `Input.action_press` only flips the action state; it never reaches the
		# GUI, so focused buttons would ignore it. An InputEventAction goes
		# through the real input pipeline.
		_send_event(name, true)
		_tap_release.call_deferred(name)
		print("[smoke] tap ", name)
	elif action.begins_with("press:"):
		var name := action.substr(6)
		Input.action_press(name)
		print("[smoke] press ", name)
	elif action.begins_with("release:"):
		Input.action_release(action.substr(8))
		print("[smoke] release ", action.substr(8))
	elif action == "hurt:hero":
		var hero := get_tree().get_first_node_in_group(&"player")
		if hero != null:
			var payload := AttackPayload.new()
			payload.damage = 7.0
			payload.knockback_force = 120.0
			hero.hurt(AttackData.new(payload, hero, Vector2.RIGHT))
			print("[smoke] hero hurt")
	elif action == "kill:hero":
		var hero := get_tree().get_first_node_in_group(&"player")
		if hero != null and hero.health != null:
			hero.health.kill()
			print("[smoke] hero killed")
	elif action == "kill:enemy":
		var enemy := _first_of_class("Enemy")
		if enemy != null and enemy.health != null:
			enemy.health.kill()
			print("[smoke] enemy killed")
		else:
			print("[smoke] no enemy found")
	elif action == "exit:level":
		var exit_node := _first_of_class("LevelExit")
		var hero := get_tree().get_first_node_in_group(&"player")
		if exit_node != null and hero != null:
			exit_node._on_body_entered(hero)
			print("[smoke] level exit")
		else:
			print("[smoke] exit/hero missing: ", exit_node, " ", hero)


func _first_in_group(group: StringName) -> Node:
	var nodes := get_tree().get_nodes_in_group(group)
	return nodes[0] if not nodes.is_empty() else null


func _first_of_class(class_name_text: String) -> Node:
	for node in get_tree().root.find_children("*", "", true, false):
		var script: Script = node.get_script()
		if script != null and script.get_global_name() == class_name_text:
			return node
	return null


func _tap_release(action: String) -> void:
	await get_tree().process_frame
	_send_event(action, false)


func _send_event(action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
