class_name Settings
extends RefCounted
## Player preferences, stored in user://settings.cfg. A missing file means defaults.
## Keys: camera_mode (GameCamera.Mode), quality ("high"/"low"), touch ("auto"/"on"/"off").

static var path := "user://settings.cfg"


static func get_value(key: String, default: Variant) -> Variant:
	var cfg := ConfigFile.new()
	cfg.load(path)
	return cfg.get_value("settings", key, default)


static func set_value(key: String, value: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("settings", key, value)
	var err := cfg.save(path)
	if err != OK:
		push_warning("Could not save settings: %s" % error_string(err))


static func get_camera_mode() -> GameCamera.Mode:
	return get_value("camera_mode", GameCamera.Mode.FIXED)


static func set_camera_mode(mode: GameCamera.Mode) -> void:
	set_value("camera_mode", mode)
