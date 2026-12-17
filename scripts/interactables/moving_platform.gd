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
var _top: StandardMaterial3D


func _ready() -> void:
	_body = AnimatableBody3D.new()
	add_child(_body)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Palette.DOOR
	metal.metallic = 0.75
	metal.roughness = 0.3
	_body.add_child(Palette.box_mesh(size, metal, Vector3(0, -size.y / 2, 0)))
	_top = Palette.unique(Palette.CYAN, 0.8)
	_body.add_child(Palette.box_mesh(Vector3(size.x - 0.3, 0.02, size.z - 0.3), _top, Vector3(0, 0.005, 0)))
	# Glowing edge rails on the top rim: the platform reads as a machine, and as walkable.
	var edge := Palette.mat(Palette.ECHO_BLUE, 1.8)
	for z in [-size.z / 2 + 0.04, size.z / 2 - 0.04]:
		_body.add_child(Palette.box_mesh(Vector3(size.x, 0.05, 0.05), edge, Vector3(0, 0.02, z)))
	for x in [-size.x / 2 + 0.04, size.x / 2 - 0.04]:
		_body.add_child(Palette.box_mesh(Vector3(0.05, 0.05, size.z), edge, Vector3(x, 0.02, 0)))
	# Faint guide showing the whole path, so you can see where it will go.
	if travel.length() > 0.1:
		var guide := Palette.box_mesh(Vector3(0.06, 0.06, 0.06), Palette.mat(Palette.CYAN, 1.2))
		guide.scale = Vector3(1, 1, 1) + travel.abs() / 0.06
		guide.position = travel / 2 + Vector3(size.x / 2 + 0.12, 0, size.z / 2 + 0.12)
		add_child(guide)
	_body.add_child(Palette.box_shape(size, Vector3(0, -size.y / 2, 0)))
	reset_state()


func reset_state() -> void:
	Palette.teleport(_body, offset_at(0))


func temporal_tick(_world: TemporalWorld, tick: int) -> void:
	_body.position = offset_at(tick)
	var moving := not offset_at(tick).is_equal_approx(offset_at(tick - 1))
	_top.emission_energy_multiplier = 2.2 if moving else 0.8  # lit while moving


## Offset from the start position at a given tick (also used by tests).
func offset_at(tick: int) -> Vector3:
	var t := fmod(tick / (period_seconds * TemporalWorld.TICKS_PER_SECOND), 1.0)
	var there := 1.0 - absf(2.0 * t - 1.0)  # 0 -> 1 -> 0 over one cycle
	var eased := smoothstep(0.0, 1.0, clampf((there - hold) / (1.0 - 2.0 * hold), 0.0, 1.0))
	return travel * eased


func top_position_at(tick: int) -> Vector3:
	return global_position + offset_at(tick)
