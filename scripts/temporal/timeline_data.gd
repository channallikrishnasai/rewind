class_name TimelineData
extends RefCounted
## One finished recording. Frame i = where the recorded player was at the start of room tick i.
## Frames live in packed arrays instead of one TimelineFrame object per tick: same data,
## far less memory and garbage on phones (20 s x 60 ticks x 3 echoes = 3600 frames).
## Never modified after TimelineRecorder.finish() hands it over.

var positions := PackedVector3Array()
var yaws := PackedFloat32Array()
## 1 = the recorded player was on the floor. Position alone can't tell a jump's peak from
## standing, so the echo's body reads this to land and take off on the same ticks.
var grounded := PackedByteArray()
var events: Array[TimelineEvent] = []


func frame_count() -> int:
	return positions.size()


## Past the end, the echo holds its last pose (so it keeps standing on its plate).
func position_at(tick: int) -> Vector3:
	return positions[clampi(tick, 0, positions.size() - 1)]


func yaw_at(tick: int) -> float:
	return yaws[clampi(tick, 0, yaws.size() - 1)]


func grounded_at(tick: int) -> bool:
	if grounded.is_empty():
		return true
	return grounded[clampi(tick, 0, grounded.size() - 1)] == 1


func events_at(tick: int) -> Array[TimelineEvent]:
	var result: Array[TimelineEvent] = []
	for event in events:
		if event.tick == tick:
			result.append(event)
	return result
