class_name Player
extends CharacterBody3D
## Player movement: walk relative to the camera, jump, gravity.
## The look (CharacterModel) only reads the movement; it never changes it.

signal landed(strength: float)

@export var move_speed := 5.0
@export var acceleration := 40.0
@export var jump_velocity := 5.5
@export var turn_speed := 12.0
## Movement is rotated by this node's yaw (the camera rig). Null = world axes.
@export var camera_rig: Node3D

## Off while a room-complete screen is showing.
var controls_enabled := true
var model: CharacterModel
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	var suit := StandardMaterial3D.new()
	suit.albedo_color = Color(0.22, 0.26, 0.38)
	suit.metallic = 0.3
	suit.roughness = 0.55
	var armor := StandardMaterial3D.new()  # white armour: "you" in the palette
	armor.albedo_color = Color(0.9, 0.93, 1.0)
	armor.metallic = 0.45
	armor.roughness = 0.3
	model = CharacterModel.build(suit, armor, Palette.unique(Palette.CYAN, 3.0))  # own glow: it pulses
	model.scale = Vector3.ONE * 1.1  # reads better from the high fixed camera
	add_child(model)
	model.step.connect(func() -> void: Sfx.play(&"step", randf_range(0.9, 1.1)))
	model.landed.connect(func(strength: float) -> void:
		Sfx.play(&"land", 1.1 - strength * 0.2)
		landed.emit(strength))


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
	model.animate(get_real_velocity(), is_on_floor(), delta)
