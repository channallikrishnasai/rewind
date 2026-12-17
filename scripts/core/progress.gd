class_name Progress
extends RefCounted
## Saved progress per room, in user://progress.cfg: cleared, best echo count, shard found.

static var path := "user://progress.cfg"


static func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(path)  # missing file = no progress yet
	return cfg


static func is_cleared(room: int) -> bool:
	return _load().get_value("room_%d" % room, "cleared", false)


static func best_echoes(room: int) -> int:
	return _load().get_value("room_%d" % room, "best_echoes", -1)


static func has_shard(room: int) -> bool:
	return _load().get_value("room_%d" % room, "shard", false)


## Rooms unlock in order. Debug builds (running from the editor) unlock everything for testing.
static func is_unlocked(room: int) -> bool:
	return OS.is_debug_build() or room == 0 or is_cleared(room - 1)


static func first_unfinished(room_count: int) -> int:
	for room in room_count:
		if not is_cleared(room):
			return room
	return 0


static func record_clear(room: int, echoes_used: int, shard: bool) -> void:
	var cfg := _load()
	var section := "room_%d" % room
	var best: int = cfg.get_value(section, "best_echoes", -1)
	cfg.set_value(section, "cleared", true)
	cfg.set_value(section, "best_echoes", echoes_used if best < 0 else mini(best, echoes_used))
	cfg.set_value(section, "shard", shard or cfg.get_value(section, "shard", false))
	var err := cfg.save(path)
	if err != OK:
		push_warning("Could not save progress: %s" % error_string(err))
