class_name Settings
extends RefCounted
## Player preferences, stored in user://settings.cfg. A missing file means defaults.

const PATH := "user://settings.cfg"


static func get_camera_mode() -> GameCamera.Mode:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	return cfg.get_value("camera", "mode", GameCamera.Mode.FIXED)


static func set_camera_mode(mode: GameCamera.Mode) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("camera", "mode", mode)
	var err := cfg.save(PATH)
	if err != OK:
		push_warning("Could not save settings: %s" % error_string(err))
