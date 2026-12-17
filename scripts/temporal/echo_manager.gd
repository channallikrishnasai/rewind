class_name EchoManager
extends Node3D
## Owns a room's echoes: adds them (up to max_echoes), moves them every tick, frees them.

signal echoes_changed(count: int)

var max_echoes := 3
var _echoes: Array[EchoController] = []


func count() -> int:
	return _echoes.size()


func can_add() -> bool:
	return _echoes.size() < max_echoes


func echoes() -> Array[EchoController]:
	return _echoes


## Returns null (and adds nothing) when the limit is reached.
func add(data: TimelineData) -> EchoController:
	if not can_add():
		return null
	var echo := EchoController.new()
	echo.name = "Echo%d" % (_echoes.size() + 1)
	echo.data = data
	add_child(echo)
	echo.show_tick(0)
	_echoes.append(echo)
	echoes_changed.emit(_echoes.size())
	return echo


func clear() -> void:
	for echo in _echoes:
		echo.vanish()  # leaves this manager at once; fades out in the room, then frees itself
	_echoes.clear()
	echoes_changed.emit(0)


## Moves every echo to its frame for this tick and returns the events they perform on it,
## oldest echo first (a stable order, so replays always apply events the same way).
func show_tick(tick: int) -> Array[TimelineEvent]:
	var events: Array[TimelineEvent] = []
	for echo in _echoes:
		var echo_events := echo.data.events_at(tick)
		if not echo_events.is_empty():
			echo.play_interact()  # the body animates the pull it recorded, on the same tick
		echo.show_tick(tick)
		events.append_array(echo_events)
	return events


func actor_positions() -> PackedVector3Array:
	var positions := PackedVector3Array()
	for echo in _echoes:
		positions.append(echo.position)
	return positions
