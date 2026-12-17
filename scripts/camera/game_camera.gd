class_name GameCamera
extends Node3D
## Camera rig that follows a target. Two modes, switched with the toggle_camera action:
## FIXED (default): angled view set per room, best for reading puzzles on a phone.
## ORBIT: free third-person view, rotate by holding the right mouse button and dragging.
## Rig layout: GameCamera (yaw) > SpringArm3D (pitch, distance) > Camera3D.

enum Mode { FIXED, ORBIT }

@export var target: Node3D
@export var follow_speed := 10.0

@export_group("Fixed")
@export var fixed_yaw_degrees := 0.0
@export var fixed_pitch_degrees := -50.0
@export var fixed_distance := 11.0

@export_group("Orbit")
@export var orbit_distance := 5.0
@export var orbit_sensitivity := 0.005
@export var orbit_pitch_min_degrees := -75.0
@export var orbit_pitch_max_degrees := 10.0

var mode: Mode = Mode.FIXED
var _orbit_yaw := 0.0
var _orbit_pitch := deg_to_rad(-25.0)

@onready var _arm: SpringArm3D = $SpringArm3D


func _ready() -> void:
	top_level = true  # don't inherit the target's rotation
	mode = Settings.get_camera_mode()
	if target:
		global_position = target.global_position
		if target is CollisionObject3D:
			_arm.add_excluded_object((target as CollisionObject3D).get_rid())
	_orbit_yaw = deg_to_rad(fixed_yaw_degrees)
	_apply_view()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_camera"):
		toggle_mode()
	elif mode == Mode.ORBIT and event is InputEventMouseMotion \
			and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_RIGHT:
		var motion := (event as InputEventMouseMotion).relative
		_orbit_yaw -= motion.x * orbit_sensitivity
		_orbit_pitch = clampf(_orbit_pitch - motion.y * orbit_sensitivity,
				deg_to_rad(orbit_pitch_min_degrees), deg_to_rad(orbit_pitch_max_degrees))


func toggle_mode() -> void:
	mode = Mode.ORBIT if mode == Mode.FIXED else Mode.FIXED
	if mode == Mode.ORBIT:
		_orbit_yaw = rotation.y  # start orbiting from the current view, no jump
	Settings.set_camera_mode(mode)


func _process(delta: float) -> void:
	if target:
		global_position = global_position.lerp(target.global_position, 1.0 - exp(-follow_speed * delta))
	_apply_view()


func _apply_view() -> void:
	var fixed := mode == Mode.FIXED
	rotation.y = deg_to_rad(fixed_yaw_degrees) if fixed else _orbit_yaw
	_arm.rotation.x = deg_to_rad(fixed_pitch_degrees) if fixed else _orbit_pitch
	_arm.spring_length = fixed_distance if fixed else orbit_distance
