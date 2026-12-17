class_name GameCamera
extends Node3D
## Camera rig that follows a target. Two modes, switched with the toggle_camera action:
## FIXED (default): angled view set per room, best for reading puzzles on a phone.
## ORBIT: free third-person view. Hold right mouse and drag, or swipe the right half of a touchscreen.
## Rig layout: GameCamera (yaw) > SpringArm3D (pitch, distance) > Camera3D.

enum Mode { FIXED, ORBIT }

@export var target: Node3D
@export var follow_speed := 10.0
## The rig aims at this height above the target's feet.
@export var look_height := 1.0

@export_group("Fixed")
@export var fixed_yaw_degrees := 0.0
@export var fixed_pitch_degrees := -60.0
@export var fixed_distance := 14.0
## Fixed mode aims between the room's centre and the player: 0 = room only, 1 = player only.
@export var fixed_follow := 0.45

@export_group("Orbit")
@export var orbit_distance := 5.0
@export var orbit_sensitivity := 0.005
## Radians per viewport pixel: a swipe across half the screen turns about 180 degrees.
@export var touch_sensitivity := 0.005
@export var orbit_pitch_min_degrees := -75.0
@export var orbit_pitch_max_degrees := 10.0

var mode: Mode = Mode.FIXED
## Set by Game so swipes that start on an action button don't turn the camera.
var touch_controls: TouchControls
var _drag_finger := -1
var _room_center := Vector3.ZERO
var _has_room := false
var _orbit_yaw := 0.0
var _orbit_pitch := deg_to_rad(-25.0)

@onready var _arm: SpringArm3D = $SpringArm3D


## Builds a rig with its SpringArm3D and Camera3D.
static func create() -> GameCamera:
	var rig := GameCamera.new()
	rig.name = "CameraRig"
	var arm := SpringArm3D.new()
	arm.name = "SpringArm3D"
	rig.add_child(arm)
	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 50.0  # narrow lens = less distortion, reads like a diorama
	arm.add_child(camera)
	return rig


func _ready() -> void:
	top_level = true  # don't inherit the target's rotation
	mode = Settings.get_camera_mode()
	if target:
		follow(target)
	_apply_view()


## Start following a new target (e.g. the player of a newly loaded room).
func follow(new_target: Node3D) -> void:
	target = new_target
	_orbit_yaw = deg_to_rad(fixed_yaw_degrees)
	if _arm:
		_arm.clear_excluded_objects()
		if target is CollisionObject3D:
			_arm.add_excluded_object((target as CollisionObject3D).get_rid())
	snap()


## Fit the fixed view to a room: aim near its centre, back off far enough to see all of it.
func frame_room(center: Vector3, length: float) -> void:
	_room_center = center
	_has_room = true
	fixed_distance = clampf(length * 1.05, 14.0, 26.0)
	snap()


## Jump straight to the target (after a rewind) instead of gliding there.
func snap() -> void:
	if is_instance_valid(target):
		global_position = _goal()


func _goal() -> Vector3:
	var goal := target.global_position
	if mode == Mode.FIXED and _has_room:
		goal = _room_center.lerp(goal, fixed_follow)
	return goal + Vector3.UP * look_height


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _drag_finger == -1 and touch.position.x > get_viewport().get_visible_rect().size.x * 0.5 \
				and not (is_instance_valid(touch_controls) and touch_controls.hits_button(touch.position)):
			_drag_finger = touch.index
		elif not touch.pressed and touch.index == _drag_finger:
			_drag_finger = -1
	elif event.is_action_pressed("toggle_camera"):
		toggle_mode()
		get_viewport().set_input_as_handled()
	elif mode != Mode.ORBIT:
		return
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_rotate((event as InputEventMouseMotion).relative * orbit_sensitivity)
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _drag_finger:
		_rotate((event as InputEventScreenDrag).relative * touch_sensitivity)


func toggle_mode() -> void:
	set_mode(Mode.ORBIT if mode == Mode.FIXED else Mode.FIXED)


func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	if mode == Mode.ORBIT:
		_orbit_yaw = rotation.y  # start orbiting from the current view, no jump
	Settings.set_camera_mode(mode)


func _rotate(amount: Vector2) -> void:
	_orbit_yaw -= amount.x
	_orbit_pitch = clampf(_orbit_pitch - amount.y,
			deg_to_rad(orbit_pitch_min_degrees), deg_to_rad(orbit_pitch_max_degrees))


func _process(delta: float) -> void:
	if is_instance_valid(target):
		global_position = global_position.lerp(_goal(), 1.0 - exp(-follow_speed * delta))
	_apply_view()


func _apply_view() -> void:
	var fixed := mode == Mode.FIXED
	rotation.y = deg_to_rad(fixed_yaw_degrees) if fixed else _orbit_yaw
	_arm.rotation.x = deg_to_rad(fixed_pitch_degrees) if fixed else _orbit_pitch
	_arm.spring_length = fixed_distance if fixed else orbit_distance
	# The fixed view is designed per room, so walls never pull it in; orbit avoids walls (layer 1).
	_arm.collision_mask = 0 if fixed else 1
