class_name Progress
extends RefCounted
## Saved progress per room, in user://progress.cfg: cleared, best echo count, shard found.

static var path := "user://progress.cfg"
static var _cfg: ConfigFile
static var _cfg_path := ""


## Read the file once and keep it; read again only if `path` changes (tests use their own file).
static func _load() -> ConfigFile:
	if _cfg == null or _cfg_path != path:
		_cfg = ConfigFile.new()
		_cfg.load(path)  # missing file = no progress yet
		_cfg_path = path
	return _cfg


static func is_cleared(room: int) -> bool:
	return _load().get_value("room_%d" % room, "cleared", false)


static func best_echoes(room: int) -> int:
	return _load().get_value("room_%d" % room, "best_echoes", -1)


static func has_shard(room: int) -> bool:
	return _load().get_value("room_%d" % room, "shard", false)


## Rooms unlock in order. Only the editor unlocks everything (a debug APK on a phone keeps the order).
static func is_unlocked(room: int) -> bool:
	return OS.has_feature("editor") or unlocked_in_order(room)


static func unlocked_in_order(room: int) -> bool:
	return room == 0 or is_cleared(room - 1)


static func first_unfinished(room_count: int) -> int:
	for room in room_count:
		if not is_cleared(room):
			return room
	return 0


## Chapter score for the leaderboard: per cleared room 100, +50 at or under par, +25 for its memory.
static func score(pars: Array[int]) -> int:
	var total := 0
	for room in pars.size():
		if is_cleared(room):
			total += 100 + (50 if best_echoes(room) <= pars[room] else 0) + (25 if has_shard(room) else 0)
	return total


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
