class_name Settings
extends RefCounted
## Player preferences, stored in user://settings.cfg. A missing file means defaults.
## Keys: camera_mode (GameCamera.Mode), quality ("high"/"low"), touch ("auto"/"on"/"off").

static var path := "user://settings.cfg"
static var _cfg: ConfigFile
static var _cfg_path := ""


## Read the file once and keep it; read again only if `path` changes (tests use their own file).
static func _load() -> ConfigFile:
	if _cfg == null or _cfg_path != path:
		_cfg = ConfigFile.new()
		_cfg.load(path)
		_cfg_path = path
	return _cfg


static func get_value(key: String, default: Variant) -> Variant:
	return _load().get_value("settings", key, default)


static func set_value(key: String, value: Variant) -> void:
	var cfg := _load()
	if cfg.has_section_key("settings", key) and cfg.get_value("settings", key) == value:
		return  # unchanged: no disk write
	cfg.set_value("settings", key, value)
	var err := cfg.save(path)
	if err != OK:
		push_warning("Could not save settings: %s" % error_string(err))


## Letters, digits, spaces, _ and -, at most 16; what the leaderboard shows.
static func clean_username(text: String) -> String:
	var not_allowed := RegEx.create_from_string("[^\\p{L}\\p{N} _-]")
	return not_allowed.sub(text, "", true).strip_edges().left(16)


static func get_camera_mode() -> GameCamera.Mode:
	return get_value("camera_mode", GameCamera.Mode.FIXED)


static func set_camera_mode(mode: GameCamera.Mode) -> void:
	set_value("camera_mode", mode)
