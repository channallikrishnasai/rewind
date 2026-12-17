class_name TemporalInteractable
extends Node3D
## Base for every object whose state must rewind and replay exactly.
## Rule: state may only change inside reset_state(), temporal_tick() or apply_event().
## Never in _process, _physics_process, signals or timers, or replays will drift.

## Stable ID that recorded events point at. Left empty, the room fills it from the node path.
@export var temporal_id: StringName


## Put the object back in its start-of-room state (called on every rewind).
func reset_state() -> void:
	pass


## Called once per room tick. Lower tick_priority() runs first in a tick.
func temporal_tick(_world: TemporalWorld, _tick: int) -> void:
	pass


## A recorded or live action aimed at this object.
func apply_event(_event: TimelineEvent) -> void:
	pass


## For sources (plates, levers): is it currently powering what it is wired to?
func is_active() -> bool:
	return false


## 0 = sources (plates, levers, shards, platforms), 1 = things that read sources (doors).
func tick_priority() -> int:
	return 0
