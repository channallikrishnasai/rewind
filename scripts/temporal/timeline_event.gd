class_name TimelineEvent
extends RefCounted
## One discrete action inside a recording (e.g. pulling a lever).
## Replayed at exactly the tick it was recorded on, against the object with target_id.

enum Type { INTERACT }

var tick: int
var type: Type
var target_id: StringName


func _init(p_tick: int, p_type: Type, p_target_id: StringName) -> void:
	tick = p_tick
	type = p_type
	target_id = p_target_id
