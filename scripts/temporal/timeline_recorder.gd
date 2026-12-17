class_name TimelineRecorder
extends RefCounted
## Builds a TimelineData while recording. Writes only into its own new data object,
## so a cancelled or interrupted take can never touch earlier echoes.

var _data: TimelineData


func is_recording() -> bool:
	return _data != null


func start() -> void:
	_data = TimelineData.new()


func record_frame(position: Vector3, yaw: float, on_floor := true) -> void:
	_data.positions.append(position)
	_data.yaws.append(yaw)
	_data.grounded.append(1 if on_floor else 0)


func record_event(event: TimelineEvent) -> void:
	_data.events.append(event)


func frame_count() -> int:
	return _data.frame_count() if _data else 0


func finish() -> TimelineData:
	var data := _data
	_data = null
	return data


func cancel() -> void:
	_data = null
