class_name MovingPlatform
extends TemporalInteractable
## Moves back and forth along `travel`. Its position is a pure function of the room tick,
## never of physics, so after a rewind it is exactly where it was at the same tick before.
## That is what lets an echo "ride" it: the echo's recorded positions line up with it.
## The node origin is the centre of the platform's top surface at the start of its path.

@export var size := Vector3(2, 0.3, 2)
@export var travel := Vector3(0, 2.5, 0)
## One full there-and-back cycle.
@export var period_seconds := 6.0
## Share of each half-cycle spent waiting at an end (so you can step on and off).
@export var hold := 0.2

var _body: AnimatableBody3D


func _ready() -> void:
	_body = AnimatableBody3D.new()
	add_child(_body)
	_body.add_child(Palette.box_mesh(size, Palette.mat(Palette.DOOR), Vector3(0, -size.y / 2, 0)))
	_body.add_child(Palette.box_mesh(Vector3(size.x - 0.3, 0.02, size.z - 0.3), Palette.mat(Palette.CYAN, 0.8), Vector3(0, 0.005, 0)))
	_body.add_child(Palette.box_shape(size, Vector3(0, -size.y / 2, 0)))
	reset_state()


func reset_state() -> void:
	Palette.teleport(_body, offset_at(0))


func temporal_tick(_world: TemporalWorld, tick: int) -> void:
	_body.position = offset_at(tick)


## Offset from the start position at a given tick (also used by tests).
func offset_at(tick: int) -> Vector3:
	var t := fmod(tick / (period_seconds * TemporalWorld.TICKS_PER_SECOND), 1.0)
	var there := 1.0 - absf(2.0 * t - 1.0)  # 0 -> 1 -> 0 over one cycle
	var eased := smoothstep(0.0, 1.0, clampf((there - hold) / (1.0 - 2.0 * hold), 0.0, 1.0))
	return travel * eased


func top_position_at(tick: int) -> Vector3:
	return global_position + offset_at(tick)
