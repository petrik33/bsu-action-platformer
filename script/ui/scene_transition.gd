class_name SceneTransition extends CanvasLayer

signal transition_started
signal transition_finished

@export var fade: PostProcessEffect
@export var fade_out_duration := 0.30
@export var fade_in_duration := 0.35
@export var hold_black := 0.05
@export var ready_timeout := 15.0

var _busy := false


func _ready() -> void:
	layer = 1000
	process_mode = Node.PROCESS_MODE_ALWAYS
	fade_in()


func is_busy() -> bool:
	return _busy

func fade_to(value: float, duration := -1.0) -> void:
	if _busy:
		return
	_busy = true
	await _fade(value, duration)
	_busy = false

func fade_out(duration := -1.0) -> void:
	await fade_to(1.0, duration)

func fade_in(duration := -1.0) -> void:
	await fade_to(0.0, duration)

func load_packed(path: String) -> PackedScene:
	if ResourceLoader.has_cached(path):
		return load(path) as PackedScene

	var err := ResourceLoader.load_threaded_request(path, "PackedScene", true)
	if err != OK:
		push_error("Transition: cannot start loading %s (error %d)." % [path, err])
		return null

	while true:
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
			continue
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			return ResourceLoader.load_threaded_get(path) as PackedScene
		push_error("Transition: loading %s failed (status %d)." % [path, status])
		return null
	return null

func change_scene(path: String) -> Error:
	if _busy:
		return ERR_BUSY
	transition_started.emit()

	await fade_out()
	
	_busy = true
	var packed := await load_packed(path)

	var error := ERR_CANT_OPEN
	if packed != null:
		error = get_tree().change_scene_to_packed(packed)

	if error == OK:
		await get_tree().scene_changed
		if hold_black > 0.0:
			await get_tree().create_timer(hold_black).timeout
		await _await_scene_ready()
		await _wait_for_first_draw()
	else:
		push_error("Transition: could not change to %s (error %d)." % [path, error])
	
	_busy = false
	
	await fade_in()
	
	transition_finished.emit()
	return error

func _await_scene_ready() -> void:
	var scene := get_tree().current_scene
	if scene == null or not ("ready_to_show" in scene):
		return
	var deadline := Time.get_ticks_msec() + int(ready_timeout * 1000.0)
	while not scene.get("ready_to_show"):
		if not is_instance_valid(scene):
			return
		if Time.get_ticks_msec() >= deadline:
			push_warning("Transition: %s never reported ready_to_show." % scene.name)
			return
		await get_tree().process_frame

func _wait_for_first_draw() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw

func _fade(value: float, duration := -1.0) -> void:
	if fade == null:
		return
	# The wipe gets a voice of its own: going to black sucks the air out, coming
	# back releases it. Without this a level change is a silent blink.
	Sfx.play(&"transition_out" if value > 0.5 else &"transition_in", {"volume_db": -6.0})
	if duration < 0.0:
		duration = fade_out_duration if value > 0.5 else fade_in_duration
	if is_zero_approx(duration):
		fade.set_strength(value)
		return
	var tween := create_tween()
	var tweener := tween.tween_method(fade.set_strength, fade.get_strength(), value, duration)
	tweener.set_trans(Tween.TRANS_SINE)
	tweener.set_ease(Tween.EASE_IN if value > 0.5 else Tween.EASE_OUT)
	await tween.finished
