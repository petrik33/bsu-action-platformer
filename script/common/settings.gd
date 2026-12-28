class_name Settings

const PATH := "user://settings.cfg"


static func load_value(section: String, key: String, default: Variant) -> Variant:
	var config := ConfigFile.new()
	config.load(PATH)
	return config.get_value(section, key, default)


static func save_value(section: String, key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	config.set_value(section, key, value)
	config.save(PATH)


static func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


static func set_fullscreen(enabled: bool) -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_MAXIMIZED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


static func apply_video(crt: PostProcessEffect) -> void:
	set_fullscreen(bool(load_value("video", "fullscreen", false)))
	if crt != null:
		crt.visible = bool(load_value("video", "crt", true))
