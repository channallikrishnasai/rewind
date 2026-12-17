class_name Player
extends CharacterBody3D
## Player movement: walk relative to the camera, jump, gravity.

@export var move_speed := 5.0
@export var acceleration := 40.0
@export var jump_velocity := 5.5
@export var turn_speed := 12.0
## Movement is rotated by this node's yaw (the camera rig). Null = world axes.
@export var camera_rig: Node3D

## Off while a room-complete screen is showing.
var controls_enabled := true
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _model: CharacterModel


func _ready() -> void:
	var suit := StandardMaterial3D.new()
	suit.albedo_color = Color(0.22, 0.26, 0.38)
	suit.metallic = 0.3
	suit.roughness = 0.55
	var armor := StandardMaterial3D.new()  # white armour: "you" in the palette
	armor.albedo_color = Color(0.9, 0.93, 1.0)
	armor.metallic = 0.45
	armor.roughness = 0.3
	_model = CharacterModel.build(suit, armor, Palette.mat(Palette.CYAN, 3.0))
	_model.scale = Vector3.ONE * 1.1  # reads better from the high fixed camera
	add_child(_model)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif controls_enabled and Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
		Sfx.play(&"jump")

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if controls_enabled else Vector2.ZERO
	var direction := Vector3(input.x, 0.0, input.y)
	if camera_rig:
		direction = direction.rotated(Vector3.UP, camera_rig.global_rotation.y)

	var target := direction * move_speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	move_and_slide()

	if direction.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), turn_speed * delta)
	_model.animate(velocity, is_on_floor(), delta)
